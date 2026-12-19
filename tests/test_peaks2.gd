extends "res://tests/test_peaks.gd"
## @slow (pomijany przez tests/run_tests.ps1 -Quick)
## Mroźne Szczyty, poziom II (etap 2 „Zamieć i Lawina”, docs/Mrozne_Szczyty_etap2.md): wybór poziomu na biom,
## Dolina Kryształowych Golemów w terenie (osiągalna z lądowiska), zamiecie (logika, mgła, osłona, Echoveile),
## lawiny od hałasu (napięcie, fala, zasypanie, osłona za skałą, zwały), cienki lód, lodospady i wspinaczka,
## Frostskater, Prism Warden (odbijanie, rezonans od drzewa, nagrody), lodowa hala z Avalanche Matron (fazy,
## miech, lawina przez wylot, młode, sople, nagrody), Snowglass Lily z dala od Heater Blooma, Resonance Harp w najeździe,
## Clearsight Tea. Pomocnicy (teren, stanie, klatki fizyki) z tests/test_peaks.gd.
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_peaks2.tscn


func _run() -> void:
	var world := _seed_arg(WORLD_SEED)
	GameState.save_path = TEST_SAVE
	GameState.new_game(world)
	print("  (ziarno świata: %d)" % world)
	GameState.time_of_day = 0.45
	_check_levels()
	GameState.unlock_biome_level(&"peaks", 2)
	var run := GameState.start_run({}, {"biome": &"peaks", "level": 2})
	_check(run.level == 2, "wyprawa na Szczyty II po odblokowaniu")
	var started := Time.get_ticks_msec()
	var peaks := PEAKS.instantiate()
	peaks.set("return_scene", "")
	add_child(peaks)
	print("  (ładowanie Szczytów II: %d ms)" % (Time.get_ticks_msec() - started))
	await _frames(3)
	peaks.day_night.drive_clock = false
	var terrain := peaks.get_node("Level/Terrain") as PeaksTerrain
	var player := peaks.get_node("Player") as Player
	var stage2 := peaks.get("stage2") as PeaksStage2
	_check(stage2 != null and peaks.get("pride") == null, "poziom II: PeaksStage2 zamiast stada kocurów")
	if stage2 == null:
		_finish()
		return
	player.heal(1000.0)
	_check_hollow_terrain(terrain)
	await _check_whiteout(peaks, terrain, player, stage2)
	await _check_avalanche(peaks, terrain, player, stage2)
	await _check_thin_ice(terrain, player, stage2)
	await _check_icefall(player, stage2)
	await _check_frostskater(terrain, player, stage2)
	await _check_warden(peaks, terrain, player, stage2)
	await _check_matron(peaks, terrain, player, stage2)
	_check_base()
	_finish()


## Poziom na biom: Szczyty II tylko po odblokowaniu (albo any_level w buildzie debug), łąka po staremu.
func _check_levels() -> void:
	_check(GameState.run_max_level(&"peaks") == 1, "Szczyty: na początku tylko poziom I")
	var r := GameState.start_run({}, {"biome": &"peaks", "level": 2})
	_check(r.level == 1, "poziom II zablokowany bez odblokowania")
	r = GameState.start_run({}, {"biome": &"peaks", "level": 2, "any_level": true})
	_check(r.level == 2, "build debug: Szczyty II zawsze (any_level)")
	r = GameState.start_run({}, {"biome": &"meadow", "level": 2})
	_check(r.level == GameState.max_level(), "łąka: poziom wg Zielonej Doliny")
	var prep := ExpeditionPrep.new()
	prep.set("_biome", &"peaks")
	_check(prep.call("_max_level") == 3, "ekran wyprawy: Szczyty mają poziom III (build debug)")
	prep.free()


