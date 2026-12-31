extends "res://tests/_forest_look_stage.gd"
## Prawdziwa walka z Królową Pająków (look=new): zrzuty z każdego stanu, film z ruchu i czas karty.
##   ./tests/_forest_look_run.ps1 queen -Options look=new
## Po "--": out=FOLDER, night, basin (kotlina: dojście, wejście, krawędź, dno, schody), shots, film (klatki 15 na sekundę do FOLDER/film), measure, sign.

var _out := "user://forest_look"
var _queen: SpiderQueen
var _frame := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await prepare(420.0)
	_out = ProjectSettings.globalize_path(args.get("out", _out))
	DirAccess.make_dir_recursive_absolute(_out.path_join("film"))
	if not await open_forest():
		return
	_queen = level.get("queen") as SpiderQueen
	if _queen == null:
		fail("Uruchom z look=new")
		return
	await show_view("ref", "night" if args.has("night") else "day", 0.5)
	hud.visible = false
	cam.current = true
	if args.has("sign"):
		await _sign()
	if args.has("basin"):
		await _basin()
	if args.has("shots"):
		await _shots()
	if args.has("film"):
		await _film()
	if args.has("measure"):
		await _measure()
	finish()


func _save(id: String) -> void:
	await RenderingServer.frame_post_draw
	_beat()
	get_viewport().get_texture().get_image().save_png(_out.path_join("queen_%s%s.png" % [id, "_night" if args.has("night") else ""]))


func _awaken(on := true) -> void:
	_queen.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	for s: Node in level.get("spindlers"):
		s.process_mode = _queen.process_mode


func _stand_at(q: Vector2) -> void:
	player.global_position = terrain.surface_point(q.x, q.y) + Vector3(0, 0.05, 0)


## Kierunek od Królowej, w którym nic nie zasłania widoku.
func _open_way(from: Vector3, far: float, high := 3.0) -> Vector2:
	var space := terrain.get_world_3d().direct_space_state
	var best := Vector2.RIGHT
	var top := -INF
	for k in 48:
		var d := Vector2.from_angle(k * TAU / 48.0)
		var eye := terrain.surface_point(from.x + d.x * far, from.z + d.y * far) + Vector3(0, high, 0)
		var score := -absf(eye.y - high - from.y) * 0.15
		for up: float in [0.8, 4.0, 9.0, 12.0]:
			for side: float in [-8.0, -4.0, 0.0, 4.0, 8.0]:
				var goal := from + Vector3(-d.y * side, up, d.x * side)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, goal, 1))
				score += 1.0 if hit.is_empty() else (0.3 if eye.distance_to(hit["position"]) > far * 0.7 else -0.8)
		if score > top:
			top = score
			best = d
	return best


func _aim_cam(d: Vector2, far: float, high: float, aim: float, fov := 62.0) -> void:
	var at := _queen.global_position if not args.has("measure") else _queen._den
	at.y = terrain.mesh_height_at(at.x, at.z)
	var e := Vector2(_queen._den.x, _queen._den.z) + d * far  # kamera stoi, tylko patrzy za Królową
	cam.fov = fov
	var floor_y := maxf(terrain.mesh_height_at(e.x, e.y), at.y - 1.0)
	cam.look_at_from_position(Vector3(e.x, floor_y + high, e.y), at + Vector3(0, aim, 0))


func _until_state(s: int, seconds_max: float) -> bool:
	for i in int(seconds_max * 60.0):
		player.heal(1000.0)
		if _queen.state == s:
			return true
		_beat()
		await get_tree().physics_frame
	print("nie doczekano stanu ", s, ", jest ", _queen.state)
	return false


func _shots() -> void:
	var at := _queen.global_position
	var d := _open_way(at, 19.0)
	var here := Vector2(at.x, at.z)
	_stand_at(here + d * 13.5 + d.orthogonal() * 2.0)
	_aim_cam(d, 19.0, 2.8, 6.0)
	await seconds(1.0)
	await _save("1_hang")
	_awaken()
	_stand_at(here + d * 9.0 + d.orthogonal() * 1.5)
	await _until_state(SpiderQueen.State.WALK, 8.0)
	await seconds(0.6)
	await _save("2_open")
	await _until_state(SpiderQueen.State.STAB_UP, 20.0)
	await seconds(0.55)
	_aim_cam(d, 19.0, 2.8, 5.0)
	await _save("3_stab")
	await _until_state(SpiderQueen.State.STUCK, 10.0)
	await seconds(0.8)
	await _save("4_stuck")
	await _until_state(SpiderQueen.State.THREADS, 30.0)
	await seconds(0.6)
	await _save("5_threads")
	await seconds(0.8)
	await _save("6_silk")
	_queen.health = _queen.max_health * 0.4
	await _until_state(SpiderQueen.State.HOVER, 40.0)
	await seconds(0.9)
	_aim_cam(d, 19.0, 2.8, 7.0)
	await _save("7_hover")
	# Spindler z bliska, w zamachu.
	var s: Spindler = (level.get("spindlers") as Array)[0]
	_queen.process_mode = Node.PROCESS_MODE_DISABLED
	s.hush = false
	var way := _open_way(s.global_position, 9.0, 2.0)
	var p := Vector2(s.global_position.x, s.global_position.z)
	_stand_at(p + way * 4.0)
	s._wake()
	for i in 600:
		player.heal(1000.0)
		s.hush = false
		if s.state == Spindler.State.WINDUP and s.attack_tell() > 0.6:
			break
		await get_tree().physics_frame
	var e := p + way.rotated(0.75) * 9.5
	cam.look_at_from_position(terrain.surface_point(e.x, e.y) + Vector3(0, 2.4, 0), s.global_position + Vector3(0, 2.2, 0))
	await _save("8_spindler")


