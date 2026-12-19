extends Node
## @slow (pomijany przez tests/run_tests.ps1 -Quick)
## Mroźne Szczyty (wersja testowa): losowy teren z masywem i kotłem, szlak serpentynami, Parujące Źródła, zamarznięty
## robot, lodowiec, detale z generatora, śnieżyca na szczycie; czy z lądowiska da się dojść do kotła, źródeł i robota;
## gruby śnieg spowalnia, lód ślizga, upadek z dużej wysokości boli.
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_peaks.tscn

const PEAKS := preload("res://scenes/levels/expedition_peaks.tscn")
const TEST_SAVE := "user://test_peaks_save.json"
## Stałe ziarno świata: ta sama mapa przy każdym przebiegu. Inna mapa: `... res://tests/test_peaks.tscn -- seed=123`.
const WORLD_SEED := 2026
## Najbardziej strome przejście między sąsiednimi węzłami siatki (2 m), po którym farmer jeszcze wejdzie (ok. 43°).
const WALK_STEP := 1.85

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


static func _seed_arg(fallback: int) -> int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("seed="):
			return int(arg.trim_prefix("seed="))
	return fallback


func _run() -> void:
	var world := _seed_arg(WORLD_SEED)
	GameState.save_path = TEST_SAVE
	GameState.new_game(world)
	print("  (ziarno świata: %d)" % world)
	GameState.time_of_day = 0.45
	GameState.start_run({}, {"biome": &"peaks"})
	var started := Time.get_ticks_msec()
	var peaks := PEAKS.instantiate()
	peaks.set("return_scene", "")
	add_child(peaks)
	print("  (ładowanie Szczytów: %d ms)" % (Time.get_ticks_msec() - started))
	await _frames(3)
	peaks.day_night.drive_clock = false
	_check(ExpeditionPrep.peaks_open(), "Frost Peaks na ekranie wyprawy (build debug)")
	_check(peaks.day_night.frost == 1.0, "dzień i noc w trybie Szczytów (frost)")
	_check_map(peaks)

	var terrain := peaks.get_node("Level/Terrain") as PeaksTerrain
	var player := peaks.get_node("Player") as Player
	var beacon := peaks.get_node("Level/EvacBeacon") as Node3D
	_check(beacon.global_position.distance_to(terrain.pad_point()) < 0.5, "latarnia na lądowisku")
	_check(player.fall_damage, "w górach upadek boli (Player.fall_damage)")
	var pickups := peaks.get_node("Level").get_children().filter(func(n: Node) -> bool: return n is Pickup)
	_check(pickups.size() >= 50, "znajdźki rozłożone (%d)" % pickups.size())
	var artifact := pickups.filter(func(n: Node) -> bool: return (n as Pickup).kind == "artifact")
	_check(artifact.size() == 1 and terrain.in_arena(artifact[0].global_position.x, artifact[0].global_position.z, 8.0),
		"ulepszenie w kotle na szczycie")

	# Czytanie gór pod stopami.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var snow_p := _find(terrain, rng, func(x: float, z: float) -> bool:
		return terrain.snow_at(x, z) > 0.95 and terrain.slope_at(x, z) < 0.08 and terrain.ice_at(x, z) < 0.05 and not terrain.near_pad(x, z, 20.0))
	_check(snow_p != Vector3.INF, "jest gruby śnieg na płaskim")
	if snow_p != Vector3.INF:
		await _stand(player, snow_p)
		_check(player.terrain_multiplier < 0.85, "gruby śnieg spowalnia (%.2f)" % player.terrain_multiplier)
		_check(player.traction > 0.9, "na śniegu pełna przyczepność")
	var ice_p := _find(terrain, rng, func(x: float, z: float) -> bool:
		return terrain.ice_at(x, z) > 0.75 and terrain.ice_at(x, z) < 0.85 and terrain.slope_at(x, z) < 0.12)
	_check(ice_p != Vector3.INF, "jest lód (strumień albo lodowiec)")
	if ice_p != Vector3.INF:
		await _stand(player, ice_p)
		_check(player.traction < 0.5, "lód ślizga (przyczepność %.2f)" % player.traction)
	var tp := terrain.trail_point(0.3)
	await _stand(player, tp)
	_check(player.terrain_multiplier > 0.95 and player.traction > 0.9, "na szlaku pewny krok")
	_check(absf(player.global_position.y - tp.y) < 1.5, "szlak trzyma farmera na półce")

	# Upadek: z 3 m bez obrażeń, z 20 m boli.
	var flat := _find(terrain, rng, func(x: float, z: float) -> bool:
		return terrain.slope_at(x, z) < 0.03 and not terrain.near_pad(x, z, 12.0) and terrain.mesh_height_at(x, z) - terrain.pad_z < 15.0)
	if flat != Vector3.INF:
		player.heal(1000.0)
		var h0 := player.health
		await _drop(player, flat, 3.0)
		_check(is_equal_approx(player.health, h0), "skok z 3 m bez obrażeń")
		await _drop(player, flat, 20.0)
		_check(player.health < h0 - 20.0 and player.health > 0.0, "upadek z 20 m boli (%.0f -> %.0f)" % [h0, player.health])
		player.heal(1000.0)

	await _check_warmth(peaks, terrain, player, snow_p)
	await _check_creatures(peaks, terrain, player, snow_p)
	await _check_traps(peaks, terrain, player)
	await _check_robot_veins(peaks, terrain, player)
	await _check_steamtusk(peaks, terrain, player)
	await _check_boss(peaks, terrain, player)

	# Noc: świecenie detali, robota i zorza. Noc dla shaderów to parametr globalny, który ustawia DayNight.
	peaks.day_night.apply(0.95)
	(peaks.get("landmarks") as PeaksLandmarks).set_night(1.0)
	var bulb := PeaksProps.material("HeaterBulb") as ShaderMaterial
	_check(ShaderGlobals.night == 1.0 and bulb.shader.code.contains("common.gdshaderinc"), "Heater Bloom świeci nocą (globalna noc)")
	_check(float(peaks.day_night.get("_sky_mat").get_shader_parameter("aurora")) > 0.3, "nocą zorza na niebie")
	peaks.day_night.apply(0.45)

	peaks.queue_free()
	await _frames(2)
	_finish()


