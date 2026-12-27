extends "res://tools/farm_models/flora.gd"
## Kształty stawu i prostych gór w tle (docs/Farma_nowy_styl_plan.md, krok 8). Zapis części i odcieni jak w flora.gd.
## pond(wariant, lod): brzeg, kamienie, liście i pędy; water(wariant): tafla. mountain(rodzaj, wariant): "tower", "shell", "dome".


static func pond(variant: int, lod := 0) -> ArrayMesh:
	return _made("_pond", variant, lod)


static func water(variant: int) -> ArrayMesh:
	return _made("_water", variant, 0)


static func mountain(kind: String, variant: int) -> ArrayMesh:
	return _made("_" + kind, variant, 0)


static func _made(method: String, variant: int, lod: int) -> ArrayMesh:
	var b = new()
	b._rng.seed = hash(method) + variant * 101
	b._lod = lod
	b.call(method, variant)
	return b._done()


# --- Staw --------------------------------------------------------------------------

## Brzeg stawu w kierunku a: nieregularne jajo, mieści się w dzisiejszej kolizji (promień 2,8 m).
func _shore(a: float, variant: int) -> float:
	return 2.5 + 0.2 * sin(a * 2.0 + variant * 1.9) + 0.13 * sin(a * 3.0 + variant)


func _water(variant: int) -> void:
	var v := PackedVector3Array([Vector3.ZERO])
	var ix := PackedInt32Array()
	var seg := 40
	var rings := [0.3, 0.6, 0.82, 1.02]
	for j in rings.size():
		for i in seg:
			var a := i * TAU / seg
			v.append(Vector3(cos(a), 0, sin(a)) * _shore(a, variant) * float(rings[j]))
	for i in seg:
		var q := (i + 1) % seg
		ix.append_array([0, 1 + i, 1 + q])
		for j in rings.size() - 1:
			var p := 1 + j * seg
			ix.append_array([p + i, p + seg + i, p + q, p + q, p + seg + i, p + seg + q])
	_add(Kit.fin(v, ix), 0, func(p: Vector3) -> float: return Vector2(p.x, p.z).length() / (_shore(atan2(p.z, p.x), variant) * 1.02), Transform3D(Basis(), Vector3(0, 0.07, 0)))


