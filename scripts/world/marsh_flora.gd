class_name MarshFlora
extends DetailGen
## Rośliny bagna w nowym wyglądzie (docs/Bagno_nowy_styl_plan.md, szkic marsh_new_1b_sizes.jpg): mało grubych kształtów,
## czytelnych jako czarna plama, od kępy trawy po kolana do kwiatu-latarni 5 razy wyższego od farmera.
## Te same zasady siatek, materiałów i wariantów co DetailGen. Wybiera je MarshDetails, gdy bagno startuje w nowym wyglądzie.

const KINDS := ["m_grass", "m_grass_tall", "m_grass_dry", "m_grass_giant", "m_reeds", "m_reeds_giant", "m_reeds_safe", "m_bell", "m_bell_giant",
	"m_curl", "m_curl_giant", "m_lily", "m_root_s", "m_root_m", "m_root_l", "m_gnarl", "m_stilt", "m_weep_s", "m_weep_l", "m_fan", "m_mound", "m_knees", "m_log",
	"m_rib", "m_rib_broken", "m_vertebra", "m_skull", "m_bone", "m_nest", "m_stump_a", "m_stump_b",
	"m_item_iron", "m_item_gland", "m_item_bones", "m_item_tooth", "m_item_plan"]
const BONE_HI := Color(0.84, 0.77, 0.6)
const BONE_LO := Color(0.42, 0.33, 0.47)
const BONE_MOSS := Color(0.3, 0.5, 0.26)
const BONE_DARK := Color(0.13, 0.07, 0.16)
const NEST_DARK := Color(0.12, 0.06, 0.13)
const TWIG_LO := Color(0.24, 0.15, 0.2)
const TWIG_HI := Color(0.54, 0.38, 0.32)
const WOOD_LO := Color(0.6, 0.32, 0.2)
const WOOD_HI := Color(0.86, 0.68, 0.42)
const BARK_LO := Color(0.3, 0.36, 0.32)
const BARK_HI := Color(0.46, 0.52, 0.4)
const BARK_MOSS := Color(0.4, 0.6, 0.27)
const DEAD_LO := Color(0.4, 0.38, 0.36)
const DEAD_HI := Color(0.58, 0.54, 0.46)
const LEAF_LO := Color(0.18, 0.46, 0.27)
const LEAF_HI := Color(0.62, 0.95, 0.42)
## Drzewo na szczudłach: korzenie (kąt, odległość stopy od środka), takie same w każdym wariancie, bo liczy się z nich kolizja.
const STILT_H := 24.0
const STILT_FEET := [Vector2(0.25, 6.0), Vector2(1.35, 7.0), Vector2(2.3, 6.4), Vector2(3.4, 6.9), Vector2(4.4, 6.1), Vector2(5.4, 7.1)]
## Bryły krzewu Kłąb: (x, y, z) środka i promień, wysokość połowy bryły, w częściach wysokości krzewu.
const MOUND_H := 4.6
const MOUND_PADS := [[Vector3(-0.2, 0.14, 0.0), 0.62, 0.3], [Vector3(0.32, 0.26, 0.05), 0.46, 0.28], [Vector3(-0.1, 0.48, -0.04), 0.36, 0.22]]
const STEM_LO := Color(0.16, 0.36, 0.3)
const STEM_HI := Color(0.36, 0.7, 0.42)


static func has_kind(kind: String) -> bool:
	return KINDS.has(kind)


static func mesh(kind: String, variant: int, material: Callable) -> ArrayMesh:
	return DetailGen.build(MarshFlora.new(), kind, variant, material)


# --- Trawa ----------------------------------------------------------------------

func _k_m_grass() -> void:
	_grass(_rng.randi_range(6, 8), 0.5, 0.11, Color(0.28, 0.66, 0.28), Color(0.98, 1.2, 0.5))


func _k_m_grass_tall() -> void:
	_grass(_rng.randi_range(7, 9), 1.0, 0.16, Color(0.24, 0.6, 0.28), Color(0.92, 1.18, 0.5))


func _k_m_grass_dry() -> void:
	_grass(_rng.randi_range(6, 8), 0.36, 0.09, Color(0.5, 0.7, 0.28), Color(1.2, 1.25, 0.6))


func _k_m_grass_giant() -> void:
	_grass(9, 4.0, 0.62, Color(0.2, 0.55, 0.28), Color(0.85, 1.15, 0.48))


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
	_reeds(_rng.randi_range(3, 5), 1.9, 7, true)


func _k_m_reeds_giant() -> void:
	_reeds(_rng.randi_range(3, 4), 5.6, 9, true)


func _k_m_reeds_safe() -> void:
	_reeds(_rng.randi_range(3, 5), 1.9, 7, false)


## Główka mówi graczowi, co jest w wodzie: zamknięty szpon = łęg pijawek, paciorki = bezpieczna płycizna.
func _reeds(n: int, height: float, sides: int, claw: bool) -> void:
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
		if claw:
			_claw_head(top, d, u, sides, 1.3 if height < 3.0 else 1.0)
		else:
			_bead_head(top, d, u, sides + 3)
	for i in 2:
		var a := _rng.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		_leaf("Sedge", _arc(-Vector3(0, 0.3, 0), (Vector3.UP + out * 0.25).normalized(), height * 0.65, 0.6, out, 5), 0.13 * u, out,
			Color(0.17, 0.45, 0.22), Color(0.6, 0.85, 0.36), func(t: float) -> float: return 1.0 - t * t, 0.12)


static func _husk(t: float, _a: float, _p: Vector3) -> Color:
	return Color(1.75, 1.6, 1.45, 0.0) * (0.75 + 0.4 * t)


## Strąk z trzema szponami zamkniętymi wokół przygaszonego ziarna. `thick`: małe pałki mają grubsze szpony.
func _claw_head(top: Vector3, dir: Vector3, u: float, sides: int, thick: float) -> void:
	var b := _basis(dir)
	var at := func(x: float, y: float, a: float) -> Vector3: return top + b * Vector3(cos(a) * x, y, sin(a) * x) * u
	_tube_c("Cattail", PackedVector3Array([at.call(0, -0.2, 0), at.call(0, -0.1, 0), at.call(0, 0.02, 0), at.call(0, 0.1, 0), at.call(0, 0.12, 0)]),
		[0.035 * u, 0.1 * u, 0.115 * u, 0.075 * u, 0.002], sides, _husk)
	for i in 3:
		var a := TAU * i / 3.0
		var pts := _spline(PackedVector3Array([at.call(0.06, -0.02, a), at.call(0.17, 0.1, a), at.call(0.19, 0.27, a), at.call(0.07, 0.42, a), at.call(-0.01, 0.45, a)]), 2)
		var radii := []
		for k in pts.size():
			radii.append(lerpf(0.058, 0.01, pow(float(k) / (pts.size() - 1), 1.4)) * thick * u)
		_tube_c("Cattail", pts, radii, 6, _husk)
	_seed(at.call(0, 0.11, 0), b.y, 0.065 * u, 0.17 * u)


## Trzy grube, spłaszczone paciorki, coraz mniejsze, z małym ziarnem na czubku.
func _bead_head(top: Vector3, dir: Vector3, u: float, sides: int) -> void:
	var b := _basis(dir)
	for q: Vector2 in [Vector2(-0.12, 0.135), Vector2(0.05, 0.11), Vector2(0.19, 0.082)]:
		var pts := PackedVector3Array()
		var radii := []
		for p: Vector2 in [Vector2(0.03, -0.62), Vector2(q.y * 0.8, -0.35), Vector2(q.y, -0.05), Vector2(q.y * 0.85, 0.25), Vector2(0.028, 0.55)]:
			pts.append(top + b.y * (q.x + p.y * q.y) * u)
			radii.append(p.x * u)
		_tube_c("Cattail", pts, radii, sides, _husk)
	_seed(top + b.y * 0.24 * u, b.y, 0.045 * u, 0.18 * u)


## Ziarno w ciemnej śliwce, ledwo się żarzy: ostrzega kształt główki, a nie kolor.
func _seed(at: Vector3, dir: Vector3, r: float, length: float) -> void:
	_tube_c("BellDrop", PackedVector3Array([at, at + dir * length * 0.3, at + dir * length * 0.65, at + dir * length]), [r * 0.4, r, r * 0.8, 0.002], 7,
		func(_t: float, _a: float, _p: Vector3) -> Color: return Color(0.6, 0.5, 0.75, 0.15))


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


