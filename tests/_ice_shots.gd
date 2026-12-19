extends Node
## Lód i śnieg Mroźnych Szczytów przed i po zmianie shaderów, w tym samym świecie i z tych samych kadrów; mierzy też czas
## GPU obu wersji w każdym kadrze (na przemian, bez synchronizacji pionowej).
## Uruchom (z oknem):
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1920x1080 res://tests/_ice_shots.tscn
## Po "--": out=FOLDER, old=FOLDER (floor.txt, ice.txt, prop.txt: stare shadery; bez tego tylko nowa wersja), bench (z pomiarem).

const PEAKS := preload("res://scenes/levels/expedition_peaks.tscn")
const OUT := "res://art/source/sketches/ice_%s.png"
const FLOOR := "res://art/materials/peaks_floor.gdshader"
const ICE := "res://art/materials/peaks_ice.gdshader"
const PROP := "res://art/materials/peaks_prop.gdshader"

var _out := ProjectSettings.globalize_path(OUT)
var _old_dir := ""
var _bench := false
var _old := {}
var _mats := {}
var _peaks: Node3D
var _t: PeaksTerrain
var _cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.substr(4).path_join(OUT.get_file())
			DirAccess.make_dir_recursive_absolute(arg.substr(4))
		elif arg.begins_with("old="):
			_old_dir = arg.substr(4)
		elif arg == "bench":
			_bench = true
	GameState.save_path = "user://test_ice_shots.json"
	GameState.new_game(4242)
	GameState.start_run({}, {"biome": &"peaks"})
	_peaks = PEAKS.instantiate()
	_peaks.set("return_scene", "")
	_t = _peaks.get_node("Level/Terrain") as PeaksTerrain
	_t.terrain_seed = 4242
	add_child(_peaks)
	await _frames(5)
	_peaks.get("day_night").set("drive_clock", false)
	(_peaks.get_node("HUD") as CanvasLayer).visible = false
	(_peaks.get("director") as Object).set("enabled", false)
	var player := _peaks.get_node("Player") as Player
	player.input_enabled = false
	(player.get_node("Visual") as Node3D).visible = false
	_cam = Camera3D.new()
	_cam.far = 2000.0
	_cam.fov = 60.0
	add_child(_cam)
	_collect()
	if _old_dir != "":
		for pair: Array in [[FLOOR, "floor.txt"], [ICE, "ice.txt"], [PROP, "prop.txt"]]:
			var sh := Shader.new()
			sh.code = FileAccess.get_file_as_string(_old_dir.path_join(pair[1]))
			_old[pair[0]] = sh
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)

	# Lodowiec: płaskie miejsce ze szczątkami pod lodem (jeśli są), z wysokości oczu i prawie pionowo.
	var g := _glacier_spot()
	var down := (g[1] as Vector2)
	var c := _t.surface_point((g[0] as Vector2).x, (g[0] as Vector2).y)
	var d3 := Vector3(down.x, 0, down.y)
	await _view("1_glacier", c - d3 * 5.5, 2.4, c + d3 * 1.0)
	await _view("2_glacier_close", c - d3 * 2.2, 2.6, c)
	await _view("2b_glacier_step", c - d3 * 2.2 + Vector3(-d3.z, 0, d3.x) * 1.2, 2.6, c)
	await _view("2c_relic", c - d3 * 1.5, 5.5, c)
	# Strumień przy dolinie.
	var k := int(_t.stream.size() * 0.4)
	var sp := _t.surface_point(_t.stream[k].x, _t.stream[k].y)
	var sn := _t.surface_point(_t.stream[k + 3].x, _t.stream[k + 3].y)
	await _view("3_stream", sp + (sp - sn).normalized() * 3.0, 2.0, sn)
	# Bryły lodu: najbliższa lodowcowi duża siatka z shaderem lodu.
	var block := _ice_block(c)
	if block != Vector3.INF:
		var off := (c - block).normalized()
		off.y = 0.0
		await _view("4_ice_block", block + off.normalized() * 7.0, 1.8, block + Vector3(0, 1.6, 0))
	# Śnieg: z bliska i z widokiem na masyw.
	var s := _snow_spot()
	var to := _t.surface_point(_t.summit.x, _t.summit.y)
	var look := (to - s)
	look.y = 0.0
	look = look.normalized()
	await _view("5_snow", s, 1.7, s + look * 6.0)
	await _view("6_snow_wide", s, 2.0, s + look * 40.0 + Vector3(0, 9, 0))
	get_tree().quit()


## Wszystkie materiały z shaderem ziemi albo lodu: materiał -> ścieżka shadera.
func _collect() -> void:
	for node in _peaks.find_children("*", "GeometryInstance3D", true, false):
		var list: Array[Material] = [(node as GeometryInstance3D).material_override]
		var mesh: Mesh = null
		if node is MeshInstance3D:
			mesh = (node as MeshInstance3D).mesh
			if mesh:
				for i in mesh.get_surface_count():
					list.append((node as MeshInstance3D).get_surface_override_material(i))
		elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh:
			mesh = (node as MultiMeshInstance3D).multimesh.mesh
		if mesh:
			for i in mesh.get_surface_count():
				list.append(mesh.surface_get_material(i))
		for m in list:
			var sm := m as ShaderMaterial
			if sm and sm.shader and sm.shader.resource_path in [FLOOR, ICE, PROP]:
				_mats[sm] = sm.shader.resource_path


