extends "res://tools/farm_models/flora.gd"
## Trzy drzewa łąki i kamienny łuk (docs/Laka_nowy_styl_plan.md, kroki 6 i 8). Zapis części i odcieni jak w flora.gd,
## więc maluje je ten sam materiał (LandFlora.material), a łuk materiał gór (land_mountain.gdshader).
## Do pliku dla gry zapisuje je tools/meadow_models/build.gd.
##   ribbon: drzewo ze wstęgami (części: pień, wstęgi, wstęgi drugiego koloru)
##   parasol: parasol z lampionami (pień, wierzch, spód, lampiony)
##   lantern: świecznik z lampionami (pień, płatki, lampiony)

## Zwis wstęgi w metrach (skala 1), który w COLOR.b ma wartość 1; ta sama liczba jest w land_flora.gdshaderinc.
const HANG := 16.0
const VARIANTS := {"ribbon": 3, "parasol": 3, "lantern": 2, "arch": 1}


static func make(kind: String, variant: int, lod := 0) -> ArrayMesh:
	var b = new()
	b._rng.seed = hash(kind) + variant * 101
	b._lod = lod
	b.call("_" + kind, variant)
	return b._done()


# --- Drzewo ze wstęgami ------------------------------------------------------------

## Gruby, krzywy pień i kopuła z szerokich wstęg, które spływają prawie do ziemi. Każdy wariant krzywi się inaczej.
func _ribbon(variant: int) -> void:
	var h: float = [8.6, 6.4, 10.4][variant]
	var wide: float = [4.3, 5.0, 3.5][variant]
	var lean: Vector3 = [Vector3(1.5, 0, 0.3), Vector3(-0.7, 0, 0.5), Vector3(-1.9, 0, -0.6)][variant]
	var r: float = [0.72, 0.85, 0.66][variant]
	var top := lean + Vector3(0, h * 0.9, 0)
	var bow := lean.cross(Vector3.UP).normalized() * h * 0.1
	_add(_trunk([Vector3(0, -0.5, 0), bow * 0.8 + lean * 0.05 + Vector3(0, h * 0.26, 0), lean * 0.75 - bow * 0.5 + Vector3(0, h * 0.56, 0), top], r, r * 0.45,
		[24, 8, 5][_lod], [9, 3, 1][_lod], 2.6, 0.2), 0, _bark(h))
	if _lod == 2:
		_ribbon_skirt(top, wide, h)
		return
	# Wewnętrzna warstwa jest ciemniejsza i krótsza: daje głębię między wstęgami.
	var outer: int = [22, 16][_lod]
	for layer in 2:
		var n: int = outer if layer else int(outer * 0.6)
		for i in n:
			var a := (i + 0.5 * layer) * TAU / n + _rng.randf_range(-0.07, 0.07)
			var side := 1.0 + 0.16 * sin(a * 2.0 + variant * 2.0)
			var reach := wide * side * (_rng.randf_range(0.93, 1.06) if layer else 0.76)
			var low := h * (_rng.randf_range(0.1, 0.3) if layer else _rng.randf_range(0.34, 0.46))
			var d := Vector3(cos(a), 0, sin(a))
			var rise := h * (0.1 if layer else 0.02)
			var pts := [top + d * reach * 0.06 + Vector3(0, rise * 1.05, 0), top + d * reach * 0.46 + Vector3(0, rise, 0),
				top + d * reach * 0.86 - Vector3(0, h * 0.12, 0), Vector3(top.x, 0, top.z) + d * reach * 1.0 + Vector3(0, lerpf(low, top.y, 0.45), 0),
				Vector3(top.x, 0, top.z) + d * reach * _rng.randf_range(0.9, 1.02) + Vector3(0, low, 0)]
			var second := layer == 1 and (i % 5 == 1 or i % 7 == 3)
			_strip(pts, d, TAU * reach / n * (_rng.randf_range(0.5, 0.64) if layer else 0.62), 2 if second else 1, 0.62 if layer else 0.12, (-0.2 if i % 2 else 0.2) + _rng.randf_range(-0.1, 0.12), _rng.randf_range(0.46, 0.72), top.y + rise)


