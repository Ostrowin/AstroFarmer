class_name MarshLights
extends Node3D
## Światła Bagien Mgieł: ogniki (bursztynowe kule nad płycizną, nocą rzucają światło na mgłę i wodę)
## i świetliki wokół gracza (tylko po zmroku). Siła rośnie z nocą (GameState.night_amount).

@export var terrain_path: NodePath
@export var wisp_count := 18

var wisps: Array[Node3D] = []
var fireflies: GPUParticles3D
var _lights: Array[OmniLight3D] = []
var _bases: Array[Vector3] = []
var _wisp_mat: StandardMaterial3D
var _fly_mat: StandardMaterial3D
var _terrain: MarshTerrain
var _follow: Node3D


func _ready() -> void:
	_terrain = get_node(terrain_path) as MarshTerrain
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(_terrain.level_seed, "lights")
	_wisp_mat = StandardMaterial3D.new()
	_wisp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_wisp_mat.albedo_color = Color(1.0, 0.7, 0.3)
	_wisp_mat.emission_enabled = true
	_wisp_mat.emission = Color(1.0, 0.62, 0.22)
	_wisp_mat.emission_energy_multiplier = 3.0
	var sphere := SphereMesh.new()
	sphere.radius = 0.08
	sphere.height = 0.16
	sphere.radial_segments = 12
	sphere.rings = 6
	for i in wisp_count:
		var p := _terrain.random_spot(rng, -0.6, 0.2, 12.0, false)
		if p == Vector3.INF:
			continue
		var base := Vector3(p.x, rng.randf_range(0.9, 2.2), p.z)
		var wisp := MeshInstance3D.new()
		wisp.name = "Wisp%d" % i
		wisp.mesh = sphere
		wisp.material_override = _wisp_mat
		wisp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wisp.position = base
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.62, 0.25)
		light.omni_range = 7.0
		light.light_energy = 0.0
		light.light_volumetric_fog_energy = 1.2
		light.visible = false
		wisp.add_child(light)
		add_child(wisp)
		wisps.append(wisp)
		_lights.append(light)
		_bases.append(base)
	_build_fireflies()


## Kolory stylu bagna (MarshMood).
func set_colors(wisp: Color, fly: Color) -> void:
	_wisp_mat.albedo_color = wisp.lerp(Color.WHITE, 0.35)
	_wisp_mat.emission = wisp
	for l in _lights:
		l.light_color = wisp
	_fly_mat.albedo_color = fly
	_fly_mat.emission = fly


## Świetliki krążą wokół tego węzła (gracza).
func follow(node: Node3D) -> void:
	_follow = node


func _build_fireflies() -> void:
	fireflies = GPUParticles3D.new()
	fireflies.name = "Fireflies"
	fireflies.amount = 160
	fireflies.lifetime = 6.0
	fireflies.preprocess = 6.0
	fireflies.visibility_aabb = AABB(Vector3(-30, -4, -30), Vector3(60, 10, 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(26, 1.4, 26)
	pm.gravity = Vector3.ZERO
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.3
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 3.0
	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 0.0))
	fade.add_point(Vector2(0.2, 1.0))
	fade.add_point(Vector2(0.8, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	var fade_tex := CurveTexture.new()
	fade_tex.curve = fade
	pm.scale_curve = fade_tex
	fireflies.process_material = pm
	var quad := SphereMesh.new()
	quad.radius = 0.025
	quad.height = 0.05
	quad.radial_segments = 6
	quad.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.8, 1.0, 0.45)
	m.emission_enabled = true
	m.emission = Color(0.75, 1.0, 0.45)
	m.emission_energy_multiplier = 4.0
	quad.material = m
	_fly_mat = m
	fireflies.draw_pass_1 = quad
	fireflies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fireflies.position = Vector3(0, 1.2, 0)
	add_child(fireflies)


func _process(_delta: float) -> void:
	var night := GameState.night_amount(GameState.time_of_day)
	var t := Time.get_ticks_msec() / 1000.0
	for i in wisps.size():
		var b := _bases[i]
		wisps[i].position = b + Vector3(sin(t * 0.4 + i) * 0.6, sin(t * 0.9 + i * 1.7) * 0.25, cos(t * 0.33 + i * 0.7) * 0.6)
		_lights[i].light_energy = night * 1.6
		# Światło z zerową mocą i tak kosztuje (klastry, mgła), więc w dzień jest wyłączone.
		_lights[i].visible = night > 0.05
	_wisp_mat.emission_energy_multiplier = lerpf(0.6, 3.5, night)
	fireflies.amount_ratio = clampf(night * 1.2 - 0.1, 0.0, 1.0)
	fireflies.emitting = night > 0.1
	if _follow:
		fireflies.global_position = _follow.global_position + Vector3(0, 1.2, 0)
