extends Node
## Zrzuty i czas GPU krain przy zmianie wspólnego wyglądu (docs/Wspolny_wyglad_plan.md).
## Zrzuty (powtarzalne, bo zegar shaderów liczy klatki):
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1920x1080 --fixed-fps 60 res://tests/_look_bench.tscn -- shots=FOLDER
## Pomiar (przy wolnej karcie; w kadrach na przemian pełna klatka i klatka bez jednej części, mediana):
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1920x1080 res://tests/_look_bench.tscn -- parts
## Po "--": land=marsh|farm|meadow|mushroom|peaks (domyślnie marsh), look=old|new (LandLook), style=A|B|C (bagno), trial (próba malowania bez plików "_look"), set='{"aura":0.5}' (podmiana wartości TUNE), only=pad,water (kadry),
## time=0.45|0.95 (inna pora), tag=nazwa (dopisek do pliku), hit (połowa stworów w trakcie rozpadu), parts (koszt części), nossr (woda odbija tylko niebo), ssr=kroki[,half] (tańsze odbicia), probe (sonda zamiast odbić ekranowych), crowd (osiem stworów w każdym kadrze), fight (z crowd: prawdziwa walka przez 900 klatek, mediana i najgorsze klatki), wave (fala światła i ślady, nocą), film=8 (marsz do nagrania z --write-movie), film strike (zapowiedź i trafienie, only=row5, tell=old dawny błysk), flashlight (latarka na zrzutach i w filmie), storm (burza), mist (mgła poziomu II), hud (z interfejsem), pair=1,0.95 (z fight: wielkości obrazu na przemian), scale=0.95 i fsr (mniejszy obraz świata), scales (zrzuty 100%, 95% i 95% z FSR z tej samej chwili), quick (sama pełna klatka).

const SCENES := {
	"farm": "res://scenes/main.tscn",
	"meadow": "res://scenes/levels/expedition_meadow.tscn",
	"mushroom": "res://scenes/levels/expedition_mushroom.tscn",
	"marsh": "res://scenes/levels/expedition_marsh.tscn",
	"peaks": "res://scenes/levels/expedition_peaks.tscn",
}
const SEED := 4242

