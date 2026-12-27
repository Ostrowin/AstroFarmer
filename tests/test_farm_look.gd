extends Node
## Nowa ziemia i trawa farmy (FarmLook): stary wygląd bez zmian, nowy włącza się i wyłącza w locie,
## trawa omija ścieżkę, pole, staw, budynki i zajęte pola, a sadzenie działa jak dotąd.
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_farm_look.tscn

const SEED := 4242

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_path = "user://test_farm_look_land.json"
	GameState.new_game(SEED)
	GameState.save_game()
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await _frames(5)
	var look := main.get_node("FarmLook") as FarmLook
	var farm := main.get_node("Farm") as Farm
	var dn := main.get("day_night") as DayNight
	var valley := main.get_node("Valley") as Node3D
	var bio := valley.get_node("Bioluminescence") as Bioluminescence
	var shrubs := valley.get_node("ShrubScatter") as Node3D
	var mats := _ground_materials(valley)
	var hut := valley.get_node("Hut") as StaticBody3D
	var shapes := hut.find_children("*", "CollisionShape3D", true, false).size()

	dn.set_look_new(false)
	await _frames(5)
	_check(not look.active and not look.has_grass(), "stary wygląd: nic nowego nie powstaje")
	_check(mats.size() > 0 and mats.all(func(m: Material) -> bool: return m.resource_path.ends_with("ground_valley.tres")), "stary wygląd: stara ziemia")
	_check(shrubs.visible and _old_grass_visible(bio), "stary wygląd: stara trawa i krzewy")

	dn.set_look_new(true)
	await _frames(12)
	_check(look.active and look.has_grass(), "nowy wygląd: trawa powstała")
	mats = _ground_materials(valley)
	_check(mats.size() > 0 and mats.all(func(m: Material) -> bool: return (m as ShaderMaterial).shader == FarmLook.GROUND), "nowy wygląd: nowa ziemia")
	_check(not shrubs.visible and not _old_grass_visible(bio), "nowy wygląd: bez starej trawy i krzewów")

	var model := hut.get_node("FarmModel") as Node3D
	_check(model.visible and not (hut.get_node("Model") as Node3D).visible and not (hut.get_node("LampLight") as Node3D).visible, "nowy wygląd: nowa chatka zamiast starej")
	_check(hut.find_children("*", "CollisionShape3D", true, false).size() == shapes and hut.is_in_group("codex"), "chatka: ta sama kolizja i baza wiedzy")
	var lamps := model.find_children("*", "OmniLight3D", true, false)
	var power := func() -> float: return lamps.reduce(func(sum: float, l: OmniLight3D) -> float: return sum + (l.light_energy if l.visible else 0.0), 0.0)
	dn.drive_clock = false
	GameState.time_of_day = 0.42
	await _frames(3)
	_check(lamps.size() == 2 and power.call() == 0.0, "chatka: w dzień lampy zgaszone")
	GameState.time_of_day = 0.93
	await _frames(3)
	_check(power.call() > 1.5, "chatka: nocą lampy świecą (%.1f)" % power.call())

	var pod := valley.get_node("LandingPod") as LandingPod
	var visual := pod.find_child("Rocket", true, false).get_parent() as Node3D
	var rocket := visual.get_node("Rocket") as Node3D
	var hatch := rocket.get_node("Hatch") as Node3D
	_check(rocket.is_visible_in_tree() and not (visual.get_node("Capsule") as Node3D).visible, "nowy wygląd: nowa rakieta zamiast kapsuły")
	_check(absf(hatch.rotation.x - LandingPod.HATCH_OPEN) < 0.01, "rakieta: właz otwarty")
	var space := main.get_viewport().world_3d.direct_space_state
	# Farmer (promień 0,4 m) dochodzi do włazu, a statecznik go zatrzymuje.
	var stands := func(at: Vector3) -> Array:
		var query := PhysicsShapeQueryParameters3D.new()
		var body := CapsuleShape3D.new()
		body.radius = 0.4
		body.height = 1.7
		query.shape = body
		query.collision_mask = 1
		query.transform.origin = at
		return space.intersect_shape(query).map(func(hit: Dictionary) -> Object: return hit["collider"])
	var walk := func(angle: float, r: float) -> Array:
		return (stands.call(pod.global_position + Basis(Vector3.UP, angle) * Vector3(0, 1.1, r)) as Array).filter(func(o: Object) -> bool: return o == pod)
	var turn := hatch.rotation.y
	_check(range(14, 32).all(func(r: int) -> bool: return (walk.call(turn, r * 0.1) as Array).is_empty()), "rakieta: droga do włazu wolna")
	_check(range(4).all(func(i: int) -> bool: return not (walk.call(turn + (i + 0.5) * TAU / 4.0, 2.0) as Array).is_empty()), "rakieta: cztery stateczniki zatrzymują")
	pod.land(0.3)
	_check(visual.position.y > 30.0 and absf(hatch.rotation.x) < 0.01, "lądowanie: rakieta wysoko, właz zamknięty")
	await get_tree().create_timer(1.6).timeout
	_check(absf(visual.position.y) < 0.01 and absf(hatch.rotation.x - LandingPod.HATCH_OPEN) < 0.02 and absf(hatch.rotation.y - turn) < 0.01, "lądowanie: rakieta stoi, właz się otworzył")

	var gate := valley.get_node("ExpeditionGate") as StaticBody3D
	var gate_model := gate.get_node("FarmModel") as Node3D
	var solid := func() -> int: return gate.find_children("*", "CollisionShape3D", true, false).filter(func(c: CollisionShape3D) -> bool: return not c.disabled).size()
	_check(gate_model.visible and not (gate.get_node("Model") as Node3D).visible and not (gate.get_node("Glow") as Node3D).visible, "nowy wygląd: nowa brama zamiast starej")
	_check(gate.is_in_group("gate") and gate.has_node("CollisionPortal") and solid.call() == 6, "brama: wyprawa i portal bez zmian, łapy mają kolizję")
	var portal_light := gate_model.find_children("*", "OmniLight3D", true, false)[0] as OmniLight3D
	var at_night := portal_light.light_energy
	GameState.time_of_day = 0.42
	await _frames(3)
	_check(portal_light.visible and portal_light.light_energy > 0.3 and at_night > portal_light.light_energy * 3.0, "brama: portal świeci nocą, w dzień słabo")
	# Farmer stoi na stopniu (0,45 m): łapy go zatrzymują, a przed portalem jest wolne miejsce.
	_check([-1.0, 1.0].all(func(side: float) -> bool: return (stands.call(gate.global_position + Vector3(2.5 * side, 1.4, 0.6)) as Array).has(gate)), "brama: obie łapy zatrzymują")
	_check(range(6, 40).all(func(z: int) -> bool: return not (stands.call(gate.global_position + Vector3(0, 1.4, z * 0.1)) as Array).has(gate)), "brama: droga do portalu wolna")
	# Farmer podchodzi od ścieżki do samego portalu i patrzy na niego: promień trafia w bramę z zasięgu 5 m.
	var ray := PhysicsRayQueryParameters3D.create(Vector3(0, 1.6, -10.0), Vector3(0, 1.6, -14.0), 1)
	_check(space.intersect_ray(ray).get("collider") == gate, "brama: da się jej użyć od ścieżki")

	var bench := valley.get_node("Workbench") as StaticBody3D
	var bench_model := bench.get_node("FarmModel") as Node3D
	var bench_old := func() -> Array: return bench.get_children().filter(func(c: Node) -> bool: return c is Node3D and not c is CollisionShape3D and c != bench_model)
	var gear := bench_model.get_node("Gear") as Node3D
	var wrench := bench.get_node("CollisionWrench") as CollisionShape3D
	_check(bench_model.visible and bench_old.call().size() == 1 and not bench_old.call()[0].visible, "nowy wygląd: nowy warsztat zamiast starego")
	_check(bench.is_in_group("workbench") and not wrench.disabled, "warsztat: receptury bez zmian, klucz ma kolizję")
	_check((stands.call(bench.to_global(Vector3(-2.1, 1.1, 0.3))) as Array).has(bench), "warsztat: klucz zatrzymuje")
	_check(range(10, 30).all(func(z: int) -> bool: return not (stands.call(bench.to_global(Vector3(0, 1.1, z * 0.1))) as Array).has(bench)), "warsztat: dojście od przodu wolne")
	# Prawdziwe podejście: farmer przed stołem celuje w niego i naciska E.
	var player := main.get_node("Player") as Player
	var interaction := player.find_children("*", "PlayerInteraction", true, false)[0] as PlayerInteraction
	var opened := [0]
	interaction.workbench_used.connect(func() -> void: opened[0] += 1)
	player.global_position = bench.to_global(Vector3(0, 0.05, 2.2))
	var yaw := bench.global_rotation.y
	(player.get_node("CameraPivot") as Node3D).global_rotation.y = yaw
	(player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(-8.0)
	await _frames(6)
	interaction._interact()
	_check(opened[0] == 1 and player.global_position.distance_to(bench.global_position) < 3.0, "warsztat: da się podejść i otworzyć")
	var angle := gear.rotation.z
	await _frames(20)
	_check(gear.rotation.z != angle, "warsztat: zębatka się kręci")
	var bench_lamp := bench_model.find_children("*", "OmniLight3D", true, false)[0] as OmniLight3D
	var bench_day := bench_lamp.visible
	GameState.time_of_day = 0.93
	await _frames(3)
	_check(not bench_day and bench_lamp.visible, "warsztat: lampa świeci tylko nocą")
	GameState.time_of_day = 0.42

	var roots := _home_tufts(look)
	_check(roots.size() > 5000, "trawa przy domu (%d kęp)" % roots.size())
	var on_path := 0
	var on_field := 0
	var in_pond := 0
	var in_hut := 0
	for p: Vector2 in roots:
		on_path += 1 if look.path_edge(p) < 0.0 else 0
		on_field += 1 if FarmLook.FIELD.grow(-0.05).has_point(p) else 0
		in_pond += 1 if p.distance_to(Vector2(8, 5)) < 2.4 else 0
		in_hut += 1 if Rect2(-9.7, -4.7, 3.4, 3.4).has_point(p) else 0
	_check(on_path == 0 and on_field > 300 and in_pond == 0 and in_hut == 0,
		"trawa omija ścieżkę, staw i chatkę, a rośnie na dawnym polu (ścieżka %d, pole %d, staw %d, chatka %d)" % [on_path, on_field, in_pond, in_hut])

	# Sadzenie poza polem, w trawie.
	var cell := Vector2i(-6, 4)
	_check(not look.is_cell_taken(cell) and farm.soil_at(cell), "wolne pole z trawą nadaje się do sadzenia")
	var id: StringName = PlantCatalog.all_ids()[0]
	var data := PlantCatalog.get_plant(id)
	GameState.add_resource(data.seed_item(), 1)
	var plant := farm.plant_seed(data, Farm.cell_center(cell))
	_check(plant != null and look.is_cell_taken(cell), "po posadzeniu trawa znika z pola")
	_check(not look.is_cell_taken(cell + Vector2i(1, 0)), "sąsiednie pole zostaje wolne")
	_check(look.is_cell_low(cell + Vector2i(1, 1)) and not look.is_cell_low(cell + Vector2i(2, 0)), "tuż przy uprawie trawa jest niska")
	GameState.add_resource(&"drone_dock", 1)
	var dock := farm.place_dock(Farm.cell_center(cell + Vector2i(3, 0)))
	_check(look.is_cell_taken(cell + Vector2i(3, 0)), "pod dokiem nie ma trawy")
	farm.remove_dock(dock)
	_check(not look.is_cell_taken(cell + Vector2i(3, 0)), "po zabraniu doku trawa wraca")

	# Uprawy: nowe modele, stan rośliny w shaderze, mutacje, chwyt Snappera.
	var saved_farm := GameState.farm
	var list := []
	for i in CropLook.IDS.size():
		for stage in 3:
			list.append(_crop_entry(CropLook.IDS[i], Vector2i(12 + i * 2, -20 - stage * 2), stage))
	list.append(_crop_entry(&"voidberry", Vector2i(30, -20), 2, "giant"))
	list.append(_crop_entry(&"voidberry", Vector2i(30, -22), 2, "glowing"))
	GameState.farm = list
	farm.load_from_state()
	await _frames(3)
	var last := CropLook.IDS.size() * 3  # za etapami: Giant i Glowing
	var crops: Array[Plant] = []
	crops.assign(farm.plants().filter(func(p: Plant) -> bool: return p.data.id in CropLook.IDS))
	_check(crops.size() == last + 2 and crops.all(func(p: Plant) -> bool: return _is_new_crop(p)), "uprawy: gatunki z CropLook w trzech etapach mają nowy model")
	_check(PlantCatalog.all_ids().all(func(crop: StringName) -> bool: return crop in CropLook.IDS), "uprawy: każdy gatunek z katalogu ma nowy model")
	_check(crops.all(func(p: Plant) -> bool: return is_equal_approx(_crop_value(p, &"ripe"), 1.0 if p.is_ripe() else 0.0)), "uprawy: złota krawędź tylko u dojrzałych")
	var dry := crops[0]
	_check(_crop_value(dry, &"dry") == 1.0 and _crop_value(crops[3], &"dry") == 0.0, "uprawy: sucha zwisa, Crystal Bloom nie wysycha")
	GameState.add_resource(&"water", 1)
	farm.water_plant(dry)
	await get_tree().create_timer(1.6).timeout
	_check(_crop_value(dry, &"dry") == 0.0 and is_equal_approx(dry.get("_soil").get_instance_shader_parameter(&"wet"), 1.0), "uprawy: po podlaniu podnosi się, a ziemia jest mokra")
	_check(crops.all(func(p: Plant) -> bool: return (p.get("_soil").get_active_material(0) as ShaderMaterial).shader.resource_path.ends_with("farm_crop_soil.gdshader")), "uprawy: nowa ziemia pod rośliną")
	var berry := func(p: Plant) -> float: return (p.get("_crop")[0] as MeshInstance3D).mesh.get_aabb().get_volume()
	_check(berry.call(crops[last]) > berry.call(crops[2]) * 1.2 and (crops[last].find_child("Stage", true, false) as Node3D).scale.x > 1.1, "uprawy: Giant ma większy owoc")
	var night_light := crops[last + 1].find_child("NightLight", true, false) as OmniLight3D
	var day_dark := not night_light.visible
	GameState.time_of_day = 0.93
	await _frames(3)
	_check(day_dark and night_light.visible, "uprawy: Glowing daje światło tylko nocą")
	GameState.time_of_day = 0.42
	var snapper := crops[8]
	snapper.call("_snap")
	await get_tree().create_timer(0.14).timeout
	var closed := _crop_value(snapper, &"claw_open")
	await get_tree().create_timer(0.9).timeout
	_check(closed < 0.1 and absf(_crop_value(snapper, &"claw_open") - PlantVisuals.CLAW_OPEN) < 0.02, "Snapper: pazury chwytają i się otwierają")
	# Boomshroom: kapelusz rozchyla się z bliskością gracza, a wybucha jak dotąd z 1,7 m.
	var boom := crops[11]
	var mist := crops[14]
	_check(boom.data.id == &"boomshroom" and mist.data.id == &"mistbloom" and mist.get("_orbs") != null, "Mistbloom: krople krążą")
	var calm := _crop_value(boom, &"heat") if (boom.get("_crop")[0] as MeshInstance3D).get_instance_shader_parameter(&"heat") != null else 0.0
	player.global_position = boom.global_position + Vector3(0, 0.05, 2.9)
	await get_tree().create_timer(0.4).timeout
	var near := _crop_value(boom, &"heat")
	var quiet: bool = boom.get("_snap_cooldown") <= 0.0
	_check(calm == 0.0 and near > 0.4 and near < 0.9 and quiet, "Boomshroom: z 3 m rozchylony, jeszcze nie wybucha (%.2f)" % near)
	player.global_position = boom.global_position + Vector3(0, 0.05, 1.5)
	await _frames(3)
	_check(boom.get("_snap_cooldown") > 2.0, "Boomshroom: wybucha z tej samej odległości co dotąd")
	await get_tree().create_timer(0.5).timeout
	_check(_crop_value(boom, &"heat") < 0.35, "Boomshroom: po wybuchu się zamyka")
	player.global_position = Vector3(0, 0.05, 5)
	boom.puff()
	Outline.apply(snapper, true)
	_check((snapper.get("_crop")[0] as MeshInstance3D).material_overlay == (snapper.get("_crop")[0] as MeshInstance3D).get_meta(&"outline"), "uprawy: obwódka idzie za kształtem rośliny")
	Outline.apply(snapper, false)
	_check((snapper.get("_crop")[0] as MeshInstance3D).material_overlay == null, "uprawy: obwódka znika")
	await get_tree().create_timer(0.7).timeout
	_check((boom.get("_cap") as Node3D).scale.is_equal_approx(Vector3.ONE), "Boomshroom: kapelusz wraca po wybuchu")

	dn.set_look_new(false)
	await _frames(5)
	_check(not CropLook.active and crops.all(func(p: Plant) -> bool: return not _is_new_crop(p) and (p.get("_soil") as MeshInstance3D).material_override != null)
		and is_equal_approx(dry.get("_soil").get_instance_shader_parameter(&"wet"), 1.0), "powrót do starego: stare uprawy, ten sam stan ziemi")
	GameState.farm = saved_farm
	mats = _ground_materials(valley)
	_check(mats.all(func(m: Material) -> bool: return m.resource_path.ends_with("ground_valley.tres")), "powrót do starego: stara ziemia")
	_check(shrubs.visible and _old_grass_visible(bio) and not (look.get_node("Grass") as Node3D).visible, "powrót do starego: stara trawa")
	_check(not model.visible and (hut.get_node("Model") as Node3D).visible and (hut.get_node("LampLight") as Node3D).visible, "powrót do starego: stara chatka")
	_check(not rocket.is_visible_in_tree() and (visual.get_node("Capsule") as Node3D).is_visible_in_tree()
		and (walk.call(turn + TAU / 8.0, 2.2) as Array).is_empty(), "powrót do starego: stara kapsuła, bez kolizji stateczników")

	_check(not gate_model.visible and (gate.get_node("Model") as Node3D).visible and (gate.get_node("Glow") as Node3D).visible and solid.call() == 4, "powrót do starego: stara brama")

	_check(not bench_model.visible and bench_old.call()[0].visible and wrench.disabled, "powrót do starego: stary warsztat")

	main.queue_free()
	await _frames(3)
	if _failures == 0:
		print("TESTY OK")
	else:
		printerr("TESTY: %d błędów" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _crop_entry(id: StringName, cell: Vector2i, stage: int, mutation := "") -> Dictionary:
	var p := Farm.cell_center(cell)
	return {"id": String(id), "x": p.x, "y": 0.0, "z": p.z, "stage": stage, "mutation": mutation}


func _is_new_crop(plant: Plant) -> bool:
	var parts: Array = plant.get("_crop")
	return not parts.is_empty() and (parts[0] as MeshInstance3D).is_inside_tree()


func _crop_value(plant: Plant, param: StringName) -> float:
	return (plant.get("_crop")[0] as MeshInstance3D).get_instance_shader_parameter(param)


func _ground_materials(valley: Node3D) -> Array:
	return valley.get_node("Hills").find_children("*", "MeshInstance3D", true, false) \
		.map(func(m: MeshInstance3D) -> Material: return m.material_override).filter(func(m: Material) -> bool: return m != null)


func _old_grass_visible(bio: Bioluminescence) -> bool:
	for child in bio.get_children():
		if child is MultiMeshInstance3D and (child as MultiMeshInstance3D).visible:
			return true
	return false


## Miejsca kęp przy domu. Z listy, nie z MultiMesh: bez okna karta graficzna jest atrapą i nie oddaje pozycji.
func _home_tufts(look: FarmLook) -> PackedVector2Array:
	var out := PackedVector2Array()
	for list: Array in look.home_tufts().values():
		for tuft: Array in list:
			var p := (tuft[0] as Transform3D).origin
			out.append(Vector2(p.x, p.z))
	return out


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		printerr("  FAIL ", label)
