class_name PeaksProps
extends RefCounted
## Materiały detali Mroźnych Szczytów (FrostGen): powierzchnie nazwane jak tu dostają wspólny shader
## (peaks_prop.gdshader: kolor, świecenie z maski, ruch, śnieg na wierzchu) albo shader lodu (peaks_ice.gdshader).
## Świecenie zależy od pory doby: parametr globalny `night` (ShaderGlobals, w dzień słabo, nocą mocno).

const PROP := preload("res://art/materials/peaks_prop.gdshader")
const ICE := preload("res://art/materials/peaks_ice.gdshader")
## Przezroczysty lód i błony (etap 3).
const CLEAR := preload("res://art/materials/peaks_clear.gdshader")

## Parametry shadera dla każdej powierzchni.
const MATERIALS := {
	"PineBark": {"roughness": 0.8, "rim_strength": 0.2},
	"PineNeedle": {"roughness": 0.65, "snow_cover": 0.12},
	"PineSnow": {"roughness": 0.6},
	"PineTip": {"albedo": Color(0.6, 0.95, 1.0), "glows": true, "glow_color": Color(0.45, 0.9, 1.0),
		"strength_day": 0.6, "strength_night": 3.5, "pulse": 0.3},
	"ChimeBell": {"albedo": Color(1.0, 0.85, 0.5), "glows": true, "glow_color": Color(1.0, 0.75, 0.38),
		"strength_day": 0.25, "strength_night": 3.0, "pulse": 0.4, "pulse_speed": 1.4, "dangle": 0.06},
	"ChimeTip": {"albedo": Color(0.7, 0.95, 1.0), "glows": true, "glow_color": Color(0.5, 0.95, 1.0),
		"strength_day": 0.7, "strength_night": 3.5, "pulse": 0.3},
	"HeaterLeaf": {"roughness": 0.55, "sway": 0.03, "size_ref": 0.6},
	"HeaterBulb": {"roughness": 0.35, "glows": true, "glow_color": Color(1.0, 0.45, 0.12),
		"strength_day": 1.2, "strength_night": 3.2, "pulse": 0.35, "pulse_speed": 0.8},
	"ThistleStem": {"roughness": 0.7, "sway": 0.05, "size_ref": 0.8},
	"Thistle": {"roughness": 0.3, "rim_strength": 0.5, "glows": true, "glow_color": Color(0.5, 0.85, 1.0),
		"strength_day": 0.0, "strength_night": 0.9, "pulse": 0.3, "sway": 0.05, "size_ref": 0.8},
	"FrostGrass": {"roughness": 0.75, "sway": 0.08, "size_ref": 0.5, "sway_speed": 1.1},
	"Moss": {"roughness": 0.85, "sway": 0.02, "size_ref": 0.3},
	"Rime": {"roughness": 0.45, "rim_strength": 0.6},
	"Rock": {"roughness": 0.85, "rim_strength": 0.15},
	# Stworzenia i przedmioty (art/models/peaks/*.glb z tools/blender/peaks_models.py): nazwy materiałów ze szkiców,
	# kolor z wierzchołków, maska świecenia w alfie.
	"AlBody": {"roughness": 0.55, "rim_strength": 0.25},
	"AlShell": {"roughness": 0.3, "rim_strength": 0.35},
	"AlMembrane": {"roughness": 0.2, "rim_strength": 0.6},
	"AlFin": {"roughness": 0.3, "rim_strength": 0.5},
	"PkSnow": {"roughness": 0.6},
	"Eye": {"albedo": Color(0.03, 0.03, 0.03), "roughness": 0.15},
	"KinEyeWhite": {"roughness": 0.2},
	"EyeGlow": {"glows": true, "glow_color": Color(1, 1, 1), "strength_day": 1.0, "strength_night": 1.5, "pulse": 0.1},
	"PkGlowEmber": {"albedo": Color(1.0, 0.45, 0.2), "glows": true, "glow_color": Color(1.0, 0.3, 0.08),
		"strength_day": 1.6, "strength_night": 3.5, "pulse": 0.3, "pulse_speed": 0.9},
	"PkGlowOrange": {"albedo": Color(1.0, 0.6, 0.25), "glows": true, "glow_color": Color(1.0, 0.5, 0.15),
		"strength_day": 1.4, "strength_night": 3.2, "pulse": 0.25},
	"PkGlowIce": {"albedo": Color(0.7, 0.95, 1.0), "glows": true, "glow_color": Color(0.55, 0.95, 1.0),
		"strength_day": 1.0, "strength_night": 3.0, "pulse": 0.25},
	"PkGlowViolet": {"albedo": Color(0.8, 0.55, 1.0), "glows": true, "glow_color": Color(0.7, 0.4, 1.0),
		"strength_day": 1.0, "strength_night": 3.0, "pulse": 0.35, "pulse_speed": 1.2},
	"AlGlowAmber": {"albedo": Color(1.0, 0.7, 0.3), "glows": true, "glow_color": Color(1.0, 0.55, 0.15),
		"strength_day": 1.2, "strength_night": 3.0, "pulse": 0.3},
	"AlGlowPink": {"albedo": Color(1.0, 0.55, 0.8), "glows": true, "glow_color": Color(1.0, 0.35, 0.7),
		"strength_day": 0.8, "strength_night": 2.5, "pulse": 0.4},
	"AlGlowTeal": {"albedo": Color(0.5, 1.0, 0.9), "glows": true, "glow_color": Color(0.3, 1.0, 0.9),
		"strength_day": 0.8, "strength_night": 2.5, "pulse": 0.3},
	# Etap 2 (peaks_models2.py): kryształy Doliny (kolor z wierzchołków), skała, różowe i złote świecenie.
	"PkCrystal": {"roughness": 0.15, "rim_strength": 0.6},
	"PkRock": {"roughness": 0.85, "rim_strength": 0.15},
	"PkGlowRose": {"albedo": Color(1.0, 0.7, 0.82), "glows": true, "glow_color": Color(1.0, 0.45, 0.65),
		"strength_day": 1.0, "strength_night": 3.0, "pulse": 0.35, "pulse_speed": 0.9},
	"PkGlowGold": {"albedo": Color(1.0, 0.85, 0.5), "glows": true, "glow_color": Color(1.0, 0.72, 0.3),
		"strength_day": 1.0, "strength_night": 3.0, "pulse": 0.3, "pulse_speed": 0.7},
	# Etap 3 (peaks_models3.py): metal Arki, jej znaki i okna (świecą też w dzień), woda jeziora, skafandry Mimika.
	"PkMetal": {"roughness": 0.35, "rim_strength": 0.4},
	"PkMetalDark": {"roughness": 0.5, "rim_strength": 0.2},
	"PkHull": {"roughness": 0.45, "rim_strength": 0.25},
	"PkGlowCyan": {"albedo": Color(0.4, 0.9, 1.0), "glows": true, "glow_color": Color(0.35, 0.95, 1.0),
		"strength_day": 1.6, "strength_night": 2.6, "pulse": 0.15, "pulse_speed": 1.1},
	"PkGlowDim": {"albedo": Color(0.2, 0.35, 0.4), "glows": true, "glow_color": Color(0.3, 0.8, 0.9),
		"strength_day": 0.15, "strength_night": 0.3, "pulse": 0.6, "pulse_speed": 0.5},
	"PkFrostShell": {"albedo": Color(0.8, 0.86, 0.93), "roughness": 0.75, "rim_strength": 0.6},
	"RimSnow": {"albedo": Color(0.7, 0.78, 0.9), "roughness": 0.7},
	"PkWater": {"albedo": Color(0.03, 0.08, 0.14), "roughness": 0.05, "rim_strength": 0.7},
	# Trawa i kamyki Doliny (siatki bez koloru wierzchołków: kolor z albedo).
	"PkCrystalRose": {"albedo": Color(0.98, 0.7, 0.8), "roughness": 0.2, "rim_strength": 0.6, "sway": 0.02, "size_ref": 0.4,
		"glows": true, "glow_color": Color(1.0, 0.45, 0.65), "strength_day": 0.05, "strength_night": 0.7, "pulse": 0.4},
	"PkCrystalGold": {"albedo": Color(1.0, 0.85, 0.55), "roughness": 0.2, "rim_strength": 0.6, "sway": 0.02, "size_ref": 0.4,
		"glows": true, "glow_color": Color(1.0, 0.7, 0.3), "strength_day": 0.05, "strength_night": 0.7, "pulse": 0.4, "pulse_speed": 0.8},
}
## Powierzchnie z shaderem lodu.
const ICE_MATERIALS := {
	"Ice": {"albedo": Color(0.62, 0.84, 0.97), "strength_night": 0.45},
	"Serac": {"albedo": Color(0.7, 0.88, 1.0), "roughness": 0.18, "strength_night": 0.3},
	"Chimeglass": {"albedo": Color(0.7, 0.92, 1.0), "deep_color": Color(0.2, 0.5, 0.75), "roughness": 0.04,
		"strength_day": 0.12, "strength_night": 0.9},
	"PkIce": {"albedo": Color(0.74, 0.9, 1.0), "roughness": 0.1, "strength_day": 0.1, "strength_night": 0.6},
	# Tunele w lodowcu (etap 3): lód przepuszcza światło, też w dzień.
	"TunnelIce": {"albedo": Color(0.72, 0.88, 1.0), "roughness": 0.12, "strength_day": 0.22, "strength_night": 0.3},
	"TunnelRim": {"albedo": Color(0.82, 0.94, 1.0), "roughness": 0.08, "strength_day": 0.1, "strength_night": 0.35},
	# Kopuła lodowej hali (etap 2): kolor z wierzchołków, nocą lekka błękitna poświata.
	"HallIce": {"albedo": Color(0.85, 0.95, 1.0), "roughness": 0.15, "strength_day": 0.15, "strength_night": 0.45},
}

