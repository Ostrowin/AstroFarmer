extends Node
## Zrzuty z gry dla Bagien Mgieł (do dokumentacji i oceny wyglądu): stałe ziarno terenu, kilka kadrów w dzień i w nocy.
## Uruchom (z oknem, nie headless):
##   Godot_v4.7.2-stable_win64.exe --path . --windowed --resolution 1600x900 res://tests/_marsh_shots.tscn
## Wynik: art/source/sketches/marsh_ingame_*.png
## Porównania jakości (argumenty po "--"): only=2,4 (tylko te kadry), aa=smaa|msaa2|off, ssr=off, style=A|B|C, tag=nazwa (dopisek do pliku).

const MARSH := preload("res://scenes/levels/expedition_marsh.tscn")
const OUT := "res://art/source/sketches/marsh_ingame_%s.png"
const SEED := 4242

var _marsh: Node3D
var _terrain: MarshTerrain
var _player: Player
var _only: PackedStringArray = []
var _tag := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_path = "user://test_marsh_shots.json"
	GameState.new_game()
	GameState.time_of_day = 0.42
	GameState.start_run({}, {"biome": &"marsh"})
	_marsh = MARSH.instantiate()
	_marsh.set("return_scene", "")
	(_marsh.get_node("Level/Terrain") as MarshTerrain).terrain_seed = SEED
	add_child(_marsh)
	await _frames(5)
	_marsh.day_night.drive_clock = false
	(_marsh.get_node("HUD") as CanvasLayer).visible = false
	_terrain = _marsh.get_node("Level/Terrain") as MarshTerrain
	_player = _marsh.get_node("Player") as Player
	_player.input_enabled = false
	_apply_args()

	var main: PackedVector2Array = _terrain.channels[0]["points"]
	var pad := _terrain.pad_center
	var near := _nearest(main, pad)
	# 1. Przy latarni, w stronę kanału.
	await _shot("1_pad_day", pad + (near - pad).normalized() * 6.0, near, 0.42)
	# 2. Płycizna nad głębokim kanałem (miejsce bez pnia tuż obok kamery).
	var edge := _clear_bank(main, pad)
	near = _nearest(main, edge)
	await _shot("2_water_day", edge, near + (near - pad).normalized() * 20.0, 0.45)
	# 3. Kurhan z bagna.
	var b := Vector2(_terrain.barrow.x, _terrain.barrow.y)
	var toward := (pad - b).normalized()
	await _shot("3_barrow_far", b + toward * 48.0, b, 0.45)
	# 4. Tunel z żeber: od ogona w stronę czaszki.
	var s0: Vector2 = _terrain.spine[0]
	var s1: Vector2 = _terrain.spine[1]
	var d := (s1 - s0).normalized()
	await _shot("4_ribs", s1 + d * 8.0, s0, 0.47)
	# 5. Arena: ślady wleczenia prowadzą do błotnego jeziora.
	var a := Vector2(_terrain.arena.x, _terrain.arena.y)
	var g: PackedVector2Array = _terrain.grooves[1]
	await _shot("5_arena", g[1], a, 0.5)
	# 6. Noc przy latarni.
	var near_pad := _nearest(main, pad)
	await _shot("6_night", pad + (near_pad - pad).normalized() * 6.0, near_pad, 0.93)
	# 7. Noc nad wodą.
	await _shot("7_night_water", edge, near + (near - pad).normalized() * 20.0, 0.95)
	# 8. Stworzenia bagna (etap 1): Razorwingi, Puffer Frogi (jedna nadęta, chmura toksyny), wynurzenie z wody.
	await _creatures_shot("8_creatures", edge, near + (near - pad).normalized() * 20.0)
	# 9-12. Olbrzymy Mire Titan: z bagna pod korzeniami, na korzeniu, na konarze, nocą.
	await _titan_shots()
	# 13. Pijawki: płyną z kilwaterami ku farmerowi w łęgu, trzy już wiszą na nogach.
	await _leech_shot()
	# 14. Stilt Shoebill w płyciźnie i Bog Basilisk biegnący po wodzie.
	await _shoebill_shot()
	# 15-16. Głębiny: tęczowy kożuch nad Bog Iron i zatopiona skrzynia.
	await _deep_shot("iron", "15_iron_film")
	await _deep_shot("crate", "16_sunken_crate")
	# 17. Projekt Waders na najwyższej hubie olbrzyma, przed świecącą dziuplą.
	await _plan_shot()
	# 18-20. Bonepicker: w gnieździe ze skradzionymi rzeczami, nurkowanie z cieniem pod farmerem, faza 2 na ziemi.
	await _bonepicker_shots()
	# 21-23. Bogmaw Elder: oczy nad błotnym jeziorem, wyskok z paszczą, grzęzawisko z kępami i wybrzuszeniem.
	await _bogmaw_shots()
	get_tree().quit()


