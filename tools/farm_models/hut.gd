extends "res://tools/farm_models/kit.gd"
## Nowa chatka (krok 4a, przyjęta przez autora 2026-12-26). Drzwi patrzą na +Z, środek i obrys jak w kolizji ze sceny
## (4,2 x 4,3 m, słupki ganku ±1,25).

const SMOKE := preload("res://art/materials/farm_smoke.gdshader")

var smoke_mat := ShaderMaterial.new()
var _smoke_from := Vector3.ZERO


func _ready() -> void:
	_house()
	_roof()
	_barrel()
	_porch()
	_commit("HutMesh")
	_smoke()
	_light(Vector3(0.5, 1.55, 3.45), 1.7, 6.0)
	_light(Vector3(3.0, 1.2, -0.7), 0.9, 3.6)


func set_night(night: float) -> void:
	super(night)
	smoke_mat.set_shader_parameter("lit", night)


func _smoke() -> void:
	smoke_mat.shader = SMOKE
	var puff: ArrayMesh = Kit.blob([["e", Vector3.ZERO, Vector3(1, 0.9, 1), 0, 0, 0.5], ["e", Vector3(0.6, 0.35, 0.2), Vector3(0.7, 0.65, 0.7), 0, 0, 0.5], ["e", Vector3(-0.55, 0.3, -0.3), Vector3(0.65, 0.6, 0.65), 0, 0, 0.5]], 0.3)
	puff.surface_set_material(0, smoke_mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = puff
	mm.instance_count = 12
	for i in 12:
		mm.set_instance_transform(i, Transform3D())
	var node := MultiMeshInstance3D.new()
	node.name = "Smoke"
	node.multimesh = mm
	node.position = _smoke_from
	node.custom_aabb = AABB(Vector3(-1.5, -1, -1.5), Vector3(4.5, 5.5, 3.5))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


# --- Części -------------------------------------------------------------------

## Dom: grube deski, krzywe narożne słupy, okrągłe okno obok drzwi.
func _house() -> void:
	var tones := [1.0, 0.8, 1.12, 0.88, 1.04]
	# Ściany z pionowych, grubych desek: przód, tył, lewa, prawa.
	for side in 4:
		var wide: float = 3.2 if side < 2 else 2.6
		var n := 4 if side < 2 else 3
		var yaw: float = [0.0, PI, -PI / 2, PI / 2][side]
		var off: float = 1.3 if side < 2 else 1.6
		var turn := Transform3D(Basis(Vector3.UP, yaw), Vector3(-0.5, 0, 0.8))
		for i in n:
			var w := wide / n
			var x := (i + 0.5) * w - wide / 2
			var tilt: float = [0.012, -0.018, 0.01, -0.01, 0.016][i]
			var t := turn * Transform3D(Basis(Vector3.BACK, tilt), Vector3(x, 1.3, off - 0.1))
			_part(_box(Vector3(w * 0.52, 1.32, 0.13), 0.07), WOOD * float(tones[(i + side) % 5]), t, {"grain": 1.0, "ground": true, "calm": 0.35})
	for c: Array in [[-2.05, 2.05, 0.06], [1.05, 2.05, -0.05], [-2.05, -0.45, 0.04], [1.05, -0.45, -0.04]]:
		_part(Kit.tube([Vector3(c[0], -0.1, c[1]), Vector3(c[0] + c[2], 1.2, c[1]), Vector3(c[0], 2.55, c[1])], 0.2, 0.16, 9, 3), WOOD_DARK, Transform3D(), {"ground": true, "grain": 1.0})
	# Drzwi: owalny właz w grubej ramie.
	_part(_capsule_plate(0.68, 1.02, 0.16), GOLD * 0.92, Transform3D(Basis(), Vector3(0, 0.04, 2.06)), {"calm": 0.9})
	_part(_capsule_plate(0.52, 1.0, 0.16), TEAL, Transform3D(Basis(), Vector3(0, 0.04, 2.13)), {"calm": 0.6})
	_window(Vector3(0, 1.32, 2.3), Basis(), 0.21, 0.08)
	_part(_ball(0.075), GOLD, Transform3D(Basis(), Vector3(0.33, 0.95, 2.36)), {"calm": 1.0})
	# Duże okno po lewej od drzwi i jedno w lewej ścianie.
	_window(Vector3(-1.3, 1.42, 2.12), Basis(), 0.40, 0.18)
	_window(Vector3(-2.1, 1.45, 0.75), Basis(Vector3.UP, -PI / 2), 0.40, 0.18)


## Dach: trzy nachodzące na siebie kapelusze i opadający czubek z gałką.
func _roof() -> void:
	var tiers := [
		[[2.02, 2.34], [2.3, 2.2], [2.43, 2.24], [2.4, 2.38], [2.02, 2.66], [1.68, 3.0], [1.42, 3.36]],
		[[1.4, 3.2], [1.68, 3.12], [1.72, 3.22], [1.38, 3.6], [1.06, 4.05], [0.88, 4.4]],
		[[0.84, 4.26], [1.05, 4.2], [1.06, 4.3], [0.74, 4.7], [0.5, 5.15], [0.33, 5.6], [0.2, 6.05], [0.09, 6.45], [0.001, 6.6]],
	]
	for i in 3:
		var profile: Array = Kit.smooth((tiers[i] as Array).map(func(q: Array) -> Vector3: return Vector3(q[0], q[1], 0)), 3) \
				.map(func(q: Vector3) -> Vector2: return Vector2(maxf(q.x, 0.001), q.y))
		var mesh: ArrayMesh = Kit.lathe(profile, [30, 26, 20][i])
		var arr := mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for k in v.size():
			var q := v[k]
			var a := atan2(q.z, q.x)
			# Falisty brzeg: najmocniej na okapie każdego piętra.
			var lip := 1.0 - smoothstep(0.0, 0.6, q.y - float(tiers[i][1][1]))
			q.y += lip * (0.08 * sin(a * 5.0 + i * 1.3) + 0.05 * sin(a * 3.0 + 2.0 * i))
			v[k] = _bend(q)
		var colors := [ROOF, ROOF.lerp(ROOF_DEEP, 0.35), ROOF]
		_part(Kit.fin(v, arr[Mesh.ARRAY_INDEX]), colors[i], Transform3D(Basis(), Vector3(-0.5, 0, 0.8)), {"sway": true, "from": [2.25, 3.15, 4.4][i], "to": [3.25, 4.4, 9.0][i]})
	# Złota obręcz jak na rakiecie, nie wstążka: czubek ma być krzywym kapeluszem, nie czapką z pomponem.
	var band: ArrayMesh = Kit.lathe([Vector2(0.93, 4.42), Vector2(1.02, 4.46), Vector2(0.90, 4.70), Vector2(0.78, 4.72)], 24)
	var ba := band.surface_get_arrays(0)
	var bv: PackedVector3Array = ba[Mesh.ARRAY_VERTEX]
	for k in bv.size():
		bv[k] = _bend(bv[k])
	_part(Kit.fin(bv, ba[Mesh.ARRAY_INDEX]), GOLD, Transform3D(Basis(), Vector3(-0.5, 0, 0.8)), {"sway": true, "calm": 0.9})


## Oś dachu: do 3,3 m prosta, dalej przechyla się w lewo, a sam koniec zadziera się z powrotem do góry.
func _bend(q: Vector3) -> Vector3:
	const START := 3.3
	if q.y <= START:
		return q
	var at := Vector2(0, START)
	var steps := 14
	var angle := 0.0
	for i in steps:
		var s := (q.y - START) * (i + 0.5) / steps
		angle = _lean(s)
		at += Vector2(-sin(angle), cos(angle)) * (q.y - START) / steps
	var s_end := q.y - START
	angle = _lean(s_end)
	return Vector3(at.x + cos(angle) * q.x, at.y + sin(angle) * q.x, q.z)


func _lean(s: float) -> float:
	return 0.7 * smoothstep(0.0, 2.4, s) - 1.15 * smoothstep(2.2, 3.4, s)


## Z tyłu stary zbiornik statku: żebra, dwie złote obręcze, wielkie okno na końcu i komin.
func _barrel() -> void:
	var profile := [Vector2(0.001, 0.0), Vector2(1.0, 0.03), Vector2(1.2, 0.14)]
	for i in 6:
		profile.append(Vector2(1.17, 0.24 + i * 0.5))
		profile.append(Vector2(1.27, 0.49 + i * 0.5))
	profile.append_array([Vector2(1.17, 3.24), Vector2(1.12, 3.36), Vector2(0.95, 3.44), Vector2(0.001, 3.46)])
	var lie := Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(-1.36, 1.2, -0.92))
	_part(Kit.lathe(profile, 26), HULL, lie, {"calm": 1.0, "ground": true})
	for y: float in [2.0, 3.16]:
		_part(Kit.lathe([Vector2(1.18, y - 0.13), Vector2(1.34, y - 0.09), Vector2(1.34, y + 0.09), Vector2(1.18, y + 0.13)], 26), GOLD, lie, {"calm": 0.9, "ground": true})
	_window(Vector3(2.08, 1.35, -0.92), Basis(Vector3.UP, PI / 2), 0.55, 0.17)
	var pipe := Vector3(1.25, 0, -0.95)
	_part(Kit.tube([pipe + Vector3(0, 2.2, 0), pipe + Vector3(0.02, 3.0, 0), pipe + Vector3(0.22, 3.5, 0), pipe + Vector3(0.28, 4.0, 0)], 0.25, 0.22, 12, 4), STEEL, Transform3D(), {"calm": 0.4})
	_part(Kit.lathe([Vector2(0.24, 0), Vector2(0.38, 0.04), Vector2(0.38, 0.2), Vector2(0.2, 0.22), Vector2(0.15, 0.1), Vector2(0.001, 0.1)], 14), GOLD, Transform3D(Basis(Vector3.BACK, -0.06), pipe + Vector3(0.28, 3.95, 0)), {"calm": 0.9})
	_smoke_from = pipe + Vector3(0.3, 4.2, 0)


