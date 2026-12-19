extends "res://tests/_peaks_shots.gd"
## Zrzuty z gry dla Mroźnych Szczytów III (etap 3 „Noc Polarna”): lodowiec z linią przesunięcia i szczeliną, tunel, Arka,
## The Mimic Crew, Serce Lodowca, Hjaltar, kry. Pomocnicy kadrów z tests/_peaks_shots.gd.
## Uruchom (z oknem, nie headless):
##   Godot_v4.7.2-stable_win64.exe --path . --windowed --resolution 1600x900 res://tests/_peaks3_shots.tscn
## Wynik: art/source/sketches/peaks_ingame_3*.png. Po "--": only=30,33 (tylko te kadry), seed=N.


func _want(n: String) -> bool:
	return _only.is_empty() or _only.has(n)


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=")
		if kv.size() == 2 and kv[0] == "only":
			_only = kv[1].split(",")
		elif kv.size() == 2 and kv[0] == "seed":
			seed_value = int(kv[1])
	GameState.save_path = "user://test_peaks_shots.json"
	GameState.new_game()
	GameState.time_of_day = 0.42
	GameState.start_run({}, {"biome": &"peaks", "level": 3, "any_level": true})
	_peaks = PEAKS.instantiate()
	_peaks.set("return_scene", "")
	(_peaks.get_node("Level/Terrain") as PeaksTerrain).terrain_seed = seed_value
	add_child(_peaks)
	await _frames(5)
	_peaks.day_night.drive_clock = false
	(_peaks.get_node("HUD") as CanvasLayer).visible = false
	_terrain = _peaks.get_node("Level/Terrain") as PeaksTerrain
	_player = _peaks.get_node("Player") as Player
	_player.input_enabled = false
	_player.fall_damage = false
	_cam = Camera3D.new()
	_cam.far = 2000.0
	add_child(_cam)
	var s3 := _peaks.get("stage2") as PeaksStage3
	(_peaks.get("director") as SpawnDirector).packs = []
	s3.whiteout.left = 9999.0
	s3.shift.enabled = false
	s3.wyrm.enabled = false
	var t := _terrain
	var ice := t.ice3
	if _want("30"):  # lodowiec z góry
		var g := ice.gp(t.glacier_s[-1] * 0.55, 0.0)
		var low := ice.gp(t.glacier_s[-1] * 0.95, 10.0)
		var cam := Vector3(low.x, t.mesh_height_at(low.x, low.y) + 34.0, low.y)
		await _cam_shot("30_glacier", cam, t.surface_point(g.x, g.y), 0.42, 62.0)
	if _want("31"):  # pęknięcie, potem szczelina z siecią
		var k := ice.lines.size() / 2
		var ln := ice.lines[k]
		var m := ln.a.lerp(ln.b, 0.5)
		var d := (ln.b - ln.a).normalized()
		var dn := ice.gd(t.line_distance("glacier", m.x, m.y))
		var c2 := m + Vector2(-d.y, d.x) * 13.0
		if t.mesh_height_at(c2.x, c2.y) < t.mesh_height_at(m.x, m.y):
			c2 = m - Vector2(-d.y, d.x) * 13.0
		var cam := t.surface_point(c2.x, c2.y) + Vector3(0, 5.0, 0)
		_player.global_position = t.surface_point(m.x, m.y) + Vector3(0, 0.2, 0)
		s3.shift.enabled = true
		s3.shift.left = 0.0
		await _seconds2(1.2)
		await _cam_shot("31_crack", t.surface_point(ln.b.x, ln.b.y) + Vector3(d.x, 0, d.y) * 5.0 + Vector3(0, 5.5, 0), t.surface_point(m.x, m.y), 0.45, 62.0)
		await _seconds2(2.5)
		s3.shift.enabled = false
		for w in s3.weavers:
			w.global_position = t.surface_point(ln.a.x, ln.a.y) + Vector3(0, 3.0, 0)
		await _seconds2(7.0)
		await _cam_shot("31_crevasse", cam, t.surface_point(m.x, m.y), 0.45, 62.0)
		if not s3.weavers.is_empty():
			var w := s3.weavers[0]
			w.set_physics_process(false)
			await _cam_shot("31_weaver", w.global_position + Vector3(3.5, 0.6, 3.5), w.global_position, 0.45, 55.0)
			await _cam_shot("31_weaver_night", w.global_position + Vector3(3.5, 0.6, 3.5), w.global_position, 0.93, 55.0)
	if _want("32"):  # tunel: otwór, portal, wnętrze
		var tn := ice.tunnels[1]
		var h := tn.pts[0]
		var hd := tn.dir(0)
		await _cam_shot("32_hole", Vector3(h.x + hd.x * 9.0, tn.surf_y[0] + 4.5, h.y + hd.y * 9.0), Vector3(h.x, tn.surf_y[0], h.y), 0.45, 60.0)
		var last := tn.pts.size() - 1
		var pd := tn.dir(last)
		var pe := tn.pts[last] + pd * 7.0
		await _cam_shot("32_portal", Vector3(pe.x, t.mesh_height_at(pe.x, pe.y) + 2.6, pe.y), tn.point(tn.portal) + Vector3(0, 2.0, 0), 0.45, 60.0)
		var f0 := float(tn.portal)
		for nm in ["Tunnel1/Portal", "Tunnel1/Lintel", ""]:
			await _cam_shot("32_portal_" + String(nm).get_file(), tn.point(f0 + 7.0) + Vector3(0, 3.0, 0), tn.point(f0) + Vector3(0, 2.2, 0), 0.45, 70.0)
			if nm != "":
				(s3.level.get_node(nm) as Node3D).visible = false
		(s3.level.get_node("Tunnel1/Portal") as Node3D).visible = true
		(s3.level.get_node("Tunnel1/Lintel") as Node3D).visible = true
		_player.global_position = tn.point(9.0) + Vector3(0, 0.2, 0)
		await _seconds2(1.5)
		var b := s3.borers.filter(func(x: Thawborer) -> bool: return String(x.name).begins_with("TunnelBorer1"))[0] as Thawborer
		b.global_position = tn.point(17.0)
		b._start_cue()
		b.set("_timer", 0.01)
		await _seconds2(0.8)
		await _cam_shot("32_tunnel", tn.point(6.0) + Vector3(0, 2.2, 0), tn.point(17.0) + Vector3(0, 1.8, 0), 0.45, 72.0)
		b.set_physics_process(false)
		await _cam_shot("32_borer", tn.point(12.0) + Vector3(0, 1.7, 0), b.global_position + Vector3(0, 2.0, 0), 0.45, 62.0)
		s3.wyrm.pass_tunnel(1)
		await _seconds2(4.6)
		await _cam_shot("32_wyrm", tn.point(tn.portal - 4.0) + Vector3(0, 2.2, 0), tn.point(4.0) + Vector3(0, 2.0, 0), 0.45, 72.0)
		await _seconds2(6.0)
	if _want("33"):  # okno czystego lodu
		var w := ice.windows[0]
		var c: Vector2 = w["c"]
		_player.global_position = t.surface_point(c.x, c.y) + Vector3(4, 0.5, 0)
		s3.wyrm.pass_window(0)
		await _seconds2(6.2)
		var at := t.surface_point(c.x, c.y)
		await _cam_shot("33_window", at + Vector3(5, 10, 5), at, 0.45, 62.0)
	var ark := s3.ark
	if _want("34"):  # Arka z zewnątrz
		var o := ark.global_transform * Vector3(-30.0, 0, -14.0)
		o.y = maxf(t.mesh_height_at(o.x, o.z) + 7.0, ark.global_position.y + 9.0)
		_player.global_position = ark.outside_point() + Vector3(0, 0.5, 0)
		await _cam_shot("34_ark", o, ark.global_position + Vector3(0, 4.0, 0), 0.42, 70.0)
		await _cam_shot("34_ark_night", o, ark.global_position + Vector3(0, 4.0, 0), 0.93, 70.0)
		await _cam_shot("34_breach", ark.global_transform * Vector3(-10.0, 3.0, 2.0), ark.global_position + Vector3(0, 2.0, 0), 0.45, 60.0)
	if _want("35"):  # wnętrze
		_player.global_position = ark.global_transform * Vector3(-1.0, 0.8, 0)
		await _seconds2(1.2)
		for s in s3.crew.shells:
			s.set_physics_process(false)
		var pos := [FrozenArk.ring_point(66.0, 12.3), FrozenArk.ring_point(52.0, 11.4), FrozenArk.ring_point(40.0, 12.6)]
		for k in 3:
			s3.crew.shells[k].position = pos[k] + Vector3(0, 0.05, 0)
			s3.crew.shells[k].rotation.y = deg_to_rad(90.0 + 66.0 - 12.0 * k)
		var core := s3.crew.core_shell()
		if core:
			core.core = false
		s3.crew.shells[1].core = true
		s3.crew.shells[1].on_scanned()
		s3.crew.shells[1].set_physics_process(true)
		s3.crew.shells[1].hunting = false
		await _cam_shot("35_corridor", ark.from_inside(FrozenArk.ring_point(86.0, 12.0) + Vector3(0, 1.9, 0)), ark.from_inside(FrozenArk.ring_point(52.0, 12.0) + Vector3(0, 1.2, 0)), 0.45, 72.0)
		await _cam_shot("35_shell", s3.crew.shells[1].global_position + Vector3(1.6, 1.5, 1.8), s3.crew.shells[1].global_position + Vector3(0, 1.1, 0), 0.45, 55.0)
		await _cam_shot("35_pods", ark.from_inside(Vector3(0, 2.0, 18.0)), ark.from_inside(Vector3(0, 1.3, 26.0)), 0.45, 72.0)
		await _cam_shot("35_bridge", ark.from_inside(Vector3(-18.5, 2.0, 0)), ark.from_inside(Vector3(-27.0, 1.6, 0)), 0.45, 72.0)
		s3.crew.health = 170.0
		s3.crew._reveal()
		await _seconds2(3.0)
		var m := s3.crew.body
		m.set_physics_process(false)
		m.position = Vector3(29.0, 0.0, 0)
		await _cam_shot("35_reactor", ark.from_inside(Vector3(19.5, 3.0, 1.2)), ark.from_inside(Vector3(29.0, 2.0, 0)), 0.45, 74.0)
		ark.leave()
	if _want("36"):  # Serce Lodowca i Hjaltar
		var pl := s3.plate
		var c := pl.global_position
		var r := (t.ramp[0] - t.summit).normalized()
		var rim := c + Vector3(r.x, 0, r.y) * 29.0 + Vector3(0, 13.0, 0)
		_player.global_position = t.surface_point(t.ramp[0].x, t.ramp[0].y)
		await _cam_shot("36_heart", rim, c, 0.45, 70.0)
		var hj := s3.hjaltar
		hj.wake()
		await _seconds2(3.0)
		await _cam_shot("36_shadow", c + Vector3(0, 14.0, 12.0), c, 0.45, 70.0)
		hj._start_cue(c + Vector3(4, 0, 2))
		await _seconds2(2.2)
		await _cam_shot("36_breach", c + Vector3(r.x, 0, r.y) * 17.0 + Vector3(0, 3.5, 0), c + Vector3(0, 5.0, 0), 0.45, 75.0)
		hj.health = 1100.0
		_player.global_position = c + Vector3(0, 0.5, 0)
		_player.heal(1000.0)
		await _seconds2(9.0)
		hj.set_physics_process(false)
		for s in hj.seracs:
			s.visible = false
		await _cam_shot("36_head", hj.rig.at(0.0) + hj.rig.forward() * 12.0 + Vector3(3, 2.5, 0), hj.rig.at(0.0), 0.45, 60.0)
		for s in hj.seracs:
			s.visible = true
		hj.set_physics_process(true)
		await _cam_shot("36_crawl", hj.rig.at(0.0) + hj.rig.forward() * 11.0 + Vector3(0, 4.0, 0), hj.rig.at(4.0), 0.45, 70.0)
		hj.health = 700.0
		await _seconds2(4.0)
		await _cam_shot("36_fly", c + Vector3(0, 2.5, 0), hj.rig.at(6.0), 0.45, 80.0)
		hj.health = 350.0
		await _seconds2(9.0)
		await _cam_shot("36_floes", rim, c, 0.45, 70.0)
		await _cam_shot("36_floes_night", rim, c, 0.93, 70.0)
	print("koniec")
	get_tree().quit()


func _seconds2(s: float) -> void:
	await get_tree().create_timer(s).timeout