## Wychłodzenie (zasada etapu 1): logika paska, źródła ciepła, krzaki Thermal Peppera, jedzenie z paska, skutki zimna.
func _check_warmth(peaks: Node, terrain: PeaksTerrain, player: Player, cold_p: Vector3) -> void:
	var w := Warmth.new()
	w.tick(10.0, 0.0, 0.0, 0.0)
	_check(is_equal_approx(w.value, Warmth.MAX - 10.0 * Warmth.DRAIN), "mróz wychładza (%.1f po 10 s)" % w.value)
	_check(is_equal_approx(w.drain_rate(1.0, 0.0), Warmth.DRAIN * Warmth.NIGHT_MULT) and is_equal_approx(w.drain_rate(0.0, 1.0), Warmth.DRAIN * Warmth.BLIZZARD_MULT),
		"nocą i w śnieżycy szybciej")
	w.tick(2.0, 0.0, 0.0, Warmth.HEAT_SPRING)
	_check(w.value > Warmth.MAX - 10.0 * Warmth.DRAIN, "ciepło ogrzewa")
	w.value = 20.0
	w.eat_pepper()
	_check(is_equal_approx(w.value, 70.0) and is_equal_approx(w.drain_rate(0.0, 0.0), Warmth.DRAIN * Warmth.PEPPER_DRAIN), "Thermal Pepper: +50 i wolniejsze wychłodzenie")
	w.value = 0.0
	_check(w.tick(1.0, 0.0, 0.0, 0.0) > 0.0 and w.frost() == 1.0 and w.speed_factor() < 1.0 and w.dash_factor() > 1.0, "przy zerze odmrożenie, szron, wolniej, dłuższy dash")
	w.pepper_left = 0.0
	w.protection = Warmth.SUIT * Warmth.STEW
	_check(is_equal_approx(w.drain_rate(0.0, 0.0), Warmth.DRAIN * 0.3), "Insulated Suit i Ember Stew chronią")

	(peaks.get("pride") as Node).set_process(false)  # stado czeka na test bossa (testy chodzą też po kotle)
	var hud := peaks.get_node("HUD") as ExpeditionHud
	var warmth: Warmth = peaks.get("warmth")
	_check(hud.warmth_shown(), "pasek ciepła na HUD")
	var vents: Array = peaks.get("vents")
	_check(vents.size() == _vent_count(peaks) and vents.all(func(v: Node3D) -> bool: return terrain.in_arena(v.global_position.x, v.global_position.z)),
		"ciepłe szczeliny w kotle (%d)" % vents.size())
	var sources: Array = peaks.get("heat_sources")
	_check(sources.size() >= terrain.heaters.size() + vents.size(), "Heater Bloomy grzeją (%d źródeł)" % sources.size())
	var bushes: Array = peaks.get("pepper_bushes")
	_check(bushes.size() >= 3 and bushes.all(func(b: Node3D) -> bool: return terrain.in_springs(b.global_position.x, b.global_position.z, 4.0)),
		"dzikie krzaki Thermal Peppera przy basenach (%d)" % bushes.size())

	# Mróz wychładza, szczelina grzeje (i odkrywa fakt w bazie danych).
	if cold_p != Vector3.INF:
		warmth.value = 80.0
		await _stand(player, cold_p)
		await _physics(60)
		_check(warmth.value < 80.0, "na mrozie pasek spada (%.1f)" % warmth.value)
	if not vents.is_empty():
		var vent := vents[0] as Node3D
		warmth.value = 30.0
		await _stand(player, vent.global_position + Vector3(0.8, 0, 0))
		await _physics(60)
		_check(warmth.value > 30.0 and GameState.knows(&"ember_vent", "warm"), "ciepła szczelina grzeje (%.1f)" % warmth.value)

	# Zimno: wolniej, dłuższy dash, szron; przy zerze odmrożenie.
	if cold_p != Vector3.INF:
		await _stand(player, cold_p)
		warmth.value = 10.0
		await _physics(5)
		_check(player.dash_cooldown_scale > 1.0 and warmth.speed_factor() < 1.0, "duże zimno: dłuższy dash i wolniejszy krok")
		var frost := float((hud.get("_frost").material as ShaderMaterial).get_shader_parameter("amount"))
		_check(frost > 0.5, "szron na brzegach ekranu (%.2f)" % frost)
		player.heal(1000.0)
		var h0 := player.health
		warmth.value = 0.0
		await _physics(60)
		_check(player.health < h0, "odmrożenie zabiera Kondycję (%.1f -> %.1f)" % [h0, player.health])
		player.heal(1000.0)

	# Krzak: zrywanie do plecaka, jedzenie z 3. slotu paska.
	var interaction := player.interaction as ExpeditionInteraction
	_check(interaction.slot_count() == 3 and interaction.slot_title(2) == "Thermal Pepper", "Thermal Pepper na pasku (slot 3)")
	if not bushes.is_empty():
		var bush := bushes[0] as PepperBush
		var run := GameState.run
		var before := run.count(&"thermal_pepper")
		var pods := bush.pods
		await _stand(player, bush.global_position + Vector3(1.2, 0, 0))
		interaction.set("_target", {"collider": bush, "position": bush.global_position})
		interaction.call("_interact")
		_check(run.count(&"thermal_pepper") == before + pods and bush.pods == 0, "E zrywa strąki do plecaka (+%d)" % pods)
		_check(GameState.knows(&"thermal_pepper", "pickup"), "zerwanie odkrywa fakt w bazie danych")
		warmth.value = 20.0
		interaction.select_slot(2)
		interaction.call("_eat")
		_check(warmth.value >= 69.0 and run.count(&"thermal_pepper") == before + pods - 1, "zjedzony strąk grzeje (%.0f)" % warmth.value)
		_check(GameState.knows(&"thermal_pepper", "eat"), "zjedzenie odkrywa fakt w bazie danych")
		interaction.select_slot(0)
	warmth.value = Warmth.MAX


