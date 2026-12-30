class_name FarmNight
extends Node3D
## Noc farmy z arkusza farm_look_13b_night.jpg: świecące wielkie plamy trawy, spody koron i brzeg jeziora,
## a w powietrzu małe złote świetliki i morski pył w grupach nisko nad ziemią (zamiast kwadratowych światełek).
## Tworzy ją FarmLook, więc działa na farmie i w menu głównym.

const TIPS_FLORA := 0.55
const TIPS_GRASS := 1.25
const TIPS_GROUND := 0.1
const SHORE := 0.32
const JELLY := 2.6  # spód drzewa-meduzy: ile razy jaśniej
const GOLD := Color(1.0, 0.72, 0.28)
const TEAL := Color(0.35, 1.0, 0.85)
## Środki grup świetlików: nad uprawami, trawą i plażą.
const SWARMS := [Vector2(3.5, -6.5), Vector2(6.5, -3.0), Vector2(1.5, -10.0), Vector2(-3.4, -8.5), Vector2(11.5, 1.5), Vector2(-13.0, -4.0), Vector2(12.0, -9.0), Vector2(-6.0, 5.0),
	Vector2(-14.0, 62.0), Vector2(17.0, 63.0), Vector2(-3.0, 66.0), Vector2(8.0, 65.0), Vector2(-24.0, 60.0), Vector2(-5.0, 14.5)]

var _motes: Array[GPUParticles3D] = []


func setup(valley: Node3D, grass: Array[ShaderMaterial], ground: ShaderMaterial, water: ShaderMaterial) -> void:
	for node in valley.find_children("*", "GeometryInstance3D", true, false):
		var m := (node as GeometryInstance3D).material_override as ShaderMaterial
		if m == null or m.shader != LandFlora.SHADER:
			continue
		if not m.get_shader_parameter("lite"):
			m.set_shader_parameter("night_tips", TIPS_FLORA)
		var breathe: Variant = m.get_shader_parameter("breathe")
		if breathe is Vector2 and (breathe as Vector2).y > 0.0:
			m.set_shader_parameter("night_boost", JELLY)
	for m in grass:
		m.set_shader_parameter("night_tips", TIPS_GRASS)
	ground.set_shader_parameter("night_tips", TIPS_GROUND)
	water.set_shader_parameter("night_shore", SHORE)
	var gold := _look(GOLD, 0.13)
	var teal := _look(TEAL, 0.07)
	for at: Vector2 in SWARMS:
		_add_motes(gold, 11, Vector3(2.4, 0.55, 2.4), Vector3(at.x, 0.9, at.y))
		_add_motes(teal, 14, Vector3(3.6, 0.7, 3.6), Vector3(at.x, 0.8, at.y))


func _process(_delta: float) -> void:
	var dark := GameState.night_amount(GameState.time_of_day) > 0.2
	for p in _motes:
		p.visible = dark


func _add_motes(mesh: QuadMesh, amount: int, box: Vector3, at: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.visibility_aabb = AABB(Vector3(-6, -2, -6), Vector3(12, 5, 12))
	p.process_material = _drift(box)
	p.draw_pass_1 = mesh
	p.position = at
	add_child(p)
	_motes.append(p)


## Powolny lot w kółko i dwa mrugnięcia w ciągu życia.
static func _drift(box: Vector3) -> ParticleProcessMaterial:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box
	pm.gravity = Vector3(0, 0.03, 0)
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.22
	pm.direction = Vector3(1, 0.3, 0.5)
	pm.spread = 180.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.3
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.5, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0.35), Color.WHITE, Color(1, 1, 1, 0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	pm.color_ramp = ramp
	return pm


## Okrągłe światełko: ostry środek i miękka poświata; tuż przed kamerą znika.
static func _look(color: Color, size: float) -> QuadMesh:
	var soft := Gradient.new()
	soft.offsets = PackedFloat32Array([0.0, 0.26, 0.36, 1.0])
	soft.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0.22), Color(1, 1, 1, 0)])
	var disc := GradientTexture2D.new()
	disc.gradient = soft
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 5.0
	m.distance_fade_max_distance = 8.0
	m.albedo_color = Color(color.r * 1.6, color.g * 1.6, color.b * 1.6)
	m.albedo_texture = disc
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = m
	return quad