func _apply_args() -> void:
	var env := (_marsh.get_node("WorldEnvironment") as WorldEnvironment).environment
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=")
		if kv.size() != 2:
			continue
		match kv[0]:
			"only":
				_only = kv[1].split(",")
			"tag":
				_tag = "_" + kv[1]
			"style":
				(_marsh.get("mood") as MarshMood).set_style(StringName(kv[1]))
			"ssr":
				env.ssr_enabled = kv[1] != "off"
			"aa":
				get_viewport().msaa_3d = Viewport.MSAA_2X if kv[1] == "msaa2" else Viewport.MSAA_DISABLED
				get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if kv[1] == "smaa" else Viewport.SCREEN_SPACE_AA_DISABLED


func _shot(name: String, at: Vector2, look: Vector2, time: float) -> void:
	if not _only.is_empty() and not _only.has(name.get_slice("_", 0)):
		return
	GameState.time_of_day = time
	_marsh.day_night.apply(time)
	_player.global_position = _terrain.floor_point(at.x, at.y) + Vector3(0, 0.3, 0)
	_player.velocity = Vector3.ZERO
	var dir := (look - at).normalized()
	var yaw := atan2(-dir.x, -dir.y)
	(_player.get_node("CameraPivot") as Node3D).rotation.y = yaw
	(_player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(-8.0)
	(_player.get_node("Visual") as Node3D).rotation.y = yaw
	await _frames(90)
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT % (name + _tag)))
	print("shot %s · %d kl./s" % [name, Engine.get_frames_per_second()])


func _plan_shot() -> void:
	if not _only.is_empty() and not _only.has("17"):
		return
	var plans := _marsh.get_node("Level").get_children().filter(func(n: Node) -> bool: return n is Pickup and (n as Pickup).kind == "plan")
	var titans := _marsh.get_node("Level/Titans") as MarshTitans
	if plans.is_empty() or titans == null:
		return
	(_marsh.get("director") as SpawnDirector).enabled = false
	var plan := plans[0] as Pickup
	var t: Dictionary = titans.titans[titans.nearest(plan.global_position)]
	var hollow: Vector3 = t["hollow"]
	var c: Vector3 = t["center"]
	var out := Vector3(plan.global_position.x - c.x, 0, plan.global_position.z - c.z).normalized()
	var side := Vector3(-out.z, 0, out.x)
	_player.global_position = plan.global_position + out * 1.2 + side * 1.0 + Vector3(0, 0.3, 0)
	_player.velocity = Vector3.ZERO
	GameState.time_of_day = 0.86
	_marsh.day_night.apply(0.86)
	(_marsh as Object).call("_update_mist")
	var dir := Vector2(hollow.x - _player.global_position.x, hollow.z - _player.global_position.z).normalized()
	var yaw := atan2(-dir.x, -dir.y)
	(_player.get_node("CameraPivot") as Node3D).rotation.y = yaw
	(_player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(4.0)
	(_player.get_node("Visual") as Node3D).rotation.y = yaw
	await _frames(60)
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT % ("17_waders_plan" + _tag)))
	print("shot 17_waders_plan · %d kl./s" % Engine.get_frames_per_second())


