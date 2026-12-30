extends "res://tools/meadow_models/trees.gd"
## Krater po meteorycie z ręką robota (szkic przyjęty przez autora 2026-12-28: art/source/sketches/meadow_crater_2_day.jpg).
## Środek w zerze, wejście od strony +Z. Teren łąki jest tu płaski, więc krater to wał, a dno leży na poziomie łąki.
## Skała: części 0 szkło, 1 płyty, 2 szczeliny. Ręka: 0 pancerz, 1 stawy, 2 opalone, 3 przewody, 4 światło w dłoni.

const Shape := preload("res://scripts/fx/meadow_crater_shape.gd")
const PARTS := ["rock", "hand"]
const HAND_AT := Vector3(-3.6, 0.75, 0.3)
const HAND_TURN := Vector3(-0.3, 0.25, -0.88)
const HAND_SIZE := 1.38


static func part(label: String, lod: int) -> ArrayMesh:
	var b = new()
	b._rng.seed = 77
	b._lod = lod
	b.call("_c_" + label)
	return b._done()


func _c_rock() -> void:
	# Szklane dno i wał z rozrzuconym, gwiaździstym brzegiem.
	var around: int = [200, 96][_lod]
	var rows: int = [30, 14][_lod]
	var v := PackedVector3Array([Vector3(0, 0.08, 0)])
	var ix := PackedInt32Array()
	for j in rows:
		var t := (j + 1.0) / rows
		for i in around:
			var a := TAU * i / around
			var spike := pow(absf(sin(a * 5.5 + 0.6)), 5.0) * 3.4 + pow(absf(sin(a * 8.0 + 2.1)), 7.0) * 2.0
			for w: Array in [[0.42, 6.0, 0.1], [0.78, 4.0, 0.07], [2.42, 7.0, 0.11], [2.05, 3.5, 0.06], [3.05, 5.0, 0.09], [-0.15, 5.0, 0.08]]:
				spike += float(w[1]) * exp(-pow(angle_difference(a, w[0]) / float(w[2]), 2.0))
			# Kolce zaczynają się dopiero za wałem.
			var q := (16.5 * t + spike * pow(t, 6.0)) * Shape.edge(a)
			var x := cos(a) * q
			var z := sin(a) * q
			v.append(Vector3(x, Shape.height(x, z) * (1.0 - smoothstep(0.93, 1.0, t)) + 0.1 - 0.2 * pow(t, 14.0), z))
	for i in around:
		ix.append_array([0, 1 + i, 1 + (i + 1) % around])
	for j in rows - 1:
		for i in around:
			var p := 1 + j * around + i
			var q := 1 + j * around + (i + 1) % around
			ix.append_array([p, p + around, q, q, p + around, q + around])
	_add(Kit.fin(v, ix), 0, func(p: Vector3) -> float: return clampf(0.25 + p.y * 0.18, 0.0, 1.0))
	var c: float = [1.0, 2.0][_lod]
	for q: Array in slabs():
		var l: float = q[2]
		var w: float = q[3]
		var m := Kit.blob([["b", Vector3(0, l * 0.36, 0), Vector3(w, l * 0.5, w * 0.5), 0.22, 0, 0], ["b", Vector3(w * 0.55, l * 0.2, 0.1), Vector3(w * 0.6, l * 0.3, w * 0.45), 0.2, 0, 0.12],
			["B", Vector3(-w * 0.9, l * 0.95, 0), Vector3(w * 0.7, l * 0.32, w), 0.1, 0, 0.15]], 0.2 * c, 0.07, 0.8)
		_add(m, 1, func(p: Vector3) -> float: return clampf(0.2 + p.y / l * 0.7, 0.0, 1.0), slab_place(q))
	for q: Array in [[-5.9, 5.0, 0.8], [4.7, 5.6, 0.6], [3.1, -5.5, 1.0], [-5.1, -4.6, 0.7]]:
		var s: float = q[2]
		_add(Kit.blob([["b", Vector3.ZERO, Vector3(1, 0.7, 0.8) * s, 0.2 * s, 0, 0], ["B", Vector3(0.8, 0.6, 0) * s, Vector3.ONE * 0.55 * s, 0.05, 0, 0.1]], 0.13 * c), 1, 0.6,
			Transform3D(Basis.from_euler(Vector3(0.3, q[0], 0.2)), Vector3(q[0], 0.3, q[1])))
	# Szkliwo stopione wokół nadgarstka: trzyma rękę w ziemi.
	_add(Kit.blob([["e", Vector3(0, -0.1, 0), Vector3(3.4, 1.35, 2.3), 0, 0, 0], ["e", Vector3(2.3, 0.1, -0.3), Vector3(2.1, 1.7, 1.7), 0, 0, 0.6], ["e", Vector3(-1.9, -0.2, 0.6), Vector3(1.6, 0.8, 1.3), 0, 0, 0.5]], 0.24 * c, 0.1, 0.8),
		0, func(p: Vector3) -> float: return clampf(0.3 + p.y * 0.4, 0.0, 1.0), Transform3D(Basis(Vector3.UP, 0.2), Vector3(1.4, -0.1, -0.6)))
	# Szczeliny: przy ręce grube i jasne, gasną przed wałem.
	var main := [0.35, 1.35, 2.5, 3.5, 4.5, 5.4]
	for q: Array in [[0.35, 8.5, 0.0], [1.35, 9.0, 0.0], [2.5, 8.0, 0.0], [3.5, 9.0, 0.0], [4.5, 7.5, 0.0], [5.4, 8.5, 0.0], [0.62, 8.0, 0.42], [1.02, 8.5, 0.5], [2.85, 8.5, 0.45], [3.15, 9.5, 0.55], [5.02, 8.5, 0.5], [5.8, 9.0, 0.6]]:
		var turn: float = q[0]
		var from: float = q[2]
		var near := turn
		if from > 0.0:
			for m: float in main:
				if absf(angle_difference(turn, m)) < absf(angle_difference(turn, near)) or near == turn:
					near = m
		var pts := []
		for i in 9:
			var t := lerpf(from, 1.0, i / 8.0)
			var b := lerp_angle(near, turn, (t - from) / (1.0 - from)) + 0.13 * sin(t * 9.0 + turn * 4.0) * t
			var e := lerpf(1.6, q[1], t)
			pts.append(Vector3(cos(b) * e, Shape.height(cos(b) * e, sin(b) * e) + 0.09, sin(b) * e))
		var start: int = _d["v"].size()
		_add(Kit.tube(pts, 0.17 if from == 0.0 else 0.09, 0.02, [6, 4][_lod], [3, 1][_lod]), 2, func(p: Vector3) -> float: return 1.0 - smoothstep(2.5, 8.0, Vector2(p.x, p.z).length()))
		for k in range(start, _d["v"].size()):
			var p: Vector3 = _d["v"][k]
			_d["uv2"][k] = Vector2(1.0 - smoothstep(3.0, 8.5, Vector2(p.x, p.z).length()), 0.0)