## Wstęga: szeroka, lekko wypukła, z długim czubkiem. Nocą świeci od `lit` (0 góra, 1 czubek) w dół.
## `hang`: wysokość zaczepu; zapisany zwis (COLOR.b) pozwala materiałowi unieść wstęgę przed kamerą. Bez niej wstęga się nie unosi.
## Domyślne wartości są dla Weepstalkera, przyjętego już przez autora.
func _strip(line: Array, out: Vector3, half: float, part: int, shade: float, vary: float, lit := 0.74, hang := -1.0) -> void:
	var q := Kit.smooth(line, [3 if hang < 0.0 else 4, 2][_lod])
	var n := q.size()
	var across := out.cross(Vector3.UP).normalized()
	var base: int = _begin()
	for j in n:
		var u := j / float(n - 1)
		var t: Vector3 = ((q[mini(j + 1, n - 1)] as Vector3) - (q[maxi(j - 1, 0)] as Vector3)).normalized()
		var normal := across.cross(t).normalized()
		if normal.dot(out + Vector3.UP) < 0.0:
			normal = -normal
		var w := half * smoothstep(-0.25, 0.4, u) * (1.0 - pow(u, 5.0 if hang < 0.0 else 7.0)) + 0.02
		for k in 3:
			var s := k - 1.0
			var p: Vector3 = q[j] + across * w * s + normal * w * 0.22 * (1.0 - s * s)
			_vertex(p, (normal + across * s * 0.45).normalized(), clampf(shade + vary + 0.25 * (1.0 - u) * signf(shade - 0.3) - 0.14 * absf(s), 0.0, 1.0),
				part, 0.3 * u * u, (0.85 if hang < 0.0 else 0.5) * smoothstep(lit, 1.0, u), 0.8, maxf(hang - p.y, 0.0) / HANG if hang >= 0.0 else 0.0)
	for j in n - 1:
		for k in 2:
			var a := base + j * 3 + k
			_d["i"].append_array([a, a + 1, a + 3, a + 1, a + 4, a + 3])


## Z daleka: jedna kopuła z postrzępionym brzegiem i na przemian jasnymi pasami.
func _ribbon_skirt(top: Vector3, wide: float, h: float) -> void:
	var seg := 24
	var base: int = _begin()
	var rows := [[0.01, 1.13, 0.85], [0.42, 1.1, 0.8], [0.76, 0.98, 0.7], [0.96, 0.78, 0.55], [1.02, 0.5, 0.45], [0.95, 0.2, 0.4]]
	for j in rows.size():
		for i in seg:
			var a := i * TAU / seg
			var d := Vector3(cos(a), 0, sin(a))
			var y := top.y * float(rows[j][1])
			if j == rows.size() - 1:
				y = h * (0.08 if i % 2 else 0.34)
			_vertex(Vector3(top.x, y, top.z) + d * wide * float(rows[j][0]), (d + Vector3.UP * (1.2 - j * 0.3)).normalized(),
				float(rows[j][2]) + (0.2 if i % 2 else -0.2), 2 if i % 6 == 1 else 1, 0.0, 0.6 if j == rows.size() - 1 else 0.0, 0.8)
	for j in rows.size() - 1:
		for i in seg:
			var a := base + j * seg + i
			var b := base + j * seg + (i + 1) % seg
			_d["i"].append_array([a, b, a + seg, b, b + seg, a + seg])


# --- Parasol z lampionami ------------------------------------------------------------