func _bonepicker_shots() -> void:
	if not _only.is_empty() and not (_only.has("18") or _only.has("19") or _only.has("20")):
		return
	var bird := _marsh.get("bonepicker") as Bonepicker
	var nest := _marsh.get("nest") as BoneNest
	if bird == null or nest == null:
		return
	(_marsh.get("director") as SpawnDirector).enabled = false
	var np := nest.global_position
	var top := _terrain.barrow_point()
	var out := Vector3(np.x - top.x, 0, np.z - top.z).normalized()
	var side := Vector3(-out.z, 0, out.x)
	GameState.time_of_day = 0.45
	_marsh.day_night.apply(0.45)
	(_marsh as Object).call("_update_mist")
	if _only.is_empty() or _only.has("18"):
		bird.process_mode = Node.PROCESS_MODE_DISABLED
		nest.store(Pickup.entry_for(&"bog_iron"))
		nest.store(Pickup.entry_for(&"toxin_gland"))
		bird.rotation.y = atan2(out.x, out.z) + 0.5  # przodem do kamery, lekko z boku
		var at := np + out * 6.5 + side * 2.5
		at.y = _terrain.mesh_height_at(at.x, at.z) + 0.2
		_player.global_position = at + out * 3.0
		await _cam_shot("18_bonepicker_nest", at + Vector3(0, 2.4, 0), np + Vector3(0, 1.6, 0) - out * 2.0)
	if _only.is_empty() or _only.has("19"):
		var stand := np + out * 5.0 - side * 3.0
		stand.y = _terrain.mesh_height_at(stand.x, stand.z) + 0.2
		_player.global_position = stand
		_player.velocity = Vector3.ZERO
		bird.process_mode = Node.PROCESS_MODE_INHERIT
		bird.global_position = stand + side * 12.0 + Vector3(0, 10.0, 0)
		bird.call("_set_grounded", false)
		bird.state = Bonepicker.State.CIRCLE
		await _frames(30)
		bird.begin_mark()
		while bird.state != Bonepicker.State.DIVE:
			await _frames(1)
		await _frames(18)
		bird.process_mode = Node.PROCESS_MODE_DISABLED
		var mid := (stand + bird.global_position) * 0.5
		var cam19 := stand + out * 9.0 - side * 6.0
		cam19.y = maxf(_terrain.mesh_height_at(cam19.x, cam19.z), 0.0) + 3.0
		await _cam_shot("19_bonepicker_dive", cam19, mid)
		await _cam_shot("19b_dive_shadow", stand + out * 4.0 + Vector3(0, 8.0, 0), stand)
	if _only.is_empty() or _only.has("20"):
		var stand := np + out * 5.0 + side * 2.0
		stand.y = _terrain.mesh_height_at(stand.x, stand.z) + 0.2
		_player.global_position = stand
		_player.velocity = Vector3.ZERO
		bird.process_mode = Node.PROCESS_MODE_INHERIT
		bird.take_hit(bird.health - bird.max_health * 0.45, stand)
		for i in 400:
			if bird.state == Bonepicker.State.GROUND:
				break
			await _frames(1)
		await _frames(20)
		_player.global_position = bird.global_position + bird.global_basis.z * 4.5 + Vector3(0, 0.3, 0)
		bird.begin_gust()
		await _frames(30)
		bird.process_mode = Node.PROCESS_MODE_DISABLED
		var bp := bird.global_position
		var fwd := Vector3(bird.global_basis.z.x, 0, bird.global_basis.z.z).normalized()
		var right := Vector3(-fwd.z, 0, fwd.x)
		var cam20 := bp + fwd * 8.0 + right * 4.0
		cam20.y = maxf(_terrain.mesh_height_at(cam20.x, cam20.z), 0.0) + 2.2
		await _cam_shot("20_bonepicker_ground", cam20, bp + Vector3(0, 2.0, 0))


