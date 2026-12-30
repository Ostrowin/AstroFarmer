class_name LandGrass
extends RefCounted
## Szeroka trawa nowego wyglądu dla dowolnej krainy: kształt kępy, dwa poziomy szczegółów i materiał.
## To ta sama trawa co na farmie (wariant B wybrany przez autora), a kolory podaje kraina.
## FarmLook ma na razie własną kopię tego kodu; agent farmy może ją zastąpić tą klasą.
## Kępa na liście to [Transform3D, numer koloru, jasność].

const SHADER := preload("res://art/materials/farm_grass.gdshader")

static var _meshes := {}


## `cells`: mapa pól, 1 piksel = 1 metr, biały = bez trawy, a tuż obok niższa. `paint`: 0 = bez plam farby (kępy z daleka).
static func material(cells: Texture2D, half: float, paint: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("cell_map", cells)
	m.set_shader_parameter("cell_half", half)
	m.set_shader_parameter("paint", paint)
	return m


## [siatka z bliska, siatka z daleka]: z daleka co druga kępa, prostsza i większa.
static func multimeshes(list: Array, tips: Array[Color], roots: Array[Color]) -> Array[MultiMesh]:
	var out: Array[MultiMesh] = []
	for far: bool in [false, true]:
		var step := 2 if far else 1
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = _tuft(3, 2) if far else _tuft(6, 3)
		mm.instance_count = ceili(list.size() / float(step))
		for n in mm.instance_count:
			var tuft: Array = list[n * step]
			var t: Transform3D = tuft[0]
			mm.set_instance_transform(n, t.scaled_local(Vector3.ONE * 1.4) if far else t)
			mm.set_instance_color(n, (tips[tuft[1]] * float(tuft[2])).srgb_to_linear())
			mm.set_instance_custom_data(n, roots[tuft[1]].srgb_to_linear())
		out.append(mm)
	return out


static func place(root: Node3D, at: Vector3, yaw: float, meshes: Array[MultiMesh], materials: Array[ShaderMaterial], near: float, far: float) -> void:
	for i in 2:
		var node := MultiMeshInstance3D.new()
		node.multimesh = meshes[i]
		node.material_override = materials[i]
		node.position = at
		node.rotation.y = yaw
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_begin = near if i else 0.0
		node.visibility_range_end = far if i else near
		root.add_child(node)


static func close() -> void:
	_meshes.clear()


## Kępa szerokich, wygiętych źdźbeł. UV.y = wysokość.
static func _tuft(blades: int, segments: int) -> ArrayMesh:
	if _meshes.has(blades):
		return _meshes[blades]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for b in blades:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, b * TAU / float(blades) + rng.randf_range(-0.3, 0.3))
		var side := dir.cross(Vector3.UP)
		var height := rng.randf_range(0.42, 0.66)
		var lean := rng.randf_range(0.2, 0.42)
		var start := dir * rng.randf_range(0.02, 0.12)
		var rows := []
		for k in segments + 1:
			var t := k / float(segments)
			rows.append([start + dir * lean * t * t + Vector3.UP * height * (t - 0.3 * t * t), 0.075 * (1.0 - pow(t, 2.6)) + 0.004, t])
		st.set_normal((Vector3.UP * 0.6 - dir).normalized())
		for k in segments:
			var a: Array = rows[k]
			var c: Array = rows[k + 1]
			for v: Array in [[a, -1], [a, 1], [c, 1], [a, -1], [c, 1], [c, -1]]:
				st.set_uv(Vector2(0.5 + 0.5 * v[1], v[0][2]))
				st.add_vertex((v[0][0] as Vector3) + side * float(v[0][1]) * float(v[1]))
	_meshes[blades] = st.commit()
	return _meshes[blades]