func _check_hollow_terrain(t: PeaksTerrain) -> void:
	_check(t.stage == 2 and t.hollow.z == PeaksTerrain.HOLLOW_R, "teren poziomu II ma Dolinę (r %.0f m)" % t.hollow.z)
	var c := Vector2(t.hollow.x, t.hollow.y)
	_check(t.snow_at(c.x, c.y) < 0.05 and t.snow_at(c.x + 8.0, c.y) < 0.2, "w Dolinie nie ma śniegu")
	_check(t.mesh_height_at(c.x, c.y) < t.mesh_height_at(c.x + t.hollow.z * 1.2, c.y) + 0.5, "Dolina to kotlinka")
	_check(c.distance_to(t.pad_center) > 45.0 and t.line_distance("trail", c.x, c.y) > t.hollow.z, "Dolina z dala od lądowiska i szlaku")
	var seen := _reachable(t)
	_check(_reached(t, seen, c, 3.0), "do środka Doliny da się dojść z lądowiska")
	var slopes := 0
	for i in 16:
		var a := TAU * i / 16.0
		if t.slope_at(c.x + cos(a) * t.hollow.z * 0.6, c.y + sin(a) * t.hollow.z * 0.6) < 0.4:
			slopes += 1
	_check(slopes >= 14, "dno Doliny płaskie (%d/16 punktów)" % slopes)


func _check_whiteout(peaks: Node, t: PeaksTerrain, player: Player, s2: PeaksStage2) -> void:
	# Czysta logika: pierwsza zamieć po 80-120 s, 5 s zapowiedzi, biel narasta, wychłodzenie ×2, potem cisza.
	var w := Whiteout.new(7)
	var events: Array[String] = []
	var time := 0.0
	var full := 0.0
	while time < 260.0:
		var e := w.tick(0.1)
		time += 0.1
		if e != "":
			events.append("%s@%d" % [e, int(time)])
		full = maxf(full, w.amount)
	_check(events.size() >= 3 and events[0].begins_with("cue") and events[1].begins_with("start") and events[2].begins_with("end"),
		"zamieć: zapowiedź, start, koniec %s" % [events])
	var cue_t := int(events[0].get_slice("@", 1)) if events.size() > 0 else 0
	_check(cue_t >= 80 and cue_t <= 121, "pierwsza zamieć po 80-120 s (%d)" % cue_t)
	_check(full >= 1.0 and w.CHILL_MULT == 2.0, "pełna biel i wychłodzenie ×2")
	# W scenie: zamieć wymuszona; mgła i smugi na ekranie, w Dolinie jej nie ma.
	var hud := peaks.get_node("HUD") as ExpeditionHud
	var open := _find(t, RandomNumberGenerator.new(), func(x: float, z: float) -> bool:
		return t.slope_at(x, z) < 0.15 and not t.in_hollow(x, z, 25.0) and not t.near_pad(x, z, 20.0) and not t.in_arena(x, z, 30.0) \
			and t.ice_at(x, z) < 0.2 and float(peaks.call("heat_at", t.surface_point(x, z))[0]) == 0.0)
	await _stand(player, open)
	s2.whiteout.force(30.0)
	await _seconds(Whiteout.RAMP + 0.4)
	_check(peaks.day_night.whiteout > 0.9 and hud.whiteout_shown(), "zamieć: biała mgła i smugi (%.2f)" % peaks.day_night.whiteout)
	_check(absf(s2.chill_mult(player.global_position) - 2.0) < 0.05, "zamieć: wychłodzenie ×2")
	s2.whiteout.left = 0.05  # koniec zamieci za chwilę: najpierw Echoveile
	var hollow_p := t.hollow_point()
	_check(s2.chill_mult(hollow_p) < 1.05 and s2.shelter_amount(hollow_p) > 0.99, "w Dolinie zamieci nie ma")
	s2.whiteout.force(30.0)
	s2._spawn_echoveils()
	await _physics(5)
	_check(s2.echoveils.size() >= 1, "w zamieci przychodzą Echoveile (%d)" % s2.echoveils.size())
	var e := s2.echoveils[0]
	var warmth: Warmth = peaks.get("warmth")
	warmth.value = 80.0
	e.global_position = player.global_position + Vector3(1.0, 1.2, 0)
	e.state = Echoveil.State.STALK
	e.set("_timer", 5.0)
	await _physics(10)
	_check(e.wrapping, "Echoveil owija farmera")
	await _frames(20)
	_check(hud.whiteout_shown() and warmth.value < 80.0, "owinięty: biel na ekranie i wychłodzenie")
	for k in Echoveil.WRAP_DASHES:
		player.dash_cooldown_left = 0.0
		player.dash(Vector3.RIGHT)
		await _physics(14)
	_check(not e.wrapping and GameState.knows(&"echoveil", "free"), "dwa dashe uwalniają z objęć")
	e.state = Echoveil.State.LISTEN
	e.set("_timer", 1.0)
	var hp := e.health
	e.take_hit(10.0, player.global_position)
	_check(absf(hp - e.health - 20.0) < 0.01, "nasłuchujący Echoveil obrywa ×2")
	s2.whiteout.left = 0.01
	s2.whiteout.state = Whiteout.State.ACTIVE
	await _frames(10)
	_check(s2.echoveils.is_empty(), "koniec zamieci: Echoveile rozpadają się w śnieg")
	await _seconds(Whiteout.RAMP + 0.4)
	_check(peaks.day_night.whiteout < 0.05, "po zamieci mgła wraca do zwykłej")
	s2.whiteout.left = 9999.0


