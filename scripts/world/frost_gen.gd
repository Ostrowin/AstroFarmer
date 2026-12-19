class_name FrostGen
extends DetailGen
## Detale Mroźnych Szczytów z ziarna (wg szkicu docs/Mrozne_Szczyty_szkic.md). Ta sama konwencja co DetailGen:
## powierzchnie nazwane jak materiały PeaksProps, kolor wierzchołka = odcień (sRGB, przeliczany na liniowy),
## alfa = maska świecenia, UV.x = od nasady do czubka (świecenie, zwisanie). Detale rosną w +Y od (0,0,0);
## sople zwisają w -Y od krawędzi, pióra szronu rosną w +X (przy rozsiewie obrócone pod wiatr).
##   frostspire_a/b/c - spiralna sosna 6 / 9 / 13 m: skręcony pień, okółki płaskich, opadających gałęzi
##                      (końce się unoszą), czapy śniegu na gałęziach, kryształowy grot świecący nocą,
##   chimeglass_a/b   - szklane drzewo 5 / 8 m: kryształowy pień i gałęzie-pryzmaty z grotami, złote dzwoneczki,
##   heater_bloom     - kępa bulw ze świecącymi szczelinami i ciemnych, mięsistych liści,
##   frost_thistle    - oset z kulą szklanych kolców, frost_grass - kępa źdźbeł z oszronionymi końcami,
##   moss_tuft        - kępka mchu przy źródłach, icicles - kępa sopli, rime - pióra szronu,
##   serac            - blok lodu z czapą śniegu, snow_rock_a/b - głazy w warstwach z porostem i śniegiem,
##   scree            - drobne kamienie piargu.

const KINDS := ["frostspire_a", "frostspire_b", "frostspire_c", "chimeglass_a", "chimeglass_b", "heater_bloom",
	"frost_thistle", "frost_grass", "moss_tuft", "icicles", "rime", "serac", "snow_rock_a", "snow_rock_b", "scree"]
## Wysokość drzew (do kolizji pni i zasięgu widoczności).
const TREE_HEIGHT := {"frostspire_a": 6.0, "frostspire_b": 9.0, "frostspire_c": 13.0, "chimeglass_a": 5.0,
	"chimeglass_b": 8.0}

static var _fcache := {}


static func has_frost(kind: String) -> bool:
	return KINDS.has(kind)


## Siatka wariantu (z pamięci). `material`: (nazwa materiału, rodzaj) -> Material.
static func frost_mesh(kind: String, variant: int, material: Callable) -> ArrayMesh:
	var key := "%s#%d" % [kind, variant]
	if _fcache.has(key):
		return _fcache[key]
	var g := FrostGen.new()
	g._rng.seed = Seeds.derive(1, kind, variant)
	g.call("_k_" + kind)
	var m := ArrayMesh.new()
	for surf_name: String in g._surfs:
		var s: Surf = g._surfs[surf_name]
		if s.verts.is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = s.verts
		arr[Mesh.ARRAY_NORMAL] = s.normals
		arr[Mesh.ARRAY_TEX_UV] = s.uvs
		arr[Mesh.ARRAY_COLOR] = s.colors
		arr[Mesh.ARRAY_INDEX] = s.indices
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.surface_set_material(m.get_surface_count() - 1, material.call(surf_name, kind))
	_fcache[key] = m
	return m


# ================================================================ drzewa

func _k_frostspire_a() -> void:
	_frostspire(6.0 * _rng.randf_range(0.9, 1.1))


func _k_frostspire_b() -> void:
	_frostspire(9.0 * _rng.randf_range(0.9, 1.1))


func _k_frostspire_c() -> void:
	_frostspire(13.0 * _rng.randf_range(0.9, 1.1))