## Klosz z dwóch powłok: wierzch ciemny, śliwkowy, jasny dopiero przy falującym brzegu; środek jasny. W środku kropla.
func _bellcap(at: Vector3, lean: Vector3, size: float, seg: int) -> void:
	var b := _basis((Vector3.UP + lean * 0.2).normalized())
	var prof: Array[Vector2] = [Vector2(0.004, 0.05), Vector2(0.11, 0.02), Vector2(0.18, -0.07), Vector2(0.22, -0.2), Vector2(0.27, -0.32), Vector2(0.36, -0.41), Vector2(0.41, -0.43)]
	var plum := Color(0.42, 0.3, 0.72, 0.0)
	var outer: Array[Color] = [plum * 0.85, plum, plum, plum, plum * 1.2, Color(0.8, 0.7, 0.95, 0.15), Color(1.1, 1.3, 1.1, 0.8)]
	var ph := _rng.randf() * TAU
	for inside: bool in [false, true]:
		var s := _s("Bellcap")
		var start := s.verts.size()
		for i in prof.size():
			var tan := (prof[mini(i + 1, prof.size() - 1)] - prof[maxi(i - 1, 0)]).normalized()
			var n2 := Vector2(-tan.y, tan.x) * (-1.0 if inside else 1.0)
			var p := prof[i] - (Vector2(0.012, 0.012) if inside else Vector2.ZERO)
			var u := float(i) / (prof.size() - 1)
			var col := Color(1.0, 0.95, 1.0, 0.45 * u) if inside else outer[i]
			for k in seg + 1:
				var a := TAU * k / seg
				var r := maxf(p.x, 0.002) * (1.0 + 0.055 * sin(a * 5.0 + ph) * u * u)
				var y := p.y + 0.02 * sin(a * 5.0 + ph + 1.0) * u * u
				_v(s, at + b * Vector3(cos(a) * r, y, sin(a) * r) * size, b * Vector3(cos(a) * n2.x, n2.y, sin(a) * n2.x), Vector2(1.0, float(k) / seg), col)
		var row := seg + 1
		for i in prof.size() - 1:
			for k in seg:
				var a := start + i * row + k
				_tri(s, a, a + row, a + 1, s.normals[a])
				_tri(s, a + 1, a + row, a + row + 1, s.normals[a + 1])
	var y := b.y * size
	var drop := func(_t: float, _a: float, _p: Vector3) -> Color: return Color.WHITE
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


# --- Drzewa ---------------------------------------------------------------------

func _k_m_root_s() -> void:
	_blackroot_new(7.0, 9, 2, 1)


func _k_m_root_m() -> void:
	_blackroot_new(13.0, 12, 3, 2)


func _k_m_root_l() -> void:
	_blackroot_new(20.0, 15, 4, 3)


## Kora: ciemna u dołu, jaśniejsza wyżej, z wielkimi łatami mchu.
func _bark() -> Callable:
	var ph := _rng.randf() * TAU
	return func(t: float, a: float, p: Vector3) -> Color:
		var moss := smoothstep(0.45, 0.8, 0.5 + 0.3 * sin(p.y * 0.55 + ph + a) + 0.25 * sin(a * 2.0 + ph * 1.7 - p.y * 0.3))
		var c := BARK_LO.lerp(BARK_HI, t).lerp(BARK_MOSS, moss * 0.75)
		return Color(c.r, c.g, c.b, 0.0)


## Blackroot: gruby pień wygięty w S, szeroka stopa, wierzchołek jak hak, kilka grubych konarów i szerokie strzępy mchu.
func _blackroot_new(h: float, sides: int, branches: int, rags: int) -> void:
	var r := h * 0.056
	var s := 1.0 if _variant % 2 == 0 else -1.0
	var k := _rng.randf_range(0.85, 1.2)
	var cp := PackedVector3Array([Vector3(0, -1.0, 0), Vector3(-s * h * 0.07 * k, h * 0.25, 0), Vector3(s * h * 0.05 * k, h * 0.55, h * _rng.randf_range(-0.04, 0.04)),
		Vector3(-s * h * 0.02, h * 0.8, 0), Vector3(s * h * 0.08, h * 0.98, 0), Vector3(s * h * 0.2, h * 0.94, 0), Vector3(s * h * 0.22, h * 0.84, 0)])
	var pts := _spline(cp, 5)
	var radii := []
	for i in pts.size():
		var t := float(i) / (pts.size() - 1)
		radii.append(r * lerpf(1.35, 0.16, pow(t, 1.15)) * (1.0 + 1.15 * exp(-maxf(pts[i].y, 0.0) / (r * 1.6))))
	var bark := _bark()
	_tube_c("Blackbark", pts, radii, sides, bark, 0.05)
	for i in 5:
		var a := TAU * i / 5.0 + _rng.randf_range(-0.25, 0.25)
		var d := Vector3(cos(a), 0, sin(a))
		_tube_c("Blackbark", _smooth3(PackedVector3Array([d * r * 0.8 + Vector3(0, r * 2.4, 0), d * r * 2.4 + Vector3(0, r * 1.1, 0), d * r * 4.4 - Vector3(0, r * 1.2, 0)]), 6),
			[r * 0.62, r * 0.6, r * 0.52, r * 0.42, r * 0.3, r * 0.2], maxi(sides - 5, 6), bark)
	for i in branches:
		var t0 := 0.4 + 0.3 * i / maxf(branches - 1, 1)
		var from := _along(pts, t0)
		var a := i * 2.6 + _rng.randf_range(-0.4, 0.4)
		var d := Vector3(cos(a), 0, sin(a))
		var l := h * lerpf(0.3, 0.17, float(i) / branches) * _rng.randf_range(0.9, 1.15)
		var arm := _smooth3(PackedVector3Array([from, from + d * l * 0.5 - Vector3(0, l * 0.12, 0), from + d * l * 1.05 - Vector3(0, l * 0.02, 0), from + d * l + Vector3(0, l * 0.42, 0)]), 8)
		var rr := r * lerpf(0.72, 0.5, float(i) / branches)
		_tube_c("Blackbark", arm, [rr, rr * 0.95, rr * 0.88, rr * 0.78, rr * 0.66, rr * 0.5, rr * 0.32, rr * 0.1], maxi(sides - 4, 6), bark)
		for q in rags:
			_rag(_along(arm, 0.42 + 0.45 * q / rags), d, h * _rng.randf_range(0.1, 0.19), h * 0.05)
	_rag(_along(pts, 0.93), Vector3(0, 0, 1), h * 0.13, h * 0.045)


## Szeroki, poszarpany strzęp mchu zwisający z konaru.
func _rag(at: Vector3, along: Vector3, length: float, width: float) -> void:
	var pts := PackedVector3Array()
	for i in 8:
		var t := i / 7.0
		pts.append(at - Vector3(0, length * t, 0) + along.cross(Vector3.UP) * sin(t * 3.0) * width * 0.25)
	_strip("MossBeard", pts, [width, width * 0.8, width * 0.95, width * 0.6, width * 0.75, width * 0.4, width * 0.45, 0.01], along,
		Color(0.42, 0.68, 0.34), Color(0.7, 0.98, 0.46), 0.0, 0.5, along.cross(Vector3.UP))


## Martwe drzewo: mało rozwidleń, gałęzie grube aż po czubek.
func _k_m_gnarl() -> void:
	var h := 8.0
	var lean := Vector3(_rng.randf_range(-0.22, 0.22), 1.0, _rng.randf_range(-0.22, 0.22)).normalized()
	_dead_branch(Vector3(0, -0.6, 0), lean, h * 0.066, h * 0.52, 0)
	for i in 5:
		var a := TAU * i / 5.0 + _rng.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		_dead_tube(_smooth3(PackedVector3Array([d * 0.2 + Vector3(0, 0.95, 0), d * 1.0 + Vector3(0, 0.45, 0), d * 1.9 - Vector3(0, 0.5, 0)]), 5), [0.34, 0.32, 0.26, 0.18, 0.1], 7)


