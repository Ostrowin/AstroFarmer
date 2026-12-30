extends "res://tools/farm_models/flora.gd"
## Maszyny i rzeczy stawiane przez gracza (docs/Farma_nowy_styl_plan.md, krok 9): dron, dok, kłoda z grzybami, pole ryżu.
## Wspólny przepis, także dla późniejszych maszyn bazy:
##   1. kremowy, pękaty kadłub ze złotą obręczą, jak rakieta,
##   2. grube morskie nogi albo ramiona,
##   3. żywa część wykonuje pracę: płatki wirnika, kielich doku, kłoda, pędy z ziarnem,
##   4. jedna okrągła lampa mówi, że rzecz działa; kolor zasobu widać na zbiorniku.
## Części materiału: 0 kadłub, 1 złoto, 2 morski, 3 fiolet, 4 zasób (woda, kapelusz), 5 lampa albo mech.
## Kolory i wczytywanie: scripts/farm/machine_look.gd. make(rzecz) zwraca same siatki; ruchome części to osobne dzieci (Rotor0-3, TankWater, Mushroom0-2, Rice0-2).



static func make(id: String) -> Node3D:
	var b = new()
	var root := Node3D.new()
	root.name = id.capitalize()
	b._root = root
	b.call("_" + id)
	return root


static func triangles(node: Node3D) -> int:
	var sum := 0
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		sum += mi.mesh.surface_get_array_index_len(0) / 3
	return sum


var _root: Node3D


func _take(label: String, at := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = _done()
	_d = {}
	mi.position = at
	_root.add_child(mi)
	return mi


# --- Dron i dok ----------------------------------------------------------------------

## Pękaty kadłub, cztery ramiona ze złotymi obręczami i płatkami wirnika, pod spodem wielka kropla wody. Środek 0,6 m nad dokiem.
func _drone() -> void:
	_add(Kit.lathe(_soft([Vector2(0.001, -0.2), Vector2(0.24, -0.17), Vector2(0.38, 0.0), Vector2(0.33, 0.17), Vector2(0.15, 0.27), Vector2(0.001, 0.29)], 3), 26), 0, func(p: Vector3) -> float: return clampf(0.45 + p.y * 1.8, 0.0, 1.0))
	_add(_hoop(0.385, 0.05), 1, 0.65)
	_add(Kit.lathe(_soft([Vector2(0.17, 0.24), Vector2(0.14, 0.32), Vector2(0.001, 0.36)], 2), 16), 1, 0.6)
	_add(Kit.tube([Vector3(0, 0.33, 0), Vector3(0.02, 0.45, 0.02), Vector3(0.05, 0.54, 0.05)], 0.022, 0.014, 6, 2), 2, 0.6)
	_add(_ball(0.055, 10, 7), 5, 0.8, Transform3D(Basis(), Vector3(0.05, 0.56, 0.05)), {"glow": 0.9})
	# Okrągła lampa z przodu: działa albo czeka.
	var front := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 + 0.12), Vector3(0, 0.06, -0.35))
	_add(_hoop(0.125, 0.035), 1, 0.7, front)
	_add(_ball(0.115, 14, 8), 5, 0.75, front * Transform3D(Basis.from_scale(Vector3(1, 0.45, 1)), Vector3.ZERO), {"glow": 0.8})
	for i in 4:
		var d := Vector3(1, 0, 1).normalized().rotated(Vector3.UP, i * PI * 0.5)
		_add(Kit.tube([d * 0.28 + Vector3(0, 0.02, 0), d * 0.48 + Vector3(0, 0.02, 0), d * 0.62 + Vector3(0, 0.1, 0)], 0.085, 0.055, 9, 3), 2, func(p: Vector3) -> float: return clampf(0.35 + p.y * 3.0, 0.0, 1.0))
		_add(_hoop(0.21, 0.04), 1, 0.6, Transform3D(Basis(), d * 0.68 + Vector3(0, 0.14, 0)))
	# Zbiornik: ciemne wnętrze i trzy złote żebra; sama woda jest osobno, bo jej ubywa.
	_add(Kit.lathe(_soft([Vector2(0.001, -0.56), Vector2(0.12, -0.52), Vector2(0.185, -0.4), Vector2(0.16, -0.27), Vector2(0.11, -0.16)], 3), 18), 4, 0.0)
	for i in 3:
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 3.0 + 0.5)
		_add(Kit.tube([d * 0.15 + Vector3(0, -0.17, 0), d * 0.235 + Vector3(0, -0.36, 0), d * 0.16 + Vector3(0, -0.52, 0), d * 0.04 + Vector3(0, -0.585, 0)], 0.026, 0.026, 7, 3), 1, 0.55)
	_add(Kit.lathe(_soft([Vector2(0.03, -0.53), Vector2(0.05, -0.58), Vector2(0.12, -0.635), Vector2(0.09, -0.63), Vector2(0.001, -0.58)], 2), 14), 3, 0.6)
	_take("Body")
	_add(Kit.lathe(_soft([Vector2(0.001, 0.0), Vector2(0.135, 0.04), Vector2(0.205, 0.16), Vector2(0.18, 0.29), Vector2(0.13, 0.38)], 3), 18), 4, func(p: Vector3) -> float: return 0.78 + p.y * 0.6, Transform3D(), {"glow": 0.7})
	_take("TankWater", Vector3(0, -0.56, 0))
	for i in 4:
		var d := Vector3(1, 0, 1).normalized().rotated(Vector3.UP, i * PI * 0.5)
		for k in 3:
			_add(_petal(0.18, 0.27), 3, func(p: Vector3) -> float: return 0.35 + p.z * 4.0, Transform3D(Basis(Vector3.UP, k * TAU / 3.0) * Basis(Vector3.BACK, 0.3), Vector3.ZERO))
		_add(_ball(0.045, 9, 6), 1, 0.7)
		_take("Rotor%d" % i, d * 0.68 + Vector3(0, 0.14, 0))