func _frostspire(height: float) -> void:
	var twist := _rng.randf_range(0.3, 0.65)
	var ph := _rng.randf() * TAU
	var trunk := PackedVector3Array()
	var radii := []
	for k in 9:
		var t := k / 8.0
		trunk.append(Vector3(0.2 * sin(t * 5.0 + ph), t * height - 0.4, 0.2 * cos(t * 4.0 + ph)))
		radii.append(maxf(0.05, (0.08 + 0.03 * height) * (1.0 - t * 0.92)))
	var bark := func(t: float, a: float, _p: Vector3) -> Color:
		var c := Color(0.27, 0.22, 0.26).lerp(Color(0.42, 0.36, 0.4), 0.5 + 0.5 * sin(a * 3.0 + t * 20.0))
		return Color(c.r, c.g, c.b, 0.0)
	_tube_c("PineBark", trunk, radii, 7, bark, 0.15)
	var whorls := int(6 + height * 0.55)
	var needle := _s("PineNeedle")
	var snow := _s("PineSnow")
	for w in whorls:
		var t := 0.14 + 0.8 * w / whorls
		var c := _along(trunk, t)
		var R := 0.45 + height * 0.3 * pow(1.0 - t, 0.85)
		var nb := 5 + int(R * 1.6)
		var rot := w * twist + _rng.randf() * 0.3
		for k in nb:
			var a := rot + k * TAU / nb + _rng.randf_range(-0.15, 0.15)
			var d := Vector3(cos(a), 0.0, sin(a))
			var side := Vector3(-d.z, 0.0, d.x)
			var L := R * _rng.randf_range(0.85, 1.1)
			var pts := PackedVector3Array()
			var widths := []
			var spts := PackedVector3Array()
			var swidths := []
			for i in 6:
				var u := i / 5.0
				var p := c + d * (L * u) + Vector3.UP * (-0.33 * L * sin(PI * u * 0.85) + 0.22 * L * u * u * u)
				pts.append(p)
				var wdt := L * 0.42 * (0.25 + 0.75 * sin(PI * minf(1.0, u * 1.05 + 0.02)))
				widths.append(wdt)
				if u > 0.04 and u < 0.8:
					spts.append(p + Vector3.UP * (0.05 + 0.03 * L))
					swidths.append(wdt * 0.7)
			var tint := _rng.randf_range(0.85, 1.15)
			_strip("PineNeedle", pts, widths, side, Color(0.1, 0.27, 0.3) * tint, Color(0.36, 0.55, 0.58), 0.0, 0.0, Vector3.UP)
			if spts.size() >= 2:
				_strip("PineSnow", spts, swidths, side, Color(0.94, 0.96, 1.0), Color(0.98, 0.99, 1.0), 0.0, 0.0, Vector3.UP)
	var tip := trunk[trunk.size() - 1]
	_tube("PineTip", PackedVector3Array([tip - Vector3(0, 0.4, 0), tip + Vector3(0, 0.9 + 0.06 * height, 0)]),
		0.13 + 0.012 * height, 0.0, 6, Color(0.7, 0.95, 1.0, 1.0), Color(0.85, 1.0, 1.0, 1.0))
	var _u := [needle, snow]


func _k_chimeglass_a() -> void:
	_chimeglass(5.0 * _rng.randf_range(0.9, 1.15))


func _k_chimeglass_b() -> void:
	_chimeglass(8.0 * _rng.randf_range(0.9, 1.15))


func _chimeglass(height: float) -> void:
	var lean := Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * 0.6
	var base := Vector3(0, -0.3, 0)
	var top := base + lean + Vector3(0, height, 0)
	var mid := base + lean * 0.3 + Vector3(_rng.randf_range(-0.4, 0.4), height * 0.5, _rng.randf_range(-0.4, 0.4))
	var trunk := _smooth3(PackedVector3Array([base, mid, top]), 7)
	var radii := []
	for k in 7:
		radii.append(0.04 * height * (1.0 - k / 7.0) + 0.08)
	var glass := func(t: float, a: float, _p: Vector3) -> Color:
		var k := 0.85 + 0.15 * sin(a * 3.0 + t * 9.0)
		return Color(k * 0.88, k * 0.94, k, t * 0.5)
	_tube_c("Chimeglass", trunk, radii, 6, glass)
	_tube("ChimeTip", PackedVector3Array([top, top + (top - mid).normalized() * 1.2]), 0.12, 0.0, 6, Color(1, 1, 1, 1), Color(1, 1, 1, 1))
	for k in _rng.randi_range(5, 8):
		var t := _rng.randf_range(0.3, 0.85)
		var p0 := _along(trunk, t)
		var a := _rng.randf() * TAU
		var d := Vector3(cos(a), _rng.randf_range(0.35, 1.0), sin(a)).normalized()
		var L := height * _rng.randf_range(0.25, 0.45) * (1.15 - t)
		var p1 := p0 + d * L * 0.6
		var p2 := p0 + d * L + Vector3(0, L * 0.15, 0)
		_tube_c("Chimeglass", PackedVector3Array([p0, p1, p2]), [0.12, 0.08, 0.035], 6, glass)
		_tube("ChimeTip", PackedVector3Array([p2, p2 + (p2 - p1).normalized() * 0.55]), 0.08, 0.0, 6, Color(1, 1, 1, 1), Color(1, 1, 1, 1))
		for q in _rng.randi_range(2, 4):
			var hp := p1.lerp(p2, _rng.randf())
			var L2 := _rng.randf_range(0.3, 0.9)
			var bp := hp - Vector3(0, L2, 0)
			# Nitka i dzwoneczek w jednej powierzchni: UV.x rośnie w dół (zwisanie w shaderze).
			_tube("ChimeBell", PackedVector3Array([hp, bp]), 0.012, 0.012, 3, Color(0.8, 0.85, 0.9, 0.0), Color(0.8, 0.85, 0.9, 0.0))
			var prof: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.06, -0.03), Vector2(0.1, -0.12), Vector2(0.12, -0.22), Vector2(0.0, -0.2)]
			_lathe_down_bell(bp, prof)