func _bogmaw_shots() -> void:
	if not _only.is_empty() and not (_only.has("21") or _only.has("22") or _only.has("23")):
		return
	var boss := _marsh.get("bogmaw") as BogmawElder
	if boss == null:
		return
	(_marsh.get("director") as SpawnDirector).enabled = false
	var c := boss.arena_center
	var dir := _clear_dir(c, boss.arena_radius + 9.0)
	var side := Vector3(-dir.z, 0, dir.x)
	var bank := c + dir * (boss.arena_radius + 2.5)
	bank.y = _terrain.mesh_height_at(bank.x, bank.z) + 0.3
	GameState.time_of_day = 0.74
	_marsh.day_night.apply(0.74)
	(_marsh as Object).call("_update_mist")
	if _only.is_empty() or _only.has("21"):
		boss.process_mode = Node.PROCESS_MODE_DISABLED
		_player.global_position = bank + dir * 6.0
		var cam := c + dir * (boss.arena_radius + 7.0)
		cam.y = maxf(_terrain.mesh_height_at(cam.x, cam.z), 0.0) + 3.0
		await _cam_shot("21_bogmaw_eyes", cam, c + Vector3(0, 0.6, 0))
	if _only.is_empty() or _only.has("22"):
		_player.global_position = bank
		_player.velocity = Vector3.ZERO
		boss.process_mode = Node.PROCESS_MODE_INHERIT
		boss.wake()
		boss.grab_chance = 0.0
		await _frames(10)
		boss.set("_point", Vector3(bank.x, BogmawElder.MUD_Y, bank.z) - dir * 2.5)
		boss.state = BogmawElder.State.BUBBLES
		boss.set("_timer", 0.4)
		while boss.state != BogmawElder.State.LEAP:
			await _frames(1)
		while float(boss.get("_timer")) < 0.42:
			await _frames(1)
		boss.process_mode = Node.PROCESS_MODE_DISABLED
		var head := boss.global_transform * Vector3(0, 1.5, 3.0)
		var cam := bank + dir * 9.0 + side * 6.0
		cam.y = maxf(_terrain.mesh_height_at(cam.x, cam.z), 0.0) + 3.0
		await _cam_shot("22_bogmaw_leap", cam, head)
	if _only.is_empty() or _only.has("23"):
		boss.process_mode = Node.PROCESS_MODE_INHERIT
		boss.state = BogmawElder.State.LURK  # bez premii za oczy
		boss.take_hit(boss.health - boss.max_health * 0.45, bank)
		for i in 200:
			if boss.state != BogmawElder.State.QUAKE:
				break
			await _frames(1)
		var stand := c + dir * (boss.arena_radius + 1.0)
		stand.y = _terrain.mesh_height_at(stand.x, stand.z) + 0.3
		_player.global_position = stand
		_player.velocity = Vector3.ZERO
		for i in 600:
			if boss.state == BogmawElder.State.BULGE and float(boss.get("_timer")) < 0.5:
				break
			await _frames(1)
		boss.process_mode = Node.PROCESS_MODE_DISABLED
		var cam := stand + dir * 8.0 + Vector3(0, 7.0, 0)
		await _cam_shot("23_bogmaw_mire", cam, stand - dir * 7.0)


## Kierunek od środka areny, z którego widok na jezioro nie jest zasłonięty (korzenie olbrzymów, pnie).
func _clear_dir(c: Vector3, dist: float) -> Vector3:
	var space := _marsh.get_world_3d().direct_space_state
	var best := Vector3.FORWARD
	var best_free := -1.0
	for k in 24:
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 24.0)
		var free := 0.0
		for off: float in [-4.0, 0.0, 4.0]:
			var side := Vector3(-d.z, 0, d.x) * off
			var cam := c + d * dist + side
			cam.y = maxf(_terrain.mesh_height_at(cam.x, cam.z), 0.0) + 3.0
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(cam, c + Vector3(0, 0.5, 0), 1))
			free += 1.0 if hit.is_empty() or (hit["collider"] as Node).is_in_group("terrain") and cam.distance_to(hit["position"]) > dist * 0.8 else 0.0
		if free > best_free:
			best_free = free
			best = d
	return best


## Zrzut z osobnej kamery (kadry, których nie da się zrobić kamerą gracza).
func _cam_shot(name: String, at: Vector3, look: Vector3) -> void:
	var cam := Camera3D.new()
	cam.fov = 55.0
	add_child(cam)
	cam.look_at_from_position(at, look)
	cam.current = true
	await _frames(60)
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT % (name + _tag)))
	print("shot %s · %d kl./s" % [name, Engine.get_frames_per_second()])
	_player.camera.current = true
	cam.queue_free()


