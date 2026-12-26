class_name HitFx
extends RefCounted
## Wygląd trafienia i śmierci stworzeń (docs/Shadery_research.md 4.1 i 4.2):
##   flash()    - krótki błysk na krawędziach; kolory i materiały stworzenia zostają,
##   set_tell() - czerwony żar zapowiedzi ataku,
##   set_ripe() - ciepła pulsująca krawędź (osłabiony, gotowy do „zbioru”),
##   dissolve() - ciało rozpada się od miejsca trafienia w zarodniki albo kryształki i znika.
## Błysk to nakładka (material_overlay) zakładana tylko na czas efektu. Obwódka interakcji (Outline) ma pierwszeństwo:
## gdy przejmie nakładkę, błysk jej nie rusza.

const FLASH := preload("res://art/materials/hit_flash.gdshader")
const DISSOLVE_INCLUDE := "#include \"res://art/materials/dissolve.gdshaderinc\"\n"
const FLASH_TIME := 0.16
const DISSOLVE_TIME := 1.15

## Style rozpadu na biom.
const SPORES := {"color": Color(0.45, 1.0, 0.25), "glow": 1.5, "facets": 0.0, "grain": 6.0, "kind": "spores"}
const CRYSTAL := {"color": Color(0.35, 0.8, 1.0), "glow": 1.8, "facets": 1.0, "grain": 5.0, "kind": "crystal"}

## Zwykły materiał (StandardMaterial3D) przepisany na shader, do którego da się dokleić rozpad.
const PLAIN_CODE := """
shader_type spatial;
render_mode cull_disabled, diffuse_toon;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform bool use_vertex_color = false;
uniform bool vertex_srgb = false;
uniform float roughness_v = 0.8;
uniform float metallic_v = 0.0;
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
void fragment() {
	vec3 c = albedo_color.rgb * texture(albedo_tex, UV).rgb;
	if (use_vertex_color) {
		vec3 v = COLOR.rgb;
		c *= vertex_srgb ? pow(v, vec3(2.2)) : v;
	}
	ALBEDO = c;
	ROUGHNESS = roughness_v;
	METALLIC = metallic_v;
	EMISSION = emission_color * emission_energy;
}
"""

## Kolory liniowe ostatniej chwili przed ciosem.
const STRIKE_OLD := Vector3(1.0, 0.8, 0.6)
const STRIKE_NEW := Vector3(1.0, 0.05, 0.0)

static var _flash_material: ShaderMaterial
## Kod źródłowy shadera -> shader z rozpadem.
static var _dissolve_shaders := {}


static func flash_material() -> ShaderMaterial:
	if _flash_material == null:
		_flash_material = ShaderMaterial.new()
		_flash_material.shader = FLASH
	return _flash_material


## Nowy wygląd krainy (LandLook): cios zapowiada szkarłatna krawędź, spod której widać ciało, a biel znaczy tylko trafienie.
## Stary wygląd: jasny, prawie biały błysk.
static func set_new_look(on: bool) -> void:
	flash_material().set_shader_parameter(&"strike_color", STRIKE_NEW if on else STRIKE_OLD)
	flash_material().set_shader_parameter(&"strike_power", Vector2(0.12, 3.2) if on else Vector2(0.25, 0.8))


