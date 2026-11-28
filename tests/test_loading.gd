extends Node
## Ekran wczytywania: klatki pikselowej roślinki (PixelSprout) i zmiana sceny przez LevelLoader.
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_loading.tscn

const TARGET := "res://tests/_loading_target.tscn"

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_sprout()
	await _test_loader()
	_finish()


func _test_sprout() -> void:
	var sprout := PixelSprout.new()
	var t0 := Time.get_ticks_usec()
	for step in 65:
		sprout.render(step / 64.0, sin(step * 0.7))
	print("  PixelSprout: %.1f ms na klatkę" % ((Time.get_ticks_usec() - t0) / 1000.0 / 65.0))
	var start: Image = sprout.render(0.0).color
	var bloom: Dictionary = sprout.render(1.0)
	_check(start.get_width() == PixelSprout.W and start.get_height() == PixelSprout.H, "klatka ma stały rozmiar")
	_check(_opaque_above(start, 38) == 0 and _opaque_above(start, PixelSprout.H) > 0, "na starcie tylko grudka z nasionkiem")
	_check(_opaque_above(bloom.color, 12) > 0, "w rozkwicie roślinka sięga góry")
	_check(_opaque_above(bloom.glow, 14) > 0, "kwiat świeci")
	var a: Image = sprout.render(0.5, 0.3).color
	var b: Image = sprout.render(0.5, 0.3).color
	_check(a.get_data() == b.get_data(), "ta sama faza daje tę samą klatkę")
	_check(a.get_data() != (sprout.render(0.5, -0.3).color as Image).get_data(), "kołysanie zmienia klatkę")


func _test_loader() -> void:
	# test przestaje być bieżącą sceną, więc zmiana sceny go nie usunie
	get_tree().current_scene = null
	LevelLoader.go(TARGET, "Test")
	_check(LevelLoader.active(), "ekran wczytywania startuje")
	LevelLoader.go("res://scenes/main.tscn")
	var loader := get_tree().root.get_node_or_null("LevelLoader")
	_check(loader != null and loader.get("_path") == TARGET, "drugie wywołanie w trakcie nic nie zmienia")
	await LevelLoader.wait()
	var scene := get_tree().current_scene
	_check(scene != null and scene.scene_file_path == TARGET, "wczytany poziom jest bieżącą sceną")
	_check(not LevelLoader.active(), "ekran znika, gdy poziom gotowy")
	_check(not get_tree().root.disable_3d, "3D włączone z powrotem")
	_check(int(LevelLoader.last_stats.get("frames", 0)) > 0, "w czasie budowy poziomu ekran dostaje klatki")
	await get_tree().process_frame
	_check(get_tree().root.get_node_or_null("LevelLoader") == null, "ekran usunięty z drzewa")
	if scene:
		scene.queue_free()
	await get_tree().process_frame


func _opaque_above(image: Image, y_max: int) -> int:
	var n := 0
	for y in mini(y_max, image.get_height()):
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.0:
				n += 1
	return n


func _finish() -> void:
	if _failures == 0:
		print("TESTY OK")
	else:
		printerr("TESTY: %d błędów" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		printerr("  FAIL ", label)
