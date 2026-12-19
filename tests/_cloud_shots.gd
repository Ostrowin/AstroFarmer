extends Node
## Chmury i cienie chmur: farma i łąka z tych samych kadrów bez chmur i w każdym stylu (Clouds.STYLES), dzień, zmierzch
## i noc, karta ustawień oraz czas GPU (bez chmur / chmury / chmury i cienie / bez cieni słońca), na przemian.
## Uruchom (z oknem):
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1920x1080 res://tests/_cloud_shots.tscn
## Po "--": out=FOLDER, bench (z pomiarem), quick (tylko dzień).

const MAIN := preload("res://scenes/main.tscn")
const MEADOW := preload("res://scenes/levels/expedition_meadow.tscn")
const OUT := "res://art/source/sketches/cloud_%s.png"

var _out := ProjectSettings.globalize_path(OUT)
var _bench := false
var _quick := false
var _cam: Camera3D
var _dn: DayNight


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.substr(4).path_join(OUT.get_file())
			DirAccess.make_dir_recursive_absolute(arg.substr(4))
		elif arg == "bench":
			_bench = true
		elif arg == "quick":
			_quick = true
	GameState.save_path = "user://test_cloud_shots.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	GameState.new_game(4242)
	_cam = Camera3D.new()
	_cam.far = 2000.0
	_cam.fov = 65.0
	add_child(_cam)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)

	var m := MAIN.instantiate()
	add_child(m)
	await _attach(m)
	await _view("farm_low", Vector3(0, 2.2, 16), Vector3(0, 5.5, -10))
	await _view("farm_along", Vector3(0, 2.2, 0), Vector3(-30, 14, -14))
	await _view("farm_high", Vector3(-6, 26, 44), Vector3(0, 0, -8))
	if not _quick:
		await _settings(m)
		# Ruch cienia: te same chmury co 6 s.
		_dn.clouds.set_style(&"ribbons")
		for i in 4:
			await _shot("farm_move_%d" % i)
			_dn.clouds._process(6.0)
	m.queue_free()
	await _frames(5)

	GameState.start_run({}, {"biome": &"meadow"})
	var md := MEADOW.instantiate()
	md.set("return_scene", "")
	add_child(md)
	await _attach(md)
	var p := (md.get_node("Player") as Node3D).global_position
	await _view("meadow_low", p + Vector3(0, 2.4, 6), p + Vector3(0, 6.0, -20))
	await _view("meadow_high", p + Vector3(0, 45, 60), p + Vector3(0, 0, -40))
	get_tree().quit()


func _attach(level: Node) -> void:
	await _frames(10)
	(level.get_node("HUD") as CanvasLayer).visible = false
	var player := level.get_node("Player") as Player
	player.input_enabled = false
	(player.get_node("Visual") as Node3D).visible = false
	_dn = level.get("day_night") as DayNight
	_dn.drive_clock = false
	_dn.clouds.set_process(false)
	_cam.current = true


func _view(name: String, at: Vector3, look: Vector3) -> void:
	_cam.look_at_from_position(at, look)
	var times := [["day", 0.42], ["dusk", 0.725], ["night", 0.93]]
	for time: Array in times.slice(0, 1 if _quick else 3):
		GameState.time_of_day = time[1]
		_dn.clouds.enabled = false
		await _shot("%s_%s_before" % [name, time[0]])
		_dn.clouds.enabled = true
		for key: StringName in Clouds.STYLES:
			_dn.clouds.set_style(key)
			await _shot("%s_%s_%s" % [name, time[0], key])
	GameState.time_of_day = 0.42
	if _bench:
		await _measure(name)


func _measure(name: String) -> void:
	var modes := ["bez chmur", "chmury", "chmury + cienie", "bez cieni słońca"]
	var ms := {}
	for r in 4:
		for mode: String in modes:
			_dn.clouds.enabled = mode != "bez chmur"
			Display.set_cloud_shadows(mode == "chmury + cienie", false)
			Display.set_shadows(mode != "bez cieni słońca", false)
			await _frames(12)
			for i in 40:
				await get_tree().process_frame
				ms.get_or_add(mode, []).append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	for mode: String in modes:
		(ms[mode] as Array).sort()
		print("%s  %s  GPU mediana %.2f ms" % [name, mode, ms[mode][(ms[mode] as Array).size() / 2]])
	Display.set_shadows(true, false)
	Display.set_cloud_shadows(true, false)


func _settings(m: Node) -> void:
	var hud := m.get_node("HUD") as Hud
	hud.visible = true
	hud.open_pause()
	await _shot("settings")
	hud.pause_menu.close()
	hud.visible = false


func _shot(name: String) -> void:
	await _frames(20)
	get_viewport().get_texture().get_image().save_png(_out % name)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
