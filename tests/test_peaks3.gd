extends "res://tests/test_peaks.gd"
## @slow (pomijany przez tests/run_tests.ps1 -Quick)
## Mroźne Szczyty, poziom III (etap 3 „Noc Polarna”, docs/Mrozne_Szczyty_etap3.md): teren pod lodem (tunele, linie, okna,
## miejsce Arki; ten sam układ z ziarna), przesunięcie lodowca (pęknięcia, szczelina, seraki), Rimeweaver i sieć, tunele
## (wejście, wnęki, Thawborer, przejście Hjaltara), Arka (wejście, ciepło, znajdźki), The Mimic Crew (skaner, puste skorupy,
## przeskok, prawdziwa postać, echo, wentyl, nagrody), Cryo Rifle (slot, zamrażanie, kra), Hjaltar (4 fazy, groby, wdech,
## kry, nagrody), Cryo Pylon w bazie. Pomocnicy z tests/test_peaks.gd.
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_peaks3.tscn


func _run() -> void:
	var world := _seed_arg(WORLD_SEED)
	GameState.save_path = TEST_SAVE
	GameState.new_game(world)
	print("  (ziarno świata: %d)" % world)
	GameState.time_of_day = 0.45
	GameState.unlock_biome_level(&"peaks", 3)
	GameState.add_upgrade(&"cryo_rifle")
	GameState.add_upgrade(&"lantern_moth")
	var run := GameState.start_run({}, {"biome": &"peaks", "level": 3})
	_check(run.level == 3, "wyprawa na Szczyty III po odblokowaniu")
	var started := Time.get_ticks_msec()
	var peaks := PEAKS.instantiate()
	peaks.set("return_scene", "")
	add_child(peaks)
	print("  (ładowanie Szczytów III: %d ms)" % (Time.get_ticks_msec() - started))
	await _frames(3)
	peaks.day_night.drive_clock = false
	var terrain := peaks.get_node("Level/Terrain") as PeaksTerrain
	var player := peaks.get_node("Player") as Player
	var s3 := peaks.get("stage2") as PeaksStage3
	_check(s3 != null and terrain.ice3 != null, "poziom III: PeaksStage3 i GlacierIce")
	if s3 == null:
		_finish()
		return
	player.fall_damage = false
	s3.whiteout.left = 9999.0
	s3.shift.enabled = false
	s3.wyrm.enabled = false
	(peaks.get("director") as SpawnDirector).packs = []
	_check_layout(terrain, s3)
	await _check_shift(terrain, player, s3)
	await _check_tunnels(peaks, terrain, player, s3)
	await _check_ark(peaks, player, s3)
	await _check_mimic(peaks, player, s3)
	await _check_cryo(peaks, terrain, player, s3)
	await _check_hjaltar(peaks, terrain, player, s3)
	_check_base()
	_finish()


func _check_layout(t: PeaksTerrain, s3: PeaksStage3) -> void:
	var ice := t.ice3
	_check(ice.tunnels.size() == GlacierIce.TUNNELS and ice.lines.size() >= 4 and ice.windows.size() >= 1,
		"lodowiec: %d tunele, %d linii, %d okna" % [ice.tunnels.size(), ice.lines.size(), ice.windows.size()])
	_check(t.hollow.z == 0.0 and t.glacier_half > PeaksTerrain.GLACIER_HALF, "etap 3: bez Doliny, szerszy lodowiec")
	var covered := true
	var steep := 0.0
	for tn in ice.tunnels:
		for i in range(0, tn.portal - 1):
			covered = covered and tn.surf_y[i] - tn.floor_y[i] > GlacierIce.ARCH_MID + GlacierIce.ARCH_H
		for i in tn.pts.size() - 1:
			steep = maxf(steep, absf(tn.floor_y[i + 1] - tn.floor_y[i]))
	_check(covered and steep < 0.95, "tunele mieszczą się pod lodem, podłoga do przejścia (%.2f)" % steep)
	var reach := _reachable(t)
	for body in [Thawborer.new(), Rimeweaver.new(), MimicTrue.new()]:
		body.position.y = -3000.0
		s3.level.add_child(body)
		var crit: Array = body.crit_spot()
		_check(crit.size() == 3 and crit[0] is Node3D, "%s ma mały czuły punkt" % body.scan_name())
		body.free()
	_check(_reached(t, reach, t.summit, PeaksTerrain.ARENA_R * 0.6), "z lądowiska da się dojść na płytę lodu")
	_check(_reached(t, reach, Vector2(ice.ark.x, ice.ark.y) + ice.ark_out * 3.0, 3.0), "z lądowiska da się dojść do wyrwy Arki")
	var portals := 0
	var holes := 0
	for tn in ice.tunnels:
		if _reached(t, reach, tn.pts[tn.pts.size() - 1], 3.5):
			portals += 1
		if _reached(t, reach, tn.pts[0], 6.5):
			holes += 1
	_check(portals + holes >= 4, "wejścia do tuneli osiągalne (%d portali, %d otworów)" % [portals, holes])
	# Ten sam układ z tego samego ziarna.
	var again := PeaksTerrain.new()
	again.terrain_seed = t.level_seed
	again.stage = 3
	again.position.y = -5000.0
	add_child(again)
	_check(again.ice3.ark == ice.ark and again.ice3.lines[0].a == ice.lines[0].a and again.ice3.tunnels[2].pts == ice.tunnels[2].pts,
		"układ lodowca powtarza się z ziarna mapy")
	again.free()
	_check(s3.slopes.size() <= 3 and s3._seracs.size() >= 6, "stoki lawinowe (%d), seraki (%d)" % [s3.slopes.size(), s3._seracs.size()])