## Stworzenia gór (krok 2): reżyser i pękający śnieg, Shardskipper, Gale Piper, Frost Core.
func _check_creatures(peaks: Node, terrain: PeaksTerrain, player: Player, snow_p: Vector3) -> void:
	var director: SpawnDirector = peaks.get("director")
	_check(director != null and director.packs == SpawnDirector.PEAKS_PACKS, "reżyser Szczytów (Shardskipper, Gale Piper)")
	if director == null or snow_p == Vector3.INF:
		return
	director.enabled = false  # stwory tylko z testu
	var pools := terrain.pools
	var pl: Vector4 = pools[0]
	var ok_snow := bool(director.spot_ok.call(snow_p.x, snow_p.z, {"kind": "shardskipper"}))
	var ok_spring := bool(director.spot_ok.call(pl.x, pl.y, {"kind": "shardskipper"}))
	var ok_arena := bool(director.spot_ok.call(terrain.summit.x, terrain.summit.y, {"kind": "shardskipper"}))
	_check(ok_snow and not ok_spring and not ok_arena, "śnieg pęka na grubym śniegu, nie w źródłach ani w kotle")
	_check(director.in_safe_zone(Vector3(pl.x, 0, pl.y)), "źródła to bezpieczna strefa")

	# Shardskippery: śnieg pęka, wychodzi stado, koziołkują do gracza.
	var far := snow_p + Vector3(12, 0, 0)
	far = terrain.surface_point(far.x, far.z)
	var spawned: Array = []
	director.spawned.connect(func(made: Array) -> void: spawned.append_array(made), CONNECT_ONE_SHOT)
	var burst := director.spawn_pack("shardskipper", 3, far)
	_check(burst is SnowBurst, "stwory wychodzą z pękającego śniegu")
	await _physics(110)
	_check(spawned.size() == 3 and spawned.all(func(c: Node) -> bool: return c is Shardskipper), "stado Shardskipperów (%d)" % spawned.size())
	await _stand(player, snow_p)
	if spawned.is_empty():
		return
	var sk := spawned[0] as Shardskipper
	var d0 := sk.global_position.distance_to(player.global_position)
	await _physics(150)
	var d1 := sk.global_position.distance_to(player.global_position)
	_check(d1 < d0 - 1.0, "Shardskipper koziołkuje do gracza (%.1f -> %.1f m)" % [d0, d1])
	# Skok z przewrotem: obrażenia i odrzut.
	player.heal(1000.0)
	var h0 := player.health
	for c: Node in spawned:
		(c as Node3D).global_position = player.global_position + Vector3(4.0, 0, 0)
	await _physics(150)
	var hit := spawned.any(func(c: Node) -> bool: return (c as Shardskipper).hits > 0)
	_check(hit and player.health < h0, "skok Shardskippera rani i odrzuca (%.0f -> %.0f)" % [h0, player.health])
	_check(GameState.knows(&"shardskipper", "knock"), "odrzut odkrywa fakt w bazie danych")
	player.heal(1000.0)
	for c: Node in spawned:
		if is_instance_valid(c):
			(c as ForestCreature).take_hit(100.0, player.global_position)
	await _physics(30)
	_check(GameState.knows(&"shardskipper", "kill"), "Shardskipper pokonany")
	var entry := Pickup.entry_for(&"frost_core")
	_check(entry["scan"] == &"frost_core" and Pickup.SAMPLE_MODELS.has(&"frost_core") and PlantCatalog.item_name(&"frost_core") == "Frost Core",
		"Frost Core: znajdźka z modelem i nazwą")

	# Gale Piper: wciąga powietrze, dmucha (odpycha, wychładza); strzał w płuco przerywa.
	var warmth: Warmth = peaks.get("warmth")
	var piper := SpawnDirector.make_creature("gale_piper") as GalePiper
	piper.ground_height = terrain.mesh_height_at
	peaks.get_node("Level").add_child(piper)
	var dir := Vector3(1, 0, 0)
	var pp := player.global_position + dir * 7.0
	piper.global_position = Vector3(pp.x, terrain.mesh_height_at(pp.x, pp.z), pp.z)
	await _physics(10)
	_check(piper.get("_legs").size() == 4 and piper.get("_lung") != null, "Gale Piper: cztery nogi i płuco z modelu")
	warmth.value = 80.0
	var p0 := player.global_position
	var waited := 0
	while piper.gusts == 0 and waited < 400:
		await _physics(1)
		waited += 1
	await _physics(20)
	var moved := Vector2(player.global_position.x - p0.x, player.global_position.z - p0.z).length()
	_check(piper.gusts > 0, "Gale Piper wciąga powietrze i dmucha")
	_check(warmth.value <= 80.0 - GalePiper.GUST_CHILL + 1.0 and moved > 1.5, "podmuch odpycha (%.1f m) i wychładza (%.0f)" % [moved, warmth.value])
	_check(GameState.knows(&"gale_piper", "gust"), "podmuch odkrywa fakt w bazie danych")
	piper.state = GalePiper.State.INHALE
	piper.set("_timer", GalePiper.INHALE_TIME)
	var hp := piper.health
	piper.take_hit(10.0, player.global_position)
	_check(is_equal_approx(piper.health, hp - 20.0) and piper.state == GalePiper.State.STAGGER, "strzał w nadęte płuco: ×2 i bez podmuchu")
	_check(GameState.knows(&"gale_piper", "lung"), "strzał w płuco odkrywa fakt w bazie danych")
	piper.take_hit(100.0, player.global_position)
	await _physics(30)
	warmth.value = Warmth.MAX
	player.heal(1000.0)


