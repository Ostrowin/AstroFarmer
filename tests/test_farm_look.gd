extends Node
## Nowa ziemia i trawa farmy (FarmLook): stary wygląd bez zmian, nowy włącza się i wyłącza w locie,
## trawa omija ścieżkę, pole, staw, budynki i zajęte pola, a sadzenie działa jak dotąd.
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_farm_look.tscn

const SEED := 4242
const LAKE_CELL := Vector2i(12, 110)

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_path = "user://test_farm_look_land.json"
	GameState.new_game(SEED)
	# Stary zapis: gracz miał rzeczy tam, gdzie teraz jest jezioro.
	GameState.farm = [_crop_entry(&"voidberry", LAKE_CELL, 1), _crop_entry(&"voidberry", LAKE_CELL + Vector2i(3, 0), 2), _crop_entry(&"voidberry", Vector2i(3, -6), 1)]
	GameState.structures = [_crop_entry(&"drone_dock", LAKE_CELL + Vector2i(-4, 0), 0), _crop_entry(&"mushroom_log", LAKE_CELL + Vector2i(-8, 0), 0).merged({"mushrooms": 2}),
		_crop_entry(&"rice_paddy", LAKE_CELL + Vector2i(-12, 0), RicePaddy.RIPE), _crop_entry(&"cryo_pylon", LAKE_CELL + Vector2i(0, 5), 0)]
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

	_check(farm.placed().size() == 7, "stary wygląd: rzeczy gracza stoją na miejscu jeziora")
	var stock := func(id: StringName) -> int: return GameState.get_resource(id)
	var ids: Array[StringName] = [&"seed_voidberry", &"drone_dock", &"mushroom_log", &"mushroom", &"rice_paddy", &"rice", &"cryo_pylon"]
	var had := ids.map(stock)
	dn.set_look_new(true)
	await _frames(12)
	await _check_lake(main, valley, farm, look, ids, had)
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
		in_pond += 1 if p.distance_to(FarmLake.SPRING) < 0.95 or LakeShape.from_water(p) < 0.0 else 0
		in_hut += 1 if Rect2(-9.7, -4.7, 3.4, 3.4).has_point(p) else 0
	_check(on_path == 0 and on_field > 300 and in_pond == 0 and in_hut == 0,
		"trawa omija ścieżkę, wodę i chatkę, a rośnie na dawnym polu (ścieżka %d, pole %d, woda %d, chatka %d)" % [on_path, on_field, in_pond, in_hut])

	await _check_flora(main, valley, farm, look, roots)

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

	# Stary zapis: rzeczy gracza stoją tam, gdzie w nowym układzie rosną drzewa, skały i mała flora.
	await _check_room(farm, look, valley)

	await _check_machines(farm, look, dn)
	await _check_night(valley, look, dn)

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
	_check(_nature_on(valley, true) and not (valley.get_node("FarmFlora") as Node3D).visible and not (valley.get_node("FarmHorizon") as Node3D).visible, "powrót do starego: stare drzewa, skały i góry")
	_check(get_tree().get_nodes_in_group("water").size() == 7 and (valley.get_node("Pond") as Node3D).visible and not (valley.get_node("FarmLake") as Node3D).visible
		and _body_at(Vector3(8, 0, 5)) == valley.get_node("Pond"), "powrót do starego: stawy z wodą, bez jeziora")
	var old_tree := valley.get_node("Trees/Mushroom1") as Node3D
	var gone := (valley.get_node("FarmFlora") as FarmFlora).items[3]["at"] as Vector2
	_check(_body_at(old_tree.global_position) == old_tree and not _is_flora(_body_at(Vector3(gone.x, 0, gone.y))), "powrót do starego: kolizje starych drzew, bez nowych")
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


