extends "res://tests/_peaks_shots.gd"
## Zrzuty z gry dla Mroźnych Szczytów II (etap 2 „Zamieć i Lawina”): Dolina, lodowa hala z zewnątrz i w środku,
## stok pod nawisem, cienki lód, lodospad, zamieć, nowe stwory. Pomocnicy kadrów z tests/_peaks_shots.gd.
## Uruchom (z oknem, nie headless):
##   Godot_v4.7.2-stable_win64.exe --path . --windowed --resolution 1600x900 res://tests/_peaks2_shots.tscn
## Wynik: art/source/sketches/peaks_ingame_2*.png. Po "--": only=20,22 (tylko te kadry), seed=N.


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
	GameState.start_run({}, {"biome": &"peaks", "level": 2, "any_level": true})
	var t0 := Time.get_ticks_msec()
	_peaks = PEAKS.instantiate()
	_peaks.set("return_scene", "")
	(_peaks.get_node("Level/Terrain") as PeaksTerrain).terrain_seed = seed_value
	add_child(_peaks)
	print("wczytanie: %d ms" % (Time.get_ticks_msec() - t0))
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
	var s2 := _peaks.get("stage2") as PeaksStage2
	var director := _peaks.get("director") as SpawnDirector
	director.enabled = false
	var t := _terrain
	# 20. Dolina Kryształowych Golemów: z brzegu na krąg golemów i Wardena (dzień i noc).
	if s2.hollow:
		var hc := s2.hollow.global_position
		var dir := (Vector3(t.pad_center.x, 0, t.pad_center.y) - Vector3(hc.x, 0, hc.z)).normalized()
		var cam := hc + dir * 24.0
		cam.y = t.mesh_height_at(cam.x, cam.z) + 7.0
		_player.global_position = hc + dir * 12.0
		await _cam_shot("20_hollow", cam, hc + Vector3(0, 2.0, 0), 0.42, 62.0)
		await _cam_shot("20_hollow_night", cam, hc + Vector3(0, 2.0, 0), 0.93, 62.0)
		var w := s2.warden
		await _cam_shot("20_warden_close", w.global_position + Vector3(6.0, 3.0, 6.0), w.global_position + Vector3(0, 1.8, 0), 0.45, 55.0)
	# 21. Lodowa hala z zewnątrz (z końca szlaku na wylot) i 22. w środku (Matrona za filarami).
	var hall := s2.hall
	var mouth := hall.mouth
	var outside := t.trail_point(0.985) + Vector3(0, 5.0, 0)
	await _cam_shot("21_hall_outside", outside, hall.global_position + Vector3(0, 8.0, 0), 0.45, 62.0)
	var side := Vector3.UP.cross(mouth).normalized()
	var inside := hall.global_position + mouth * hall.radius * 0.55 + side * 5.0
	inside.y = t.mesh_height_at(inside.x, inside.z) + 3.0
	_player.global_position = inside + Vector3(0, -2.5, 0)
	await _frames(10)
	await _cam_shot("22_hall_inside", inside, s2.matron.global_position + Vector3(0, 2.0, 0), 0.45, 70.0)
	# 23. Stok lawinowy: z dołu na nawis i skały.
	if not s2.slopes.is_empty():
		var sl := s2.slopes[0]
		var low := sl.point_at(sl.length() * 0.95)
		var sd := Vector3.UP.cross(sl.fall_dir(0.0)).normalized()
		var cam := low + sd * 14.0 + sl.fall_dir(sl.length()) * 6.0 + Vector3(0, 5.0, 0)
		cam.y = maxf(cam.y, t.mesh_height_at(cam.x, cam.z) + 2.0)
		await _cam_shot("23_slope", cam, sl.top(), 0.45, 55.0)
		sl.tension = 80.0
		await _cam_shot("23_slope_crack", sl.top() + sl.fall_dir(0.0) * 14.0 + sd * 6.0 + Vector3(0, 3.0, 0), sl.top(), 0.45, 55.0)
	# 24. Cienki lód z Frostskaterem.
	if not s2.thin_ice.is_empty():
		var ice := s2.thin_ice[0]
		var fs := Frostskater.new()
		fs.ground_height = t.mesh_height_at
		fs.ice_at = t.ice_at
		_peaks.get_node("Level").add_child(fs)
		fs.global_position = ice.global_position + ice.global_basis.x * 5.0
		fs.set_physics_process(false)
		var cam := ice.global_position + ice.global_basis.z * 9.0 + Vector3(0, 3.5, 0)
		await _cam_shot("24_thin_ice", cam, ice.global_position, 0.45, 55.0)
		await _cam_shot("24_thin_ice_night", cam, ice.global_position, 0.93, 55.0)
	# 25. Lodospad.
	if not s2.icefalls.is_empty():
		var f := s2.icefalls[0]
		var cam := f.base + f.out * 12.0 + f.right() * 4.0 + Vector3(0, 3.0, 0)
		cam.y = maxf(cam.y, t.mesh_height_at(cam.x, cam.z) + 1.8)
		await _cam_shot("25_icefall", cam, f.base.lerp(f.lip, 0.5), 0.45, 60.0)
	# 26. Zamieć i Echoveil.
	var pad := t.pad_point()
	_player.global_position = pad + Vector3(0, 0.3, 0)
	s2.whiteout.force(60.0)
	await _frames(240)
	s2._spawn_echoveils()
	await _frames(10)
	for e in s2.echoveils:
		e.global_position = pad + Vector3(6.0, 3.0, -4.0)
		e.set_physics_process(false)
	await _player_shot3("26_whiteout", pad, pad + Vector3(6, 0, -4), 0.45, -4.0)
	await _player_shot3("26_whiteout_night", pad, pad + Vector3(6, 0, -4), 0.93, -4.0)
	print("koniec")
	get_tree().quit()