## Krok 3: Cagefrond, rzucony Thermal Pepper (żar), Driftroller.
func _check_traps(peaks: Node, terrain: PeaksTerrain, player: Player) -> void:
	var warmth: Warmth = peaks.get("warmth")
	var cages: Array = peaks.get("cagefronds")
	_check(cages.size() >= 12 and cages.all(func(c: Node3D) -> bool:
		return not terrain.in_springs(c.global_position.x, c.global_position.z) and not terrain.in_arena(c.global_position.x, c.global_position.z)),
		"Cagefrondy przy szlaku i znajdźkach (%d)" % cages.size())
	if cages.size() < 3:
		return
	# Klatka: łapie, trzyma, wychładza; trzy dashe otwierają.
	var cage := cages[0] as Cagefrond
	warmth.value = 80.0
	player.global_position = cage.global_position + Vector3(0.2, 0.4, 0)
	player.reset_fall()
	player.heal(1000.0)
	player.velocity = Vector3.ZERO
	await _physics(20)
	_check(cage.is_holding() and GameState.knows(&"cagefrond", "trap"), "nadepnięty Cagefrond zamyka klatkę")
	player.push(Vector3(10, 0, 0))
	await _physics(20)
	var off := Vector2(player.global_position.x - cage.global_position.x, player.global_position.z - cage.global_position.z).length()
	_check(off <= Cagefrond.HOLD_RADIUS + 0.05 and warmth.value < 80.0, "klatka trzyma (%.2f m) i wychładza (%.1f)" % [off, warmth.value])
	for i in Cagefrond.DASHES:
		player.dash_cooldown_left = 0.0
		player.dash(Vector3.RIGHT)
		await _physics(16)
	_check(not cage.is_holding() and GameState.knows(&"cagefrond", "free"), "trzy dashe otwierają klatkę")
	# Strzał w bulwę.
	var cage2 := cages[1] as Cagefrond
	player.global_position = cage2.global_position + Vector3(0.1, 0.4, 0)
	player.reset_fall()
	player.heal(1000.0)
	player.velocity = Vector3.ZERO
	await _physics(20)
	var held := cage2.is_holding()
	cage2.take_hit(10.0, player.global_position)
	await _physics(2)
	_check(held and not cage2.is_holding(), "strzał w bulwę otwiera klatkę")
	# Rzucony Thermal Pepper: żar otwiera klatkę.
	var cage3 := cages[2] as Cagefrond
	player.global_position = cage3.global_position + Vector3(0.1, 0.4, 0)
	player.reset_fall()
	player.heal(1000.0)
	player.velocity = Vector3.ZERO
	await _physics(20)
	var run := GameState.run
	run.add_item(&"thermal_pepper", 1)
	run.offhand = &"thermal_pepper"
	var interaction := player.interaction as ExpeditionInteraction
	var before := run.count(&"thermal_pepper")
	interaction.set("_target", {"collider": cage3, "position": cage3.global_position})
	interaction.call("_throw")
	await _physics(3)
	var bursts := peaks.get_children().filter(func(n: Node) -> bool: return n is EmberBurst)
	_check(run.count(&"thermal_pepper") == before - 1 and bursts.size() == 1, "PPM rzuca Thermal Pepper: wybuch żaru")
	_check(not cage3.is_holding() and GameState.knows(&"cagefrond", "ember") and GameState.knows(&"thermal_pepper", "throw"),
		"żar otwiera klatkę")
	_check(float((peaks.call("heat_at", bursts[0].global_position) as Array)[0]) > 0.0, "żar chwilę grzeje")
	player.global_position = terrain.pad_point() + Vector3(0, 0.5, 0)
	player.reset_fall()
	player.heal(1000.0)
	await _physics(10)

	# Driftroller: na zboczu nad graczem toczy się w dół; rozbity unosi się i dostaje ×2.
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var slope_p := _find(terrain, rng, func(x: float, z: float) -> bool:
		return terrain.slope_at(x, z) > 0.2 and terrain.slope_at(x, z) < 0.45 and terrain.snow_at(x, z) > 0.5 and not terrain.in_arena(x, z, 10.0))
	_check(slope_p != Vector3.INF, "jest zbocze dla Driftrollera")
	if slope_p == Vector3.INF:
		return
	var roller := SpawnDirector.make_creature("driftroller") as Driftroller
	roller.ground_height = terrain.mesh_height_at
	peaks.get_node("Level").add_child(roller)
	roller.global_position = slope_p
	var y0 := roller.global_position.y
	await _physics(60)
	_check(roller.global_position.y < y0 - 0.5 or roller.is_bare(), "Driftroller toczy się w dół (%.1f -> %.1f)" % [y0, roller.global_position.y])
	var waited := 0
	while not roller.is_bare() and waited < 900:
		await _physics(10)
		waited += 10
	if not roller.is_bare():
		roller.take_hit(Driftroller.SNOW_HP, player.global_position)
		await _physics(60)
	_check(roller.is_bare() and GameState.knows(&"driftroller", "break"), "skorupa śniegu pęka, Driftroller się unosi")
	await _physics(40)
	var hp := roller.health
	roller.take_hit(10.0, player.global_position)
	_check(is_equal_approx(roller.health, hp - 20.0), "rozbity Driftroller: trafienie ×2")
	roller.take_hit(1000.0, player.global_position)
	await _physics(30)
	var cores := peaks.get_node("Level").get_children().filter(func(n: Node) -> bool: return n is Pickup and (n as Pickup).item_id == &"frost_core")
	_check(not cores.is_empty(), "Driftroller zostawia Frost Core")
	warmth.value = Warmth.MAX


