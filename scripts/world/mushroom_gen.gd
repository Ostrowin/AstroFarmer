class_name MushroomGen
extends RefCounted
## Drzewa-grzyby z ziarna (ProcGen), rodzaj &"cap_tree":
##   wygięty trzon z bulwą u podstawy i kołnierzem, kapelusz w jednym z kształtów
##   (kopuła, parasol, dzwon, lejek, piętra), falisty brzeg, świecące blaszki pod spodem,
##   czasem zwisające świecące nitki, czasem młode grzybki u podstawy.
## Kolory z palety wybranej ziarnem (w wierzchołkach), rysunek części: art/materials/flora_mush.gdshader.

const KINDS: Array = [&"cap_tree"]
const VERSION := 1
const SHADER := preload("res://art/materials/flora_mush.gdshader")
const STYLES := ["dome", "umbrella", "bell", "funnel", "tiers"]
## Palety: [środek kapelusza, brzeg, świecenie blaszek, trzon].
const PALETTES := [
	[Color(0.75, 0.2, 0.55), Color(0.42, 0.18, 0.62), Color(0.35, 1.0, 0.95), Color(0.9, 0.85, 0.95)],
	[Color(0.1, 0.45, 0.5), Color(0.08, 0.2, 0.38), Color(0.65, 1.0, 0.4), Color(0.85, 0.92, 0.88)],
	[Color(0.95, 0.42, 0.15), Color(0.7, 0.15, 0.2), Color(1.0, 0.75, 0.3), Color(0.95, 0.88, 0.78)],
	[Color(0.78, 0.65, 0.95), Color(0.95, 0.5, 0.75), Color(1.0, 0.75, 0.95), Color(0.92, 0.9, 0.98)],
	[Color(0.55, 0.85, 0.2), Color(0.85, 0.75, 0.15), Color(0.3, 1.0, 0.85), Color(0.88, 0.9, 0.8)],
]
const LOD_SEG := [28, 14, 8]
const LOD_RING := [10, 6, 3]
const LOD_SIDES := [10, 6, 4]

static var _mats := {}
static var _night := 0.0

var _rng := RandomNumberGenerator.new()
var _pal: Array
var _stems: Array[Dictionary] = []
var _caps: Array[Dictionary] = []
var _skirts: Array[Dictionary] = []
var _strands: Array[Dictionary] = []
var _height := 5.0
var _r0 := 0.3


class Buf:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()


static func has_kind(kind: StringName) -> bool:
	return KINDS.has(kind)


static func generate(_kind: StringName, seed: int) -> GenMeshes:
	var g := MushroomGen.new()
	g._rng.seed = seed
	g._pal = PALETTES[g._rng.randi() % PALETTES.size()]
	g._make()
	var m := GenMeshes.new()
	for lod in 3:
		var suffix: String = ["", "_mid", "_far"][lod]
		var stem := Buf.new()
		var cap := Buf.new()
		var gills := Buf.new()
		var strands := Buf.new()
		for s in g._stems:
			if lod == 2 and s.get("baby", false):
				continue
			g._tube(stem, s["pts"], s["radii"], LOD_SIDES[lod], s["col"])
		for sk in g._skirts:
			g._lathe(stem, sk, sk["profile"], LOD_SEG[lod], LOD_RING[lod], false)
		for c in g._caps:
			if lod == 2 and c.get("baby", false):
				continue
			g._lathe(cap, c, c["top"], LOD_SEG[lod], LOD_RING[lod], false)
			g._lathe(gills, c, c["under"], LOD_SEG[lod], LOD_RING[lod], true)
		if lod < 2:
			for st in g._strands:
				g._strand(strands, st, 4 if lod == 0 else 2)
		for pair: Array in [[stem, "Stem"], [cap, "Cap"], [gills, "Gills"], [strands, "Strands"]]:
			var mesh := g._mesh(pair[0])
			if mesh:
				m.meshes[pair[1] + suffix] = mesh
	m.materials = {"Stem": "mush/cap_tree/stem", "Cap": "mush/cap_tree/cap", "Gills": "mush/cap_tree/gills", "Strands": "mush/cap_tree/strand"}
	m.collider = Vector2(maxf(g._r0 * 1.4, 0.25), 2.5)
	var R: float = g._caps[0]["R"]
	m.size = Vector3(R * 2.0, g._height * 1.15, R * 2.0)
	return m


