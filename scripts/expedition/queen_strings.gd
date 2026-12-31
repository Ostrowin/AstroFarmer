extends Node3D
## Struny Królowej Pająków: jedna fala równoległych nici nad całą kotliną, a pod nimi czerwone pasy na ziemi.
## Pas, w którym ktoś stoi przy starcie, jest zawsze. Reszta układa się od niego w losowych odstępach, aż do ścian.
## Kolejność: spread() -> tell(k) co klatkę -> tighten() tuż przed ciosem -> fall(k) -> land() -> clear().
## Cała fala to trzy siatki. Powstają po kawałku przez kilkanaście klatek zapowiedzi, żeby gra się nie zacięła.

const SHAPES := preload("res://scripts/fx/forest_spiders.gd")
const HIGH := 8.6  # wysokość nici nad dnem (m)
const SAG := 1.5
const STEPS := 30
const LANE_CODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 color : source_color;
uniform float k = 0.0;
void fragment() {
	float edge = step(0.88, abs(UV.x * 2.0 - 1.0));
	ALBEDO = color;
	ALPHA = mix(mix(0.16, 0.5, k), mix(0.6, 1.0, k), edge);
}
"""
const STRING_CODE := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 color : source_color;
uniform float shake = 0.0;
void vertex() {
	// UV.x: 0 na końcach, 1 w środku nici; UV.y: droga wzdłuż nici.
	VERTEX.y += sin(UV.y * 25.0 + TIME * 55.0) * shake * UV.x;
}
void fragment() {
	ALBEDO = color;
}
"""
const TIGHT := Color(1.0, 0.86, 0.84)

## Kierunek nici (rad) i ich odległości od środka kotliny (m).
var angle := 0.0
var lanes := PackedFloat32Array()
var half := 1.1

var _center := Vector3.ZERO
var _radius := 21.6
var _ground: Callable
var _lane_mesh := MeshInstance3D.new()
var _string_mesh := MeshInstance3D.new()
var _silk_mesh := MeshInstance3D.new()
var _lane_mat := ShaderMaterial.new()
var _string_mat := ShaderMaterial.new()
var _jobs := []  # [kształt, odległość pasa]: co jeszcze trzeba zbudować
var _build := {}

static var _lane_shader: Shader
static var _string_shader: Shader


func _init() -> void:
	top_level = true
	if _lane_shader == null:
		_lane_shader = Shader.new()
		_lane_shader.code = LANE_CODE
		_string_shader = Shader.new()
		_string_shader.code = STRING_CODE
	_lane_mat.shader = _lane_shader
	_lane_mat.set_shader_parameter("color", GroundMark.COLOR)
	_string_mat.shader = _string_shader
	_lane_mesh.material_override = _lane_mat
	_string_mesh.material_override = _string_mat
	for mi: MeshInstance3D in [_lane_mesh, _string_mesh, _silk_mesh]:
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta(&"no_outline", true)
		add_child(mi)


func setup(center: Vector3, radius: float, ground: Callable, silk: Material) -> void:
	_center = center
	_radius = radius
	_ground = ground
	_silk_mesh.material_override = silk


## Nowa fala: pas przechodzi przez `through`, odstępy między osiami pasów losowe z `gaps` (m).
func spread(through: Vector3, turn: float, gaps: Vector2, half_width: float) -> void:
	angle = turn
	half = half_width
	var side := _dir().orthogonal()
	var first := clampf(Vector2(through.x - _center.x, through.z - _center.z).dot(side), -_radius * 0.85, _radius * 0.85)
	lanes = PackedFloat32Array([first])
	for way: float in [-1.0, 1.0]:
		var off := first + way * randf_range(gaps.x, gaps.y)
		while absf(off) < _radius - 2.0:
			lanes.append(off)
			off += way * randf_range(gaps.x, gaps.y)
	_string_mesh.position = Vector3.ZERO
	for mi: MeshInstance3D in [_lane_mesh, _string_mesh, _silk_mesh]:
		mi.visible = false
	_jobs.clear()
	_begin()
	for shape: Callable in [_add_lane, _add_string, _add_silk]:
		for off in lanes:
			_jobs.append([shape, off])
	tell(0.0)


