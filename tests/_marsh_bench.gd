extends Node
## Pomiar wydajności Bagien Mgieł: stałe ziarno terenu, bez synchronizacji pionowej, kilka ujęć.
## Dla każdego ujęcia: czas GPU i CPU klatki (ms) i liczba trójkątów, najpierw całość, potem z wyłączonym
## po kolei jednym składnikiem (mgła, odbicia, cienie, woda, grupy modeli). Różnica = koszt składnika.
## Góry tła (Level/Mountains) mierzone w każdym ujęciu, także z `-- quick`.
## Uruchom (z oknem):
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1600x900 res://tests/_marsh_bench.tscn
## Szybko (tylko całość, wszystkie ujęcia): dopisz na końcu `-- quick`.

const MARSH := preload("res://scenes/levels/expedition_marsh.tscn")
const SEED := 4242
const WARMUP := 40
const FRAMES := 90

var _marsh: Node3D
var _terrain: MarshTerrain
var _player: Player
var _env: Environment
var _sun: DirectionalLight3D
var _vp: RID


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	GameState.save_path = "user://test_marsh_bench.json"
	GameState.new_game(SEED)  # stały świat: ten sam układ gór (Seeds.system) w każdym pomiarze
	GameState.time_of_day = 0.45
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
	_env = (_marsh.get_node("WorldEnvironment") as WorldEnvironment).environment
	_sun = _marsh.get_node("Sun") as DirectionalLight3D
	_vp = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	print("okno: ", get_viewport().get_visible_rect().size, " (piksele: ", DisplayServer.window_get_size(), ")")
	_report_meshes()

	var main: PackedVector2Array = _terrain.channels[0]["points"]
	var pad := _terrain.pad_center
	var near := _nearest(main, pad)
	var spots := [
		["lądowisko", pad + (near - pad).normalized() * 6.0, near, 0.45],
		["kurhan (żebra)", _terrain.spine[1] + (_terrain.spine[1] - _terrain.spine[0]).normalized() * 8.0, _terrain.spine[0], 0.47],
		["kurhan z daleka", Vector2(_terrain.barrow.x, _terrain.barrow.y) + (pad - Vector2(_terrain.barrow.x, _terrain.barrow.y)).normalized() * 48.0,
			Vector2(_terrain.barrow.x, _terrain.barrow.y), 0.45],
		["arena", _terrain.grooves[1][1], Vector2(_terrain.arena.x, _terrain.arena.y), 0.5],
		["noc nad wodą", near + (pad - near).normalized() * 7.5, near + (near - pad).normalized() * 20.0, 0.95],
	]
	var titans := _marsh.get_node("Level/Titans") as MarshTitans
	if titans and not titans.titans.is_empty():
		var tc: Vector3 = titans.titans[0]["center"]
		var tcv := Vector2(tc.x, tc.z)
		spots.append(["pod olbrzymem", tcv + (pad - tcv).normalized() * 40.0, tcv, 0.45])
	var details := _marsh.get_node("Level/Details") as Node3D
	var groups := {
		"wierzby": ["weeper_"],
		"pnie+kolana": ["blackroot_", "knees"],
		"kępy+dzwonki": ["tussock_a", "tussock_b", "honeybell"],
		"trzciny": ["reeds"],
		"lilie": ["lily_"],
		"kurhan(rośl.)": ["heather_", "tussock_dry", "bone_small"],
	}
	for spot: Array in spots:
		await _place(spot[1], spot[2], spot[3])
		print("\n== %s ==" % spot[0])
		var base := await _measure("całość")
		# góry tła (MountainRange): mierzone też w trybie quick
		var mts := _marsh.get_node_or_null("Level/Mountains") as Node3D
		if mts:
			mts.visible = false
			var nm := await _measure("bez gór")
			mts.visible = true
			print("      oszczędza GPU %.2f ms, CPU %.2f ms" % [base.x - nm.x, base.y - nm.y])
			var soft: Array[Node] = mts.find_children("Mist", "MeshInstance3D", true, false) + mts.find_children("Cloud", "MeshInstance3D", true, false)
			for n in soft:
				(n as Node3D).visible = false
			var ns := await _measure("góry bez mgły i chmur")
			for n in soft:
				(n as Node3D).visible = true
			print("      oszczędza GPU %.2f ms, CPU %.2f ms" % [base.x - ns.x, base.y - ns.y])
			# pasma osobno (metadana "band": 0 punkty orientacyjne, 1 bliższe, 2 dalsze)
			for band: int in [2, 1, 0]:
				var hs: Array[Node3D] = []
				for h in mts.get_children():
					if h is Node3D and int(h.get_meta("band", -1)) == band:
						hs.append(h as Node3D)
				if hs.is_empty():
					continue
				for h in hs:
					h.visible = false
				var nb := await _measure("bez %s (%d)" % [["punktów orient.", "bliższego pasma", "dalszego pasma"][band], hs.size()])
				for h in hs:
					h.visible = true
				print("      oszczędza GPU %.2f ms, CPU %.2f ms" % [base.x - nb.x, base.y - nb.y])
		if OS.get_cmdline_user_args().has("quick"):
			continue
		var vp := get_viewport()
		# Wygładzanie: porównanie z ustawieniem projektu (od 2026-11-21 SMAA zamiast MSAA 4x).
		var base_msaa := vp.msaa_3d
		var base_ssaa := vp.screen_space_aa
		var toggles := [
			["bez wygładzania", func(on: bool) -> void:
				vp.msaa_3d = base_msaa if on else Viewport.MSAA_DISABLED
				vp.screen_space_aa = base_ssaa if on else Viewport.SCREEN_SPACE_AA_DISABLED],
			["MSAA 4x (dawniej)", func(on: bool) -> void:
				vp.msaa_3d = base_msaa if on else Viewport.MSAA_4X
				vp.screen_space_aa = base_ssaa if on else Viewport.SCREEN_SPACE_AA_DISABLED],
			["bez mgły wolum.", func(on: bool) -> void: _env.volumetric_fog_enabled = on],
			["bez SSR", func(on: bool) -> void: _env.ssr_enabled = on],
			["bez cieni", func(on: bool) -> void: _sun.shadow_enabled = on],
			["bez poświaty", func(on: bool) -> void: _env.glow_enabled = on],
			["bez wody", func(on: bool) -> void: (_terrain.get_node("Water") as Node3D).visible = on],
			["bez szkieletu/areny", func(on: bool) -> void: (_marsh.get_node("Level/Landmarks") as Node3D).visible = on],
			["bez olbrzymów", func(on: bool) -> void: (_marsh.get_node("Level/Titans") as Node3D).visible = on],
			["olbrzymy bez cieni liści", func(on: bool) -> void: _titan_leaf_shadows(on)],
		]
		for g: String in groups:
			var prefixes: Array = groups[g]
			toggles.append(["bez: " + g, func(on: bool) -> void: _set_group(details, prefixes, on)])
		toggles.append(["bez całej roślinności", func(on: bool) -> void: details.visible = on])
		for t: Array in toggles:
			var f: Callable = t[1]
			f.call(false)
			var m := await _measure(t[0])
			f.call(true)
			print("      oszczędza GPU %.2f ms, CPU %.2f ms" % [base.x - m.x, base.y - m.y])
	get_tree().quit()