## Dzwoneczek: bryła obrotowa w dół od punktu zawieszenia, UV.x = 1 (cały zwisa razem z końcem nitki).
func _lathe_down_bell(at: Vector3, prof: Array[Vector2]) -> void:
	var s := _s("ChimeBell")
	var start := s.verts.size()
	var seg := 8
	for i in prof.size():
		for k in seg + 1:
			var a := TAU * k / seg
			var local := Vector3(cos(a) * prof[i].x, prof[i].y, sin(a) * prof[i].x)
			var nl := Vector3(cos(a), 0.3, sin(a)).normalized()
			_v(s, at + local, nl, Vector2(1.0, float(k) / seg), Color(1.0, 0.85, 0.5, 1.0))
	var row := seg + 1
	for i in prof.size() - 1:
		for k in seg:
			var a := start + i * row + k
			_tri(s, a, a + row, a + 1, s.normals[a])
			_tri(s, a + 1, a + row, a + row + 1, s.normals[a + 1])


# ================================================================ rośliny

func _k_heater_bloom() -> void:
	var s := 1.0
	for k in _rng.randi_range(5, 7):
		var a := k * TAU / 6.0 + _rng.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		var L := s * _rng.randf_range(0.6, 0.9)
		var pts := PackedVector3Array()
		var widths := []
		for i in 5:
			var u := i / 4.0
			pts.append(d * (L * u) + Vector3.UP * (0.25 * L * sin(PI * u * 0.8)))
			widths.append(L * 0.45 * sin(PI * minf(1.0, u * 0.95 + 0.05)) + 0.01)
		_strip("HeaterLeaf", pts, widths, Vector3(-d.z, 0, d.x), Color(0.42, 0.1, 0.1), Color(0.62, 0.18, 0.14), 0.0, 0.0, Vector3.UP)
	for k in _rng.randi_range(3, 5):
		var a := _rng.randf() * TAU
		var base := Vector3(cos(a), 0, sin(a)) * s * _rng.randf_range(0.05, 0.3)
		var hgt := s * _rng.randf_range(0.35, 0.75)
		var rb := s * _rng.randf_range(0.16, 0.26)
		_tube("HeaterLeaf", PackedVector3Array([base, base + Vector3.UP * hgt * 0.6]), 0.05 * s, 0.04 * s, 5, Color(0.4, 0.1, 0.1), Color(0.5, 0.14, 0.1))
		_bulb(base + Vector3.UP * hgt * 0.5, rb)


