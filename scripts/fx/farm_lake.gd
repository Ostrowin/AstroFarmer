class_name FarmLake
extends Node3D
## Olbrzymie jezioro na południu doliny i małe źródło przy domu w nowym wyglądzie (docs/Farma_nowy_styl_plan.md, krok 8).
## Zastępują siedem małych stawów. Tworzy je FarmLook. Konewka i dron biorą wodę z grupy "water": jest w niej tafla jeziora i misa źródła.
## Farmer wchodzi w wodę na WADE metrów, dalej zatrzymuje go niewidzialny brzeg na osobnej warstwie fizyki (SHORE),
## żeby kamera i celowanie przez niego przechodziły.
## Siatki zapisuje tools/farm_models/build.gd z tools/farm_models/horizon.gd, a linię brzegu daje LakeShape.

const LAKE := preload("res://art/materials/land_lake.gdshader")
const WATER := preload("res://art/materials/land_water.gdshader")
## Miejsce dawnego stawu przy domu.
const SPRING := Vector2(8, 5)
const SPRING_TURN := 0.75
const WADE := 1.6
const SHORE := 1 << 3  # warstwa fizyki 4: widzi ją gracz, nie kamera ani celowanie
const BANK := [["a8809c", "ecccd8"], ["48496a", "9898b4"], ["6a3cc0", "c090ff"], ["ff8cc0", "ffd8ec"], ["1c7f9a", "4cd0d0"], ["1f9a78", "4fe0a4"]]
const REED := [["1c7f9a", "4cd0d0"], ["8a50f0", "e0a0ff"]]
## Wyspa i drzewo-meduza: miejsce względem środka jeziora.
const ISLAND := Vector2(-26, 4)
## Wielkie liście: x, z, promień.
const LILIES := [[-52, -30, 4.6], [-45, -36, 3.0], [-58, -22, 2.4], [16, -40, 3.6], [23, -36, 2.2], [40, -24, 4.0], [49, -28, 2.6], [62, 8, 5.0], [55, 16, 3.0], [-8, 34, 4.2], [-62, 14, 3.4], [6, -30, 1.7]]
## Na brzegu: kierunek od środka, rodzaj, wariant, skala, metry od linii wody, obrót.
const SHORELINE := [
	[4.12, "curl", 0, 2.2, -1.5, 0.3], [4.17, "curl", 0, 1.5, -1.5, 2.8], [4.22, "curl", 0, 2.7, -1.5, 0.9], [5.35, "curl", 0, 2.4, -1.5, 1.4],
	[5.4, "curl", 0, 1.6, -1.5, 0.2], [2.6, "curl", 0, 2.6, -1.5, 0.5], [0.5, "curl", 0, 2.0, -1.5, 2.0], [0.56, "curl", 0, 2.8, -1.5, 0.4],
	[4.3, "boulder", 0, 1.9, 0.5, 12.9], [5.25, "pillar", 0, 1.3, 0.5, 15.75], [5.18, "boulder", 1, 1.5, 0.5, 15.54], [3.5, "boulder", 0, 2.2, 0.5, 10.5],
	[2.7, "pillar", 1, 1.5, 0.5, 8.1], [0.4, "boulder", 1, 2.1, 0.5, 1.2], [1.5, "boulder", 0, 1.8, 0.5, 4.5],
	[-0.98, "boulder", 0, 2.6, 1.5, 6.0], [-0.9, "boulder", 1, 1.9, -1.0, 1.0], [-1.08, "boulder", 2, 2.2, 0.0, 3.0],
]
## Koniec ścieżki od domu: para wielkich pędów (miejsce na mapie, skala, obrót) i mała flora obok.
const GATE := [[Vector2(-0.6, 63.5), 3.0, 0.0], [Vector2(10.6, 63.5), 2.6, PI]]
const BEACH := [["pipes", "pipes_a", Vector2(-12, 61), 1.8], ["plates", "plates_a", Vector2(-16.5, 63.5), 1.9], ["pillow", "pillow_b", Vector2(14.5, 62), 1.8], ["egg", "egg_a", Vector2(18, 65), 1.9], ["plates", "plates_b", Vector2(22, 62), 1.6]]
## Wieże, które odbijają się w wodzie (kierunki z FarmHorizon.PLACES).
const MIRRORED := [163.0, -27.0, -39.0]

var _water: ShaderMaterial
var _wet: Array[StaticBody3D] = []
var _env: Environment
var _day_night: DayNight
var _player: Node3D


# --- Budowa ------------------------------------------------------------------------