## Jezioro i źródło (FarmLake): małe stawy znikają, wodę biorą konewka i dron, a rzeczy gracza wracają do magazynu.
func _check_lake(main: Node, valley: Node3D, farm: Farm, look: FarmLook, ids: Array[StringName], had: Array) -> void:
	var lake := valley.get_node("FarmLake") as FarmLake
	var surface := lake.get_node("Lake") as Node3D
	var spring := lake.get_node("Spring") as Node3D
	var water := get_tree().get_nodes_in_group("water")
	_check(lake.visible and water.size() == 2 and surface in water and spring in water, "jezioro: woda jest tylko w jeziorze i źródle")
	_check(["Pond", "Pond2", "Pond3", "Pond4", "Pond5", "Pond6", "Pond7"].all(func(n: String) -> bool: return not (valley.get_node(n) as Node3D).visible), "jezioro: siedem małych stawów znika")
	var now := ids.map(func(id: StringName) -> int: return GameState.get_resource(id))
	var back := range(ids.size()).map(func(i: int) -> int: return now[i] - had[i])
	_check(farm.placed().size() == 1 and back[0] >= 1 and back.slice(1, 4) == [1, 1, 2] and back[4] == 1 and back[5] > 0 and back[6] == 1, "stary zapis: rzeczy z jeziora wracają do magazynu %s" % [back])
	_check(GameState.farm.size() == 1 and GameState.structures.is_empty(), "stary zapis: zostaje tylko uprawa przy domu")
	_check(main.get_node_or_null("Tractor") == null, "traktora nie ma na farmie")
	# Każde pole wody i plaży: nic się nie posadzi, trawa nie rośnie, żadne drzewo ani skała z gajów tam nie stoi.
	var wet := 0
	var dry := 0
	for x in range(-120, 122, 3):
		for y in range(60, 190, 3):
			var p := Vector2(x + 0.5, y + 0.5)
			if LakeShape.from_water(p) < -1.0:
				wet += 1
				if farm.soil_at(Vector2i(x, y)) or not look.is_cell_rooted(Vector2i(x, y)):
					dry += 1
	_check(wet > 1500 and dry == 0, "jezioro: na wodzie nic nie urośnie (%d pól, złych %d)" % [wet, dry])
	var flora := valley.get_node("FarmFlora") as FarmFlora
	_check(flora.items.all(func(i: Dictionary) -> bool: return LakeShape.from_water(i["at"]) > float(i["radius"])), "jezioro: żadne drzewo ani skała z gajów nie stoi w wodzie")
	_check(FarmFlora.GLADES.size() == 6 and FarmFlora.GLADES.all(func(g: Array) -> bool: return LakeShape.from_water(g[0]) > float(g[1])), "jezioro: sześć polan poza wodą")
	# Ścieżka od domu do plaży jest wolna i prowadzi do wody.
	var space := main.get_viewport().world_3d.direct_space_state
	var walker := PhysicsShapeQueryParameters3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.7
	walker.shape = capsule
	walker.collision_mask = 1 | FarmLake.SHORE
	var points: Array = FarmLook.LAKE_PATH[0]
	var stopped := []
	for i in points.size() - 1:
		for k in 20:
			var p := (points[i] as Vector2).lerp(points[i + 1], k / 20.0)
			if LakeShape.from_water(p) < 0.0:
				break  # koniec ścieżki schodzi już pod wodę
			walker.transform.origin = Vector3(p.x, 1.3, p.y)
			for hit in space.intersect_shape(walker):
				stopped.append((hit["collider"] as Node).name)
	_check(stopped.is_empty() and look.path_edge(points[2]) < 0.0, "ścieżka nad jezioro wolna %s" % [stopped])
	# Farmer idzie do wody: moczy buty i staje, nie wchodzi na środek jeziora.
	var player := main.get_node("Player") as Player
	var enabled := player.input_enabled
	player.input_enabled = false
	player.global_position = Vector3(5.2, 0.4, 66.0)
	for i in 150:
		player.velocity = Vector3(0, -3, 6)
		player.move_and_slide()
		await get_tree().physics_frame
	var deep := LakeShape.from_water(Vector2(player.global_position.x, player.global_position.z))
	_check(deep < 0.0 and deep > -2.0 and player.global_position.y < 0.6, "jezioro: farmer staje przy brzegu (%.1f m w wodzie)" % -deep)
	var shallow := player.global_position
	for spot: Vector2 in [LakeShape.CENTER + FarmLake.ISLAND, LakeShape.CENTER + Vector2(40, 5)]:
		player.global_position = Vector3(spot.x, 2.5, spot.y)
		await _frames(3)
		_check(LakeShape.from_water(Vector2(player.global_position.x, player.global_position.z)) > 0.0, "jezioro: farmer z wyspy i ze środka wraca na plażę")
	player.global_position = shallow
	# Konewka: celowanie w taflę zza niewidzialnego brzegu i w misę źródła trafia w wodę.
	var aim := func(from: Vector3, to: Vector3) -> Object: return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, PlayerInteraction.RAY_MASK)).get("collider")
	var eye := player.global_position + Vector3(0, 1.7, 0)
	_check(aim.call(eye, eye + Vector3(0, -2.2, 3.0)) == surface, "jezioro: da się nabrać wody")
	_check(aim.call(Vector3(6.0, 1.7, 7.0), Vector3(8.0, 0.4, 5.0)) == spring, "źródło: da się nabrać wody")
	var drone := WateringDrone.new()
	add_child(drone)
	drone.global_position = Vector3(3, 2, 0)
	_check((drone.call("_pond_point") as Vector3).distance_to(spring.global_position) < 1.5, "źródło: dron tankuje przy domu")
	drone.free()
	player.global_position = Vector3(0, 0.05, 5)
	player.input_enabled = enabled