func _dead_branch(from: Vector3, dir: Vector3, r: float, length: float, depth: int) -> void:
	var side := dir.cross(_rand_vec()).normalized()
	var mid := from + dir * length * 0.5 + side * length * 0.15
	var end := from + dir * length + (Vector3(0, length * 0.1, 0) if depth < 2 else Vector3(0, -length * 0.16, 0))
	var pts := _spline(PackedVector3Array([from, mid, end]), 4)
	var radii := []
	for i in pts.size():
		var t := float(i) / (pts.size() - 1)
		radii.append(r * lerpf(1.0, 0.55 if depth < 2 else 0.3, t) * (1.0 + (0.9 * exp(-maxf(pts[i].y, 0.0) * 1.3) if depth == 0 else 0.0)))
	_dead_tube(pts, radii, [11, 8, 6][depth])
	if depth == 2:
		return
	var n := 4 if depth == 0 else 2
	for i in n:
		var a := TAU * i / n + depth + _rng.randf_range(-0.45, 0.45)
		var out := (dir * 0.55 + Vector3(cos(a), 0.25, sin(a))).normalized()
		_dead_branch(_along(pts, 0.55 + 0.45 * i / (n - 1.0)), out, r * 0.62, length * _rng.randf_range(0.6, 0.8), depth + 1)


## Drewno się nie kołysze: UV.x = 0.
func _dead_tube(pts: PackedVector3Array, radii: Array, sides: int) -> void:
	var s := _s("Deadwood")
	var start := s.verts.size()
	_tube_c("Deadwood", pts, radii, sides, func(t: float, _a: float, _p: Vector3) -> Color:
		var c := DEAD_LO.lerp(DEAD_HI, t)
		return Color(c.r, c.g, c.b, 0.0))
	for i in range(start, s.uvs.size()):
		s.uvs[i] = Vector2(0.0, s.uvs[i].y)


func _k_m_weep_s() -> void:
	_weep(8.5, 12)


func _k_m_weep_l() -> void:
	_weep(16.0, 15)


## Wierzba: gruby, przechylony pień i pięć konarów, z każdego zwisa ciężka kiść wielkich liści innej długości.
## Do tego dziewięć pnączy ze śliwkową kroplą. Liście wyrastają tylko z konarów, żeby żaden nie wisiał w powietrzu.
func _weep(h: float, sides: int) -> void:
	var r := h * 0.062
	var s := 1.0 if _variant % 2 == 0 else -1.0
	var k := _rng.randf_range(0.8, 1.2)
	var pts := _spline(PackedVector3Array([Vector3(0, -1.0, 0), Vector3(s * h * 0.07 * k, h * 0.25, 0), Vector3(-s * h * 0.02 * k, h * 0.5, h * 0.02), Vector3(s * h * 0.06 * k, h * 0.74, 0)]), 6)
	var radii := []
	for i in pts.size():
		var t := float(i) / (pts.size() - 1)
		radii.append(r * lerpf(1.3, 0.75, t) * (1.0 + 1.1 * exp(-maxf(pts[i].y, 0.0) / (r * 1.6))))
	var bark := _bark()
	_tube_c("Blackbark", pts, radii, sides, bark, 0.05)
	for i in 5:
		var a := TAU * i / 5.0 + _rng.randf_range(-0.25, 0.25)
		var d := Vector3(cos(a), 0, sin(a))
		_tube_c("Blackbark", _smooth3(PackedVector3Array([d * r * 0.7 + Vector3(0, r * 2.0, 0), d * r * 2.2 + Vector3(0, r * 1.0, 0), d * r * 4.2 - Vector3(0, r * 1.2, 0)]), 6),
			[r * 0.58, r * 0.56, r * 0.48, r * 0.38, r * 0.28, r * 0.18], maxi(sides - 5, 6), bark)
	var top := pts[pts.size() - 1]
	for i in 5:
		var a := TAU * i / 5.0 + _rng.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var l := h * _rng.randf_range(0.34, 0.46)
		var arm := _spline(PackedVector3Array([top - Vector3(0, h * 0.05, 0), top + d * l * 0.4 + Vector3(0, h * 0.17, 0), top + d * l * 0.85 + Vector3(0, h * 0.13, 0), top + d * l * 1.05 - Vector3(0, h * 0.04, 0)]), 4)
		var ar := []
		for q in arm.size():
			ar.append(r * lerpf(0.65, 0.2, float(q) / (arm.size() - 1)))
		_tube_c("Blackbark", arm, ar, 9, bark)
		# czapa: kilka liści dachówką na grzbiecie konaru
		for q in 7:
			_big_leaf(_along(arm, 0.22 + 0.11 * q), a + (0.9 if q % 2 == 0 else -0.9) + _rng.randf_range(-0.3, 0.3), _rng.randf_range(0.25, 0.6), h * _rng.randf_range(0.15, 0.19))
		# kiść: na każdym konarze innej długości
		var drop: float = h * [0.36, 0.2, 0.3, 0.16, 0.25][(i + _variant) % 5]
		var tip := _along(arm, 0.92)
		_tube("Curl", PackedVector3Array([tip, tip + d * h * 0.02 - Vector3(0, drop * 0.5, 0), tip - Vector3(0, drop, 0)]), h * 0.012, h * 0.005, 6, STEM_LO, STEM_HI)
		var n := 8 + roundi(drop / h * 22.0)
		for q in n:
			var t := float(q) / n
			var round := a + q * GOLDEN
			var at := tip - Vector3(0, drop * t, 0) + Vector3(cos(round), 0, sin(round)) * h * 0.02
			_big_leaf(at, round, _rng.randf_range(0.75, 1.15), h * lerpf(0.2, 0.13, t) * _rng.randf_range(0.9, 1.1))
		for q in (2 if i < 4 else 1):
			var at := _along(arm, 0.8 if q == 0 else 0.55)
			var len := h * _rng.randf_range(0.26, 0.42)
			var side := Vector3(_rng.randf_range(-0.3, 0.3), 0, _rng.randf_range(-0.3, 0.3))
			_tube("Curl", PackedVector3Array([at, at + side - Vector3(0, len * 0.5, 0), at - Vector3(0, len, 0)]), h * 0.006, h * 0.004, 6, STEM_LO, STEM_HI)
			_drop(at - Vector3(0, len, 0), h * 0.018)


## Jeden szeroki, spiczasty liść złożony wzdłuż środka; `pitch`: 0 = poziomo, 1.3 = prawie pionowo w dół.
## Mire Titan w nowym wyglądzie (szkic marsh_new_12_titan_leaves.jpg, wariant B): parasole z ogromnych liści, pnącza
## z kroplami, grube huby i krótkie blizny. Pień i konary są z modelu, miejsca z titan_*.json (`_variant` = numer modelu).
func _k_m_titan() -> void:
	var info := MarshTitans.data(_variant)
	for tip: Dictionary in info["tips"]:
		_parasol(MarshTitans._v(tip["p"]), float(tip["r"]))
	for limb: Array in info["limbs"]:
		for u: float in [0.35, 0.6, 0.85]:
			_titan_vine(limb, u + _rng.randf_range(-0.07, 0.07))
	for sh: Dictionary in info["shelves"]:
		var p := MarshTitans._v(sh["p"])
		_titan_shelf(p, _trunk_out(info["trunk"], p), float(sh["r"]))
	for line: Array in info["scars"]:
		var pts := PackedVector3Array()
		for q: Array in line:
			pts.append(MarshTitans._v(q))
		# z długiej, łamanej linii zostaje krótkie, grube pęknięcie
		var from := _rng.randf_range(0.0, 0.4)
		var part := PackedVector3Array()
		for i in 5:
			part.append(_along(pts, from + 0.4 * i / 4.0))
		_gash(_spline(part, 2), _rng.randf_range(0.38, 0.55))
	var hollow := MarshTitans._v(info["hollow"])
	_titan_hollow(hollow, _trunk_out(info["trunk"], hollow))


## Kierunek od osi pnia na zewnątrz (poziomo) w punkcie `p`.
static func _trunk_out(trunk: Array, p: Vector3) -> Vector3:
	var axis := MarshTitans._v(trunk[0]["p"])
	for q: Dictionary in trunk:
		var c := MarshTitans._v(q["p"])
		if absf(c.y - p.y) < absf(axis.y - p.y):
			axis = c
	return Vector3(p.x - axis.x, 0, p.z - axis.z).normalized()


