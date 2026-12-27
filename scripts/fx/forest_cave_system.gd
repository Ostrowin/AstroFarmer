class_name ForestCaveSystem
extends Node3D
## Nowe jaskinie w grze (nowy wygląd lasu): budowa w tle, światło pleśni, powietrze, strefa zarodników Groty,
## chowanie tego, czego nie widać, i droga dla stworów. Kształt robi forest_cave_gen.gd, miejsca daje ForestTerrain.

signal ready_to_enter
## Jedna jaskinia gotowa: od teraz znany jest jej prawdziwy kształt.
signal cave_ready(i: int)

const GEN := preload("res://scripts/fx/forest_cave_gen.gd")
## Światła pleśni: najwyżej tyle naraz, bez cieni; wędrują do wnęk najbliższych gracza.
const LIGHTS := 4
const LIGHT_POWER := 0.75
const LIGHT_REACH := 9.0
## Bliżej wejścia niż tyle metrów jaskinia musi już stać.
const MUST_BE_READY := 14.0
## Jaskinia świeci i pracuje, gdy gracz jest bliżej niż tyle metrów od jej obrysu.
const ACTIVE := 25.0

## Węzeł każdej jaskini, w kolejności ForestTerrain.cave_plans. Grota ma w nim strefę "SporeFog".
var nodes: Array[Node3D] = []
var _terrain: ForestTerrain
var _jobs: Array = []
var _spots: Array = []        # jaskinia -> punkty świecenia pleśni w świecie
var _lights: Array[OmniLight3D] = []
var _left := 0
var _tick := 0.0
var _hidden := false


func setup(terrain: ForestTerrain, spores: Callable, glowcaps: Callable) -> void:
	_terrain = terrain
	for i in terrain.cave_plans.size():
		var c := terrain.cave_plans[i]
		var x: Transform2D = c["x"]
		var node := Node3D.new()
		node.name = "SporeHollow" if c["plan"]["hollow"] else "Cave%d" % i
		add_child(node)
		# Układ rzutu: +X w głąb. Wysokości są wysokościami świata.
		node.transform = Transform3D(Basis(Vector3(x.x.x, 0, x.x.y), Vector3.UP, Vector3(x.y.x, 0, x.y.y)), Vector3(x.origin.x, 0, x.origin.y))
		nodes.append(node)
		var job := GEN.Job.new(c["plan"], Seeds.derive(terrain.level_seed, "new_cave_rock", i) % 100000,
			func(q: Vector2) -> float:
				var w: Vector2 = x * q
				return terrain.mesh_height_at(w.x, w.y))
		job.done.connect(_on_built.bind(i))
		node.add_child(job)
		_jobs.append(job)
		_left += 1
		_furnish(node, i, c, spores, glowcaps)
	terrain.cave_floor_free = open_floor
	for i in LIGHTS:
		var l := OmniLight3D.new()
		l.light_color = GEN.MOLD_BRIGHT
		l.light_energy = 0.0
		l.omni_range = LIGHT_REACH
		l.omni_attenuation = 0.5
		l.visible = false
		add_child(l)
		_lights.append(l)


func _on_built(i: int) -> void:
	_left -= 1
	cave_ready.emit(i)
	if _left == 0:
		ready_to_enter.emit()


func is_built() -> bool:
	return _left == 0


## Dokańcza budowę od razu (testy, gracz przed samym wejściem).
func finish_now(i := -1) -> void:
	for k in _jobs.size():
		if i < 0 or i == k:
			_jobs[k].finish_now()


# --- Wnętrza --------------------------------------------------------------------------------------