## Gruby, wygięty pień i szeroki, przekrzywiony parasol z ząbkowanym brzegiem. Trzeci wariant ma dwa piętra.
func _parasol(variant: int) -> void:
	var h: float = [6.6, 5.0, 8.4][variant]
	var r: float = [3.4, 3.1, 3.3][variant]
	var bend: Vector3 = [Vector3(1.4, 0, 0.2), Vector3(-1.3, 0, 0.5), Vector3(-1.0, 0, -0.7)][variant]
	var top := bend * 0.75 + Vector3(0, h * 0.92, 0)
	_add(_trunk([Vector3(0, -0.5, 0), bend * 0.95 + Vector3(0, h * 0.3, 0), bend * 1.25 + Vector3(0, h * 0.62, 0), top], h * 0.085, h * 0.05,
		[22, 8, 5][_lod], [8, 3, 1][_lod], 2.2, 0.16), 0, _bark(h))
	var tilt := Basis(Vector3.BACK, [-0.2, 0.26, 0.14][variant]) * Basis(Vector3.RIGHT, [0.08, -0.1, 0.16][variant])
	_shade_roof(Transform3D(tilt, top), r, 7 + variant, h * 0.92)
	if variant == 2:
		_shade_roof(Transform3D(Basis(Vector3.BACK, -0.3), bend * 1.2 + Vector3(0, h * 0.56, 0)), r * 0.6, 6, h * 0.56)


func _shade_roof(at: Transform3D, r: float, lobes: int, high: float) -> void:
	var seg: int = lobes * [7, 3, 2][_lod]
	var roof := Kit.lathe(_soft([Vector2(r * 0.98, -r * 0.13), Vector2(r * 1.02, -r * 0.05), Vector2(r * 0.74, r * 0.16), Vector2(r * 0.34, r * 0.27), Vector2(0.001, r * 0.36)], [3, 2, 1][_lod]), seg)
	_add(_scallop(roof, r, lobes), 1, func(p: Vector3) -> float: return clampf(0.2 + 0.9 * smoothstep(-r * 0.12, r * 0.34, p.y) - 0.24 * pow(absf(sin(atan2(p.z, p.x) * lobes * 0.5)), 8.0), 0.0, 1.0), at, {"sway": 0.04, "through": 0.3})
	var under := Kit.lathe([Vector2(0.001, r * 0.1), Vector2(r * 0.6, r * 0.05), Vector2(r * 0.98, -r * 0.13)], seg)
	var from: int = _begin()
	_add(_scallop(under, r, lobes), 2, func(p: Vector3) -> float: return Vector2(p.x, p.z).length() / r, at, {"sway": 0.04, "through": 0.25})
	for k in range(from, _d["v"].size()):  # nocą świeci tylko zewnętrzna część spodu
		var q: Vector3 = at.affine_inverse() * (_d["v"][k] as Vector3)
		_d["uv2"][k] = Vector2(0.16 * smoothstep(0.55, 1.0, Vector2(q.x, q.z).length() / r), 0.25)
	var n: int = [lobes, lobes, 3][_lod]
	for i in n:
		var a := (i + 0.5) * TAU / n
		var out := r * (0.62 + 0.24 * _rng.randf())
		var hook := at * Vector3(cos(a) * out, r * 0.0, sin(a) * out)
		var drop := minf(high * _rng.randf_range(0.1, 0.3), hook.y - 2.4)
		var size := r * _rng.randf_range(0.09, 0.14)
		if _lod < 2:
			_add(Kit.tube([hook + Vector3(0, 0.1, 0), hook - Vector3(0, drop * 0.5, 0), hook - Vector3(0, drop, 0)], 0.045, 0.035, [5, 3][_lod], 1), 0, 0.5, Transform3D(), {"sway": func(p: Vector3) -> float: return 0.05 + 0.1 * clampf((hook.y - p.y) / drop, 0.0, 1.0)})
		_add(_drop(size), 3, func(p: Vector3) -> float: return clampf(0.42 - p.y / size * 0.5, 0.0, 1.0), Transform3D(Basis(), hook - Vector3(0, drop + size * 0.9, 0)), {"sway": 0.15, "glow": 0.55})


