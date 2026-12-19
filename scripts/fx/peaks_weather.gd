class_name PeaksWeather
extends Node3D
## Pogoda Mroźnych Szczytów (wersja testowa):
##   - śnieg pada wokół gracza (cząsteczki w pudełku nad nim, dryf z wiatrem),
##   - wieczna śnieżyca nad kotłem na szczycie: objętość mgły (FogVolume, peaks_blizzard.gdshader) widoczna z całej
##     mapy jako biała czapa, a w środku smugi śniegu tnące poziomo z wiatrem (widać ok. 20-30 m),
##   - z daleka (dalej niż sięga mgła wolumetryczna, ok. 120 m) czapę udaje półprzezroczysta, spłaszczona kula
##     (peaks_cloudcap.gdshader), znika z bliska; mgła wolumetryczna potrzebna jest tylko blisko szczytu (near_summit),
##   - `blizzard_amount(p)`: 0..1, jak głęboko w śnieżycy jest punkt (gra: widoczność, później mocniejsze wychłodzenie).

@export var terrain_path: NodePath

const SNOW_BOX := Vector3(46.0, 22.0, 46.0)
## Promień i wysokość śnieżycy (elipsoida nad kotłem).
const BLIZZARD_SIZE := Vector3(190.0, 90.0, 190.0)

var snow: GPUParticles3D
var streaks: GPUParticles3D
var blizzard: FogVolume
var cap: MeshInstance3D
var _cap_mat: ShaderMaterial
var _terrain: PeaksTerrain
var _follow: Node3D
var _fog_mat: ShaderMaterial
var _center := Vector3.ZERO


func _ready() -> void:
	_terrain = get_node(terrain_path) as PeaksTerrain
	_center = _terrain.global_transform * Vector3(_terrain.summit.x, _terrain.arena.w + 30.0, _terrain.summit.y)
	_build_blizzard()
	_build_cap()
	snow = _flakes("Snow", 1600, SNOW_BOX, 0.05, false)
	add_child(snow)
	streaks = _flakes("Streaks", 2600, Vector3(70.0, 30.0, 70.0), 0.045, true)
	streaks.position = _center + Vector3(0, -16.0, 0)
	add_child(streaks)


func follow(node: Node3D) -> void:
	_follow = node


## Wycie Hoarfrost: śnieżyca gęstnieje na kilka sekund (widać ok. 10 m), potem wraca.
var howl_left := 0.0
var _howl_k := 0.0
const HOWL_DENSITY := 2.6


func howl(seconds: float) -> void:
	howl_left = maxf(howl_left, seconds)


func _process(delta: float) -> void:
	if howl_left > 0.0 or _howl_k > 0.0:
		howl_left = maxf(0.0, howl_left - delta)
		_howl_k = clampf(howl_left / 1.5, 0.0, 1.0)  # gęstnieje od razu, rzednie przez ostatnie 1,5 s
		if _fog_mat:
			_fog_mat.set_shader_parameter("density", 0.1 * lerpf(1.0, HOWL_DENSITY, _howl_k))
	snow.visible = not indoor
	streaks.visible = not indoor
	if _follow:
		snow.global_position = _follow.global_position + Vector3(0, SNOW_BOX.y * 0.35, 0)
		if whiteout > 0.05:  # zamieć (etap 2): smugi lecą wokół gracza, gęstszy śnieg
			streaks.global_position = _follow.global_position + Vector3(0, 2.0, 0)
			streaks.emitting = true
			snow.amount_ratio = 1.0
		else:
			if not summit_storm:
				streaks.emitting = false
			else:
				streaks.position = _center + Vector3(0, -16.0, 0)
				# Smugi tylko blisko śnieżycy (dalej i tak ich nie widać).
				streaks.emitting = _follow.global_position.distance_to(_center) < 140.0
			snow.amount_ratio = 1.0 if summit_storm else 0.6


## Wieczna śnieżyca nad kotłem (etap 1). Na poziomie II kocioł przykrywa lodowa hala, a śnieżyce to zamiecie
## na całej mapie (Whiteout, `whiteout` 0..1 ustawia PeaksStage2).
var summit_storm := true
## Gracz pod dachem (tunel, Arka): płatki wokół niego nie padają.
var indoor := false
var whiteout := 0.0


func set_summit_storm(on: bool) -> void:
	summit_storm = on
	blizzard.visible = on
	cap.visible = on
	if not on:
		streaks.emitting = false


## Czy punkt jest na tyle blisko szczytu, że widać prawdziwą śnieżycę (mgła wolumetryczna).
func near_summit(p: Vector3) -> bool:
	return summit_storm and p.distance_to(_center) < 190.0


