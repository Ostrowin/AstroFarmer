extends Node
## Zrzuty i czas GPU krain przy zmianie wspólnego wyglądu (docs/Wspolny_wyglad_plan.md).
## Zrzuty (powtarzalne, bo zegar shaderów liczy klatki):
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1920x1080 --fixed-fps 60 res://tests/_look_bench.tscn -- shots=FOLDER
## Pomiar (przy wolnej karcie; w kadrach na przemian pełna klatka i klatka bez jednej części, mediana):
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1920x1080 res://tests/_look_bench.tscn -- parts
## Po "--": land=marsh|farm|meadow|mushroom|peaks (domyślnie marsh), look=old|new (LandLook), style=A|B|C (bagno), trial (próba malowania bez plików "_look"), set='{"aura":0.5}' (podmiana wartości TUNE), only=pad,water (kadry),
## tag=nazwa (dopisek do pliku), hit (połowa stworów w trakcie rozpadu), parts (koszt części), quick (sama pełna klatka).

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
	(_level.get_node("HUD") as CanvasLayer).visible = false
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
	_dn.set_look_new(_args.get("look", "old") == "new")
	if _args.has("style"):
		(_level.get("mood") as MarshMood).set_style(StringName(_args["style"]))
	if _level.get("director") is SpawnDirector:
		(_level.get("director") as SpawnDirector).enabled = false
	if _args.has("trial") and _dn.is_look_new():
		await _frames(3)
		LookTrial.recolor(_land, _level)
	print("== %s, okno %s, obraz %s, wygląd %s" % [_land, DisplayServer.window_get_size(), vp.get_visible_rect().size,
		"nowy" if _dn.is_look_new() else "stary"])
	var only: PackedStringArray = _args["only"].split(",") if _args.has("only") else PackedStringArray()
	for view: Array in views:
		if not only.is_empty() and not only.has(view[0]):
			continue
		await _place(view)
		if _args.has("shots"):
			DirAccess.make_dir_recursive_absolute(_args["shots"])
			var file: String = (_args["shots"] as String).path_join("%s_%s%s.png" % [_land, view[0], ("_" + _args["tag"]) if _args.has("tag") else ""])
			vp.get_texture().get_image().save_png(file)
			print("zrzut ", file)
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
	out.insert(3, _reference_view(terrain, titans))
	return out


## Kadr ustawiony jak MA_M.jpg: patrzymy trochę w prawo od tarczy, przed nami woda, po prawej olbrzym.
func _reference_view(terrain: MarshTerrain, titans: Array) -> Array:
	var to := _sun.basis.z  # w stronę światła, czyli tarczy
	var disc := Vector2(to.x, to.z).normalized()
	var look := disc.rotated(deg_to_rad(9.0))
	var best := Vector2.ZERO
	var best_score := -1e9
	for channel: Dictionary in terrain.channels:
		for q: Vector2 in channel["points"]:
			for back: float in [6.0, 8.0, 10.0]:
				var at := q - look * back
				if terrain.floor_point(at.x, at.y).y < 0.15:
					continue
				var score := 0.0
				for d: float in [5.0, 8.0, 11.0, 14.0, 18.0]:
					if terrain.floor_point(at.x + look.x * d, at.y + look.y * d).y < -0.1:
						score += 1.0
				for t: Dictionary in titans:
					var v := Vector2(t["center"].x, t["center"].z) - at
					var a := rad_to_deg(look.angle_to(v))
					if a > 10.0 and a < 32.0 and v.length() > 22.0 and v.length() < 75.0:
						score += 4.0
					elif absf(a) < 8.0 and v.length() < 90.0:
						score -= 2.0  # pień zasłania tarczę albo środek
				for t in (_level.get_node("Level/Details") as MarshDetails).trunks:
					var v := Vector2(t.x, t.z) - at
					if v.length() < 28.0 and absf(rad_to_deg(look.angle_to(v))) < 24.0:
						score -= 1.5  # drzewo tuż przed kamerą
				if score > best_score:
					best_score = score
					best = at
	return ["ref", best, best + look * 20.0, 0.45]


func _place(view: Array) -> void:
	for n in _made:
		n.queue_free()
	_made.clear()
	var at: Vector2 = view[1]
	var dir := ((view[2] as Vector2) - at).normalized()
	GameState.time_of_day = view[3]
	_dn.apply(view[3])
	if _land == "marsh":
		_player.global_position = (_level.get_node("Level/Terrain") as MarshTerrain).floor_point(at.x, at.y) + Vector3(0, 0.3, 0)
	_player.velocity = Vector3.ZERO
	var yaw := atan2(-dir.x, -dir.y)
	(_player.get_node("CameraPivot") as Node3D).rotation.y = yaw
	(_player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(-8.0)
	(_player.get_node("Visual") as Node3D).rotation.y = yaw
	if view.size() > 4:
		_creatures(at, dir)
	await _frames(90)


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
	var out := {
		"poświata": func(on: bool) -> void: _env.glow_enabled = on,
		"cienie słońca": func(on: bool) -> void: _sun.shadow_enabled = on,
		"mgła": func(on: bool) -> void: _env.fog_enabled = on,
		"wygładzanie": func(on: bool) -> void: vp.screen_space_aa = ssaa if on else Viewport.SCREEN_SPACE_AA_DISABLED,
		"44% pikseli mniej (75% boku)": func(on: bool) -> void: vp.scaling_3d_scale = 1.0 if on else 0.75,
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
