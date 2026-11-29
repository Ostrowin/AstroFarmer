extends Node
## Etap 0 planu postaci (docs/Postacie_plan.md): ile kosztują stwory ze szkieletem.
## Bagno na stałym ziarnie (jak _marsh_bench), farmer przy lądowisku, przed kamerą N kopii Thornbacka
## (6,7 tys. trójkątów, 14 kości, animacja Walk w pętli), 6-40 m od farmera.
## Pomiar dla N = 0, 10, 30, 60, 100: czas GPU i CPU klatki, czas całej klatki (Performance.TIME_PROCESS;
## przy klatce ograniczonej przez GPU to głównie czekanie, szum ±3 ms, więc kosztu animacji z niego nie widać),
## trójkąty i wywołania rysowania w klatce. Przy 30 i 100 dodatkowo: animacje zatrzymane (szkielet stoi),
## bez cieni stworów i ta sama siatka bez szkieletu, żeby oddzielić koszt animacji od samego rysowania.
## Uruchom (z oknem):
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1920x1080 res://tests/_char_bench.tscn

const MARSH := preload("res://scenes/levels/expedition_marsh.tscn")
const MODEL := preload("res://art/models/creatures/thornback.glb")
const SEED := 4242
const WARMUP := 40
const FRAMES := 90
const COUNTS := [0, 10, 30, 60, 100]

var _marsh: Node3D
var _vp: RID
var _crowd: Array[Node3D] = []
var _rng := RandomNumberGenerator.new()
var _p := Vector3.ZERO
var _dir := Vector3.FORWARD


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	GameState.save_path = "user://test_char_bench.json"
	GameState.new_game(SEED)
	GameState.time_of_day = 0.45
	GameState.start_run({}, {"biome": &"marsh"})
	_marsh = MARSH.instantiate()
	_marsh.set("return_scene", "")
	(_marsh.get_node("Level/Terrain") as MarshTerrain).terrain_seed = SEED
	add_child(_marsh)
	await _frames(5)
	_marsh.day_night.drive_clock = false
	(_marsh.get_node("HUD") as CanvasLayer).visible = false
	(_marsh.get("director") as SpawnDirector).enabled = false
	for group: String in ["forest_creature", "creature", "shoebill", "leech"]:
		for node in get_tree().get_nodes_in_group(group):
			if node is Node3D:
				(node as Node3D).global_position += Vector3(0, -800, 0)
			node.process_mode = Node.PROCESS_MODE_DISABLED
	var terrain := _marsh.get_node("Level/Terrain") as MarshTerrain
	var main: PackedVector2Array = terrain.channels[0]["points"]
	var pad := terrain.pad_center
	var near := main[0]
	for q in main:
		if q.distance_to(pad) < near.distance_to(pad):
			near = q
	var at := pad + (near - pad).normalized() * 6.0
	_p = terrain.floor_point(at.x, at.y)
	_dir = Vector3(near.x - at.x, 0, near.y - at.y).normalized()
	var player := _marsh.get_node("Player") as Player
	player.input_enabled = false
	player.global_position = _p + Vector3(0, 0.3, 0)
	var yaw := atan2(-_dir.x, -_dir.z)
	(player.get_node("CameraPivot") as Node3D).rotation.y = yaw
	(player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(-8.0)
	(player.get_node("Visual") as Node3D).rotation.y = yaw
	_vp = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	_rng.seed = 7
	print("okno: ", get_viewport().get_visible_rect().size, " · Thornback: ", _model_info())
	print("stwory | GPU ms | CPU render ms | klatka ms (szum) | trójkąty w klatce | wywołania rysowania")
	for n: int in COUNTS:
		while _crowd.size() < n:
			_add()
		await _measure("%d" % n)
		if n == 30 or n == 100:
			_set_anim(false)
			await _measure("%d, animacje stoją" % n)
			_set_anim(true)
			_set_shadows(false)
			await _measure("%d, bez cieni stworów" % n)
			_set_shadows(true)
			_set_skinned(false)
			await _measure("%d, bez szkieletu (statyczna siatka)" % n)
			_set_skinned(true)
	get_tree().quit()


func _model_info() -> String:
	var m := MODEL.instantiate() as Node3D
	var tris := 0
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		tris += (mi as MeshInstance3D).mesh.get_faces().size() / 3
	var bones := 0
	for sk in m.find_children("*", "Skeleton3D", true, false):
		bones += (sk as Skeleton3D).get_bone_count()
	m.free()
	return "%d trójkątów, %d kości" % [tris, bones]


func _add() -> void:
	var m := MODEL.instantiate() as Node3D
	_marsh.get_node("Level").add_child(m)
	var dist := _rng.randf_range(6.0, 40.0)
	var q := _p + _dir.rotated(Vector3.UP, _rng.randf_range(-0.6, 0.6)) * dist
	m.global_position = Vector3(q.x, float(_marsh.call("marsh_ground", q.x, q.z)), q.z)
	m.rotation.y = _rng.randf() * TAU
	var ap := m.find_children("*", "AnimationPlayer", true, false).front() as AnimationPlayer
	ap.get_animation(&"Walk").loop_mode = Animation.LOOP_LINEAR
	ap.play(&"Walk")
	ap.seek(_rng.randf() * ap.current_animation_length, true)
	_crowd.append(m)


func _set_anim(on: bool) -> void:
	for m in _crowd:
		var ap := m.find_children("*", "AnimationPlayer", true, false).front() as AnimationPlayer
		if on:
			ap.play()
		else:
			ap.pause()


func _set_shadows(on: bool) -> void:
	for m in _crowd:
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Bez szkieletu: siatka rysowana w pozie spoczynkowej, bez skinningu i bez animacji.
func _set_skinned(on: bool) -> void:
	for m in _crowd:
		var ap := m.find_children("*", "AnimationPlayer", true, false).front() as AnimationPlayer
		for n in m.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if on:
				mi.skeleton = mi.get_meta("skel")
			else:
				mi.set_meta("skel", mi.skeleton)
				mi.skeleton = NodePath("")
		if on:
			ap.play()
		else:
			ap.pause()


func _measure(label: String) -> void:
	await _frames(WARMUP)
	var gpu := 0.0
	var cpu := 0.0
	var proc := 0.0
	var prims := 0.0
	var calls := 0.0
	for i in FRAMES:
		await get_tree().process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(_vp)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(_vp) + RenderingServer.get_frame_setup_time_cpu()
		proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		prims += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		calls += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("%s | %.2f | %.2f | %.2f | %.0f tys. | %.0f" % [label, gpu / FRAMES, cpu / FRAMES, proc / FRAMES, prims / FRAMES / 1000.0, calls / FRAMES])


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