## Kąt, odległość, długość, szerokość.
static func slabs() -> Array:
	return [[3.55, 12.6, 6.8, 1.75], [3.86, 13.6, 4.2, 1.25], [3.3, 13.4, 3.0, 1.0], [5.45, 12.7, 4.8, 1.45], [5.72, 13.6, 3.0, 1.0], [2.62, 12.4, 2.6, 0.95], [2.4, 13.2, 1.7, 0.75], [0.62, 12.2, 2.0, 0.8]]


## Wielkie płyty wypchnięte w górę i na zewnątrz.
static func slab_place(q: Array) -> Transform3D:
	var a: float = q[0]
	var p := Vector3(cos(a), 0, sin(a)) * float(q[1]) * Shape.edge(a)
	p.y = Shape.height(p.x, p.z) - 0.5
	return Transform3D(Basis.from_euler(Vector3(0.72 + 0.14 * sin(a * 9.0), -a + PI * 0.5, 0.2 * sin(a * 13.0))), p)


static func hand_place() -> Transform3D:
	return Transform3D(Basis.from_euler(HAND_TURN).scaled_local(Vector3.ONE * HAND_SIZE), HAND_AT)


## Ręka spadła z nieba: przechylona, z urwanym przedramieniem i jednym palcem bez końca. W dłoni wciąż świeci jedno światło.
func _c_hand() -> void:
	var g := hand_place()
	var c: float = [1.35, 2.4][_lod]
	var top := func(p: Vector3) -> float: return clampf(0.35 + p.y * 0.12, 0.0, 1.0)
	_add(Kit.blob([["b", Vector3(0, 1.05, 0), Vector3(0.82, 1.2, 0.72), 0.32, 0, 0], ["B", Vector3(-0.75, -0.25, 0.2), Vector3(0.4, 0.55, 0.9), 0.08, 0, 0.1], ["B", Vector3(0.5, -0.2, -0.3), Vector3(0.35, 0.35, 0.9), 0.08, 0, 0.1]], 0.08 * c), 0, top, g)
	_add(Kit.blob([["b", Vector3(0, 0.35, 0), Vector3(0.66, 0.35, 0.56), 0.2, 0, 0]], 0.07 * c), 2, 0.4, g)
	_add(Kit.lathe([Vector2(0.98, 1.95), Vector2(1.08, 2.05), Vector2(1.08, 2.35), Vector2(0.98, 2.45)], [20, 12][_lod]), 1, 0.6, g)
	for q: Array in [[-0.35, 0.25, -0.5, 3], [0.1, -0.25, -0.1, 1], [0.38, 0.2, 0.45, 3]]:
		var s := Vector3(q[0], 0.4, q[1])
		_add(Kit.tube([s, s + Vector3(-0.1, -0.75, 0.1), s + Vector3(-0.55 + float(q[2]) * 0.4, -1.25, 0.35), s + Vector3(-0.95, -1.15 + float(q[2]) * 0.5, 0.7)], 0.17, 0.12, [8, 5][_lod], [5, 2][_lod]), q[3], 0.6, g)
	_add(Kit.blob([["b", Vector3(0, 3.6, 0), Vector3(1.42, 1.25, 0.62), 0.4, 0, 0], ["e", Vector3(0, 3.55, 0.75), Vector3(0.95, 0.85, 0.45), 0, 0, 0.15], ["E", Vector3(0, 3.6, 1.25), Vector3(0.62, 0.62, 0.4), 0, 0, 0.08]], 0.09 * c), 0, top, g)
	_add(_ball(1.0, [18, 10][_lod], [8, 5][_lod]), 4, 0.8, g * Transform3D(Basis.from_scale(Vector3(0.55, 0.55, 0.2)), Vector3(0, 3.6, 0.93)), {"glow": 0.8})
	for q: Array in [[-1.06, 0.95, 0.14, 0.55], [-0.36, 1.12, 0.04, 0.42], [0.36, 1.1, -0.04, 0.6], [1.06, 0.95, -0.12, 0.35]]:
		var f := g * Transform3D(Basis.from_euler(Vector3(q[3], 0, q[2])), Vector3(q[0], 4.85, 0))
		var l: float = q[1]
		_add(_ball(0.34, [12, 7][_lod], [7, 5][_lod]), 1, 0.5, f)
		if q[0] > 1.0:
			_add(Kit.blob([["b", Vector3(0, 0.4, 0), Vector3(0.33, 0.38, 0.38), 0.16, 0, 0], ["B", Vector3(0.2, 0.85, 0.1), Vector3(0.25, 0.3, 0.5), 0.05, 0, 0.08]], 0.07 * c), 2, 0.6, f)
			_add(Kit.tube([Vector3(0, 0.5, 0), Vector3(-0.05, 0.95, 0.1), Vector3(0.2, 1.25, 0.3)], 0.1, 0.07, [7, 5][_lod], 3), 3, 0.6, f)
			continue
		_add(Kit.blob([["b", Vector3(0, 0.62 * l, 0), Vector3(0.33, 0.52 * l, 0.38), 0.18, 0, 0]], 0.08 * c), 0, 0.7, f)
		var f2 := f * Transform3D(Basis(Vector3.RIGHT, 0.95), Vector3(0, 1.25 * l, 0))
		_add(_ball(0.31, [12, 7][_lod], [7, 5][_lod]), 1, 0.5, f2)
		_add(Kit.blob([["b", Vector3(0, 0.6 * l, 0), Vector3(0.3, 0.5 * l, 0.35), 0.17, 0, 0]], 0.08 * c), 0, 0.8, f2)
	var th := g * Transform3D(Basis.from_euler(Vector3(0.5, 0, -0.6)), Vector3(1.45, 3.0, 0.15))
	_add(_ball(0.42, [12, 7][_lod], [7, 5][_lod]), 1, 0.5, th)
	_add(Kit.blob([["b", Vector3(0, 0.8, 0), Vector3(0.4, 0.65, 0.4), 0.2, 0, 0]], 0.08 * c), 0, 0.7, th)