func _parasol(c: Vector3, r: float) -> void:
	_blob("Cushion", c, Vector3(r * 0.25, r * 0.22, r * 0.25), 1, 0.12, func(d: Vector3, _k: float) -> Color:
		var q := LEAF_LO.lerp(LEAF_HI, smoothstep(-0.2, 1.0, d.y) * 0.45) * 0.8
		q.a = 0.0
		return q)
	var turn := _rng.randf() * TAU
	# [liczba liści, długość, wysokość łuku, opad czubka] w promieniach kępy
	for ring: Array in [[8, 1.3, 0.12, -0.42], [5, 0.85, 0.42, 0.0]]:
		for i in int(ring[0]):
			var a: float = turn + TAU * i / int(ring[0]) + float(ring[2]) + _rng.randf_range(-0.12, 0.12)
			var d := Vector3(cos(a), 0, sin(a))
			var l: float = r * float(ring[1]) * _rng.randf_range(0.88, 1.1)
			var up: float = r * float(ring[2])
			var pts := _spline(PackedVector3Array([c, c + d * l * 0.4 + Vector3(0, up + r * 0.2, 0), c + d * l * 0.8 + Vector3(0, up + r * 0.02, 0),
				c + d * l + Vector3(0, up + r * float(ring[3]), 0)]), 2)
			var tint := _rng.randf_range(0.82, 1.05)
			_leaf("BigLeaf", pts, r * 0.72, d, LEAF_LO * tint, LEAF_LO.lerp(LEAF_HI, 0.8) * tint, _paddle, 0.22)


func _titan_vine(limb: Array, u: float) -> void:
	var f := u * (limb.size() - 1)
	var k := mini(int(f), limb.size() - 2)
	var at := MarshTitans._v(limb[k]["p"]).lerp(MarshTitans._v(limb[k + 1]["p"]), f - k) - Vector3(0, float(limb[k]["r"]) * 0.7, 0)
	var l := _rng.randf_range(7.0, 17.0)
	var side := Vector3(_rng.randf_range(-1.0, 1.0), 0, _rng.randf_range(-1.0, 1.0))
	_tube("Curl", _spline(PackedVector3Array([at, at + side - Vector3(0, l * 0.35, 0), at - side * 0.6 - Vector3(0, l * 0.7, 0), at - Vector3(0, l, 0)]), 6), 0.3, 0.14, 7, STEM_LO, STEM_HI)
	_drop(at - Vector3(0, l, 0), 0.75)


## Huba-stopień: wierzch płaski, na wysokości kolizji (środek huby `p`), gruby zaokrąglony brzeg i spód schodzący do pnia.
func _titan_shelf(p: Vector3, d: Vector3, r: float) -> void:
	var c := p - d * r * 0.45
	var side := d.cross(Vector3.UP)
	var b := Basis(d, Vector3.UP, side)
	var ph := _rng.randf() * TAU
	var top: Array[Vector2] = [Vector2(0.0, 0.02), Vector2(r * 0.5, 0.02), Vector2(r * 0.86, 0.02), Vector2(r * 0.97, -0.08), Vector2(r, -0.28)]
	var under: Array[Vector2] = [Vector2(r, -0.28), Vector2(r * 0.93, -0.5), Vector2(r * 0.6, -0.65), Vector2(0.0, -0.85)]
	# fala tylko na obrysie, żeby wierzch został płaski
	_shelf_part("TitanShelf", c, b, top, ph, Color(1.0, 0.95, 0.9, 0.0), Color(0.78, 0.7, 0.62, 0.3), Vector3.UP)
	_shelf_part("TitanShelfGill", c, b, under, ph, Color(0.7, 0.7, 0.7, 1.0), Color(1, 1, 1, 1), Vector3.DOWN)


func _shelf_part(surf_name: String, c: Vector3, b: Basis, prof: Array[Vector2], ph: float, c0: Color, c1: Color, face: Vector3) -> void:
	var s := _s(surf_name)
	var start := s.verts.size()
	var seg := 14
	var rim := 0.0
	for q in prof:
		rim = maxf(rim, q.x)
	for q in prof:
		var u := q.x / rim
		for k in seg + 1:
			var a := lerpf(-1.65, 1.65, float(k) / seg)
			var w := q.x * (1.0 + 0.06 * sin(a * 3.0 + ph) * u)
			var out := Vector3(cos(a), 0, sin(a))
			_v(s, c + b * (out * w + Vector3(0, q.y, 0)), (face + b * out * smoothstep(0.85, 1.0, u) * 1.6).normalized(), Vector2(u, float(k) / seg), c0.lerp(c1, u))
	var row := seg + 1
	for i in prof.size() - 1:
		for k in seg:
			var a := start + i * row + k
			_tri(s, a, a + row, a + 1, s.normals[a])
			_tri(s, a + 1, a + row, a + row + 1, s.normals[a + 1])


## Blizna: krótka, gruba, zwężona na końcach.
func _gash(pts: PackedVector3Array, r: float) -> void:
	var radii := []
	for i in pts.size():
		radii.append(r * (0.12 + 0.88 * pow(sin(PI * i / float(pts.size() - 1)), 0.7)))
	_tube_c("TitanScar", pts, radii, 6, func(_t: float, _a: float, _p: Vector3) -> Color: return Color.WHITE)


## Świecąca dziupla nad najwyższą hubą: spłaszczona na korze.
func _titan_hollow(at: Vector3, d: Vector3) -> void:
	var s := _s("HoneyBead")
	var start := s.verts.size()
	_blob("HoneyBead", Vector3.ZERO, Vector3(0.6, 2.6, 1.9), 2, 0.03, func(_d: Vector3, _k: float) -> Color: return Color(0.3, 0.18, 0.07, 0.6))
	# _blob obraca bryłę losowo, więc spłaszczenie liczone jest od nowa z kierunku wierzchołka
	var b := Basis(d, Vector3.UP, d.cross(Vector3.UP))
	for i in range(start, s.verts.size()):
		var q := s.verts[i].normalized()
		s.verts[i] = at + b * Vector3(q.x * 0.5, q.y * 2.6, q.z * 1.9)
		s.normals[i] = (b * Vector3(q.x / 0.5, q.y / 2.6, q.z / 1.9)).normalized()


func _big_leaf(at: Vector3, yaw: float, pitch: float, size: float) -> void:
	var s := _s("BigLeaf")
	var b := Basis(Vector3.UP, -yaw + PI * 0.5) * Basis(Vector3.RIGHT, pitch)
	var start := s.verts.size()
	var tint := _rng.randf_range(0.82, 1.08)
	var up := (b.y + Vector3.UP * 0.7).normalized()
	for v: Vector3 in [Vector3(0, 0, 0), Vector3(-0.3, 0.09, 0.3), Vector3(0, 0, 0.3), Vector3(0.3, 0.09, 0.3), Vector3(-0.34, 0.05, 0.62), Vector3(0, -0.04, 0.62), Vector3(0.34, 0.05, 0.62), Vector3(0, -0.18, 1.1)]:
		var c := (LEAF_LO.lerp(LEAF_HI, 0.25 + 0.6 * v.z) * tint) * (0.88 if v.x == 0.0 else 1.0)
		c.a = 0.0
		_v(s, at + b * v * size, up + b.x * v.x * 1.2, Vector2(v.z, v.x + 0.5), c)
	for t: Vector3i in [Vector3i(0, 1, 2), Vector3i(0, 2, 3), Vector3i(1, 4, 2), Vector3i(2, 4, 5), Vector3i(2, 5, 3), Vector3i(3, 5, 6), Vector3i(4, 7, 5), Vector3i(5, 7, 6)]:
		_tri(s, start + t.x, start + t.y, start + t.z, up)