func _check_avalanche(peaks: Node, t: PeaksTerrain, player: Player, s2: PeaksStage2) -> void:
	_check(s2.slopes.size() >= PeaksStage2.SLOPES.x, "stoki lawinowe (%d)" % s2.slopes.size())
	if s2.slopes.is_empty():
		return
	var slope := s2.slopes[0]
	var drop := slope.top().y - slope.bottom().y
	var run := Vector2(slope.top().x - slope.bottom().x, slope.top().z - slope.bottom().z).length()
	_check(drop >= 14.0 and drop <= run * 0.86 and slope.rocks.size() >= 3, "stok: spadek %.0f m na %.0f m, %d skał" % [drop, run, slope.rocks.size()])
	# Hałas: strzał obok podnosi napięcie, trafienie w nawis dużo.
	s2.shot_fired(slope.point_at(10.0), slope.top(), null)
	_check(absf(slope.tension - AvalancheSlope.SHOT_TENSION) < 0.5, "strzał przy stoku: napięcie +6 (%.1f)" % slope.tension)
	var body := slope.get_node("CorniceBody")
	s2.shot_fired(player.global_position, slope.top(), body)
	_check(slope.tension > 40.0, "trafienie w nawis: +40 (%.1f)" % slope.tension)
	get_tree().call_group(&"peaks_noise", &"noise", slope.point_at(20.0), AvalancheSlope.BLAST_TENSION)
	_check(slope.tension > 65.0, "wybuch przy stoku: +25 (grupa peaks_noise)")
	# Farmer na linii spadku, bez osłony: fala rani i zasypuje.
	var s_at := slope.length() * 0.75
	var at := slope.point_at(s_at)
	var side := Vector3.UP.cross(slope.fall_dir(s_at)).normalized()
	var spot := at
	for k in 12:
		if not slope.sheltered(spot):
			break
		spot = at + side * (k - 6) * 1.5
	spot.y = t.mesh_height_at(spot.x, spot.z)
	await _stand(player, spot)
	player.heal(1000.0)
	var hp := player.health
	slope.add_tension(100.0)
	_check(slope.state == AvalancheSlope.State.RUMBLE, "napięcie 100: nawis się odrywa")
	var until := Time.get_ticks_msec() + 9000
	while not s2.buried and Time.get_ticks_msec() < until:
		await _physics(2)
		if not s2.buried:
			player.global_position = Vector3(spot.x, player.global_position.y, spot.z)
	_check(s2.buried and hp - player.health >= AvalancheSlope.DAMAGE - 0.5, "fala: 30 obrażeń i zasypanie (%.0f)" % (hp - player.health))
	var warmth: Warmth = peaks.get("warmth")
	warmth.value = 70.0
	await _frames(30)
	_check(warmth.value < 70.0, "zasypany traci ciepło")
	for k in PeaksStage2.BURY_DASHES:
		player.dash_cooldown_left = 0.0
		player.dash(Vector3.RIGHT)
		await _physics(14)
	_check(not s2.buried and GameState.knows(&"avalanche", "dig"), "trzy dashe wykopują ze śniegu")
	until = Time.get_ticks_msec() + 9000
	while slope.state != AvalancheSlope.State.DONE and Time.get_ticks_msec() < until:
		await _physics(5)
	_check(slope.state == AvalancheSlope.State.DONE and not slope.debris.is_empty(), "po lawinie zwały na dole")
	var d := slope.debris[0]
	_check(s2.ground_mult(Vector3(d.x, 0, d.y)) < 0.6, "zwały spowalniają")
	_check(not slope.get_node("Cornice").visible, "nawis zniknął (drugiej lawiny nie będzie)")
	# Osłona za skałą: druga lawina na innym stoku, farmer tuż za skałą od strony dołu.
	if s2.slopes.size() > 1:
		var s := s2.slopes[1]
		var rock := s.rocks[0]
		var fall := s.fall_dir(0.0)
		var rp := Vector3(rock.x, rock.y, rock.z)
		fall = s.fall_dir(s._s_near(rp))
		var behind := rp + fall * (rock.w + 1.0)
		behind.y = t.mesh_height_at(behind.x, behind.z)
		var front := rp - fall * (rock.w + 2.5)
		front.y = t.mesh_height_at(front.x, front.z)
		_check(s.sheltered(behind) and not s.sheltered(front), "za skałą (od dołu) osłona, przed nią nie (%s, %s)" % [s.sheltered(behind), s.sheltered(front)])
	# Stwory: mały ginie, duży ogłuszony.
	var small := Shardskipper.new()
	small.ground_height = t.mesh_height_at
	peaks.get_node("Level").add_child(small)
	small.global_position = player.global_position + Vector3(2, 0, 0)
	var big := GalePiper.new()
	big.ground_height = t.mesh_height_at
	peaks.get_node("Level").add_child(big)
	big.global_position = player.global_position + Vector3(-2, 0, 0)
	await _physics(2)
	var fake := Node.new()
	add_child(fake)
	s2._front_hits(fake, player.global_position, Vector3.FORWARD, 8.0, func(_p: Vector3) -> bool: return true)
	_check(small.dead, "fala: mały stwór ginie")
	_check(big.is_stunned() and not big.dead, "fala: duży stwór ogłuszony (%d życia)" % big.max_health)
	_check(not s2.buried, "osłonięty farmer nie zostaje zasypany")
	big.queue_free()
	fake.queue_free()
	player.heal(1000.0)


