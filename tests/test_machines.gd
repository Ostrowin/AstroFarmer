extends Node
## Maszyny farmy: dron nawadniający z dokiem i Mushroom Log. Traktor usunięty z gry 2026-12-28, zostaje test starego zapisu.
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_machines.tscn

const TEST_SAVE := "user://test_machines_save.json"

var _failures := 0
var _farm: Farm


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_path = TEST_SAVE
	GameState.new_game()
	GameState.raid_pressure = -100000
	_build_world()
	await _test_dock()
	await _test_drone_watering()
	await _test_drone_refill()
	_test_dock_removal()
	_test_old_tractor_save()
	await _test_mushroom_log()
	Engine.time_scale = 1.0
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	GameState.save_path = GameState.SAVE_PATH
	_finish()


## Płaska gleba 100×100 m i staw (woda, nie gleba) w punkcie (8, 0, 0).
func _build_world() -> void:
	var soil := StaticBody3D.new()
	soil.add_to_group("soil")
	var ground := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	ground.shape = box
	ground.position.y = -0.5
	soil.add_child(ground)
	add_child(soil)
	var pond := StaticBody3D.new()
	pond.add_to_group("water")
	var water := CollisionShape3D.new()
	var disc := CylinderShape3D.new()
	disc.radius = 2.0
	disc.height = 0.2
	water.shape = disc
	pond.add_child(water)
	add_child(pond)
	pond.global_position = Vector3(8, 0, 0)
	_farm = Farm.new()
	add_child(_farm)
	await get_tree().physics_frame


func _test_dock() -> void:
	GameState.add_resource(&"crystal", 3)
	_check(Recipes.craft(&"drone") and GameState.get_resource(&"drone_dock") == 1, "warsztat robi drona z doku")
	var spot := Vector3(0.5, 0, 0.5)
	_check(_farm.dock_problem(spot, Vector3.UP, _soil(), Vector3.ZERO) == "", "dok można postawić na glebie")
	var dock := _farm.place_dock(spot)
	_check(dock != null and _farm.dock_count() == 1 and GameState.get_resource(&"drone_dock") == 0, "dok postawiony, magazyn pusty")
	_check(dock.drone != null and dock.drone.water == WateringDrone.TANK, "dok ma drona z pełnym zbiornikiem")
	_check(_farm.dock_problem(spot, Vector3.UP, _soil(), Vector3.ZERO) == "No drone docks", "bez doku w magazynie: odmowa")
	GameState.add_resource(&"seed_voidberry", 1)
	_check(_farm.placement_problem(PlantCatalog.get_plant(&"voidberry"), spot, Vector3.UP, _soil(), Vector3.ZERO) == "Occupied", "pole doku jest zajęte")
	var saved := GameState.structures.filter(func(e: Dictionary) -> bool: return e["id"] == "drone_dock")
	_check(saved.size() == 1, "dok w zapisie budowli")
	GameState.from_dict(GameState.to_dict())
	_farm.load_from_state()
	await get_tree().physics_frame
	_check(_farm.dock_count() == 1 and _farm.docks()[0].drone != null, "dok i dron wracają po wczytaniu")


## Mushroom Log (od Sporekinów): stawianie, grzyb co cykl (max 3), zbiór, zapis, Mushroom Stew.
func _test_mushroom_log() -> void:
	Engine.time_scale = 1.0
	var spot := Vector3(-6.5, 0, -6.5)
	_check(_farm.log_problem(spot, Vector3.UP, _soil(), spot) == "No mushroom logs", "bez kłody w magazynie: odmowa")
	GameState.add_resource(&"mushroom_log", 1)
	_check(_farm.log_problem(spot, Vector3.UP, _soil(), spot) == "", "kłodę można postawić na glebie")
	var log := _farm.place_log(spot)
	_check(log != null and log.mushrooms == 0 and GameState.get_resource(&"mushroom_log") == 0, "kłoda postawiona")
	for i in 4:
		GameState.advance_cycle()
	_check(log.mushrooms == MushroomLog.MAX, "grzyby rosną co cykl, najwyżej %d" % MushroomLog.MAX)
	var saved := GameState.structures.filter(func(e: Dictionary) -> bool: return e["id"] == "mushroom_log")
	_check(saved.size() == 1 and int(saved[0]["mushrooms"]) == MushroomLog.MAX, "kłoda i grzyby w zapisie")
	GameState.from_dict(GameState.to_dict())
	_farm.load_from_state()
	await get_tree().physics_frame
	var logs := _farm.logs()
	_check(logs.size() == 1 and logs[0].mushrooms == MushroomLog.MAX, "kłoda wraca po wczytaniu z grzybami")
	var before := GameState.get_resource(&"mushroom")
	_check(_farm.use_log(logs[0]) == MushroomLog.MAX and GameState.get_resource(&"mushroom") == before + MushroomLog.MAX, "zbiór daje grzyby")
	_check(_farm.use_log(logs[0]) == -1 and GameState.get_resource(&"mushroom_log") == 1 and _farm.logs().is_empty(), "pusta kłoda wraca do magazynu")
	var stew := Meals.get_meal(&"stew")
	_check(Meals.can_cook(stew, {&"mushroom": 2}), "z grzybów da się ugotować Mushroom Stew")


