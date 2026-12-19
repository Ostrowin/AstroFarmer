extends Node
## Zrzuty z gry dla Mroźnych Szczytów (do oceny wyglądu): stałe ziarno terenu, kadry jak w szkicu, dzień, zmierzch, noc.
## Uruchom (z oknem, nie headless):
##   Godot_v4.7.2-stable_win64.exe --path . --windowed --resolution 1600x900 res://tests/_peaks_shots.tscn
## Wynik: art/source/sketches/peaks_ingame_*.png. Po "--": only=1,5 (tylko te kadry), seed=N (inny teren),
## out=FOLDER (zrzuty do innego folderu, np. porównanie przed i po zmianie).

const PEAKS := preload("res://scenes/levels/expedition_peaks.tscn")
const OUT := "res://art/source/sketches/peaks_ingame_%s.png"

var seed_value := 4242
var _out := ProjectSettings.globalize_path(OUT)
var _peaks: Node3D
var _terrain: PeaksTerrain
var _player: Player
var _cam: Camera3D
var _only: PackedStringArray = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=")
		if kv.size() == 2 and kv[0] == "only":
			_only = kv[1].split(",")
		elif kv.size() == 2 and kv[0] == "seed":
			seed_value = int(kv[1])
		elif kv.size() == 2 and kv[0] == "out":
			_out = kv[1].path_join(OUT.get_file())
			DirAccess.make_dir_recursive_absolute(kv[1])
	GameState.save_path = "user://test_peaks_shots.json"
	GameState.new_game()
	GameState.time_of_day = 0.42
	GameState.start_run({}, {"biome": &"peaks"})
	PeaksLandmarks.debug_climb = _only.has("14")  # 14: kolizje wspinaczki widoczne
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
	var t := _terrain
	var pad := t.pad_center
	var to_summit := (t.summit - pad).normalized()
	# 1. Z lądowiska na masyw (robot po jednej stronie, szczyt w chmurze).
	await _player_shot("1_valley_day", pad - to_summit * 2.0, t.summit, 0.42, -2.0)
	# 2. Czytanie gór: przy zamarzniętym strumieniu najbliżej lądowiska.
	var sp := _nearest(t.stream, pad + to_summit * 30.0)
	var sdir := (t.stream[mini(sp + 1, t.stream.size() - 1)] - t.stream[sp]).normalized()
	var across := Vector2(-sdir.y, sdir.x)
	await _player_shot("2_reading", t.stream[sp] - across * 5.0, t.stream[sp] + across * 8.0, 0.45, -16.0)
	# 3. Szlak w połowie drogi, o zmierzchu.
	var a := t.trail_point(0.55)
	var b := t.trail_point(0.6)
	await _player_shot3("3_trail_dusk", a, b, 0.73, -6.0)
	# 4. Parujące Źródła od dołu.
	var low := t.pools[t.pools.size() - 1]
	var top := t.pools[1]
	var down := (Vector2(low.x, low.y) - Vector2(top.x, top.y)).normalized()
	var from := Vector2(low.x, low.y) + down * 9.0
	await _cam_shot("4_springs", Vector3(from.x, t.mesh_height_at(from.x, from.y) + 2.6, from.y),
		Vector3(top.x, top.w + 1.0, top.y), 0.45)
	# 5. Zamarznięty robot z półki.
	var rp := t.robot_point()
	var f3 := Vector3(t.robot_facing.x, 0, t.robot_facing.y)
	var side := Vector3(-f3.z, 0, f3.x)
	var c5 := rp + f3 * 52.0 + side * 14.0
	c5.y = maxf(t.mesh_height_at(c5.x, c5.z), rp.y - 4.0) + 4.0
	_player.global_position = rp + f3 * 28.0 + side * 5.0 + Vector3(0, 0.5, 0)
	await _cam_shot("5_robot", c5, rp + f3 * 6.0 + Vector3(0, 16.0, 0), 0.43)
	# 6. Kocioł na szczycie w śnieżycy.
	var ac := t.summit
	var c6 := ac + (pad - ac).normalized() * 14.0
	await _player_shot("6_summit_blizzard", c6, ac + (ac - pad).normalized() * 10.0, 0.45, -4.0)
	# 7. Noc z lądowiska (zorza).
	await _player_shot("7_night", pad - to_summit * 2.0, t.summit, 0.93, 6.0)
	# 8. Z góry (techniczny, bez śnieżycy).
	var weather := _peaks.get_node("Level/Weather") as PeaksWeather
	if weather:
		weather.blizzard.visible = false
		weather.cap.visible = false
	await _cam_shot("8_overview", Vector3(260, 330, 260), Vector3(-10, 30, -10), 0.42, 40.0)
	if weather:
		weather.blizzard.visible = true
		weather.cap.visible = true
	# 9. Wychłodzenie w grze: pasek ciepła pod Przebudzeniem, szron na brzegach ekranu; farmer na szlaku pod śnieżycą.
	# 10. Ciepła szczelina w kotle (w śnieżycy). 11. Krzak Thermal Peppera przy basenie źródeł.
	await _cold_shot(t)
	var vents: Array = _peaks.get("vents")
	if not vents.is_empty():
		var v := (vents[0] as Node3D).global_position
		var out := Vector3(v.x - t.summit.x, 0, v.z - t.summit.y).normalized()
		var vp := v + out * 3.2
		vp = t.surface_point(vp.x, vp.z)
		await _player_shot3("10_vent", vp, v, 0.45, -18.0)
		await _player_shot3("10_vent_night", vp, v, 0.93, -18.0)
	var bushes: Array = _peaks.get("pepper_bushes")
	if not bushes.is_empty():
		var bp := (bushes[0] as Node3D).global_position
		var pl := t.springs_center
		var away := Vector3(bp.x - pl.x, 0, bp.z - pl.y).normalized()
		var pp := bp + away * 2.4
		pp = t.surface_point(pp.x, pp.z)
		await _player_shot3("11_pepper", pp, bp, 0.45, -20.0)
		await _player_shot3("11_pepper_night", pp, bp, 0.93, -20.0)
	# 12. Stworzenia gór na śniegu: stado Shardskipperów i Gale Piper (dzień i noc).
	await _creature_shot(t)
	# 13. Pułapka Cagefrond zamknięta na farmerze; Driftroller w kuli i rozbity.
	await _trap_shot(t)
	# 14. Wejście na robota (z prawej strony i z przodu; z "only=14" widać kolizje ramienia i dłoni).
	await _climb_shot()
	# 15. Steamtusk w basenie (spokojny i z uniesionymi łuskami). 16. Boss w kotle: kocury i Hoarfrost w śnieżycy.
	await _tusk_shot(t)
	await _boss_shot(t)
	get_tree().quit()