func _furnish(node: Node3D, i: int, c: Dictionary, spores: Callable, glowcaps: Callable) -> void:
	var plan: Dictionary = c["plan"]
	var hollow: bool = plan["hollow"]
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(_terrain.level_seed, "new_cave_props", i)
	var spots := []
	for n: Dictionary in plan["niches"]:
		var at: Vector2 = n["at"] - Vector2.from_angle(n["out"]) * 0.9
		var height: float = n["y"]
		var near := 9.0
		for d: Dictionary in plan["drips"]:  # nisko za najbliższą kolumną, żeby rysowało jej brzegi
			var far := (d["at"] as Vector2).distance_to(n["at"])
			if d["kind"] != "down" and d["room"] == n["room"] and far < near:
				near = far
				at = d["at"] + ((n["at"] as Vector2) - d["at"]).normalized() * (float(d["r"]) * 1.4 + 0.9)
				height = 1.2
		spots.append(node.transform * Vector3(at.x, _floor(c, at) + height, at.y))
	_spots.append(spots)
	var caps: Array[Transform3D] = []
	for room: Dictionary in plan["rooms"]:
		for k in (7 if hollow else 5):
			var a := rng.randf_range(0, TAU)
			var center: Vector2 = room["at"] + Vector2.from_angle(a) * GEN.edge(room, a) * rng.randf_range(0.7, 0.9)
			for j in rng.randi_range(3, 7):
				var q := center + Vector2(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.6, 0.6))
				var s := rng.randf_range(0.05, 0.13)
				caps.append(Transform3D(Basis.from_scale(Vector3(s, s * 0.55, s)), Vector3(q.x, _floor(c, q) + rng.randf_range(0.1, 0.4), q.y)))
		var air: GPUParticles3D = spores.call((room["r"] as Vector2).x, room["h"], hollow)
		air.amount = 220 if hollow else 70
		air.position += Vector3(room["at"].x, room["floor"], room["at"].y)
		node.add_child(air)
	node.add_child(glowcaps.call(caps, Color(0.6, 0.4, 0.95) if hollow else Color(0.2, 0.6, 0.65)))
	if not hollow:
		return
	# Strefa halucynacji: wszystkie cztery komory i korytarze między nimi. Przedsionek jest wolny, tam gracz może odetchnąć.
	var area := Area3D.new()
	area.name = "SporeFog"
	area.add_to_group("spore_fog")
	area.collision_layer = 0
	area.collision_mask = 2  # gracz
	node.add_child(area)
	for room: Dictionary in plan["rooms"]:
		_fog_shape(area, room["at"], (room["r"] as Vector2).x + 0.5, room["floor"], room["h"])
	for h in range(1, plan["halls"].size()):
		var hall: Dictionary = plan["halls"][h]
		for k in [2, 4, 6]:
			var q: Vector2 = hall["pts"][k]
			_fog_shape(area, q, float(hall["w"]) + 0.8, _floor(c, q), hall["h"])