func _titan_leaf_shadows(on: bool) -> void:
	for mi in _marsh.get_node("Level/Titans").find_children("Leaves", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _set_group(details: Node3D, prefixes: Array, on: bool) -> void:
	for child in details.get_children():
		if child is MultiMeshInstance3D:
			for p: String in prefixes:
				if String(child.name).begins_with(p):
					(child as Node3D).visible = on


func _measure(label: String) -> Vector3:
	await _frames(WARMUP)
	var gpu := 0.0
	var cpu := 0.0
	for i in FRAMES:
		await get_tree().process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(_vp)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(_vp) + RenderingServer.get_frame_setup_time_cpu()
	gpu /= FRAMES
	cpu /= FRAMES
	var prims := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var calls := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	print("  %-24s GPU %6.2f ms  CPU %5.2f ms  %5d kl./s  %6.2f mln trójk.  %5d wywołań" % [label, gpu, cpu,
		Engine.get_frames_per_second(), prims / 1e6, calls])
	return Vector3(gpu, cpu, prims)


func _report_meshes() -> void:
	var names := ["blackroot_a", "blackroot_b", "blackroot_c", "knees", "log_marsh", "weeper_a", "weeper_b", "tussock_a",
		"tussock_b", "tussock_dry", "reeds", "lily_a", "lily_b", "honeybell", "heather_a", "heather_b", "bone_small"]
	var details := _marsh.get_node("Level/Details") as MarshDetails
	print("modele (trójkąty LOD0 × sztuk):")
	for n: String in names:
		var mesh := MarshProps.mesh(n)[0] as Mesh
		var tris := 0
		for s in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(s)
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			tris += idx.size() / 3 if idx.size() > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		var count := int(details.placed.get(n, 0))
		print("  %-12s %7d × %5d = %6.2f mln" % [n, tris, count, tris * count / 1e6])


func _place(at: Vector2, look: Vector2, time: float) -> void:
	GameState.time_of_day = time
	_marsh.day_night.apply(time)
	_player.global_position = _terrain.floor_point(at.x, at.y) + Vector3(0, 0.3, 0)
	_player.velocity = Vector3.ZERO
	var dir := (look - at).normalized()
	var yaw := atan2(-dir.x, -dir.y)
	(_player.get_node("CameraPivot") as Node3D).rotation.y = yaw
	(_player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(-8.0)
	(_player.get_node("Visual") as Node3D).rotation.y = yaw
	await _frames(30)


static func _nearest(pts: PackedVector2Array, p: Vector2) -> Vector2:
	var best := pts[0]
	for q in pts:
		if q.distance_to(p) < best.distance_to(p):
			best = q
	return best


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