## Drzewa, skały i flora (FarmFlora): stare znikają z kolizją, nowe jej mają tyle, ile trzeba, a drogi i polany są wolne.
func _check_flora(main: Node, valley: Node3D, farm: Farm, look: FarmLook, tufts: PackedVector2Array) -> void:
	var flora := valley.get_node("FarmFlora") as FarmFlora
	var solids := flora.items.filter(func(i: Dictionary) -> bool: return i["solid"])
	var trees := flora.items.filter(func(i: Dictionary) -> bool: return i["kind"] in FarmFlora.TREES)
	_check(flora.visible and trees.size() > 380 and trees.size() < 600 and flora.hill_count > 100, "flora: ok. pół tysiąca drzew (%d) i wzgórza (%d)" % [trees.size(), flora.hill_count])
	_check(_nature_on(valley, false), "flora: stare drzewa, skały, krzewy i góry ukryte")
	var horizon := valley.get_node("FarmHorizon") as FarmHorizon
	_check(horizon.visible and horizon.get_child_count() == FarmHorizon.PLACES.size() and horizon.get_children().all(func(m: MeshInstance3D) -> bool: return m.mesh != null and Vector2(m.position.x, m.position.z).length() > 280.0),
		"góry: nowe stoją za doliną")
	var fog: Variant = ((horizon.get_child(0) as MeshInstance3D).material_override as ShaderMaterial).get_shader_parameter("fog_color")
	var env := (main.get_node("WorldEnvironment") as WorldEnvironment).environment
	var haze := env.fog_light_color.srgb_to_linear() * env.fog_light_energy
	_check(fog is Vector3 and (fog as Vector3).distance_to(Vector3(haze.r, haze.g, haze.b)) < 0.02, "góry: mgła ma kolor dali, także nocą (%s)" % [fog])
	var old_tree := valley.get_node("Trees/Mushroom1") as Node3D
	_check(_body_at(old_tree.global_position) != old_tree, "flora: stare pnie nie mają kolizji")
	var loose := solids.filter(func(i: Dictionary) -> bool: return _body_at(Vector3(i["at"].x, 0, i["at"].y)) != i["node"]).map(func(i: Dictionary) -> String: return "%s %s %s" % [(i["node"] as Node).name, i["at"], _body_at(Vector3(i["at"].x, 0, i["at"].y))])
	_check(loose.is_empty(), "flora: każdy pień i każda skała zatrzymuje (%d) %s" % [solids.size(), loose])
	_check(flora.items.filter(func(i: Dictionary) -> bool: return not i["solid"]).all(func(i: Dictionary) -> bool: return not i["node"] is CollisionObject3D), "flora: mała flora nie blokuje")
	_check(solids.all(func(i: Dictionary) -> bool: return look.path_edge(i["at"]) > float(i["radius"]) + 0.4), "flora: wszystkie ścieżki wolne")
	# Przejście farmera (promień 0,4 m) po linii prostej między domem, warsztatem, rakietą i bramą.
	var blocked := []
	var stops := {"dom": Vector2(-8, 1.6), "warsztat": Vector2(-10.6, 3.6), "rakieta": Vector2(-1.4, 9.2), "brama": Vector2(0, -11.4), "staw": Vector2(4.6, 5.0)}
	for a: String in stops:
		for b: String in stops:
			var way: float = (stops[a] as Vector2).distance_to(stops[b])
			for i in solids:
				var on: Vector2 = Geometry2D.get_closest_point_to_segment(i["at"], stops[a], stops[b])
				if way > 0.0 and on.distance_to(i["at"]) < float(i["radius"]) + 0.4:
					blocked.append("%s-%s: %s" % [a, b, (i["node"] as Node).name])
	_check(blocked.is_empty(), "flora: wolna droga dom, warsztat, brama, rakieta, staw %s" % [blocked])
	_check(solids.all(func(i: Dictionary) -> bool: return FarmFlora.GLADES.all(func(g: Array) -> bool: return (g[0] as Vector2).distance_to(i["at"]) > float(g[1]))), "flora: polany puste")
	_check(solids.all(func(i: Dictionary) -> bool: return not FarmLook.FIELD.grow(1.0).has_point(i["at"])), "flora: dawne pole puste")
	# Miejsce do sadzenia wokół domu: co najmniej tyle, ile w starym wyglądzie.
	var free := _free_cells(farm)
	flora.process_mode = Node.PROCESS_MODE_DISABLED
	for part: String in ["Trees", "Rocks", "TreeScatter", "GroveScatter", "RockScatter"]:
		valley.get_node(part).process_mode = Node.PROCESS_MODE_INHERIT
	await _frames(2)
	var before := _free_cells(farm)
	flora.process_mode = Node.PROCESS_MODE_INHERIT
	for part: String in ["Trees", "Rocks", "TreeScatter", "GroveScatter", "RockScatter"]:
		valley.get_node(part).process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(2)
	_check(free >= before, "flora: pól do sadzenia w promieniu 40 m nie mniej niż dziś (%d, dziś %d)" % [free, before])
	# Trawa omija pnie i skały: przy domu z listy kęp, dalej przez mapę pól.
	var inside := 0
	for p in tufts:
		if solids.any(func(i: Dictionary) -> bool: return p.distance_squared_to(i["at"]) < 0.09):
			inside += 1
	_check(inside == 0, "trawa omija pnie i skały przy domu (%d)" % inside)
	_check(solids.all(func(i: Dictionary) -> bool: return look.is_cell_rooted(Farm.cell_of(Vector3(i["at"].x, 0, i["at"].y)))), "trawa omija pnie i skały w całej dolinie")
	# Wspólne kształty: inna paleta to tylko inny materiał, bez kopii siatki.
	var honey := LandFlora.material("coral", [["22405c", "22789c"], ["22789c", "58c8c0"], ["e0a040", "ffe08a"]])
	var holder := Node3D.new()
	main.add_child(holder)
	LandFlora.place(holder, "coral", 0, honey, honey)
	var mine: Dictionary = flora.items.filter(func(i: Dictionary) -> bool: return i["kind"] == "coral")[0]
	var lod := (mine["node"] as Node).get_node("Lod0") as MeshInstance3D
	_check((holder.get_child(0) as MeshInstance3D).mesh == LandFlora.mesh("coral", 0) and holder.get_child_count() == 3
		and (lod.material_override as ShaderMaterial).get_shader_parameter("high") != honey.get_shader_parameter("high"), "wspólne kształty: inna kraina podaje własną paletę")
	holder.queue_free()


