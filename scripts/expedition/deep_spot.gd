class_name DeepSpot
extends Node3D
## Miejsce do wydobycia w Głębinach (Bagna Mgieł, etap 1, krok 4). Stoisz w nim po pierś w wodzie i przytrzymujesz
## E (ExpeditionInteraction._update_dig): farmer sięga pod wodę, po `dig_time` s jest nagroda.
##   "iron":  tęczowy kożuch na tafli (marsh_film.gdshader) = pod spodem Bog Iron (1-2 bryłki do plecaka);
##            po wybraniu kożuch blednie i znika.
##   "crate": zatopiona skrzynia (wystaje róg, bąble, złota poświata pod wodą); otwarta wypuszcza relikt
##            (artefakt na wodzie) - jedna na mapę.

signal dug(spot: DeepSpot)

const FILM_SHADER := preload("res://art/materials/marsh_film.gdshader")

var kind := "iron"
var radius := 2.6
var dig_time := 2.0
var amount := 1
var used := false
## Postęp wydobycia (0..dig_time); opada, gdy puścisz E.
var progress := 0.0

var _film: MeshInstance3D
var _film_mat: ShaderMaterial
var _crate: Node3D
var _bubbles: CPUParticles3D
var _light: OmniLight3D
var _t := 0.0
static var _noise_tex: NoiseTexture2D


func _ready() -> void:
	add_to_group("deep_spot")
	if kind == "iron":
		_build_film()
	else:
		_build_crate()


func contains(p: Vector3) -> bool:
	return not used and Vector2(p.x - global_position.x, p.z - global_position.z).length() < radius


func label() -> String:
	return "Bog Iron" if kind == "iron" else "Sunken crate"


## Krok wydobycia (przytrzymane E). Zwraca true, gdy skończone (nagrodę daje wywołujący: plecak / relikt).
func dig(delta: float) -> bool:
	if used:
		return false
	progress += delta
	_t += delta
	if _bubbles:
		_bubbles.emitting = true
	if fmod(_t, 0.5) < delta:
		Sfx.play(&"water", global_position)
	if progress >= dig_time:
		used = true
		progress = dig_time
		_finish()
		dug.emit(self)
		return true
	return false


func relax(delta: float) -> void:
	progress = maxf(0.0, progress - delta * 2.0)
	if _bubbles and kind == "iron":
		_bubbles.emitting = false


func set_night(night: float) -> void:
	if _film_mat:
		_film_mat.set_shader_parameter("night", night)


func _finish() -> void:
	Effects.burst(get_parent(), global_position + Vector3(0, 0.3, 0), Color(0.75, 0.4, 0.15) if kind == "iron" else Color(1.0, 0.8, 0.3), 24)
	if kind == "iron" and _film_mat:
		var tween := create_tween()
		tween.tween_method(func(v: float) -> void: _film_mat.set_shader_parameter("strength", v), 1.0, 0.0, 1.5)
		tween.tween_callback(func() -> void: _film.visible = false)
	if _bubbles:
		_bubbles.emitting = false
	if _light:
		create_tween().tween_property(_light, "light_energy", 0.0, 1.0)
	if _crate:
		var tween := create_tween()
		tween.tween_property(_crate, "rotation:x", _crate.rotation.x - 0.4, 0.4).set_trans(Tween.TRANS_BACK)
		tween.tween_property(_crate, "position:y", -1.2, 1.2)


func _build_film() -> void:
	if _noise_tex == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = 0.02
		noise.fractal_octaves = 3
		_noise_tex = NoiseTexture2D.new()
		_noise_tex.width = 256
		_noise_tex.height = 256
		_noise_tex.seamless = true
		_noise_tex.noise = noise
	var plane := PlaneMesh.new()
	plane.size = Vector2(radius * 2.2, radius * 2.2)
	_film = MeshInstance3D.new()
	_film.mesh = plane
	_film_mat = ShaderMaterial.new()
	_film_mat.shader = FILM_SHADER
	_film_mat.set_shader_parameter("noise_tex", _noise_tex)
	_film_mat.set_shader_parameter("seed", randf() * 10.0)
	_film.material_override = _film_mat
	_film.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_film.position.y = 0.02
	_film.rotation.y = randf() * TAU
	add_child(_film)
	_add_bubbles(radius * 0.5, false)


func _build_crate() -> void:
	# Róg metalowej skrzyni wystaje skośnie nad wodę; reszta pod taflą.
	_crate = Node3D.new()
	_crate.position = Vector3(0, -0.35, 0)
	_crate.rotation = Vector3(0.45, randf() * TAU, 0.3)
	add_child(_crate)
	var box := BoxMesh.new()
	box.size = Vector3(1.4, 1.0, 0.9)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.32, 0.3, 0.27)
	metal.metallic = 0.7
	metal.roughness = 0.55
	var body := MeshInstance3D.new()
	body.mesh = box
	body.material_override = metal
	_crate.add_child(body)
	var rust := StandardMaterial3D.new()
	rust.albedo_color = Color(0.45, 0.22, 0.08)
	rust.roughness = 0.9
	for k in 2:  # okucia
		var band := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.12, 1.04, 0.94)
		band.mesh = bm
		band.material_override = rust
		band.position.x = -0.45 + k * 0.9
		_crate.add_child(band)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.8, 0.3)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.75, 0.25)
	glow.emission_energy_multiplier = 2.0
	var lock := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.2, 0.25, 0.08)
	lock.mesh = lm
	lock.material_override = glow
	lock.position = Vector3(0, 0.15, 0.48)
	_crate.add_child(lock)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.75, 0.3)
	_light.light_energy = 1.2
	_light.omni_range = 5.0
	_light.position = Vector3(0, -0.2, 0)
	add_child(_light)
	_add_bubbles(0.6, true)


func _add_bubbles(spread: float, always: bool) -> void:
	_bubbles = CPUParticles3D.new()
	_bubbles.amount = 10 if always else 16
	_bubbles.lifetime = 1.4
	_bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_bubbles.emission_sphere_radius = spread
	_bubbles.direction = Vector3.UP
	_bubbles.spread = 15.0
	_bubbles.gravity = Vector3.ZERO
	_bubbles.initial_velocity_min = 0.1
	_bubbles.initial_velocity_max = 0.3
	_bubbles.scale_amount_min = 0.5
	_bubbles.scale_amount_max = 1.2
	var mesh := SphereMesh.new()
	mesh.radius = 0.05
	mesh.height = 0.08
	mesh.radial_segments = 6
	mesh.rings = 3
	_bubbles.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.6, 0.65, 0.55)
	mat.roughness = 0.05
	mat.metallic_specular = 1.0
	_bubbles.material_override = mat
	_bubbles.position.y = 0.0
	_bubbles.emitting = always
	add_child(_bubbles)
