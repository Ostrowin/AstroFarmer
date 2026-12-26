class_name LookAir
extends Node3D
## Powietrze nowego wyglądu: miękkie płaty mgły przy ziemi i smugi światła od tarczy (docs/Wspolny_wyglad_plan.md, krok 4).
## Tańszy zamiennik mgły przestrzennej. Tworzy go LandLook dla krain, które mają w TUNE klucz "patches".
## Płaty stoją w świecie i powoli dryfują; gdy gracz odejdzie, ten sam płat pojawia się po drugiej stronie, za zasięgiem wzroku.
## Smug jest najwyżej tyle, ile podano, i stoją tylko od strony tarczy.

const SHADER := preload("res://art/materials/look_air.gdshader")
## Pół boku kwadratu wokół gracza, w którym krążą płaty. Zanikają przed jego brzegiem.
const REACH := 60.0
const DRIFT := Vector2(0.22, 0.1)
## Prostokąt smug: tyle metrów przed graczem w stronę tarczy, połowa szerokości i połowa głębokości.
const SHAFT_AHEAD := 30.0
const SHAFT_HALF := Vector2(24.0, 9.0)

## Punkty orientacyjne, przez które smugi nie przechodzą: x, z, promień, z ilu metrów je widać.
var avoid: Array[Vector4] = []
var patches: MultiMeshInstance3D
var shafts: MultiMeshInstance3D

var _mist_mat: ShaderMaterial
var _shaft_mat: ShaderMaterial
var _follow: Node3D
var _toward := Vector2(0, -1)
var _ground := Callable()
var _spots: Array[Vector2] = []
var _sizes: Array[Vector3] = []   # szerokość, wysokość, wysokość środka nad ziemią
var _beams: Array[Vector2] = []
var _beam_sizes: Array[Vector2] = []
var _moved := Vector2.ZERO
var _seeds := {}  # MultiMeshInstance3D -> losowe liczby kart (przesunięcie szumu)


## `ground`: func(x, z) -> float, wysokość ziemi albo wody. `width`: typowa szerokość płatu w metrach.
func setup(follow: Node3D, toward: Vector2, ground: Callable, count: int, width: float, shaft_count: int) -> void:
	name = "LookAir"
	_follow = follow
	_toward = toward.normalized()
	_ground = ground
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	_mist_mat = _material(false)
	_shaft_mat = _material(true)
	_shaft_mat.set_shader_parameter("near", Vector2(12.0, 20.0))
	patches = _cards("Patches", count, _mist_mat, rng)
	shafts = _cards("Shafts", shaft_count, _shaft_mat, rng)
	# Siatka z rozrzutem: płaty nie zbijają się w jednym miejscu.
	var side := maxi(1, ceili(sqrt(float(count))))
	for i in count:
		var cell := Vector2(i % side, i / side) + Vector2(rng.randf_range(0.15, 0.85), rng.randf_range(0.15, 0.85))
		_spots.append(cell / side * REACH * 2.0)
		_sizes.append(Vector3(width * rng.randf_range(0.7, 1.4), width * rng.randf_range(0.1, 0.16), rng.randf_range(0.5, 0.9)))
	for i in shaft_count:
		_beams.append(Vector2((i + rng.randf_range(0.2, 0.8)) / shaft_count * SHAFT_HALF.x * 2.0, rng.randf() * SHAFT_HALF.y * 2.0))
		_beam_sizes.append(Vector2(rng.randf_range(4.5, 7.5), rng.randf_range(16.0, 22.0)))
	_place()


## Kolory liniowe z jasnością i siła obu warstw. Woła LandLook.apply co klatkę.
func paint(mist: Color, mist_strength: float, light: Color, light_strength: float) -> void:
	_mist_mat.set_shader_parameter("tone", Vector3(mist.r, mist.g, mist.b))
	_mist_mat.set_shader_parameter("strength", mist_strength)
	_shaft_mat.set_shader_parameter("tone", Vector3(light.r, light.g, light.b))
	_shaft_mat.set_shader_parameter("strength", light_strength)
	shafts.visible = light_strength > 0.005


func _process(delta: float) -> void:
	_moved += DRIFT * delta
	_place()


func _place() -> void:
	if not is_instance_valid(_follow) or not _follow.is_inside_tree():
		return
	var at := Vector2(_follow.global_position.x, _follow.global_position.z)
	for i in _spots.size():
		var p := _around(_spots[i] + _moved, at, Vector2(REACH, REACH))
		var s := _sizes[i]
		# Nad wodą mgła jest najgęstsza, na suchej ziemi słabsza.
		var h := _height(p)
		_put(patches, i, Vector3(p.x, h + s.z, p.y), s.x, s.y, lerpf(1.0, 0.5, smoothstep(0.1, 0.8, h)))
	# Smugi liczone w osiach tarczy: x w bok, y w głąb.
	var right := Vector2(-_toward.y, _toward.x)
	var mid := at + _toward * SHAFT_AHEAD
	var local := Vector2(mid.dot(right), mid.dot(_toward))
	for i in _beams.size():
		var q := _around(_beams[i], local, SHAFT_HALF)
		var p := right * q.x + _toward * q.y
		var s := _beam_sizes[i]
		_put(shafts, i, Vector3(p.x, _height(p) + s.y * 0.42, p.y), s.x, s.y, _clear(p, at))


## Punkt siatki powtarzanej co 2 * half, najbliższy środkowi `mid`.
static func _around(p: Vector2, mid: Vector2, half: Vector2) -> Vector2:
	var from := mid - half
	return from + (p - from).posmodv(half * 2.0)


func _height(p: Vector2) -> float:
	return float(_ground.call(p.x, p.y)) if _ground.is_valid() else 0.0


## 0, gdy smuga w `p` stałaby graczowi na tle punktu orientacyjnego; 1, gdy jest kilka stopni obok.
func _clear(p: Vector2, from: Vector2) -> float:
	var out := 1.0
	for a in avoid:
		var way := Vector2(a.x, a.y) - from
		var dist := way.length()
		if dist > a.z and dist < a.w:
			var off := rad_to_deg(absf(way.angle_to(p - from)) - asin(a.z / dist))
			out = minf(out, smoothstep(1.0, 5.0, off))
	return out


func _put(node: MultiMeshInstance3D, i: int, at: Vector3, width: float, height: float, amount: float) -> void:
	var c: Color = _seeds[node][i]
	c.a = amount
	node.multimesh.set_instance_custom_data(i, c)
	node.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(width, height, 1.0)), at))


func _material(shaft: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("shaft", shaft)
	return m


func _cards(id: String, count: int, mat: ShaderMaterial, rng: RandomNumberGenerator) -> MultiMeshInstance3D:
	var quad := QuadMesh.new()
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = count
	# Karty przestawiamy co klatkę, a shader je obraca, więc zakres jest stały.
	mm.custom_aabb = AABB(Vector3(-1e4, -200, -1e4), Vector3(2e4, 600, 2e4))
	var seeds: Array[Color] = []
	for i in count:
		seeds.append(Color(rng.randf(), rng.randf(), rng.randf(), 0.0))
	var node := MultiMeshInstance3D.new()
	node.name = id
	_seeds[node] = seeds
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta("no_outline", true)
	add_child(node)
	return node