## Kielich, w którym dron siada: fioletowa tarcza ze złotą obręczą, pięć grubych płatków i lampa na zwiniętym pędzie.
func _dock() -> void:
	_add(Kit.lathe(_soft([Vector2(0.001, 0.07), Vector2(0.24, 0.07), Vector2(0.4, 0.13), Vector2(0.5, 0.1), Vector2(0.47, -0.06)], 3), 28), 3, func(p: Vector3) -> float: return clampf(Vector2(p.x, p.z).length() * 1.4, 0.0, 1.0))
	_add(_hoop(0.4, 0.045), 1, 0.65, Transform3D(Basis(), Vector3(0, 0.13, 0)))
	for i in 5:
		var a := i * TAU / 5.0 + 0.62
		var d := Vector3(sin(a), 0, cos(a))
		_add(_petal(0.36, 0.3), 2, func(p: Vector3) -> float: return 0.15 + p.z * 2.4, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.95), d * 0.4 + Vector3(0, 0.08, 0)))
	var post := Transform3D(Basis(), Vector3(0.52, 0, 0.06))
	var pts := _spiral(0.46, 1.1)
	_add(Kit.tube(pts, 0.06, 0.03, 10, 3), 2, func(p: Vector3) -> float: return 0.3 + p.y, post, {"sway": func(p: Vector3) -> float: return 0.015 * maxf(p.y, 0.0)})
	_add(_ball(0.065, 12, 8), 5, 0.8, post * Transform3D(Basis(), pts[-1]), {"glow": 0.9, "sway": 0.015})
	_take("Body")


# --- Kłoda i ryż ---------------------------------------------------------------------