var _args := {}
var _land := "marsh"
var _level: Node
var _player: Player
var _dn: DayNight
var _env: Environment
var _sun: DirectionalLight3D
var _made: Array[Node3D] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		_args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	_land = _args.get("land", "marsh")
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var vp := get_viewport()
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	GameState.save_path = "user://test_look_bench.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	GameState.new_game(SEED)
	GameState.time_of_day = 0.45
	if _land != "farm":
		GameState.start_run({}, {"biome": StringName(_land)})
	seed(SEED)
	_level = (load(SCENES[_land]) as PackedScene).instantiate()
	if _land != "farm":
		_level.set("return_scene", "")
	if _land == "marsh":
		(_level.get_node("Level/Terrain") as MarshTerrain).terrain_seed = SEED
	add_child(_level)
	await _frames(10)
	(_level.get_node("HUD") as CanvasLayer).visible = _args.has("hud")
	_player = _level.get_node("Player") as Player
	_player.input_enabled = false
	# Ruch myszki nad oknem nie może obrócić kamery w trakcie zrzutów.
	get_viewport().gui_disable_input = true
	for n: Node in [_player] + _player.find_children("*", "", true, false):
		n.set_process_input(false)
		n.set_process_unhandled_input(false)
	_dn = _level.get("day_night") as DayNight
	_dn.drive_clock = false
	if _dn.clouds:
		_dn.clouds.set_process(false)
	_env = (_level.get_node("WorldEnvironment") as WorldEnvironment).environment
	_sun = _level.get_node("Sun") as DirectionalLight3D
	# Kadry liczone zawsze dla nowego kierunku tarczy, żeby zrzuty przed i po były z tego samego miejsca.
	_dn.set_look_new(true)
	if _args.has("trial"):
		LookTrial.prepare(_land, _level, _dn, _env, _sun)
	var views := _marsh_views() if _land == "marsh" else _plain_views()
	if _dn.look and _args.has("set"):
		_dn.look.overrides = JSON.parse_string(_args["set"])
	_dn.set_look_new(LandLook.wants_new(_dn.land))  # look=old|new albo to, co jest w grze
	# Noc bez latarki (decyzja autora); w pomiarze zostaje, bo w grze jest domyślnie włączona.
	if (_args.has("shots") or _args.has("film")) and not _args.has("flashlight"):
		GameState.flashlight_on = false
		_player.call("_update_flashlight")
	if _args.has("storm"):
		_dn.set_weather(0.035, 0.45, Color(1.0, 0.5, 0.45), Color(0.5, 0.15, 0.2))
		_dn.set("_weather_t", 1.0)
	if _args.has("mist"):
		_dn.mist = 1.0
	if _args.has("ssr"):
		var q: PackedStringArray = _args["ssr"].split(",")
		_env.ssr_max_steps = int(q[0])
		RenderingServer.environment_set_ssr_half_size(q.size() > 1 and q[1] == "half")
	if _args.has("nossr"):
		_env.ssr_enabled = false
	if _args.has("style"):
		(_level.get("mood") as MarshMood).set_style(StringName(_args["style"]))
	if _level.get("director") is SpawnDirector:
		(_level.get("director") as SpawnDirector).enabled = false
	if _args.has("trial") and _dn.is_look_new():
		await _frames(3)
		LookTrial.recolor(_land, _level)
	if _args.has("scale"):
		vp.scaling_3d_scale = float(_args["scale"])
	if _args.has("fsr"):
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	print("== %s, okno %s, obraz %s, wygląd %s" % [_land, DisplayServer.window_get_size(), vp.get_visible_rect().size,
		"nowy" if _dn.is_look_new() else "stary"])
	var only: PackedStringArray = _args["only"].split(",") if _args.has("only") else PackedStringArray()
	for view: Array in views:
		if not only.is_empty() and not only.has(view[0]):
			continue
		if _args.has("time"):
			view[3] = float(_args["time"])
		await _place(view)
		if view[0] == "dive" and _args.has("live") and _args.has("shots"):
			await _dive_live()
			continue
		if view[0] == "leeches" and _args.has("live") and _args.has("shots"):
			for lb: Node in _level.get("leech_beds"):
				lb.process_mode = Node.PROCESS_MODE_INHERIT
			DirAccess.make_dir_recursive_absolute(_args["shots"])
			for i in 4:
				await _frames(30)
				get_viewport().get_texture().get_image().save_png((_args["shots"] as String).path_join("marsh_leech%d.png" % i))
			continue
		if _args.has("film"):
			await _film()
			continue
		if _args.has("shots"):
			DirAccess.make_dir_recursive_absolute(_args["shots"])
			var file: String = (_args["shots"] as String).path_join("%s_%s%s.png" % [_land, view[0], ("_" + _args["tag"]) if _args.has("tag") else ""])
			if _args.has("scales"):  # ta sama zatrzymana chwila w kilku wielkościach obrazu świata
				Engine.time_scale = 0.0
				for q: Array in [["100", 1.0, false], ["95", 0.95, false], ["95fsr", 0.95, true]]:
					vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if q[2] else Viewport.SCALING_3D_MODE_BILINEAR
					vp.scaling_3d_scale = q[1]
					await _frames(8)
					vp.get_texture().get_image().save_png(file.replace(".png", "_%s.png" % q[0]))
				Engine.time_scale = 1.0
				continue
			vp.get_texture().get_image().save_png(file)
			print("zrzut ", file)
		elif _args.has("fight"):
			await _fight(view)
		else:
			await _measure(view[0])
	get_tree().quit()


# --- Kadry: [nazwa, miejsce farmera, punkt patrzenia (XZ), pora, stwory] ------------

func _plain_views() -> Array:
	var p := _player.global_position
	var at := Vector2(p.x, p.z)
	return [["start_day", at, at + Vector2(0, -20), 0.42], ["side_day", at, at + Vector2(-20, 6), 0.55], ["start_night", at, at + Vector2(0, -20), 0.93]]