func _pond(variant: int) -> void:
	# Gruby, miękki brzeg z gliny w kolorze ścieżki; na zewnątrz wchodzi na niego mięta.
	var seg: int = [48, 24][_lod]
	var rows := [[-0.45, -0.1], [-0.12, 0.06], [0.08, 0.2], [0.36, 0.25], [0.72, 0.13], [1.05, -0.06]]
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for q: Array in rows:
		for i in seg:
			var a := i * TAU / seg
			var fat := 1.0 + 0.3 * sin(a * 4.0 + variant * 2.0)
			v.append(Vector3(cos(a), 0, sin(a)) * (_shore(a, variant) + float(q[0]) * fat) + Vector3(0, float(q[1]) * (0.75 + 0.25 * fat), 0))
	for j in rows.size() - 1:
		for i in seg:
			var p := j * seg + i
			var q := j * seg + (i + 1) % seg
			ix.append_array([p, p + seg, q, q, p + seg, q + seg])
	_add(Kit.fin(v, ix), 0, func(p: Vector3) -> float: return clampf(0.35 + p.y * 2.6, 0.0, 1.0), Transform3D(), {"moss": func(p: Vector3, _n: Vector3) -> float:
		var a := atan2(p.z, p.x)
		return smoothstep(0.1, 0.5, Vector2(p.x, p.z).length() - _shore(a, variant) + 0.22 * sin(a * 5.0 + variant))})
	# Ciosane kamienie w dwóch grupach, na reszcie brzegu wolne dojście z konewką.
	var stones: Array = [[2.0, 0.62, 1], [2.42, 0.4, 2], [1.66, 0.34, 3], [4.6, 0.5, 4], [4.95, 0.3, 5]]
	var fine := _lod
	_lod = 1
	for q: Array in stones:
		var a: float = q[0] + variant * 0.8
		var r: float = q[1]
		var d: Vector3 = Vector3(cos(a), 0, sin(a)) * (_shore(a, variant) + 0.3)
		_add(_hewn(Vector3(r, r * 0.72, r * 0.85), int(q[2]) + variant * 9), 1, func(p: Vector3) -> float: return clampf(0.4 + p.y, 0.0, 1.0), Transform3D(Basis(Vector3.UP, q[2] * 1.7), d + Vector3(0, r * 0.35, 0)),
			{"moss": func(p: Vector3, n: Vector3) -> float: return smoothstep(0.72, 0.96, n.y) * 0.8})
	_lod = fine
	# Trzy grube, miskowate liście z pąkiem na środku.
	for q: Array in [[0.5, 1.25, 0.62], [3.5, 1.35, 0.5], [5.6, 0.9, 0.4]]:
		var a: float = q[0] + variant * 1.3
		var r: float = q[2]
		var at := Transform3D(Basis(Vector3.UP, a), Vector3(cos(a), 0, sin(a)) * float(q[1]) + Vector3(0, 0.08, 0))
		_add(_wave(Kit.lathe(_soft([Vector2(0.03, 0.02), Vector2(r * 0.72, 0.02), Vector2(r, 0.13), Vector2(r * 0.94, 0.17), Vector2(r * 0.6, 0.07), Vector2(0.001, 0.06)], [2, 1][_lod]), [20, 10][_lod]), 5.0, r, 0.0, a, 0.05), 2, func(p: Vector3) -> float: return clampf(Vector2(p.x, p.z).length() / r, 0.0, 1.0), at, {"sway": 0.03})
		_add(_ball(r * 0.2, [9, 6][_lod], [6, 4][_lod]), 3, 0.7, at.translated(Vector3(0, r * 0.2, 0)), {"glow": 0.6, "sway": 0.03})
	# Zamiast trzcin: kępa grubych pędów zwiniętych na końcu, każdy innej wysokości.
	for i in 4:
		var a := 3.35 + i * 0.17 + variant * 0.8
		var h: float = [1.75, 1.15, 1.45, 0.85][i]
		var d: Vector3 = Vector3(cos(a), 0, sin(a)) * (_shore(a, variant) + [0.1, -0.22, 0.32, 0.05][i])
		var t := Transform3D(Basis(Vector3.UP, -a + [0.4, 2.4, -0.8, 1.6][i]) * Basis(Vector3.BACK, [0.1, -0.12, 0.05, 0.16][i]), d)
		_add(Kit.tube(_spiral(h, 1.1), h * 0.055 + 0.02, h * 0.028, [8, 5][_lod], [3, 1][_lod]), 4, func(p: Vector3) -> float: return p.y / h, t, {"sway": func(p: Vector3) -> float: return 0.05 * maxf(p.y, 0.0) / h})


# --- Góry --------------------------------------------------------------------------

## Skalna wieża z kadru: masyw z pionowymi ścianami i kilkoma wielkimi półkami, obok niższe ramię. Ok. 110 m.
func _tower(variant: int) -> void:
	# [środek x, z, spłaszczenie w głąb, przechylenie, stopnie: [promień, wysokość półki]]; stopnie celowo nierówne
	var bodies: Array = [
		[[0, 0, 0.8, 0.05, [[60, 20], [49, 68], [29, 82], [24, 118]]], [-54, 8, 0.85, -0.04, [[32, 40], [17, 50]]], [48, 10, 0.8, 0.0, [[30, 14]]]],
		[[-14, 0, 0.7, -0.03, [[64, 40], [50, 50], [34, 78]]], [48, 4, 0.75, 0.08, [[30, 24], [24, 66]]]],
		[[0, 0, 0.9, 0.13, [[46, 28], [38, 96], [26, 112], [19, 160]]], [42, 8, 0.85, 0.03, [[30, 46], [16, 56]]]],
	][variant]
	for i in bodies.size():
		var q: Array = bodies[i]
		_massif(Vector3(q[0], 0, q[1]), q[2], q[3], q[4], variant * 10 + i)