## Kotlina tak, jak widzi ją gracz: z dojścia kanionem, z wejścia, z krawędzi, z dna i przy schodach.
func _basin() -> void:
	var b := terrain.basin
	var length := terrain.canyon_length()
	for e: Array in [["b1_way", 52.0, 47.0], ["b2_gate", 34.0, 28.5]]:
		var eye := terrain.canyon_point(terrain.basin_t - float(e[1]) / length)
		var man := terrain.canyon_point(terrain.basin_t - float(e[2]) / length, 1.6)
		await _basin_shot(e[0], eye + Vector3(0, 2.4, 0), Vector2(man.x, man.z), 7.0)
	var side := terrain.basin_doors()[0] + PI * 0.5
	for e: Array in [["b3_rim", side + 0.3, 33.0, 29.0, 3.0], ["b4_floor", side - 0.5, 19.0, 14.0, 2.6]]:
		var d := Vector2.from_angle(e[1])
		var q := b + d * float(e[2])
		await _basin_shot(e[0], terrain.surface_point(q.x, q.y) + Vector3(0, e[4], 0), b + d * float(e[3]) + d.orthogonal() * 1.6, 5.0)
	for stair: Array in (level.get_node("Level/Shelves") as ForestShelves).stairs:
		var o: Vector3 = (stair[0] as Transform3D).origin
		if terrain.in_webs(o.x, o.z, 8.0):
			var d := (Vector2(o.x, o.z) - b).normalized()
			var q := b + d * 6.0
			cam.fov = 66.0
			_stand_at(b + d * 18.0)
			cam.look_at_from_position(terrain.surface_point(q.x, q.y) + Vector3(0, 2.6, 0), o + Vector3(0, 3.5, 0))
			await seconds(0.8)
			await _save("b5_stairs")
			break


func _basin_shot(id: String, eye: Vector3, man: Vector2, aim: float) -> void:
	_stand_at(man)
	cam.fov = 68.0
	cam.look_at_from_position(eye, terrain.surface_point(terrain.basin.x, terrain.basin.y) + Vector3(0, aim, 0))
	await seconds(0.8)
	await _save(id)


func _sign() -> void:
	var sign := level.get_node("Level/Village/QuestSign") as Node3D
	var front := sign.global_basis.z
	cam.fov = 60.0
	var eye := sign.global_position + front * 6.5 + sign.global_basis.x * 2.0
	_stand_at(Vector2(sign.global_position.x + front.x * 2.6 - sign.global_basis.x.x * 1.8, sign.global_position.z + front.z * 2.6 - sign.global_basis.x.z * 1.8))
	cam.look_at_from_position(Vector3(eye.x, terrain.mesh_height_at(eye.x, eye.z) + 1.9, eye.z), sign.global_position + Vector3(0, 1.4, 0))
	await seconds(1.5)
	await _save("9_sign")


## Farmer krąży wokół Królowej, kamera z boku; ok. 26 s.
func _film() -> void:
	var at := _queen.global_position
	var d := _open_way(at, 17.0)
	var here := Vector2(at.x, at.z)
	_awaken()
	for f in 60 * 26:
		var t := f / 60.0
		var turn := 0.5 * sin(t * 0.55)
		var far := lerpf(15.0, 7.5, smoothstep(1.0, 4.0, t))
		if t > 13.0 and _queen.health > _queen.max_health * 0.4:
			_queen.health = _queen.max_health * 0.4
		var goal := here + d.rotated(turn) * far
		_stand_at(goal)
		player.heal(1000.0)
		_aim_cam(d.rotated(0.08 * sin(t * 0.2)), 17.0, 3.2, 5.0, 68.0)
		await get_tree().physics_frame
		_beat()
		if f % 4 == 0:
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.resize(960, 540, Image.INTERPOLATE_BILINEAR)
			img.save_jpg(_out.path_join("film/f%04d.jpg" % (f / 4)), 0.9)


func _measure() -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var at := _queen.global_position
	var d := _open_way(at, 16.0)
	var here := Vector2(at.x, at.z)
	_stand_at(here + d * 8.0)
	for fight: bool in [false, true]:
		_awaken(fight)
		for s: Node3D in level.get("spindlers"):
			s.visible = fight
			(s as Spindler)._model.visible = fight
		_queen.visible = fight
		if fight:
			await _until_state(SpiderQueen.State.WALK, 8.0)
			for s: Spindler in level.get("spindlers"):
				s._on_hit()
				s._angry = 60.0
			_queen.health = _queen.max_health * 0.4
		else:
			_queen._hang.visible = false
		var gpu: Array[float] = []
		var cpu: Array[float] = []
		var states := {}
		var last := Time.get_ticks_usec()
		for i in 900 if fight else 300:
			player.heal(1000.0)
			_aim_cam(d, 16.0, 3.0, 5.0)
			await get_tree().process_frame
			_beat()
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			var now := Time.get_ticks_usec()
			cpu.append((now - last) / 1000.0)
			if cpu[-1] > 25.0:
				states["%d przy %d" % [i, _queen.state]] = snappedf(cpu[-1], 0.1)
			last = now
		gpu.sort()
		cpu.sort()
		var n := gpu.size()
		print("czas karty %s, %s: mediana %.2f, 95%% %.2f, najgorzej %.2f ms; cała klatka mediana %.2f, 95%% %.2f ms, najgorzej %.2f, dłuższe niż 25 ms: %s" % ["noc" if args.has("night") else "dzień", "walka z Królową i trzema Spindlerami" if fight else "bez pająków", gpu[n / 2], gpu[int(n * 0.95)], gpu[-1], cpu[n / 2], cpu[int(n * 0.95)], cpu[-1], states])
