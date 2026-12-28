extends Node
## Scenariusz wyprawy na prawdziwej scenie: świat, drapieżnik, ogłuszenie,
## pułapka Snappera, Danger bez burzy i limitu czasu, porażka i udana ewakuacja.
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_expedition.tscn

const EXPEDITION := preload("res://scenes/levels/expedition_meadow.tscn")
const TEST_SAVE := "user://test_expedition_save.json"

const EXPEDITION_SCRIPT := preload("res://scripts/expedition/expedition.gd")
var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_path = TEST_SAVE

	# --- Wyprawa 1: porażka -------------------------------------------------
	GameState.new_game()
	GameState.add_resource(&"seed_snapper", 2)
	GameState.start_run({&"seed_snapper": 2})
	var exp1 := _spawn_expedition()
	await _frames(3)

	var level := exp1.get_node("Level")
	var pickups := level.get_children().filter(func(n: Node) -> bool: return n is Pickup and not (n as Pickup).night_only)
	var night_pickups := level.get_children().filter(func(n: Node) -> bool: return n is Pickup and (n as Pickup).night_only)
	var bushes := level.get_children().filter(func(n: Node) -> bool: return n is WildBush)
	var creatures := level.get_children().filter(func(n: Node) -> bool: return n is Creature)
	_check(pickups.size() == EXPEDITION_SCRIPT.PICKUP_COUNT + 1, "%d znajdziek + 1 ulepszenie (jest %d)" % [EXPEDITION_SCRIPT.PICKUP_COUNT, pickups.size()])
	_check(night_pickups.size() == EXPEDITION_SCRIPT.NIGHT_PICKUP_COUNT, "%d nocnych znajdziek (jest %d)" % [EXPEDITION_SCRIPT.NIGHT_PICKUP_COUNT, night_pickups.size()])
	_check(bushes.size() == level.get_node("BushSpots").get_child_count() and bushes.size() >= 20, "dzikie krzewy na każdym miejscu (jest %d)" % bushes.size())
	_check(creatures.size() == 1, "1 drapieżnik")

	# Teren: wzgórza wokół płaskiego środka, środek ma zwykłą podłogę.
	var hills := level.get_node("Hills") as TerrainRing
	_check(hills.height_at(0, 0) == 0.0 and hills.height_at(50, -50) == 0.0, "środek łąki płaski")
	_check(hills.height_at(0, -hills.ridge) > 8.0, "grzbiet wzgórz wyraźnie wyżej")
	_check(hills.flat_half >= 175.0 and hills.flat_half <= 200.0, "łąka ma ok. 380 m boku (płaski środek do %d m)" % int(hills.flat_half))
	_check_spots(level, hills)
	var space: PhysicsDirectSpaceState3D = (exp1 as Node3D).get_world_3d().direct_space_state
	var hit_mid: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(10, 30, 0), Vector3(10, -5, 0)))
	_check(not hit_mid.is_empty() and (hit_mid["collider"] as Node).name == "Ground", "na środku promień trafia w podłogę")
	var slope_z := -(hills.flat_half + hills.collision_extent) * 0.5
	var hit_slope: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0, 60, slope_z), Vector3(0, -5, slope_z)))
	_check(not hit_slope.is_empty() and (hit_slope["collider"] as Node).is_in_group("terrain") and hit_slope["position"].y > 0.5, "zbocze ma kolizję")
	# Droga do lądowiska: słup światła nad latarnią i znacznik na HUD.
	var beacon := level.get_node("EvacBeacon") as Node3D
	_check(beacon.get_node_or_null("EvacBeam") is EvacBeam, "nad latarnią świeci słup światła")
	var marker := (exp1.get_node("HUD") as ExpeditionHud).beacon_marker
	var walker := exp1.get_node("Player") as Player
	_check(marker != null and marker.mode() == "hidden", "przy latarni znacznik schowany")
	var start_pos := walker.global_position
	# Bez fizyki gracza: w tym miejscu może stać losowa skała albo drzewo i wypchnąć go o metr lub więcej.
	walker.set_physics_process(false)
	walker.global_position = beacon.global_position + Vector3(120, 0, -90)
	await _frames(2)
	_check(marker.mode() != "hidden" and absf(marker.distance() - 150.0) < 1.0, "z daleka znacznik pokazuje %d m" % int(marker.distance()))
	walker.global_position = start_pos
	walker.set_physics_process(true)
	await _frames(1)
	var creature := creatures[0] as Creature
	_check(creature.state == Creature.State.SLEEP, "drapieżnik śpi na poziomie Danger 0")

	GameState.run.add_danger_time(RunState.DANGER_LEVEL_SECONDS)
	await _frames(2)
	_check(creature.state == Creature.State.WANDER, "Danger 1: drapieżnik patroluje")

	creature.stun(0.5)
	_check(creature.state == Creature.State.STUNNED, "ogłuszacz: drapieżnik ogłuszony")
	await get_tree().create_timer(0.7).timeout
	_check(creature.state == Creature.State.FLEE, "po ogłuszeniu ucieka")

	var trap := TrapPlant.new()
	level.add_child(trap)
	trap.global_position = creature.global_position
	await get_tree().create_timer(TrapPlant.GROW_TIME + 0.4).timeout
	_check(creature.state == Creature.State.TRAPPED, "Snapper łapie drapieżnika")

	var player := exp1.get_node("Player") as Player
	GameState.run.add_danger_time(RunState.DANGER_LEVEL_SECONDS * 5.0)
	creature.process_mode = Node.PROCESS_MODE_DISABLED  # sam czas, bez ugryzień
	await _frames(2)
	var health_before := player.health
	await get_tree().create_timer(1.0).timeout
	_check(player.health == health_before and not bool(exp1.get("_ending")), "Danger 6: bez burzy, wyprawa trwa")

	var report1: Array = []
	exp1.finished.connect(func(r: Dictionary) -> void: report1.append(r))
	player.take_damage(500.0)
	await get_tree().create_timer(1.5).timeout
	_check(report1.size() == 1 and not report1[0]["success"], "Kondycja 0 = porażka")
	_check(report1.size() == 1 and report1[0]["lost"].get(&"seed_snapper", 0) == 2, "porażka: wyposażenie przepada")
	_check(GameState.pending_cycles == 1, "porażka też zużywa cykl")
	exp1.queue_free()
	await _frames(2)

	# --- Wyprawa 2: udana ewakuacja -----------------------------------------
	GameState.add_resource(&"voidberry", 1)
	GameState.start_run({&"voidberry": 1})
	GameState.run.add_item(&"crystal", 2)
	var exp2 := _spawn_expedition()
	await _frames(3)
	var creature2: Creature = exp2.get_node("Level").get_children().filter(func(n: Node) -> bool: return n is Creature)[0]
	var boom := BoomPlant.new()
	exp2.get_node("Level").add_child(boom)
	boom.global_position = creature2.global_position + Vector3(1.5, 0, 0)
	await get_tree().create_timer(BoomPlant.GROW_TIME + 0.3).timeout
	_check(creature2.state == Creature.State.STUNNED, "rzucony Boomshroom ogłusza drapieżnika w zasięgu")
	var report2: Array = []
	exp2.finished.connect(func(r: Dictionary) -> void: report2.append(r))
	exp2.call("_start_evac")
	await get_tree().create_timer(6.2).timeout
	_check(report2.size() == 1 and report2[0]["success"], "ewakuacja po 5 s na lądowisku = sukces")
	_check(GameState.get_resource(&"crystal") == 2 and GameState.get_resource(&"voidberry") == 1, "sukces: łup i wyposażenie w magazynie")
	exp2.queue_free()
	await _frames(2)

	# --- Powrót do bazy: cykle z wypraw rozliczone, rośliny urosły ----------
	GameState.farm = [{"id": "voidberry", "x": 0.0, "y": 0.0, "z": -1.0, "stage": 0, "progress": 0, "watered": true}]
	_check(GameState.pending_cycles == 2 and GameState.cycle == 0, "przed powrotem: 2 cykle czekają")
	var base := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(base)
	await _frames(2)
	_check(GameState.cycle == 2 and GameState.pending_cycles == 0, "baza rozlicza cykle z wypraw")
	_check(int(GameState.farm[0]["stage"]) == 1, "podlana roślina urosła raz, bez wody stoi")
	_check(GameState.last_run_report.is_empty(), "raport pokazany i wyczyszczony")
	base.queue_free()
	await _frames(1)

	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	GameState.save_path = GameState.SAVE_PATH
	if _failures == 0:
		print("TESTY OK")
	else:
		printerr("TESTY: %d błędów" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


## Każde miejsce na rzecz do zebrania leży na płaskim, między ścianami i nie w skale ani drzewie; osiem miejsc na brzegu też.
func _check_spots(level: Node, hills: TerrainRing) -> void:
	var wall := absf((level.get_node("Bounds/East") as Node3D).position.x)
	var space: PhysicsDirectSpaceState3D = (level as Node3D).get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.4
	query.shape = ball
	query.collision_mask = 1
	for group in ["PickupSpots", "BushSpots", "ArtifactSpots", "Places"]:
		var spots := level.get_node(group).get_children()
		var buried := []
		var blocked := []
		for spot: Node3D in spots:
			var p := spot.global_position
			if hills.height_at(p.x, p.z) != 0.0 or maxf(absf(p.x), absf(p.z)) > wall - 5.0:
				buried.append(spot.name)
			query.transform = Transform3D(Basis(), Vector3(p.x, 0.9, p.z))
			if not space.intersect_shape(query, 1).is_empty():
				blocked.append(spot.name)
		_check(buried.is_empty(), "%s: wszystkie na płaskim i między ścianami (%d) %s" % [group, spots.size(), buried])
		_check(blocked.is_empty(), "%s: nic ich nie zasłania %s" % [group, blocked])
	_check(level.get_node("Places").get_child_count() == 8, "osiem miejsc na brzegu mapy")


func _spawn_expedition() -> Node:
	var expedition := EXPEDITION.instantiate()
	expedition.set("return_scene", "")
	add_child(expedition)
	return expedition


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		printerr("  FAIL ", label)