func _test_drone_watering() -> void:
	Engine.time_scale = 6.0
	GameState.add_resource(&"seed_voidberry", 1)
	var plant := _farm.plant_seed(PlantCatalog.get_plant(&"voidberry"), Vector3(4.5, 0, 2.5))
	var can := GameState.get_resource(&"water")
	_check(plant != null and plant.is_thirsty(), "nowa roślina jest spragniona")
	var drone := _farm.docks()[0].drone
	await _wait_until(func() -> bool: return not plant.is_thirsty(), 12.0)
	_check(not plant.is_thirsty(), "dron podlał roślinę")
	_check(drone.water == WateringDrone.TANK - 1, "podlanie zużyło wodę drona")
	_check(GameState.get_resource(&"water") == can, "konewka gracza nietknięta")
	await _wait_until(func() -> bool: return drone.state == WateringDrone.State.DOCKED, 12.0)
	_check(drone.state == WateringDrone.State.DOCKED, "bez pracy dron wraca na dok")
	GameState.add_resource(&"seed_voidberry", 1)
	var far := _farm.plant_seed(PlantCatalog.get_plant(&"voidberry"), Vector3(30.5, 0, 0.5))
	await _wait_frames(60)
	_check(far != null and far.is_thirsty() and drone.state == WateringDrone.State.DOCKED, "roślina poza zasięgiem zostaje dla gracza")


func _test_drone_refill() -> void:
	var drone := _farm.docks()[0].drone
	drone.water = 0
	GameState.add_resource(&"seed_voidberry", 1)
	var plant := _farm.plant_seed(PlantCatalog.get_plant(&"voidberry"), Vector3(-2.5, 0, 1.5))
	var visited_pond := false
	var deadline := Time.get_ticks_msec() + 20000
	while plant.is_thirsty() and Time.get_ticks_msec() < deadline:
		await get_tree().physics_frame
		if drone.state == WateringDrone.State.REFILL:
			visited_pond = true
	_check(visited_pond, "z pustym zbiornikiem dron leci do stawu")
	_check(not plant.is_thirsty() and drone.water == WateringDrone.TANK - 1, "po tankowaniu podlewa dalej")


func _test_dock_removal() -> void:
	var dock := _farm.docks()[0]
	var drone := dock.drone
	_farm.remove_dock(dock)
	_check(_farm.dock_count() == 0 and GameState.get_resource(&"drone_dock") == 1, "zdjęty dok wraca do magazynu")
	_check(drone.is_queued_for_deletion(), "dron znika z dokiem")


## Stary zapis z traktorem wczytuje się, a magazyn zostaje taki, jaki był.
func _test_old_tractor_save() -> void:
	GameState.resources[&"seed_voidberry"] = 7
	GameState.resources[&"crystal"] = 4
	var old := GameState.to_dict()
	old["machines"] = {"tractor": {"x": 12.0, "z": -4.0, "yaw": 0.5}, "probe": {"x": 1.0, "z": 2.0}}
	GameState.from_dict(old)
	_check(not GameState.machines.has("tractor") and GameState.machines.has("probe"), "stary zapis: traktor pominięty, reszta maszyn zostaje")
	_check(GameState.get_resource(&"seed_voidberry") == 7 and GameState.get_resource(&"crystal") == 4, "stary zapis: magazyn bez zmian")
	_check(not (GameState.to_dict()["machines"] as Dictionary).has("tractor"), "nowy zapis nie ma już traktora")
	GameState.machines.clear()


# --- Pomocnicze --------------------------------------------------------------

func _soil() -> Node:
	return get_tree().get_first_node_in_group("soil")


func _wait_until(condition: Callable, seconds: float) -> void:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await get_tree().physics_frame


func _wait_frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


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
