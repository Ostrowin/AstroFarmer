extends "res://tests/_farm_sketch_hut.gd"
## SZKIC (krok 8 farmy): nowe stawy i proste góry w tle zamiast dzisiejszych. Gra bez zmian.
##   Godot ... --fixed-fps 60 res://tests/_farm_sketch_horizon.tscn -- look=new out=FOLDER
## Po "--": only=ref,pond,north,east,south,west,... (kadry, z końcówką _old dzisiejsze), measure (czas karty: stare i nowe).

const Shapes := preload("res://tools/farm_models/horizon.gd")
const MOUNTAIN := preload("res://art/materials/land_mountain.gdshader")
const WATER := preload("res://art/materials/land_water.gdshader")
const ROCK := [["6a4ea0", "d0a0e0"], ["8468cc", "ecd0f2"], ["5428b8", "a860f8"], [], [], ["7cc8b8", "c4f0dc"]]
const POND := [["a8809c", "ecccd8"], ["48496a", "9898b4"], ["6a3cc0", "c090ff"], ["ff8cc0", "ffd8ec"], ["1c7f9a", "4cd0d0"], ["1f9a78", "4fe0a4"]]
## Kierunek od domu w stopniach (0 = północ, za bramą; 90 = wschód), odległość, rodzaj, wariant, skala, obrót przodu.
const RANGE := [
	[9.0, 345.0, "shell", 0, 1.0, 0.12], [37.0, 300.0, "dome", 0, 1.0, 0.0],
	[-27.0, 330.0, "tower", 0, 1.05, 0.4], [-39.0, 400.0, "tower", 2, 1.1, 1.0], [61.0, 375.0, "tower", 1, 1.05, 2.0],
	[98.0, 325.0, "tower", 2, 0.8, 0.0], [110.0, 400.0, "tower", 0, 1.2, 2.2],
	[163.0, 345.0, "tower", 1, 0.85, 1.0], [205.0, 355.0, "shell", 0, 0.72, -0.2],
	[243.0, 330.0, "tower", 0, 0.8, 1.3], [255.0, 405.0, "tower", 2, 1.25, 0.2], [297.0, 370.0, "tower", 1, 0.9, 0.7],
]

var _new_root: Node3D
var _old_range: Node3D
var _ponds: Array[Node3D] = []
var _rock_mat: ShaderMaterial
var _shell_mat: ShaderMaterial  # muszla jest bledsza i głębiej we mgle