func _check_shift(t: PeaksTerrain, player: Player, s3: PeaksStage3) -> void:
	var sh := s3.shift
	_check(sh.left >= GlacierShift.FIRST.x and sh.left <= GlacierShift.FIRST.y, "pierwsze przesunięcie po 90-150 s (%.0f)" % sh.left)
	var ln := t.ice3.lines[0]
	var mid := ln.a.lerp(ln.b, 0.3)
	var at := t.surface_point(mid.x, mid.y)
	await _stand(player, at)
	_check(absf(player.global_position.y - at.y) < 0.6, "na zamkniętej linii stoi się jak na lodzie (%.2f)" % (player.global_position.y - at.y))
	sh.enabled = true
	sh.left = 0.01
	await _frames(5)
	_check(sh.cue >= 0.0 and sh.pending.has(0), "zapowiedź: świecące pęknięcie na linii gracza")
	var hp := player.health
	var keep := at
	var until := Engine.get_physics_frames() + 1500
	while not ln.opened and Engine.get_physics_frames() < until:
		player.global_position = keep + Vector3(0, 0.05, 0)
		player.velocity = Vector3.ZERO
		await _physics(1)
	sh.enabled = false
	_check(ln.opened and player.health < hp, "lodowiec pęka, stojący na linii wpada (5 obrażeń)")
	await _physics(50)
	_check(player.global_position.y < at.y - 1.8, "farmer w nowej szczelinie (%.1f m niżej)" % (at.y - player.global_position.y))
	_check(t.mesh_height_at(mid.x, mid.y) < at.y - 2.0 and t.ice_at(mid.x, mid.y) > 0.8, "teren zna nową szczelinę")
	var out := t.surface_point(ln.b.x, ln.b.y)
	var max_step := 0.0
	var prev := t.mesh_height_at(mid.x, mid.y)
	for k in range(1, 20):
		var q := mid.lerp(ln.b, k / 19.0)
		var h := t.mesh_height_at(q.x, q.y)
		max_step = maxf(max_step, absf(h - prev) / maxf(mid.distance_to(ln.b) / 19.0, 0.01))
		prev = h
	_check(max_step < 1.0 and absf(out.y - prev) < 0.5, "ze szczeliny wychodzi się rampą (%.2f)" % max_step)
	_check(s3.weavers.size() >= 1 and not s3.weavers[0].spots.is_empty(), "do szczeliny leci Rimeweaver")
	var w := s3.weavers[0]
	w.global_position = w.spots[0].origin + Vector3(0, Rimeweaver.WEAVE_HEIGHT, 0)
	await _physics(4)
	_check(w.state == Rimeweaver.State.WEAVE, "Rimeweaver tka")
	hp = w.health
	w.take_hit(5.0)
	_check(absf(hp - w.health - 10.0) < 0.01, "tkający obrywa ×2")
	w.set("_timer", 0.01)
	await _physics(4)
	var webs := get_tree().get_nodes_in_group("rime_web")
	_check(webs.size() == 1, "szronowa sieć nad szczeliną")
	if not webs.is_empty():
		var web := webs[0] as RimeWeb
		await _stand(player, web.global_position)
		_check(web.supports(player.global_position) and s3.ground_mult(player.global_position) < 0.65, "po sieci da się przejść, spowalnia")
		until = Engine.get_physics_frames() + 900
		while not web.stuck and Engine.get_physics_frames() < until:
			await _physics(3)
		if not web.stuck:
			print("  (sieć %s, farmer %s, na podłodze %s)" % [web.global_transform, web.to_local(player.global_position), player.is_on_floor()])
		_check(web.stuck, "stojący 2 s przykleja się")
		player.dash_cooldown_left = 0.0
		player.dash(Vector3.RIGHT)
		await _physics(4)
		_check(not web.stuck, "dash odkleja")
	w.state = Rimeweaver.State.AIM
	w.global_position = player.global_position + Vector3(4, 4, 0)
	w.set("_timer", 0.0)
	await _physics(14)
	if not w.binding:  # dash jeszcze trwał
		w.state = Rimeweaver.State.AIM
		w.set("_timer", 0.0)
		await _physics(3)
	_check(w.binding and player.slow_multiplier <= 0.5, "nić wiąże farmera")
	w.take_hit(999.0)
	await _physics(2)
	_check(w.dead and not get_tree().get_nodes_in_group("rime_web").is_empty(), "zabity Rimeweaver zostawia sieć")
	var s := s3._seracs[0]
	if s.state != FallingSerac.State.STAND:
		s = s3._seracs.filter(func(x: FallingSerac) -> bool: return x.state == FallingSerac.State.STAND)[0]
	player.heal(1000.0)
	hp = player.health
	await _stand(player, s.global_position + Vector3(3.0, 0.5, 0))
	s.topple(player.global_position)
	until = Engine.get_physics_frames() + 900
	while s.state != FallingSerac.State.DOWN and Engine.get_physics_frames() < until:
		if s.state == FallingSerac.State.FALL:
			player.global_position = s.global_position + s.get("_dir") * 3.0 + Vector3(0, 0.6, 0)
		await _physics(1)
	_check(s.state == FallingSerac.State.DOWN and hp - player.health >= 24.0, "serak przewraca się na cień (25)")