func _massif(at: Vector3, flat: float, lean: float, steps: Array, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + seed
	# Obrys z góry: wielokąt o startych rogach, dlatego ściany mają wielkie płaszczyzny, a nie są walcem.
	var sides := 7
	var cuts := []
	for i in sides:
		cuts.append([i * TAU / sides + rng.randf_range(-0.2, 0.2), rng.randf_range(0.82, 1.0)])
	var outline := func(a: float) -> float:
		var sum := 0.0
		for c: Array in cuts:
			var toward := cos(a - float(c[0]))
			if toward > 0.05:
				sum += exp(-22.0 * float(c[1]) / toward)
		return -log(sum) / 22.0
	var rows := []  # [promień, wysokość, który stopień, falowanie półki]
	var low := -16.0
	for i in steps.size():
		var r: float = steps[i][0]
		var top: float = steps[i][1]
		var tall := top - low
		rows.append_array([[r * 1.05, low + tall * 0.06, i, 0.4], [r * 1.0, low + tall * 0.45, i, 0.6], [r * 0.95, top - tall * 0.1, i, 1.0], [r * 0.91, top - tall * 0.02, i, 1.0]])
		var next: float = steps[i + 1][0] * 1.05 if i + 1 < steps.size() else r * 0.45
		rows.append([lerpf(r * 0.91, next, 0.6), top + 1.0, i, 1.0])
		low = top
	rows.append([0.01, low + 2.5, steps.size() - 1, 0.0])
	var seg := 44
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for q: Array in rows:
		for k in seg:
			var a := k * TAU / seg
			var shape: float = outline.call(a + 0.22 * float(q[2]))
			var wave := (sin(a * 2.0 + float(q[2]) * 2.3 + seed) * 3.5 + sin(a * 5.0 + seed) * 1.2) * float(q[3])
			v.append(at + Vector3(cos(a) * float(q[0]) * shape + maxf(float(q[1]), 0.0) * lean, float(q[1]) + wave, sin(a) * float(q[0]) * shape * flat))
	for j in rows.size() - 1:
		for k in seg:
			var p := j * seg + k
			var q := j * seg + (k + 1) % seg
			ix.append_array([p, q, p + seg, q, q + seg, p + seg])
	var peak: float = steps[-1][1]
	_add(Kit.fin(v, ix), 0, func(p: Vector3) -> float: return clampf(0.1 + 0.9 * p.y / maxf(peak, 80.0), 0.0, 1.0), Transform3D(),
		{"moss": func(p: Vector3, _n: Vector3) -> float:
			# Kilka szerokich, bladych łat, które schodzą z półki na ścianę, a nie kreska na każdym stopniu.
			var near := 0.0
			for i in steps.size():
				near = maxf(near, smoothstep(24.0, 4.0, float(steps[i][1]) - p.y) * smoothstep(-9.0, -3.0, float(steps[i][1]) - p.y) * maxf(sin(atan2(p.z - at.z, p.x - at.x) * 2.0 + i * 2.6 + seed), 0.0))
			return near * 0.95})


## Muszla z kadru: jeden gruby zwój spirali, głęboki ciemny rowek między zwojami i szerokie żebra, jasne i ciemne. Promień ok. 85 m.
func _shell(_variant: int) -> void:
	var turns := 2.7
	var n := 280
	var seg := 16
	var r := 85.0
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	var shades := []
	for i in n + 1:
		var t := 0.08 + 0.92 * i / n
		var a := t * turns * TAU + 0.5
		var d := Vector3(cos(a), sin(a), 0)
		var rib := 0.5 + 0.5 * sin(a * 8.0)
		var fat := r / turns * t * (1.05 + 0.1 * rib)
		for k in seg:
			var b := k * TAU / seg
			# Żebro wygina się łukiem, a nie biegnie prosto od środka.
			var bent := 0.5 + 0.5 * sin((a + 0.22 * cos(b)) * 8.0)
			v.append(d * r * t * t + (d * cos(b) + Vector3.BACK * sin(b) * 0.85) * fat)
			shades.append((0.38 + 0.62 * smoothstep(0.05, 0.95, bent)) * smoothstep(0.1, 0.72, absf(sin(b)) + 0.25 * maxf(cos(b), 0.0) * smoothstep(0.62, 0.66, t)))
	for i in n:
		for k in seg:
			var p := i * seg + k
			var q := i * seg + (k + 1) % seg
			ix.append_array([p, q, p + seg, q, q + seg, p + seg])
	# Wylot muszli.
	v.append(Vector3(cos(turns * TAU + 0.5), sin(turns * TAU + 0.5), 0) * r)
	shades.append(0.0)
	for k in seg:
		ix.append_array([n * seg + k, n * seg + (k + 1) % seg, v.size() - 1])
	var next := [0]  # _add pyta o odcień raz na punkt, po kolei
	_add(Kit.fin(v, ix), 1, func(_p: Vector3) -> float:
		next[0] += 1
		return shades[next[0] - 1])


## Gładka fioletowa kopuła, spokojna plama z kadru. Bez kropek, żeby nie była powiększonym drzewem-grzybem.
func _dome(_variant: int) -> void:
	var r := 62.0
	var line := [Vector2(r * 0.92, -14)]
	for i in 11:
		var a := i * PI / 20.0
		line.append(Vector2(maxf(cos(a) * r, 0.001), sin(a) * 60.0))
	_add(Kit.lathe(line, 40), 2, func(p: Vector3) -> float: return smoothstep(-5.0, 60.0, p.y))


# --- Wielkie jezioro ---------------------------------------------------------------

## Brzeg jeziora: ile metrów od środka w kierunku a. Szerokie jajo z zatokami, bez równej elipsy.
static func lake_shore(a: float, half := Vector2(104, 54)) -> float:
	var r := half.x * half.y / sqrt(pow(half.y * cos(a), 2.0) + pow(half.x * sin(a), 2.0))
	return r * (1.0 + 0.075 * sin(a * 3.0 + 0.7) + 0.05 * sin(a * 5.0 + 2.1))


static func lake_water() -> ArrayMesh:
	return _made("_lake_water", 0, 0)


static func lake_bank() -> ArrayMesh:
	return _made("_lake_bank", 0, 0)


static func plain(kind: String, variant := 0, lod := 0) -> ArrayMesh:
	return _made("_" + kind, variant, lod)


func _lake_water(_variant: int) -> void:
	var seg := 144
	var v := PackedVector3Array([Vector3.ZERO])
	var ix := PackedInt32Array()
	var close := [0.0]
	var steps := [40.0, 26.0, 14.0, 9.0, 5.0, 2.0, -0.8]  # metry od brzegu
	for q: float in steps:
		for i in seg:
			var a := i * TAU / seg
			v.append(Vector3(cos(a), 0, sin(a)) * maxf(lake_shore(a) - q, 6.0))
			close.append(clampf(1.0 - q / 14.0, 0.0, 1.0))
	for i in seg:
		var q := (i + 1) % seg
		ix.append_array([0, 1 + i, 1 + q])
		for j in steps.size() - 1:
			var p := 1 + j * seg
			ix.append_array([p + i, p + seg + i, p + q, p + q, p + seg + i, p + seg + q])
	var next := [0]
	_add(Kit.fin(v, ix), 0, func(_p: Vector3) -> float:
		next[0] += 1
		return close[next[0] - 1], Transform3D(Basis(), Vector3(0, 0.08, 0)))


## Szeroka plaża z gliny w kolorze ścieżki; od lądu miękko wchodzi na nią mięta.
func _lake_bank(_variant: int) -> void:
	var seg := 220
	var rows := [[-3.0, -0.12], [-0.8, 0.04], [0.8, 0.16], [3.0, 0.2], [6.0, 0.12], [9.0, -0.06]]
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for q: Array in rows:
		for i in seg:
			var a := i * TAU / seg
			var fat := 1.0 + 0.45 * sin(a * 9.0) + 0.2 * sin(a * 17.0 + 1.0)
			v.append(Vector3(cos(a), 0, sin(a)) * (lake_shore(a) + float(q[0]) * (fat if float(q[0]) > 0.0 else 1.0)) + Vector3(0, float(q[1]), 0))
	for j in rows.size() - 1:
		for i in seg:
			var p := j * seg + i
			var q := j * seg + (i + 1) % seg
			ix.append_array([p, p + seg, q, q, p + seg, q + seg])
	_add(Kit.fin(v, ix), 0, func(p: Vector3) -> float: return clampf(0.4 + p.y * 2.5, 0.0, 1.0), Transform3D(), {"moss": func(p: Vector3, _n: Vector3) -> float:
		var a := atan2(p.z, p.x)
		return smoothstep(0.8, 4.5, Vector2(p.x, p.z).length() - lake_shore(a) + 1.2 * sin(a * 23.0))})


## Olbrzymi miskowaty liść z perłą, jak na małym stawie, ale na kilka metrów. Skala 1 = promień 1 m.
func _lily(variant: int) -> void:
	var r := 1.0
	_add(_wave(Kit.lathe(_soft([Vector2(0.03, 0.02), Vector2(r * 0.74, 0.02), Vector2(r, 0.16), Vector2(r * 0.95, 0.2), Vector2(r * 0.62, 0.07), Vector2(0.001, 0.06)], 2), 30), 5.0, r, 0.0, variant * 2.0, 0.05), 2, func(p: Vector3) -> float: return clampf(Vector2(p.x, p.z).length() / r, 0.0, 1.0), Transform3D(), {"sway": 0.03})
	_add(_ball(0.17, 12, 8), 3, 0.7, Transform3D(Basis(), Vector3(0.05, 0.19, 0)), {"glow": 0.6, "sway": 0.03})


## Wyspa: niski miętowy kopiec na ciosanych skałach. Promień ok. 11 m.
func _island(_variant: int) -> void:
	for q: Array in [[0.0, 0.0, 9.5, 1], [2.1, 7.0, 4.6, 2], [4.3, 7.5, 3.8, 3], [5.6, 6.5, 3.2, 4]]:
		var at := Vector3(cos(q[0]), 0, sin(q[0])) * float(q[1])
		var r: float = q[2]
		_add(_hewn(Vector3(r, 1.5 + r * 0.1, r * 0.9), 70 + int(q[3])), 1, func(p: Vector3) -> float: return clampf(0.35 + p.y * 0.3, 0.0, 1.0), Transform3D(Basis(Vector3.UP, q[0]), at + Vector3(0, 0.25, 0)),
			{"moss": func(p: Vector3, n: Vector3) -> float: return smoothstep(0.35, 0.75, n.y + 0.12 * sin(atan2(p.z, p.x) * 6.0))})


## Źródło przy domu zamiast stawu: gliniana misa z wodą, a nad nią gruby pęd, z którego kapie wielka kropla. Ok. 2 m wysokości.
func _spring(_variant: int) -> void:
	_add(_wave(Kit.lathe(_soft([Vector2(0.95, -0.08), Vector2(1.02, 0.18), Vector2(0.98, 0.42), Vector2(0.84, 0.5), Vector2(0.7, 0.42), Vector2(0.6, 0.22), Vector2(0.001, 0.2)], 3), 36), 6.0, 1.0, 0.3, 0.4, 0.03), 0, func(p: Vector3) -> float: return clampf(0.25 + p.y * 1.5, 0.0, 1.0),
		Transform3D(), {"moss": func(p: Vector3, _n: Vector3) -> float: return smoothstep(0.22, 0.02, p.y) * (0.9 if Vector2(p.x, p.z).length() > 0.8 else 0.0)})
	for q: Array in [[2.2, 0.36, 1], [2.75, 0.24, 2], [5.3, 0.3, 3]]:
		var r: float = q[1]
		_add(_hewn(Vector3(r, r * 0.8, r * 0.9), 40 + int(q[2])), 1, 0.6, Transform3D(Basis(Vector3.UP, q[0]), Vector3(cos(q[0]), 0, sin(q[0])) * 1.12 + Vector3(0, r * 0.3, 0)), {"moss": func(_p: Vector3, n: Vector3) -> float: return smoothstep(0.7, 0.95, n.y) * 0.8})
	# Pęd wyrasta zza misy, pochyla się nad wodę i zwija; pod zwojem wisi kropla.
	var pts := [Vector3(0, -0.2, -1.05), Vector3(0.1, 0.75, -1.2), Vector3(0, 1.6, -0.95)]
	for i in 11:
		var t := i / 10.0
		var a := PI - t * TAU * 1.2
		var q := 0.46 * (1.0 - t * 0.8)
		pts.append(Vector3(0, 1.95 + sin(a) * q, -0.42 + cos(a) * q))
	_add(Kit.tube(pts, 0.19, 0.075, 12, 4), 4, func(p: Vector3) -> float: return p.y / 2.4, Transform3D(), {"sway": func(p: Vector3) -> float: return 0.025 * maxf(p.y, 0.0)})
	for q: Array in [[0.5, 0.95], [-0.45, 1.25]]:
		_add(Kit.leaf(0.75, 0.42, 0.7, 0.2), 4, 0.75, Transform3D(Basis(Vector3.UP, q[0] * 2.4), Vector3(0, q[1] * 0.5, -1.12)), {"sway": 0.03})
	_add(Kit.lathe(_soft([Vector2(0.001, -0.2), Vector2(0.13, -0.08), Vector2(0.1, 0.06), Vector2(0.001, 0.24)], 3), 14), 3, 0.8, Transform3D(Basis(), Vector3(0, 1.28, -0.02)), {"glow": 0.7, "sway": 0.05})