func _build() -> void:
	super()
	GameState.structures = []
	var tools := player.find_children("*", "PlayerInteraction", true, false)[0]
	(tools.get("_grid") as Node3D).visible = false
	(tools.get("_ghost") as Node3D).visible = false
	SHOT_LIST["pond"] = [Vector3(4.4, 2.5, 10.6), Vector3(8.2, 0.3, 4.6), Vector2(5.2, 7.4), 52.0, "day"]
	SHOT_LIST["pondtop"] = [Vector3(8.0, 6.5, 9.6), Vector3(8.0, 0.0, 5.0), Vector2(4.6, 4.4), 48.0, "day"]
	SHOT_LIST["pondnight"] = SHOT_LIST["pond"].slice(0, 4) + ["night"]
	SHOT_LIST["north"] = [Vector3(1.0, 2.6, 14.0), Vector3(4.0, 12.0, -60.0), Vector2(0.6, 9.4), 62.0, "day"]
	SHOT_LIST["northnight"] = SHOT_LIST["north"].slice(0, 4) + ["night"]
	SHOT_LIST["northdusk"] = SHOT_LIST["north"].slice(0, 4) + ["dusk"]
	SHOT_LIST["east"] = [Vector3(-3.0, 3.0, 2.0), Vector3(60.0, 13.0, 4.0), Vector2(1.6, 3.4), 62.0, "day"]
	SHOT_LIST["south"] = [Vector3(2.0, 3.0, 6.0), Vector3(-6.0, 14.0, 70.0), Vector2(0.8, 11.0), 62.0, "day"]
	SHOT_LIST["west"] = [Vector3(4.0, 3.0, 4.0), Vector3(-60.0, 14.0, 14.0), Vector2(-0.8, 5.4), 62.0, "day"]
	for id: String in ["ref", "pond", "north", "east", "south", "west"]:
		SHOT_LIST[id + "_old"] = SHOT_LIST[id]
	_old_range = level.get_node("Valley/Mountains") as Node3D
	_new_root = Node3D.new()
	level.add_child(_new_root)
	_rock_mat = _mat(MOUNTAIN, ROCK)
	_rock_mat.set_shader_parameter("lift", 0.3)
	_rock_mat.set_shader_parameter("fog_far", 700.0)
	_shell_mat = _mat(MOUNTAIN, ROCK)
	_shell_mat.set_shader_parameter("fog_far", 760.0)
	_shell_mat.set_shader_parameter("foot", 52.0)
	_shell_mat.set_shader_parameter("lift", 0.42)
	_shell_mat.set_shader_parameter("spots", 70.0)
	var hills := level.get_node("Valley/Hills") as TerrainRing
	for e: Array in RANGE:
		var d := Vector2(sin(deg_to_rad(e[0])), -cos(deg_to_rad(e[0]))) * float(e[1])
		var mi := MeshInstance3D.new()
		mi.mesh = Shapes.mountain(e[2], e[3])
		mi.material_override = _shell_mat if e[2] == "shell" else _rock_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(d.x, hills.height_at(d.x, d.y) - (4.0 if e[2] != "shell" else -34.0 * float(e[4])), d.y)
		mi.rotation.y = atan2(-d.x, -d.y) + float(e[5])
		mi.scale = Vector3.ONE * float(e[4])
		_new_root.add_child(mi)
		print("Mesh %s%d: %d trójkątów" % [e[2], e[3], mi.mesh.surface_get_array_index_len(0) / 3])
	var bank := LandFlora.material("pond", POND)
	var wet := ShaderMaterial.new()
	wet.shader = WATER
	var index := 0
	for node in level.get_node("Valley").get_children():
		if not node.is_in_group("water"):
			continue
		_ponds.append(node.get_node("Model"))
		var holder := Node3D.new()
		holder.position = (node as Node3D).position
		_new_root.add_child(holder)
		for lod in 2:
			var mi := MeshInstance3D.new()
			mi.mesh = Shapes.pond(index % 2, lod)
			mi.material_override = bank
			mi.visibility_range_begin = 30.0 if lod else 0.0
			mi.visibility_range_end = 150.0 if lod else 30.0
			holder.add_child(mi)
		var top := MeshInstance3D.new()
		top.mesh = Shapes.water(index % 2)
		top.material_override = wet
		top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		top.visibility_range_end = 150.0
		holder.add_child(top)
		if index == 0:
			print("Mesh staw: %d trójkątów" % (Shapes.pond(0).surface_get_array_index_len(0) / 3))
		index += 1


func _mat(shader: Shader, rows: Array) -> ShaderMaterial:
	var m := LandFlora.material("tower", rows)
	m.shader = shader
	return m


func _process(_delta: float) -> void:
	if _rock_mat and env:
		var c := (env.fog_light_color.srgb_to_linear()) * env.fog_light_energy
		for m: ShaderMaterial in [_rock_mat, _shell_mat]:
			m.set_shader_parameter("fog_color", Vector3(c.r, c.g, c.b))


func _swap(new: bool) -> void:
	super(true)
	if _new_root:
		_new_root.visible = new
		_old_range.visible = not new
		for p in _ponds:
			p.visible = not new


func _view(id: String) -> void:
	_swap(not id.ends_with("old"))
	await super(id)


## Pełna farma, pole i dom, stare i nowe na przemian.
func _measure() -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for view: Array in [["play", "day"], ["play", "night"], ["home", "day"], ["home", "night"]]:
		await show_view(view[0], view[1])
		var sums := {}
		for lap in 3:
			for v: Array in [["stare", false], ["nowe", true]]:
				_swap(v[1])
				await frames(15)
				var times: Array[float] = []
				for i in 60:
					await get_tree().process_frame
					times.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
				times.sort()
				(sums.get_or_add(v[0], []) as Array).append(snappedf(times[30], 0.01))
		for key: String in sums:
			print("%s %s, %s: %s ms" % [view[0], view[1], key, sums[key]])