func _check_tunnels(peaks: Node, t: PeaksTerrain, player: Player, s3: PeaksStage3) -> void:
	var tn := t.ice3.tunnels[0]
	# Wskok przez otwór: kołnierz, szyb, zaspa na dole.
	var hole := tn.pts[0]
	player.heal(1000.0)
	player.global_position = Vector3(hole.x, tn.surf_y[0] + 1.0, hole.y)
	player.velocity = Vector3.ZERO
	for i in 170:
		await _physics(1)
		if i % 15 == 0 and player.global_position.y > tn.floor_y[0] + 3.0 and i > 150:
			print("  (opada: %s v %s wspina %s podłoga %s sieć %s)" % [player.global_position.y - tn.floor_y[0], player.velocity, player.climb, player.is_on_floor(), s3.climbing])
	_check(player.global_position.y < tn.floor_y[0] + 1.6 and player.global_position.y > tn.floor_y[0] - 0.5,
		"przez wytopiony otwór wpada się do tunelu (%.1f nad podłogą)" % (player.global_position.y - tn.floor_y[0]))
	if s3.tunnel != 0:
		for i in player.get_slide_collision_count():
			print("  (farmer %s stoi na %s)" % [player.global_position, (player.get_slide_collision(i).get_collider() as Node).get_path()])
	_check(s3.tunnel == 0 and absf(s3.chill_mult(player.global_position) - 1.0) < 0.01, "w tunelu nie ma wiatru")
	_check(not (peaks.get("director") as SpawnDirector).enabled, "w tunelu reżyser nie dosyła stworów")
	# Podłoga na całej długości i portal na dole.
	var ok := true
	var query_space := player.get_world_3d().direct_space_state
	for f in range(3, tn.pts.size() - 2, 3):
		var c := tn.point(f)
		var q := PhysicsRayQueryParameters3D.create(c + Vector3(0, 1.6, 0), c - Vector3(0, 2.0, 0), 1)
		var hit := query_space.intersect_ray(q)
		if hit.is_empty() or absf((hit["position"] as Vector3).y - c.y) > 0.7:
			ok = false
	_check(ok, "podłoga tunelu i rampa portalu ciągłe")
	var clear := true
	for f in range(4, tn.pts.size() - 4, 2):
		var a := tn.point(f) + Vector3(0, 1.2, 0)
		var b := tn.point(f + 2) + Vector3(0, 1.2, 0)
		if not query_space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty():
			clear = false
	_check(clear, "przez tunel da się przejść na wylot")
	_check(s3.tunnels[0].veins.size() >= 2 and not s3.tunnels[0].veins[0].ramp, "żyły Frost Core w ścianach")
	_check(not tn.niches.is_empty(), "wnęki (%d)" % tn.niches.size())
	# Nad tunelem chodzi się po lodzie.
	var over := tn.pts[int(tn.portal * 0.5)]
	var hit2 := query_space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(over.x, tn.surf_y[int(tn.portal * 0.5)] + 6.0, over.y),
		Vector3(over.x, tn.surf_y[int(tn.portal * 0.5)] - 2.0, over.y), 1))
	_check(not hit2.is_empty(), "nad tunelem jest lód")
	# Thawborer: pod lodem nie do trafienia, wyskok pod graczem, głowa ×2, gorący otwór.
	var b := s3.borers[0]
	for x in s3.borers:
		x.set_physics_process(x == b)
	var spot := tn.point(tn.portal * 0.45)
	await _stand(player, spot)
	b.call("_dive")
	b.global_position = spot
	_check(not b.take_hit(10.0) and b.health == b.max_health, "Thawborer pod lodem nie obrywa")
	b.call("_start_cue")
	var hp := player.health
	b.set("_timer", 0.05)
	await _physics(8)
	_check(b.out() and player.health <= hp - Thawborer.EMERGE_DAMAGE + 0.1, "wyskok spod nóg: 15 obrażeń")
	await _physics(30)
	b.last_hit_point = b.head_point()
	hp = b.health
	b.take_hit(5.0)
	_check(absf(hp - b.health - 10.0) < 0.01, "głowa ×2")
	b.state = Thawborer.State.RETRACT
	b.set("_timer", 0.01)
	await _physics(4)
	var heat: Array = peaks.call("heat_at", b.global_position)
	_check(float(heat[0]) >= Thawborer.HOLE_HEAT, "otwór po nim grzeje")
	b.set_physics_process(false)
	# Przejście Hjaltara: we wnęce bezpiecznie, na środku 30 obrażeń.
	var nc := tn.niches[0]
	var side := tn.side(int(nc.x))
	var in_niche := tn.point(nc.x) + Vector3(side.x, 0, side.y) * nc.y * (GlacierIce.ARCH_R + 0.9)
	await _stand(player, in_niche)
	_check(t.ice3.in_niche(player.global_position), "wnęka: jest w niej miejsce na farmera")
	player.heal(1000.0)
	hp = player.health
	s3.wyrm.pass_tunnel(0)
	var until := Engine.get_physics_frames() + 1800
	while s3.wyrm.active and Engine.get_physics_frames() < until:
		await _physics(3)
	_check(player.health >= hp - 0.5 and GameState.knows(&"hjaltar", "niche"), "Hjaltar mija farmera we wnęce")
	await _stand(player, tn.point(tn.portal * 0.5))
	player.heal(1000.0)
	hp = player.health
	s3.wyrm.pass_tunnel(0)
	_check(s3.wyrm.cue >= GlacierWyrm.CUE - 0.01, "4 s zapowiedzi")
	until = Engine.get_physics_frames() + 1800
	while s3.wyrm.active and player.health >= hp and Engine.get_physics_frames() < until:
		await _physics(3)
	_check(hp - player.health >= GlacierWyrm.DAMAGE - 0.5, "na drodze Hjaltara 30 obrażeń")
	until = Engine.get_physics_frames() + 1800
	while s3.wyrm.active and Engine.get_physics_frames() < until:
		await _physics(3)
	s3.wyrm.pass_window(0)
	var win: Vector2 = t.ice3.windows[0]["c"]
	await _stand(player, t.surface_point(win.x, win.y))
	_check(absf(player.global_position.y - t.mesh_height_at(win.x, win.y)) < 0.6, "po oknie czystego lodu da się chodzić")
	until = Engine.get_physics_frames() + 1800
	while s3.wyrm.active and Engine.get_physics_frames() < until:
		player.global_position = t.surface_point(win.x, win.y) + Vector3(0, 0.1, 0)
		await _physics(3)
	_check(GameState.knows(&"hjaltar", "window"), "Hjaltara widać przez czysty lód")


