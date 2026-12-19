class_name PeaksLandmarks
extends Node3D
## Punkty orientacyjne Mroźnych Szczytów (wersja testowa):
##   - zamarznięty robot (art/models/peaks/robot.glb z tools/blender/peaks_robot.py, bryła ze szkicu) na półce
##     pod klifem, twarzą do lądowiska; do pasa w lodzie z lodospadu; nocą tlą się soczewki i rdzeń, miga lampka.
##     Kolizja uproszczona: bryła lodu (walec), tułów (skrzynia), głowa (kula),
##   - Parujące Źródła: baseny z turkusową wodą, brzegi i ścianki tarasów z trawertynu (biało-pomarańczowe,
##     nacieki od strony spadku), para nad każdym basenem, komin na górze, nocą ciepłe światło.

@export var terrain_path: NodePath

const ROBOT_SCENE := "res://art/models/peaks/robot.glb"
const PROP := preload("res://art/materials/peaks_prop.gdshader")
const ICE := preload("res://art/materials/peaks_ice.gdshader")
const WATER := preload("res://art/materials/peaks_spring_water.gdshader")
## Materiały robota (po nazwie z Blendera).
const ROBOT_MATERIALS := {
	"RobotPaint": {"roughness": 0.45, "rim_strength": 0.35},
	"RobotDark": {"albedo": Color(0.15, 0.16, 0.18), "roughness": 0.5, "rim_strength": 0.25},
	"RobotVisor": {"albedo": Color(0.04, 0.06, 0.08), "roughness": 0.1, "rim_strength": 0.6},
	"RobotGlow": {"albedo": Color(0.4, 0.9, 1.0), "glows": true, "glow_color": Color(0.35, 0.9, 1.0),
		"strength_day": 0.6, "strength_night": 4.0, "pulse": 0.35, "pulse_speed": 0.5},
	"RobotLamp": {"albedo": Color(0.5, 0.1, 0.08), "glows": true, "glow_color": Color(1.0, 0.25, 0.15),
		"strength_day": 0.0, "strength_night": 6.0, "pulse": 1.0, "pulse_speed": 3.0},
	"Snow": {"roughness": 0.6},
}

var robot: Node3D
## Pokaż kolizje wspinaczki (zrzuty kontrolne; ustawić przed wczytaniem sceny).
static var debug_climb := false

## Wejście na robota (współrzędne w układzie robota, przód = +Z; z modelu tools/blender/peaks_robot.py):
## zaspa na bryłę lodu, lodowy grzbiet z podestem na filarze z prawej strony, ramię (górą), przedramię (ok. 39°)
## aż na dłoń (ok. 30 m nad półką), na której leży projekt Insulated Suit.
const CLIMB_DRIFT := [Vector3(-22.0, -0.6, 20.0), Vector3(-12.5, 9.2, 10.0)]
const CLIMB_RIDGE := [Vector3(-14.0, 9.0, 8.0), Vector3(-22.0, 17.5, -4.0)]
const CLIMB_LANDING := Vector3(-22.5, 17.5, -4.5)
const CLIMB_BRIDGE := [Vector3(-22.0, 17.5, -4.0), Vector3(-15.5, 22.6, 5.5)]
const CLIMB_UPPER_ARM := [Vector3(-13.05, 23.36, 3.0), Vector3(-16.25, 21.97, 9.1)]
const CLIMB_FOREARM := [Vector3(-16.25, 21.97, 9.1), Vector3(-12.35, 29.9, 18.2)]
const PALM := Vector3(-11.7, 30.3, 20.0)
var springs_light: OmniLight3D
var _terrain: PeaksTerrain


func _ready() -> void:
	_terrain = get_node(terrain_path) as PeaksTerrain
	_build_robot()
	_build_springs()


# --- Robot -------------------------------------------------------------------