## Ząbkowany brzeg: między żebrami parasol opada, na żebrach wychodzi w szpic.
func _scallop(m: ArrayMesh, r: float, lobes: int) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for k in v.size():
		var out := Vector2(v[k].x, v[k].z).length() / r
		var edge := smoothstep(0.35, 1.0, out)
		var rib := absf(sin(atan2(v[k].z, v[k].x) * lobes * 0.5))
		var grow := 1.0 - 0.13 * edge * rib
		v[k] = Vector3(v[k].x * grow, v[k].y + r * 0.07 * edge * rib - r * 0.05 * edge, v[k].z * grow)
	return Kit.fin(v, arr[Mesh.ARRAY_INDEX])


## Kropla lampionu: szeroka u dołu, czubek u góry.
func _drop(size: float) -> ArrayMesh:
	return Kit.lathe(_soft([Vector2(0.001, -size), Vector2(size * 0.8, -size * 0.55), Vector2(size * 0.85, size * 0.05), Vector2(size * 0.3, size * 0.8), Vector2(0.001, size * 1.25)], [4, 2, 1][_lod]), [20, 8, 5][_lod])


# --- Świecznik z lampionami ------------------------------------------------------------

## Pękaty pień, z którego wyrastają grube ramiona zwinięte jak haki. Na każdym wisi wielki lampion pod kapturem z płatków.
func _lantern(variant: int) -> void:
	var h: float = [6.8, 5.2][variant]
	var arms: int = [5, 4][variant]
	var bow: float = [0.7, -0.9][variant]
	var neck := Vector3(bow * 0.4, h * 0.5, 0)
	_add(_trunk([Vector3(0, -0.5, 0), Vector3(bow, h * 0.2, 0.2), Vector3(bow * 0.9, h * 0.38, 0), neck], h * 0.12, h * 0.085, [24, 9, 5][_lod], [8, 3, 1][_lod], 2.0, 0.2), 0, _bark(h * 0.9))
	for i in arms:
		var a := i * TAU / arms + variant * 0.5
		var d := Vector3(cos(a), 0, sin(a))
		var high: float = h * ([0.52, 0.3, 0.42, 0.24, 0.36][i] as float)
		var reach: float = h * ([0.24, 0.42, 0.33, 0.44, 0.3][i] as float)
		var size: float = h * ([0.135, 0.108, 0.12, 0.1, 0.112][i] as float)
		var peak := neck + d * reach * 0.7 + Vector3(0, high, 0)
		var end := neck + d * (reach + size * 1.4) + Vector3(0, high - size * 1.7, 0)
		_add(Kit.tube([neck - Vector3(0, h * 0.06, 0), neck + d * reach * 0.42 + Vector3(0, high * 0.3, 0), neck + d * reach * 0.42 + Vector3(0, high * 0.8, 0), peak + Vector3(0, size * 0.5, 0), end], h * 0.062, h * 0.028,
			[14, 6, 4][_lod], [7, 3, 1][_lod]), 0, _bark(h * 1.05), Transform3D(), {"sway": func(p: Vector3) -> float: return 0.05 * clampf((p.y - neck.y) / high, 0.0, 1.0)})
		_add(_drop(size * 1.25), 2, func(p: Vector3) -> float: return clampf(0.42 - p.y / size * 0.5, 0.0, 1.0), Transform3D(Basis(), end - Vector3(0, size * 1.35, 0)), {"sway": 0.09, "glow": 0.45})
		var petals: int = [5, 5, 4][_lod]
		for k in petals:
			var b := k * TAU / petals + i
			var f := Vector3(cos(b), 0, sin(b))
			_petal(end + Vector3(0, size * 0.35, 0), f, size * 2.5, size * 0.95)