func _deep_shot(kind: String, name: String) -> void:
	if not _only.is_empty() and not _only.has(name.get_slice("_", 0)):
		return
	var spots: Array = (_marsh.get("deep_spots") as Array).filter(func(s: DeepSpot) -> bool: return s.kind == kind)
	if spots.is_empty():
		return
	(_marsh.get("director") as SpawnDirector).enabled = false
	var swarm := _marsh.get("leeches") as LeechSwarm
	if swarm:
		swarm.immune = true
	var spot := spots[0] as DeepSpot
	var c := spot.global_position
	var at := c + Vector3(6.0, 0, 0)
	for k in 12:  # 6-7 m od miejsca, tam gdzie płycej
		var d := Vector3(cos(TAU * k / 12.0), 0, sin(TAU * k / 12.0))
		var q := c + d * 6.5
		if _terrain.mesh_height_at(q.x, q.z) > -1.0:
			at = q
			break
	at.y = _terrain.walk_height(at.x, at.z)
	_player.global_position = at + Vector3(0, 0.3, 0)
	_player.velocity = Vector3.ZERO
	GameState.time_of_day = 0.45
	_marsh.day_night.apply(0.45)
	var dir := Vector2(c.x - at.x, c.z - at.z).normalized()
	var yaw := atan2(-dir.x, -dir.y)
	(_player.get_node("CameraPivot") as Node3D).rotation.y = yaw
	(_player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(-20.0)
	(_player.get_node("Visual") as Node3D).rotation.y = yaw
	await _frames(60)
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT % (name + _tag)))
	print("shot %s · %d kl./s" % [name, Engine.get_frames_per_second()])


func _shoebill_shot() -> void:
	if not _only.is_empty() and not _only.has("14"):
		return
	var birds: Array = _marsh.get("shoebills")
	if birds.is_empty():
		return
	(_marsh.get("director") as SpawnDirector).enabled = false
	var swarm := _marsh.get("leeches") as LeechSwarm
	if swarm:
		swarm.immune = true
	var bird := birds[0] as StiltShoebill
	bird.process_mode = Node.PROCESS_MODE_DISABLED
	var bp := bird.global_position
	var dir := Vector3(1, 0, 0)
	for k in 12:  # farmer 9 m od czapli, w miejscu, z którego widać wodę
		var d := Vector3(cos(TAU * k / 12.0), 0, sin(TAU * k / 12.0))
		var q := bp + d * 9.0
		if _terrain.mesh_height_at(q.x, q.z) > -0.7:
			dir = d
			break
	var at := bp + dir * 9.0
	at.y = _terrain.walk_height(at.x, at.z)
	_player.global_position = at + Vector3(0, 0.3, 0)
	_player.velocity = Vector3.ZERO
	var side := Vector3(-dir.z, 0, dir.x)
	var bas := BogBasilisk.new()
	_marsh.get_node("Level").add_child(bas)
	var bpos := bp + dir * 3.5 + side * 4.5
	bas.global_position = Vector3(bpos.x, maxf(_terrain.mesh_height_at(bpos.x, bpos.z), 0.0), bpos.z)
	bas.rotation.y = atan2(dir.x, dir.z)
	bas.process_mode = Node.PROCESS_MODE_DISABLED
	bird.rotation.y = atan2(dir.x, dir.z)
	GameState.time_of_day = 0.45
	_marsh.day_night.apply(0.45)
	var yaw := atan2(dir.x, dir.z)
	(_player.get_node("CameraPivot") as Node3D).rotation.y = yaw
	(_player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(-4.0)
	(_player.get_node("Visual") as Node3D).rotation.y = yaw
	await _frames(60)
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT % ("14_shoebill_basilisk" + _tag)))
	print("shot 14_shoebill_basilisk · %d kl./s" % Engine.get_frames_per_second())
	# 14b. Grzebień bazyliszka z bliska (plisowany wachlarz z oczkami).
	var head := bas.global_transform * Vector3(0, 1.3, 1.2)
	var cam := bas.global_transform * Vector3(1.6, 1.8, 3.2)
	await _cam_shot("14b_basilisk_frill", cam, head)
	# 14c. Przepłoszona czapla w locie: rozpostarte, machające skrzydła.
	bas.queue_free()
	bird.process_mode = Node.PROCESS_MODE_INHERIT
	bird.take_hit(1.0)
	await _frames(40)
	bird.process_mode = Node.PROCESS_MODE_DISABLED
	var bpos2 := bird.global_position + Vector3(0, 1.6, 0)
	await _cam_shot("14c_shoebill_flight", bpos2 + side * 7.0 + Vector3(0, -1.0, 0) - dir * 2.0, bpos2)


