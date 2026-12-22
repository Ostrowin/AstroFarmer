class_name MarshFlora
extends DetailGen
## Rośliny bagna w nowym wyglądzie (docs/Bagno_nowy_styl_plan.md, szkic marsh_new_1b_sizes.jpg): mało grubych kształtów,
## czytelnych jako czarna plama, od kępy trawy po kolana do kwiatu-latarni 5 razy wyższego od farmera.
## Te same zasady siatek, materiałów i wariantów co DetailGen. Wybiera je MarshDetails, gdy bagno startuje w nowym wyglądzie.

const KINDS := ["m_grass", "m_grass_tall", "m_grass_dry", "m_grass_giant", "m_reeds", "m_reeds_giant", "m_bell", "m_bell_giant",
	"m_curl", "m_curl_giant", "m_lily"]
const STEM_LO := Color(0.16, 0.36, 0.3)
const STEM_HI := Color(0.36, 0.7, 0.42)


static func has_kind(kind: String) -> bool:
	return KINDS.has(kind)


static func mesh(kind: String, variant: int, material: Callable) -> ArrayMesh:
	return DetailGen.build(MarshFlora.new(), kind, variant, material)


# --- Trawa ----------------------------------------------------------------------

func _k_m_grass() -> void:
	_grass(_rng.randi_range(6, 8), 0.5, 0.11, Color(0.2, 0.5, 0.22), Color(0.7, 0.92, 0.36))


func _k_m_grass_tall() -> void:
	_grass(_rng.randi_range(7, 9), 1.0, 0.16, Color(0.17, 0.45, 0.22), Color(0.66, 0.9, 0.36))


func _k_m_grass_dry() -> void:
	_grass(_rng.randi_range(6, 8), 0.36, 0.09, Color(0.4, 0.55, 0.22), Color(0.95, 0.98, 0.5))


func _k_m_grass_giant() -> void:
	_grass(9, 4.0, 0.62, Color(0.14, 0.42, 0.22), Color(0.62, 0.88, 0.36))


func _grass(n: int, height: float, width: float, c0: Color, c1: Color) -> void:
	for i in n:
		var a := TAU * i / n + _rng.randf_range(-0.3, 0.3)
		var out := Vector3(cos(a), 0, sin(a))
		var inner := i % 3 == 0  # co trzeci liść stoi prosto, reszta się rozchyla
		var length := height * _rng.randf_range(0.8, 1.2) * (1.15 if inner else 1.0)
		var dir := (Vector3.UP + out * (0.12 if inner else 0.4)).normalized()
		var pts := _arc(out * height * 0.07 + Vector3(0, -0.06 * height, 0), dir, length, 0.35 if inner else _rng.randf_range(0.6, 1.0), out, 5)
		_leaf("Sedge", pts, width * _rng.randf_range(0.85, 1.15), out, c0, c1 * _rng.randf_range(0.9, 1.08), func(t: float) -> float: return 1.0 - t * t, 0.12)


## Szeroki liść złożony wzdłuż środka. Szerokość z `shape(t)`. Normalne ciągną w górę, żeby kępa łapała światło jak ziemia.
func _leaf(surf_name: String, pts: PackedVector3Array, width: float, out: Vector3, c0: Color, c1: Color, shape: Callable, fold: float) -> void:
	var s := _s(surf_name)
	var start := s.verts.size()
	var side := out.cross(Vector3.UP).normalized()
	for i in pts.size():
		var t := float(i) / (pts.size() - 1)
		var w := width * 0.5 * float(shape.call(t))
		var face := side.cross(_tangent(pts, i)).normalized()
		if face.y < 0.0:
			face = -face
		var n := (face + Vector3.UP * 0.8).normalized()
		var col := c0.lerp(c1, t)
		col.a = 0.0
		_v(s, pts[i] - side * w + face * w * fold, n - side * 0.3, Vector2(t, 0.0), col)
		_v(s, pts[i] - face * w * fold, n, Vector2(t, 0.5), col * 0.88)
		_v(s, pts[i] + side * w + face * w * fold, n + side * 0.3, Vector2(t, 1.0), col)
	for i in pts.size() - 1:
		for k in 2:
			var a := start + i * 3 + k
			_tri(s, a, a + 3, a + 1, s.normals[a])
			_tri(s, a + 1, a + 3, a + 4, s.normals[a + 1])


# --- Pałki ----------------------------------------------------------------------

func _k_m_reeds() -> void:
	_reeds(_rng.randi_range(3, 5), 1.9, 7)