## Krok 4: żyły Frost Core w szczelinach, wejście na robota, projekt i przepis Insulated Suit.
func _check_robot_veins(peaks: Node, terrain: PeaksTerrain, player: Player) -> void:
	var veins: Array = peaks.get("veins")
	_check(veins.size() >= 4 and veins.all(func(v: Node3D) -> bool: return terrain.ice_at(v.global_position.x, v.global_position.z) > 0.85),
		"żyły Frost Core w szczelinach lodowca (%d)" % veins.size())
	# Ta sama mapa = te same miejsca żył (układ z ziarna, nie z globalnej losowości).
	var places := veins.map(func(v: Node3D) -> Vector3: return v.global_position)
	for v: Node in veins:
		v.queue_free()
	veins.clear()
	peaks.call("_build_veins")
	await _frames(2)
	_check(places == veins.map(func(v: Node3D) -> Vector3: return v.global_position), "układ żył zależy tylko od ziarna mapy")
	var run := GameState.run
	if not veins.is_empty():
		var vein := veins[0] as FrostVein
		await _stand(player, vein.global_position + Vector3(0.3, 0, 0.3))
		var before := run.count(&"frost_core")
		Input.action_press("interact")
		await _physics(150)
		Input.action_release("interact")
		_check(vein.used and run.count(&"frost_core") > before, "przytrzymane E wydobywa Frost Core (%d)" % run.count(&"frost_core"))
		# Pochylnia wyprowadza ze szczeliny: stoi się na niej w połowie, wyżej niż dno.
		var mid := vein.global_position - vein.wall_dir * 3.4 + Vector3(0, 2.5, 0)
		player.global_position = mid
		player.reset_fall()
		player.velocity = Vector3.ZERO
		await _physics(40)
		_check(player.is_on_floor() and player.global_position.y > vein.global_position.y + 1.0, "lodowa pochylnia wyprowadza ze szczeliny")
	var lm := peaks.get("landmarks") as PeaksLandmarks
	var r := lm.robot
	var legs := {"zaspa": PeaksLandmarks.CLIMB_DRIFT, "grzbiet": PeaksLandmarks.CLIMB_RIDGE, "kładka": PeaksLandmarks.CLIMB_BRIDGE,
		"ramię": PeaksLandmarks.CLIMB_UPPER_ARM, "przedramię": PeaksLandmarks.CLIMB_FOREARM}
	for name: String in legs:
		var seg: Array = legs[name]
		var at := r.to_global((seg[0] as Vector3).lerp(seg[1], 0.5) + Vector3(0, 0.6, 0))
		player.global_position = at
		player.reset_fall()
		player.heal(1000.0)
		player.velocity = Vector3.ZERO
		await _physics(45)
		var drift := player.global_position.distance_to(at)
		_check(player.is_on_floor() and drift < 2.0, "wejście na robota: %s (zsuw %.1f m)" % [name, drift])
	var palm := lm.palm_point()
	player.global_position = palm + Vector3(0, 0.6, 0)
	player.reset_fall()
	player.velocity = Vector3.ZERO
	await _physics(30)
	var plan := peaks.get_node("Level").get_children().filter(func(n: Node) -> bool:
		return n is Pickup and (n as Pickup).kind == "plan" and (n as Pickup).plan_id == &"plan_insulated_suit")
	_check(player.is_on_floor() and palm.y - terrain.robot_point().y > 25.0, "dłoń robota: da się stać, %.0f m nad półką" % (palm.y - terrain.robot_point().y))
	_check(plan.size() == 1 and (plan[0] as Node3D).global_position.distance_to(palm) < 1.0, "projekt Insulated Suit na dłoni")
	_check(GameState.knows(&"frozen_robot", "climb"), "wejście na dłoń odkrywa fakt w bazie danych")
	player.global_position = terrain.pad_point() + Vector3(0, 0.5, 0)
	player.reset_fall()
	await _physics(10)
	# Warsztat: projekt + 3 Frost Core + 2 Mycelium Fiber.
	var recipe := Recipes.get_recipe(&"insulated_suit")
	_check(not recipe.is_empty() and Recipes.problem(recipe).begins_with("Plan"), "Insulated Suit w warsztacie: wymaga projektu")
	GameState.add_upgrade(&"plan_insulated_suit")
	GameState.add_resource(&"frost_core", 3)
	GameState.add_resource(&"mycelium_fiber", 2)
	_check(Recipes.craft(&"insulated_suit") and GameState.has_upgrade(&"insulated_suit"), "Insulated Suit z 3 Frost Core + 2 Mycelium Fiber")