## Drzewo na szczudłach: stoi na sześciu łukowych korzeniach, pod którymi się przechodzi, korona z płaskich poduch.
func _k_m_stilt() -> void:
	var h := STILT_H
	var r := h * 0.036
	var bark := _bark()
	var s := 1.0 if _variant % 2 == 0 else -1.0
	var hub := Vector3(0, h * 0.33, 0)
	for foot: Vector2 in STILT_FEET:
		var d := Vector3(cos(foot.x), 0, sin(foot.x))
		var o := foot.y
		var pts := _spline(PackedVector3Array([hub + Vector3(0, h * 0.06, 0), hub + d * o * 0.38 + Vector3(0, h * 0.03, 0), d * o * 0.85 + Vector3(0, h * 0.17, 0),
			d * o + Vector3(0, h * 0.04, 0), d * o * 1.1 - Vector3(0, 2.6, 0)]), 5)
		var radii := []
		for i in pts.size():
			# przy ziemi noga rozszerza się w stopę
			radii.append(r * lerpf(1.05, 0.55, float(i) / (pts.size() - 1)) * (1.0 + 1.3 * exp(-maxf(pts[i].y, 0.0) / 0.8)))
		_tube_c("Blackbark", pts, radii, 11, bark, 0.05)
	var trunk := _spline(PackedVector3Array([Vector3(0, h * 0.23, 0), Vector3(0, h * 0.36, 0), Vector3(-s * h * 0.035, h * 0.5, 0), Vector3(s * h * 0.03, h * 0.66, 0), Vector3(0, h * 0.88, 0)]), 5)
	var tr := []
	for i in trunk.size():
		var t := float(i) / (trunk.size() - 1)
		tr.append(r * (0.2 + 2.0 * pow(sin(clampf(t / 0.55, 0.0, 1.0) * PI), 0.7) if t < 0.27 else lerpf(2.2, 0.55, pow((t - 0.27) / 0.73, 0.5))))
	_tube_c("Blackbark", trunk, tr, 16, bark, 0.06)
	for pad: Array in [[0.0, 0.0, 0.89, 0.2], [0.2, 0.12, 0.74, 0.17], [2.9, 0.26, 0.67, 0.18], [1.7, 0.23, 0.6, 0.15], [4.4, 0.25, 0.77, 0.15], [0.35, 0.33, 0.54, 0.12]]:
		var a := float(pad[0]) * s + _rng.randf_range(-0.25, 0.25)
		var c := Vector3(cos(a) * float(pad[1]), float(pad[2]) + _rng.randf_range(-0.015, 0.015), sin(a) * float(pad[1])) * h
		var size := h * float(pad[3])
		if float(pad[1]) > 0.0:
			var b := Vector3(0, c.y - h * 0.13, 0)
			_tube_c("Blackbark", _smooth3(PackedVector3Array([b, b.lerp(c, 0.55) - Vector3(0, h * 0.02, 0), c]), 7), [r * 0.8, r * 0.75, r * 0.7, r * 0.62, r * 0.54, r * 0.46, r * 0.38], 9, bark)
		_cushion(c + Vector3(0, size * 0.1, 0), size, size * 0.3, _rng.randi_range(5, 7))
		for i in 2:
			var b := a + i * 2.7 + 0.6
			var at := c + Vector3(cos(b), 0, sin(b)) * size * 0.62
			var l := h * _rng.randf_range(0.06, 0.13)
			_tube("Curl", PackedVector3Array([at, at - Vector3(0, l * 0.5, 0), at - Vector3(0, l, 0)]), 0.1, 0.07, 6, STEM_LO, STEM_HI)
			_drop(at - Vector3(0, l, 0), 0.34)


## Wisząca kropla w ciemnej śliwce, ledwo się żarzy: mocno świecą tylko kwiaty-latarnie (decyzja autora, 2026-12-22).
func _drop(top: Vector3, r: float) -> void:
	var y := Vector3(0, r, 0)
	_tube_c("BellDrop", PackedVector3Array([top + y * 0.5, top, top - y * 0.9, top - y * 1.7, top - y * 2.2, top - y * 2.4]),
		[0.01, r * 0.45, r * 0.9, r, r * 0.55, 0.01], 10, func(_t: float, _a: float, _p: Vector3) -> Color: return Color(0.36, 0.25, 0.6, 0.08))


## Poducha liści: spłaszczona bryła z kilkoma dużymi wybrzuszeniami, jasna z góry, ciemna od spodu.
func _cushion(c: Vector3, size: float, tall: float, lobes: int) -> void:
	var s := _s("Cushion")
	var start := s.verts.size()
	var seg := lobes * 7
	var rings := 10
	var ph := _rng.randf() * TAU
	var acc := PackedVector3Array()
	for j in rings:
		var u := PI * j / (rings - 1)
		for i in seg + 1:
			var a := TAU * (i % seg) / seg
			var puff := absf(cos(a * lobes * 0.5 + ph))
			var wide := 0.8 + 0.2 * sqrt(puff) + 0.07 * sin(a * 2.0 + ph * 1.7)
			var q := size * pow(sin(u), 0.75) * lerpf(1.0, wide, sin(u))
			var up := cos(u)
			var y := tall * (up * (0.82 + 0.25 * puff * sin(u)) if up > 0.0 else up * 0.75)
			var col := LEAF_LO.lerp(LEAF_HI, smoothstep(-0.3, 1.0, up) * (0.75 + 0.25 * puff))
			col.a = 0.0
			_v(s, c + Vector3(cos(a) * q, y, sin(a) * q), Vector3.UP, Vector2(0.0, float(i) / seg), col)
			acc.append(Vector3.ZERO)
	var row := seg + 1
	for j in rings - 1:
		for i in seg:
			var a := j * row + i
			for tri: Array in [[a, a + row, a + 1], [a + 1, a + row, a + row + 1]]:
				var p0 := s.verts[start + tri[0]]
				var n := (s.verts[start + tri[1]] - p0).cross(s.verts[start + tri[2]] - p0)
				if n.dot(p0 - c) < 0.0:
					n = -n
				_tri(s, start + tri[0], start + tri[1], start + tri[2], n)
				for v: int in tri:
					acc[v] += n
	for j in rings:
		var seam := acc[j * row] + acc[j * row + seg]
		acc[j * row] = seam
		acc[j * row + seg] = seam
		for i in row:
			var n := acc[j * row + i]
			if j == 0:
				n = Vector3.UP
			elif j == rings - 1:
				n = Vector3.DOWN
			s.normals[start + j * row + i] = n.normalized()


# --- Krzewy ---------------------------------------------------------------------

## Wachlarz: fontanna wielkich, przewieszonych liści i różowy stożek w środku.
func _k_m_fan() -> void:
	var h := 5.0
	for i in 10:
		var inner := i >= 7
		var a := (TAU * (i - 7) / 3.0 + 0.4) if inner else TAU * i / 7.0
		a += _rng.randf_range(-0.16, 0.16)
		var out := Vector3(cos(a), 0, sin(a))
		var pts := _arc(out * h * 0.05 - Vector3(0, 0.3, 0), (Vector3.UP + out * (0.18 if inner else 0.42)).normalized(),
			h * (_rng.randf_range(0.62, 0.75) if inner else _rng.randf_range(1.1, 1.32)), 0.5 if inner else _rng.randf_range(1.75, 2.1), out, 14)
		_leaf("BigLeaf", pts, h * (0.24 if inner else _rng.randf_range(0.38, 0.46)), out, LEAF_LO * 0.55, LEAF_HI * _rng.randf_range(0.8, 0.95), _fan_shape, 0.24)
		if not inner:
			_tube("Curl", pts.slice(0, 13), h * 0.04, h * 0.008, 8, STEM_LO * 0.7, STEM_HI)  # gruby nerw przez cały liść
	var prof: Array[Vector2] = []
	for p: Vector2 in [Vector2(0.04, 0.0), Vector2(0.055, 0.25), Vector2(0.085, 0.4), Vector2(0.07, 0.52), Vector2(0.03, 0.62), Vector2(0.002, 0.67)]:
		prof.append(p * h)
	_lathe("Bellcap", Vector3.ZERO, Basis.IDENTITY, prof, 0.0, TAU, 20, 0.06, 5.0, _rng.randf() * TAU, Color(0.42, 0.3, 0.72, 0.0), Color(1.0, 0.9, 1.0, 0.35), true)


## Ogonek, potem szeroka, falująca blaszka zwężona na końcu.
static func _fan_shape(t: float) -> float:
	var u := clampf((t - 0.22) / 0.78, 0.0, 1.0)
	return 0.1 * (1.0 - u) + pow(sin(pow(u, 0.7) * PI), 0.75) * (1.0 + 0.08 * sin(u * 20.0))


## Kłąb: ciężka bryła z trzech poduch, z której wychodzą grube, zwinięte pędy z kroplami. Osłona w walce.
func _k_m_mound() -> void:
	var h := MOUND_H
	for pad: Array in MOUND_PADS:
		_cushion((pad[0] as Vector3) * h, float(pad[1]) * h, float(pad[2]) * h, _rng.randi_range(4, 6))
	for q: Array in [[-0.5, 0.3, 0.6, -1.0], [0.44, 0.42, 0.55, 1.0], [-0.1, 0.62, 0.42, 1.0], [0.12, 0.3, 0.5, 1.0]]:
		var b := Vector3(float(q[0]), float(q[1]), _rng.randf_range(-0.05, 0.2)) * h
		var l := h * float(q[2]) * _rng.randf_range(0.9, 1.1)
		var d := float(q[3])
		var pts := _spline(PackedVector3Array([b - Vector3(0, h * 0.14, 0), b + Vector3(d * 0.08, 0.45, 0) * l, b + Vector3(d * 0.36, 0.74, 0) * l,
			b + Vector3(d * 0.68, 0.6, 0) * l, b + Vector3(d * 0.68, 0.36, 0) * l]), 4)
		_tube("Curl", pts, h * 0.05, h * 0.022, 10, STEM_LO, STEM_HI)
		_drop(pts[pts.size() - 1], h * 0.055)


