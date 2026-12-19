class_name SlashArc
extends MeshInstance3D
## Krótki ślad cięcia sierpem albo fala uderzenia (arena walki): płaski łuk, który rośnie i gaśnie.

static func make(origin: Vector3, forward: Vector3, reach: float, half: float, combo: int) -> SlashArc:
	var tilt: float = [0.0, 0.35, -0.35, 0.0][combo]
	return _build(origin, Basis(Vector3.UP, atan2(-forward.x, -forward.z)) * Basis(Vector3.FORWARD, tilt),
		reach * 0.45, reach, half, Color(1.0, 0.95, 0.7) if combo < 3 else Color(1.0, 0.7, 0.25), 0.16)


static func ring(at: Vector3, radius: float, color: Color) -> SlashArc:
	var out := _build(at, Basis(), radius * 0.72, radius, PI, color, 0.35)
	out.set_meta(&"grow", true)
	return out


static func _build(at: Vector3, turn: Basis, inner: float, outer: float, half: float, color: Color, life: float) -> SlashArc:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 28
	for i in n:
		for corner: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			var k := float(i + corner[0]) / n
			var a := lerpf(-half, half, k)
			var r: float = outer if corner[1] == 1 else lerpf(outer, inner, sin(k * PI)) if half < PI else inner
			st.set_color(Color(color, float(corner[1])))
			st.add_vertex(Vector3(sin(a) * r, 0.0, -cos(a) * r))
	var out := SlashArc.new()
	out.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	out.material_override = mat
	out.transform = Transform3D(turn, at)
	out.set_meta(&"life", life)
	return out


func _ready() -> void:
	var life: float = get_meta(&"life", 0.2)
	var tween := create_tween().set_parallel()
	tween.tween_property(material_override, "albedo_color:a", 0.0, life)
	if get_meta(&"grow", false):
		scale = Vector3.ONE * 0.2
		tween.tween_property(self, "scale", Vector3.ONE, life * 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.chain().tween_callback(queue_free)