## Szeroki płat, który opada nad lampionem.
func _petal(at: Vector3, out: Vector3, long: float, half: float) -> void:
	var across := out.cross(Vector3.UP).normalized()
	var base: int = _begin()
	var rows := [Vector3(0.0, 0.05, 0.3), Vector3(0.3, 0.1, 0.9), Vector3(0.62, -0.08, 1.0), Vector3(0.82, -0.42, 0.7), Vector3(0.86, -0.78, 0.06)]
	if _lod == 0:
		rows = Array(Kit.smooth(rows, 3))
	for j in rows.size():
		var down := j * 4.0 / (rows.size() - 1)
		for k in 3:
			var s := k - 1.0
			var p := at + out * long * float(rows[j][0]) + Vector3(0, long * float(rows[j][1]) - half * 0.22 * absf(s), 0) + across * half * float(rows[j][2]) * s
			_vertex(p, (out * down * 0.3 + Vector3.UP * (1.2 - down * 0.2) + across * s * 0.4).normalized(), clampf(0.85 - down * 0.1 - 0.2 * absf(s), 0.0, 1.0), 1, 0.08, 0.0, 0.7)
	for j in rows.size() - 1:
		for k in 2:
			var a := base + j * 3 + k
			_d["i"].append_array([a, a + 1, a + 3, a + 1, a + 4, a + 3])


# --- Łuk na horyzoncie ----------------------------------------------------------------

## Kamienny łuk: prześwit ok. 84 m, środek prześwitu 64 m nad ziemią. Krzywy, jedna noga grubsza.
func _arch(_variant: int) -> void:
	var line := [Vector3(-84, -80, 8), Vector3(-72, 20, 2), Vector3(-65, 62, 0), Vector3(-42, 106, -2), Vector3(0, 128, 0), Vector3(40, 110, 3), Vector3(61, 66, 0), Vector3(65, 22, -3), Vector3(80, -80, -7)]
	var q := Kit.smooth(line, 7)
	var n := q.size()
	var seg := 16
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for j in n:
		var u := j / float(n - 1)
		var t: Vector3 = ((q[mini(j + 1, n - 1)] as Vector3) - (q[maxi(j - 1, 0)] as Vector3)).normalized()
		var x := t.cross(Vector3.BACK).normalized()
		var fat := lerpf(27.0, 21.0, u) * (1.0 - 0.3 * sin(u * PI)) * (1.0 + 0.1 * sin(u * 31.0) + 0.07 * sin(u * 57.0 + 2.0))
		for i in seg:
			var a := i * TAU / seg
			var c := cos(a)
			# Na zewnątrz garby jak wielkie bloki, od środka gładko, żeby prześwit był czytelny.
			var bump := 1.0 + (0.34 * absf(sin(u * 19.0 + a * 0.5)) + 0.16 * sin(u * 43.0 - a * 2.0)) * smoothstep(-0.2, 0.8, -c)
			v.append((q[j] as Vector3) + (x * c + Vector3.BACK * sin(a) * 0.8) * fat * bump)
	for j in n - 1:
		for i in seg:
			var a := j * seg + i
			var b := j * seg + (i + 1) % seg
			ix.append_array([a, b, a + seg, b, b + seg, a + seg])
	_add(Kit.fin(v, ix), 0, func(p: Vector3) -> float: return clampf(0.2 + p.y / 170.0, 0.0, 1.0), Transform3D(), {"moss": func(p: Vector3, normal: Vector3) -> float: return smoothstep(0.45, 0.8, absf(normal.y)) * smoothstep(60.0, 110.0, p.y)})


# --- Siatka bez pośrednika ---------------------------------------------------------

func _begin() -> int:
	if _d.is_empty():
		_d = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "uv": PackedVector2Array(), "uv2": PackedVector2Array(), "i": PackedInt32Array()}
	return _d["v"].size()


func _vertex(p: Vector3, n: Vector3, shade: float, part: int, sway: float, glow: float, through: float, hang := 0.0) -> void:
	_d["v"].append(p)
	_d["n"].append(n)
	_d["c"].append(Color(clampf(shade, 0.0, 1.0), 0.0, hang, 1.0))
	_d["uv"].append(Vector2(part, sway))
	_d["uv2"].append(Vector2(glow, through))