func _leech_shot() -> void:
	if not _only.is_empty() and not _only.has("13"):
		return
	var swarm := _marsh.get("leeches") as LeechSwarm
	var beds: Array = _marsh.get("leech_beds")
	if swarm == null or beds.is_empty():
		return
	var bed := beds[0] as LeechBed
	var c := bed.center
	var dir := Vector3(1, 0, 0)
	for k in 8:  # stań w wodzie przy łęgu, plecami do lądu
		var d := Vector3(cos(TAU * k / 8.0), 0, sin(TAU * k / 8.0))
		var q := c + d * (bed.radius + 1.5)
		if _terrain.water_depth(q.x, q.z) > 0.1:
			dir = d
			break
	var at := c + dir * (bed.radius + 1.5)
	at.y = _terrain.walk_height(at.x, at.z)
	_player.global_position = at + Vector3(0, 0.3, 0)
	_player.velocity = Vector3.ZERO
	GameState.time_of_day = 0.45
	_marsh.day_night.apply(0.45)
	await _frames(10)
	for i in 3:
		swarm.attach()
	swarm.immune = true  # reszta tylko podpływa (kilwatery w kadrze)
	var yaw := atan2(dir.x, dir.z)  # kamera od strony łęgu: farmer przodem, pijawki między nim a kamerą
	(_player.get_node("CameraPivot") as Node3D).rotation.y = yaw
	(_player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(-22.0)
	(_player.get_node("Visual") as Node3D).rotation.y = yaw + PI
	await _frames(45)
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT % ("13_leeches" + _tag)))
	print("shot 13_leeches · %d kl./s" % Engine.get_frames_per_second())


func _titan_shots() -> void:
	var titans := _marsh.get_node("Level/Titans") as MarshTitans
	if titans == null or titans.titans.is_empty():
		return
	var t: Dictionary = titans.titans[0]
	var c: Vector3 = t["center"]
	var spread: Array = (t["roots"] as Array).filter(func(r: Dictionary) -> bool: return r["kind"] == "spread")
	var root: Dictionary = spread[0]
	var rp: PackedVector3Array = root["points"]
	var rr: PackedFloat32Array = root["radii"]
	var k := int(rp.size() * 0.7)
	var side := Vector3(-(rp[k + 1] - rp[k]).z, 0, (rp[k + 1] - rp[k]).x).normalized()
	var ground := rp[k] + side * (rr[k] + 5.0)
	ground.y = _terrain.walk_height(ground.x, ground.z)
	await _shot3("9_titan_roots", ground, c + Vector3(0, 25, 0), 0.45, 14.0)
	var k2 := int(rp.size() * 0.4)
	await _shot3("10_titan_root_walk", rp[k2] + Vector3(0, rr[k2], 0), c + Vector3(0, rp[k2].y + 6.0, 0), 0.45, 6.0)
	var top: Vector3 = (t["limb_tops"] as Array)[0]
	var out := Vector3(top.x - c.x, 0, top.z - c.z).normalized()
	await _shot3("11_titan_limb", top, top + out * 40.0 - Vector3(0, 20, 0), 0.47, -14.0)
	var far := c + Vector3(rp[-1].x - c.x, 0, rp[-1].z - c.z).normalized() * 55.0
	far.y = _terrain.walk_height(far.x, far.z)
	await _shot3("12_titan_night", far, c + Vector3(0, 22, 0), 0.93, 12.0)


## Kadr z farmerem w dowolnym punkcie 3D (korzeń, konar), patrzącym na `look`.
func _shot3(name: String, at: Vector3, look: Vector3, time: float, pitch_deg: float) -> void:
	if not _only.is_empty() and not _only.has(name.get_slice("_", 0)):
		return
	GameState.time_of_day = time
	_marsh.day_night.apply(time)
	(_marsh as Object).call("_update_mist")
	_player.global_position = at + Vector3(0, 0.4, 0)
	_player.velocity = Vector3.ZERO
	var dir := Vector2(look.x - at.x, look.z - at.z).normalized()
	var yaw := atan2(-dir.x, -dir.y)
	(_player.get_node("CameraPivot") as Node3D).rotation.y = yaw
	(_player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(pitch_deg)
	(_player.get_node("Visual") as Node3D).rotation.y = yaw
	await _frames(90)
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT % (name + _tag)))
	print("shot %s · %d kl./s" % [name, Engine.get_frames_per_second()])