func _build_robot() -> void:
	var t := _terrain
	var scene := load(ROBOT_SCENE) as PackedScene
	if scene == null:
		return
	robot = scene.instantiate() as Node3D
	robot.name = "Robot"
	var yaw := atan2(t.robot_facing.x, t.robot_facing.y)
	robot.transform = Transform3D(Basis(Vector3.UP, yaw), t.robot_point())
	add_child(robot)
	_apply_materials(robot)
	var body := ScanBody.new()
	body.scan_id = &"frozen_robot"
	body.scan_name = "Frozen Robot"
	body.name = "RobotBody"
	body.collision_layer = 1
	body.collision_mask = 0
	robot.add_child(body)
	_shape(body, _cylinder(16.0, 15.0), Vector3(0, 1.5, 3.2))      # bryła lodu
	_shape(body, _box(Vector3(21.0, 21.0, 15.0)), Vector3(0, 17.0, 1.3), Basis(Vector3.RIGHT, deg_to_rad(16.0)))
	_shape(body, _sphere(4.8), Vector3(0, 31.0, 5.9))                # głowa
	_build_climb(body)


## Droga na dłoń: zaspa i lodowe grzbiety widać (lód ze śniegiem na wierzchu), ramię i dłoń mają tylko kolizję
## na powierzchni modelu.
func _build_climb(body: StaticBody3D) -> void:
	var ice := ShaderMaterial.new()
	ice.shader = ICE
	ice.set_shader_parameter("noise_tex", preload("res://art/materials/ground_noise.tres"))
	ice.set_shader_parameter("albedo", Color(0.55, 0.8, 0.97))
	ice.set_shader_parameter("strength_night", 0.25)
	ice.set_shader_parameter("snow_cover", 0.75)
	var snow := ShaderMaterial.new()
	snow.shader = PROP
	snow.set_shader_parameter("albedo", Color(0.93, 0.96, 1.0))
	snow.set_shader_parameter("roughness", 0.7)
	_ramp(body, CLIMB_DRIFT[0], CLIMB_DRIFT[1], 4.5, 2.4, snow)
	_ramp(body, CLIMB_RIDGE[0], CLIMB_RIDGE[1], 3.0, 1.4, ice)
	_ramp(body, CLIMB_BRIDGE[0], CLIMB_BRIDGE[1], 2.6, 1.2, ice)
	# Podest na lodowym filarze (zakręt grzbietu).
	_shape(body, _box(Vector3(4.5, 1.0, 4.5)), CLIMB_LANDING - Vector3(0, 0.5, 0))
	# Podest i filar z brył lodu (zamarznięty spływ z lodospadu), od ziemi pod podest.
	var n := ceili(CLIMB_LANDING.y / 2.6)
	for i in n + 1:
		var y := CLIMB_LANDING.y - 0.9 - i * 2.6
		var w := 1.6 + 0.12 * i
		_lump(Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3(w, 4.2, w)), Vector3(CLIMB_LANDING.x, y, CLIMB_LANDING.z)), ice, i)
	_ramp(body, CLIMB_UPPER_ARM[0], CLIMB_UPPER_ARM[1], 2.4, 0.5, null)
	_ramp(body, CLIMB_FOREARM[0], CLIMB_FOREARM[1], 2.2, 0.5, null)
	_shape(body, _box(Vector3(3.2, 0.5, 3.2)), PALM - Vector3(0, 0.25, 0))


## Pochylnia: prostopadłościan, którego górna ściana biegnie od `from` do `to` (szer. `width`, grubość `thick`).
func _ramp(body: StaticBody3D, from: Vector3, to: Vector3, width: float, thick: float, mat: Material) -> void:
	var fwd := (to - from).normalized()
	var side := fwd.cross(Vector3.UP).normalized()
	var up := side.cross(fwd).normalized()
	var b := Basis(-side, up, fwd)
	var size := Vector3(width, thick, from.distance_to(to) + 0.6)
	var t := Transform3D(b, (from + to) * 0.5 - up * thick * 0.5)
	_shape(body, _box(size), t.origin, b)
	if mat:
		# Nieregularne bryły wzdłuż pochylni (wierzch tuż nad kolizją), żeby nie wyglądała jak deska.
		var steps := ceili(size.z / 1.5)
		for i in steps:
			var k := (i + 0.5) / steps
			var at := from.lerp(to, k) - up * 1.0
			var lb := (b * Basis(Vector3.UP, (i % 3 - 1) * 0.35)).scaled(Vector3(width / 2.2, 1.9, 1.3))
			_lump(Transform3D(lb, at), mat, i)
	elif debug_climb:
		_visual(BoxMesh.new(), size + Vector3(0.4, 0.2, 0.0), t, null)


## Bryła lodu albo śniegu (głaz z generatora detali z podmienionym materiałem).
func _lump(t: Transform3D, mat: Material, seed_i: int) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = PeaksProps.mesh("snow_rock_a" if seed_i % 2 == 0 else "snow_rock_b", seed_i % 6)
	mi.material_override = mat
	mi.transform = t
	robot.add_child(mi)