func _check_thin_ice(t: PeaksTerrain, player: Player, s2: PeaksStage2) -> void:
	_check(s2.thin_ice.size() >= PeaksStage2.THIN_ICE.x, "cienki lód nad szczelinami (%d)" % s2.thin_ice.size())
	if s2.thin_ice.is_empty():
		return
	var ice := s2.thin_ice[0]
	_check(ice.depth > 1.5 and t.ice_at(ice.global_position.x, ice.global_position.z) > 0.8, "płyta nad szczeliną (głębokość %.1f m)" % ice.depth)
	await _stand(player, ice.global_position)
	_check(absf(player.global_position.y - ice.global_position.y) < 0.6, "na cienkim lodzie da się stanąć")
	_check(ice.crack > 0.0, "lód pęka pod stopami")
	var hp := player.health
	await _physics(int(ThinIce.BREAK_TIME * 60.0) + 10)
	_check(ice.broken and player.health < hp, "po 1,5 s pęka, farmer wpada (mało obrażeń)")
	await _physics(60)
	_check(player.global_position.y < ice.global_position.y - 0.5, "farmer w szczelinie")
	_check(ice.get_node("Ramp") != null, "lodowa rampa wyprowadza ze szczeliny")
	player.heal(1000.0)


func _check_icefall(player: Player, s2: PeaksStage2) -> void:
	_check(s2.icefalls.size() >= 2, "lodospady na ścianach (%d)" % s2.icefalls.size())
	if s2.icefalls.is_empty():
		return
	var f := s2.icefalls[0]
	_check(f.lip.y - f.base.y >= 6.5 and f.top.y >= f.lip.y - 1.0, "lodospad: ściana %.0f m, półka na górze" % (f.lip.y - f.base.y))
	_check(f.at_wall(f.base + f.out * 0.5 + Vector3(0, 0.5, 0)) and not f.at_wall(f.base + f.out * 4.0), "stopa lodospadu rozpoznana")
	# Wspinaczka: bez grawitacji w górę, na górze krok na półkę.
	await _stand(player, f.base + f.out * 0.8)
	player.climb = true
	player.climb_speed = PeaksStage2.CLIMB_SPEED
	var y0 := player.global_position.y
	await _physics(60)
	_check(player.global_position.y > y0 + 1.5, "wspinaczka: w górę bez spadania (%.1f m)" % (player.global_position.y - y0))
	GameState.add_upgrade(&"ice_pick")
	s2._set_climb(f)
	player.global_position = Vector3(player.global_position.x, f.lip.y + 0.3, player.global_position.z)
	await _physics(3)
	_check(s2.climbing == null and not player.climb and player.global_position.distance_to(f.top) < 1.5, "na górze krok na półkę")
	_check(GameState.knows(&"icefall", "top"), "wpis: wejście na lodospad")
	var warmth_mult_climb := 0.0
	s2._set_climb(f)
	warmth_mult_climb = s2.chill_mult(f.base)
	s2._set_climb(null)
	_check(absf(warmth_mult_climb - PeaksStage2.CLIMB_CHILL) < 0.05, "wspinaczka wychładza ×2")