# --- Drobne bryły brzegu ----------------------------------------------------------

## Kolana korzeni wokół pnia w wodzie: kilka tępych, grubych stożków.
func _k_m_knees() -> void:
	for i in _rng.randi_range(3, 5):
		var a := TAU * i / 5.0 + _rng.randf_range(-0.4, 0.4)
		var d := _rng.randf_range(2.4, 3.6)
		var h := _rng.randf_range(0.5, 1.3)
		var r := _rng.randf_range(0.2, 0.32)
		var prof: Array[Vector2] = [Vector2(r * 1.7, -0.6), Vector2(r * 1.25, 0.0), Vector2(r * 0.85, h * 0.45), Vector2(r * 0.8, h * 0.8), Vector2(r * 0.5, h * 0.97), Vector2(0.01, h * 1.03)]
		_lathe("Blackbark", Vector3(cos(a) * d, 0, sin(a) * d), _basis(Vector3(_rng.randf_range(-0.2, 0.2), 1, _rng.randf_range(-0.2, 0.2)).normalized()),
			prof, 0.0, TAU, 11, 0.05, 3.0, _rng.randf() * TAU, BARK_HI, BARK_LO, true)


## Kłoda: jedna gruba, wygięta bryła z mchem na grzbiecie i dwiema dużymi hubami.
func _k_m_log() -> void:
	var r := _rng.randf_range(0.55, 0.65)
	var bend := _rng.randf_range(-0.4, 0.4)
	var pts := PackedVector3Array()
	for k in 13:
		var t := k / 12.0
		pts.append(Vector3(lerpf(-3.5, 3.5, t), r * 0.3 + sin(t * PI) * 0.1, sin(t * PI) * bend))
	_log_body("Blackbark", pts, r, BARK_LO, BARK_MOSS, DEAD_HI)
	for i in 2:
		var z := 1.0 if i == 0 else -1.0
		var p := _along(pts, _rng.randf_range(0.2, 0.8)) + Vector3(0, r * 0.35, z * r * 0.85)
		_fan("Bracket", "BracketGill", p, Vector3(0, 0.15, z).normalized(), Vector3.UP, _rng.randf_range(0.4, 0.6), 2.6, -0.08, 0.06, Color(1, 1, 1, 0.6), Color.WHITE)


# --- Kościany Kurhan, gniazdo i arena -------------------------------------------

## Kość olbrzyma w dwóch odcieniach: kremowa od góry, śliwkowa od spodu; przy ziemi (`moss` m) zielony nalot.
func _bone_paint(moss := 0.0) -> Callable:
	return func(up: float, y: float) -> Color:
		var c := BONE_LO.lerp(BONE_HI, smoothstep(-0.45, 0.35, up))
		if moss > 0.0:
			c = c.lerp(BONE_MOSS, (1.0 - smoothstep(moss * 0.3, moss, y)) * 0.85)
		c.a = 1.0
		return c


## Maluje wierzchołki powierzchni od numeru `start` według normalnej i wysokości.
func _repaint(surf_name: String, start: int, paint: Callable) -> void:
	var s := _s(surf_name)
	for i in range(start, s.verts.size()):
		var c: Color = paint.call(s.normals[i].y, s.verts[i].y)
		var lin := Color(c.r, c.g, c.b).srgb_to_linear()
		lin.a = c.a
		s.colors[i] = lin


## Żebro: ta sama linia, z której MarshLandmarks liczy kolizję; grube u nasady, zwężone w tępy czubek.
func _k_m_rib() -> void:
	_rib(0.85)


func _k_m_rib_broken() -> void:
	_rib(0.52)


func _rib(turn: float) -> void:
	var broken := turn < 0.7
	var rr := MarshLandmarks.RIB_RR
	var pts := PackedVector3Array()
	var radii := []
	var n := 16
	for i in n + 1:
		var th := lerpf(-0.12, PI * turn, float(i) / n)
		var y := -0.5 + rr * (1.0 - cos(th))
		pts.append(Vector3(0.6 + rr * sin(th) * 1.15, y, 0.28 * y + 0.4 * sin(th)))
		var t := th / (PI * 0.85)
		radii.append(0.74 * lerpf(1.1, 0.42, clampf(t, 0.0, 1.0)) * (1.0 + 0.22 * sin(clampf(t, 0.0, 1.0) * PI)))
	if not broken:
		var dir := (pts[n] - pts[n - 1]).normalized()
		pts.append(pts[n] + dir * 0.35)
		radii.append(0.16)
		pts.append(pts[n] + dir * 0.42)
		radii.append(0.01)
	_tube_c("GiantBone", pts, radii, 12, func(_t: float, _a: float, _p: Vector3) -> Color: return Color.WHITE, 0.05)
	if broken:
		_jagged("GiantBone", pts[n], (pts[n] - pts[n - 1]).normalized(), float(radii[n]), 5, 1.5)
	_repaint("GiantBone", 0, _bone_paint(3.2))


## Złamany koniec: korona z kilku wielkich zębów i ciemne wnętrze.
func _jagged(surf_name: String, at: Vector3, dir: Vector3, r: float, teeth: int, tall: float) -> void:
	var s := _s(surf_name)
	var b := _basis(dir)
	var ph := _rng.randf() * TAU
	var start := s.verts.size()
	var seg := teeth * 4
	for k in seg + 1:
		var a := TAU * k / seg
		var out := b * Vector3(cos(a), 0, sin(a))
		var f := fposmod(float(k) / 4.0, 1.0)
		var h := (1.0 - absf(f * 2.0 - 1.0)) * r * tall * (0.65 + 0.35 * sin(floorf(k / 4.0) * 2.3 + ph))
		_v(s, at + out * r - dir * r * 0.1, out, Vector2(0, 0), Color.WHITE)
		_v(s, at + out * r * 0.93 + dir * h, out, Vector2(0, 1), Color.WHITE)
	for k in seg:
		var a := start + k * 2
		_tri(s, a, a + 1, a + 2, s.normals[a])
		_tri(s, a + 2, a + 1, a + 3, s.normals[a])
	# wnętrze widać przez wycięcia: lejek w głąb
	var prof: Array[Vector2] = [Vector2(0.01, -r * 0.7), Vector2(r * 0.6, -r * 0.45), Vector2(r * 0.94, 0.0)]
	_lathe("BoneDark", at, b, prof, 0.0, TAU, seg, 0.0, 1.0, 0.0, BONE_DARK, BONE_DARK, true)


## Kręg: pękaty walec wzdłuż +X i jeden gruby wyrostek, wpół zakopany.
func _k_m_vertebra() -> void:
	var prof: Array[Vector2] = [Vector2(0.01, -0.62), Vector2(0.8, -0.6), Vector2(1.02, -0.42), Vector2(0.84, 0.0), Vector2(1.02, 0.42), Vector2(0.8, 0.6), Vector2(0.01, 0.62)]
	_lathe("GiantBone", Vector3.ZERO, _basis(Vector3.RIGHT), prof, 0.0, TAU, 14, 0.04, 3.0, 0.0, Color.WHITE, Color.WHITE, true)
	_tube_c("GiantBone", _smooth3(PackedVector3Array([Vector3(0.1, 0.5, 0), Vector3(-0.1, 1.5, 0), Vector3(-0.75, 2.1, 0)]), 6), [0.46, 0.42, 0.36, 0.3, 0.22, 0.02], 9,
		func(_t: float, _a: float, _p: Vector3) -> Color: return Color.WHITE)
	_repaint("GiantBone", 0, _bone_paint(1.1))