func build(env: Environment, day_night: DayNight) -> void:
	_env = env
	_day_night = day_night
	_player = day_night.get_parent().get_node_or_null("Player") as Node3D
	var library := (load(LakeShape.LIBRARY) as PackedScene).instantiate()
	var shape := func(key: String) -> Mesh: return (library.get_node(key) as MeshInstance3D).mesh
	var bank := LandFlora.material("bank", BANK)
	var middle := Vector3(LakeShape.CENTER.x, 0, LakeShape.CENTER.y)
	_water = ShaderMaterial.new()
	_water.shader = LAKE
	_mirror()
	var beach_body := _body("LakeBeach", middle, shape.call("bank"))
	_mesh(beach_body, shape.call("bank"), bank)
	var surface := _body("Lake", middle, shape.call("water"))
	_mesh(surface, shape.call("water"), _water)
	_wet.append(surface)
	_add_edge(middle)

	var isle := middle + Vector3(ISLAND.x, 0, ISLAND.y)
	_mesh(self, shape.call("island"), bank, isle)
	_plant("jelly", 0, FarmFlora.PALETTES["jelly"], isle + Vector3(0, 1.6, 0), 3.6, 0.4)
	_plant("coral", 2, FarmFlora.PALETTES["coral"], isle + Vector3(6.5, 1.0, 4.5), 1.5, 0.4)
	_plant("curl", 0, REED, isle + Vector3(-5.5, 0.9, 5.0), 1.7, 2.6)
	for i in LILIES.size():
		var q: Array = LILIES[i]
		var leaf := _mesh(self, shape.call("lily%d" % (i % 3)), bank, middle + Vector3(q[0], 0.09, q[1]))
		leaf.scale = Vector3(1, 0.62, 1) * float(q[2])
	for q: Array in SHORELINE:
		var a: float = q[0]
		var out := Vector3(cos(a), 0, sin(a)) * (LakeShape.shore(a) + float(q[4]))
		_plant(q[1], q[2], REED if q[1] == "curl" else FarmFlora.PALETTES[q[1]], middle + out - Vector3(0, 0.05, 0), q[3], q[5], true)
	for q: Array in GATE:
		_plant("curl", 0, REED, Vector3(q[0].x, 0, q[0].y), q[1], q[2], true)
	for q: Array in BEACH:
		_plant(q[0], 0, FarmFlora.PALETTES[q[1]], Vector3(q[2].x, 0, q[2].y), q[3], q[2].x)
	_add_spring(shape.call("spring"), shape.call("spring_water"), bank)
	library.free()


func water() -> ShaderMaterial:
	return _water


## Nowa woda jest w grupie "water" tylko w nowym wyglądzie, inaczej dron leciałby do ukrytego jeziora.
func set_wet(on: bool) -> void:
	for body in _wet:
		if on:
			body.add_to_group("water")
		else:
			body.remove_from_group("water")


## Gdyby farmer znalazł się za niewidzialnym brzegiem (np. po przełączeniu wyglądu), wraca na najbliższą plażę.
func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	var at := Vector2(_player.global_position.x, _player.global_position.z)
	if LakeShape.from_water(at) < -WADE - 0.8:
		var a := (at - LakeShape.CENTER).angle()
		var beach := LakeShape.CENTER + Vector2.from_angle(a) * (LakeShape.shore(a) + 1.0)
		_player.global_position = Vector3(beach.x, 0.4, beach.y)


## Odbicie bierze kolor nieba i dali z pory dnia.
func _process(_delta: float) -> void:
	if _day_night.look == null:
		return
	var low := _env.fog_light_color.srgb_to_linear() * _env.fog_light_energy
	var top := _day_night.look.color("top", GameState.night_amount(GameState.time_of_day)).srgb_to_linear()
	_water.set_shader_parameter("sky_low", Vector3(low.r, low.g, low.b))
	_water.set_shader_parameter("sky_top", Vector3(top.r, top.g, top.b))


## Gliniana misa z wodą, a nad nią zwinięty pęd z kroplą. Misa napełnia konewkę.
func _add_spring(model: Mesh, pool: Mesh, bank: Material) -> void:
	var body := StaticBody3D.new()
	body.name = "Spring"
	body.collision_mask = 0
	body.position = Vector3(SPRING.x, 0, SPRING.y)
	body.rotation.y = SPRING_TURN
	add_child(body)
	_mesh(body, model, bank)
	var wet := ShaderMaterial.new()
	wet.shader = WATER
	_mesh(body, pool, wet, Vector3(0, 0.3, 0)).scale = Vector3(0.29, 1, 0.29)
	_tube(body, Vector3.ZERO, 1.0, 0.5)
	_tube(body, Vector3(0.05, 0, -1.12), 0.24, 2.0)
	_wet.append(body)