func _check_frostskater(t: PeaksTerrain, player: Player, s2: PeaksStage2) -> void:
	var packs: Array = (s2.expedition.get("director") as SpawnDirector).packs
	_check(packs.any(func(p: Dictionary) -> bool: return p["kind"] == "frostskater"), "reżyser: Frostskater w puli")
	_check(SpawnDirector.make_creature("frostskater") is Frostskater, "reżyser tworzy Frostskatera")
	var ice_p := _find(t, RandomNumberGenerator.new(), func(x: float, z: float) -> bool:
		var ice := t.ice_at(x, z)
		return ice > 0.6 and ice < 0.85 and t.slope_at(x, z) < 0.12 and not t.in_arena(x, z, 20.0) \
			and t.line_distance("glacier", x, z) < PeaksTerrain.GLACIER_HALF * 0.4)
	_check(ice_p != Vector3.INF, "jest lód na Frostskatera")
	if ice_p == Vector3.INF:
		return
	_check((s2.expedition.call("_spawn_spot_ok", ice_p.x, ice_p.z, PeaksStage2.FROSTSKATER_PACK) as bool), "Frostskater pojawia się na lodzie")
	var gd := t.glacier_dir(ice_p.x, ice_p.z)
	var near_p := ice_p + Vector3(gd.x, 0, gd.y) * 6.0
	near_p.y = t.mesh_height_at(near_p.x, near_p.z)
	await _stand(player, near_p)
	var fs := Frostskater.new()
	fs.ground_height = t.mesh_height_at
	fs.ice_at = t.ice_at
	s2.level.add_child(fs)
	fs.global_position = ice_p
	var top_speed := 0.0
	for k in 40:
		await _physics(3)
		top_speed = maxf(top_speed, (fs.get("_vel") as Vector3).length())
	var vel := Vector3(top_speed, 0, 0)
	_check(vel.length() > 6.0, "na lodzie żegluje szybko (%.1f m/s)" % vel.length())
	fs.last_hit_point = fs.global_position + Vector3(0, 1.6, 0)
	var hp := fs.health
	fs.take_hit(10.0, player.global_position)
	_check(fs.torn and absf(hp - fs.health - 15.0) < 0.01, "strzał w żagiel: rozdarty, obrywa ×1,5")
	fs.queue_free()