func _tusk_shot(t: PeaksTerrain) -> void:
	if _skip("15_tusk"):
		return
	var tusk: Steamtusk = _peaks.get("steamtusk")
	if tusk == null:
		return
	tusk.set_physics_process(false)
	var c := tusk.global_position
	var front := tusk.global_basis.z
	var cam := c + front * 7.5 + Vector3(0, 3.0, 0) + tusk.global_basis.x * 3.0
	await _cam_shot("15_tusk", cam, c + Vector3(0, 1.0, 0), 0.45, 50.0)
	tusk.call("_set_vent", true)
	await _cam_shot("15_tusk_vent_night", cam, c + Vector3(0, 1.0, 0), 0.93, 50.0)
	tusk.call("_set_vent", false)
	tusk.set_physics_process(true)


func _boss_shot(t: PeaksTerrain) -> void:
	if _skip("16_boss"):
		return
	var pride: RimecatPride = _peaks.get("pride")
	var c := t.arena_point()
	_player.global_position = c + Vector3(0, 0.5, 0)
	_player.reset_fall()
	await _frames(5)
	pride.start()
	for cat in pride.cats:
		cat.circle_radius = 6.0
	for k in pride.cats.size():
		if k < 1:
			pride.cats[k].take_hit(1000.0, c)
	await _frames(10)
	pride.kills = RimecatPride.CAT_KILLS
	await _frames(120)
	pride.set_process(false)
	for node in _peaks.get_node("Level").get_children():
		if node is Rimecat:
			node.set_physics_process(false)
	var mother := pride.matriarch
	var look := mother.global_position if mother else c
	await _player_shot3("16_boss", c - (look - c).normalized() * 3.0, look, 0.45, -6.0)
	await _player_shot3("16_boss_night", c - (look - c).normalized() * 3.0, look, 0.93, -6.0)


