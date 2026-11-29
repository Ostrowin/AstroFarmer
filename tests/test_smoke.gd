extends Node
## Test dymny całego projektu: każdy skrypt się kompiluje (gra i narzędzia w tests/), każda scena
## i plik danych się wczytuje, lekkie sceny (rekwizyty, gracz, dolina) stają w drzewie i znikają
## bez błędów, każda dosłowna ścieżka res:// w cudzysłowie w kodzie wskazuje istniejący plik.
## Błędy skryptów i silnika w trakcie łapie tests/run_tests.ps1 (każde ERROR w logu = test nieudany).
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_smoke.tscn

const TEST_SAVE := "user://test_smoke_save.json"
## Pliki spoza repozytorium (np. muzyka bez licencji, .gitignore): gra działa bez nich.
const OPTIONAL := ["res://audio/music/cotton_eye_joe.mp3"]
## Sceny, które buduje i sprawdza osobny test (ciężkie poziomy, menu).
const BUILT_ELSEWHERE := {
	"res://scenes/main.tscn": "test_base_defense / test_controls",
	"res://scenes/menu.tscn": "test_ui",
	"res://scenes/levels/expedition_meadow.tscn": "test_expedition",
	"res://scenes/levels/expedition_mushroom.tscn": "test_forest",
	"res://scenes/levels/expedition_marsh.tscn": "test_marsh",
}

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_path = TEST_SAVE
	GameState.new_game(3)

	var scripts := _files("res://scripts", ".gd") + _files("res://tests", ".gd")
	var broken: Array = []
	for path: String in scripts:
		var script := load(path) as Script
		if script == null or not script.can_instantiate():
			broken.append(path)
	_check(scripts.size() > 100 and broken.is_empty(), "kompilują się wszystkie skrypty (%d) %s" % [scripts.size(), broken])

	var data := _files("res://data", ".tres")
	_check(data.size() > 0 and data.all(func(p: String) -> bool: return load(p) != null), "wczytują się wszystkie dane (%d plików .tres)" % data.size())

	var scenes := _files("res://scenes", ".tscn") + _files("res://tests", ".tscn")
	var bad_scenes: Array = []
	for path: String in scenes:
		var packed := load(path) as PackedScene
		if packed == null or not packed.can_instantiate():
			bad_scenes.append(path)
	_check(bad_scenes.is_empty(), "wczytują się wszystkie sceny (%d) %s" % [scenes.size(), bad_scenes])
	_check(ResourceLoader.exists(ProjectSettings.get_setting("application/run/main_scene")), "scena startowa gry istnieje")

	# Lekkie sceny: postawić w drzewie, kilka klatek, usunąć.
	var built: Array = []
	for path: String in _files("res://scenes", ".tscn"):
		if BUILT_ELSEWHERE.has(path):
			continue
		var node := (load(path) as PackedScene).instantiate()
		add_child(node)
		await _frames(3)
		node.queue_free()
		await _frames(1)
		built.append(path.get_file())
	_check(built.size() >= 5, "lekkie sceny stają i znikają bez błędów: %s" % [built])

	# Każda dosłowna ścieżka res:// w kodzie istnieje (przeniesiony albo usunięty plik = cichy błąd w grze).
	var re := RegEx.new()
	re.compile("\"(res://[^\"%]+)\"")
	var missing: Array = []
	var count := 0
	for path: String in scripts:
		for m in re.search_all(FileAccess.get_file_as_string(path)):
			var target := m.get_string(1)
			count += 1
			if OPTIONAL.has(target):
				continue
			if not FileAccess.file_exists(target) and not DirAccess.dir_exists_absolute(target) and not ResourceLoader.exists(target):
				missing.append("%s -> %s" % [path.get_file(), target])
	_check(count > 50 and missing.is_empty(), "każda ścieżka res:// w kodzie istnieje (%d odwołań) %s" % [count, missing])

	GameState.reset()
	GameState.save_path = GameState.SAVE_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	if _failures == 0:
		print("TESTY OK")
	else:
		printerr("TESTY: %d błędów" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


## Pliki z rozszerzeniem w katalogu i podkatalogach (bez katalogów z .gdignore).
func _files(dir: String, ext: String) -> Array:
	var out := []
	if FileAccess.file_exists(dir + "/.gdignore"):
		return out
	for sub in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir + "/" + sub, ext))
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(ext):
			out.append(dir + "/" + f)
	return out


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		printerr("  FAIL ", label)