func _check_warden(peaks: Node, t: PeaksTerrain, player: Player, s2: PeaksStage2) -> void:
	_check(s2.hollow != null and s2.hollow.trees.size() == CrystalHollow.TREES and s2.hollow.golems.size() == CrystalHollow.GOLEMS,
		"Dolina: drzewa Songglass i krąg golemów")
	if s2.hollow == null:
		return
	var heat: Array = peaks.call("heat_at", t.hollow_point())
	_check(float(heat[0]) >= CrystalHollow.HEAT, "w Dolinie ciepło")
	var shards := s2.level.get_children().filter(func(n: Node) -> bool: return false)
	shards = s2.hollow.get_children().filter(func(n: Node) -> bool: return n is Pickup and (n as Pickup).item_id == &"songglass_shard")
	_check(shards.size() >= CrystalHollow.SHARDS.x, "odłamki Songglass u stóp drzew (%d)" % shards.size())
	var w := s2.warden
	_check(not w.awake(), "Prism Warden śpi")
	await _stand(player, t.hollow_point() + Vector3(4.0, 0, 0))
	await _physics(5)
	_check(w.awake() and (peaks.get_node("HUD") as ExpeditionHud).boss_visible(), "wejście w krąg budzi Wardena (pasek)")
	w.set_physics_process(false)
	player.heal(1000.0)
	var hp := w.health
	var php := player.health
	w.take_hit(10.0, player.global_position)
	_check(w.health == hp and player.health < php, "kula odbija się i wraca w gracza")
	var tree := s2.hollow.trees[0]
	w.global_position = tree.global_position + Vector3(3.0, 0, 0)
	s2.shot_fired(player.global_position, tree.global_position + Vector3(0, 3, 0), tree)
	_check(w.ringing > 0.0, "strzał w drzewo Songglass: Warden dźwięczy")
	w.take_hit(10.0, player.global_position)
	_check(absf(hp - w.health - 15.0) < 0.01, "dźwięczący obrywa ×1,5")
	w.set_physics_process(true)
	w.ringing = 0.0
	w.set("_timer", 0.0)
	w.state = PrismWarden.State.SLAM_JUMP
	w.set("_timer", 0.05)
	await _physics(6)
	_check(w.ringing > 0.0, "po tupnięciu dźwięczy")
	w.health = w.max_health * 0.45
	await _physics(3)
	_check(w.phase == 2, "faza 2 poniżej 50%")
	w.ringing = 10.0
	w.take_hit(9999.0, player.global_position)
	await _physics(5)
	var lvl := s2.level.get_children()
	var plan := lvl.filter(func(n: Node) -> bool: return n is Pickup and (n as Pickup).plan_id == &"plan_resonance_harp")
	var seeds := lvl.filter(func(n: Node) -> bool: return n is Pickup and (n as Pickup).item_id == &"seed_snowglass_lily")
	_check(s2.warden_defeated and plan.size() == 1 and seeds.size() == 1, "pokonany Warden: projekt Harfy i nasiona Snowglass Lily")
	_check(GameState.knows(&"prism_warden", "kill"), "wpis: Prism Warden pokonany")


