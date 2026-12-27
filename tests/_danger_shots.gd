extends Node
## Zrzuty wskaźnika Danger na łące: poziom 0, błysk przy zmianie, wyższe poziomy, boss, noc.
## Uruchom (z oknem, nie headless):
##   Godot_v4.7.2-stable_win64.exe --path . --windowed --resolution 1920x1080 res://tests/_danger_shots.tscn -- out=FOLDER

const EXPEDITION := preload("res://scenes/levels/expedition_meadow.tscn")

var _out := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.trim_prefix("out=")
	if _out == "":
		printerr("Podaj folder: -- out=FOLDER")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	GameState.save_path = "user://test_danger_shots.json"
	GameState.new_game()
	GameState.time_of_day = 0.42
	var run := GameState.start_run({})
	var level := EXPEDITION.instantiate()
	level.set("return_scene", "")
	add_child(level)
	level.set("_danger_rate", 0.0)
	(level.get("day_night") as DayNight).drive_clock = false
	(level.get_node("Player") as Player).input_enabled = false
	var hud := level.get_node("HUD") as ExpeditionHud
	run.add_danger_time(100.0)
	await _wait(6.0)
	await _shot("0_start")
	run.add_danger_time(200.0)
	await _wait(0.3)
	await _shot("1_flash")
	run.add_danger_time(RunState.DANGER_LEVEL_SECONDS * 2.0 + 130.0)
	await _wait(2.0)
	hud.show_boss("Bonepicker", 0.62, 2)
	await _wait(0.2)
	await _shot("3_boss")
	hud.hide_boss()
	GameState.time_of_day = 0.95
	run.add_danger_time(RunState.DANGER_LEVEL_SECONDS * 3.0)
	await _wait(2.0)
	await _shot("6_night")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join("danger_%s.png" % shot_name))
	print("zrzut: ", shot_name)