func _visual(mesh: BoxMesh, size: Vector3, t: Transform3D, mat: Material) -> void:
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if mat:
		mi.material_override = mat
	else:
		var dbg := StandardMaterial3D.new()
		dbg.albedo_color = Color(1, 0.2, 0.2, 0.5)
		dbg.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mi.material_override = dbg
	mi.transform = t
	robot.add_child(mi)


## Środek dłoni robota w świecie (tam leży projekt Insulated Suit).
func palm_point() -> Vector3:
	return robot.to_global(PALM) if robot else Vector3.INF


func _apply_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.set_meta("no_outline", true)
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			if src == null:
				continue
			var name := src.resource_name
			var dot := name.find(".")
			if dot >= 0:
				name = name.substr(0, dot)
			var m := ShaderMaterial.new()
			if name == "Ice":
				m.shader = ICE
				m.set_shader_parameter("noise_tex", preload("res://art/materials/ground_noise.tres"))
				m.set_shader_parameter("albedo", Color(0.5, 0.78, 0.96))
				m.set_shader_parameter("strength_night", 0.22)
				m.set_shader_parameter("snow_cover", 0.6)
			else:
				m.shader = PROP
				var params: Dictionary = ROBOT_MATERIALS.get(name, {})
				for k in params:
					m.set_shader_parameter(k, params[k])
			mi.set_surface_override_material(i, m)
	for child in node.get_children():
		_apply_materials(child)


func _shape(body: StaticBody3D, shape: Shape3D, at: Vector3, basis := Basis.IDENTITY) -> void:
	var c := CollisionShape3D.new()
	c.shape = shape
	c.transform = Transform3D(basis, at)
	body.add_child(c)


static func _cylinder(r: float, h: float) -> CylinderShape3D:
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = h
	return s


static func _box(size: Vector3) -> BoxShape3D:
	var s := BoxShape3D.new()
	s.size = size
	return s


static func _sphere(r: float) -> SphereShape3D:
	var s := SphereShape3D.new()
	s.radius = r
	return s


# --- Parujące Źródła -----------------------------------------------------------

func _build_springs() -> void:
	var t := _terrain
	var trav := ShaderMaterial.new()
	trav.shader = PROP
	trav.set_shader_parameter("roughness", 0.55)
	trav.set_shader_parameter("rim_strength", 0.2)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var noise := FastNoiseLite.new()
	noise.seed = t.level_seed
	noise.frequency = 0.8
	for i in t.pools.size():
		var pl := t.pools[i]
		var c := Vector3(pl.x, 0.0, pl.y)
		var r := pl.z
		var z := pl.w
		_water(c, r, z)
		# Ścianka tarasu (od brzegu w dół) i wałek brzegu.
		_lathe(st, c, [Vector2(r + 0.3, z + 0.08), Vector2(r + 0.5, z - 0.5), Vector2(r + 0.7, z - 1.2), Vector2(r + 0.95, z - 2.0)], 28, noise)
		_lathe(st, c, [Vector2(r - 0.05, z - 0.05), Vector2(r + 0.05, z + 0.2), Vector2(r + 0.3, z + 0.28), Vector2(r + 0.5, z + 0.12), Vector2(r + 0.45, z - 0.1)], 28, noise)
		# Nacieki od strony spadku (do następnego basenu).
		var nxt := t.pools[mini(i + 1, t.pools.size() - 1)]
		var down := (Vector2(nxt.x, nxt.y) - Vector2(pl.x, pl.y)).normalized()
		if i == t.pools.size() - 1:
			down = (Vector2(pl.x, pl.y) - t.springs_hill).normalized()
		var rng := RandomNumberGenerator.new()
		rng.seed = Seeds.derive(t.level_seed, "springs", i)
		for q in 10:
			var a := atan2(down.y, down.x) + rng.randf_range(-0.9, 0.9)
			var top := c + Vector3(cos(a), 0, sin(a)) * (r + 0.55) + Vector3(0, z + 0.05, 0)
			_cone(st, top, Vector3(cos(a) * 0.15, -rng.randf_range(0.5, 1.4), sin(a) * 0.15), rng.randf_range(0.08, 0.15), noise)
		_steam(c + Vector3(0, z + 0.2, 0), r * 0.85, 14, 1.4)
	# Komin na górze: kopiec z nalotem, z którego bije para.
	var top_pool := t.pools[0]
	var away := (Vector2(top_pool.x, top_pool.y) - t.springs_center).normalized()
	var vent := Vector2(top_pool.x, top_pool.y) + away * (top_pool.z + 4.5)
	var vz := t.mesh_height_at(vent.x, vent.y)
	_lathe(st, Vector3(vent.x, 0, vent.y), [Vector2(3.2, vz - 0.5), Vector2(2.6, vz + 0.6), Vector2(1.4, vz + 1.5), Vector2(0.7, vz + 1.6), Vector2(0.5, vz + 1.2)], 20, noise)
	_steam(Vector3(vent.x, vz + 1.4, vent.y), 1.4, 24, 2.0)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Travertine"
	mi.mesh = st.commit()
	mi.material_override = trav
	mi.set_meta("no_outline", true)
	add_child(mi)
	springs_light = OmniLight3D.new()
	springs_light.name = "SpringsLight"
	springs_light.light_color = Color(1.0, 0.7, 0.45)
	springs_light.omni_range = 30.0
	springs_light.light_energy = 0.0
	springs_light.shadow_enabled = false
	springs_light.position = t.surface_point(t.springs_center.x, t.springs_center.y) + Vector3(0, 4.0, 0)
	add_child(springs_light)