## Ganek: dwa krzywe słupki (tam, gdzie kolizja w scenie), daszek, wisząca lampa i podest wysoki na 5 cm, bez kolizji.
func _porch() -> void:
	for x: float in [-1.25, 1.25]:
		_part(Kit.tube([Vector3(x, -0.1, 3.4), Vector3(x + 0.07 * signf(x), 1.0, 3.42), Vector3(x * 0.98, 2.2, 3.3)], 0.15, 0.12, 9, 3), VIOLET * 1.1, Transform3D(), {"ground": true, "calm": 0.9})
	var tilt := Basis(Vector3.RIGHT, 0.2)
	for i in 3:
		var x := (i - 1) * 0.98
		_part(_box(Vector3(0.53, 0.09, 0.86), 0.07), (ROOF if i != 1 else ROOF_DEEP), Transform3D(tilt * Basis(Vector3.BACK, [0.03, -0.02, 0.02][i]), Vector3(x, 2.24, 2.95)), {"calm": 0.4})
	_part(_box(Vector3(1.55, 0.09, 0.72), 0.05), WOOD * 0.95, Transform3D(Basis(), Vector3(0, -0.04, 2.85)), {"grain": 1.0, "calm": 0.5})
	# Lampa: złoty kapturek i ciepła kula.
	_part(Kit.tube([Vector3(0.72, 2.2, 3.35), Vector3(0.72, 1.98, 3.38)], 0.03, 0.03, 6, 1), WOOD_DARK, Transform3D())
	_part(Kit.lathe([Vector2(0.21, 0), Vector2(0.17, 0.1), Vector2(0.05, 0.19), Vector2(0.001, 0.2)], 14), GOLD, Transform3D(Basis(), Vector3(0.72, 1.84, 3.38)), {"calm": 0.9})
	_part(_ball(0.155), Color.WHITE, Transform3D(Basis(), Vector3(0.72, 1.78, 3.38)), {"glow": 0.155})