## Niewidzialny brzeg w wodzie: pionowa wstęga wzdłuż linii brzegu.
func _add_edge(middle: Vector3) -> void:
	var faces := PackedVector3Array()
	var count := 144
	for i in count:
		var a := i * TAU / count
		var b := (i + 1) * TAU / count
		var p := Vector3(cos(a), 0, sin(a)) * (LakeShape.shore(a) - WADE)
		var q := Vector3(cos(b), 0, sin(b)) * (LakeShape.shore(b) - WADE)
		var up := Vector3(0, 5, 0)
		faces.append_array([p - up * 0.2, q - up * 0.2, p + up, q - up * 0.2, q + up, p + up])
	var body := StaticBody3D.new()
	body.name = "LakeEdge"
	body.collision_layer = SHORE
	body.collision_mask = 0
	body.position = middle
	add_child(body)
	var node := CollisionShape3D.new()
	var wall := ConcavePolygonShape3D.new()
	wall.backface_collision = true
	wall.set_faces(faces)
	node.shape = wall
	body.add_child(node)


func _body(label: String, at: Vector3, mesh: Mesh) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	body.collision_mask = 0
	body.position = at
	add_child(body)
	var node := CollisionShape3D.new()
	node.shape = mesh.create_trimesh_shape()
	(node.shape as ConcavePolygonShape3D).backface_collision = true
	body.add_child(node)
	return body


func _tube(body: StaticBody3D, at: Vector3, radius: float, height: float) -> void:
	var node := CollisionShape3D.new()
	var tube := CylinderShape3D.new()
	tube.radius = radius
	tube.height = height
	node.shape = tube
	node.position = at + Vector3(0, height * 0.5, 0)
	body.add_child(node)


func _mesh(parent: Node3D, mesh: Mesh, mat: ShaderMaterial, at := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	if mat.shader in [LAKE, WATER]:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if parent.name != &"Spring" or mat.shader == WATER:
		mi.set_meta("no_outline", true)  # obwódka celowania tylko na misie źródła, nie na całym jeziorze
	parent.add_child(mi)
	return mi


## Większe rzeczy widać z dalej. `solid`: na brzegu, więc zatrzymuje farmera.
func _plant(kind: String, variant: int, rows: Array, at: Vector3, size: float, yaw: float, solid := false) -> void:
	var holder: Node3D = StaticBody3D.new() if solid else Node3D.new()
	holder.name = "%s%d" % [kind.capitalize(), get_child_count()]
	holder.position = at
	holder.rotation.y = yaw
	add_child(holder)
	if solid:
		(holder as StaticBody3D).collision_mask = 0
		if LandFlora.is_solid(kind):
			LandFlora.add_shapes(holder as StaticBody3D, kind, variant, size)
		else:
			_tube(holder as StaticBody3D, Vector3.ZERO, 0.24 * size, 1.6 * size)
	LandFlora.place(holder, kind, variant, LandFlora.material(kind, rows), LandFlora.material(kind, rows, true), Transform3D(Basis.from_scale(Vector3.ONE * size)))
	for lod in 3:
		var mi := holder.get_node("Lod%d" % lod) as MeshInstance3D
		mi.visibility_range_begin *= maxf(size * 0.8, 1.0)
		mi.visibility_range_end *= maxf(size * 0.8, 1.0) * (1.6 if lod == 2 else 1.0)


## Dwa malowane odbicia: ciepły kapelusz drzewa-meduzy i skalne wieże.
func _mirror() -> void:
	var peaks := PackedVector4Array([Vector4(LakeShape.CENTER.x + ISLAND.x, LakeShape.CENTER.y + ISLAND.y, 11.0, 27.0)])
	var tints := PackedColorArray([Color("ff8a48")])
	for e: Array in FarmHorizon.PLACES:
		if e[2] == "tower" and e[0] in MIRRORED:
			var at := FarmHorizon.spot(e)
			peaks.append(Vector4(at.x, at.y, 60.0 * float(e[4]), float([118.0, 80.0, 160.0][e[3]]) * float(e[4])))
			tints.append(Color(0.62, 0.48, 0.8, 0.0))
	_water.set_shader_parameter("peak_count", peaks.size())
	while peaks.size() < 8:
		peaks.append(Vector4.ZERO)
		tints.append(Color.BLACK)
	_water.set_shader_parameter("peaks", peaks)
	_water.set_shader_parameter("peak_tint", tints)