## Gruba, wygięta kłoda w dwóch szerokich morskich kołyskach z płatków, jak kielich doku. Ze złotymi opaskami.
## Trzy grzyby to osobne części, więc widać, ile czeka na zbiór.
func _log() -> void:
	var mid := func(x: float) -> float: return 0.56 + 0.2 * x * x
	var tube := Kit.tube([Vector3(-1.12, 0.81, 0), Vector3(-0.45, 0.6, 0.09), Vector3(0.4, 0.59, -0.09), Vector3(1.12, 0.81, 0)], 0.38, 0.27, 20, 6)
	var arr := tube.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for k in v.size():
		var c: float = mid.call(v[k].x)
		var a := atan2(v[k].z, v[k].y - c)
		var bump := 1.0 + 0.15 * cos(a * 4.0 + v[k].x * 3.4) * (1.0 - 0.7 * smoothstep(0.8, 1.1, absf(v[k].x)))
		v[k] = Vector3(v[k].x, c + (v[k].y - c) * bump, v[k].z * bump)
	_add(Kit.fin(v, arr[Mesh.ARRAY_INDEX]), 0, func(p: Vector3) -> float: return clampf((p.y - 0.25) * 1.3, 0.0, 1.0), Transform3D(), {"moss": func(p: Vector3, n: Vector3) -> float: return smoothstep(0.45, 0.85, n.y + 0.25 * sin(p.x * 5.0))})
	for side: float in [-1.0, 1.0]:
		# Przekrój: jasny krążek z grubą spiralą, jak pędy na farmie.
		var out := _facing(Vector3(side, 0.34, 0).normalized())
		var face := Transform3D(out, Vector3(side * 1.12, 0.81, 0))
		var r := 0.38 if side < 0.0 else 0.27
		_add(Kit.lathe(_soft([Vector2(r * 1.02, -0.05), Vector2(r * 0.94, 0.04), Vector2(0.001, 0.06)], 2), 18), 3, 0.75, face)
		var line := []
		for i in 14:
			var t := i / 13.0
			line.append(Vector3(cos(t * TAU * 1.7), 0, sin(t * TAU * 1.7)) * r * (0.78 - 0.68 * t) + Vector3(0, 0.055, 0))
		_add(Kit.tube(line, 0.028, 0.02, 6, 2), 0, 0.35, face)
		_add(_hoop(r * 1.1, 0.06), 1, 0.6, Transform3D(out, Vector3(side * 0.86, float(mid.call(0.86)) + 0.01, 0)))
		# Kołyska: jedna szeroka stopa i cztery grube płatki, które obejmują kłodę z boków.
		_add(_ball(1.0, 18, 10), 2, func(p: Vector3) -> float: return 0.35 + p.y * 0.35, Transform3D(Basis.from_scale(Vector3(0.36, 0.17, 0.5)), Vector3(side * 0.5, 0.07, 0)))
		for flap: float in [-1.0, 1.0]:
			for spread: float in [-0.35, 0.35]:
				_add(_petal(0.66, 0.44), 2, func(p: Vector3) -> float: return 0.2 + p.z * 1.2, Transform3D(Basis(Vector3.UP, (0.0 if flap > 0.0 else PI) + spread) * Basis(Vector3.RIGHT, -0.85), Vector3(side * 0.5 + spread * 0.45 * flap, 0.1, flap * 0.2)))
	_take("Body")
	for i in 3:
		var s: float = [1.0, 1.25, 0.9][i]
		var tilt := Transform3D(Basis(Vector3.BACK, [0.25, -0.05, -0.28][i]).scaled(Vector3.ONE * s))
		_add(Kit.lathe(_soft([Vector2(0.1, -0.08), Vector2(0.12, 0.06), Vector2(0.08, 0.24)], 2), 12), 3, 0.7, tilt)
		_add(Kit.lathe(_soft([Vector2(0.25, 0.17), Vector2(0.28, 0.23), Vector2(0.22, 0.34), Vector2(0.1, 0.41), Vector2(0.001, 0.42)], 3), 20), 4, func(p: Vector3) -> float: return clampf((p.y - 0.15) * 3.6, 0.0, 1.0), tilt)
		_add(Kit.lathe([Vector2(0.06, 0.21), Vector2(0.17, 0.2), Vector2(0.255, 0.175)], 20), 3, 0.45, tilt, {"glow": 0.35})
		_take("Mushroom%d" % i, Vector3([-0.62, 0.0, 0.58][i], [0.98, 0.87, 0.86][i], [0.06, 0.0, -0.03][i]))