static func material(key: String) -> Material:
	if _mats.is_empty():
		for pair: Array in [["stem", 0], ["cap", 1], ["gills", 2], ["strand", 3]]:
			var mat := ShaderMaterial.new()
			mat.shader = SHADER
			mat.set_shader_parameter("part", pair[1])
			_mats[pair[0]] = mat
		set_night(_night)
	return _mats.get(key.get_slice("/", 2))


static func set_night(value: float) -> void:
	_night = value
	for m: ShaderMaterial in _mats.values():
		m.set_shader_parameter("night", value)


# ---------------------------------------------------------------- kształt

func _make() -> void:
	_height = _rng.randf_range(3.0, 7.5)
	var h := _height
	var style: String = STYLES[_rng.randi() % STYLES.size()]
	var lean := Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * h * 0.16
	var p1 := Vector3(lean.x * 0.15 + _rng.randf_range(-0.2, 0.2), h * 0.35, lean.z * 0.15 + _rng.randf_range(-0.2, 0.2))
	var p2 := Vector3(lean.x * 0.9, h * 0.7, lean.z * 0.9)
	var p3 := Vector3(lean.x, h, lean.z)
	var pts := PackedVector3Array()
	var radii := PackedFloat32Array()
	_r0 = h * _rng.randf_range(0.045, 0.075)
	for i in 15:
		var t := i / 14.0
		var u := 1.0 - t
		pts.append(Vector3.ZERO * u * u * u + p1 * 3.0 * u * u * t + p2 * 3.0 * u * t * t + p3 * t * t * t)
		radii.append(_r0 * (1.0 + 0.9 * pow(1.0 - t, 5.0)) * lerpf(1.0, 0.7, t))
	var stem_col: Color = _pal[3]
	_stems.append({"pts": pts, "radii": radii, "col": stem_col})
	var top_dir := (pts[14] - pts[13]).normalized()
	var axis := (top_dir * 0.35 + Vector3.UP * 0.65).normalized()
	var R := h * _rng.randf_range(0.42, 0.7)
	if style == "tiers":
		var n := _rng.randi_range(2, 3)
		for i in n:
			var t := lerpf(1.0, 0.55, float(i) / n)
			var at := _along(pts, t)
			_add_cap(at, axis, R * lerpf(0.6, 1.1, float(i) / maxf(n - 1, 1)), "umbrella", _r0 * 0.8, false)
	else:
		_add_cap(pts[14], axis, R, style, _r0 * 0.75, false)
	# kołnierz na trzonie
	if style != "tiers" and _rng.randf() < 0.75:
		var t := _rng.randf_range(0.55, 0.72)
		var at := _along(pts, t)
		var rr := _r0 * 0.9
		var prof: Array[Vector2] = [Vector2(rr, 0.05 * h), Vector2(rr * 1.9, -0.02 * h), Vector2(rr * 2.5, -0.08 * h)]
		_skirts.append({"c": at, "axis": Vector3.UP, "profile": prof, "col": stem_col.lightened(0.1), "wave": 0.12, "k": 7.0, "phase": _rng.randf() * TAU, "R": rr * 2.5})
	# świecące nitki spod brzegu
	if _rng.randf() < 0.6:
		var cap: Dictionary = _caps[0]
		for i in _rng.randi_range(6, 18):
			var a := _rng.randf() * TAU
			var rim := _cap_point(cap, cap["rim_r"] * _rng.randf_range(0.75, 0.97), cap["rim_y"], a)
			_strands.append({"p": rim, "len": _rng.randf_range(0.3, 1.0) * R * 0.6, "w": _rng.randf_range(0.025, 0.05), "a": a, "col": _pal[2]})
	# młode grzybki u podstawy
	for i in _rng.randi_range(0, 4):
		var a := _rng.randf() * TAU
		var d := _r0 * _rng.randf_range(3.0, 8.0)
		var s := h * _rng.randf_range(0.07, 0.16)
		var base := Vector3(cos(a) * d, 0, sin(a) * d)
		var top := base + Vector3(_rng.randf_range(-0.1, 0.1) * s, s, _rng.randf_range(-0.1, 0.1) * s)
		var bp := PackedVector3Array([base, base.lerp(top, 0.5) + Vector3(0.03, 0, 0) * s, top])
		var br := PackedFloat32Array([s * 0.12, s * 0.09, s * 0.07])
		_stems.append({"pts": bp, "radii": br, "col": stem_col, "baby": true})
		_add_cap(top, Vector3.UP, s * _rng.randf_range(0.45, 0.7), ["dome", "bell", "umbrella"][_rng.randi() % 3], s * 0.06, true)