## Jak głęboko w śnieżycy (0 = poza, 1 = w środku kotła).
func blizzard_amount(p: Vector3) -> float:
	if not summit_storm:
		return 0.0
	var q := (p - _center) / (BLIZZARD_SIZE * 0.5)
	q.y = (q.y + 0.35) * 1.15
	return 1.0 - smoothstep(0.35, 0.9, q.length())


func set_night(value: float) -> void:
	if _fog_mat:
		_fog_mat.set_shader_parameter("albedo", Color(0.86, 0.9, 0.96).lerp(Color(0.18, 0.22, 0.3), value))
	if _cap_mat:
		_cap_mat.set_shader_parameter("color", Color(0.92, 0.95, 1.0).lerp(Color(0.1, 0.13, 0.2), value))
		_cap_mat.set_shader_parameter("shade", Color(0.7, 0.76, 0.86).lerp(Color(0.05, 0.07, 0.12), value))


func _build_cap() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 32
	sphere.rings = 16
	_cap_mat = ShaderMaterial.new()
	_cap_mat.shader = preload("res://art/materials/peaks_cloudcap.gdshader")
	_cap_mat.set_shader_parameter("noise_tex", preload("res://art/materials/ground_noise.tres"))
	cap = MeshInstance3D.new()
	cap.name = "CloudCap"
	cap.mesh = sphere
	cap.material_override = _cap_mat
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cap.set_meta("no_outline", true)
	cap.position = _center + Vector3(0, 4.0, 0)
	cap.scale = Vector3(BLIZZARD_SIZE.x * 0.42, BLIZZARD_SIZE.y * 0.42, BLIZZARD_SIZE.z * 0.42)
	# Z bliska czapę zastępuje mgła wolumetryczna (miękkie przejście).
	cap.visibility_range_begin = 120.0
	cap.visibility_range_begin_margin = 30.0
	cap.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(cap)


func _build_blizzard() -> void:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.06
	noise.fractal_octaves = 3
	var tex := NoiseTexture3D.new()
	tex.width = 64
	tex.height = 32
	tex.depth = 64
	tex.seamless = true
	tex.noise = noise
	_fog_mat = ShaderMaterial.new()
	_fog_mat.shader = preload("res://art/materials/peaks_blizzard.gdshader")
	_fog_mat.set_shader_parameter("noise3d", tex)
	blizzard = FogVolume.new()
	blizzard.name = "Blizzard"
	blizzard.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	blizzard.size = BLIZZARD_SIZE
	blizzard.position = _center
	blizzard.material = _fog_mat
	add_child(blizzard)


## Płatki: w pudełku, opadają z dryfem z wiatrem; `streak` = smugi wyciągnięte wzdłuż ruchu (śnieżyca).
func _flakes(node_name: String, amount: int, box: Vector3, size: float, streak: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = node_name
	p.amount = amount
	p.lifetime = 4.0 if not streak else 2.0
	p.preprocess = 4.0
	p.visibility_aabb = AABB(-box, box * 2.0)
	p.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box * 0.5
	var w := Vector3(_terrain.wind.x, 0.0, _terrain.wind.y)
	if streak:
		pm.direction = (w + Vector3(0, -0.25, 0)).normalized()
		pm.spread = 8.0
		pm.initial_velocity_min = 14.0
		pm.initial_velocity_max = 22.0
		pm.gravity = Vector3.ZERO
		pm.particle_flag_align_y = true
	else:
		pm.direction = (w * 0.4 + Vector3(0, -1, 0)).normalized()
		pm.spread = 20.0
		pm.initial_velocity_min = 1.0
		pm.initial_velocity_max = 2.0
		pm.gravity = Vector3(w.x * 0.6, -0.6, w.z * 0.6)
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 0.6
		pm.turbulence_noise_scale = 3.0
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	p.process_material = pm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if streak:
		# Dwa skrzyżowane paski wzdłuż osi Y cząsteczki (wyrównanej do ruchu), widać je z każdej strony.
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	else:
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.billboard_keep_scale = true
	mat.albedo_color = Color(0.95, 0.97, 1.0, 0.85 if not streak else 0.8)
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	tex.gradient = g
	mat.albedo_texture = tex
	if streak:
		var cross := _cross_mesh(size, size * 12.0)
		cross.surface_set_material(0, mat)
		p.draw_pass_1 = cross
	else:
		var quad := QuadMesh.new()
		quad.size = Vector2(size, size)
		quad.material = mat
		p.draw_pass_1 = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static func _cross_mesh(w: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		var a := -axis * w * 0.5
		var b := axis * w * 0.5
		var up := Vector3.UP * h * 0.5
		var corners := [a - up, b - up, b + up, a + up]
		var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_uv(uvs[i])
			st.add_vertex(corners[i])
	return st.commit()