func _check_room(farm: Farm, look: FarmLook, valley: Node3D) -> void:
	var flora := valley.get_node("FarmFlora") as FarmFlora
	var pick := func(kind: String, skip: int) -> Dictionary: return flora.items.filter(func(i: Dictionary) -> bool: return i["kind"] == kind and (i["node"] as Node3D).visible)[skip]
	var under := {"voidberry": pick.call("tree", 0), "drone_dock": pick.call("boulder", 0), "mushroom_log": pick.call("cap", 0), "rice_paddy": pick.call("coral", 0), "resonance_harp": pick.call("pillar", 0)}
	var small: Dictionary = pick.call("egg", 0)
	var list := [_crop_entry(&"voidberry", Farm.cell_of(Vector3(small["at"].x, 0, small["at"].y)), 1)]
	var structures := []
	for id: String in under:
		var cell := Farm.cell_of(Vector3(under[id]["at"].x, 0, under[id]["at"].y))
		if id == "voidberry":
			list.append(_crop_entry(&"voidberry", cell, 1))
		else:
			structures.append(_crop_entry(StringName(id), cell, 0))
	GameState.farm = list
	GameState.structures = structures
	farm.load_from_state()
	farm.changed.emit()
	await _frames(3)
	_check(farm.placed().size() == 6, "stary zapis: rzeczy gracza wczytane (%d)" % farm.placed().size())
	for id: String in under:
		var node := under[id]["node"] as Node3D
		_check(not node.visible and _body_at(node.global_position) != node, "stary zapis: %s ma wolne miejsce, %s znika z kolizją" % [id, node.name])
	var cell := Farm.cell_of(Vector3(under["voidberry"]["at"].x, 0, under["voidberry"]["at"].y))
	_check(not look.is_cell_rooted(cell) and look.is_cell_taken(cell), "stary zapis: mapa trawy zna uprawę zamiast pnia")
	_check(not (small["node"] as Node3D).visible, "mała flora ustępuje uprawie")
	GameState.farm = []
	GameState.structures = []
	farm.load_from_state()
	farm.changed.emit()
	await _frames(3)
	_check((small["node"] as Node3D).visible, "mała flora wraca, gdy pole jest wolne")
	_check(not (under["voidberry"]["node"] as Node3D).visible, "drzewo nie wyrasta nagle po zbiorach")


