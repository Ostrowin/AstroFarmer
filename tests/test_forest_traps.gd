extends Node
## @slow (pomijany przez tests/run_tests.ps1 -Quick)
## @args look=new
## Pułapki w Grzybowym Lesie: z każdego miejsca, do którego gracz może wpaść (dół, uskok, kanion, szpara między głazami),
## musi dać się wyjść samemu. Próbkuje całą mapę co 1 m razem z głazami, trzonami, półkami i jaskiniami, szuka miejsc,
## do których da się dojść z lądowiska, ale nie da się wrócić ("bez drogi": ani podejściem, ani zwykłym skokiem),
## a potem prawdziwe ciało gracza próbuje z nich wyskoczyć w 16 stron ("pułapka": nie wyszło w żadną).
## Mierzy też najdłuższą drogę do wyjścia z dna dołu i kanionu.
## Uruchom (opcje: seeds=ile, from=pierwsze ziarno, list = wypisz pułapki):
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_forest_traps.tscn -- look=new seeds=20

const FOREST := preload("res://scenes/levels/expedition_mushroom.tscn")
const LIM := 154
const SIDE := LIM * 2 + 1
const JUMP := 1.3          # skok gracza ma 1,5 m; trochę zapasu
const WALK_NORMAL := 0.72  # 44 stopnie; gracz stoi do 45
const SMALL := 8           # tyle m2 bez drogi to szpara, z której wystarczy podskoczyć; liczy się dopiero jako pułapka
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]

var _failures := 0
var _exit_steps := {"dół": 0, "kanion": 0}
var _level: Node3D
var _terrain: ForestTerrain
var _space: PhysicsDirectSpaceState3D
# Miejsca do stania: kolumna mapy -> pierwsze miejsce i liczba; miejsce -> wysokość, czy da się stać (nie zjeżdża), kolumna.
var _first := PackedInt32Array()
var _many := PackedInt32Array()
var _y := PackedFloat32Array()
var _stand := PackedByteArray()
var _col := PackedInt32Array()


func _ready() -> void:
	_run.call_deferred()


func _option(key: String, other: int) -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return int(a.get_slice("=", 1))
	return other