## Czaszka olbrzyma, pysk wzdłuż +X, wpół zakopana: jedna gładka bryła, dwa wielkie ciemne oczodoły i dwa grube kły.
func _k_m_skull() -> void:
	var s := _s("GiantBone")
	var rows := 22
	var seg := 32
	for i in rows + 1:
		var th := PI * i / rows
		for k in seg + 1:
			var a := TAU * k / seg
			var d := Vector3(cos(th), sin(th) * sin(a), sin(th) * cos(a))
			var c := Color.WHITE
			var p := _skull_point(d)
			for side: float in [1.0, -1.0]:
				var eye := (d - Vector3(0.62, 0.3, 0.68 * side).normalized()).length()
				c = c.lerp(Color.BLACK, 1.0 - smoothstep(0.27, 0.34, eye))
			_v(s, p, d, Vector2(0.0, 0.0), c)
	_ring_indices(s, 0, rows + 1, seg)
	# gładkie normalne z siatki, potem dwa odcienie; oczodoły ciemne
	var acc := PackedVector3Array()
	acc.resize(s.verts.size())
	for f in range(0, s.indices.size(), 3):
		var fn := (s.verts[s.indices[f + 2]] - s.verts[s.indices[f]]).cross(s.verts[s.indices[f + 1]] - s.verts[s.indices[f]])
		for q in 3:
			acc[s.indices[f + q]] += fn
	for i in acc.size():
		var k := i % (seg + 1)
		if k == seg:
			acc[i] += acc[i - seg]
			acc[i - seg] = acc[i]
	var hole := []
	for i in acc.size():
		s.normals[i] = acc[i].normalized() if acc[i].length() > 1e-6 else s.normals[i]
		hole.append(1.0 - s.colors[i].r)
	var tusks := s.verts.size()
	for side: float in [1.0, -1.0]:
		_tube_c("GiantBone", _spline(PackedVector3Array([Vector3(1.0, -0.5, 1.6 * side), Vector3(3.1, -0.3, 2.9 * side), Vector3(4.9, 0.7, 3.2 * side), Vector3(5.7, 2.9, 2.5 * side)]), 5),
			[0.62, 0.62, 0.61, 0.6, 0.58, 0.56, 0.54, 0.51, 0.48, 0.44, 0.4, 0.35, 0.29, 0.21, 0.12, 0.01], 11, func(_t: float, _a: float, _p: Vector3) -> Color: return Color.WHITE)
	_repaint("GiantBone", 0, _bone_paint(0.7))
	for i in tusks:
		var h: float = hole[i]
		if h > 0.0:
			s.colors[i] = s.colors[i].lerp(BONE_DARK.srgb_to_linear(), h)
			s.colors[i].a = 0.0


## Kształt czaszki dla kierunku `d`: wysokie czoło, zwężony pysk, brwi nad wgłębionymi oczodołami.
static func _skull_point(d: Vector3) -> Vector3:
	var p := Vector3(d.x * 3.0, d.y * 2.75, d.z * 2.55)
	var snout := smoothstep(0.1, 1.0, d.x)
	p.y *= 1.0 - 0.42 * snout
	p.z *= 1.0 - 0.38 * snout
	p.x += snout * 0.9
	for side: float in [1.0, -1.0]:
		var e := Vector3(0.62, 0.3, 0.68 * side).normalized()
		var dist := (d - e).length()
		p -= p.normalized() * 1.0 * (1.0 - smoothstep(0.14, 0.38, dist))
		p += Vector3(0.25, 0.4, 0.0) * exp(-pow((d - Vector3(0.5, 0.68, 0.6 * side).normalized()).length() / 0.2, 2.0))
	return p + Vector3(0, 0.45, 0)


## Obca kość: gruby, zaokrąglony koniec w `a`, drugi (`b`) zwinięty (`kind` 0), rozwidlony (1) albo zagięty w hak z kolcem (2).
func _bone(surf_name: String, a: Vector3, b: Vector3, r: float, kind: int, bend := Vector3.ZERO) -> void:
	var white := func(_t: float, _a: float, _p: Vector3) -> Color: return Color.WHITE
	var dir := (b - a).normalized()
	var l := a.distance_to(b)
	var side := _side_of(dir)
	_tube_c(surf_name, _smooth3(PackedVector3Array([a - dir * r * 1.5, (a + b) * 0.5 + bend, b]), 9),
		[r * 0.1, r * 1.75, r * 1.7, r * 1.25, r * 0.95, r * 0.85, r * 0.85, r * 0.9, r * 0.95], 10, white, 0.06)
	match kind % 3:
		0:
			var pts := PackedVector3Array()
			var radii := []
			for i in 13:
				var t := i / 12.0
				var q := l * 0.17 * (1.0 - t * 0.72)
				var th := t * TAU * 1.15
				pts.append(b + side * (l * 0.17 - cos(th) * q) + dir * sin(th) * q)
				radii.append(r * lerpf(0.95, 0.35, t))
			radii[12] = 0.004
			_tube_c(surf_name, pts, radii, 8, white)
			_blob(surf_name, b, Vector3.ONE * r * 1.08, 2, 0.02, func(_d: Vector3, _k: float) -> Color: return Color.WHITE)  # zakrywa spoinę trzonu ze spiralą
		1:
			for q: float in [1.0, -1.0]:
				_tube_c(surf_name, _smooth3(PackedVector3Array([b - dir * r, b + dir * l * 0.12 + side * q * l * 0.08, b + dir * l * 0.3 + side * q * l * (0.2 if q > 0.0 else 0.13)]), 6),
					[r * 0.9, r * 0.85, r * 0.72, r * 0.55, r * 0.33, 0.004], 8, white)
		2:
			_tube_c(surf_name, _smooth3(PackedVector3Array([b - dir * r, b + dir * l * 0.22, b + dir * l * 0.2 + side * l * 0.3]), 7), [r * 0.95, r * 0.95, r * 0.85, r * 0.7, r * 0.5, r * 0.28, 0.004], 8, white)
			_tube_c(surf_name, PackedVector3Array([a.lerp(b, 0.62), a.lerp(b, 0.66) - side * l * 0.1, a.lerp(b, 0.76) - side * l * 0.2]), [r * 0.8, r * 0.5, 0.004], 7, white)


## Kość ofiary: leży na ziemi, lekko wbita. Trzy kształty według wariantu.
func _k_m_bone() -> void:
	_bone("GiantBone", Vector3(-0.75, 0.12, 0), Vector3(0.6, 0.12, 0), 0.17, _variant, Vector3(0, 0.04, _rng.randf_range(-0.25, 0.25)))
	_repaint("GiantBone", 0, _bone_paint())


## Gniazdo Bonepickera: ok. 25 grubych gałęzi w trzech piętrach i kolce na zewnątrz, cztery wielkie kości, ciemny środek.
func _k_m_nest() -> void:
	var prof: Array[Vector2] = [Vector2(0.01, 0.27), Vector2(0.6, 0.27), Vector2(0.95, 0.36), Vector2(1.25, 0.55), Vector2(1.45, 0.35), Vector2(1.5, -0.7)]
	_lathe("BoneDark", Vector3.ZERO, Basis.IDENTITY, prof, 0.0, TAU, 22, 0.03, 4.0, 0.0, NEST_DARK, NEST_DARK * 1.5, true)
	# [gałęzi, promień, wysokość, grubość]
	for ring: Array in [[7, 1.52, 0.0, 0.2], [7, 1.42, 0.3, 0.18], [6, 1.24, 0.56, 0.15]]:
		var turn := _rng.randf() * TAU
		for i in int(ring[0]):
			var a0 := turn + TAU * i / int(ring[0]) + _rng.randf_range(-0.12, 0.12)
			var span := _rng.randf_range(1.15, 1.45)
			var r1 := float(ring[1]) + _rng.randf_range(-0.05, 0.05)
			var y := float(ring[2]) + _rng.randf_range(-0.04, 0.06)
			var th := float(ring[3]) * _rng.randf_range(0.85, 1.15)
			var cp := PackedVector3Array()
			for q in 4:
				var u := q / 3.0
				var a := a0 + span * u
				# koniec gałęzi wystaje poza obrys
				cp.append(Vector3(cos(a), 0, sin(a)) * (r1 + 0.42 * u * u * u) + Vector3(0, y + 0.2 * u * u, 0))
			_twig(_spline(cp, 3), th)
	for i in 5:
		var a := TAU * i / 5.0 + _rng.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		_twig(_smooth3(PackedVector3Array([d * 1.1 + Vector3(0, 0.1, 0), d * 1.75 + Vector3(0, 0.45, 0), d * 2.15 + Vector3(0, _rng.randf_range(0.9, 1.3), 0)]), 7), 0.17)
	# dwie kości w brzegu, dwie wbite na sztorc
	for i in 4:
		var a := TAU * i / 4.0 + 0.5
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x)
		if i % 2 == 0:
			_bone("GiantBone", d * 1.3 - side * 0.75 + Vector3(0, 0.72, 0), d * 1.35 + side * 0.75 + Vector3(0, 0.86, 0), 0.14, i / 2, d * 0.22)
		else:
			_bone("GiantBone", d * 1.2 + Vector3(0, 0.1, 0), d * 1.6 + side * 0.25 + Vector3(0, 1.35, 0), 0.15, 1 + i / 2, d * 0.15)
	_repaint("GiantBone", 0, _bone_paint())