func _k_m_reeds_giant() -> void:
	_reeds(_rng.randi_range(3, 4), 5.6, 9)


func _reeds(n: int, height: float, sides: int) -> void:
	var u := height / 1.9
	for i in n:
		var a := TAU * i / n + _rng.randf_range(-0.4, 0.4)
		var out := Vector3(cos(a), 0, sin(a))
		var h := height * _rng.randf_range(0.72, 1.12)
		var pts := _smooth3(PackedVector3Array([out * 0.14 * u - Vector3(0, 0.4, 0), out * 0.18 * u + Vector3(0, h * 0.5, 0),
			out * (0.18 * u + h * 0.1) + Vector3(0, h, 0)]), 5)
		_tube("Reed", pts, 0.042 * u, 0.03 * u, maxi(sides - 2, 5), STEM_LO, STEM_HI)
		var top := pts[pts.size() - 1]
		var d := (top - pts[pts.size() - 2]).normalized()
		var col := func(t: float, _a: float, _p: Vector3) -> Color: return Color(1.75, 1.6, 1.45, 0.0) * (0.75 + 0.35 * t)
		var r := 0.092 * u
		_tube_c("Cattail", PackedVector3Array([top - d * 0.17 * u, top - d * 0.13 * u, top + d * 0.2 * u, top + d * 0.28 * u, top + d * 0.31 * u]),
			[r * 0.35, r, r * 0.95, r * 0.6, 0.002], sides, col)
	for i in 2:
		var a := _rng.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		_leaf("Sedge", _arc(-Vector3(0, 0.3, 0), (Vector3.UP + out * 0.25).normalized(), height * 0.65, 0.6, out, 5), 0.13 * u, out,
			Color(0.17, 0.45, 0.22), Color(0.6, 0.85, 0.36), func(t: float) -> float: return 1.0 - t * t, 0.12)


# --- Kwiat akcentu ----------------------------------------------------------------

func _k_m_bell() -> void:
	var n := 1 + _variant % 3
	for i in n:
		var a := TAU * i / n + _rng.randf_range(-0.3, 0.3)
		var h: float = [0.92, 0.7, 0.52][i] * _rng.randf_range(0.92, 1.08)
		var d := Vector3(cos(a), 0, sin(a))
		var tip := d * 0.4 * h + Vector3(0, h * 0.86, 0)
		_tube("Curl", _smooth3(PackedVector3Array([d * 0.03 - Vector3(0, 0.1, 0), d * 0.02 + Vector3(0, h * 1.0, 0), d * 0.34 * h + Vector3(0, h * 1.32, 0), tip]), 9),
			0.045, 0.026, 7, STEM_LO, STEM_HI)
		_bellcap(tip, d, h * 0.95, 18)
	for i in 3:
		var a := TAU * i / 3 + 0.6
		var out := Vector3(cos(a), 0, sin(a))
		_leaf("BigLeaf", _arc(out * 0.03, (Vector3.UP + out).normalized(), 0.45, 1.0, out, 5), 0.2, out, Color(0.16, 0.42, 0.24), Color(0.4, 0.7, 0.34),
			_paddle, 0.2)


## Kwiat-latarnia: jeden wielki klosz nad ścieżką i dwa pąki niżej.
func _k_m_bell_giant() -> void:
	var h := 9.6
	var pts := _spline(PackedVector3Array([Vector3(0, -0.6, 0), Vector3(-0.05, 0.3, 0) * h, Vector3(0.01, 0.68, 0) * h, Vector3(0.13, 0.95, 0) * h,
		Vector3(0.29, 0.96, 0) * h, Vector3(0.35, 0.84, 0) * h]), 5)
	_tube("Curl", pts, h * 0.05, h * 0.02, 12, STEM_LO, STEM_HI)
	_bellcap(pts[pts.size() - 1], Vector3.RIGHT, h * 0.42, 32)
	for bud: Array in [[Vector3(-0.2, 0.6, 0.03) * h, 0.18], [Vector3(0.17, 0.5, 0.05) * h, 0.13]]:
		var e: Vector3 = bud[0]
		var b := Vector3(-0.035 * h, e.y - h * 0.16, 0)
		_tube("Curl", _spline(PackedVector3Array([b, b.lerp(e, 0.6) + Vector3(0, h * 0.05, 0), e + Vector3(0, h * 0.025, 0), e]), 4), h * 0.02, h * 0.012, 8, STEM_LO, STEM_HI)
		_bellcap(e, Vector3(signf(e.x), 0, 0), h * float(bud[1]), 18)
	for i in 5:
		var a := TAU * i / 5 + _rng.randf_range(-0.2, 0.2)
		var out := Vector3(cos(a), 0, sin(a))
		_leaf("BigLeaf", _arc(out * h * 0.02, (Vector3.UP * 1.6 + out).normalized(), h * 0.3, 1.5, out, 8), h * 0.17, out,
			Color(0.14, 0.38, 0.22), Color(0.4, 0.7, 0.34), _paddle, 0.2)