static func meshes(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if root is MeshInstance3D:
		out.append(root)
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh and mi.visible and not mi.has_meta(&"no_outline"):
			out.append(mi)
	return out


# --- Błysk ---------------------------------------------------------------------

static func flash(root: Node, strength := 1.0, seconds := FLASH_TIME) -> void:
	if root == null or not root.is_inside_tree():
		return
	for mi in meshes(root):
		if not _claim(mi):
			continue
		if mi.has_meta(&"hit_tween") and is_instance_valid(mi.get_meta(&"hit_tween")):
			(mi.get_meta(&"hit_tween") as Tween).kill()
		_set_hit(strength, mi)
		var tween := mi.create_tween()
		tween.tween_method(_set_hit.bind(mi), strength, 0.0, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_callback(_release.bind(mi))
		mi.set_meta(&"hit_tween", tween)


static func set_ripe(root: Node, on: bool) -> void:
	for mi in meshes(root):
		if on:
			if _claim(mi):
				mi.set_meta(&"hit_ripe", true)
				mi.set_instance_shader_parameter(&"ripe", 1.0)
		else:
			mi.remove_meta(&"hit_ripe")
			mi.set_instance_shader_parameter(&"ripe", 0.0)
			_release(mi)


## Zapowiedź ataku 0..1 (0 = zdejmij).
static func set_tell(root: Node, value: float) -> void:
	for mi in meshes(root):
		if value > 0.0:
			if _claim(mi):
				mi.set_meta(&"hit_tell", true)
				mi.set_instance_shader_parameter(&"tell", value)
		elif mi.has_meta(&"hit_tell"):
			mi.remove_meta(&"hit_tell")
			mi.set_instance_shader_parameter(&"tell", 0.0)
			_release(mi)


static func _set_hit(value: float, mi: MeshInstance3D) -> void:
	if is_instance_valid(mi):
		mi.set_instance_shader_parameter(&"hit", value)


## Zakłada nakładkę błysku; false, gdy trzyma ją obwódka interakcji.
static func _claim(mi: MeshInstance3D) -> bool:
	if mi.material_overlay == flash_material():
		return true
	if mi.material_overlay == Outline.material():
		return false
	mi.set_meta(&"hit_prev", mi.material_overlay)
	mi.material_overlay = flash_material()
	return true


## Oddaje poprzednią nakładkę (chyba że ktoś już ją zmienił albo trwa „dojrzałość”).
static func _release(mi: MeshInstance3D) -> void:
	if not is_instance_valid(mi) or mi.has_meta(&"hit_ripe") or mi.has_meta(&"hit_tell") or mi.material_overlay != flash_material():
		return
	mi.material_overlay = mi.get_meta(&"hit_prev") if mi.has_meta(&"hit_prev") else null
	mi.remove_meta(&"hit_prev")


# --- Rozpad --------------------------------------------------------------------

## Zabiera model martwemu ForestCreature (jego własna animacja śmierci go wtedy nie spłaszcza) i rozpuszcza w świecie.
static func take_corpse(creature: Node3D, world: Node3D, from: Vector3, style: Dictionary, seconds := DISSOLVE_TIME) -> Node3D:
	var model := creature.get(&"_model") as Node3D
	if model == null or not model.is_inside_tree():
		return null
	var at := model.global_transform
	creature.set(&"_model", null)
	model.get_parent().remove_child(model)
	world.add_child(model)
	model.global_transform = at
	dissolve(model, from, style, seconds)
	return model


## Rozpuszcza model (węzeł w drzewie) i usuwa go na końcu. `from` = miejsce trafienia (świat).
static func dissolve(root: Node3D, from: Vector3, style: Dictionary, seconds := DISSOLVE_TIME) -> void:
	var parts := meshes(root)
	var box := bounds(parts)
	from = from.clamp(box.position, box.end)
	var reach := 0.1
	for i in 8:
		reach = maxf(reach, from.distance_to(box.get_endpoint(i)))
	var glow: Color = style["color"]
	var copies: Array[ShaderMaterial] = []
	for mi in parts:
		if mi.has_meta(&"hit_tween") and is_instance_valid(mi.get_meta(&"hit_tween")):
			(mi.get_meta(&"hit_tween") as Tween).kill()
		mi.material_overlay = null
		for i in mi.mesh.get_surface_count():
			var copy := dissolving(mi.get_active_material(i))
			copy.set_shader_parameter(&"dissolve_k", 0.0)
			copy.set_shader_parameter(&"dissolve_from", from)
			copy.set_shader_parameter(&"dissolve_size", reach)
			copy.set_shader_parameter(&"dissolve_grain", style["grain"])
			copy.set_shader_parameter(&"dissolve_facets", style["facets"])
			copy.set_shader_parameter(&"dissolve_color", glow)
			copy.set_shader_parameter(&"dissolve_glow", style["glow"])
			mi.set_surface_override_material(i, copy)
			copies.append(copy)
		mi.material_override = null
	for light in root.find_children("*", "Light3D", true, false):
		light.create_tween().tween_property(light, "light_energy", 0.0, seconds * 0.5)
	_motes(root.get_parent(), box, style, seconds)
	var tween := root.create_tween()
	tween.tween_method(_set_k.bind(copies), 0.0, 1.0, seconds)
	tween.tween_callback(root.queue_free)


static func _set_k(k: float, copies: Array[ShaderMaterial]) -> void:
	for m in copies:
		m.set_shader_parameter(&"dissolve_k", k)


static func bounds(parts: Array[MeshInstance3D]) -> AABB:
	var out := AABB()
	for i in parts.size():
		var box := parts[i].global_transform * parts[i].get_aabb()
		out = box if i == 0 else out.merge(box)
	return out


## Kopia materiału z doklejonym rozpadem.
static func dissolving(source: Material) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	var shaded := source as ShaderMaterial
	if shaded and shaded.shader:
		out.shader = _dissolve_shader(shaded.shader.code)
		for p in shaded.shader.get_shader_uniform_list():
			var value: Variant = shaded.get_shader_parameter(p["name"])
			if value != null:
				out.set_shader_parameter(p["name"], value)
		return out
	out.shader = _dissolve_shader(PLAIN_CODE)
	var plain := source as BaseMaterial3D
	if plain:
		out.set_shader_parameter(&"albedo_color", plain.albedo_color)
		if plain.albedo_texture:
			out.set_shader_parameter(&"albedo_tex", plain.albedo_texture)
		out.set_shader_parameter(&"use_vertex_color", plain.vertex_color_use_as_albedo)
		out.set_shader_parameter(&"vertex_srgb", plain.vertex_color_is_srgb)
		out.set_shader_parameter(&"roughness_v", plain.roughness)
		out.set_shader_parameter(&"metallic_v", plain.metallic)
		if plain.emission_enabled:
			out.set_shader_parameter(&"emission_color", plain.emission)
			out.set_shader_parameter(&"emission_energy", plain.emission_energy_multiplier)
	return out


static func _dissolve_shader(code: String) -> Shader:
	if not _dissolve_shaders.has(code):
		var shader := Shader.new()
		shader.code = with_dissolve(code)
		_dissolve_shaders[code] = shader
	return _dissolve_shaders[code]


## Dokleja rozpad do kodu shadera: wycinanie na początku fragment(), świecący brzeg na końcu.
static func with_dissolve(code: String) -> String:
	var start := code.find("void fragment()")
	var open := code.find("{", start)
	if start < 0 or open < 0:
		return code
	var depth := 0
	var close := -1
	var i := open
	while i < code.length():
		if code.substr(i, 2) == "//":  # klamry w komentarzach się nie liczą
			i = code.find("\n", i)
			if i < 0:
				break
		var c := code[i]
		if c == "{":
			depth += 1
		elif c == "}":
			depth -= 1
			if depth == 0:
				close = i
				break
		i += 1
	if close < 0:
		return code
	var cut := "\n\tfloat dis_t = dissolve_threshold((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);\n" \
		+ "\tfloat dis_k = dissolve_k * 1.13 - 0.065;\n\tif (dis_t < dis_k) {\n\t\tdiscard;\n\t}\n"
	var rim := "\n\tfloat dis_rim = (1.0 - smoothstep(0.0, 0.055, dis_t - dis_k)) * smoothstep(0.0, 0.05, dissolve_k);\n" \
		+ "\tEMISSION += dissolve_color * dissolve_glow * dis_rim;\n\tALBEDO *= 1.0 - 0.7 * dis_rim;\n"
	return code.substr(0, start) + DISSOLVE_INCLUDE + code.substr(start, open + 1 - start) + cut \
		+ code.substr(open + 1, close - open - 1) + rim + code.substr(close)


## Drobinki z całego ciała: zarodniki unoszą się i płyną, kryształki wyskakują i spadają.
static func _motes(world: Node, box: AABB, style: Dictionary, seconds: float) -> void:
	var crystal: bool = style["kind"] == "crystal"
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.15
	p.amount = clampi(int(40.0 + box.size.length() * 34.0), 60, 220)
	p.lifetime = seconds * 1.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box.size * 0.36
	p.direction = Vector3.UP
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.3))
	curve.add_point(Vector2(0.15, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = curve
	var mesh: PrimitiveMesh
	if crystal:
		mesh = PrismMesh.new()
		(mesh as PrismMesh).size = Vector3(0.05, 0.11, 0.035)
		p.spread = 70.0
		p.initial_velocity_min = 1.2
		p.initial_velocity_max = 3.4
		p.gravity = Vector3(0, -6.5, 0)
		p.angle_min = -180.0
		p.angle_max = 180.0
		p.angular_velocity_min = -420.0
		p.angular_velocity_max = 420.0
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.4
	else:
		mesh = SphereMesh.new()
		(mesh as SphereMesh).radius = 0.014
		(mesh as SphereMesh).height = 0.028
		(mesh as SphereMesh).radial_segments = 8
		(mesh as SphereMesh).rings = 4
		p.spread = 60.0
		p.initial_velocity_min = 0.15
		p.initial_velocity_max = 0.7
		p.gravity = Vector3(0.15, 0.75, 0.1)
		p.tangential_accel_min = -1.0
		p.tangential_accel_max = 1.0
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.8
	p.mesh = mesh
	p.material_override = PlantVisuals.material(style["color"], 0.9)
	world.add_child(p)
	p.global_position = box.get_center()
	p.emitting = true
	world.get_tree().create_timer(seconds * 3.0 + 0.5).timeout.connect(p.queue_free)