func _marsh_views() -> Array:
	var terrain := _level.get_node("Level/Terrain") as MarshTerrain
	var main: PackedVector2Array = terrain.channels[0]["points"]
	var pad := terrain.pad_center
	var near := _nearest(main, pad)
	var b := Vector2(terrain.barrow.x, terrain.barrow.y)
	var bank := near + (pad - near).normalized() * 7.5
	var over := near + (near - pad).normalized() * 20.0
	var out := [
		["pad", pad + (near - pad).normalized() * 6.0, near, 0.45],
		["water", bank, over, 0.45],
		["barrow", b + (pad - b).normalized() * 48.0, b, 0.45],
		["night", bank, over, 0.95],
		["creatures", bank, over, 0.45, true],
	]
	var titans := (_level.get_node("Level/Titans") as MarshTitans).titans
	if not titans.is_empty():
		var c := Vector2(titans[0]["center"].x, titans[0]["center"].z)
		out.insert(3, ["titan", c + (pad - c).normalized() * 40.0, c, 0.45])
	# Czy mgła nie zasłania pijawek: łęg z 12 m.
	if not terrain.leech_beds.is_empty():
		var bed := Vector2(terrain.leech_beds[0].x, terrain.leech_beds[0].y)
		out.append(["leech", bed + (pad - bed).normalized() * 12.0, bed, 0.45])
	# Kościany Kurhan z bliska, gniazdo, brzeg areny i znajdźki.
	var arena := Vector2(terrain.arena.x, terrain.arena.y)
	var nest := (_level.get("nest") as Node3D).global_position
	var nest_at := Vector2(nest.x, nest.z)
	var spine := ((terrain.spine[0] as Vector2) + (terrain.spine[1] as Vector2)) * 0.5
	var head := (terrain.spine[0] as Vector2) - (terrain.spine[1] as Vector2)
	out.append(["bones", (terrain.spine[0] as Vector2) + head.normalized() * 14.0 + head.orthogonal().normalized() * 5.0, spine, 0.45])
	out.append(["skull", (terrain.spine[0] as Vector2) + head.normalized() * 15.0, spine, 0.45])
	out.append(["nest", nest_at + (nest_at - b).normalized().rotated(0.5) * 4.5, nest_at, 0.45])
	out.append(["arena", arena + (pad - arena).normalized().rotated(0.6) * (terrain.arena.z + 9.0), arena, 0.45])
	var stump := ((_level.get_node("Level/Landmarks") as MarshLandmarks).stumps[0] as Node3D).global_position
	var stump_at := Vector2(stump.x, stump.z)
	out.append(["stump", stump_at + (stump_at - arena).normalized() * 6.0, arena, 0.45])
	# cień nurkującego Bonepickera pod nogami farmera i żywa pijawka z 3 m
	out.append(["dive", nest_at + (nest_at - b).normalized().rotated(-0.7) * 9.0, b, 0.45])
	for lb in _level.get("leech_beds"):
		var alive: Array = (lb as LeechBed).leeches
		if not alive.is_empty():
			var l := (alive[0] as Node3D).global_position
			out.append(["leeches", Vector2(l.x, l.z) + (pad - Vector2(l.x, l.z)).normalized() * 3.0, Vector2(l.x, l.z), 0.45])
			break
	out.append(["landing", pad + Vector2(2.4, 3.6), pad + Vector2(-1.6, -1.4), 0.45])
	out.append(["landing_far", pad + (pad - near).normalized().rotated(0.5) * 26.0, pad, 0.45])
	out.append(["evac", pad + Vector2(1.0, 0.5), pad + Vector2(-2.4, -1.4), 0.45])
	# rząd stworów z 5, 15 i 30 m oraz obaj bossowie z 12 m (na końcu, bo bossowie zmieniają miejsce)
	for d: int in [5, 15, 30]:
		out.append(["row%d" % d, pad + (near - pad).normalized().rotated(2.2) * 9.0, pad + (near - pad).normalized().rotated(2.2) * 60.0, 0.45])
	out.append(["bosses", pad + (near - pad).normalized().rotated(2.2) * 9.0, pad + (near - pad).normalized().rotated(2.2) * 60.0, 0.45])
	out.append(["loot", pad + (near - pad).normalized() * 14.0, near, 0.45])
	# Kadry ustawione jak MA_M.jpg: tarcza przed nami trochę w lewo, bliżej woda. Miejsca stałe (mapa z ziarna SEED),
	# żeby zrzuty dało się porównywać także po zmianie roślin; za farmerem jest wolne miejsce na kamerę.
	for spot: Array in [["ref", Vector2(60.45, 49.02)], ["ref2", Vector2(-88.735, -190.485)]]:
		out.insert(3, [spot[0], spot[1], (spot[1] as Vector2) + Vector2(0.984653, -0.174524) * 20.0, 0.45])
	return out


