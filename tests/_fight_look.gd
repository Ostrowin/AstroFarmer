extends "res://tests/_forest_look_queen.gd"
## Ataki Królowej w prawdziwej kotlinie: zrzuty i czas klatek (docs/Walki_plan.md).
## Po "--": look=new, out=FOLDER, night, shots, measure.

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
