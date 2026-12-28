extends Node
## Łąka: zrzuty i czas karty z tych samych miejsc, dzień i noc (kroki planu docs/Laka_nowy_styl_plan.md).
## Uruchom (z oknem, przy wolnej karcie, ok. 1 min):
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1920x1080 res://tests/_meadow_shots.tscn -- out=<folder>
## Po "--": out=FOLDER (zrzuty PNG), only=start,nora (kadry), time=day|night, look=new|old (LandLook), level=1|2|all.

const MEADOW := preload("res://scenes/levels/expedition_meadow.tscn")
const SEED := 4242
const TIMES := {"day": 0.42, "night": 0.93}
## Kadr -> [kamera, cel, farmer (x, z), poziom łąki]. Środek mapy jest taki sam przed zmniejszeniem i po nim.
const VIEWS := {
	"start": [Vector3(2.5, 3.0, 76), Vector3(0, 2.6, 30), Vector2(0, 66), 1],
	"nora": [Vector3(9, 3.0, -36), Vector3(0, 1.8, -62), Vector2(6, -43), 1],
	"zachod": [Vector3(20, 3.2, 14), Vector3(-90, 7.0, 6), Vector2(13, 13), 1],
	"brzeg": [Vector3(112, 3.2, 20), Vector3(230, 9.0, 0), Vector2(119, 18), 1],
	"zrodlo": [Vector3(-42, 3.0, 9), Vector3(-54, 0.8, 0), Vector2(-49, 4), 2],
}

var _args := {}
var _cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		_args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var out: String = _args.get("out", "")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	GameState.save_path = "user://test_meadow_shots.json"
	GameState.new_game(SEED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_cam = Camera3D.new()
	_cam.far = 2000.0
	_cam.fov = 65.0
	add_child(_cam)
	var only: PackedStringArray = String(_args.get("only", "")).split(",", false)
	for level in [1, 2]:
		if String(_args.get("level", "all")) not in ["all", str(level)]:
			continue
		var names := VIEWS.keys().filter(func(v: String) -> bool: return VIEWS[v][3] == level and (only.is_empty() or v in only))
		if not names.is_empty():
			await _level(level, names, out)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	get_tree().quit()


func _level(level: int, names: Array, out: String) -> void:
	seed(SEED)
	GameState.runs_started = 0
	GameState.start_run({}, {"biome": &"meadow", "level": level})
	var t0 := Time.get_ticks_msec()
	var md := MEADOW.instantiate()
	md.set("return_scene", "")
	add_child(md)
	await _frames(10)
	print("wczytanie poziomu %d: %d ms" % [level, Time.get_ticks_msec() - t0])
	(md.get_node("HUD") as CanvasLayer).visible = false
	var player := md.get_node("Player") as Player
	player.input_enabled = false
	player.set_physics_process(false)
	var dn := md.get("day_night") as DayNight
	dn.drive_clock = false
	_cam.current = true
	for time: String in TIMES:
		if String(_args.get("time", time)) != time:
			continue
		GameState.time_of_day = TIMES[time]
		for view: String in names:
			var v: Array = VIEWS[view]
			_cam.look_at_from_position(v[0], v[1])
			player.global_position = Vector3(v[2].x, 0.05, v[2].y)
			(player.get_node("Visual") as Node3D).rotation.y = atan2(v[0].x - v[1].x, v[0].z - v[1].z)
			await _frames(70)
			if out != "":
				get_viewport().get_texture().get_image().save_png(out.path_join("%s_%s.png" % [view, time]))
				await _frames(8)
			var gpu: Array[float] = []
			var frame: Array[float] = []
			for i in 90:
				var t := Time.get_ticks_usec()
				await get_tree().process_frame
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
				frame.append((Time.get_ticks_usec() - t) / 1000.0)
			gpu.sort()
			frame.sort()
			print("%s %s: karta %.1f ms, klatka %.1f (95%% do %.1f), wywołania %d" % [view, time, gpu[45], frame[45], frame[85],
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	md.queue_free()
	await _frames(4)
	GameState.finish_run(false)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