func _check_ark(peaks: Node, player: Player, s3: PeaksStage3) -> void:
	var ark := s3.ark
	player.heal(1000.0)
	player.global_position = ark.global_transform * Vector3(-1.0, 0.8, 0)
	player.velocity = Vector3.ZERO
	await _frames(3)
	_check(ark.inside and s3.in_ark and ark.contains(player.global_position), "wyrwa prowadzi do środka Arki")
	await _physics(40)
	_check(absf(ark.to_inside(player.global_position).y) < 0.5, "w Arce jest podłoga (%.2f)" % ark.to_inside(player.global_position).y)
	_check(absf(s3.chill_mult(player.global_position) - 0.5) < 0.01 and peaks.day_night.indoor > 0.9, "w środku: wychłodzenie ×0,5, bez słońca")
	var heat: Array = peaks.call("heat_at", ark.from_inside(FrozenArk.REACTORS[0] + Vector3(-3.0, 0, 0)))
	_check(float(heat[0]) == FrozenArk.HEAT, "przy reaktorze +5 ciepła/s")
	var alloy := 0
	var pages := 0
	for n in s3.level.get_children():
		if n is Pickup and (n as Pickup).item_id == &"ark_alloy":
			alloy += 1
		elif n is Pickup and (n as Pickup).item_id == &"ark_log":
			pages += 1
	_check(alloy >= 6 and alloy <= 8 and pages == 3, "Ark Alloy (%d) i strony Ark Log (%d)" % [alloy, pages])
	# Z pierścienia da się wejść do każdej sali: promień na wysokości pasa przez drzwi.
	var space := player.get_world_3d().direct_space_state
	var open := 0
	for r: Dictionary in FrozenArk.ROOMS:
		var a := FrozenArk.ring_point(r["door"], FrozenArk.RING) + Vector3(0, 1.2, 0)
		var c: Vector3 = r["c"]
		var b := a.lerp(c + Vector3(0, 1.2, 0), 0.75)
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(ark.from_inside(a), ark.from_inside(b), 1)).is_empty():
			open += 1
	_check(open == FrozenArk.ROOMS.size(), "drzwi do wszystkich sal otwarte (%d)" % open)
	var p := FrozenArk.ENTRY
	var goal := FrozenArk.REACTOR_ROOM
	for k in 200:
		p = p.move_toward(FrozenArk.steer(p, goal), 0.5)
	_check(FrozenArk.room_of(p) == 0, "skorupy trafiają z wejścia do sali reaktorów")