func _climb_shot() -> void:
	if _skip("14_climb"):
		return
	var lm := _peaks.get("landmarks") as PeaksLandmarks
	var r := lm.robot
	var palm := lm.palm_point()
	await _cam_shot("14_climb_side", r.to_global(Vector3(-55, 22, 8)), r.to_global(Vector3(-12, 16, 6)), 0.45, 55.0)
	await _cam_shot("14_climb_front", r.to_global(Vector3(-30, 14, 50)), r.to_global(Vector3(-12, 16, 6)), 0.45, 55.0)
	await _cam_shot("14_climb_palm", palm + r.global_basis * Vector3(-6, 3, 6), palm, 0.45, 60.0)


func _trap_shot(t: PeaksTerrain) -> void:
	if _skip("13_traps"):
		return
	var director: SpawnDirector = _peaks.get("director")
	director.enabled = false
	var cages: Array = _peaks.get("cagefronds")
	if not cages.is_empty():
		var cage := cages[0] as Cagefrond
		var c := cage.global_position
		_player.global_position = c + Vector3(0, 0.4, 0)
		_player.reset_fall()
		await _frames(20)
		cage.set_physics_process(false)  # zostaje zamknięta na zrzut
		var cam := _clear_view(c + Vector3(0, 0.8, 0), 4.0, 1.8)
		await _cam_shot("13_traps_cage", cam, c + Vector3(0, 0.7, 0), 0.45, 50.0)
		await _cam_shot("13_traps_cage_night", cam, c + Vector3(0, 0.7, 0), 0.93, 50.0)
		cage.set_physics_process(true)
		var open_cage := cages[1] as Cagefrond
		var oc := open_cage.global_position
		await _cam_shot("13_traps_armed", _clear_view(oc, 3.5, 1.6), oc, 0.45, 50.0)
		await _cam_shot("13_traps_armed_night", _clear_view(oc, 3.5, 1.6), oc, 0.93, 50.0)
	var level := _peaks.get_node("Level")
	var at := t.surface_point(t.pad_center.x + 18, t.pad_center.y + 6)
	var shell := SpawnDirector.make_creature("driftroller") as Driftroller
	shell.ground_height = t.mesh_height_at
	level.add_child(shell)
	shell.global_position = at
	shell.set_physics_process(false)
	var bare := SpawnDirector.make_creature("driftroller") as Driftroller
	bare.ground_height = t.mesh_height_at
	level.add_child(bare)
	var bp := t.surface_point(at.x + 4.5, at.z + 1.0)
	bare.global_position = bp
	bare.call("_break")
	await _frames(2)
	bare.set("_timer", 0.0)
	bare.set_physics_process(true)
	await _frames(60)
	bare.set_physics_process(false)
	var mid := at.lerp(bp, 0.5)
	var cam2 := _clear_view(mid + Vector3(0, 1.2, 0), 8.0, 1.8)
	await _cam_shot("13_traps_roller", cam2, mid + Vector3(0, 1.2, 0), 0.45, 50.0)
	await _cam_shot("13_traps_roller_night", cam2, mid + Vector3(0, 1.2, 0), 0.93, 50.0)
	shell.queue_free()
	bare.queue_free()


func _creature_shot(t: PeaksTerrain) -> void:
	if _skip("12_creatures"):
		return
	var director: SpawnDirector = _peaks.get("director")
	director.enabled = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var spot := Vector3.INF
	for i in 4000:
		var x := rng.randf_range(-150, 150)
		var z := rng.randf_range(-150, 150)
		if t.snow_at(x, z) > 0.9 and t.slope_at(x, z) < 0.06 and t.ice_at(x, z) < 0.05 and not t.near_pad(x, z, 25.0) \
				and t.slope_at(x + 8, z) < 0.1 and t.slope_at(x, z + 8) < 0.1:
			spot = t.surface_point(x, z)
			break
	if spot == Vector3.INF:
		return
	var level := _peaks.get_node("Level")
	var made: Array[ForestCreature] = []
	for k in 3:
		var c := SpawnDirector.make_creature("shardskipper")
		c.ground_height = t.mesh_height_at
		level.add_child(c)
		var p := spot + Vector3(3.0 + k * 1.4, 0, -2.0 + k * 1.6)
		c.global_position = t.surface_point(p.x, p.z)
		made.append(c)
	var piper := SpawnDirector.make_creature("gale_piper")
	piper.ground_height = t.mesh_height_at
	level.add_child(piper)
	var pp := spot + Vector3(7.5, 0, 2.5)
	piper.global_position = t.surface_point(pp.x, pp.z)
	made.append(piper)
	var look := spot + Vector3(5, 0, 0.5)
	for c in made:
		c.set_physics_process(false)  # zbliżenie: stwory stoją
	var center := t.surface_point(spot.x + 5.5, spot.z + 0.8)
	var cam_at := _clear_view(center + Vector3(0, 0.9, 0), 6.5, 2.2)
	await _cam_shot("12b_creatures_close", cam_at, center + Vector3(0, 0.9, 0), 0.45, 50.0)
	await _cam_shot("12b_creatures_close_night", cam_at, center + Vector3(0, 0.9, 0), 0.93, 50.0)
	for c in made:
		c.set_physics_process(true)
	await _player_shot3("12_creatures", spot - Vector3(1.5, 0, 0), look, 0.45, -8.0)
	(piper as GalePiper).state = GalePiper.State.INHALE
	piper.set("_timer", 0.9)
	await _player_shot3("12_creatures_night", spot - Vector3(1.5, 0, 0), look, 0.93, -8.0)
	for c in made:
		if is_instance_valid(c):
			c.queue_free()