## Dwa kawałki na klatkę: pasy widać po ok. 4 klatkach, nici po następnych 4, liny czekają gotowe na uderzenie.
func _physics_process(_delta: float) -> void:
	for i in mini(2, _jobs.size()):
		var job: Array = _jobs.pop_front()
		(job[0] as Callable).call(job[1])
		if _jobs.is_empty() or _jobs[0][0] != job[0]:
			var mi: MeshInstance3D = {_add_lane: _lane_mesh, _add_string: _string_mesh, _add_silk: _silk_mesh}[job[0]]
			mi.mesh = _mesh()
			mi.visible = mi != _silk_mesh
			_begin()


func _begin() -> void:
	_build = {"v": PackedVector3Array(), "uv": PackedVector2Array(), "ix": PackedInt32Array(), "n": PackedVector3Array()}


## Zapowiedź, `k` 0..1: nici drżą coraz mocniej, pasy gęstnieją.
func tell(k: float) -> void:
	_lane_mat.set_shader_parameter("k", k)
	_string_mat.set_shader_parameter("color", GroundMark.COLOR)
	_string_mat.set_shader_parameter("shake", lerpf(0.12, 0.42, k))


## Ostatnia chwila: nici napięte, prawie białe i nieruchome.
func tighten() -> void:
	_lane_mat.set_shader_parameter("k", 1.0)
	_string_mat.set_shader_parameter("color", TIGHT)
	_string_mat.set_shader_parameter("shake", 0.0)


func fall(k: float) -> void:
	_string_mesh.position.y = -(HIGH - SAG) * k * k


## Nici leżą na pasach jako grube liny; same nic już nie robią.
func land() -> void:
	_silk_mesh.visible = true
	_lane_mesh.visible = false
	_string_mesh.visible = false


func clear() -> void:
	lanes.clear()
	_jobs.clear()
	for mi: MeshInstance3D in [_lane_mesh, _string_mesh, _silk_mesh]:
		mi.visible = false


## Czy punkt leży w którymś pasie (z zapasem `margin` na szerokość gracza).
func covers(at: Vector3, margin := 0.0) -> bool:
	var p := Vector2(at.x - _center.x, at.z - _center.z)
	if p.length() > _radius:
		return false
	var off := p.dot(_dir().orthogonal())
	for lane in lanes:
		if absf(off - lane) < half + margin:
			return true
	return false


## Miejsca na pasach najbliżej punktu (na kurz przy uderzeniu).
func near(at: Vector3, count: int) -> Array[Vector3]:
	var p := Vector2(at.x - _center.x, at.z - _center.z)
	var along := p.dot(_dir())
	var off := p.dot(_dir().orthogonal())
	var sorted := Array(lanes)
	sorted.sort_custom(func(a: float, b: float) -> bool: return absf(a - off) < absf(b - off))
	var out: Array[Vector3] = []
	for i in mini(count, sorted.size()):
		var reach := _reach(sorted[i])
		out.append(_on_ground(_at(sorted[i], clampf(along, -reach, reach)), 0.3))
	return out


func _dir() -> Vector2:
	return Vector2.from_angle(angle)


func _reach(off: float) -> float:
	return sqrt(maxf(_radius * _radius - off * off, 1.0))


func _at(off: float, along: float) -> Vector2:
	return Vector2(_center.x, _center.z) + _dir().orthogonal() * off + _dir() * along


func _on_ground(q: Vector2, up: float) -> Vector3:
	return Vector3(q.x, float(_ground.call(q.x, q.y)) + up, q.y)