## Noc: świecą plamy trawy, spody koron i brzeg jeziora, a małe świetliki latają tylko po zmroku i tylko w nowym wyglądzie.
func _check_night(valley: Node3D, look: FarmLook, dn: DayNight) -> void:
	var before := GameState.time_of_day
	var night := look.get_node("FarmNight") as FarmNight
	var motes := night.find_children("*", "GPUParticles3D", true, false)
	var bio := (valley.get_node("Bioluminescence") as Bioluminescence).get("_particles") as Array
	var shown := func(list: Array) -> bool: return list.any(func(p: Node3D) -> bool: return p.is_visible_in_tree())
	GameState.time_of_day = 0.45
	await _frames(3)
	_check(motes.size() == FarmNight.SWARMS.size() * 2 and not shown.call(motes) and not shown.call(bio), "noc: w dzień żadnych świetlików")
	GameState.time_of_day = 0.93
	await _frames(3)
	_check(motes.all(func(p: Node3D) -> bool: return p.is_visible_in_tree()) and not shown.call(bio), "noc: nowe świetliki zamiast kwadratowych")
	_check(float((look.get("_near_mat") as ShaderMaterial).get_shader_parameter("night_tips")) == FarmNight.TIPS_GRASS and float((look.get("_ground_mat") as ShaderMaterial).get_shader_parameter("night_tips")) == FarmNight.TIPS_GROUND, "noc: trawa i ziemia świecą w plamach")
	_check(float((valley.get_node("FarmLake") as FarmLake).water().get_shader_parameter("night_shore")) == FarmNight.SHORE, "noc: brzeg jeziora świeci")
	var tips := 0
	var warm := 0
	for mi: MeshInstance3D in valley.get_node("FarmFlora").find_children("Lod0", "MeshInstance3D", true, false):
		var m := mi.material_override as ShaderMaterial
		tips += 1 if m.get_shader_parameter("night_tips") == FarmNight.TIPS_FLORA else 0
		warm += 1 if m.get_shader_parameter("night_boost") == FarmNight.JELLY else 0
	_check(tips > 100 and warm >= 3, "noc: świecą spody koron (%d) i drzewa-meduzy (%d)" % [tips, warm])
	dn.set_look_new(false)
	await _frames(3)
	_check(not shown.call(motes) and shown.call(bio), "noc: w starym wyglądzie wracają stare świetliki")
	dn.set_look_new(true)
	GameState.time_of_day = before
	await _frames(12)