func _cold_shot(t: PeaksTerrain) -> void:
	if _skip("9_cold"):
		return
	var hud := _peaks.get_node("HUD") as ExpeditionHud
	hud.visible = true
	var warmth: Warmth = _peaks.get("warmth")
	var a := t.trail_point(0.8)
	var b := t.trail_point(0.84)
	warmth.value = 28.0
	await _player_shot3("9_cold", a, b, 0.45, -4.0)
	warmth.value = Warmth.MAX
	hud.visible = false


## Pozycja kamery wokół celu (co 30°), z której nic nie zasłania celu (teren, pnie).
func _clear_view(target: Vector3, dist: float, height: float) -> Vector3:
	var space := _peaks.get_world_3d().direct_space_state
	for k in 12:
		var a := -2.3 + k * PI / 6.0
		var at := target + Vector3(cos(a) * dist, height, sin(a) * dist)
		at.y = maxf(at.y, _terrain.mesh_height_at(at.x, at.z) + 1.2)
		var q := PhysicsRayQueryParameters3D.create(at, target, 1 | 4)
		var hit := space.intersect_ray(q)
		if hit.is_empty() or (hit["position"] as Vector3).distance_to(target) < 2.5:
			return at
	return target + Vector3(-dist, height, 0)


func _skip(name: String) -> bool:
	return not _only.is_empty() and not _only.has(name.get_slice("_", 0))


func _player_shot(name: String, at: Vector2, look: Vector2, time: float, pitch: float) -> void:
	if _skip(name):
		return
	await _player_shot3(name, _terrain.surface_point(at.x, at.y), _terrain.surface_point(look.x, look.y), time, pitch)


func _player_shot3(name: String, at: Vector3, look: Vector3, time: float, pitch: float) -> void:
	if _skip(name):
		return
	_cam.current = false
	_player.camera.current = true
	_set_time(time)
	_player.global_position = at + Vector3(0, 0.4, 0)
	_player.velocity = Vector3.ZERO
	_player.reset_fall()
	var dir := Vector2(look.x - at.x, look.z - at.z).normalized()
	var yaw := atan2(-dir.x, -dir.y)
	(_player.get_node("CameraPivot") as Node3D).rotation.y = yaw
	(_player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(pitch)
	(_player.get_node("Visual") as Node3D).rotation.y = yaw
	await _frames(90)
	_save(name)


func _cam_shot(name: String, at: Vector3, look: Vector3, time: float, fov := 62.0) -> void:
	if _skip(name):
		return
	_set_time(time)
	_cam.fov = fov
	_cam.global_position = at
	_cam.look_at(look, Vector3.UP)
	_cam.current = true
	await _frames(90)
	_save(name)
	_cam.current = false


func _set_time(time: float) -> void:
	GameState.time_of_day = time
	_peaks.day_night.apply(time)


func _save(name: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png(_out % name)
	print("shot %s · %d kl./s" % [name, Engine.get_frames_per_second()])


func _nearest(pts: PackedVector2Array, p: Vector2) -> int:
	var best := 0
	for i in pts.size():
		if pts[i].distance_to(p) < pts[best].distance_to(p):
			best = i
	return best


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
