class_name Outline
extends RefCounted
## Obwódka obiektu, z którym gracz może teraz coś zrobić.
## Nakładka (material_overlay) z "odwróconą skorupą": każda siatka obiektu
## rysuje się drugi raz, lekko powiększona, tylko od tyłu, jednolitym kolorem.
## Siatki z meta "no_outline" (np. krążek gleby pod rośliną) są pomijane.

const COLOR := Color(1.0, 0.95, 0.55)
const WIDTH := 0.025

static var _material: ShaderMaterial


static func material() -> ShaderMaterial:
	if _material == null:
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled;
uniform vec4 color : source_color = vec4(1.0, 0.95, 0.55, 1.0);
uniform float width = 0.025;
void vertex() {
	VERTEX += normalize(NORMAL) * width;
}
void fragment() {
	ALBEDO = color.rgb;
}
"""
		_material = ShaderMaterial.new()
		_material.shader = shader
		_material.set_shader_parameter("color", COLOR)
		_material.set_shader_parameter("width", WIDTH)
	return _material


## Włącza albo wyłącza obwódkę na wszystkich siatkach węzła. Po wyłączeniu wraca nakładka zapisana
## w metadanej "overlay" (np. krawędź dojrzałej rośliny), a bez niej żadna.
static func apply(node: Node, enabled: bool) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node is MeshInstance3D and not node.has_meta("no_outline"):
		_apply_one(node as MeshInstance3D, enabled)
	for child in node.find_children("*", "MeshInstance3D", true, false):
		if not child.has_meta("no_outline"):
			_apply_one(child as MeshInstance3D, enabled)


static func _apply_one(mi: MeshInstance3D, enabled: bool) -> void:
	# Meta "outline": własna obwódka modelu, który zmienia kształt w shaderze (CropLook).
	mi.material_overlay = (mi.get_meta(&"outline") if mi.has_meta(&"outline") else material()) if enabled else (mi.get_meta(&"overlay") if mi.has_meta(&"overlay") else null)


## Pilnuje jednego podświetlonego obiektu (dla jednego gracza).
class Tracker:
	var current: Node = null

	func set_target(node: Node) -> void:
		if node == current:
			# Ponowne nałożenie: model rośliny mógł się przebudować (nowy etap).
			if current and is_instance_valid(current):
				Outline.apply(current, true)
			return
		if current and is_instance_valid(current):
			Outline.apply(current, false)
		current = node
		if current:
			Outline.apply(current, true)