func _twig(pts: PackedVector3Array, r: float) -> void:
	var radii := []
	for i in pts.size():
		var t := float(i) / (pts.size() - 1)
		radii.append(r * lerpf(1.0, 0.5, t) if i > 0 and i < pts.size() - 1 else r * (0.7 if i == 0 else 0.05))
	var tint := _rng.randf_range(0.85, 1.15)
	_tube_c("Twig", pts, radii, 7, func(t: float, a: float, _p: Vector3) -> Color:
		var c := TWIG_LO.lerp(TWIG_HI, 0.35 + 0.35 * t + 0.3 * sin(a)) * tint
		return Color(c.r, c.g, c.b, 0.0), 0.08)


## Pień obgryziony przez Bogmawa: gruby, z szeroką stopą, jasna korona z wielkich drzazg.
func _k_m_stump_a() -> void:
	_stump_new(1.9)


func _k_m_stump_b() -> void:
	_stump_new(1.0)


func _stump_new(h: float) -> void:
	var r := 0.72
	var bark := _bark()
	_tube_c("Blackbark", PackedVector3Array([Vector3(0, -0.7, 0), Vector3(0, 0.0, 0), Vector3(0.03, h * 0.35, 0), Vector3(-0.03, h * 0.7, 0), Vector3(0, h, 0)]),
		[r * 1.8, r * 1.45, r * 1.05, r * 0.95, r], 14, bark, 0.06)
	for i in 4:
		var a := TAU * i / 4.0 + _rng.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		_tube_c("Blackbark", _smooth3(PackedVector3Array([d * r * 0.7 + Vector3(0, 0.55, 0), d * 1.4 + Vector3(0, 0.3, 0), d * 2.0 - Vector3(0, 0.5, 0)]), 6), [0.36, 0.34, 0.3, 0.24, 0.17, 0.1], 8, bark)
	var start := _s("GnawedWood").verts.size()
	_jagged("GnawedWood", Vector3(0, h, 0), Vector3.UP, r * 0.99, 6, 1.7)
	_repaint("GnawedWood", start, func(_up: float, y: float) -> Color:
		var c := WOOD_LO.lerp(WOOD_HI, clampf((y - h) / 0.6 + 0.45, 0.0, 1.0))
		c.a = 0.0
		return c)
	for i in 3:
		var a := TAU * i / 3.0 + _rng.randf_range(-0.6, 0.6)
		var d := Vector3(cos(a), 0, sin(a))
		var p := d * _rng.randf_range(1.6, 2.3)
		var along := d.rotated(Vector3.UP, 1.2) * _rng.randf_range(0.35, 0.6)
		_tube("GnawedWood", PackedVector3Array([p - along + Vector3(0, 0.02, 0), p + Vector3(0, 0.1, 0), p + along + Vector3(0, 0.05, 0)]), 0.13, 0.02, 6, WOOD_LO, WOOD_HI)


# --- Znajdźki: jeden prosty kształt i jeden mocny kolor, cała lekko świeci ------

## Bog Iron: trzy grube, zaokrąglone bryły rdzy.
func _k_m_item_iron() -> void:
	for q: Array in [[Vector3(-0.1, 0.2, 0.02), 0.26], [Vector3(0.24, 0.13, 0.1), 0.17], [Vector3(0.08, 0.12, -0.22), 0.15]]:
		var r := float(q[1])
		_blob("ItemIron", q[0], Vector3(r, r * 0.85, r), 2, 0.16, func(d: Vector3, k: float) -> Color:
			var c := Color(0.5, 0.14, 0.08).lerp(Color(1.0, 0.5, 0.16), clampf(smoothstep(-0.4, 0.9, d.y) * 0.8 + (k - 1.0) * 2.0, 0.0, 1.0))
			c.a = 1.0
			return c)


## Toxin Gland: pękaty pęcherz na fioletowym ogonku.
func _k_m_item_gland() -> void:
	var prof: Array[Vector2] = [Vector2(0.01, 0.0), Vector2(0.17, 0.03), Vector2(0.26, 0.15), Vector2(0.25, 0.28), Vector2(0.16, 0.41), Vector2(0.08, 0.49), Vector2(0.06, 0.52)]
	_lathe("ItemGland", Vector3.ZERO, Basis.IDENTITY, prof, 0.0, TAU, 16, 0.04, 4.0, 0.0, Color(0.95, 1.0, 0.25, 1.0), Color(0.7, 1.0, 0.12, 1.0), true)
	_tube("ItemStalk", _smooth3(PackedVector3Array([Vector3(0, 0.45, 0), Vector3(0, 0.72, 0), Vector3(0.24, 0.72, 0), Vector3(0.24, 0.55, 0)]), 9), 0.09, 0.03, 8, Color(0.42, 0.12, 0.5), Color(0.7, 0.25, 0.75))


## Old Bones: pęk trzech zakrzywionych żeberek, związany szeroką śliwkową opaską.
func _k_m_item_bones() -> void:
	for i in 3:
		var a := TAU * i / 3.0
		var d := Vector3(cos(a), 0, sin(a))
		_tube_c("ItemBone", _smooth3(PackedVector3Array([d * 0.2 + Vector3(0, 0.0, 0), d * 0.02 + Vector3(0, 0.3, 0), d * 0.4 + Vector3(0, 0.75, 0)]), 9),
			[0.03, 0.095, 0.09, 0.085, 0.08, 0.072, 0.06, 0.04, 0.004], 9, func(_t: float, _a: float, _p: Vector3) -> Color: return Color.WHITE)
	_repaint("ItemBone", 0, func(up: float, _y: float) -> Color: return Color(Color(0.8, 0.68, 0.72).lerp(Color(1.0, 0.95, 0.78), smoothstep(-0.6, 0.2, up)), 1.0))
	var band: Array[Vector2] = [Vector2(0.1, 0.2), Vector2(0.2, 0.23), Vector2(0.21, 0.32), Vector2(0.19, 0.4), Vector2(0.1, 0.43)]
	_lathe("ItemStalk", Vector3.ZERO, Basis.IDENTITY, band, 0.0, TAU, 14, 0.0, 1.0, 0.0, Color(0.62, 0.14, 0.55), Color(0.62, 0.14, 0.55), true)


## Bogmaw Tooth: jeden wielki, zakrzywiony kieł z ciemnym dziąsłem.
func _k_m_item_tooth() -> void:
	_tube_c("ItemBone", _smooth3(PackedVector3Array([Vector3(-0.06, 0.08, 0), Vector3(-0.1, 0.55, 0), Vector3(0.3, 0.85, 0)]), 9), [0.17, 0.175, 0.17, 0.155, 0.135, 0.11, 0.08, 0.045, 0.01], 12,
		func(t: float, _a: float, _p: Vector3) -> Color: return Color(Color(1.0, 0.62, 0.2).lerp(Color(1.0, 0.95, 0.8), smoothstep(0.05, 0.5, t)), 1.0))
	_blob("ItemStalk", Vector3(-0.06, 0.09, 0), Vector3(0.23, 0.13, 0.23), 2, 0.12, func(_d: Vector3, _k: float) -> Color: return Color(0.5, 0.12, 0.4))


## Projekt: gruby zwój z turkusową opaską (turkus to kolor domu).
func _k_m_item_plan() -> void:
	var x := _basis(Vector3(1, 0.22, 0))
	var c := Vector3(0, 0.3, 0)
	var prof: Array[Vector2] = [Vector2(0.03, -0.38), Vector2(0.07, -0.42), Vector2(0.14, -0.42), Vector2(0.15, -0.38), Vector2(0.14, 0.0), Vector2(0.15, 0.38), Vector2(0.14, 0.42), Vector2(0.07, 0.42), Vector2(0.03, 0.38)]
	_lathe("ItemPaper", c, x, prof, 0.0, TAU, 14, 0.0, 1.0, 0.0, Color(0.75, 0.5, 0.28, 1.0), Color(1.0, 0.9, 0.66, 1.0), true)
	var band: Array[Vector2] = [Vector2(0.14, -0.09), Vector2(0.175, -0.07), Vector2(0.175, 0.07), Vector2(0.14, 0.09)]
	_lathe("ItemBand", c, x, band, 0.0, TAU, 14, 0.0, 1.0, 0.0, Color(0.1, 0.8, 0.8, 1.0), Color(0.1, 0.8, 0.8, 1.0), true)
