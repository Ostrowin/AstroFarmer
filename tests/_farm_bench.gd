extends Node
## Z czego składa się klatka farmy i łąki: mediana czasu GPU w kilku kadrach, potem to samo bez każdej grupy obiektów
## i bez każdego ustawienia renderowania (na przemian z pełną klatką, więc różnica nie zależy od nagrzania karty).
## Uruchom (z oknem, przy wolnej karcie):
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1920x1080 res://tests/_farm_bench.tscn
## Po "--": opt (zamiast grup: warianty oszczędności), old=FOLDER (stare shadery gór i ziemi: mountain.txt, mist.txt,
## ground.txt, do porównania), total (tylko pełna klatka), shots=FOLDER (zrzuty kadrów), tree (drzewo węzłów), only=farm|meadow.

const MAIN := preload("res://scenes/main.tscn")
const MEADOW := preload("res://scenes/levels/expedition_meadow.tscn")

var _args := {}
var _cam: Camera3D
var _dn: DayNight
var _level: Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		_args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	GameState.save_path = "user://test_farm_bench.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	GameState.new_game(4242)
	_cam = Camera3D.new()
	_cam.far = 2000.0
	_cam.fov = 65.0
	add_child(_cam)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	if _args.get("only", "farm") == "farm":
		await _attach(MAIN.instantiate())
		await _measure("farm", {
			"dom": [Vector3(0, 2.2, 16), Vector3(0, 2.5, -10)],
			"drzewa": [Vector3(0, 2.2, -6), Vector3(-30, 3.0, -30)],
			"trawa": [Vector3(14, 2.0, 10), Vector3(40, 1.0, 34)]})
		_level.queue_free()
		await _frames(5)
	if _args.get("only", "meadow") == "meadow":
		seed(4242)
		GameState.start_run({}, {"biome": &"meadow"})
		var md := MEADOW.instantiate()
		md.set("return_scene", "")
		await _attach(md)
		var p := (md.get_node("Player") as Node3D).global_position
		await _measure("meadow", {
			"start": [p + Vector3(0, 2.2, 6), p + Vector3(0, 2.5, -20)],
			"bok": [p + Vector3(0, 2.2, -14), p + Vector3(-30, 2.5, -30)],
			"trawa": [p + Vector3(8, 2.0, 0), p + Vector3(40, 1.0, 20)]})
	get_tree().quit()


func _attach(level: Node) -> void:
	_level = level
	add_child(level)
	await _frames(10)
	(level.get_node("HUD") as CanvasLayer).visible = false
	var player := level.get_node("Player") as Player
	player.input_enabled = false
	(player.get_node("Visual") as Node3D).visible = false
	_dn = level.get("day_night") as DayNight
	_dn.drive_clock = false
	_dn.clouds.set_process(false)
	GameState.time_of_day = 0.42
	_cam.current = true
	await _frames(60)


## Grupy: rodzic → dzieci-Node3D połączone po nazwie bez numerów.
func _groups() -> Dictionary:
	var out := {}
	for root: Node in _level.get_children():
		if root is not Node3D or root is Light3D or root.name == "Player":
			continue
		for c in root.get_children():
			if c is not Node3D or c is Light3D or not (c as Node3D).visible:
				continue
			for d: Node in ([c] if c.get_child_count() == 0 or c is VisualInstance3D or c is CollisionObject3D else c.get_children()):
				if d is not Node3D or not (d as Node3D).visible:
					continue
				var key := "%s/%s" % [root.name if d == c else c.name, String(d.name).lstrip("@").rstrip("0123456789").get_slice("@", 0)]
				out.get_or_add(key, []).append(d)
	return out


## Warianty: wywołanie z false włącza oszczędność, z true przywraca stan obecny.
func _variants() -> Dictionary:
	var env := (_level.get_node("WorldEnvironment") as WorldEnvironment).environment
	var sun := _level.get_node("Sun") as DirectionalLight3D
	var out := {
		"niebo: odbicia na raty, kostka 64": func(on: bool) -> void:
			env.sky.process_mode = Sky.PROCESS_MODE_AUTOMATIC if on else Sky.PROCESS_MODE_INCREMENTAL
			env.sky.radiance_size = Sky.RADIANCE_SIZE_256 if on else Sky.RADIANCE_SIZE_64,
		"poświata bez filtra dwusześciennego": func(on: bool) -> void: RenderingServer.environment_glow_set_use_bicubic_upscale(on),
		"cienie: 2 strefy zamiast 4": func(on: bool) -> void:
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if on else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
		"cienie: 1 strefa, 45 m": func(on: bool) -> void:
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if on else DirectionalLight3D.SHADOW_ORTHOGONAL
			sun.directional_shadow_max_distance = 70.0 if on else 45.0,
		"cienie: prostszy filtr": func(on: bool) -> void:
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW if on else RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW),
		"cienie: mapa 2048": func(on: bool) -> void: RenderingServer.directional_shadow_atlas_set_size(4096 if on else 2048, true),
	}
	if _args.has("old"):
		for pair: Array in [["mountain", "mountain"], ["mountain_mist", "mist"], ["ground", "ground"]]:
			var now: Shader = load("res://art/materials/%s.gdshader" % pair[0])
			var old := Shader.new()
			old.code = FileAccess.get_file_as_string(_args["old"].path_join(pair[1] + ".txt"))
			var mats := _materials(now)
			out["nowy shader " + pair[0]] = func(on: bool) -> void:
				for m: ShaderMaterial in mats:
					m.shader = old if on else now
	return out