func _check_matron(peaks: Node, t: PeaksTerrain, player: Player, s2: PeaksStage2) -> void:
	var hall := s2.hall
	_check(hall != null and hall.pillars.size() == 6 and hall.get_node("DomeBody") != null, "lodowa hala: kopuła z kolizją i 6 filarów")
	var m := s2.matron
	_check(m != null and not m.awake(), "Matrona czeka w hali")
	var inside := hall.global_position + hall.mouth * hall.radius * 0.3
	inside.y = t.mesh_height_at(inside.x, inside.z)
	await _stand(player, inside)
	player.heal(1000.0)
	await _physics(5)
	_check(m.awake() and (peaks.get_node("HUD") as ExpeditionHud).boss_visible(), "wejście do hali budzi Matronę (pasek)")
	_check(absf(s2.chill_mult(inside) - 1.0) < 0.01, "w hali bez zamieci")
	# Faza 1: rzut głazem; strzał w głaz w wici strąca go jej na grzbiet.
	m.call("_start_lift")
	await _physics(2)
	var throw := m.get("_throw") as Node3D
	var hp := m.health
	m.last_hit_point = throw.global_transform * AvalancheMatron.BOULDER_LOCAL
	m.take_hit(10.0, player.global_position)
	_check(hp - m.health >= AvalancheMatron.BOULDER_DROP and m.state == AvalancheMatron.State.STUN, "głaz strącony z wici: 60 i ogłuszenie")
	# Faza 2: miech; 100 obrażeń w miech przerywa ryk.
	m.health = m.max_health * 0.6
	m.state = AvalancheMatron.State.STALK
	await _physics(3)
	_check(m.phase == 2, "faza 2 poniżej 65%")
	m.call("_start_bellows")
	await _physics(30)
	var sac := m.get("_sac") as Node3D
	for k in 6:
		m.last_hit_point = sac.global_position
		m.take_hit(10.0, player.global_position)
	_check(m.state == AvalancheMatron.State.STUN and m.roars == 0, "trafiony miech: ryk przerwany, ogłuszona")
	# Ryk bez przerwania: lawina przez wylot, za filarem bezpiecznie.
	var pl := hall.pillars[0]
	var behind := Vector3(pl.x, 0, pl.z) - hall.mouth * 2.2
	behind.y = t.mesh_height_at(behind.x, behind.z)
	_check(hall.sheltered(behind) and not hall.sheltered(Vector3(pl.x, 0, pl.z) + hall.mouth * 2.5), "za filarem (od areny) osłona przed lawiną")
	var open := hall.global_position - hall.mouth * hall.radius * 0.1 + Vector3.UP.cross(hall.mouth).normalized() * 2.0
	open.y = t.mesh_height_at(open.x, open.z)
	if hall.sheltered(open):
		open += Vector3.UP.cross(hall.mouth).normalized() * 3.0
	await _stand(player, open)
	player.heal(1000.0)
	m.call("_start_bellows")
	m.set("_timer", 0.05)
	var php := player.health
	var until := Time.get_ticks_msec() + 12000
	while not s2.buried and Time.get_ticks_msec() < until:
		await _physics(3)
		player.global_position = Vector3(open.x, player.global_position.y, open.z)
	_check(m.roars >= 1 and s2.buried and player.health < php, "ryk: lawina przez wylot zasypuje farmera w hali")
	for k in PeaksStage2.BURY_DASHES:
		player.dash_cooldown_left = 0.0
		player.dash(Vector3.RIGHT)
		await _physics(14)
	player.heal(1000.0)
	until = Time.get_ticks_msec() + 8000
	while hall.wave_active() and Time.get_ticks_msec() < until:
		await _physics(5)
	# Faza 3: młode i sople.
	m.health = m.max_health * 0.25
	m.state = AvalancheMatron.State.STALK
	await _physics(3)
	_check(m.phase == 3 and s2.pups.size() >= 3, "faza 3: młode wychodzą ze śniegu (%d)" % s2.pups.size())
	var pup := s2.pups[0]
	var pup_hp := pup.health
	pup.rotation.y = 0.0
	pup.take_hit(10.0, pup.global_position - Vector3(0, 0, 5))
	_check(absf(pup_hp - pup.health - 15.0) < 0.01, "młode od tyłu obrywa ×1,5")
	m.set_physics_process(false)  # sople bez szarży i odrzutu młodych
	for p in s2.pups:
		p.set_physics_process(false)
	hall.drop_icicles(player.global_position, 3)
	_check(hall.icicles_falling() == 3, "tupnięcie: spadają sople (cień zapowiada)")
	php = player.health
	await _seconds(IceHall.ICICLE_TELL + IceHall.ICICLE_FALL + 0.9)
	_check(player.health <= php - IceHall.ICICLE_DAMAGE + 0.5, "sopel trafia stojącego w cieniu (25)")
	# Pokonana: trofeum, etap 3, latarnia przed wylotem.
	player.heal(1000.0)
	m.set_physics_process(true)
	m.take_hit(99999.0, player.global_position)
	await _physics(10)
	var crest := s2.level.get_children().filter(func(n: Node) -> bool: return n is Pickup and (n as Pickup).item_id == &"matron_crest")
	_check(s2.matron_defeated and crest.size() == 1, "pokonana Matrona: Matron Crest")
	_check(GameState.run_max_level(&"peaks") == 3 and peaks.get("boss_defeated"), "odblokowany etap 3 Szczytów")
	await _frames(220)
	var beacon := peaks.get_node("Level/EvacBeacon") as Node3D
	_check(beacon.global_position.distance_to(hall.global_position + hall.mouth * (hall.radius + 6.0)) < 3.0 + absf(beacon.global_position.y - hall.global_position.y),
		"latarnia ląduje przed wylotem hali")