## Kadr ze stworzeniami: ustawione przed kamerą i zatrzymane (żeby poza była czytelna).
func _creatures_shot(name: String, at: Vector2, look: Vector2) -> void:
	if not _only.is_empty() and not _only.has(name.get_slice("_", 0)):
		return
	var director := _marsh.get("director") as SpawnDirector
	director.enabled = false
	var level := _marsh.get_node("Level") as Node3D
	var dir := (look - at).normalized()
	var side := Vector2(-dir.y, dir.x)
	var ground := func(q: Vector2) -> Vector3: return Vector3(q.x, float(_marsh.call("marsh_ground", q.x, q.y)), q.y)
	var made: Array[Node3D] = []
	for i in 3:
		var w := Razorwing.new()
		level.add_child(w)
		var q: Vector2 = at + dir * (6.0 + i * 2.5) + side * (-2.5 + i * 2.6)
		w.global_position = ground.call(q) + Vector3(0, 1.5 + 0.5 * i, 0)
		w.rotation.y = atan2(side.x, side.y) + (PI if i == 1 else 0.0)
		made.append(w)
	var f1 := PufferFrog.new()
	level.add_child(f1)
	f1.global_position = ground.call(at + dir * 4.0 - side * 2.2)
	f1.rotation.y = atan2(-dir.x, -dir.y)
	var f2 := PufferFrog.new()
	level.add_child(f2)
	f2.global_position = ground.call(at + dir * 5.5 + side * 2.8)
	f2.rotation.y = atan2(-dir.x, -dir.y) + 0.6
	made.append_array([f1, f2])
	var cloud := ToxicCloud.new()
	cloud.life = 60.0
	level.add_child(cloud)
	cloud.global_position = ground.call(at + dir * 11.0 + side * 5.0)
	var e := WaterEmergence.new()
	e.hatch_time = 60.0
	level.add_child(e)
	e.global_position = ground.call(at + dir * 9.0 - side * 4.0)
	GameState.time_of_day = 0.45
	_marsh.day_night.apply(0.45)
	_player.global_position = _terrain.floor_point(at.x, at.y) + Vector3(0, 0.3, 0)
	_player.velocity = Vector3.ZERO
	var yaw := atan2(-dir.x, -dir.y)
	(_player.get_node("CameraPivot") as Node3D).rotation.y = yaw
	(_player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(-6.0)
	(_player.get_node("Visual") as Node3D).rotation.y = yaw
	for c in made:  # od razu zatrzymane: ważki nie odlatują, żaby nie skaczą
		c.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(20)
	f2.state = PufferFrog.State.INFLATE
	f2.call("_set_puffed", true)
	for i in 3:
		var w := made[i] as Razorwing
		w.call("_animate", 34.0, 1.0 if i != 0 else 4.0)
	await _frames(60)
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT % (name + _tag)))
	print("shot %s · %d kl./s" % [name, Engine.get_frames_per_second()])


## Brzeg głównego kanału blisko lądowiska, gdzie w promieniu 10 m nie stoi żaden pień ani wierzba.
func _clear_bank(main: PackedVector2Array, pad: Vector2) -> Vector2:
	var details := _marsh.get_node("Level/Details") as MarshDetails
	var order := Array(main)
	order.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(pad) < b.distance_to(pad))
	for q: Vector2 in order:
		var bank: Vector2 = q + (pad - q).normalized() * 7.5
		var clear := true
		for t in details.trunks:
			if Vector2(t.x, t.z).distance_to(bank) < t.w + 10.0:
				clear = false
				break
		if clear:
			return bank
	return main[0]


static func _nearest(pts: PackedVector2Array, p: Vector2) -> Vector2:
	var best := pts[0]
	for q in pts:
		if q.distance_to(p) < best.distance_to(p):
			best = q
	return best


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
