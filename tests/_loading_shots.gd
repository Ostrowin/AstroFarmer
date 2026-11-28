extends Node
## Ekran wczytywania w prawdziwej grze (z oknem): baza -> łąka -> baza -> bagno -> baza -> las -> baza,
## na zapisie testowym. Zrzuty do art/source/sketches/loading_ingame_*.png, czasy w konsoli.
## Jeden zrzut powstaje w środku budowy poziomu (z wymuszonej klatki), żeby było widać, że ekran żyje.
##   "D:/Programy/Godot/Godot_v4.7.2-stable_win64.exe" --path . --windowed --resolution 1600x900 res://tests/_loading_shots.tscn
## Argumenty po "--": only=meadow (sama łąka i powrót)

const OUT := "res://art/source/sketches/loading_ingame_%s.png"
const TEST_SAVE := "user://test_loading_shots_save.json"
const MAIN := "res://scenes/main.tscn"

var _shot_name := ""
var _only := ""


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			_only = arg.substr(5)
	_run.call_deferred()


func _run() -> void:
	get_tree().current_scene = null  # ten węzeł przeżywa zmiany scen
	GameState.save_path = TEST_SAVE
	GameState.new_game()
	GameState.save_game()
	await _change(MAIN, "Base", "1_base")
	for biome: StringName in ([&"meadow"] if _only == "meadow" else [&"meadow", &"marsh", &"mushroom"]):
		await _frames(90)
		var main := get_tree().current_scene
		main.call("_depart", {}, {"biome": biome})
		await _follow(String(biome))
		await _frames(120)
		var expedition := get_tree().current_scene
		expedition.call("_finish", true)
		await _follow("%s_return" % biome)
		await _frames(240)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	GameState.save_path = GameState.SAVE_PATH
	print("loading shots done")
	get_tree().quit()


func _change(path: String, title: String, tag: String) -> void:
	LevelLoader.go(path, title)
	await _follow(tag)


## Czeka na start ekranu wczytywania (po wygaszeniu) i robi zrzuty: w trakcie wczytywania pliku,
## w środku budowy poziomu (wymuszona klatka) i tuż po zniknięciu ekranu.
func _follow(tag: String) -> void:
	while not LevelLoader.active():
		await get_tree().process_frame
	var loader := get_tree().root.get_node("LevelLoader")
	while int(loader.get("_phase")) == 0 and float(loader.get("_alpha")) < 1.0:
		await get_tree().process_frame
	await _frames(2)
	_save(tag + "_a_loading")
	_shot_name = tag + "_b_building"
	RenderingServer.frame_post_draw.connect(_on_post_draw)
	await LevelLoader.wait()
	if RenderingServer.frame_post_draw.is_connected(_on_post_draw):
		RenderingServer.frame_post_draw.disconnect(_on_post_draw)
	await _frames(20)
	_save(tag + "_c_level")


## Zrzut z pierwszej wymuszonej klatki w fazie budowy (wątek główny zajęty przez _ready poziomu).
func _on_post_draw() -> void:
	var loader := get_tree().root.get_node_or_null("LevelLoader")
	if loader == null or int(loader.get("_phase")) != 1 or int(loader.get("_pumps")) < 2:
		return
	RenderingServer.frame_post_draw.disconnect(_on_post_draw)
	_save(_shot_name)


func _save(tag: String) -> void:
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT % tag))
	print("shot %s" % tag)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