## Powierzchnie przezroczyste (etap 3): okna w lodowcu, kielichy Thawborera, bańka latarni Mimika.
const CLEAR_MATERIALS := {
	"PkClearIce": {"albedo": Color(0.5, 0.78, 0.98), "alpha": 0.22, "edge_alpha": 0.45, "scratches": 0.3},
	"PkCup": {"albedo": Color(0.9, 0.96, 1.0), "alpha": 0.72, "edge_alpha": 0.4, "roughness": 0.25},
	"PlateIce": {"albedo": Color(0.45, 0.7, 0.95), "alpha": 0.66, "edge_alpha": 0.3, "scratches": 0.4, "drift": 0.85},
	"LakeWater": {"albedo": Color(0.05, 0.16, 0.28), "alpha": 0.62, "edge_alpha": 0.35, "roughness": 0.02},
	"PkLantern": {"albedo": Color(0.85, 0.9, 1.0), "alpha": 0.28, "edge_alpha": 0.5},
}

const MODEL_PATH := "res://art/models/peaks/%s.glb"

static var _materials: Dictionary = {}
static var _meshes: Dictionary = {}


## Siatka wariantu detalu z materiałami Szczytów (z pamięci podręcznej).
static func mesh(kind: String, variant := 0) -> Mesh:
	var key := "%s#%d" % [kind, variant]
	if not _meshes.has(key):
		_meshes[key] = FrostGen.frost_mesh(kind, variant, func(n: String, _k: String) -> Material: return material(n))
	return _meshes[key]


