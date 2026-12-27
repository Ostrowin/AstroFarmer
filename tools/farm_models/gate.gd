extends "res://tools/farm_models/kit.gd"
## Brama wypraw (krok 4c, przyjęta 2026-12-26): jeden gruby pierścień z wielkimi nitami, dwie morskie łapy, portal z wirem,
## którego blask pada na pierścień, stopień i ścieżkę.
## Środek portalu 2,5 m nad ziemią i stopień jak w kolizji ze sceny (walec 2,5 m, wysokość 0,45 m).

const PORTAL := preload("res://art/materials/farm_portal.gdshader")
const RING := Color("7460d8")
const BRIGHT := Color("ffc65c")  # od ścieżki brama stoi w cieniu, więc złoto jaśniejsze niż na chatce
const MIDDLE := Vector3(0, 2.5, 0)
const HOLE := 1.78  # promień portalu

var portal_mat := ShaderMaterial.new()


func _ready() -> void:
	_steps()
	_ring()
	_feet()
	_commit("GateMesh")
	_portal()
	paint_mat.set_shader_parameter("portal", Vector4(MIDDLE.x, MIDDLE.y, MIDDLE.z, HOLE))
	_light(Vector3(0, 2.0, 2.4), 3.2, 9.0, Color(0.25, 0.88, 1.0))
	lights[0].set_meta("day", 0.6)


func set_night(night: float) -> void:
	super(night)
	portal_mat.set_shader_parameter("lit", night)
	for l in lights:
		l.light_energy = lerpf(l.get_meta("day"), l.get_meta("power"), night)
		l.visible = true


func _steps() -> void:
	_part(Kit.lathe([Vector2(2.95, -0.1), Vector2(2.95, 0.12), Vector2(2.82, 0.21), Vector2(2.3, 0.21)], 10), Color("6c69a6"), Transform3D(), {"calm": 0.3, "roof": 0.2})
	_part(Kit.lathe([Vector2(2.55, 0.15), Vector2(2.55, 0.36), Vector2(2.42, 0.45), Vector2(0.001, 0.45)], 10), Color("8a86c4"), Transform3D(Basis(Vector3.UP, 0.2), Vector3.ZERO), {"calm": 0.3, "roof": 0.2})


## Pierścień grubszy u dołu, ze złotą wargą przy portalu.
func _ring() -> void:
	_part(_hoop(HOLE + 0.04, 0.7, 0.8, 0.44, 3.0), RING, Transform3D(Basis(), MIDDLE), {"calm": 0.35, "roof": 1.0})
	for side: float in [-1.0, 1.0]:
		_part(_hoop(HOLE - 0.08, 0.24, 0.24, 0.13, 2.0), BRIGHT, Transform3D(Basis(), MIDDLE + Vector3(0, 0, 0.36 * side)), {"calm": 0.9, "roof": 1.0})
		for i in 9:
			var a := PI * 0.5 + (i - 4) * TAU / 11.5
			var r := HOLE + 0.04 + _thick(a, 0.7, 0.8) * 0.56
			var at := MIDDLE + Vector3(cos(a) * r, sin(a) * r, 0.42 * side)
			_part(Kit.lathe([Vector2(0.17, -0.05), Vector2(0.165, 0.05), Vector2(0.1, 0.12), Vector2(0.001, 0.14)], 12), BRIGHT, Transform3D(Basis(Vector3.RIGHT, PI / 2 * side), at), {"calm": 0.9, "roof": 1.0})


## Dwie łapy, na których stoi pierścień.
func _feet() -> void:
	for side: float in [-1.0, 1.0]:
		var paw := Transform3D(Basis(Vector3.BACK, 0.08 * side), Vector3(2.12 * side, 0.4, 0))
		var line := Kit.smooth([Vector3(0.72, 0, 0), Vector3(0.78, 0.25, 0), Vector3(0.68, 0.7, 0), Vector3(0.44, 1.2, 0), Vector3(0.001, 1.5, 0)], 3) \
			.map(func(q: Vector3) -> Vector2: return Vector2(maxf(q.x, 0.001), q.y))
		_part(Kit.lathe(line, 18), TEAL, paw, {"calm": 0.4, "roof": 1.0})


func _portal() -> void:
	portal_mat.shader = PORTAL
	var mesh := Kit.lathe([Vector2(HOLE + 0.08, 0.0), Vector2(HOLE * 0.6, -0.1), Vector2(0.001, -0.16)], 40) as ArrayMesh
	var arr := mesh.surface_get_arrays(0)
	var uv := PackedVector2Array()
	for p: Vector3 in arr[Mesh.ARRAY_VERTEX]:
		uv.append(Vector2(p.x, -p.z) / HOLE)
	arr[Mesh.ARRAY_TEX_UV] = uv
	var flat := ArrayMesh.new()
	flat.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	flat.surface_set_material(0, portal_mat)
	var node := MeshInstance3D.new()
	node.name = "Portal"
	node.mesh = flat
	node.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2), MIDDLE)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _thick(a: float, top: float, bottom: float) -> float:
	return lerpf(top, bottom, 0.5 - 0.5 * sin(a))


## Obręcz w płaszczyźnie XY: promień otworu, grubość u góry i u dołu, pół głębokości, kształt przekroju (2 = owal, więcej = zaokrąglony klocek).
func _hoop(hole: float, top: float, bottom: float, deep: float, block: float) -> ArrayMesh:
	const AROUND := 56
	const SIDES := 16
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for k in AROUND:
		var a := TAU * k / AROUND
		var half := _thick(a, top, bottom) * 0.5
		var out := Vector3(cos(a), sin(a), 0)
		for n in SIDES:
			var b := TAU * n / SIDES
			var c := Vector2(signf(cos(b)) * pow(absf(cos(b)), 2.0 / block), signf(sin(b)) * pow(absf(sin(b)), 2.0 / block))
			v.append(out * (hole + half + c.x * half) + Vector3(0, 0, c.y * deep))
	for k in AROUND:
		for n in SIDES:
			var a := k * SIDES + n
			var b := k * SIDES + (n + 1) % SIDES
			var c := (k + 1) % AROUND * SIDES + n
			var d := (k + 1) % AROUND * SIDES + (n + 1) % SIDES
			ix.append_array([a, b, c, b, d, c])
	return Kit.fin(v, ix)