func _check_mimic(peaks: Node, player: Player, s3: PeaksStage3) -> void:
	var crew := s3.crew
	var ark := s3.ark
	_check(crew.shells.size() == MimicCrew.SHELLS and crew.core_shell() != null, "cztery skorupy, jedna z rdzeniem")
	for s in crew.shells:
		s.set_physics_process(false)
	var core := crew.core_shell()
	_check(core.on_scanned() == "Life signs: ???" and core.revealed > 4.0, "skan rdzenia: Life signs: ???")
	await _frames(2)
	_check(crew.awake() and (peaks.get_node("HUD") as ExpeditionHud).boss_visible(), "skan budzi załogę (pasek)")
	var empty: MimicShell = crew.shells.filter(func(s: MimicShell) -> bool: return not s.core)[0]
	_check(empty.on_scanned() == "No life signs", "skan pustej: No life signs")
	var warmth: Warmth = peaks.get("warmth")
	warmth.value = 80.0
	player.global_position = empty.global_position + Vector3(1.5, 0.2, 0)
	empty.take_hit(10.0)
	await _frames(2)
	_check(not is_instance_valid(empty) or empty.dead, "pusta skorupa pęka")
	_check(warmth.value < 72.0 and crew.cloud > 0.5, "chmura szronu wychładza i oślepia")
	var hp := crew.health
	core.take_hit(10.0)
	_check(absf(hp - crew.health - 15.0) < 0.01, "odsłonięty rdzeń obrywa ×1,5")
	for k in 8:
		core.take_hit(10.0)
	_check(not core.core and crew.core_shell() != null and crew.core_shell() != core, "co 90 obrażeń rdzeń przeskakuje")
	# Powtarza ruchy farmera.
	var s0 := crew.core_shell()
	s0.set_physics_process(true)
	s0.hunting = true
	s0.set("_cool", 99.0)
	await _physics(50)
	_check(Vector2(s0.velocity.x, s0.velocity.z).length() < 0.5, "farmer stoi: skorupa stoi")
	s0.set_physics_process(false)
	crew.health = MimicCrew.HEALTH * 0.5 + 5.0
	crew.core_shell().take_hit(10.0)
	await _frames(3)
	_check(crew.phase == 2 and is_instance_valid(crew.body), "poniżej 50%: prawdziwa postać w sali reaktorów")
	var m := crew.body
	await _physics(100)
	_check(m.state != MimicTrue.State.EMERGE, "Mimic wychodzi ze skorupy")
	m.set_physics_process(false)
	hp = crew.health
	m.last_hit_point = m.global_transform * MimicTrue.LANTERN
	m.take_hit(10.0)
	_check(absf(hp - crew.health - 20.0) < 0.01, "latarnia ×2")
	# Echo strzału.
	m.set_physics_process(true)
	m.set("_lash", 99.0)
	var spot := ark.from_inside(FrozenArk.REACTOR_ROOM + Vector3(-6.0, 0.1, 2.0))
	await _stand(player, spot)
	player.heal(1000.0)
	var php := player.health
	s3.shot_fired(player.global_position + Vector3(0, 1.2, 0), m.global_position + Vector3(0, 2.0, 0), m)
	await _seconds(MimicTrue.ECHO_DELAY + 0.2)
	_check(php - player.health >= MimicTrue.ECHO_DAMAGE - 0.5, "echo strzału wraca tą samą linią (10)")
	# Wentyl.
	m.position = FrozenArk.REACTORS[0] + Vector3(-2.5, 0.1, 0)
	var reactor := get_tree().get_nodes_in_group("reactor")[0]
	s3.shot_fired(player.global_position, reactor.global_position, reactor)
	_check(m.state == MimicTrue.State.STUN, "para z wentyla ogłusza")
	for k in 60:
		if crew.dead:
			break
		m.last_hit_point = m.global_transform * MimicTrue.LANTERN
		m.take_hit(10.0)
	await _frames(3)
	var items := s3.level.get_children().filter(func(n: Node) -> bool: return n is Pickup)
	_check(s3.mimic_defeated and items.any(func(n: Pickup) -> bool: return n.how == "page_four"), "pokonany Mimic: czwarta strona Ark Log")
	_check(not items.any(func(n: Pickup) -> bool: return n.plan_id == &"plan_cryo_rifle"), "projekt Cryo Rifle nie wypada, gdy gracz ją ma")
	player.global_position = ark.from_inside(Vector3(0, 0.3, -20.4))
	await _frames(3)
	_check(not ark.inside and not s3.in_ark and player.global_position.distance_to(ark.global_position) < 12.0, "przez wyrwę wychodzi się na lodowiec")