static func _fog_shape(area: Area3D, at: Vector2, r: float, floor_y: float, h: float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = r
	shape.height = h + 2.0
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(at.x, floor_y + h * 0.5, at.y)
	area.add_child(cs)


func _floor(c: Dictionary, q: Vector2) -> float:
	var w: Vector2 = (c["x"] as Transform2D) * q
	return _terrain.mesh_height_at(w.x, w.y)


## Punkt tuż przed wejściem (na zewnątrz).
func entrance_point(i: int) -> Vector3:
	var w: Vector2 = (_terrain.cave_plans[i]["x"] as Transform2D) * Vector2(-8.0, 0.0)
	return _terrain.surface_point(w.x, w.y)


## Wolne miejsce na podłodze: w Grocie w ślepych komorach na końcach odnóg i w wielkiej sali, w zwykłej jaskini w dwóch
## dalszych komorach. Najlepsze rzeczy leżą więc daleko od wejścia.
func inside_point(i: int, rng: RandomNumberGenerator) -> Vector3:
	var c := _terrain.cave_plans[i]
	var plan: Dictionary = c["plan"]
	var rooms: Array = plan["rooms"]
	var at: Vector2 = rooms[-1]["at"]
	for attempt in 60:
		var room: Dictionary = rooms[rng.randi_range(1, rooms.size() - 1) if rng.randf() < 0.35 else rng.randi_range(rooms.size() - (2 if plan["hollow"] else 1), rooms.size() - 1)]
		var a := rng.randf_range(0, TAU)
		var q: Vector2 = room["at"] + Vector2.from_angle(a) * GEN.edge(room, a) * rng.randf_range(0.1, 0.5)
		var free := true
		for d: Dictionary in plan["drips"]:
			if d["kind"] != "down" and q.distance_to(d["at"]) < float(d["r"]) * 1.5 + 1.1:
				free = false
				break
		if free:
			at = q
			break
	var w: Vector2 = (c["x"] as Transform2D) * at
	return _terrain.surface_point(w.x, w.y)


## Najbliższe miejsce, w którym gracz stanie i do którego dojdzie od wejścia. inside_point() zna tylko plan jaskini,
## a ta funkcja gotową skałę. Zwraca ten sam punkt, gdy jest dobry albo jaskinia jeszcze nie stoi.
func settled_point(i: int, p: Vector3) -> Vector3:
	var paths := _paths(i)
	if paths == null:
		return p
	var c := _terrain.cave_plans[i]
	var q := paths.reachable((c["back"] as Transform2D) * Vector2(p.x, p.z))
	if q == Vector2.INF:
		return p
	var w: Vector2 = (c["x"] as Transform2D) * q
	return _terrain.surface_point(w.x, w.y)


# --- Droga dla stworów ------------------------------------------------------------------------------

## Numer jaskini, w której wnętrzu jest punkt, albo -1.
func inside(p: Vector3) -> int:
	var near := _terrain.new_cave_near(p.x, p.z)
	return near[0] if not near.is_empty() and near[3] < 0.6 and GEN.Rock.depth(near[1]) > 0.0 else -1


## Czy gracz może tu stanąć.
func can_stand(p: Vector3) -> bool:
	var i := inside(p)
	return i >= 0 and _paths(i) != null and _paths(i).open((_terrain.cave_plans[i]["back"] as Transform2D) * Vector2(p.x, p.z))


## Wolna podłoga z miejscem na całą grupę stworów.
func open_floor(x: float, z: float) -> bool:
	var near := _terrain.new_cave_near(x, z)
	if near.is_empty() or _paths(near[0]) == null:
		return false
	for off: Vector2 in [Vector2.ZERO, Vector2(1.3, 0), Vector2(-1.3, 0), Vector2(0, 1.3), Vector2(0, -1.3)]:
		if not _paths(near[0]).open((near[1] as Vector2) + off):
			return false
	return near[3] < -0.5


func _paths(i: int) -> GEN.Paths:
	return _jobs[i].paths if _jobs[i].rock != null else null


## Dokąd iść teraz, żeby dojść do celu: przez jaskinię po mapie przejść, poza nią prosto.
func next_point(from: Vector3, to: Vector3) -> Vector3:
	var i := inside(to)
	if i < 0:
		i = inside(from)
	if i < 0 or _paths(i) == null:
		return to
	var back: Transform2D = _terrain.cave_plans[i]["back"]
	var a := back * Vector2(from.x, from.z)
	var b := back * Vector2(to.x, to.z)
	var paths := _paths(i)
	var q := paths.clamp_in(a) if not paths.covers(a) else paths.next(a, paths.clamp_in(b) if not paths.covers(b) else b)
	var w: Vector2 = (_terrain.cave_plans[i]["x"] as Transform2D) * q
	return Vector3(w.x, to.y, w.y)


## Czy między punktami w jaskini nie ma skały (Sporebat nurkuje tylko w wolnej linii).
func is_clear(from: Vector3, to: Vector3) -> bool:
	var i := inside(to)
	if i < 0:
		i = inside(from)
	if i < 0 or _paths(i) == null:
		return true
	var back: Transform2D = _terrain.cave_plans[i]["back"]
	return _paths(i).clear(back * Vector2(from.x, from.z), back * Vector2(to.x, to.z))


## Losowe wolne miejsce w tej samej jaskini w odległości `least`-`most` od punktu (fałszywe znajdźki, fantomy). INF = brak.
func free_point_near(p: Vector3, least: float, most: float) -> Vector3:
	var i := inside(p)
	if i < 0 or _paths(i) == null:
		return Vector3.INF
	for attempt in 40:
		var off := Vector2.from_angle(randf() * TAU) * randf_range(least, most)
		if inside(p + Vector3(off.x, 0, off.y)) == i and open_floor(p.x + off.x, p.z + off.y):
			return _terrain.surface_point(p.x + off.x, p.z + off.y)
	return Vector3.INF


# --- Co klatkę ----------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.2
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	var p := player.global_position
	var active := -1
	for i in _terrain.cave_plans.size():
		var c := _terrain.cave_plans[i]
		var gap := Vector2(p.x, p.z).distance_to(c["middle"]) - float(c["reach"])
		if gap < ACTIVE:
			active = i
			if not _jobs[i].is_queued_for_deletion() and _jobs[i].is_processing() and entrance_point(i).distance_to(p) < MUST_BE_READY:
				_jobs[i].finish_now()
	_move_lights(p, active)
	_hide_far(player, inside(p))


## Światła przechodzą łagodnie do najbliższych wnęk.
func _move_lights(p: Vector3, active: int) -> void:
	var spots: Array = _spots[active].duplicate() if active >= 0 else []
	spots.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(p) < b.distance_squared_to(p))
	spots = spots.slice(0, LIGHTS)
	var free: Array[OmniLight3D] = []
	for l in _lights:
		if l.visible and spots.has(l.global_position):
			spots.erase(l.global_position)
			_fade(l, LIGHT_POWER)
		else:
			free.append(l)
	for l in free:
		if l.visible and l.light_energy > 0.03:
			_fade(l, 0.0)
		elif not spots.is_empty():
			l.global_position = spots.pop_front()
			l.visible = true
			_fade(l, LIGHT_POWER)
		else:
			l.visible = false


static func _fade(l: OmniLight3D, power: float) -> void:
	l.light_energy = move_toward(l.light_energy, power, 0.2)


## W głębi jaskini (za pierwszą komorą nie widać wejścia) znika las na zewnątrz i kopiec, a na zewnątrz dalsze komory.
func _hide_far(player: Player, i: int) -> void:
	var deep := false
	var room := -1
	if i >= 0 and _paths(i) != null:
		var plan: Dictionary = _terrain.cave_plans[i]["plan"]
		var back: Transform2D = _terrain.cave_plans[i]["back"]
		var eye := player.camera.global_position if player.camera else player.global_position
		room = _room_of(plan, back * Vector2(eye.x, eye.z))
		deep = room >= 1 and _room_of(plan, back * Vector2(player.global_position.x, player.global_position.z)) >= 1
	if deep != _hidden:
		_hidden = deep
		for path: String in ["Mushrooms", "Details", "Spores", "Shelves", "Glade", "Mountains"]:
			var n := _terrain.get_parent().get_node_or_null(path) as Node3D
			if n:
				n.visible = not deep
	for k in nodes.size():
		var job: Node3D = _jobs[k]
		for part in job.get_children():
			var piece := part as Node3D
			if piece.name == "Hill":
				# W głębi znika obraz kopca, ale jego cień zostaje: inaczej do środka wpadałoby słońce.
				for mi in piece.get_children():
					if mi is MeshInstance3D:
						mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if deep and k == i else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			else:
				# Z zewnątrz widać przez wejście najwyżej pierwszą komorę i korytarz za nią.
				piece.visible = k == i or piece.name.trim_prefix("Room").to_int() == 0


static func _room_of(plan: Dictionary, q: Vector2) -> int:
	var best := 0
	var least := INF
	for i in plan["rooms"].size():
		var room: Dictionary = plan["rooms"][i]
		var d := q.distance_to(room["at"]) - (room["r"] as Vector2).x
		if d < least:
			least = d
			best = i
	return best


func _exit_tree() -> void:
	if _terrain:
		_terrain.cave_floor_free = Callable()
