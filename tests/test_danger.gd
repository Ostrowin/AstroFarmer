extends Node
## Danger: co 5 minut wyprawy +1 poziom i +15% obrażeń od wrogów. Rośnie tylko z czasem; pogoda i tempo reżysera
## się nie zmieniają, a walka z bossem trzyma poziom ze swojego początku.
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_danger.tscn

const EXPEDITION := preload("res://scenes/levels/expedition_meadow.tscn")
const TEST_SAVE := "user://test_danger_save.json"
## Obrażenia od środowiska i odbity pocisk gracza: plik -> ile razy wolno zawołać take_damage wprost na graczu.
## Atak nowego wroga ma wołać Player.take_enemy_damage albo ForestCreature._hurt.
const ENVIRONMENT := {
	"falling_serac.gd": 1, "glacier_shift.gd": 1, "thin_ice.gd": 1, "peaks_expedition.gd": 1,
	"peaks_stage2.gd": 1, "prism_warden.gd": 1,
}

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_path = TEST_SAVE
	_test_clock()
	_test_sources()
	await _test_expedition()
	await _test_meal()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	GameState.save_path = GameState.SAVE_PATH
	if _failures == 0:
		print("TESTY OK")
	else:
		printerr("TESTY: %d błędów" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _test_clock() -> void:
	var run := RunState.new()
	var seen: Array[int] = []
	run.danger_level_changed.connect(func(l: int) -> void: seen.append(l))
	run.add_danger_time(299.0)
	_check(run.danger_level() == 0 and is_equal_approx(run.enemy_damage_mult(), 1.0), "4:59: poziom 0, zwykłe obrażenia")
	run.add_danger_time(1.0)
	_check(run.danger_level() == 1 and is_equal_approx(run.enemy_damage_mult(), 1.15), "5 min: poziom 1, +15%")
	run.add_danger_time(150.0)
	_check(is_equal_approx(run.danger_progress(), 0.5) and seen == [1], "7,5 min: pół paska, jeden sygnał")
	run.add_danger_time(450.0)
	_check(run.danger_level() == 3 and is_equal_approx(run.enemy_damage_mult(), 1.45), "15 min: poziom 3, +45%")
	run.add_danger_time(5100.0)
	_check(run.danger_level() == 20 and is_equal_approx(run.enemy_damage_mult(), 4.0), "100 min: poziom 20, bez górnego limitu")


## Żaden atak wroga nie omija mnożnika.
func _test_sources() -> void:
	var regex := RegEx.create_from_string("(player|victim)\\.take_damage\\(|\"take_damage\"")
	var bad: Array[String] = []
	for file in DirAccess.get_files_at("res://scripts/expedition"):
		if not file.ends_with(".gd"):
			continue
		var count := regex.search_all(FileAccess.get_file_as_string("res://scripts/expedition/" + file)).size()
		if count != int(ENVIRONMENT.get(file, 0)):
			bad.append("%s: %d" % [file, count])
	_check(bad.is_empty(), "ataki wrogów idą przez take_enemy_damage %s" % [bad])


func _test_expedition() -> void:
	GameState.new_game()
	GameState.unlock_biome_level(GameState.START_BIOME, 2)
	var run := GameState.start_run({}, {"level": 2})
	var level := _spawn()
	await _frames(3)
	var player := level.get_node("Player") as Player
	var hud := level.get_node("HUD") as ExpeditionHud
	var world := level.get_node("Level") as Node3D
	_check(run.level == 2 and run.danger_time < 10.0, "łąka II zaczyna od zera")
	var before := run.danger_time
	await get_tree().create_timer(1.0).timeout
	_check(run.danger_time > before + 0.5, "Danger rośnie z czasem")

	# Zdarzenia: zebranie rzadkiej rzeczy.
	var rare := Pickup.new()
	rare.setup(Pickup.entry_for(&"sample_glowmoss", 1))
	world.add_child(rare)
	rare.global_position = player.global_position + Vector3(0, 0, 1)
	var interaction := player.interaction as ExpeditionInteraction
	interaction.set("_target", {"collider": rare, "position": rare.global_position})
	before = run.danger_time
	interaction.call("_interact")
	_check(run.count(&"sample_glowmoss") == 1 and is_equal_approx(run.danger_time, before), "rzadkie znalezisko nie podnosi Danger")

	# Drapieżnik jest wyłączony, żeby nie gryzł w trakcie pomiarów.
	for n in world.get_children():
		if n is Creature or n is Critter:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	player.set_physics_process(false)
	var sky := level.get("day_night") as DayNight
	var weather: Dictionary = (sky.get("_weather_to") as Dictionary).duplicate()
	var health := player.health
	run.add_danger_time(RunState.DANGER_LEVEL_SECONDS * 2.0 - run.danger_time)
	await get_tree().create_timer(0.5).timeout
	_check(player.health == health and sky.get("_weather_to") == weather, "Danger 2: pogoda bez zmian, burza nie rani")
	_check((hud.get("_danger_label") as Label).text == "Danger 2", "HUD pokazuje poziom")

	# Cios, pocisk, kałuża i środowisko na poziomie 2 (+30%).
	var enemy := Rotling.new()
	world.add_child(enemy)
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	_heal(player)
	enemy.call("_hurt", player, 10.0)
	_near(100.0 - player.health, 13.0, "cios 10 zabiera 13")
	enemy.queue_free()
	_heal(player)
	var bone := BoneThrow.new()
	bone.damage = 14.0
	world.add_child(bone)
	bone.launch(player.global_position + Vector3(0, 1.2, 3), player.global_position + Vector3(0, 1.0, 0), 0.2)
	await _frames(20)
	_near(100.0 - player.health, 18.2, "rzucona kość 14 zabiera 18,2")
	_heal(player)
	var cloud := ToxicCloud.new()
	world.add_child(cloud)
	cloud.set_process(false)
	cloud.global_position = player.global_position
	cloud._process(1.0)
	_near(100.0 - player.health, cloud.damage_per_second * 1.3, "sekunda w chmurze: +30%")
	cloud.queue_free()
	_heal(player)
	player.take_damage(10.0)
	_near(100.0 - player.health, 10.0, "środowisko bez mnożnika")

	# Walka z bossem trzyma poziom z początku.
	var here := player.global_position
	var far := here + Vector3(200, 0, 0)
	level.call("_track_fights", {&"boss": here})
	run.add_danger_time(RunState.DANGER_LEVEL_SECONDS * 2.0)
	level.call("_track_fights", {&"boss": here})
	_check(run.danger_level() == 4 and run.fight_level == 2 and is_equal_approx(run.enemy_damage_mult(), 1.3), "długa walka: siła z początku (poziom 2)")
	level.call("_track_fights", {&"boss": far})
	_check(run.fight_level == 2, "chwila daleko nie kończy walki")
	level.set("_fight_away", 10.0)
	level.call("_track_fights", {&"boss": far})
	_check(run.fight_level == -1 and is_equal_approx(run.enemy_damage_mult(), 1.6), "10 s daleko: walka skończona")
	level.call("_track_fights", {&"boss": here})
	_check(run.fight_level == 4, "powrót: boss dostaje bieżący poziom")
	level.call("_track_fights", {})
	_check(run.fight_level == -1, "śmierć bossa kończy walkę")
	hud.show_boss("Boss", 0.5, 4)
	_check((hud.get("_boss_badge") as Control).visible and (hud.get("_boss_badge_label") as Label).text == "Danger 4", "HUD: poziom przy nazwie bossa")
	hud.hide_boss()

	var director := SpawnDirector.new()
	_check(is_equal_approx(director.rate(), SpawnDirector.CREDIT_RATE), "reżyser nie przyspiesza z Danger")
	director.free()

	run.add_danger_time(RunState.DANGER_LEVEL_SECONDS * 20.0)
	await get_tree().create_timer(0.3).timeout
	_check(not bool(level.get("_ending")), "wyprawa nie ma limitu czasu")
	level.queue_free()
	await _frames(2)
	GameState.finish_run(false)


func _test_meal() -> void:
	GameState.new_game()
	GameState.add_resource(&"mist_fruit", 1)
	var run := GameState.start_run({}, {"meal": &"brew"})
	var level := _spawn()
	await _frames(2)
	var before := run.danger_time
	level._process(10.0)
	_near(run.danger_time - before, 5.0, "Mist Brew: Danger rośnie dwa razy wolniej")
	level.queue_free()
	await _frames(2)
	GameState.finish_run(false)


func _spawn() -> Node:
	var level := EXPEDITION.instantiate()
	level.set("return_scene", "")
	add_child(level)
	return level


func _heal(player: Player) -> void:
	player.health = 100.0
	player.set("_hurt_cooldown", 0.0)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _near(value: float, want: float, label: String) -> void:
	_check(absf(value - want) < 0.05, "%s (%.2f)" % [label, value])


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		printerr("  FAIL ", label)