func _check_cryo(peaks: Node, t: PeaksTerrain, player: Player, s3: PeaksStage3) -> void:
	var it := player.interaction as ExpeditionInteraction
	var slot := -1
	for i in it.slot_count():
		if it.slot_title(i) == "Cryo Rifle":
			slot = i
	_check(slot >= 0 and it.slot_icon(slot) == &"cryo_rifle", "Cryo Rifle: własny slot na pasku")
	var c := Rotling.new()
	c.ground_height = t.mesh_height_at
	s3.level.add_child(c)
	c.global_position = player.global_position + Vector3(3, 0, 0)
	for k in 3:
		CryoStatus.hit(c)
	_check(CryoStatus.is_frozen(c) and c.is_stunned(), "3 trafienia zamrażają")
	var p := Shardskipper.new()
	p.ground_height = t.mesh_height_at
	s3.level.add_child(p)
	for k in 4:
		CryoStatus.hit(p)
	_check(not CryoStatus.is_frozen(p), "stwór Szczytów wytrzymuje 4")
	CryoStatus.hit(p)
	_check(CryoStatus.is_frozen(p), "i zamarza po 5")
	c.queue_free()
	p.queue_free()


func _check_hjaltar(peaks: Node, t: PeaksTerrain, player: Player, s3: PeaksStage3) -> void:
	var plate := s3.plate
	var h := s3.hjaltar
	_check(plate.floes.size() >= 25 and h.seracs.size() == PeaksStage3.ARENA_SERACS, "płyta lodu (%d brył), %d seraków" % [plate.floes.size(), h.seracs.size()])
	_check((peaks.get("vents") as Array).all(func(v: Node3D) -> bool: return not plate.contains(v.global_position)), "ciepłe szczeliny na brzegu jeziora")
	var c := plate.global_position
	player.heal(1000.0)
	await _stand(player, c + Vector3(0, 0.2, 0))
	_check(absf(player.global_position.y - c.y) < 0.4 and h.awake(), "wejście na płytę budzi Hjaltara")
	_check((peaks.get_node("HUD") as ExpeditionHud).boss_visible() and not h.take_hit(50.0) and h.health == h.max_health, "pod lodem nie obrywa, pasek jest")
	# Faza 1: wyskok.
	h.call("_start_cue", player.global_position)
	h.set("_timer", 0.05)
	var hp := player.health
	await _physics(8)
	_check(h.state == Hjaltar.State.BREACH and player.health <= hp - 29.0, "wyskok spod lodu: 30 obrażeń")
	_check(plate.floes.any(func(f: IcePlate.Floe) -> bool: return f.gone), "w płycie przerębel")
	await _physics(40)
	h.last_hit_point = h.rig.segs[2].global_transform * Vector3(1.75, 0.1, 0)
	hp = h.health
	h.take_hit(10.0)
	_check(absf(hp - h.health - 20.0) < 0.01, "rdzeń w powietrzu ×2")
	# Woda: zabiera ciepło, po chwili wyjście na krę.
	var hole: IcePlate.Floe = plate.floes.filter(func(f: IcePlate.Floe) -> bool: return f.gone)[0]
	h.set_physics_process(false)
	var warmth: Warmth = peaks.get("warmth")
	warmth.value = 100.0
	player.heal(1000.0)
	player.global_position = plate.global_transform * Vector3(hole.c.x, -1.3, hole.c.y)
	player.velocity = Vector3.ZERO
	await _physics(20)
	_check(plate.in_water and warmth.value < 97.0, "woda: farmer pływa i marznie (%.0f)" % warmth.value)
	var until := Engine.get_physics_frames() + 360
	while plate.in_water and Engine.get_physics_frames() < until:
		if plate.exit_point(player.global_position) == Vector3.INF:
			player.global_position += Vector3(0.05, 0, 0)
		await _physics(2)
	_check(not plate.in_water and player.global_position.y > c.y - 0.3, "po sekundzie przy krawędzi wychodzi na lód")
	var near := hole.c
	var splash := s3.cryo_splash(plate.global_transform * Vector3(near.x, 4.0, near.y), plate.global_transform * Vector3(near.x, -2.0, near.y))
	_check(splash and plate.floe_at(plate.global_transform * Vector3(near.x, 0, near.y)) != null, "Cryo Rifle: strzał w wodę robi krę")
	# Faza 2: groby.
	h.set_physics_process(true)
	h.health = h.max_health * 0.74
	await _physics(3)
	_check(h.phase == 2, "faza 2 poniżej 75%")
	until = Engine.get_physics_frames() + 1800
	while h.state != Hjaltar.State.CRAWL and Engine.get_physics_frames() < until:
		await _physics(3)
	_check(h.state == Hjaltar.State.CRAWL, "wypełza na płytę")
	h.set_physics_process(false)
	var vent: EmberVent = (peaks.get("vents") as Array)[0]
	var tomb: IceTomb = h.call("_entomb", vent)
	_check(vent.heat == 0.0, "oddech zamyka ciepłą szczelinę w lodzie")
	for k in IceTomb.SHOTS:
		tomb.take_hit(10.0)
	_check(vent.heat > 0.0, "3 strzały rozbijają grób")
	h.call("_entomb_moth", player)
	var moth := get_tree().get_first_node_in_group("lantern_moth") as LanternMoth
	_check(moth != null and moth.frozen, "Lantern Moth zamrożona")
	h.tombs.back().ember(Vector3.ZERO)
	_check(not moth.frozen, "Thermal Pepper topi grób od razu")
	h.last_hit_point = h.rig.head.global_transform * Vector3(2.6, 0.45, 0.8)
	hp = h.health
	h.take_hit(10.0)
	_check(absf(hp - h.health - 20.0) < 0.01, "oczy ×2")
	# Faza 3: przelot, osłona, wdech.
	h.set_physics_process(true)
	h.health = h.max_health * 0.49
	await _physics(3)
	_check(h.phase == 3 and h.state == Hjaltar.State.RISE, "faza 3: wzlatuje")
	var sr := h.seracs[0]
	h.set("_dir", Vector3.RIGHT)
	_check(h.sheltered(sr.global_position + Vector3(2.0, 0, 0)) and not h.sheltered(sr.global_position - Vector3(3.0, 0, 0)), "za serakiem osłona od oddechu")
	await _stand(player, c + Vector3(0, 0.3, 0))
	if plate.floe_at(player.global_position) == null:
		player.global_position = plate.exit_point(player.global_position) if plate.exit_point(player.global_position) != Vector3.INF else player.global_position
	player.heal(1000.0)
	hp = player.health
	h.call("_start_line", player)
	until = Engine.get_physics_frames() + 1500
	while h.state != Hjaltar.State.INHALE and Engine.get_physics_frames() < until:
		await _physics(3)
	_check(h.state == Hjaltar.State.INHALE and h.passes == 1, "przelot z oddechem, potem wdech")
	_check(hp - player.health >= 24.0 or h.seracs.any(func(x: FallingSerac) -> bool: return x.wear > 0), "oddech rani albo kruszy osłonę")
	for k in 6:
		if h.state == Hjaltar.State.INHALE:
			h.last_hit_point = h.rig.mouth_point()
			h.take_hit(10.0)
	_check(h.state == Hjaltar.State.CRASH, "120 obrażeń w paszczę strąca go na płytę")
	# Faza 4: kry.
	h.health = h.max_health * 0.24
	until = Engine.get_physics_frames() + 1800
	while h.state != Hjaltar.State.SWIM and Engine.get_physics_frames() < until:
		player.heal(1000.0)
		await _physics(3)
	_check(h.phase == 4 and plate.broken and h.state == Hjaltar.State.SWIM, "faza 4: płyta rozpada się na kry")
	_check(h.seracs.is_empty(), "seraki runęły")
	player.heal(1000.0)
	h.take_hit(99999.0)
	await _physics(5)
	var items := s3.level.get_children().filter(func(n: Node) -> bool: return n is Pickup)
	_check(s3.hjaltar_defeated and peaks.get("boss_defeated") and items.any(func(n: Pickup) -> bool: return n.item_id == &"hjaltar_tusk")
		and items.any(func(n: Pickup) -> bool: return n.item_id == &"wyrm_core" and n.amount == 2)
		and items.any(func(n: Pickup) -> bool: return n.plan_id == &"plan_cryo_pylon"), "pokonany: kieł, Wyrm Core ×2, projekt Cryo Pylon")
	_check(not plate.broken, "jezioro zamarza")
	await _frames(220)
	var beacon := peaks.get_node("Level/EvacBeacon") as Node3D
	_check(beacon.global_position.distance_to(c) < GlacierIce.PLATE_R, "latarnia ląduje przy jeziorze")


func _check_base() -> void:
	_check(not Recipes.get_recipe(&"cryo_rifle").is_empty() and not Recipes.get_recipe(&"cryo_pylon").is_empty(), "przepisy: Cryo Rifle, Cryo Pylon")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var res := Raid.resolve([{"id": "voidberry", "x": 0.0, "y": 0.0, "z": 0.0, "stage": 1}], [{"id": "cryo_pylon", "x": 2.0, "y": 0.0, "z": 0.0}], 0, rng)
	_check(int((res["repelled"] as Dictionary).get(&"cryo_pylon", 0)) == 3, "Cryo Pylon zamraża do 3 szkodników")
	var farm := Farm.new()
	add_child(farm)
	GameState.add_resource(&"cryo_pylon", 1)
	var pylon := farm.place_harp(Vector3.ZERO, &"cryo_pylon")
	_check(pylon is CryoPylon and GameState.structures.any(func(e: Dictionary) -> bool: return e["id"] == "cryo_pylon"), "Cryo Pylon staje w bazie i zapisuje się")
	farm.take_harp(pylon)
	_check(GameState.get_resource(&"cryo_pylon") == 1, "Pylon wraca do magazynu")
	farm.queue_free()


func _seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout
