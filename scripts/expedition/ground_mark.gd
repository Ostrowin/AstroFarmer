class_name GroundMark
extends MeshInstance3D
## Czerwony krąg na ziemi: tu spadnie cios. Układa się na terenie punkt po punkcie, więc pagórek go nie zasłania.

const COLOR := Color(1.0, 0.16, 0.2)

var _mat := StandardMaterial3D.new()


func _init() -> void:
	mesh = ImmediateMesh.new()
	top_level = true
	visible = false
	set_meta("no_outline", true)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = COLOR
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = _mat


## `k` 0..1 = jak blisko do ciosu; `ground`: (x, z) -> y.
func show_at(at: Vector3, radius: float, k: float, ground: Callable) -> void:
	visible = true
	global_transform = Transform3D(Basis.IDENTITY, at)
	_mat.albedo_color = Color(COLOR, lerpf(0.4, 1.0, k))
	var ring := mesh as ImmediateMesh
	ring.clear_surfaces()
	ring.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var wide := 0.1 + 0.03 * radius
	for i in 41:
		var out := Vector3(cos(i * TAU / 40.0), 0, sin(i * TAU / 40.0))
		for r: float in [radius - wide, radius]:
			var p := out * r
			ring.surface_add_vertex(Vector3(p.x, float(ground.call(at.x + p.x, at.z + p.z)) + 0.12 - at.y, p.z))
	ring.surface_end()
