extends "res://tests/_forest_look_stage.gd"
## Żywa wioska Sporekinów w grze (look=new): zrzuty, film i czas karty.
##   ./tests/_forest_look_run.ps1 village -Options look=new
## Po "--": out=FOLDER, night, shots, film, measure.

var _out := "user://forest_look"
var _village: SporekinVillage
var _dir := Vector2.RIGHT


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await prepare(420.0)
	_out = ProjectSettings.globalize_path(args.get("out", _out))
	DirAccess.make_dir_recursive_absolute(_out.path_join("folk"))
	if not await open_forest():
		return
	_village = level.get_node("Level/Village") as SporekinVillage
	await show_view("ref", "night" if args.has("night") else "day", 0.5)
	hud.visible = false
	cam.current = true
	# Kamera od strony dziadka, za nim ognisko i tabliczka.
	var c := _village.center()
	var elder := _village.trader.global_position
	_dir = Vector2(elder.x - c.x, elder.z - c.z).normalized()
	player.global_position = _spot(6.6, 2.6)
	(player.get_node("Visual") as Node3D).rotation.y = atan2(-_dir.x, -_dir.y)
	_village.trader._base_yaw = atan2(_dir.x, _dir.y)
	cam.fov = 58.0
	cam.look_at_from_position(_spot(9.5, 0.0) + Vector3(0, 2.1, 0), _spot(0.0, -0.5) + Vector3(0, 1.0, 0))
	await seconds(1.0)
	if args.has("measure"):
		await _measure()
	if args.has("shots"):
		await _shots()
	if args.has("film"):
		await _film()
	finish()


func _spot(far: float, side: float) -> Vector3:
	var c := _village.center()
	var p := Vector2(c.x, c.z) + _dir * far + _dir.orthogonal() * side
	return terrain.surface_point(p.x, p.y)


## Mieszkańcy przed kamerą, każdy w innym miejscu placu.
func _gather() -> void:
	var at := [Vector2(4.6, -2.6), Vector2(3.0, -1.0), Vector2(4.8, 0.6), Vector2(5.8, -1.0)]
	for i in 4:
		var k := _village.folk[i]
		k.global_position = _spot(at[i].x, at[i].y)
		k._goal = Vector3.INF
		k._rest = 20.0
		k._base_yaw = atan2(_dir.x, _dir.y) + (i - 1.5) * 0.25
		k.rotation.y = k._base_yaw


func _save(id: String) -> void:
	await RenderingServer.frame_post_draw
	_beat()
	get_viewport().get_texture().get_image().save_png(_out.path_join("folk_%s%s.png" % [id, "_night" if args.has("night") else ""]))


func _shots() -> void:
	_gather()
	for k: Sporekin in _village.folk + [_village.trader]:
		k._talk = 30.0
	await seconds(1.2)
	await _save("1_calm")
	for k: Sporekin in _village.folk + [_village.trader]:
		k.say("♪")
	await seconds(1.1)
	await _save("2_sing")
	await seconds(2.5)
	for k: Sporekin in _village.folk + [_village.trader]:
		k.scare(4.0)
	await seconds(2.4)
	await _save("3_fear")
	await seconds(3.0)
	for i in 4:
		_village.folk[i]._goal = _spot(3.5 - i, 7.0 - 1.5 * i)
	player.global_position = _spot(7.0, 9.0)
	await seconds(1.6)
	await _save("4_walk")


func _film() -> void:
	_gather()
	for k in _village.folk:
		k._rest = randf_range(0.5, 2.5)
	for f in 60 * 20:
		if f == 60 * 7:
			for k: Sporekin in _village.folk + [_village.trader]:
				k.say("♪")
		if f == 60 * 12:
			for k: Sporekin in _village.folk + [_village.trader]:
				k.scare(3.0)
		await get_tree().process_frame
		_beat()
		if f % 4 == 0:
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.resize(960, 540, Image.INTERPOLATE_BILINEAR)
			img.save_jpg(_out.path_join("folk/f%04d.jpg" % (f / 4)), 0.9)


func _measure() -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	_gather()
	var all: Array = _village.folk + [_village.trader]
	for with: bool in [false, true, false, true]:
		for k: Sporekin in all:
			k.visible = with
			k._rest = 0.0
			k.say("♪")
		var gpu: Array[float] = []
		var whole: Array[float] = []
		var last := Time.get_ticks_usec()
		for i in 240:
			await get_tree().process_frame
			_beat()
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			whole.append((Time.get_ticks_usec() - last) / 1000.0)
			last = Time.get_ticks_usec()
		gpu.sort()
		whole.sort()
		print("czas karty, wioska %s, %s: mediana %.2f, 95%% %.2f ms; cała klatka mediana %.2f, 95%% %.2f ms" % ["noc" if args.has("night") else "dzień", "ze Sporekinami" if with else "bez nich", gpu[120], gpu[228], whole[120], whole[228]])