func _add_cap(at: Vector3, axis: Vector3, R: float, style: String, stem_r: float, baby: bool) -> void:
	var H: float
	var top: Array[Vector2] = []
	var under: Array[Vector2] = []
	var n := 12
	match style:
		"dome":
			H = R * _rng.randf_range(0.5, 0.8)
			for k in n + 1:
				var u := float(k) / n
				top.append(Vector2(R * sin(u * PI * 0.5), H * cos(u * PI * 0.5)))
		"umbrella":
			H = R * _rng.randf_range(0.18, 0.32)
			for k in n + 1:
				var u := float(k) / n
				top.append(Vector2(R * u, H * (1.0 - u * u) + H * 0.25 * smoothstep(0.8, 1.0, u)))
		"bell":
			H = R * _rng.randf_range(0.9, 1.3)
			for k in n + 1:
				var u := float(k) / n
				var a := u * PI * 0.62
				top.append(Vector2(R * sin(a) / sin(PI * 0.62), H * cos(a)))
		"funnel":
			H = R * _rng.randf_range(0.3, 0.45)
			for k in n + 1:
				var u := float(k) / n
				top.append(Vector2(R * u, H * 0.15 + H * pow(u, 1.6)))
	var rim: Vector2 = top[top.size() - 1]
	var stem_y := rim.y + H * (0.22 if style != "funnel" else -1.1)
	if style == "bell":
		stem_y = rim.y + H * 0.75
	for k in n + 1:
		var s := float(k) / n
		var p := rim.lerp(Vector2(stem_r, stem_y), s)
		p.y += sin(s * PI) * H * 0.08
		under.append(p)
	var c0: Color = _pal[0]
	var c1: Color = _pal[1]
	var v := _rng.randf_range(0.88, 1.1)
	_caps.append({"c": at, "axis": axis, "top": top, "under": under, "R": R, "rim_r": rim.x, "rim_y": rim.y,
		"col": Color(c0.r * v, c0.g * v, c0.b * v), "col2": Color(c1.r * v, c1.g * v, c1.b * v), "glow": _pal[2],
		"wave": _rng.randf_range(0.03, 0.09), "k": float(_rng.randi_range(5, 11)), "phase": _rng.randf() * TAU, "baby": baby})


# ---------------------------------------------------------------- siatki

## Bryła obrotowa wokół osi `info.axis` z profilu (r, y). `under`: blaszki (UV.y od trzonu ku brzegowi).
func _lathe(b: Buf, info: Dictionary, profile: Array, seg: int, rings: int, under: bool) -> void:
	var c: Vector3 = info["c"]
	var axis: Vector3 = info["axis"]
	var basis := _basis(axis)
	var pts: Array[Vector2] = _resample(profile, rings)
	var start := b.verts.size()
	var R: float = info.get("R", 1.0)
	var col_a: Color = info.get("col", Color.WHITE)
	var col_b: Color = info.get("col2", col_a)
	var glow: Color = info.get("glow", Color.WHITE)
	for i in pts.size():
		var p := pts[i]
		var prev := pts[maxi(i - 1, 0)]
		var nxt := pts[mini(i + 1, pts.size() - 1)]
		var tan := (nxt - prev).normalized()
		var n2 := Vector2(-tan.y, tan.x)
		var radial := clampf(p.x / maxf(R, 0.001), 0.0, 1.0)
		for s in seg + 1:
			var a := TAU * s / seg
			var wave := 1.0 + float(info["wave"]) * sin(a * float(info["k"]) + float(info["phase"])) * smoothstep(0.6, 1.0, radial)
			var local := Vector3(cos(a) * p.x * wave, p.y, sin(a) * p.x * wave)
			b.verts.append(c + basis * local)
			b.normals.append((basis * Vector3(cos(a) * n2.x, n2.y, sin(a) * n2.x)).normalized())
			b.uvs.append(Vector2(float(s) / seg, radial))
			b.colors.append(glow if under else col_a.lerp(col_b, radial))
	var row := seg + 1
	for i in pts.size() - 1:
		for s in seg:
			var a := start + i * row + s
			b.indices.append_array([a, a + row, a + 1, a + 1, a + row, a + row + 1])


