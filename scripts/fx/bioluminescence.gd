class_name Bioluminescence
extends Node3D
## Nocne świecenie poziomu: kępy trawy ze świecącymi czubkami, plamy mchu,
## świetliki i zarodniki w powietrzu, drzewa-grzyby świecące od spodu
## i świecące ślady stóp gracza. W dzień wszystko gaśnie (trawa jest zwykła).
## Układ wynika z ziarna poziomu (Seeds) i `layout_seed`, więc ten sam świat = ta sama mapa.

const GRASS_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 base_color : source_color = vec3(0.06, 0.2, 0.15);
uniform vec3 day_base : source_color = vec3(0.22, 0.45, 0.32);
uniform vec3 day_tip : source_color = vec3(0.45, 0.72, 0.5);
uniform vec3 tip_color : source_color = vec3(0.2, 1.0, 0.75);
uniform float glow = 2.0;
#include "res://art/materials/common.gdshaderinc"
varying float h;
varying float touch;
void vertex() {
	h = UV.y;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += sin(TIME * 1.3 + world.x * 0.7 + world.z * 0.5) * 0.08 * h * h * wind_strength;
	VERTEX.z += cos(TIME * 1.1 + world.z * 0.6) * 0.06 * h * h * wind_strength;
	// Gracz rozgarnia źdźbła; w miejscach kroków leżą przygniecione i w ok. 10 s się podnoszą (TrailMap).
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 push = player_push(root, 1.0);
	float lying = smoothstep(0.15, 0.6, trail_soft(root.xz));
	touch = max(length(push), lying);
	if (touch > 0.002) {
		float a = hash(root.xz) * 6.2832;
		vec3 lie = normalize(push + vec3(cos(a), 0.0, sin(a)) * 0.4 * lying + vec3(0.0001, 0.0, 0.0));
		float up = max(world.y - root.y, 0.0);
		vec3 off = (lie * 0.75 - vec3(0.0, 0.6, 0.0)) * touch * up * h;
		VERTEX += inverse(mat3(MODEL_MATRIX)) * off;
	}
}
void fragment() {
	// Źdźbła oświetlone jak ziemia (normalna w górę z obu stron), inaczej tył źdźbła jest czarny.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = mix(mix(day_base, base_color, night), mix(day_tip, tip_color * 0.4, night), h);
	float tip = smoothstep(0.55, 1.0, h);
	// Nocą dotknięte źdźbła rozbłyskują na całej długości i gasną razem ze śladem.
	EMISSION = tip_color * glow * night * (tip * (0.7 + 0.3 * sin(TIME * 2.0 + h * 6.0)) + touch * (0.3 + 0.9 * h));
}
"""

const MOSS_SHADER := """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;
uniform vec3 color : source_color = vec3(0.15, 0.9, 1.0);
uniform float strength = 0.9;
uniform float seed = 0.0;
#include "res://art/materials/common.gdshaderinc"
void vertex() {
	VERTEX *= step(0.001, night);  // w dzień łata znika (zero pikseli)
}
void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float r = length(c);
	vec2 q = UV + vec2(seed);
	float n = noise(q * 9.0 + TIME * 0.05) * 0.6 + noise(q * 23.0) * 0.4;
	float a = smoothstep(1.0, 0.2, r + (n - 0.5) * 0.6) * smoothstep(0.35, 0.65, n);
	ALBEDO = color * a * strength * night * (0.8 + 0.2 * sin(TIME * 0.9 + n * 6.0));
	// Mgła tylko gasi poświatę: przy blend_add jej kolor dodawałby się na całym kwadracie.
	FOG = vec4(0.0, 0.0, 0.0, 1.0 - exp(-length(VERTEX) * 0.02));
}
"""

const STEP_SHADER := """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;
uniform vec3 color : source_color = vec3(0.3, 1.0, 0.8);
uniform float fade = 1.0;
void fragment() {
	vec2 c = (UV * 2.0 - 1.0) * vec2(1.6, 1.0);
	float a = smoothstep(1.0, 0.3, length(c));
	ALBEDO = color * a * fade * 1.6;
	FOG = vec4(0.0);  // jak w plamach mchu: bez koloru mgły na całym kwadracie
}
"""

const MOSS_COLORS := [Color(0.15, 0.9, 1.0), Color(0.4, 1.0, 0.55), Color(0.65, 0.4, 1.0)]
const STEP_SPACING := 0.55
const STEP_SECONDS := 4.0
const STEP_POOL := 48
const MUSHROOM_LIGHT := 2.5

@export var layout_seed := 5
## Prostokąt (środek w 0,0): połowa szerokości X i Z.
@export var half_extents := Vector2(42, 42)
@export var grass_clumps := 260
@export var blades := 9000
@export var moss_patches := 22
@export var fireflies := 260
@export var spores := 400
## Bez trawy i mchu w tym promieniu od środka (farma w bazie).
@export var inner_radius := 0.0
## Strefy bez trawy i mchu: Vector3(x, z, promień).
@export var keep_clear: Array[Vector3] = []
## Trawa rysowana tylko do tej odległości od kamery (0 = cała mapa); dzielona na kawałki.
@export var grass_distance := 0.0
## Świetliki i zarodniki unoszą się w kwadracie wokół gracza zamiast nad całą mapą
## (duże mapy: ta sama gęstość przy małej liczbie cząsteczek). 0 = nad całą mapą.
@export var particles_around_player := 0.0
## Światła pod grzybami gasną dalej niż ta odległość (0 = zawsze).
@export var light_distance := 0.0

const GRASS_CHUNK := 32.0

var night := 0.0
var _ground_hidden := false
var _air_hidden := false
var _particles: Array[GPUParticles3D] = []
var _square: Array[Mesh] = []
var _round: Array[Mesh] = []
var _mushroom_lights: Array[OmniLight3D] = []
var _mushroom_mats: Array[StandardMaterial3D] = []
var _steps: Array[MeshInstance3D] = []
var _step_age: Array[float] = []
var _next_step := 0
var _last_step := Vector3.INF
var _blockers: Array[Vector3] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = Seeds.derive(Seeds.level(), String(name), layout_seed)
	_collect_blockers()
	_build_grass()
	_build_moss()
	var area := half_extents if particles_around_player <= 0.0 else Vector2.ONE * particles_around_player
	_particles.append(_make_particles(Color(0.85, 1.0, 0.35), fireflies, Vector3(area.x, 2.0, area.y), 1.2, 0.06, 6.0, Vector3.ZERO))
	_particles.append(_make_particles(Color(0.4, 0.75, 1.0), spores, Vector3(area.x, 0.5, area.y), 0.4, 0.04, 10.0, Vector3(0, 0.25, 0)))
	_light_mushrooms()
	_build_step_pool()
	_apply(GameState.night_amount(GameState.time_of_day))


func _process(delta: float) -> void:
	var n := GameState.night_amount(GameState.time_of_day)
	if absf(n - night) > 0.001:
		_apply(n)
	_update_steps(delta)
	if particles_around_player > 0.0 and night > 0.05:
		var target := _follow_target()
		if target:
			for p in _particles:
				p.global_position = Vector3(target.global_position.x, global_position.y, target.global_position.z)


## Kamera (albo gracz), wokół której unoszą się świetliki.
## Ile źdźbeł trawy ma poziom (wszystkie kawałki razem).
func blade_count() -> int:
	var total := 0
	for child in get_children():
		if child is MultiMeshInstance3D and child.name.begins_with("Grass"):
			total += (child as MultiMeshInstance3D).multimesh.instance_count
	return total


func _follow_target() -> Node3D:
	var camera := get_viewport().get_camera_3d()
	if camera:
		return camera
	return get_tree().get_first_node_in_group("player") as Node3D


## Nowy wygląd farmy (FarmLook) ma własną trawę, a ślady stóp maluje na ziemi: tu zostają świetliki i światła grzybów.
func set_ground_hidden(on: bool) -> void:
	_ground_hidden = on
	for child in get_children():
		if child is MultiMeshInstance3D or child.name.begins_with("Moss"):
			(child as GeometryInstance3D).visible = not on
	if on:
		for step in _steps:
			step.visible = false


## Bez świetlików i zarodników: nowa noc farmy ma własne (FarmNight).
func set_air_hidden(on: bool) -> void:
	_air_hidden = on
	_apply(night)


## Nowy wygląd łąki: okrągłe światełka, które znikają tuż przed kamerą (stare to kwadraty,
## a chmura jest wokół kamery, więc bliskie wyglądały jak płaskie płytki na ekranie).
func set_air_round(on: bool) -> void:
	if _round.is_empty():
		for p in _particles:
			_square.append(p.draw_pass_1)
			_round.append(_round_mote(p.draw_pass_1 as QuadMesh))
	for i in _particles.size():
		_particles[i].draw_pass_1 = _round[i] if on else _square[i]


## Ten sam kolor i ta sama powierzchnia co kwadrat, więc z daleka noc świeci tak samo.
static func _round_mote(square: QuadMesh) -> QuadMesh:
	var edge := Gradient.new()
	edge.offsets = PackedFloat32Array([0.0, 0.86, 1.0])
	edge.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	var disc := GradientTexture2D.new()
	disc.gradient = edge
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(1.0, 0.5)
	var m := square.material.duplicate() as StandardMaterial3D
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = disc
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 2.5
	m.distance_fade_max_distance = 5.0
	var quad := QuadMesh.new()
	quad.size = square.size * 1.21
	quad.material = m
	return quad


## Noc w shaderach trawy i mchu przychodzi z parametru globalnego (ShaderGlobals); tu cząsteczki i światła.
func _apply(n: float) -> void:
	night = n
	for p in _particles:
		p.emitting = n > 0.3
		p.visible = n > 0.05 and not _air_hidden
	for light in _mushroom_lights:
		light.light_energy = MUSHROOM_LIGHT * n
		light.visible = n > 0.05
	for m in _mushroom_mats:
		m.emission_energy_multiplier = 2.0 * n


# --- Trawa ------------------------------------------------------------------

func _build_grass() -> void:
	var blade := _blade_mesh()
	var grass_mat := ShaderMaterial.new()
	grass_mat.shader = _shader(GRASS_SHADER)
	blade.surface_set_material(0, grass_mat)
	var clumps: Array[Vector3] = []
	var attempts := 0
	while clumps.size() < grass_clumps and attempts < grass_clumps * 20:
		attempts += 1
		var p := Vector3(_rng.randf_range(-half_extents.x, half_extents.x), 0, _rng.randf_range(-half_extents.y, half_extents.y))
		if _free(p):
			clumps.append(p)
	if clumps.is_empty():
		return
	# Źdźbła pogrupowane w kawałki mapy: każdy kawałek to osobny MultiMesh, więc
	# silnik pomija te poza kamerą albo dalej niż grass_distance.
	var chunks := {}
	for i in blades:
		var c: Vector3 = clumps[i % clumps.size()]
		var p := c + Vector3(_rng.randf_range(-0.9, 0.9), 0, _rng.randf_range(-0.9, 0.9))
		var s := _rng.randf_range(0.6, 1.4)
		var t := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.8, 1.6), s)), p)
		var key := Vector2i(floori(p.x / GRASS_CHUNK), floori(p.z / GRASS_CHUNK)) if grass_distance > 0.0 else Vector2i.ZERO
		if not chunks.has(key):
			chunks[key] = []
		(chunks[key] as Array).append(t)
	for key: Vector2i in chunks:
		var list: Array = chunks[key]
		var origin := Vector3((key.x + 0.5) * GRASS_CHUNK, 0, (key.y + 0.5) * GRASS_CHUNK) if grass_distance > 0.0 else Vector3.ZERO
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = blade
		mm.instance_count = list.size()
		for i in list.size():
			var t: Transform3D = list[i]
			t.origin -= origin
			mm.set_instance_transform(i, t)
		var grass := MultiMeshInstance3D.new()
		grass.name = "Grass_%d_%d" % [key.x, key.y]
		grass.multimesh = mm
		grass.position = origin
		grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if grass_distance > 0.0:
			grass.visibility_range_end = grass_distance
		add_child(grass)


func _blade_mesh() -> ArrayMesh:
	# Trzy źdźbła w kępce: wąskie trójkąty, UV.y = wysokość (0 dół, 1 czubek).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var a := k * TAU / 3.0
		var off := Vector3(cos(a), 0, sin(a)) * 0.05
		var side := Vector3(-sin(a), 0, cos(a)) * 0.025
		var top := off * 2.5 + Vector3(0, 0.45 + 0.1 * k, 0)
		for v in [[off - side, 0.0], [off + side, 0.0], [top, 1.0]]:
			st.set_uv(Vector2(0, v[1]))
			st.set_normal(Vector3.UP)
			st.add_vertex(v[0])
	return st.commit()


# --- Mech -------------------------------------------------------------------

func _build_moss() -> void:
	var shader := _shader(MOSS_SHADER)
	var placed := 0
	var attempts := 0
	while placed < moss_patches and attempts < moss_patches * 30:
		attempts += 1
		var p := Vector3(_rng.randf_range(-half_extents.x, half_extents.x), 0.03, _rng.randf_range(-half_extents.y, half_extents.y))
		if not _free(p):
			continue
		var quad := PlaneMesh.new()
		var size := _rng.randf_range(2.5, 6.0)
		quad.size = Vector2(size, size)
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("color", MOSS_COLORS[placed % MOSS_COLORS.size()])
		mat.set_shader_parameter("seed", _rng.randf() * 50.0)
		var moss := MeshInstance3D.new()
		moss.name = "Moss%d" % placed
		moss.mesh = quad
		moss.material_override = mat
		moss.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		moss.position = p
		moss.rotation.y = _rng.randf() * TAU
		add_child(moss)
		placed += 1


# --- Świetliki i zarodniki --------------------------------------------------

func _make_particles(color: Color, amount: int, box: Vector3, speed: float, size: float, lifetime: float, gravity: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = maxi(amount, 1)
	p.lifetime = lifetime
	p.preprocess = lifetime
	p.visibility_aabb = AABB(Vector3(-box.x, -box.y - 1.0, -box.z) * 1.2, Vector3(box.x, box.y + 4.0, box.z) * 2.4)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = speed * 0.3
	pm.initial_velocity_max = speed
	pm.gravity = gravity
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.5
	pm.turbulence_noise_scale = 3.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0))
	curve.add_point(Vector2(0.2, 1))
	curve.add_point(Vector2(0.8, 1))
	curve.add_point(Vector2(1, 0))
	var tex := CurveTexture.new()
	tex.curve = curve
	pm.scale_curve = tex
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 4.0
	quad.material = m
	p.draw_pass_1 = quad
	p.position.y = box.y + 0.3
	add_child(p)
	return p


# --- Grzyby -----------------------------------------------------------------

func _light_mushrooms() -> void:
	var level := get_parent()
	if level == null:
		return
	for node in level.find_children("Mushroom*", "StaticBody3D", true, false):
		var light := OmniLight3D.new()
		light.name = "UnderGlow"
		light.light_color = Color(0.25, 0.6, 1.0)
		light.omni_range = 6.0
		light.position = Vector3(0, 2.8, 0)
		var generated := node is GenProp
		if generated:
			# grzyb z generatora: światło pod kapeluszem, blaszki świecą same (bez płaskiego dysku)
			light.position = Vector3(0, (node as GenProp).height() * 0.7, 0)
		if light_distance > 0.0:
			light.distance_fade_enabled = true
			light.distance_fade_begin = light_distance
			light.distance_fade_length = light_distance * 0.25
		node.add_child(light)
		_mushroom_lights.append(light)
		if generated:
			continue
		var disc := CylinderMesh.new()
		disc.top_radius = 1.7
		disc.bottom_radius = 1.7
		disc.height = 0.02
		disc.radial_segments = 24
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.2, 0.5, 1.0)
		mat.emission_enabled = true
		mat.emission = Color(0.25, 0.6, 1.0)
		_mushroom_mats.append(mat)
		var under := MeshInstance3D.new()
		under.name = "UnderGills"
		under.mesh = disc
		under.material_override = mat
		under.set_meta("no_outline", true)
		under.position = Vector3(0, 3.12, 0)
		node.add_child(under)


# --- Ślady stóp -------------------------------------------------------------

func _build_step_pool() -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.22, 0.34)
	var shader := _shader(STEP_SHADER)
	for i in STEP_POOL:
		var mat := ShaderMaterial.new()
		mat.shader = shader
		var step := MeshInstance3D.new()
		step.mesh = quad
		step.material_override = mat
		step.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		step.visible = false
		add_child(step)
		_steps.append(step)
		_step_age.append(STEP_SECONDS)


## Liczba świecących śladów widocznych teraz (do testów).
func visible_steps() -> int:
	return _steps.filter(func(s: MeshInstance3D) -> bool: return s.visible).size()


func _update_steps(delta: float) -> void:
	for i in _steps.size():
		if not _steps[i].visible:
			continue
		_step_age[i] += delta
		var fade := 1.0 - _step_age[i] / STEP_SECONDS
		if fade <= 0.0:
			_steps[i].visible = false
		else:
			(_steps[i].material_override as ShaderMaterial).set_shader_parameter("fade", fade * night)
	if night < 0.3 or _ground_hidden:
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	# Tylko przy ziemi (w skoku śladów nie ma).
	if player == null or player.global_position.y > 0.6:
		return
	var at := player.global_position
	if _last_step != Vector3.INF and Vector2(at.x - _last_step.x, at.z - _last_step.z).length() < STEP_SPACING:
		return
	var heading := Vector2(at.x - _last_step.x, at.z - _last_step.z) if _last_step != Vector3.INF else Vector2(0, 1)
	_last_step = at
	var side := 1.0 if _next_step % 2 == 0 else -1.0
	var right := Vector3(heading.y, 0, -heading.x).normalized() * 0.12 * side
	var step := _steps[_next_step]
	step.global_position = Vector3(at.x, 0.04, at.z) + right
	step.rotation.y = atan2(heading.x, heading.y)
	step.visible = true
	_step_age[_next_step] = 0.0
	(step.material_override as ShaderMaterial).set_shader_parameter("fade", night)
	_next_step = (_next_step + 1) % _steps.size()


# --- Pomocnicze --------------------------------------------------------------

func _free(p: Vector3) -> bool:
	if Vector2(p.x, p.z).length() < inner_radius:
		return false
	for zone in keep_clear:
		if Vector2(p.x - zone.x, p.z - zone.y).length() < zone.z:
			return false
	for b in _blockers:
		if Vector2(p.x - b.x, p.z - b.y).length() < b.z:
			return false
	return true


## Budynki, źródła wody i lądowiska bez trawy (drzewa i skały mogą mieć trawę u stóp).
func _collect_blockers() -> void:
	var level := get_parent()
	if level == null:
		return
	for node in level.get_children():
		var body := node as StaticBody3D
		if body == null or body.name in ["Ground", "Bounds"] or body.is_in_group("terrain") or body.name.begins_with("Rock") or body.name.begins_with("Mushroom") or body.name.begins_with("Cone"):
			continue
		var local := to_local(body.global_position)
		_blockers.append(Vector3(local.x, local.z, 4.5))


func _shader(code: String) -> Shader:
	var s := Shader.new()
	s.code = code
	return s