## Dron, dok, kłoda i pole ryżu: nowy model włącza się i wyłącza w locie, a stan i kolizje zostają.
func _check_machines(farm: Farm, look: FarmLook, dn: DayNight) -> void:
	GameState.farm = []
	GameState.structures = [_crop_entry(&"drone_dock", Vector2i(3, -8), 0), _crop_entry(&"mushroom_log", Vector2i(6, -8), 0).merged({"mushrooms": 2}), _crop_entry(&"rice_paddy", Vector2i(3, -4), 1)]
	farm.load_from_state()
	farm.changed.emit()
	await _frames(3)
	var dock := farm.docks()[0]
	var drone := dock.drone
	var log := farm.logs()[0]
	var paddy := farm.paddies()[0]
	var things: Array[Node3D] = [dock, drone, log, paddy]
	var fresh := func(n: Node3D) -> bool: return n.has_node("FarmModel") and (n.get("_model") as Node3D).name == &"FarmModel"
	_check(things.all(fresh), "maszyny: dron, dok, kłoda i ryż mają nowy model")
	_check(things.all(func(n: Node3D) -> bool: return n.get("_model").find_children("*", "MeshInstance3D", true, false).all(func(m: MeshInstance3D) -> bool: return m.mesh != null and m.material_override != null)), "maszyny: każda część ma siatkę i kolor")
	var shapes := things.map(_shape_sizes)
	var shown := func(prefix: String, model: Node3D) -> Array: return range(3).map(func(i: int) -> bool: return (model.get_node("%s%d" % [prefix, i]) as Node3D).visible)
	_check(shown.call("Mushroom", log.get("_model")) == [true, true, false], "kłoda: widać dwa grzyby do zebrania")
	log.grow()
	_check(shown.call("Mushroom", log.get("_model")) == [true, true, true], "kłoda: wyrasta trzeci grzyb")
	farm.use_log(log)
	_check(shown.call("Mushroom", log.get("_model")) == [false, false, false], "kłoda: po zbiorze pusta")
	_check(shown.call("Rice", paddy.get("_model")) == [false, true, false], "ryż: widać właściwy etap")
	paddy.grow()
	_check(shown.call("Rice", paddy.get("_model")) == [false, false, true] and paddy.is_ripe(), "ryż: dojrzały ma kolby")
	drone.water = 3
	drone.call("_update_tank")
	var tank := func() -> float: return (drone.get("_tank_water") as Node3D).scale.y
	_check(is_equal_approx(tank.call(), 0.5) and (drone.get("_rotors") as Array).size() == 4, "dron: zbiornik pokazuje połowę wody, cztery wirniki")
	drone.state = WateringDrone.State.RETURN
	drone.global_position = dock.landing_point() + Vector3(4, 2, 0)
	var rotor := (drone.get("_rotors") as Array)[0] as Node3D
	var before := rotor.basis
	await _frames(20)
	_check(not rotor.basis.is_equal_approx(before) and rotor.basis.y.dot(Vector3.UP) > 0.99, "dron: wirnik kręci się płasko w obręczy")
	dn.set_look_new(false)
	await _frames(5)
	_check(things.all(func(n: Node3D) -> bool: return not fresh.call(n)), "powrót do starego: stare maszyny")
	_check(drone.water == 3 and is_equal_approx(tank.call(), 0.5) and paddy.is_ripe() and things.map(_shape_sizes) == shapes, "powrót do starego: ten sam stan i kolizje")
	dn.set_look_new(true)
	await _frames(12)
	_check(things.all(fresh) and (dock.get("_model") as Node3D).is_inside_tree() and dock.get_children().filter(func(c: Node) -> bool: return c is Node3D and not c is CollisionShape3D).size() == 1, "F5 tam i z powrotem: jeden model, bez resztek")
	GameState.structures = []
	farm.load_from_state()
	farm.changed.emit()
	await _frames(3)


func _shape_sizes(node: Node3D) -> String:
	return str(node.find_children("*", "CollisionShape3D", true, false).map(func(c: CollisionShape3D) -> Array: return [c.position, c.shape.get("size"), c.shape.get("radius"), c.shape.get("height")]))


func _nature_on(valley: Node3D, on: bool) -> bool:
	return FarmLook.OLD_NATURE.all(func(part: String) -> bool: return (valley.get_node(part) as Node3D).visible == on)


## Ciało, w które trafia promień z góry (sadzenie używa takiego samego).
func _body_at(p: Vector3) -> Object:
	var query := PhysicsRayQueryParameters3D.create(Vector3(p.x, 20, p.z), Vector3(p.x, -1, p.z), 1)
	return get_viewport().world_3d.direct_space_state.intersect_ray(query).get("collider")


func _is_flora(body: Object) -> bool:
	return body is Node and (body as Node).get_parent() is FarmFlora


func _free_cells(farm: Farm) -> int:
	var count := 0
	for x in range(-40, 40):
		for y in range(-40, 40):
			if Vector2(x, y).length() < 40.0 and farm.soil_at(Vector2i(x, y)):
				count += 1
	return count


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