static func material(surface: String) -> ShaderMaterial:
	if _materials.has(surface):
		return _materials[surface]
	var m := ShaderMaterial.new()
	var params: Dictionary
	if ICE_MATERIALS.has(surface):
		m.shader = ICE
		params = ICE_MATERIALS[surface]
		m.set_shader_parameter("noise_tex", preload("res://art/materials/ground_noise.tres"))
	elif CLEAR_MATERIALS.has(surface):
		m.shader = CLEAR
		params = CLEAR_MATERIALS[surface]
		m.set_shader_parameter("noise_tex", preload("res://art/materials/ground_noise.tres"))
	else:
		m.shader = PROP
		params = MATERIALS.get(surface, {})
	for k in params:
		m.set_shader_parameter(k, params[k])
	_materials[surface] = m
	return m


## Model z art/models/peaks (stwór, przedmiot) z materiałami Szczytów.
static func instance(model: String) -> Node3D:
	var scene := load(MODEL_PATH % model) as PackedScene
	var node := scene.instantiate() as Node3D
	apply(node)
	return node


## Podmienia materiały modelu z Blendera (po nazwie) na materiały Szczytów.
static func apply(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			if src:
				mi.set_surface_override_material(i, material(src.resource_name.get_slice(".", 0)))
	for child in node.get_children():
		apply(child)


## Para: miękkie, rosnące kłęby unoszące się i blednące (źródła, ciepłe szczeliny w kotle, łuski Steamtuska).
static func steam(r: float, amount: int, size := 1.6, wind := Vector2.ZERO, rise := 0.65) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Steam"
	p.amount = amount
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.visibility_aabb = AABB(Vector3(-r - 4, -1, -r - 4), Vector3(r * 2 + 8, 14, r * 2 + 8))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = r
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = rise * 0.6
	pm.initial_velocity_max = rise * 1.4
	pm.gravity = Vector3(wind.x * 0.15, 0.12, wind.y * 0.15)
	pm.damping_min = 0.05
	pm.damping_max = 0.1
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.4))
	curve.add_point(Vector2(1.0, 1.6))
	var ct := CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.0))
	grad.add_point(0.15, Color(1, 1, 1, 0.38))
	grad.set_color(grad.get_point_count() - 1, Color(1, 1, 1, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(0.96, 0.97, 0.98)
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var g2 := Gradient.new()
	g2.set_color(0, Color(1, 1, 1, 1))
	g2.set_color(1, Color(1, 1, 1, 0))
	tex.gradient = g2
	mat.albedo_texture = tex
	mat.disable_receive_shadows = true
	quad.material = mat
	p.draw_pass_1 = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p