## Krok 5: Steamtusk (szarże, słaby punkt, gejzery, nagroda), Puffmites, uprawy i Ember Stew.
func _check_steamtusk(peaks: Node, terrain: PeaksTerrain, player: Player) -> void:
	var tusk: Steamtusk = peaks.get("steamtusk")
	_check(tusk != null and not tusk.awake(), "Steamtusk śpi w basenie źródeł")
	_check((peaks.get("puffmites") as Array).size() >= 3, "Puffmites krążą nad basenami")
	if tusk == null:
		return
	var director: SpawnDirector = peaks.get("director")
	# Gracz na brzegu basenu, przed nim: budzi się, łuski w górę, szarża.
	var c := tusk.pool_center
	var away := (Vector3(terrain.pad_center.x, 0, terrain.pad_center.y) - Vector3(c.x, 0, c.z)).normalized()
	var stand := c + away * (tusk.pool_radius + 2.0)
	await _stand(player, terrain.surface_point(stand.x, stand.z))
	player.heal(1000.0)
	var h0 := player.health
	var waited := 0
	while tusk.charges == 0 and waited < 300:
		await _physics(5)
		waited += 5
	_check(tusk.awake() and tusk.charges > 0 and GameState.knows(&"steamtusk", "charge"), "Steamtusk budzi się, podnosi łuski i szarżuje")
	_check(director.boss_pause and (peaks.get_node("HUD") as ExpeditionHud).boss_visible(), "pasek życia Steamtuska, reżyser czeka")
	waited = 0
	while tusk.state != Steamtusk.State.WINDED and waited < 200:
		await _physics(2)
		waited += 2
	_check(player.health < h0 or tusk.state == Steamtusk.State.WINDED, "szarża kończy się zadyszką (gracz trafiony: %s)" % (player.health < h0))
	var hp := tusk.health
	if tusk.state == Steamtusk.State.WINDED:
		tusk.take_hit(10.0, player.global_position)
		_check(is_equal_approx(tusk.health, hp - 20.0) and GameState.knows(&"steamtusk", "weak"), "zdyszany: świecące szpary ×2")
	player.heal(1000.0)
	# Faza 2: wraca do basenu, nurkuje, gejzery.
	tusk.health = tusk.max_health * 0.55
	tusk.take_hit(20.0, player.global_position)
	_check(tusk.phase == 2, "faza 2 poniżej połowy życia")
	waited = 0
	while tusk.geysers == 0 and waited < 900:
		await _physics(10)
		waited += 10
	var geysers := peaks.get_node("Level").get_children().filter(func(n: Node) -> bool: return n is Geyser)
	_check(tusk.state == Steamtusk.State.SUBMERGED and tusk.geysers > 0 and not geysers.is_empty(), "nurkuje, na tarasach biją gejzery")
	var hp2 := tusk.health
	tusk.take_hit(10.0, player.global_position)
	_check(is_equal_approx(tusk.health, hp2), "pod wodą kule się odbijają")
	# Gejzer pod graczem: parzy, para potem grzeje.
	var g := Geyser.new()
	peaks.get_node("Level").add_child(g)
	g.global_position = player.global_position
	player.heal(1000.0)
	var h1 := player.health
	await _physics(int((Geyser.WARN_TIME + 0.3) * 60))
	_check(g.hit_player and player.health < h1 and GameState.knows(&"steamtusk", "geyser"), "gejzer parzy (zapowiedź: krąg bąbli)")
	_check(float((peaks.call("heat_at", g.global_position) as Array)[0]) > 0.0, "para po gejzerze grzeje")
	tusk.state = Steamtusk.State.SURFACED  # wynurzony: da się trafić
	tusk.take_hit(10000.0, player.global_position)
	await _physics(40)
	var seeds := peaks.get_node("Level").get_children().filter(func(n: Node) -> bool:
		return n is Pickup and ((n as Pickup).item_id == &"seed_heater_bloom" or (n as Pickup).item_id == &"seed_thermal_pepper"))
	_check(seeds.size() == 2 and GameState.knows(&"steamtusk", "kill"), "pokonany Steamtusk: nasiona Heater Bloom i Thermal Pepper")
	_check(not director.boss_pause, "po walce reżyser znów działa")

	# Uprawy w bazie: modele i warunek sąsiada (Thermal Pepper tylko obok Heater Blooma); Ember Stew.
	var bloom := PlantCatalog.get_plant(&"heater_bloom")
	var pepper := PlantCatalog.get_plant(&"thermal_pepper")
	_check(bloom != null and pepper != null and pepper.needs_near == &"heater_bloom", "uprawy Heater Bloom i Thermal Pepper")
	if bloom and pepper:
		_check(PlantVisuals.build(bloom, 2).find_child("Stage", false, false) != null and PlantVisuals.build(pepper, 2).find_child("Stage", false, false) != null,
			"modele upraw (etapy)")
		var bed := Node3D.new()
		add_child(bed)
		var p1 := Plant.new()
		p1.setup(pepper, 0, 0, true)
		bed.add_child(p1)
		p1.global_position = Vector3(500, 0, 500)
		var lonely := p1.advance_cycle()
		_check(p1.stage == 0 and lonely.contains("needs"), "Thermal Pepper sam nie rośnie (%s)" % lonely)
		_check(not p1.fertilize() and p1.stage == 0, "nawóz nie omija warunku sąsiada")
		var hb := Plant.new()
		hb.setup(bloom, 1)
		bed.add_child(hb)
		hb.global_position = Vector3(501.5, 0, 500)
		p1.water()
		p1.advance_cycle()
		_check(p1.stage == 1, "Thermal Pepper rośnie obok Heater Blooma")
		bed.queue_free()
	var stew := Meals.get_meal(&"ember_stew")
	_check(not stew.is_empty() and stew["cost"].has(&"warm_bulb") and PlantCatalog.item_name(&"warm_bulb") == "Warm Bulb", "Ember Stew z Warm Bulb")