func _place(view: Array) -> void:
	for n in _made:
		n.queue_free()
	_made.clear()
	var at: Vector2 = view[1]
	var dir := ((view[2] as Vector2) - at).normalized()
	GameState.time_of_day = view[3]
	_dn.apply(view[3])
	_player.set("_lit_tonight", _args.has("flashlight"))
	if _land == "marsh":
		_player.global_position = (_level.get_node("Level/Terrain") as MarshTerrain).floor_point(at.x, at.y) + Vector3(0, 0.3, 0)
	_player.velocity = Vector3.ZERO
	var yaw := atan2(-dir.x, -dir.y)
	(_player.get_node("CameraPivot") as Node3D).rotation.y = yaw
	(_player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(14.0 if view[0] in ["bones", "skull"] else -8.0)
	(_player.get_node("Visual") as Node3D).rotation.y = yaw
	if view.size() > 4 or _args.has("crowd"):
		_creatures(at, dir)
	if _land == "marsh":
		# boss kurhanu nie rusza się na zrzutach, a gniazdo z bliska ma być puste
		var bird := _level.get("bonepicker") as Node3D
		if bird:
			bird.process_mode = Node.PROCESS_MODE_DISABLED
			bird.visible = view[0] != "nest"
			if view[0] == "dive":
				bird.call("begin_mark")
				bird.call("_place_shadow", 1.0, 0.9)
			else:
				bird.call("_end_mark")
		for lb: Node in _level.get("leech_beds"):
			lb.process_mode = Node.PROCESS_MODE_DISABLED
	if _land == "marsh":
		_level.set("_evac_time", 60.0 if view[0] == "evac" else -1.0)
	if (view[0] as String).begins_with("row"):
		_row(at, dir, float((view[0] as String).trim_prefix("row")))
	if view[0] == "bosses":
		var turn := atan2(-dir.x, -dir.y)
		for pair: Array in [["bogmaw", -3.8], ["bonepicker", 4.5]]:
			var boss := _level.get(pair[0]) as Node3D
			var q := at + dir * 12.0 + Vector2(-dir.y, dir.x) * float(pair[1])
			boss.process_mode = Node.PROCESS_MODE_DISABLED
			boss.visible = true
			boss.global_position = Vector3(q.x, float(_level.call("marsh_ground", q.x, q.y)) + 0.1, q.y)
			boss.rotation.y = turn + (float(_args.get("turn", "0.7")) if pair[0] == "bogmaw" else -0.5)
	if view[0] == "loot":
		_loot(at, dir)
	if _args.has("probe"):
		await _probe(at, dir)
	await _frames(90)
	if _args.has("wave"):
		_steps(at, dir)
		await _frames(3)


## Prawdziwe nurkowanie Bonepickera (argument `live`): zrzut co 0,3 s.
func _dive_live() -> void:
	var bird := _level.get("bonepicker") as Bonepicker
	bird.process_mode = Node.PROCESS_MODE_INHERIT
	bird.begin_mark()
	DirAccess.make_dir_recursive_absolute(_args["shots"])
	for i in 6:
		await _frames(18)
		get_viewport().get_texture().get_image().save_png((_args["shots"] as String).path_join("marsh_live%d.png" % i))
	bird.process_mode = Node.PROCESS_MODE_DISABLED


## Każdy stwór bagna raz, w rzędzie `dist` metrów od farmera, trochę bokiem.
func _row(at: Vector2, dir: Vector2, dist: float) -> void:
	var side := Vector2(-dir.y, dir.x)
	var made: Array[Node3D] = [Razorwing.new(), PufferFrog.new(), PufferFrog.new(), StiltShoebill.new(), BogBasilisk.new()]
	for i in made.size():
		var c := made[i]
		_level.get_node("Level").add_child(c)
		var q := at + dir * dist + side * ((i - 3.4) if i < 3 else (i - 1.6)) * lerpf(1.2, 3.0, clampf(dist / 30.0, 0.0, 1.0))
		c.global_position = Vector3(q.x, float(_level.call("marsh_ground", q.x, q.y)) + (1.5 if i == 0 else 0.0), q.y)
		c.rotation.y = atan2(-dir.x, -dir.y) + 0.6
		if i == 2:
			(c.get("_calm") as Node3D).visible = false
			(c.get("_puffed") as Node3D).visible = true
		if _args.has("flash"):  # zapowiedź ataku na nieparzystych, błysk trafienia na parzystych
			if i % 2 == 1:
				HitFx.set_tell(c, float(_args.get("tell", "1.0")))
			else:
				HitFx.flash(c, 1.0, 60.0)
		c.process_mode = Node.PROCESS_MODE_DISABLED
		_made.append(c)


## Znajdźki bagna w rzędzie przed farmerem.
func _loot(at: Vector2, dir: Vector2) -> void:
	var side := Vector2(-dir.y, dir.x)
	var ids: Array[StringName] = [&"bog_iron", &"toxin_gland", &"old_bones", &"bogmaw_tooth", &"bone_meal"]
	for i in ids.size() + 1:
		var p := Pickup.new()
		p.setup(Pickup.plan_entry(&"plan_waders", "Waders") if i == ids.size() else Pickup.entry_for(ids[i]))
		_level.get_node("Level").add_child(p)
		var q := at + dir * 1.2 + side * (i - 3.3 if i < 3 else i - 1.7) * 0.75
		p.global_position = Vector3(q.x, float(_level.call("marsh_ground", q.x, q.y)), q.y)
		_made.append(p)


## Próba: zamiast odbić ekranowych sonda, która raz zapamiętuje otoczenie (6 obrazów, po jednym na klatkę).
func _probe(at: Vector2, dir: Vector2) -> void:
	_env.ssr_enabled = false
	var probe := ReflectionProbe.new()
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.size = Vector3(120, 60, 120)
	probe.max_distance = 160.0
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	probe.enable_shadows = false
	_level.add_child(probe)
	_made.append(probe)
	var p := at + dir * 10.0
	probe.global_position = Vector3(p.x, 0.6, p.y)
	if not _args.has("shots"):
		# Koszt odświeżenia: cały czas (ms, z zegara) kolejnych klatek po przestawieniu sondy.
		await _frames(120)
		probe.global_position.x += 2.0
		var cost: Array[String] = []
		var last := Time.get_ticks_usec()
		for i in 14:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			cost.append("%.1f" % ((now - last) / 1000.0))
			last = now
		print("   sonda, klatki po przestawieniu: ", " ".join(cost))


## Zapowiedź, cios i trafienie na wszystkich stworach w kadrze (row5), trzy razy; tell=old: dawny jasny błysk.
func _strikes() -> void:
	if _args.get("tell", "") == "old":
		HitFx.set_new_look(false)
	for r in 3:
		await _frames(18)
		for i in 28:
			for c in _made:
				HitFx.set_tell(c, (i + 1) / 28.0)
			await _frames(1)
		for i in 5:
			for c in _made:
				HitFx.set_tell(c, 0.6)
			await _frames(1)
		for c in _made:
			HitFx.set_tell(c, 0.0)
		await _frames(18)
		for c in _made:
			for mi in HitFx.meshes(c):
				if HitFx._claim(mi):
					mi.set_instance_shader_parameter(&"hit", 1.0)
		for i in 5:
			await _frames(1)
			for c in _made:
				for mi in HitFx.meshes(c):
					HitFx._set_hit(pow(1.0 - (i + 1) / 5.0, 2.0), mi)
		for c in _made:
			for mi in HitFx.meshes(c):
				HitFx._release(mi)
	await _frames(15)


## Marsz i postój do nagrania (Godot --write-movie plik.avi): film=sekundy marszu.
func _film() -> void:
	if _args.has("strike"):
		await _strikes()
		return
	_player.input_enabled = true
	await _frames(20)
	Input.action_press(&"move_forward")
	await _frames(int(float(_args["film"]) * 30.0))
	Input.action_release(&"move_forward")
	await _frames(60)


## Noc jak po krótkim marszu: dwa pierścienie i ślady za farmerem.
func _steps(at: Vector2, dir: Vector2) -> void:
	var wave := _level.find_child("NightWave", true, false) as NightWave
	if wave:
		wave.rings.assign([Vector4(at.x, at.y, 23.0, 1.0), Vector4(at.x, at.y, 5.0, 1.0)])
	var map := _player.find_children("*", "TrailMap", true, false)
	if not map.is_empty():
		var side := Vector2(-dir.y, dir.x)
		for i in 10:
			(map[0] as TrailMap)._add_print(_player.global_position + Vector3(side.x, 0, side.y) * (i - 9) * 0.55 + Vector3(dir.x, 0, dir.y) * 0.5, side)
			(map[0] as TrailMap)._prints[-1].age = (9 - i) * 0.8


## Osiem stworów w dwóch rzędach przed farmerem, zatrzymane w miejscu.
func _creatures(at: Vector2, dir: Vector2) -> void:
	var side := Vector2(-dir.y, dir.x)
	for i in 8:
		var c: Node3D = Razorwing.new() if i % 2 == 0 else PufferFrog.new()
		_level.get_node("Level").add_child(c)
		var q := at + dir * (5.0 + (i / 4) * 3.5) + side * ((i % 4) - 1.5) * 2.2
		c.global_position = Vector3(q.x, float(_level.call("marsh_ground", q.x, q.y)) + (1.6 if i % 2 == 0 else 0.0), q.y)
		c.rotation.y = atan2(-dir.x, -dir.y)
		c.process_mode = Node.PROCESS_MODE_DISABLED
		_made.append(c)
		if _args.has("hit") and i % 2 == 0:
			for mi in HitFx.meshes(c):
				for k in mi.mesh.get_surface_count():
					var m := HitFx.dissolving(mi.get_active_material(k))
					m.set_shader_parameter(&"dissolve_from", c.global_position)
					m.set_shader_parameter(&"dissolve_size", 1.5)
					m.set_shader_parameter(&"dissolve_grain", 6.0)
					m.set_shader_parameter(&"dissolve_color", Color.ORANGE)
					m.set_shader_parameter(&"dissolve_glow", 3.0)
					m.set_shader_parameter(&"dissolve_k", 0.45)
					mi.set_surface_override_material(k, m)


# --- Pomiar -------------------------------------------------------------------------

## Części klatki: false wyłącza część, true przywraca wartość z gry.
func _parts() -> Dictionary:
	var vp := get_viewport()
	var ssaa := vp.screen_space_aa
	var scale := vp.scaling_3d_scale
	var out := {
		"poświata": func(on: bool) -> void: _env.glow_enabled = on,
		"cienie słońca": func(on: bool) -> void: _sun.shadow_enabled = on,
		"mgła": func(on: bool) -> void: _env.fog_enabled = on,
		"wygładzanie": func(on: bool) -> void: vp.screen_space_aa = ssaa if on else Viewport.SCREEN_SPACE_AA_DISABLED,
		"44% pikseli mniej (75% boku)": func(on: bool) -> void: vp.scaling_3d_scale = scale if on else 0.75,
	}
	if _env.volumetric_fog_enabled:
		out["mgła przestrzenna"] = func(on: bool) -> void: _env.volumetric_fog_enabled = on
	if _env.ssr_enabled:
		out["odbicia w wodzie (SSR)"] = func(on: bool) -> void: _env.ssr_enabled = on
	for pair: Array in [["góry", "Mountains"], ["olbrzymy", "Titans"], ["rośliny i pnie", "Details"], ["szkielet i arena", "Landmarks"], ["woda", "Terrain/Water"]]:
		var n := _level.get_node_or_null("Level/" + pair[1]) as Node3D
		if n:
			out[pair[0]] = func(on: bool) -> void: n.visible = on
	return out


func _measure(label: String) -> void:
	var base: Array[float] = []
	for i in 4:
		base.append_array(await _sample(60))
	base.sort()
	print("## %s: GPU %.2f ms (połowa klatek %.2f-%.2f), CPU %.2f ms, %.2f mln trójkątów, %d wywołań" % [label, _median(base),
		base[base.size() / 4], base[base.size() * 3 / 4],
		RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu(),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	if not _args.has("parts"):
		return
	var parts := _parts()
	for key: String in parts:
		var diff: Array[float] = []
		for r in 3:
			var a := _median(await _sample(24))
			(parts[key] as Callable).call(false)
			var b := _median(await _sample(24))
			(parts[key] as Callable).call(true)
			diff.append(a - b)
		print("   %5.2f ms (±%.2f)  %s" % [_median(diff), (diff.max() - diff.min()) * 0.5, key])


## Walka: stwory i pijawki żyją i atakują, co trzecią część sekundy jeden stwór dostaje trafienie, zabici wracają
## jako nowi. Farmer stoi (żeby kadr był ten sam) i nie traci życia.
func _fight(view: Array) -> void:
	var at: Vector2 = view[1]
	var dir := ((view[2] as Vector2) - at).normalized()
	for c in _made:
		c.process_mode = Node.PROCESS_MODE_INHERIT
	for lb: Node in _level.get("leech_beds"):
		lb.process_mode = Node.PROCESS_MODE_INHERIT
	var spot := _player.global_position
	var gpu: Array[float] = []
	var cpu: Array[float] = []
	var kills := 0
	var stuck := 0
	var last := Time.get_ticks_usec()
	# pair=1,0.95: wielkości obrazu świata na przemian co 90 klatek tej samej walki (nagrzanie karty się znosi).
	var pair: PackedStringArray = String(_args.get("pair", "")).split(",", false)
	var split := {}
	for i in 1440 if not pair.is_empty() else 900:
		if not pair.is_empty() and i % 90 == 0:
			get_viewport().scaling_3d_scale = float(pair[(i / 90) % pair.size()])
		await get_tree().process_frame
		if not pair.is_empty() and i % 90 >= 12:
			(split.get_or_add(pair[(i / 90) % pair.size()], []) as Array).append([RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()), (Time.get_ticks_usec() - last) / 1000.0])
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
		cpu.append((Time.get_ticks_usec() - last) / 1000.0)
		last = Time.get_ticks_usec()
		_player.health = _player.max_health
		_player.global_position = Vector3(spot.x, _player.global_position.y, spot.z)
		stuck = maxi(stuck, (_level.get("leeches") as LeechSwarm).count())
		_made = _made.filter(func(c: Variant) -> bool: return is_instance_valid(c) and not (c as Node).is_queued_for_deletion() and not c.is_dead())
		if i % 120 == 0 and _args.has("wave"):
			_steps(at, dir)
		if i % 20 == 0 and not _made.is_empty():
			(_made.pick_random() as ForestCreature).take_hit(8.0, _player.global_position)
		if _made.size() <= 4:
			kills += 8 - _made.size()
			for c in _made:
				c.queue_free()
			_made.clear()
			_creatures(at, dir)
			for c in _made:
				c.process_mode = Node.PROCESS_MODE_INHERIT
	for key: String in split:
		var g: Array = split[key].map(func(x: Array) -> float: return x[0])
		var f: Array = split[key].map(func(x: Array) -> float: return x[1])
		g.sort()
		f.sort()
		print("## obraz %s: GPU mediana %.2f, 95%% do %.2f, najgorsza %.2f, ponad 16,7: %.0f%%; cała klatka mediana %.2f, 95%% do %.2f" % [key, g[g.size() / 2], g[int(g.size() * 0.95)], g[-1],
			100.0 * g.filter(func(ms: float) -> bool: return ms > 16.7).size() / g.size(), f[f.size() / 2], f[int(f.size() * 0.95)]])
	var over := gpu.filter(func(ms: float) -> bool: return ms > 16.7).size()
	gpu.sort()
	cpu.sort()
	print("## walka %s: GPU mediana %.2f ms, 95%% klatek do %.2f, najgorsza %.2f, ponad 16,7 ms: %d z %d; cała klatka mediana %.2f, 95%% do %.2f ms; zabitych %d, przyssanych pijawek najwyżej %d" % [
		view[0], _median(gpu), gpu[int(gpu.size() * 0.95)], gpu[-1], over, gpu.size(), _median(cpu), cpu[int(cpu.size() * 0.95)], kills, stuck])
	if _args.has("shots_end"):
		get_viewport().get_texture().get_image().save_png(_args["shots_end"])


func _sample(n: int) -> Array[float]:
	await _frames(10)
	var out: Array[float] = []
	for i in n:
		await get_tree().process_frame
		out.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	return out


static func _median(a: Array[float]) -> float:
	var b := a.duplicate()
	b.sort()
	return b[b.size() / 2]


static func _nearest(pts: PackedVector2Array, p: Vector2) -> Vector2:
	var best := pts[0]
	for q in pts:
		if q.distance_to(p) < best.distance_to(p):
			best = q
	return best


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