func _cap_point(cap: Dictionary, r: float, y: float, a: float) -> Vector3:
	return (cap["c"] as Vector3) + _basis(cap["axis"]) * Vector3(cos(a) * r, y, sin(a) * r)


## Świecąca nitka: dwie skrzyżowane wąskie karty zwisające z brzegu kapelusza.
func _strand(b: Buf, st: Dictionary, segs: int) -> void:
	var p: Vector3 = st["p"]
	var length: float = st["len"]
	var w: float = st["w"]
	for side: Vector3 in [Vector3(cos(st["a"]), 0, sin(st["a"])), Vector3(-sin(st["a"]), 0, cos(st["a"]))]:
		var start := b.verts.size()
		for s in segs + 1:
			var t := float(s) / segs
			var q := p + Vector3(0, -length * t, 0)
			for e in [-0.5, 0.5]:
				b.verts.append(q + side * w * e * (1.0 - t * 0.5))
				b.normals.append(side.cross(Vector3.UP).normalized())
				b.uvs.append(Vector2(e + 0.5, t))
				b.colors.append(st["col"])
		for s in segs:
			var a := start + s * 2
			b.indices.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])


func _tube(b: Buf, pts: PackedVector3Array, radii: PackedFloat32Array, sides: int, col: Color) -> void:
	var n := pts.size()
	var start := b.verts.size()
	var t0 := (pts[1] - pts[0]).normalized()
	var normal := t0.cross(Vector3.RIGHT if absf(t0.x) < 0.9 else Vector3.FORWARD).normalized()
	var vlen := 0.0
	for i in n:
		var t: Vector3
		if i == 0:
			t = (pts[1] - pts[0]).normalized()
		elif i == n - 1:
			t = (pts[n - 1] - pts[n - 2]).normalized()
		else:
			t = (pts[i + 1] - pts[i - 1]).normalized()
		normal = (normal - t * normal.dot(t)).normalized()
		var binorm := t.cross(normal)
		if i > 0:
			vlen += pts[i].distance_to(pts[i - 1])
		var shade := lerpf(0.8, 1.05, float(i) / (n - 1))
		for s in sides + 1:
			var a := TAU * s / sides
			var dv := normal * cos(a) + binorm * sin(a)
			b.verts.append(pts[i] + dv * radii[i])
			b.normals.append(dv)
			b.uvs.append(Vector2(float(s) / sides, vlen))
			b.colors.append(Color(col.r * shade, col.g * shade, col.b * shade))
	for i in n - 1:
		for s in sides:
			var a := start + i * (sides + 1) + s
			var c := a + sides + 1
			b.indices.append_array([a, c, a + 1, a + 1, c, c + 1])


func _mesh(b: Buf) -> ArrayMesh:
	if b.verts.is_empty():
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = b.verts
	arr[Mesh.ARRAY_NORMAL] = b.normals
	arr[Mesh.ARRAY_TEX_UV] = b.uvs
	arr[Mesh.ARRAY_COLOR] = b.colors
	arr[Mesh.ARRAY_INDEX] = b.indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


# ---------------------------------------------------------------- pomocnicze

static func _basis(axis: Vector3) -> Basis:
	var y := axis.normalized()
	var x := y.cross(Vector3.FORWARD)
	if x.length() < 0.05:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


## Profil przepróbkowany do `rings` + 1 punktów (mniej pierścieni na dalszych LOD).
static func _resample(profile: Array, rings: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var n := profile.size() - 1
	for i in rings + 1:
		var x := float(i) / rings * n
		var k := mini(int(x), n - 1)
		out.append((profile[k] as Vector2).lerp(profile[k + 1], x - k))
	return out


static func _along(pts: PackedVector3Array, f: float) -> Vector3:
	var x := clampf(f, 0.0, 1.0) * (pts.size() - 1)
	var i := mini(int(x), pts.size() - 2)
	return pts[i].lerp(pts[i + 1], x - i)