func _add_lane(off: float) -> void:
	var v: PackedVector3Array = _build["v"]
	var uv: PackedVector2Array = _build["uv"]
	var ix: PackedInt32Array = _build["ix"]
	var reach := _reach(off)
	for j in STEPS:
		for c in 3:
			var at := v.size()
			v.append(_on_ground(_at(off + (c - 1) * half, lerpf(-reach, reach, j / float(STEPS - 1))), 0.12))
			uv.append(Vector2(c * 0.5, 0))
			if j > 0 and c > 0:
				ix.append_array([at - 4, at - 3, at - 1, at - 1, at - 3, at])
	_build["v"] = v
	_build["uv"] = uv
	_build["ix"] = ix


## Nić od ściany do ściany. Tam, gdzie zamiast ściany jest wejście do kotliny, koniec schodzi do ziemi.
func _add_string(off: float) -> void:
	var ends := []
	for way: float in [-1.0, 1.0]:
		var far := _reach(off)
		var found := Vector2(far + 4.0, 0.3)  # [jak daleko, wysokość nad dnem]
		for step in 9:
			var q := _at(off, way * (far + step))
			if float(_ground.call(q.x, q.y)) >= _center.y + HIGH:
				found = Vector2(far + step + 0.5, HIGH)
				break
		ends.append(found)
	var points: Array[Vector3] = []
	for j in STEPS:
		var t := lerpf(-1.0, 1.0, j / float(STEPS - 1))
		var end: Vector2 = ends[0 if t < 0.0 else 1]
		var q := _at(off, t * end.x)
		var up := lerpf(HIGH - SAG * (1.0 - t * t), end.y, smoothstep(0.7, 1.0, absf(t)))
		points.append(Vector3(q.x, _center.y + up, q.y))
	_tube(points, 0.075, 5, false)


func _add_silk(off: float) -> void:
	var reach := _reach(off)
	var points: Array[Vector3] = []
	for j in STEPS:
		points.append(_on_ground(_at(off, lerpf(-reach, reach, j / float(STEPS - 1))), 0.16))
	_tube(points, 0.24, 6, true)


## Dopisuje rurkę do budowanej siatki. Shader jedwabiu czyta z UV.x grubość nici, shader strun środek nici.
func _tube(points: Array[Vector3], r: float, sides: int, silk: bool) -> void:
	var v: PackedVector3Array = _build["v"]
	var uv: PackedVector2Array = _build["uv"]
	var ix: PackedInt32Array = _build["ix"]
	var normals: PackedVector3Array = _build["n"]
	var dir := _dir()
	var side := Vector3(-dir.y, 0, dir.x)
	for j in points.size():
		var t := j / float(points.size() - 1)
		for k in sides:
			var a := k * TAU / sides
			var out := side * cos(a) + Vector3.UP * sin(a)
			var at := v.size()
			v.append(points[j] + out * r)
			if silk:
				normals.append(out)
			uv.append(Vector2(r, 0) if silk else Vector2(sin(PI * t), t))
			if j > 0:
				var next := at - k + (k + 1) % sides
				ix.append_array([at - sides, at, next - sides, next - sides, at, next])
	_build["v"] = v
	_build["uv"] = uv
	_build["ix"] = ix
	_build["n"] = normals


func _mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _build["v"]
	arrays[Mesh.ARRAY_TEX_UV] = _build["uv"]
	arrays[Mesh.ARRAY_INDEX] = _build["ix"]
	if not (_build["n"] as PackedVector3Array).is_empty():
		arrays[Mesh.ARRAY_NORMAL] = _build["n"]
		var colors := PackedColorArray()
		colors.resize((_build["v"] as PackedVector3Array).size())
		colors.fill(SHAPES.SILK)
		arrays[Mesh.ARRAY_COLOR] = colors
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.custom_aabb = AABB(_center - Vector3(32, 12, 32), Vector3(64, 34, 64))
	return m