## Krok 6: Rimecat Pride (kocury w zamieci, matka Hoarfrost: wycie, dęba, pancerz), nagrody i etap 2.
func _check_boss(peaks: Node, terrain: PeaksTerrain, player: Player) -> void:
	var pride: RimecatPride = peaks.get("pride")
	_check(pride != null and pride.phase == 0, "stado kocurów czeka w kotle")
	if pride == null:
		return
	pride.set_process(true)
	var warmth: Warmth = peaks.get("warmth")
	var c := terrain.arena_point()
	await _stand(player, c)
	player.heal(1000.0)
	await _physics(10)
	_check(pride.phase == 1 and pride.cats.size() == RimecatPride.CATS, "wejście do kotła: z zamieci wychodzą kocury (%d)" % pride.cats.size())
	_check((peaks.get_node("HUD") as ExpeditionHud).boss_visible(), "pasek życia stada")
	var waited := 0
	warmth.value = 90.0
	while pride.attacks < 2 and waited < 900:
		await _physics(10)
		waited += 10
		player.heal(1000.0)
	_check(pride.attacks >= 2, "kocury skaczą po kolei (%d skoków)" % pride.attacks)
	waited = 0
	while not pride.cats.any(func(k: Rimecat) -> bool: return k.hits > 0) and waited < 900:
		await _physics(10)
		waited += 10
		player.heal(1000.0)
	_check(GameState.knows(&"rimecat", "pounce") and warmth.value < 90.0, "skok kocura rani i wychładza")
	# W ciepłej szczelinie kocury nie skaczą.
	var vents: Array = peaks.get("vents")
	_check(pride.warm_at((vents[0] as Node3D).global_position) and not pride.warm_at(c), "ciepła szczelina: kocury tam nie skaczą")
	# Żar przepędza kocura.
	var cat := pride.cats[0]
	cat.ember(player.global_position)
	_check(cat.state == Rimecat.State.FLEE and GameState.knows(&"rimecat", "ember"), "żar przepędza kocura")
	# Trzy pokonane: wchodzi matka.
	for k in RimecatPride.CAT_KILLS:
		if k < pride.cats.size():
			pride.cats[k].take_hit(1000.0, player.global_position)
	await _physics(30)
	var mother := pride.matriarch
	_check(pride.phase == 2 and mother != null, "po trzech kocurach wchodzi Hoarfrost")
	if mother == null:
		return
	waited = 0
	while mother.howls == 0 and waited < 900:
		await _physics(10)
		waited += 10
		player.heal(1000.0)
	var weather := peaks.get("weather") as PeaksWeather
	_check(mother.howls > 0 and weather.howl_left > 0.0, "wycie: śnieżyca gęstnieje")
	# Dęba: brzuch ×2.
	mother.boss = Hoarfrost.Boss.REAR
	mother.set("_btimer", 5.0)
	var hp := mother.health
	mother.take_hit(10.0, player.global_position)
	_check(is_equal_approx(mother.health, hp - 20.0) and GameState.knows(&"hoarfrost", "belly"), "dęba: strzał w organ ciepła ×2")
	mother.boss = Hoarfrost.Boss.CHASE
	# Pancerz poniżej 35%: kule się odbijają, żar go kruszy.
	mother.health = mother.max_health * 0.37
	mother.take_hit(15.0, player.global_position)
	_check(mother.armored, "lodowy pancerz poniżej 35%")
	var hp2 := mother.health
	mother.take_hit(10.0, player.global_position)
	_check(is_equal_approx(mother.health, hp2), "kule odbijają się od pancerza")
	mother.ember(player.global_position)
	_check(not mother.armored and mother.armor_breaks == 1 and GameState.knows(&"hoarfrost", "ember"), "żar kruszy pancerz")
	# Pokonana: nagrody, etap 2, latarnia w kotle.
	var beacon := peaks.get_node("Level/EvacBeacon") as Node3D
	mother.take_hit(10000.0, player.global_position)
	await _physics(240)
	var level := peaks.get_node("Level")
	var plans := level.get_children().filter(func(n: Node) -> bool: return n is Pickup and (n as Pickup).plan_id == &"plan_ice_pick")
	var pelts := level.get_children().filter(func(n: Node) -> bool: return n is Pickup and (n as Pickup).item_id == &"rimecat_pelt")
	_check(pride.phase == 3 and bool(peaks.get("boss_defeated")) and GameState.knows(&"hoarfrost", "kill"), "Hoarfrost pokonana")
	_check(plans.size() == 1 and pelts.size() == 2, "nagrody: projekt Ice Pick i Rimecat Pelt ×2")
	_check(int(GameState.get_biome(&"peaks")["max_level"]) >= 2, "etap 2 Szczytów odblokowany")
	_check(terrain.in_arena(beacon.global_position.x, beacon.global_position.z, 4.0), "latarnia ląduje w kotle")
	_check(not Recipes.get_recipe(&"ice_pick").is_empty(), "Ice Pick w warsztacie")


static func _vent_count(peaks: Node) -> int:
	return int(peaks.get_script().get_script_constant_map().get("VENTS", 3))


