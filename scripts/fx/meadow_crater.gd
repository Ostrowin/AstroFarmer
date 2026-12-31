class_name MeadowCrater
extends StaticBody3D
## Krater po meteorycie na łące: szklisty wał z jednym wejściem, świecąca fioletowa trawa i urwana ręka robota ze światłem w dłoni.
## Pierwszy ślad robotów w świecie gry. Stawia go MeadowLook; siatki: tools/meadow_models/crater.gd.

const PARTS := "res://art/models/nature/meadow_crater.scn"
const ROCK := [["0c0620", "3c2c68"], ["160c34", "54408c"], ["5c2c90", "ffa0ee"]]
const HAND := [["3c5f6c", "a8cbb8"], ["1c1838", "4a4468"], ["241a38", "5c4c60"], ["a04438", "f08a4c"], ["60e0d8", "a8fff0"]]
const TIP: Array[Color] = [Color("a45cf0"), Color("d868e8")]
const ROOT: Array[Color] = [Color("3c1880"), Color("581c88")]
## Tyle metrów od środka nie rośnie miodowa trawa.
const RADIUS := 17.0
const FAR := 126.0
## Nocna poświata na grzbiecie wału, żeby było go widać w ciemności.
const EDGE := 6.0

var _lights: Array[OmniLight3D] = []
var _grass: Array[ShaderMaterial] = []


## `entry`: kierunek wejścia (XZ), od strony lądowiska.
func build(at: Vector3, entry: Vector2) -> void:
	name = "Crater"
	collision_mask = 0
	add_to_group("obstacle")
	position = at
	rotation.y = atan2(entry.x, entry.y)
	var library := (load(PARTS) as PackedScene).instantiate()
	for label: String in ["rock", "hand"]:
		for lod in 2:
			var mi := MeshInstance3D.new()
			mi.mesh = (library.get_node("%s_%d" % [label, lod]) as MeshInstance3D).mesh
			var m := LandFlora.material("crater", ROCK if label == "rock" else HAND)
			m.shader = MeadowLook.RIBBON
			m.set_shader_parameter("edge_night", EDGE if label == "rock" else 0.0)
			mi.material_override = m
			mi.visibility_range_begin = 46.0 * lod
			mi.visibility_range_end = FAR if lod else 46.0
			if lod:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			# Wał, płyty i ręka mają kolizję z lżejszej siatki.
			if lod:
				var shape := CollisionShape3D.new()
				shape.shape = mi.mesh.create_trimesh_shape()
				(shape.shape as ConcavePolygonShape3D).backface_collision = true
				add_child(shape)
	library.free()
	_plant()
	_light(Vector3(0.4, 3.6, 1.8), Color("80f0e0"), 8.0)
	_light(Vector3(0, 1.4, 4.0), Color("c060ff"), 12.0)
	_motes()


func _process(_delta: float) -> void:
	var night := GameState.night_amount(GameState.time_of_day)
	for lamp in _lights:
		lamp.visible = night > 0.05
		lamp.light_energy = night * 1.2


## Zmutowana trawa: gęste kępy w środku, kilka nasion przeskoczyło przez wał przy wejściu.
func _plant() -> void:
	var shape := preload("res://scripts/fx/meadow_crater_shape.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var patches := FastNoiseLite.new()
	patches.seed = 33
	patches.frequency = 0.13
	var list := []
	for i in 3600:
		var p := Vector2(rng.randf_range(-18, 18), rng.randf_range(-18, 18))
		var turn := rng.randf() * TAU
		var size := rng.randf_range(0.8, 1.35)
		var shade := rng.randf_range(0.85, 1.12)
		var a := p.angle()
		var d := p.length() / shape.edge(a)
		var thick := patches.get_noise_2dv(p)
		var inside := d > 3.6 and d < 10.6 and thick > -0.12
		var thrown := d > 14.0 and d < 17.5 and shape.opening(a) > 0.5 and thick > 0.0
		if inside or thrown:
			list.append([Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(p.x, shape.height(p.x, p.y) + 0.05, p.y)), 0 if thick > 0.12 else 1, shade])
	var mats: Array[ShaderMaterial] = []
	for paint: float in [0.45, 0.0]:
		var m := LandGrass.material(null, 200.0, paint)
		m.set_shader_parameter("night_tips", 1.1)
		m.set_shader_parameter("night_tips_color", Color("a878ff"))
		mats.append(m)
	LandGrass.place(self, Vector3.ZERO, 0.0, LandGrass.multimeshes(list, TIP, ROOT), mats, 30.0, 60.0)


func _light(at: Vector3, color: Color, reach: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.omni_range = reach
	lamp.light_specular = 0.0
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 50.0
	lamp.distance_fade_length = 15.0
	lamp.visible = false
	add_child(lamp)
	_lights.append(lamp)


## Kilkadziesiąt miękkich pyłków, które wolno wznoszą się z dna.
func _motes() -> void:
	var dot := GradientTexture2D.new()
	dot.width = 32
	dot.height = 32
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	dot.gradient = Gradient.new()
	dot.gradient.set_color(0, Color.WHITE)
	dot.gradient.set_color(1, Color(1, 1, 1, 0))
	var skin := StandardMaterial3D.new()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	skin.albedo_texture = dot
	skin.albedo_color = Color("ff9cf0")
	var quad := QuadMesh.new()
	quad.size = Vector2(0.2, 0.2)
	quad.material = skin
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(9, 0.6, 9)
	process.gravity = Vector3(0, 0.12, 0)
	process.initial_velocity_min = 0.1
	process.initial_velocity_max = 0.35
	process.direction = Vector3.UP
	process.scale_min = 0.4
	process.scale_max = 1.0
	var motes := GPUParticles3D.new()
	motes.amount = 50
	motes.lifetime = 9.0
	motes.preprocess = 9.0
	motes.process_material = process
	motes.draw_pass_1 = quad
	motes.position.y = 0.8
	motes.visibility_range_end = 60.0
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)