func _run() -> void:
	GameState.save_path = "user://test_forest_traps_save.json"
	GameState.new_game(1)
	var seeds := _option("seeds", 2)
	var from := _option("from", 101)
	var total := {}
	var traps := 0
	var wayless := 0
	var maps := 0
	var far := {"dół": 0, "kanion": 0}
	for n in seeds:
		var found: Array = await _map(from + n)
		for key: String in far:
			far[key] = maxi(far[key], _exit_steps[key])
		var bad := found.filter(func(t: Dictionary) -> bool: return t["trap"] or t["size"] > SMALL)
		maps += 1 if not bad.is_empty() else 0
		for t: Dictionary in bad:
			traps += 1 if t["trap"] else 0
			wayless += 1 if not t["trap"] else 0
			total[t["where"]] = int(total.get(t["where"], 0)) + 1
			if "list" in OS.get_cmdline_user_args():
				print("    %s  %s, %d m2%s" % [t["at"].snapped(Vector3.ONE * 0.1), t["where"], t["size"], ", PUŁAPKA" if t["trap"] else ""])
	print("SUMA: %d pułapek i %d miejsc bez drogi na %d z %d map %s, najdłuższa droga do wyjścia (m): %s" % [traps, wayless, maps, seeds, total, far])
	_check(traps + wayless == 0, "z każdego miejsca da się wyjść (%d map od ziarna %d)" % [seeds, from])
	if _failures == 0:
		print("TESTY OK")
	else:
		printerr("TESTY: %d błędów" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _map(level_seed: int) -> Array:
	var scene := FOREST.instantiate()
	_level = scene.get_node("Level")
	scene.remove_child(_level)
	scene.free()
	_level.get_node("Mountains").free()
	_terrain = _level.get_node("Terrain")
	_terrain.terrain_seed = level_seed
	add_child(_level)
	var system := (_level.get_node("Caves") as ForestCaves).system
	for k in 1800:
		await get_tree().physics_frame
		if system == null or system.is_built():
			break
	await get_tree().physics_frame
	await get_tree().physics_frame
	_space = _level.get_world_3d().direct_space_state
	_sample()
	var links := _links()
	var pad := _node_at(_terrain.pad_center, _terrain.pad_point().y)
	var there := _flood(pad, links[0])
	var back := _flood(pad, links[1])
	var groups := _groups(there, back, links)
	_measure_exits(there, links[1])
	groups = await _try_in(groups, there, back, links[1])
	var stuck: Array = await _try_out(groups, back)
	var walkable := 0
	var lost := 0
	for i in _y.size():
		walkable += 1 if _stand[i] and there[i] else 0
		lost += 1 if _stand[i] and there[i] and not back[i] else 0
	print("  ziarno %d: dostępne %d m2, podejrzane %d m2 w %d miejscach, pułapki %d, do wyjścia %s" % [level_seed, walkable, lost, groups.size(), stuck.filter(func(t: Dictionary) -> bool: return t["trap"]).size(), _exit_steps])
	_level.queue_free()
	await get_tree().physics_frame
	await get_tree().physics_frame
	return stuck


## Wszystkie powierzchnie w każdej kolumnie co 1 m, na których mieści się gracz.
func _sample() -> void:
	_first.resize(SIDE * SIDE)
	_many.resize(SIDE * SIDE)
	_y.clear()
	_stand.clear()
	_col.clear()
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1
	ray.hit_back_faces = false
	var body := PhysicsShapeQueryParameters3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.7
	body.shape = capsule
	body.collision_mask = 1
	for iz in SIDE:
		for ix in SIDE:
			var c := iz * SIDE + ix
			_first[c] = _y.size()
			var x := float(ix - LIM)
			var z := float(iz - LIM)
			var low := _terrain.mesh_height_at(x, z) - 0.5
			var y := low + 70.0
			var roof := INF
			for k in 8:
				ray.from = Vector3(x, y, z)
				ray.to = Vector3(x, low, z)
				var hit := _space.intersect_ray(ray)
				if hit.is_empty():
					break
				y = hit["position"].y
				var up: float = hit["normal"].y
				if up > 0.05 and roof - y > 1.7:  # niżej: ziemia pod cienkim brzegiem skały
					# Na pochyłości kapsuła styka się bokiem, więc stoi wyżej.
					body.transform = Transform3D(Basis.IDENTITY, Vector3(x, y + 0.38 / maxf(up, 0.45) - 0.38 + 0.12 + 0.85, z))
					if _space.intersect_shape(body, 1).is_empty():
						_y.append(y)
						_stand.append(1 if up >= WALK_NORMAL else 0)
						_col.append(c)
				roof = y
				y -= 0.05
			_many[c] = _y.size() - _first[c]


## Przejścia: [z miejsca -> dokąd, do miejsca <- skąd].
func _links() -> Array:
	var out: Array[PackedInt32Array] = []
	var back: Array[PackedInt32Array] = []
	out.resize(_y.size())
	back.resize(_y.size())
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1
	for a in _y.size():
		var ax := _col[a] % SIDE
		var az := _col[a] / SIDE
		for far: int in [1, 2]:
			for d in DIRS:
				if far == 2 and not _stand[a]:
					continue
				var bx := ax + d.x * far
				var bz := az + d.y * far
				if bx < 0 or bz < 0 or bx >= SIDE or bz >= SIDE:
					continue
				var c := bz * SIDE + bx
				for b in range(_first[c], _first[c] + _many[c]):
					var up := _y[b] - _y[a]
					if up > 0.05:
						if not _stand[a] or not _stand[b]:
							continue
						if up > JUMP and (far == 2 or up > d.length() * 1.0):
							continue
					var top := maxf(_y[a], _y[b]) + 1.0
					# W górę z miejsca startu (nawis skały), potem w bok, potem w dół.
					ray.from = Vector3(ax - LIM, _y[a] + 0.3, az - LIM)
					ray.to = Vector3(ax - LIM, top, az - LIM)
					if not _space.intersect_ray(ray).is_empty():
						continue
					ray.from = ray.to
					ray.to = Vector3(bx - LIM, top, bz - LIM)
					if not _space.intersect_ray(ray).is_empty():
						continue
					# Spadek: nad miejscem lądowania nic nie może być (np. strop jaskini).
					ray.from = ray.to
					ray.to = Vector3(bx - LIM, _y[b] + 0.2, bz - LIM)
					if not _space.intersect_ray(ray).is_empty():
						continue
					var list := out[a]
					list.append(b)
					out[a] = list
					var other := back[b]
					other.append(a)
					back[b] = other
	return [out, back]


func _node_at(p: Vector2, y: float) -> int:
	var best := -1
	var near := INF
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			var ix := clampi(roundi(p.x) + LIM + dx, 0, SIDE - 1)
			var iz := clampi(roundi(p.y) + LIM + dz, 0, SIDE - 1)
			var c := iz * SIDE + ix
			for i in range(_first[c], _first[c] + _many[c]):
				var away := Vector3(ix - LIM - p.x, (_y[i] - y) * 2.0, iz - LIM - p.y).length()
				if away < near:
					near = away
					best = i
	return best


func _flood(start: int, links: Array[PackedInt32Array]) -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(_y.size())
	seen[start] = 1
	var queue := PackedInt32Array([start])
	var i := 0
	while i < queue.size():
		for b in links[queue[i]]:
			if not seen[b]:
				seen[b] = 1
				queue.append(b)
		i += 1
	return seen


## Podejrzane miejsca (da się dojść, nie da się wrócić) połączone w grupy.
func _groups(there: PackedByteArray, back: PackedByteArray, links: Array) -> Array:
	var out := []
	var seen := PackedByteArray()
	seen.resize(_y.size())
	for i in _y.size():
		if seen[i] or not there[i] or back[i] or not _stand[i]:
			continue
		var list := PackedInt32Array([i])
		seen[i] = 1
		var k := 0
		while k < list.size():
			for side: Array in links:
				for b: int in (side[list[k]] as PackedInt32Array):
					if not seen[b] and there[b] and not back[b]:
						seen[b] = 1
						list.append(b)
			k += 1
		out.append(list)
	return out


## Ile kroków po metrze dzieli najdalsze dno dołu i kanionu od zwykłego terenu.
func _measure_exits(there: PackedByteArray, back: Array[PackedInt32Array]) -> void:
	var steps := PackedInt32Array()
	steps.resize(_y.size())
	steps.fill(-1)
	var queue := PackedInt32Array()
	for i in _y.size():
		var p := _spot(i)
		if there[i] and _stand[i] and not _terrain.in_pit(p.x, p.z, 1.0) and not _terrain.in_canyon(p.x, p.z):
			steps[i] = 0
			queue.append(i)
	var k := 0
	while k < queue.size():
		for b in back[queue[k]]:
			if steps[b] < 0 and there[b]:
				steps[b] = steps[queue[k]] + 1
				queue.append(b)
		k += 1
	_exit_steps = {"dół": 0, "kanion": 0}
	for i in queue:
		var where := _where(_spot(i))
		if _exit_steps.has(where):
			_exit_steps[where] = maxi(_exit_steps[where], steps[i])


## Zostają grupy, do których prawdziwe ciało gracza naprawdę wchodzi albo wpada (promienie znajdują też szpary węższe od gracza).
func _try_in(groups: Array, there: PackedByteArray, back: PackedByteArray, from: Array[PackedInt32Array]) -> Array:
	var tries := []
	var inside := {}
	for g in groups.size():
		var doors := []
		for i: int in groups[g]:
			inside[i] = g
			for a in from[i]:
				if there[a] and back[a]:
					doors.append([a, i])
		for k in mini(16, doors.size()):
			var door: Array = doors[k * doors.size() / mini(16, doors.size())]
			tries.append([g, _body(_spot(door[0])), (_spot(door[1]) - _spot(door[0])).slide(Vector3.UP).normalized()])
	var real := {}
	for tick in 100:
		if tries.is_empty():
			break
		await get_tree().physics_frame
		for t: Array in tries:
			var body: CharacterBody3D = t[1]
			var v: Vector3 = t[2] * 5.0
			body.velocity = Vector3(v.x, body.velocity.y - 9.8 / 60.0, v.z)
			if body.is_on_floor() and tick == 8:
				body.velocity.y = 5.5
			body.move_and_slide()
			if tick % 4 == 0 and body.is_on_floor() and not real.has(t[0]):
				var p := body.global_position
				var i := _node_at(Vector2(p.x, p.z), p.y)
				if i >= 0 and inside.get(i, -1) == t[0] and _spot(i).distance_to(p) < 1.0:
					real[t[0]] = true
	for t: Array in tries:
		(t[1] as Node).queue_free()
	var out := []
	for g: int in real:
		out.append(groups[g])
	return out


func _body(at: Vector3) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 1
	body.floor_snap_length = 0.6
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = 0.9
	body.add_child(cs)
	_level.add_child(body)
	body.global_position = at + Vector3(0, 0.25, 0)
	return body


func _spot(i: int) -> Vector3:
	return Vector3(_col[i] % SIDE - LIM, _y[i], _col[i] / SIDE - LIM)


## Z każdej grupy, z kilku miejsc, ciało gracza biegnie i skacze w 16 stron. "trap" = nikt nie wyszedł.
func _try_out(groups: Array, back: PackedByteArray) -> Array:
	var tries := []
	for g in groups.size():
		var list: PackedInt32Array = groups[g]
		var places := {}
		for k in 5:
			places[list[k * (list.size() - 1) / 4]] = true
		for i: int in places:
			for d in 16:
				tries.append([g, _body(_spot(i)), Vector3.RIGHT.rotated(Vector3.UP, d * TAU / 16.0)])
	var free := {}
	for tick in 60 * 5:
		if tries.is_empty():
			break
		await get_tree().physics_frame
		for t: Array in tries:
			if free.has(t[0]):
				continue
			var body: CharacterBody3D = t[1]
			var v: Vector3 = t[2] * (8.5 if tick % 120 < 90 else 5.0)
			body.velocity = Vector3(v.x, body.velocity.y - 9.8 / 60.0, v.z)
			if body.is_on_floor() and tick % 40 > 10:
				body.velocity.y = 5.5
			body.move_and_slide()
			if tick % 5 == 0 and body.is_on_floor():
				var p := body.global_position
				var i := _node_at(Vector2(p.x, p.z), p.y)
				if i >= 0 and back[i] and _spot(i).distance_to(p) < 1.2:
					free[t[0]] = true
	for t: Array in tries:
		(t[1] as Node).queue_free()
	var out := []
	for g in groups.size():
		var at := _spot(groups[g][groups[g].size() / 2])
		var room := 0  # bez zboczy, po których i tak się zjeżdża
		for i: int in groups[g]:
			room += _stand[i]
		out.append({"at": at, "size": room, "where": _where(at), "trap": not free.has(g)})
	return out


func _where(p: Vector3) -> String:
	if _terrain.cave_at(p.x, p.z, 2.0) >= 0:
		return "jaskinia"
	if _terrain.in_pit(p.x, p.z, 3.0):
		return "dół"
	if _terrain.in_canyon(p.x, p.z):
		return "kanion"
	if _terrain.in_village(p.x, p.z, 2.0):
		return "wioska"
	if maxf(absf(p.x), absf(p.z)) > _terrain.half_size - 6.0:
		return "brzeg"
	return "teren"


func _check(ok: bool, text: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + text)
	if not ok:
		_failures += 1