func _use(old: bool) -> void:
	for m: ShaderMaterial in _mats:
		m.shader = _old[_mats[m]] if old else load(_mats[m])


func _view(name: String, at: Vector3, height: float, look: Vector3) -> void:
	at.y = maxf(_t.mesh_height_at(at.x, at.z), _t.height_at(at.x, at.z)) + height
	_cam.current = true
	_cam.look_at_from_position(at, look)
	for time: Array in [["day", 0.42], ["night", 0.93]]:
		GameState.time_of_day = time[1]
		_peaks.get("day_night").call("apply", time[1])
		var ms := {}
		for old: bool in ([true, false] if not _old.is_empty() else [false]):
			_use(old)
			await _frames(25)
			get_viewport().get_texture().get_image().save_png(_out % ("%s_%s_%s" % [name, time[0], "before" if old else "after"]))
			ms[old] = []
		if name in ["2c_relic", "3_stream"]:
			for m: ShaderMaterial in _mats:
				m.set_shader_parameter("relics", 0.0)
			await _frames(10)
			get_viewport().get_texture().get_image().save_png(_out % ("%s_%s_norobot" % [name, time[0]]))
			for m: ShaderMaterial in _mats:
				m.set_shader_parameter("relics", 1.0)
		if _bench and time[0] == "day":
			for round_i in 4:
				for old: bool in ms:
					_use(old)
					await _frames(10)
					for i in 40:
						await get_tree().process_frame
						(ms[old] as Array).append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
			for old: bool in ms:
				(ms[old] as Array).sort()
				print("%s  %s  GPU mediana %.2f ms" % [name, "przed" if old else "po   ", ms[old][(ms[old] as Array).size() / 2]])
		print("shot %s_%s" % [name, time[0]])


func _glacier_spot() -> Array:
	var best := []
	var best_s := INF
	for i in range(4, _t.glacier.size() - 4):
		var dir := (_t.glacier[i + 1] - _t.glacier[i]).normalized()
		for side: float in [-7.0, -3.0, 0.0, 3.0, 7.0]:
			var q := _t.glacier[i] + Vector2(-dir.y, dir.x) * side
			var ice := _t.ice_at(q.x, q.y)
			if ice < 0.6 or ice > 0.85:
				continue
			var cell := (q / 11.0).floor()
			var score := _t.slope_at(q.x, q.y) * 10.0 + absf(ice - 0.8) * 5.0
			if _relic_in(cell):
				score += (q - (cell + Vector2(0.5, 0.5)) * 11.0).length() * 0.15
			else:
				score += 4.0
			if score < best_s:
				best_s = score
				best = [q, dir]
	return best


## Ten sam los co ice_hash2(c + 3).x w ice_depth.gdshaderinc (czy w komórce są szczątki).
func _relic_in(c: Vector2) -> bool:
	var p := c + Vector2(3, 3)
	var q := Vector3(fposmod(p.x * 0.1031, 1.0), fposmod(p.y * 0.1030, 1.0), fposmod(p.x * 0.0973, 1.0))
	var d := q.dot(Vector3(q.y, q.z, q.x) + Vector3.ONE * 33.33)
	q += Vector3.ONE * d
	return fposmod((q.x + q.y) * q.z, 1.0) <= 0.42


func _ice_block(near: Vector3) -> Vector3:
	var best := Vector3.INF
	for node in _peaks.find_children("*", "MultiMeshInstance3D", true, false):
		var mmi := node as MultiMeshInstance3D
		var mm := mmi.multimesh
		if mm == null or mm.mesh == null or mm.mesh.get_aabb().size.y < 1.5:
			continue
		var is_ice := false
		for i in mm.mesh.get_surface_count():
			is_ice = is_ice or _mats.get(mm.mesh.surface_get_material(i), "") == ICE
		if not is_ice and _mats.get(mmi.material_override, "") != ICE:
			continue
		for i in mm.instance_count:
			var q := mmi.global_transform * mm.get_instance_transform(i).origin
			if best == Vector3.INF or q.distance_to(near) < best.distance_to(near):
				best = q
	return best


func _snow_spot() -> Vector3:
	for r in range(15, 130, 5):
		for k in 24:
			var q := _t.pad_center + Vector2.from_angle(k * TAU / 24.0) * r
			if _t.snow_at(q.x, q.y) > 0.9 and _t.slope_at(q.x, q.y) < 0.12 and _t.ice_at(q.x, q.y) < 0.05:
				var ahead := q + (_t.summit - q).normalized() * 6.0
				if _t.snow_at(ahead.x, ahead.y) > 0.9:
					return _t.surface_point(q.x, q.y)
	return _t.surface_point(_t.pad_center.x, _t.pad_center.y)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