## Bulwa: cebulowaty kształt, szczeliny świecą (alfa koloru), ciemniejsza u nasady.
func _bulb(c: Vector3, rb: float) -> void:
	var s := _s("HeaterBulb")
	var start := s.verts.size()
	var prof: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(rb * 0.6, rb * 0.2), Vector2(rb, rb * 0.9), Vector2(rb * 0.85, rb * 1.6), Vector2(rb * 0.35, rb * 2.1), Vector2(0.0, rb * 2.4)]
	var seg := 12
	var ph := _rng.randf() * TAU
	for i in prof.size():
		var u := float(i) / (prof.size() - 1)
		var prev := prof[maxi(i - 1, 0)]
		var nxt := prof[mini(i + 1, prof.size() - 1)]
		var tan := (nxt - prev).normalized()
		for k in seg + 1:
			var f := float(k) / seg
			var a := TAU * f
			var rib := 1.0 + 0.06 * sin(a * 7.0 + ph)
			var local := Vector3(cos(a) * prof[i].x * rib, prof[i].y, sin(a) * prof[i].x * rib)
			var nl := Vector3(cos(a) * tan.y, -tan.x, sin(a) * tan.y).normalized()
			var slit := 1.0 if sin(a * 7.0 + ph) > 0.55 and u > 0.2 and u < 0.85 else 0.2
			var col := Color(0.6, 0.16, 0.08).lerp(Color(1.0, 0.55, 0.2), smoothstep(0.1, 0.6, u))
			_v(s, c + local, nl, Vector2(u, f), Color(col.r, col.g, col.b, slit))
	var row := seg + 1
	for i in prof.size() - 1:
		for k in seg:
			var a := start + i * row + k
			_tri(s, a, a + row, a + 1, s.normals[a])
			_tri(s, a + 1, a + row, a + row + 1, s.normals[a + 1])


func _k_frost_thistle() -> void:
	for q in _rng.randi_range(1, 3):
		var off := Vector3(_rng.randf_range(-0.6, 0.6), 0, _rng.randf_range(-0.6, 0.6)) if q > 0 else Vector3.ZERO
		var sc := _rng.randf_range(0.7, 1.25)
		var top := off + Vector3(_rng.randf_range(-0.1, 0.1), sc * _rng.randf_range(0.45, 0.85), _rng.randf_range(-0.1, 0.1))
		_tube("ThistleStem", PackedVector3Array([off, top]), 0.025 * sc, 0.018 * sc, 4, Color(0.45, 0.5, 0.55), Color(0.55, 0.6, 0.65))
		var n := 24
		for k in n:
			var yk := 1.0 - 2.0 * (k + 0.5) / n
			var rr := sqrt(1.0 - yk * yk)
			var a := k * GOLDEN
			var d := Vector3(cos(a) * rr, yk, sin(a) * rr)
			var L := sc * _rng.randf_range(0.16, 0.3)
			_tube("Thistle", PackedVector3Array([top + d * 0.04 * sc, top + d * L]), 0.016 * sc, 0.0, 3, Color(0.85, 0.92, 1.0, 0.0), Color(0.95, 1.0, 1.0, 1.0))


func _k_frost_grass() -> void:
	for i in _rng.randi_range(14, 26):
		var a := _rng.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		var base := out * _rng.randf_range(0.0, 0.25)
		var pts := _arc(base, (Vector3.UP * 2.0 + out * _rng.randf_range(0.3, 1.0)).normalized(), _rng.randf_range(0.25, 0.6), _rng.randf_range(0.2, 1.0), out, 4)
		var tint := _rng.randf_range(0.85, 1.15)
		_strip("FrostGrass", pts, [0.035, 0.03, 0.022, 0.012, 0.003], _side_of(out), Color(0.55, 0.44, 0.24) * tint, Color(0.92, 0.95, 0.98), 0.0, 0.0, out)


func _k_moss_tuft() -> void:
	var colfn := func(d: Vector3, _k: float) -> Color:
		var c := Color(0.25, 0.42, 0.14).lerp(Color(0.45, 0.62, 0.2), clampf(d.y, 0.0, 1.0))
		return Color(c.r, c.g, c.b, 0.0)
	_blob("Moss", Vector3(0, -0.02, 0), Vector3(0.45, 0.16, 0.45), 2, 0.25, colfn, 0.4)
	for i in _rng.randi_range(10, 18):
		var a := _rng.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		var pts := _arc(out * _rng.randf_range(0.0, 0.35) + Vector3(0, 0.08, 0), (Vector3.UP * 2.0 + out).normalized(), _rng.randf_range(0.1, 0.25), 0.6, out, 3)
		_strip("Moss", pts, [0.02, 0.015, 0.01, 0.003], _side_of(out), Color(0.3, 0.5, 0.16), Color(0.55, 0.7, 0.25), 0.0, 0.0, out)


# ================================================================ lód i kamień