## Układ mapy: wszystko się zmieściło, da się dojść od lądowiska do kotła, źródeł i robota.
func _check_map(peaks: Node) -> void:
	var t := peaks.get_node("Level/Terrain") as PeaksTerrain
	var rise := t.arena.w - t.pad_z
	_check(rise > 70.0 and rise < 200.0, "kocioł wysoko nad doliną (%.0f m)" % rise)
	_check(t.trail.size() > 40, "szlak ma punkty (%d)" % t.trail.size())
	var mono := true
	var max_grade := 0.0
	var inside := true
	for i in t.trail.size() - 1:
		if t.trail_z[i + 1] < t.trail_z[i] - 0.001:
			mono = false
		var dist := t.trail[i].distance_to(t.trail[i + 1])
		if dist > 0.5:
			max_grade = maxf(max_grade, (t.trail_z[i + 1] - t.trail_z[i]) / dist)
		if absf(t.trail[i].x) > t.half_size - 3.0 or absf(t.trail[i].y) > t.half_size - 3.0:
			inside = false
	_check(mono, "szlak nigdy nie schodzi w dół ku szczytowi")
	_check(max_grade < 0.9, "szlak da się przejść (najbardziej stromo %.2f)" % max_grade)
	_check(inside, "szlak w polu gry")
	_check(t.trail[0].distance_to(t.pad_center) < 25.0, "szlak zaczyna się przy lądowisku")
	_check(t.trail[t.trail.size() - 1].distance_to(t.summit) < PeaksTerrain.ARENA_R + 15.0, "szlak kończy się przy kotle")
	_check(t.pools.size() >= 8, "Parujące Źródła: baseny (%d)" % t.pools.size())
	var down := true
	for i in t.pools.size() - 1:
		if t.pools[i + 1].w >= t.pools[i].w:
			down = false
	_check(down, "każdy basen niżej od poprzedniego (tarasy)")
	_check(t.robot.distance_to(t.pad_center) > 60.0 and absf(t.robot.x) < t.half_size - 25.0 and absf(t.robot.y) < t.half_size - 25.0,
		"robot w polu gry, z dala od lądowiska")
	_check(t.glacier.size() > 10 and t.stream.size() > 10, "lodowiec i strumień")
	var reach := _reachable(t)
	_check(_reached(t, reach, t.summit, PeaksTerrain.ARENA_R * 0.6), "z lądowiska da się dojść do kotła")
	_check(_reached(t, reach, t.springs_center, 12.0), "z lądowiska da się dojść do źródeł")
	_check(_reached(t, reach, t.robot + t.robot_facing * 26.0, 8.0), "z lądowiska da się dojść pod robota")
	var d := peaks.get_node("Level/Details") as PeaksDetails
	var spires := int(d.placed.get("frostspire_a", 0)) + int(d.placed.get("frostspire_b", 0)) + int(d.placed.get("frostspire_c", 0))
	var glass := int(d.placed.get("chimeglass_a", 0)) + int(d.placed.get("chimeglass_b", 0))
	_check(spires >= 60, "sosny Frostspire (%d)" % spires)
	_check(glass >= 10, "szklane drzewa Chimeglass (%d)" % glass)
	for kind: String in ["frost_grass", "heater_bloom", "icicles", "rime", "serac", "snow_rock_a", "frost_thistle"]:
		_check(int(d.placed.get(kind, 0)) >= 15, "detal %s (%d)" % [kind, int(d.placed.get(kind, 0))])
	var on_trail := 0
	for tr in d.trunks:
		if t.line_distance("trail", tr.x, tr.z) < tr.w + 1.5 or t.near_pad(tr.x, tr.z, tr.w + 1.0):
			on_trail += 1
	_check(on_trail == 0, "nic z kolizją na szlaku ani na lądowisku (%d)" % on_trail)
	var lm := peaks.get_node("Level/Landmarks") as PeaksLandmarks
	_check(lm.robot != null and lm.robot.get_node_or_null("RobotBody") != null, "zamarznięty robot z kolizją")
	var water := lm.get_children().filter(func(n: Node) -> bool: return n.is_in_group("spring_water"))
	_check(water.size() == t.pools.size(), "woda w każdym basenie")
	var w := peaks.get_node("Level/Weather") as PeaksWeather
	_check(w.blizzard != null and w.cap != null, "śnieżyca na szczycie (objętość i czapa z daleka)")
	_check(w.blizzard_amount(t.arena_point() + Vector3(0, 2, 0)) > 0.5, "w kotle śnieżyca")
	_check(w.blizzard_amount(t.pad_point()) == 0.0, "na lądowisku bez śnieżycy")


## Zalewanie siatki od lądowiska: przejście do sąsiada, gdy różnica wysokości <= WALK_STEP.
func _reachable(t: PeaksTerrain) -> PackedByteArray:
	var n := BiomeTerrain.SAMPLES
	var ext := (n - 1) * t.cell * 0.5
	var seen := PackedByteArray()
	seen.resize(n * n)
	var lim := int((ext - t.half_size) / t.cell) + 1
	var start := Vector2i(int((t.pad_center.x + ext) / t.cell), int((t.pad_center.y + ext) / t.cell))
	var queue: Array[Vector2i] = [start]
	seen[start.y * n + start.x] = 1
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		var hc := t._grid[c.y * n + c.x]
		for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + dd
			if q.x < lim or q.y < lim or q.x >= n - lim or q.y >= n - lim:
				continue
			var i := q.y * n + q.x
			if seen[i] == 1:
				continue
			if absf(t._grid[i] - hc) <= WALK_STEP:
				seen[i] = 1
				queue.append(q)
	return seen


func _reached(t: PeaksTerrain, seen: PackedByteArray, at: Vector2, r: float) -> bool:
	var n := BiomeTerrain.SAMPLES
	var ext := (n - 1) * t.cell * 0.5
	for iz in range(int((at.y - r + ext) / t.cell), int((at.y + r + ext) / t.cell) + 1):
		for ix in range(int((at.x - r + ext) / t.cell), int((at.x + r + ext) / t.cell) + 1):
			if ix < 0 or iz < 0 or ix >= n or iz >= n:
				continue
			if seen[iz * n + ix] == 1:
				return true
	return false


func _find(t: PeaksTerrain, rng: RandomNumberGenerator, ok: Callable) -> Vector3:
	for i in 6000:
		var x := rng.randf_range(-t.half_size + 10.0, t.half_size - 10.0)
		var z := rng.randf_range(-t.half_size + 10.0, t.half_size - 10.0)
		if ok.call(x, z):
			return t.surface_point(x, z)
	return Vector3.INF


func _stand(player: Player, at: Vector3) -> void:
	player.global_position = at + Vector3(0, 0.3, 0)
	player.velocity = Vector3.ZERO
	player.reset_fall()
	await _physics(20)


func _drop(player: Player, at: Vector3, height: float) -> void:
	player.global_position = at + Vector3(0, 0.2, 0)
	player.velocity = Vector3.ZERO
	await _physics(10)
	player.global_position = at + Vector3(0, height, 0)
	player.velocity = Vector3.ZERO
	player.reset_fall()
	await _physics(int(sqrt(height) * 25.0) + 30)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   " + label)
	else:
		_failures += 1
		printerr("  FAIL " + label)


func _finish() -> void:
	if _failures == 0:
		print("TESTY OK")
	else:
		printerr("TESTY: %d błędów" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