func _materials(shader: Shader) -> Array:
	var out := {}
	for node in _level.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		for i in (mi.mesh.get_surface_count() if mi.mesh else 0):
			var m := mi.get_active_material(i) as ShaderMaterial
			if m and m.shader == shader:
				out[m] = true
	return out.keys()


func _measure(label: String, views: Dictionary) -> void:
	var tests := {}
	if _args.has("opt"):
		tests = _variants()
	elif not _args.has("total"):
		var groups := _groups()
		for key: String in groups:
			tests["grupa " + key] = func(on: bool) -> void:
				for n: Node3D in groups[key]:
					n.visible = on
		var env := (_level.get_node("WorldEnvironment") as WorldEnvironment).environment
		tests["cienie słońca"] = func(on: bool) -> void: Display.set_shadows(on, false)
		tests["cienie chmur"] = func(on: bool) -> void: Display.set_cloud_shadows(on, false)
		tests["chmury"] = func(on: bool) -> void: _dn.clouds.enabled = on
		tests["poświata (glow)"] = func(on: bool) -> void: env.glow_enabled = on
		tests["FXAA"] = func(on: bool) -> void:
			get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if on else Viewport.SCREEN_SPACE_AA_DISABLED
		tests["odbicia nieba co klatkę"] = func(on: bool) -> void: _dn.set_process(on)
		tests["mgła"] = func(on: bool) -> void: env.fog_enabled = on
		tests["połowa pikseli"] = func(on: bool) -> void: get_viewport().scaling_3d_scale = 1.0 if on else 0.7071
	if _args.has("tree"):
		print("== %s: %d grup" % [label, tests.size()])
	for view: String in views:
		_cam.look_at_from_position(views[view][0], views[view][1])
		await _frames(40)
		if _args.has("shots"):
			DirAccess.make_dir_recursive_absolute(_args["shots"])
			get_viewport().get_texture().get_image().save_png(_args["shots"].path_join("bench_%s_%s.png" % [label, view]))
		var base: Array[float] = []
		for i in 3:
			base.append_array(await _sample(40))
		print("## %s %s: GPU %.2f ms, CPU %.2f ms, trójkąty %d tys., wywołania %d" % [label, view, _median(base),
			RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()),
			int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		if _args.has("opt"):
			for key: String in tests:
				(tests[key] as Callable).call(true)
			await _frames(30)
			for key: String in tests:
				if _args.has("shots"):
					await _frames(40)
					get_viewport().get_texture().get_image().save_png(_args["shots"].path_join("opt_%s_%s_%d_a.png" % [label, view, tests.keys().find(key)]))
					(tests[key] as Callable).call(false)
					await _frames(40)
					get_viewport().get_texture().get_image().save_png(_args["shots"].path_join("opt_%s_%s_%d_b.png" % [label, view, tests.keys().find(key)]))
					(tests[key] as Callable).call(true)
		var rows := []
		for key: String in tests:
			var diff: Array[float] = []
			for r in 3:
				var a := _median(await _sample(24))
				(tests[key] as Callable).call(false)
				var b := _median(await _sample(24))
				(tests[key] as Callable).call(true)
				diff.append(a - b)
			rows.append([_median(diff), key, diff.max() - diff.min()])
		rows.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		for row: Array in rows:
			if row[0] > 0.12 or row[0] < -0.4 or _args.has("opt"):
				print("   %5.2f ms (±%.2f)  %s" % [row[0], row[2], row[1]])


func _sample(n: int) -> Array[float]:
	await _frames(8)
	var out: Array[float] = []
	for i in n:
		await get_tree().process_frame
		out.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	return out


func _median(a: Array[float]) -> float:
	var b := a.duplicate()
	b.sort()
	return b[b.size() / 2]


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
