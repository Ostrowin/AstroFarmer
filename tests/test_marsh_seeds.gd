extends "res://tests/test_marsh.gd"
## @slow (pomijany przez tests/run_tests.ps1 -Quick)
## Generator Bagien Mgieł na wielu ziarnach świata: czy na każdej mapie mieści się wszystko (teren, kurhan, arena
## z wolnym brzegiem, olbrzymy z korzeniami-mostami, łęgi pijawek, czaple, głębiny, gniazdo Bonepickera).
## Te same sprawdzenia układu mapy co w tests/test_marsh.tscn (_check_map), bez walk i chodzenia.
## Wypisuje ziarna, przy których coś się nie zmieściło, z nazwą sprawdzenia.
## Uruchom (domyślnie 30 ziaren od 1; inne: `-- seeds=100 from=500`):
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_marsh_seeds.tscn

const SEEDS := 30

## Etykiety nieudanych sprawdzeń bieżącego ziarna.
var _seed_fails: Array[String] = []


func _run() -> void:
	var count := SEEDS
	var first := 1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("seeds="):
			count = int(arg.trim_prefix("seeds="))
		elif arg.begins_with("from="):
			first = int(arg.trim_prefix("from="))
	GameState.save_path = "user://test_marsh_seeds.json"
	var bad := {}  # ziarno -> nieudane sprawdzenia
	var started := Time.get_ticks_msec()
	for world in range(first, first + count):
		GameState.new_game(world)
		GameState.start_run({}, {"biome": &"marsh"})
		var marsh := MARSH.instantiate()
		marsh.set("return_scene", "")
		add_child(marsh)
		await _frames(3)
		_seed_fails.clear()
		_check_map(marsh)
		var titans := marsh.get_node("Level/Titans") as MarshTitans
		if _seed_fails.is_empty():
			print("  ok   ziarno %d (olbrzymy: %d)" % [world, titans.titans.size()])
		for label in _seed_fails:
			printerr("  FAIL ziarno %d: %s" % [world, label])
		if not _seed_fails.is_empty():
			bad[world] = _seed_fails.duplicate()
		marsh.queue_free()
		await _frames(2)
	print("  (%d ziaren w %.0f s)" % [count, (Time.get_ticks_msec() - started) / 1000.0])
	if bad.is_empty():
		print("GENERATOR OK: wszystko mieści się na %d/%d mapach (ziarna %d-%d)" % [count, count, first, first + count - 1])
		print("TESTY OK")
	else:
		printerr("GENERATOR: %d/%d map bez problemów; nie mieści się przy ziarnach: %s" % [count - bad.size(), count, bad.keys()])
		printerr("TESTY: %d błędów" % bad.size())
	get_tree().quit(1 if not bad.is_empty() else 0)


## Bez wypisywania udanych sprawdzeń: zbiera nieudane dla bieżącego ziarna.
func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		_seed_fails.append(label)
