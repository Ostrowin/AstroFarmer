extends Node
## Test pętli M1 na prawdziwej scenie: sadzenie → podlewanie → cykle → zbiór.
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_farm_loop.tscn
## (scena, nie --script: w trybie --script autoloady nie są widoczne przy kompilacji)

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var state: Node = get_node_or_null("/root/GameState")
	_check(state != null, "autoload GameState dostępny")
	if state == null:
		_finish()
		return
	state.new_game()
	# Najazdy testuje test_base_defense; tutaj wyłączone, żeby nie ruszały upraw.
	state.raid_pressure = -100000

	var farm := Farm.new()
	add_child(farm)
	var soil := StaticBody3D.new()
	soil.add_to_group("soil")
	add_child(soil)
	var rock := StaticBody3D.new()
	rock.add_to_group("obstacle")
	add_child(rock)

	var voidberry := PlantCatalog.get_plant(&"voidberry")
	var crystal := PlantCatalog.get_plant(&"crystal_bloom")
	var here := Vector3.ZERO
	var spot := Vector3(1, 0, 0)

	# Reguły sadzenia i powody odmowy.
	_check(farm.placement_problem(voidberry, spot, Vector3.UP, soil, here) == "", "można sadzić na glebie")
	_check(farm.placement_problem(voidberry, spot, Vector3.UP, rock, here) == "Can't plant here", "skała to nie gleba")
	_check(farm.placement_problem(voidberry, spot, Vector3(0.7, 0.7, 0), soil, here) == "Too steep", "za stromo")
	_check(farm.placement_problem(voidberry, Vector3(9, 0, 0), Vector3.UP, soil, here) == "Too far", "za daleko")

	var plant := farm.plant_seed(voidberry, spot)
	_check(plant != null, "posadzono Voidberry")
	_check(state.get_resource(&"seed_voidberry") == 1, "zużyto 1 nasiono")
	_check(farm.placement_problem(voidberry, spot + Vector3(0.3, 0, 0), Vector3.UP, soil, here) == "Occupied", "siatka: pole zajęte")
	_check(plant.global_position.x == 1.5 and plant.global_position.z == 0.5, "roślina na środku pola siatki")
	_check(farm.placement_problem(voidberry, spot + Vector3(1.0, 0, 0), Vector3.UP, soil, here) == "", "sąsiednie pole wolne")
	_check(state.farm.size() == 1, "farma zapisana w GameState")

	# Bez wody nie rośnie.
	state.advance_cycle()
	_check(plant.stage == 0, "bez wody nie rośnie")
	_check(plant.is_thirsty(), "roślina spragniona")

	# Z wodą rośnie aż do dojrzałości.
	_check(plant.water(), "podlano")
	state.advance_cycle()
	_check(plant.stage == 1, "etap 2 po podlaniu")
	plant.water()
	state.advance_cycle()
	_check(plant.is_ripe(), "dojrzała po 2 podlanych cyklach")
	_check(not plant.is_thirsty(), "dojrzała nie potrzebuje wody")

	# Zbiór daje owoce i nasiona.
	var gained := farm.harvest(plant)
	_check(gained.get(&"voidberry", 0) >= 2, "zebrano owoce Voidberry")
	_check(gained.get(&"seed_voidberry", 0) >= 1, "zebrano nasiona")
	_check(farm.plant_count() == 0, "roślina usunięta po zbiorze")

	# Crystal Bloom: bez wody, ale 2 cykle na etap.
	var bloom := farm.plant_seed(crystal, Vector3(-2, 0, 0))
	state.advance_cycle()
	_check(bloom.stage == 0 and bloom.progress == 1, "Crystal Bloom rośnie wolno")
	state.advance_cycle()
	_check(bloom.stage == 1, "Crystal Bloom etap 2 po 2 cyklach bez wody")

	# Zapis i odtworzenie farmy.
	var saved: Array = state.farm.duplicate(true)
	farm.load_from_state()
	await get_tree().process_frame
	_check(farm.plant_count() == 1, "farma odtworzona z zapisu")
	_check(saved.size() == 1 and int(saved[0]["stage"]) == 1, "zapisany etap rośliny")

	# Honeybell (nasiona od Bonepickera): model z Blendera w 3 etapach, dzwonki świecą nocą, plon to miód.
	var honeybell := PlantCatalog.get_plant(&"honeybell")
	_check(honeybell != null and honeybell.harvest_item == &"honey" and honeybell.night_glow, "Honeybell: uprawa z miodem, świeci nocą")
	var glowing := 0
	for stage in 3:
		var model := PlantVisuals.build(honeybell, stage)
		if model.get_node_or_null("Stage") == null:
			glowing = -99
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			for i in (mi as MeshInstance3D).mesh.get_surface_count():
				var mat := (mi as MeshInstance3D).get_active_material(i) as BaseMaterial3D
				if stage == 2 and mat and mat.emission_enabled:
					glowing += 1
		model.free()
	_check(glowing > 0, "Honeybell: trzy etapy modelu, dojrzałe dzwonki świecą")
	_check(PlantCatalog.item_name(&"honey") == "Honey" and PlantCatalog.item_name(&"seed_honeybell") == "Honeybell Seeds", "nazwy: Honey, Honeybell Seeds")
	# Bone Meal: bez projektu nie ma przepisu; z projektem 2 Old Bones = 2 Bone Meal.
	var recipe := Recipes.get_recipe(&"bone_meal")
	_check(not recipe.is_empty() and Recipes.problem(recipe).begins_with("Plan"), "Bone Meal w warsztacie wymaga projektu")
	state.add_upgrade(&"plan_bone_meal")
	state.add_resource(&"old_bones", 2)
	_check(Recipes.craft(&"bone_meal") and state.get_resource(&"bone_meal") == 2 and state.get_resource(&"old_bones") == 0, "z projektem: 2 Old Bones = 2 Bone Meal")
	# Z Bone Meal Honeybell dojrzewa po jednym podlanym cyklu zamiast dwóch.
	state.add_resource(&"seed_honeybell", 2)
	var bell := farm.plant_seed(honeybell, Vector3(3, 0, 0))
	var bell2 := farm.plant_seed(honeybell, Vector3(3, 0, 2))
	_check(bell != null and bell2 != null, "posadzono Honeybell")
	_check(farm.bone_meal(bell) and bell.bone_fed and state.get_resource(&"bone_meal") == 1, "Bone Meal na Honeybell")
	_check(not farm.bone_meal(bell), "drugi raz Bone Meal nie działa")
	bell.water()
	bell2.water()
	state.advance_cycle()
	_check(bell.is_ripe() and bell2.stage == 1, "z Bone Meal rośnie dwa razy szybciej (%d vs %d)" % [bell.stage, bell2.stage])
	_check(state.knows(&"bone_meal", "use"), "użycie Bone Meal odkrywa fakt w bazie danych")
	var fed: Array = state.farm.filter(func(e: Dictionary) -> bool: return bool(e.get("bone_fed", false)))
	_check(fed.size() == 1, "Bone Meal zapisany przy roślinie")
	var honey: Dictionary = farm.harvest(bell)
	_check(int(honey.get(&"honey", 0)) >= 2, "zbiór Honeybell daje miód (%d)" % int(honey.get(&"honey", 0)))
	_check(Meals.can_cook(Meals.get_meal(&"honey_tea"), {&"honey": state.get_resource(&"honey")}), "z miodu da się ugotować Honey Tea")
	# Pasek: drugie naciśnięcie slotu nasion przełącza na nasiona spoza paska, które są w magazynie.
	var bar := PlayerInteraction.new()
	var seed_slot := 4
	var fert_slot := 6
	_check(bar.slot_value(seed_slot) == &"mistbloom", "slot 5: domyślnie Mistbloom")
	_check(bar.cycle_variant(seed_slot) and bar.slot_value(seed_slot) == &"honeybell", "slot 5 przełącza na Honeybell (mamy nasiona)")
	_check(bar.slot_title(seed_slot) == "Honeybell" and bar.slot_icon(seed_slot) == &"seed_honeybell", "tytuł i ikona slotu po przełączeniu")
	bar.cycle_variant(seed_slot)
	_check(bar.slot_value(seed_slot) == &"mistbloom", "kolejne naciśnięcie wraca do Mistbloom")
	_check(bar.cycle_variant(fert_slot) and bar.slot_value(fert_slot) == &"bone_meal" and bar.slot_title(fert_slot) == "Bone Meal", "slot nawozu przełącza na Bone Meal")
	bar.free()

	# Uprawy z Mroźnych Szczytów drogą gracza: nasiona na pasku, sadzenie, warunek sąsiada, zbiór, plecak wyprawy.
	state.add_resource(&"seed_heater_bloom", 1)
	state.add_resource(&"seed_thermal_pepper", 2)
	var peaks_bar := PlayerInteraction.new()
	var on_bar: Array[StringName] = []
	for i in 8:
		peaks_bar.cycle_variant(seed_slot)
		on_bar.append(peaks_bar.slot_value(seed_slot))
	peaks_bar.free()
	_check(on_bar.has(&"heater_bloom") and on_bar.has(&"thermal_pepper"), "nasiona Heater Bloom i Thermal Pepper na pasku w bazie")
	var hot_bloom := farm.plant_seed(PlantCatalog.get_plant(&"heater_bloom"), Vector3(-7, 0, 9))
	var hot_pepper := farm.plant_seed(PlantCatalog.get_plant(&"thermal_pepper"), Vector3(-7, 0, 11))
	var lonely := farm.plant_seed(PlantCatalog.get_plant(&"thermal_pepper"), Vector3(-7, 0, 19))
	state.add_resource(&"fertilizer", 1)
	_check(not farm.fertilize(lonely) and state.get_resource(&"fertilizer") == 1, "nawóz nie omija warunku sąsiada i się nie marnuje")
	for i in 2:
		for crop: Plant in [hot_bloom, hot_pepper, lonely]:
			crop.water()
		state.advance_cycle()
	_check(hot_bloom.is_ripe() and hot_pepper.is_ripe() and lonely.stage == 0, "Thermal Pepper rośnie tylko obok Heater Blooma (%d, sam: %d)" % [hot_pepper.stage, lonely.stage])
	var bulbs: Dictionary = farm.harvest(hot_bloom)
	var pods: Dictionary = farm.harvest(hot_pepper)
	_check(int(bulbs.get(&"warm_bulb", 0)) >= 1 and int(pods.get(&"thermal_pepper", 0)) >= 2, "zbiór: Warm Bulb i Thermal Pepper")
	_check(ExpeditionPrep.OPTIONS.any(func(o: Dictionary) -> bool: return o["id"] == &"thermal_pepper"), "Thermal Pepper z bazy da się zabrać na wyprawę")
	(farm.get("_plants") as Array).erase(lonely)
	lonely.queue_free()

	# Rice Paddy (projekt od Bogmaw Eldera): poletko na siatce, ryż rośnie sam (bez wody), zbiór pod E.
	var paddy_recipe := Recipes.get_recipe(&"rice_paddy")
	_check(not paddy_recipe.is_empty() and Recipes.problem(paddy_recipe).begins_with("Plan"), "Rice Paddy w warsztacie wymaga projektu")
	state.add_upgrade(&"plan_rice_paddy")
	state.add_resource(&"bog_iron", 2)
	state.add_resource(&"crystal", 2)
	_check(Recipes.craft(&"rice_paddy") and state.get_resource(&"rice_paddy") == 1, "z projektem: 2 Bog Iron + 2 kryształy = Rice Paddy")
	var paddy_spot := Vector3(-2, 0, 2)
	_check(farm.paddy_problem(paddy_spot, Vector3.UP, soil, here) == "", "poletko da się postawić na glebie")
	var paddy := farm.place_paddy(paddy_spot)
	_check(paddy != null and paddy.stage == 0 and state.get_resource(&"rice_paddy") == 0, "postawiono Rice Paddy (siewki)")
	_check(farm.placement_problem(voidberry, paddy_spot, Vector3.UP, soil, here) == "Occupied", "pole z poletkiem zajęte")
	state.advance_cycle()
	state.advance_cycle()
	_check(paddy.is_ripe(), "ryż dojrzewa po 2 cyklach bez podlewania")
	var saved_paddy: Array = state.structures.filter(func(e: Dictionary) -> bool: return e.get("id") == "rice_paddy")
	_check(saved_paddy.size() == 1 and int(saved_paddy[0]["stage"]) == RicePaddy.RIPE, "poletko i etap ryżu w zapisie")
	var rice_got := farm.use_paddy(paddy)
	_check(rice_got >= RicePaddy.YIELD.x and state.get_resource(&"rice") == rice_got and paddy.stage == 0, "zbiór daje ryż (%d), poletko zaczyna od siewek" % rice_got)
	_check(state.knows(&"rice", "harvest") and state.knows(&"rice", "place"), "poletko i zbiór odkrywają fakty")
	farm.load_from_state()
	await get_tree().process_frame
	_check(farm.paddies().size() == 1, "poletko odtworzone z zapisu")
	_check(farm.use_paddy(farm.paddies()[0]) == -1 and state.get_resource(&"rice_paddy") == 1, "E na niedojrzałym poletku zabiera je do magazynu")
	# Rice Bowl: danie z ryżu, +40 max zdrowia.
	state.add_resource(&"rice", 2)
	var bowl := Meals.get_meal(&"rice_bowl")
	_check(not bowl.is_empty() and float(bowl.get("health", 0)) == 40.0 and bowl["effect"] == "vitality", "Rice Bowl w kuchni: +40 max zdrowia")
	_check(state.cook_meal(&"rice_bowl") and state.knows(&"rice", "cook"), "ugotowanie Rice Bowl odkrywa fakt")
	var bar2 := PlayerInteraction.new()
	_check(bar2.cycle_variant(9) and bar2.slot_value(9) == &"rice_paddy" and bar2.slot_title(9) == "Rice Paddy", "slot 10 przełącza kłodę na Rice Paddy")
	bar2.free()

	_finish()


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