static func _paddle(t: float) -> float:
	return 0.1 + 0.9 * pow(sin(pow(t, 0.62) * PI), 0.8)


## Klosz: szeroki, falujący brzeg w kolorze akcentu świeci, góra jest ciemniejsza. W środku kropla.
func _bellcap(at: Vector3, lean: Vector3, size: float, seg: int) -> void:
	var b := _basis((Vector3.UP + lean * 0.2).normalized())
	var prof: Array[Vector2] = []
	for p: Vector2 in [Vector2(0.004, 0.05), Vector2(0.11, 0.02), Vector2(0.18, -0.07), Vector2(0.22, -0.2), Vector2(0.27, -0.32), Vector2(0.39, -0.43), Vector2(0.41, -0.41)]:
		prof.append(p * size)
	_lathe("Bellcap", at, b, prof, 0.0, TAU, seg, 0.05, 5.0, _rng.randf() * TAU, Color(0.62, 0.5, 0.75, 0.0), Color(1, 1, 1, 1), false)
	var drop := func(_t: float, _a: float, _p: Vector3) -> Color: return Color.WHITE
	var y := b.y * size
	_tube_c("BellDrop", PackedVector3Array([at - y * 0.3, at - y * 0.36, at - y * 0.46, at - y * 0.55, at - y * 0.58]),
		[0.01 * size, 0.055 * size, 0.08 * size, 0.045 * size, 0.002], maxi(seg / 3, 7), drop)


# --- Zwinięty pęd i lilia -----------------------------------------------------------

func _k_m_curl() -> void:
	_curl(_rng.randf_range(1.5, 2.1), 0.085, 9, 30)


func _k_m_curl_giant() -> void:
	_curl(8.0, 0.078, 13, 44)


func _curl(h: float, thick: float, sides: int, n: int) -> void:
	var turns := _rng.randf_range(1.3, 1.5)
	var cp := PackedVector3Array([Vector3(0, -0.5, 0), Vector3(h * 0.06, h * 0.35, 0), Vector3(-h * 0.03, h * 0.75, 0)])
	for i in 13:
		var t := i / 12.0
		var a := PI - t * TAU * turns
		var q := h * 0.24 * (1.0 - t * 0.86)
		cp.append(Vector3(h * 0.21 + cos(a) * q, h * 0.92 + sin(a) * q, h * 0.05 * t))
	var fine := _spline(cp, 6)
	var pts := PackedVector3Array()
	var radii := []
	for i in n:
		var t := float(i) / (n - 1)
		pts.append(_along(fine, t))
		radii.append(h * thick * lerpf(1.0, 0.3, t) * (1.0 + 0.35 * maxf(0.0, 1.0 - t * 9.0)))
	_tube_c("Curl", pts, radii, sides, func(t: float, _a: float, _p: Vector3) -> Color:
		var c := STEM_LO.lerp(STEM_HI, t)
		return Color(c.r, c.g, c.b, 0.0))


## Jeden wielki liść z wycięciem i zawiniętym brzegiem.
func _k_m_lily() -> void:
	var r := _rng.randf_range(0.55, 0.95)
	var notch := _rng.randf_range(0.35, 0.6)
	var prof: Array[Vector2] = [Vector2(0.0, 0.012), Vector2(r * 0.6, 0.012), Vector2(r * 0.93, 0.025), Vector2(r, 0.12 * r + 0.02)]
	_lathe("LilyPad", Vector3.ZERO, Basis(Vector3.UP, _rng.randf() * TAU), prof, notch * 0.5, TAU - notch * 0.5, 24, 0.035, 3.0, _rng.randf() * TAU,
		Color(0.24, 0.5, 0.26), Color(0.46, 0.74, 0.34), false)


## Gładka krzywa przez wszystkie punkty (`sub` odcinków między sąsiednimi).
func _spline(cp: PackedVector3Array, sub: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	var last := cp.size() - 1
	for i in last:
		for k in sub:
			out.append(cp[i].cubic_interpolate(cp[i + 1], cp[maxi(i - 1, 0)], cp[mini(i + 2, last)], float(k) / sub))
	out.append(cp[last])
	return out