func _trav_color(p: Vector3, noise: FastNoiseLite) -> Color:
	var n := noise.get_noise_3dv(p)
	var c := Color(0.94, 0.9, 0.82).lerp(Color(0.85, 0.5, 0.22), smoothstep(-0.1, 0.4, n))
	return c.srgb_to_linear()


func _lathe(st: SurfaceTool, c: Vector3, prof: Array, seg: int, noise: FastNoiseLite) -> void:
	for i in prof.size() - 1:
		for k in seg:
			var quad: Array[Vector3] = []
			for corner in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
				var pr: Vector2 = prof[corner[0]]
				var a := TAU * float(corner[1]) / seg
				var wob := 1.0 + 0.04 * sin(a * 3.0 + c.x)
				quad.append(c + Vector3(cos(a) * pr.x * wob, pr.y, sin(a) * pr.x * wob))
			for tri in [[0, 2, 1], [0, 3, 2]]:
				for v in tri:
					st.set_color(_trav_color(quad[v], noise))
					st.add_vertex(quad[v])


func _cone(st: SurfaceTool, top: Vector3, axis: Vector3, r: float, noise: FastNoiseLite) -> void:
	var tip := top + axis
	var side := axis.cross(Vector3.UP).normalized()
	var side2 := axis.normalized().cross(side)
	var n := 6
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var p0 := top + (side * cos(a0) + side2 * sin(a0)) * r
		var p1 := top + (side * cos(a1) + side2 * sin(a1)) * r
		for v in [p0, tip, p1]:
			st.set_color(_trav_color(v, noise))
			st.add_vertex(v)


func _water(c: Vector3, r: float, z: float) -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = r + 0.05
	disc.bottom_radius = r + 0.05
	disc.height = 0.04
	disc.radial_segments = 40
	var m := ShaderMaterial.new()
	m.shader = WATER
	m.set_shader_parameter("noise_tex", preload("res://art/materials/ground_noise.tres"))
	m.set_shader_parameter("center", Vector2(c.x, c.z))
	m.set_shader_parameter("radius", r)
	var mi := MeshInstance3D.new()
	mi.name = "SpringWater"
	mi.add_to_group("spring_water")
	mi.mesh = disc
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_outline", true)
	mi.position = c + Vector3(0, z, 0)
	add_child(mi)


## Para nad basenem / kominem (wspólny generator cząsteczek: PeaksProps.steam).
func _steam(at: Vector3, r: float, amount: int, size := 1.6) -> void:
	var p := PeaksProps.steam(r, amount, size, _terrain.wind)
	p.position = at
	add_child(p)


## Ciepłe światło nad źródłami nocą (0..1). Świecenie soczewek i rdzenia robota, lampki i wody źródeł
## liczą shadery z parametru globalnego `night` (ShaderGlobals).
func set_night(value: float) -> void:
	if springs_light:
		springs_light.light_energy = 1.6 * value
		springs_light.visible = value > 0.02