func _k_icicles() -> void:
	for k in _rng.randi_range(4, 9):
		var p := Vector3(_rng.randf_range(-0.9, 0.9), _rng.randf_range(-0.1, 0.05), _rng.randf_range(-0.3, 0.3))
		var L := 2.4 * pow(_rng.randf_range(0.25, 1.0), 1.5)
		var r := 0.035 + 0.06 * L
		var j := Vector3(_rng.randf_range(-0.05, 0.05), 0, _rng.randf_range(-0.05, 0.05))
		var pts := PackedVector3Array([p, p - Vector3(0, L * 0.5, 0) + j, p - Vector3(0, L, 0)])
		var col := func(t: float, _a: float, _p: Vector3) -> Color:
			return Color(0.85, 0.95, 1.0, t)
		_tube_c("Ice", pts, [r, r * 0.55, 0.0], 6, col)


func _k_rime() -> void:
	for k in _rng.randi_range(5, 10):
		var base := Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.1, 0.4), _rng.randf_range(-0.6, 0.6))
		var d := (Vector3(1.0, _rng.randf_range(-0.1, 0.35), _rng.randf_range(-0.25, 0.25))).normalized()
		var L := _rng.randf_range(0.25, 1.2)
		var pts := PackedVector3Array([base, base + d * L * 0.5, base + d * L])
		_strip("Rime", pts, [0.28 * L, 0.18 * L, 0.01], Vector3(0, 0, 1), Color(0.88, 0.94, 1.0), Color(1, 1, 1), 0.0, 0.3, Vector3.UP)
		_strip("Rime", pts, [0.18 * L, 0.11 * L, 0.01], Vector3.UP, Color(0.88, 0.94, 1.0), Color(1, 1, 1), 0.0, 0.3, Vector3(0, 0, 1))


func _k_serac() -> void:
	var r := Vector3(_rng.randf_range(2.0, 4.5), _rng.randf_range(2.5, 6.0), _rng.randf_range(1.6, 3.6))
	var colfn := func(d: Vector3, _k: float) -> Color:
		var s := smoothstep(0.55, 0.8, d.y)
		var c := Color(0.78, 0.9, 1.0).lerp(Color(1.0, 1.0, 1.0), s)
		return Color(c.r, c.g, c.b, 1.0 - s)
	_blob("Serac", Vector3(0, r.y * 0.35, 0), r, 2, 0.14, colfn, 0.25)


func _k_snow_rock_a() -> void:
	_snow_rock(Vector3(1.2, 0.75, 1.0), 0.0)


func _k_snow_rock_b() -> void:
	_snow_rock(Vector3(1.6, 1.1, 1.3), 0.1)


func _snow_rock(r: Vector3, snow_bias: float) -> void:
	var stone := Color(0.4, 0.37, 0.41) * _rng.randf_range(0.85, 1.1)
	var dark := Color(0.24, 0.22, 0.25)
	var lichen := Color(0.78, 0.42, 0.16)
	var mn := FastNoiseLite.new()
	mn.seed = _rng.randi()
	mn.frequency = 2.2
	var colfn := func(d: Vector3, k: float) -> Color:
		var band := 0.5 + 0.5 * sin(d.y * 7.0 + mn.get_noise_3dv(d) * 3.0)
		var col := dark.lerp(stone, band) * (0.8 + 0.4 * clampf(k - 0.85, 0.0, 0.3) / 0.3)
		var lich := smoothstep(0.25, 0.45, mn.get_noise_3dv(d * 1.7 + Vector3(3, 0, 0))) * (1.0 - smoothstep(0.3, 0.6, d.y))
		col = col.lerp(lichen, lich * 0.75)
		var snow := smoothstep(0.42 - snow_bias, 0.62 - snow_bias, d.y + mn.get_noise_3dv(d * 1.4) * 0.15)
		col = col.lerp(Color(0.93, 0.96, 1.0), snow)
		return Color(col.r, col.g, col.b, 0.0)
	_blob("Rock", Vector3.ZERO, r, 2, 0.2, colfn, 0.3)


func _k_scree() -> void:
	for i in _rng.randi_range(5, 9):
		var c := Vector3(_rng.randf_range(-0.9, 0.9), 0, _rng.randf_range(-0.9, 0.9))
		var sz := _rng.randf_range(0.08, 0.3)
		var colfn := func(d: Vector3, _k: float) -> Color:
			var g := Color(0.42, 0.4, 0.42) * (0.8 + 0.3 * d.y)
			return Color(g.r, g.g, g.b, 0.0)
		_blob("Rock", c, Vector3(sz, sz * 0.6, sz * 0.85), 1, 0.2, colfn, 0.3)