## Niecka z grubej, nierównej gliny jak przy źródle, z łatą mchu, kamieniami i jedną lampą na zwiniętym pędzie.
## Ryż to grube pędy: zwinięte, liściaste, na końcu ciężkie kolby. Złoto pojawia się dopiero z dojrzałym ziarnem.
func _paddy() -> void:
	var seg := 48
	var outline := func(a: float) -> float: return 0.74 / pow(pow(absf(cos(a)), 4.0) + pow(absf(sin(a)), 4.0), 0.25)
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	var rows := [[-0.16, 0.06], [-0.07, 0.2], [0.03, 0.26], [0.12, 0.2], [0.17, -0.06]]
	for q: Array in rows:
		for i in seg:
			var a := i * TAU / seg
			var fat := 1.0 + 0.4 * sin(a * 3.0 + 0.6) + 0.18 * sin(a * 7.0)
			v.append(Vector3(cos(a), 0, sin(a)) * (float(outline.call(a)) + 0.02 * sin(a * 5.0) + float(q[0]) * (fat if float(q[0]) > 0.0 else 1.0)) + Vector3(0, float(q[1]) * (0.8 + 0.28 * fat) if float(q[1]) > 0.1 else float(q[1]), 0))
	for j in rows.size() - 1:
		for i in seg:
			var p := j * seg + i
			var q := j * seg + (i + 1) % seg
			ix.append_array([p, p + seg, q, q, p + seg, q + seg])
	_add(Kit.fin(v, ix), 0, func(p: Vector3) -> float: return clampf(0.2 + p.y * 3.0, 0.0, 1.0), Transform3D(), {"moss": func(p: Vector3, n: Vector3) -> float:
		return smoothstep(0.1, 0.55, sin(atan2(p.z, p.x) * 1.5 + 0.4)) * smoothstep(0.1, 0.5, n.y)})
	for q: Array in [[0.86, 0.62, 0.17, 1], [0.7, 0.86, 0.12, 2], [-0.84, -0.6, 0.14, 3]]:
		var size: float = q[2]
		var m := _ball(1.0, 12, 8)
		_add(m, 3, 0.6, Transform3D(Basis(Vector3.UP, q[3]).scaled(Vector3(size, size * 0.75, size * 0.85)), Vector3(q[0], size * 0.35, q[1])))
	var post := Transform3D(Basis(Vector3.UP, 0.8), Vector3(-0.76, 0.12, 0.74))
	var pts := _spiral(0.62, 1.1)
	_add(Kit.tube(pts, 0.06, 0.03, 9, 3), 2, func(p: Vector3) -> float: return 0.3 + p.y, post, {"sway": 0.01})
	_add(_ball(0.06, 10, 7), 4, 0.9, post * Transform3D(Basis(), pts[-1]), {"glow": 0.9, "sway": 0.01})
	_take("Body")
	var wv := PackedVector3Array([Vector3.ZERO])
	var wix := PackedInt32Array()
	for j in 3:
		for i in seg:
			var a := i * TAU / seg
			wv.append(Vector3(cos(a), 0, sin(a)) * (float(outline.call(a)) - 0.08) * [0.45, 0.8, 1.0][j])
	for i in seg:
		var q := (i + 1) % seg
		wix.append_array([0, 1 + i, 1 + q])
		for j in 2:
			var p := 1 + j * seg
			wix.append_array([p + i, p + seg + i, p + q, p + q, p + seg + i, p + seg + q])
	_add(Kit.fin(wv, wix), 0, func(p: Vector3) -> float: return Vector2(p.x, p.z).length() / (float(outline.call(atan2(p.z, p.x))) - 0.08))
	_take("Pool", Vector3(0, 0.17, 0))
	var spots := [Vector2(0, 0), Vector2(0.42, 0.1), Vector2(-0.4, -0.12), Vector2(0.12, 0.42), Vector2(-0.14, -0.43), Vector2(0.38, -0.36), Vector2(-0.38, 0.35)]
	for stage in 3:
		for i in spots.size():
			var yaw := i * 2.4
			var at := Transform3D(Basis(Vector3.UP, yaw), Vector3(spots[i].x, 0.12, spots[i].y))
			var s := 0.9 + 0.2 * sin(i * 1.7)
			if stage == 0:
				_add(Kit.tube(_spiral(0.3 * s, 1.0), 0.032, 0.016, 7, 2), 2, 0.6, at, {"sway": 0.01})
				continue
			var tall: float = [0.0, 0.42, 0.62][stage] * s
			for k in 3:
				_add(_petal([0.0, 0.42, 0.36][stage] * s, 0.13), 2, func(p: Vector3) -> float: return 0.2 + p.z * 2.0, at * Transform3D(Basis(Vector3.UP, k * TAU / 3.0 + 0.4) * Basis(Vector3.RIGHT, -1.05), Vector3.ZERO), {"sway": 0.02})
			if stage == 1:
				_add(Kit.tube(_spiral(tall, 0.9), 0.035, 0.02, 7, 2), 2, 0.75, at, {"sway": 0.02})
			else:
				# Łodyga ugina się pod kolbą z grubych, złotych ziaren.
				_add(Kit.tube([Vector3.ZERO, Vector3(0.0, tall * 0.7, 0.0), Vector3(0.07, tall, 0.0), Vector3(0.17, tall * 0.96, 0.0)], 0.04, 0.028, 7, 3), 2, 0.7, at, {"sway": func(p: Vector3) -> float: return 0.03 * p.y})
				for k in 7:
					var t := k / 6.0
					var c := Vector3(0.18 + 0.05 * sin(t * 2.0), tall * 0.96 - t * 0.27, 0.0)
					var side := Vector3(0, 0, 0.045 * (1.0 if k % 2 else -1.0)) * (1.0 - t * 0.6)
					var fat := lerpf(0.075, 0.045, absf(t - 0.35) * 1.4)
					_add(_ball(1.0, 6, 4), 1, 0.35 + 0.5 * (1.0 - t), at * Transform3D(Basis.from_scale(Vector3(fat, fat * 1.25, fat)), c + side), {"sway": 0.025, "glow": 0.15})
		_take("Rice%d" % stage)


# --- Bryły ---------------------------------------------------------------------------

## Gruba obręcz w płaszczyźnie XZ.
func _hoop(big: float, small: float) -> ArrayMesh:
	var profile := []
	for i in 9:
		var a := i * TAU / 8.0
		profile.append(Vector2(big + cos(a) * small, sin(a) * small))
	return Kit.lathe(profile, clampi(int(big * 60.0), 14, 28))


## Gruby płatek wzdłuż +Z: miękka, spłaszczona łza.
func _petal(length: float, width: float) -> ArrayMesh:
	var m := _ball(0.5, 8, 6)
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for k in v.size():
		var t := v[k].y + 0.5
		var w := width * (0.55 + 0.75 * t - 0.35 * t * t)
		v[k] = Vector3(v[k].x * w, v[k].z * width * 0.34 + sin(t * PI) * length * 0.1, t * length)
	return Kit.fin(v, arr[Mesh.ARRAY_INDEX])