## Baza: Snowglass Lily rośnie tylko z dala od Heater Blooma, Harfa broni w najeździe, Clearsight Tea.
func _check_base() -> void:
	var lily := PlantCatalog.get_plant(&"snowglass_lily")
	_check(lily != null and lily.avoid_near == &"heater_bloom" and lily.harvest_item == &"snowglass_petal", "Snowglass Lily: uprawa z dala od Heater Blooma")
	var holder := Node3D.new()
	add_child(holder)
	var a := Plant.new()
	a.data = lily
	holder.add_child(a)
	_check(a.near_ok(), "sama Snowglass Lily rośnie")
	var hb := Plant.new()
	hb.data = PlantCatalog.get_plant(&"heater_bloom")
	holder.add_child(hb)
	hb.global_position = a.global_position + Vector3(1.5, 0, 0)
	_check(not a.near_ok() and a.near_problem().begins_with("too warm"), "obok Heater Blooma nie rośnie (%s)" % a.near_problem())
	hb.global_position = a.global_position + Vector3(6.0, 0, 0)
	_check(a.near_ok(), "z dala od Heater Blooma rośnie")
	holder.queue_free()
	_check(not Recipes.get_recipe(&"resonance_harp").is_empty() and Raid.DEFENDERS.has(&"resonance_harp"), "Resonance Harp: przepis i obrońca w najeździe")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var plants: Array = [{"id": "voidberry", "x": 0.0, "y": 0.0, "z": 0.0, "stage": 1}]
	var harp := [{"id": "resonance_harp", "x": 2.0, "y": 0.0, "z": 0.0}]
	var res := Raid.resolve(plants, harp, 0, rng)
	_check((res["defender_hits"] as Array).size() > 0, "Harfa przegania szkodniki")
	_check(not Meals.get_meal(&"clearsight_tea").is_empty(), "kuchnia: Clearsight Tea")
	GameState.add_resource(&"snowglass_petal", 2)
	_check(GameState.cook_meal(&"clearsight_tea") and GameState.knows(&"snowglass_lily", "cook"), "Clearsight Tea z dwóch płatków")


func _seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout
