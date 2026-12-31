extends "res://tests/_forest_look_queen.gd"
## Ataki Królowej w prawdziwej kotlinie: zrzuty i czas klatek (docs/Walki_plan.md).
## Po "--": look=new, out=FOLDER, night, shots, measure, scythe (Kosa zamiast Strun), cocoon (Kokon).

const STAGES := [["one", 1.0], ["two", 0.6], ["grid", 0.3]]

var _here := Vector2.ZERO
var _way := Vector2.RIGHT


func _run() -> void:
	await prepare(200.0)
	_out = ProjectSettings.globalize_path(args.get("out", _out))
	DirAccess.make_dir_recursive_absolute(_out)
	if not await open_forest():
		return
	_queen = level.get("queen") as SpiderQueen
	if _queen == null:
		fail("Uruchom z look=new")
		return
	await show_view("ref", "night" if args.has("night") else "day", 0.3)
	hud.visible = false
	cam.current = true
	_way = _open_way(_queen._den, 19.0)
	_here = Vector2(_queen._den.x, _queen._den.z)
	_stand_at(_here + _way * 9.0)
	_queen.process_mode = Node.PROCESS_MODE_INHERIT
	await _until_state(SpiderQueen.State.WALK, 8.0)
	seed(7)
	if args.has("scythe"):
		await _scythe_looks()
		finish()
		return
	if args.has("cocoon"):
		await _cocoon_looks()
		finish()
		return
	if args.has("shots"):
		await _string_shots()
	if args.has("measure"):
		await _string_times()
	finish()


func _look() -> void:
	(player.get_node("Visual") as Node3D).rotation.y = atan2(_way.x, _way.y)
	var eye := _here + _way * 18.5
	cam.fov = 70.0
	cam.look_at_from_position(terrain.surface_point(eye.x, eye.y) + Vector3(0, 3.4, 0), _queen._den + Vector3(0, 5.2, 0))


func _start(part: float) -> void:
	_queen._drop_strings()
	_queen._free_arm()
	_queen.health = _queen.max_health * part
	_stand_at(_here + _way * 11.0 + _way.orthogonal() * 0.5)
	player.heal(1000.0)
	_queen._start_strings(player)
	_look()


func _until_tell(k: float) -> void:
	for i in 400:
		if _queen.state == SpiderQueen.State.STRINGS and _queen.attack_tell() >= k:
			return
		await get_tree().physics_frame
		_beat()


func _until_land(count: int) -> void:
	for i in 400:
		if _queen.plucks >= count:
			return
		await get_tree().physics_frame
		_beat()


func _string_shots() -> void:
	for e: Array in STAGES:
		_queen.plucks = 0
		_start(e[1])
		await _until_tell(0.6)
		await _save("strings_%s_tell" % e[0])
		if e[0] == "one":
			await _until_tell(0.95)
			await _save("strings_one_last")
		await _until_land(2 if e[0] == "grid" else 1)
		await seconds(0.12)
		await _save("strings_%s_hit" % e[0])
		if e[0] == "two":
			await _until_tell(0.6)
			await _save("strings_two_again")
		await _until_state(SpiderQueen.State.WALK, 5.0)


## Najdłuższe klatki w chwilach, gdy powstają nowe siatki, oraz zwykły czas podczas kraty.
func _string_times() -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for e: Array in STAGES:
		var gpu: Array[float] = []
		var whole: Array[float] = []
		var peaks := []
		for again in 3:
			_start(e[1])
			var last := Time.get_ticks_usec()
			for i in 200:
				await get_tree().process_frame
				_beat()
				player.heal(1000.0)
				var now := Time.get_ticks_usec()
				whole.append((now - last) / 1000.0)
				if whole[-1] > 16.7:
					peaks.append("%d:%.1f" % [i, whole[-1]])
				last = now
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		gpu.sort()
		whole.sort()
		var n := gpu.size()
		print("struny %s: karta %.2f, 95%% %.2f; klatka %.2f, 95%% %.2f, najgorzej %.1f ms; ponad 16,7 ms: %s" % [e[0], gpu[n / 2], gpu[int(n * 0.95)], whole[n / 2], whole[int(n * 0.95)], whole[-1], peaks])


## Kosa: zrzuty z obu obrotów i czas klatek całego ataku.
func _scythe_looks() -> void:
	for s: Spindler in level.get("spindlers"):  # w grze stoją dalej; tu zasłaniałyby koło
		s.visible = false
		s._model.visible = false
	var side := _way.orthogonal()
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for shots: bool in [true, false]:
		if shots and not args.has("shots") or not shots and not args.has("measure"):
			continue
		var gpu: Array[float] = []
		var whole: Array[float] = []
		var peaks := []
		for again in 1 if shots else 2:
			_queen._free_arm()
			_queen.health = _queen.max_health * 0.6
			_queen.sweeps = 0
			var c := _queen.rig.body.origin
			_stand_at(Vector2(c.x, c.z) + _way * 6.3)
			(player.get_node("Visual") as Node3D).rotation.y = atan2(_way.x, _way.y)
			seed(3)
			_queen._start_scythe(player)
			var eye := Vector2(c.x, c.z) + _way * 16.0 + side * 3.0
			cam.look_at_from_position(terrain.surface_point(eye.x, eye.y) + Vector3(0, 4.6, 0), c + Vector3(0, 3.6, 0))
			var plan := [["tell", 0, SpiderQueen.State.SCYTHE, 0.7], ["last", 0, SpiderQueen.State.SCYTHE, 0.93], ["cut1", 0, SpiderQueen.State.SWEEP, 1.1], ["cut2", 0, SpiderQueen.State.SWEEP, 3.0],
				["cut3", 0, SpiderQueen.State.SWEEP, 5.0], ["back", 1, SpiderQueen.State.SCYTHE, 0.6], ["back_cut", 1, SpiderQueen.State.SWEEP, 1.5]]
			var last := Time.get_ticks_usec()
			for i in 1500:
				await get_tree().process_frame
				_beat()
				player.heal(1000.0)
				var now := Time.get_ticks_usec()
				if not shots and i > 0:
					whole.append((now - last) / 1000.0)
					gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
					if whole[-1] > 16.7:
						peaks.append("%d:%.1f" % [i, whole[-1]])
				last = now
				if shots and not plan.is_empty() and _queen.sweeps == plan[0][1] and _queen.state == plan[0][2] \
						and (_queen._swept if _queen.state == SpiderQueen.State.SWEEP else _queen.attack_tell()) >= float(plan[0][3]):
					await _save("scythe_" + str(plan[0][0]))
					plan.pop_front()
				if _queen.state == SpiderQueen.State.STUCK:
					break
			if shots:
				await seconds(0.3)
				await _save("scythe_stuck")
		if not shots:
			gpu.sort()
			whole.sort()
			var n := gpu.size()
			print("Kosa: karta %.2f, 95%% %.2f; klatka %.2f, 95%% %.2f, najgorzej %.1f ms (%d klatek); ponad 16,7 ms: %s" % [gpu[n / 2], gpu[int(n * 0.95)], whole[n / 2], whole[int(n * 0.95)], whole[-1], n, peaks])


## Kokon: zrzuty zapowiedzi, błysku, lotu, ciągnięcia i zrywania zwojów oraz czas klatek całego ataku.
func _cocoon_looks() -> void:
	for s: Spindler in level.get("spindlers"):
		s.visible = false
		s._model.visible = false
	var side := _way.orthogonal()
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for shots: bool in [true, false]:
		if not args.has("shots" if shots else "measure"):
			continue
		var gpu: Array[float] = []
		var whole: Array[float] = []
		var peaks := []
		for again in 1 if shots else 3:
			_queen._drop_cocoon()
			_queen._free_arm()
			_queen.health = _queen.max_health * 0.6
			var c := _queen.rig.body.origin
			var here := Vector2(c.x, c.z)
			_stand_at(here + _way * 10.5)
			(player.get_node("Visual") as Node3D).rotation.y = atan2(_way.x, _way.y)
			_queen._yaw = atan2(_way.x, _way.y)
			_queen._start_cocoon(SpiderQueen.TUNE["cocoon_windup"])
			var eye := here + _way * 17.6 - side * 5.0
			cam.fov = 60.0
			cam.look_at_from_position(terrain.surface_point(eye.x, eye.y) + Vector3(0, 4.4, 0), c + Vector3(_way.x, 0, _way.y) * 5.0 + Vector3(0, 3.6, 0))
			var plan := [["tell", SpiderQueen.State.COCOON, 0.75], ["last", SpiderQueen.State.COCOON, 0.12], ["fly", SpiderQueen.State.COCOON_SHOT, 4.92],
				["reel", SpiderQueen.State.REEL, 1.9], ["torn", SpiderQueen.State.REEL, 1.3], ["end", SpiderQueen.State.REEL, 0.1]]
			var last := Time.get_ticks_usec()
			var was := _queen.state
			for i in 900:
				await get_tree().process_frame
				_beat()
				player.heal(1000.0)
				var now := Time.get_ticks_usec()
				if not shots and i > 0:
					whole.append((now - last) / 1000.0)
					gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
					if whole[-1] > 16.7:
						peaks.append("%d:%.1f" % [i, whole[-1]])
				last = now
				if shots and not plan.is_empty() and _queen.state == plan[0][1] and _queen._timer <= float(plan[0][2]):
					if plan[0][0] == "torn" and _queen._cocoon.coils_left() == 3:
						player.tug()
						continue
					await _save("cocoon_" + str(plan[0][0]))
					plan.pop_front()
				if was == SpiderQueen.State.REEL and _queen.state == SpiderQueen.State.WALK:
					break
				was = _queen.state
			if shots and not plan.is_empty():
				print("Kokon: brak kadrów ", plan)
		if not shots:
			gpu.sort()
			whole.sort()
			var n := gpu.size()
			print("Kokon: karta %.2f, 95%% %.2f; klatka %.2f, 95%% %.2f, najgorzej %.1f ms (%d klatek); ponad 16,7 ms: %s" % [gpu[n / 2], gpu[int(n * 0.95)], whole[n / 2], whole[int(n * 0.95)], whole[-1], n, peaks])
