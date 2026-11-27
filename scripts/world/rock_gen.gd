class_name RockGen
extends RefCounted
## Skały z ziarna (ProcGen):
##   &"boulder"         głaz (czasem z mniejszymi obok), tarasowe warstwy, mech na górze, czasem kryształy,
##   &"spire"           iglica ze stosu zerodowanych bloków z szerszą czapą, kryształy u podstawy,
##   &"crystal_cluster" gniazdo dużych kryształów wyrastających ze skały.
## Bryły to zniekształcone szumem dwudziestościany (3 poziomy szczegółów), kolor z wierzchołków,
## warstwy i mech robi art/materials/flora_rock.gdshader, kryształy flora_crystal.gdshader.

const KINDS: Array = [&"boulder", &"spire", &"crystal_cluster"]
const VERSION := 1
const ROCK_SHADER := preload("res://art/materials/flora_rock.gdshader")
const CRYSTAL_SHADER := preload("res://art/materials/flora_crystal.gdshader")
## Palety: [skała, kryształy].
const PALETTES := [
	[Color(0.42, 0.38, 0.52), Color(0.3, 0.9, 1.0)],
	[Color(0.34, 0.4, 0.42), Color(0.72, 0.5, 1.0)],
	[Color(0.52, 0.38, 0.34), Color(1.0, 0.62, 0.3)],
	[Color(0.3, 0.3, 0.4), Color(0.5, 1.0, 0.62)],
	[Color(0.48, 0.44, 0.4), Color(1.0, 0.45, 0.7)],
]
## Podział dwudziestościanu na poziom szczegółów.
const LOD_SUBDIV := [3, 2, 1]

static var _mats := {}
static var _night := 0.0
static var _ico := {}

var _rng := RandomNumberGenerator.new()
var _pieces: Array[Dictionary] = []
var _crystals: Array[Dictionary] = []
var _palette: Array


class Buf:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()


static func has_kind(kind: StringName) -> bool:
	return KINDS.has(kind)


static func generate(kind: StringName, seed: int) -> GenMeshes:
	var g := RockGen.new()
	g._rng.seed = seed
	g._palette = PALETTES[g._rng.randi() % PALETTES.size()]
	match kind:
		&"boulder":
			g._boulder()
		&"spire":
			g._spire()
		_:
			g._cluster()
	var m := GenMeshes.new()
	for lod in 3:
		var suffix: String = ["", "_mid", "_far"][lod]
		var rock := g._rock_mesh(lod)
		if rock:
			m.meshes["Rock" + suffix] = rock
		var cr := g._crystal_mesh(lod)
		if cr:
			m.meshes["Crystals" + suffix] = cr
	m.materials = {"Rock": "rock/all/stone", "Crystals": "rock/all/crystal"}
	var reach := 0.3
	var top := 0.5
	for pc in g._pieces:
		var c: Vector3 = pc["c"]
		var r: Vector3 = pc["r"]
		reach = maxf(reach, Vector2(c.x, c.z).length() * 0.3 + maxf(r.x, r.z))
		top = maxf(top, c.y + r.y)
	m.collider = Vector2(reach * 0.8, top)
	m.size = Vector3(reach * 2.0, top, reach * 2.0)
	return m


static func material(key: String) -> Material:
	if _mats.is_empty():
		var rock := ShaderMaterial.new()
		rock.shader = ROCK_SHADER
		var cr := ShaderMaterial.new()
		cr.shader = CRYSTAL_SHADER
		_mats = {"stone": rock, "crystal": cr}
		set_night(_night)
	return _mats.get(key.get_slice("/", 2))


static func set_night(value: float) -> void:
	_night = value
	for m: ShaderMaterial in _mats.values():
		m.set_shader_parameter("night", value)


# ---------------------------------------------------------------- kształty

func _boulder() -> void:
	var R := _rng.randf_range(0.8, 1.9)
	var col: Color = _palette[0]
	_piece(Vector3(0, R * 0.25, 0), Vector3(R * _rng.randf_range(0.9, 1.25), R * _rng.randf_range(0.75, 1.1), R * _rng.randf_range(0.85, 1.15)), col, 0.35)
	for i in _rng.randi_range(0, 3):
		var a := _rng.randf() * TAU
		var d := R * _rng.randf_range(1.0, 1.5)
		var r := R * _rng.randf_range(0.25, 0.5)
		_piece(Vector3(cos(a) * d, 0, sin(a) * d), Vector3(r, r * 0.7, r * _rng.randf_range(0.8, 1.2)), col.darkened(0.08), 0.3)
	if _rng.randf() < 0.75:
		var main: Dictionary = _pieces[0]
		_crystals_on(main["c"], main["r"], _rng.randi_range(3, 7), R * 0.55)


func _spire() -> void:
	var col: Color = _palette[0]
	var H := _rng.randf_range(3.0, 6.0)
	var n := _rng.randi_range(3, 6)
	var base_r := _rng.randf_range(0.8, 1.3)
	var y := 0.0
	var off := Vector3.ZERO
	for i in n:
		var t := float(i) / maxf(n - 1, 1)
		var r := base_r * lerpf(1.0, 0.5, t) * _rng.randf_range(0.85, 1.1)
		var hh := H / n * _rng.randf_range(0.8, 1.15)
		off += Vector3(_rng.randf_range(-0.18, 0.18), 0, _rng.randf_range(-0.18, 0.18)) * r
		var c2 := col.lightened(0.06) if i % 2 == 0 else col.darkened(0.06)
		_piece(off + Vector3(0, y + hh * 0.5, 0), Vector3(r, hh * 0.62, r * _rng.randf_range(0.85, 1.1)), c2, 0.35 if i == 0 else 0.0)
		y += hh * 0.82
	# szeroka, płaska czapa na szczycie (grzyb skalny)
	_piece(off + Vector3(0, y + 0.2 * base_r, 0), Vector3(base_r * _rng.randf_range(0.9, 1.4), 0.32 * base_r, base_r * _rng.randf_range(0.9, 1.3)), col.lightened(0.04), 0.0)
	for k in _rng.randi_range(1, 3):
		var a := _rng.randf() * TAU
		var at := Vector3(cos(a), 0, sin(a)) * base_r * _rng.randf_range(0.9, 1.3)
		_crystals_on(at, Vector3(0.3, 0.2, 0.3), _rng.randi_range(3, 6), 0.6)


func _cluster() -> void:
	var R := _rng.randf_range(0.5, 0.9)
	_piece(Vector3.ZERO, Vector3(R * 1.2, R * 0.6, R), _palette[0], 0.3)
	var n := _rng.randi_range(7, 14)
	for i in n:
		var d := Vector3(_rng.randf_range(-0.75, 0.75), _rng.randf_range(0.45, 1.0), _rng.randf_range(-0.75, 0.75)).normalized()
		var length := _rng.randf_range(0.6, 2.0) * (1.35 if i < 3 else 1.0)
		_crystals.append({"p": d * R * 0.45 + Vector3(0, R * 0.15, 0), "dir": d, "len": length, "rad": length * _rng.randf_range(0.11, 0.17), "col": _crystal_color(), "roll": _rng.randf() * TAU})


func _piece(c: Vector3, r: Vector3, col: Color, flat: float) -> void:
	var v := _rng.randf_range(0.9, 1.08)
	_pieces.append({"c": c, "r": r, "seed": _rng.randi(), "col": Color(col.r * v, col.g * v, col.b * v), "flat": flat,
		"amp": _rng.randf_range(0.1, 0.2), "yaw": _rng.randf() * TAU})


## Kępa kryształów wyrastająca z górnej części bryły (środek `c`, promienie `r`).
func _crystals_on(c: Vector3, r: Vector3, n: int, scale: float) -> void:
	var d0 := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.4, 1.0), _rng.randf_range(-1, 1)).normalized()
	var base := c + Vector3(d0.x * r.x, d0.y * r.y, d0.z * r.z) * 0.8
	for i in n:
		var d := (d0 + Vector3(_rng.randf_range(-0.6, 0.6), _rng.randf_range(0.0, 0.5), _rng.randf_range(-0.6, 0.6))).normalized()
		var length := scale * _rng.randf_range(0.5, 1.25)
		var p := base + Vector3(_rng.randf_range(-0.15, 0.15), 0, _rng.randf_range(-0.15, 0.15)) * scale
		_crystals.append({"p": p, "dir": d, "len": length, "rad": length * _rng.randf_range(0.12, 0.19), "col": _crystal_color(), "roll": _rng.randf() * TAU})


func _crystal_color() -> Color:
	var c: Color = _palette[1]
	var v := _rng.randf_range(0.8, 1.15)
	return Color(c.r * v, c.g * v, c.b * v)


# ---------------------------------------------------------------- siatki

func _rock_mesh(lod: int) -> ArrayMesh:
	var b := Buf.new()
	var ico: Array = _ico_template(LOD_SUBDIV[lod])
	var dirs: PackedVector3Array = ico[0]
	var faces: PackedInt32Array = ico[1]
	for pc in _pieces:
		var noise := FastNoiseLite.new()
		noise.seed = pc["seed"]
		noise.frequency = 1.5
		noise.fractal_octaves = 3
		var start := b.verts.size()
		var r: Vector3 = pc["r"]
		var c: Vector3 = pc["c"]
		var amp: float = pc["amp"]
		var col: Color = pc["col"]
		for d in dirs:
			var k := 1.0 + noise.get_noise_3dv(d) * amp * 2.0
			k = lerpf(k, round(k * 5.0) / 5.0, 0.5)
			var v := Vector3(d.x * r.x, d.y * r.y, d.z * r.z) * k
			v = v.rotated(Vector3.UP, pc["yaw"])
			if float(pc["flat"]) > 0.0:
				v.y = maxf(v.y, -r.y * (1.0 - float(pc["flat"])))
			b.verts.append(c + v)
			var shade := 0.7 + 0.45 * clampf((k - 1.0 + amp) / (2.0 * amp), 0.0, 1.0)
			b.colors.append(Color(col.r * shade, col.g * shade, col.b * shade))
		var nrm := PackedVector3Array()
		nrm.resize(dirs.size())
		for f in range(0, faces.size(), 3):
			var ia := start + faces[f]
			var ib := start + faces[f + 1]
			var ic := start + faces[f + 2]
			var fn := (b.verts[ib] - b.verts[ia]).cross(b.verts[ic] - b.verts[ia])
			if fn.dot((b.verts[ia] + b.verts[ib] + b.verts[ic]) / 3.0 - c) < 0.0:
				var t := ib
				ib = ic
				ic = t
				fn = -fn
			nrm[ia - start] += fn
			nrm[ib - start] += fn
			nrm[ic - start] += fn
			b.indices.append_array([ia, ic, ib])
		for n in nrm:
			b.normals.append(n.normalized())
	return _mesh(b)


func _crystal_mesh(lod: int) -> ArrayMesh:
	var b := Buf.new()
	for cr in _crystals:
		if lod == 2 and float(cr["len"]) < 0.55:
			continue
		var sides := 6 if lod < 2 else 4
		var axis: Vector3 = cr["dir"]
		var side := axis.cross(Vector3.UP)
		if side.length() < 0.05:
			side = axis.cross(Vector3.RIGHT)
		side = side.normalized().rotated(axis, cr["roll"])
		var side2 := axis.cross(side)
		var p: Vector3 = cr["p"]
		var length: float = cr["len"]
		var rad: float = cr["rad"]
		var body := length * 0.72
		var tip := p + axis * length
		var mid := p + axis * body * 0.5
		var col: Color = cr["col"]
		for i in sides:
			var a0 := TAU * i / sides
			var a1 := TAU * (i + 1) / sides
			var o0 := (side * cos(a0) + side2 * sin(a0)) * rad
			var o1 := (side * cos(a1) + side2 * sin(a1)) * rad
			var b0 := p - axis * 0.1 + o0
			var b1 := p - axis * 0.1 + o1
			var t0 := p + axis * body + o0
			var t1 := p + axis * body + o1
			var shade := 0.85 + 0.3 * float(i % 2)
			var c2 := Color(col.r * shade, col.g * shade, col.b * shade)
			_tri(b, b0, t0, t1, c2, mid)
			_tri(b, b0, t1, b1, c2, mid)
			_tri(b, t0, tip, t1, c2.lightened(0.15), mid)
	return _mesh(b)


## Trójkąt z płaską normalną skierowaną od punktu `inside` (kolejność wierzchołków jak w Godocie).
func _tri(b: Buf, a: Vector3, c1: Vector3, c2: Vector3, col: Color, inside: Vector3) -> void:
	var fn := (c1 - a).cross(c2 - a)
	if fn.dot(a - inside) < 0.0:
		var t := c1
		c1 = c2
		c2 = t
		fn = -fn
	var n := fn.normalized()
	var i := b.verts.size()
	for v in [a, c1, c2]:
		b.verts.append(v)
		b.normals.append(n)
		b.colors.append(col)
	b.indices.append_array([i, i + 2, i + 1])


func _mesh(b: Buf) -> ArrayMesh:
	if b.verts.is_empty():
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = b.verts
	arr[Mesh.ARRAY_NORMAL] = b.normals
	arr[Mesh.ARRAY_COLOR] = b.colors
	arr[Mesh.ARRAY_INDEX] = b.indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Dwudziestościan podzielony `level` razy: [kierunki wierzchołków, trójkąty]. Liczony raz.
static func _ico_template(level: int) -> Array:
	if _ico.has(level):
		return _ico[level]
	var t := (1.0 + sqrt(5.0)) / 2.0
	var v: Array[Vector3] = [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	for i in v.size():
		v[i] = v[i].normalized()
	var f: Array[int] = [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
		3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	for l in level:
		var cache := {}
		var nf: Array[int] = []
		for i in range(0, f.size(), 3):
			var a := f[i]
			var b := f[i + 1]
			var c := f[i + 2]
			var ab := _mid(v, cache, a, b)
			var bc := _mid(v, cache, b, c)
			var ca := _mid(v, cache, c, a)
			nf.append_array([a, ab, ca, b, bc, ab, c, ca, bc, ab, bc, ca])
		f = nf
	_ico[level] = [PackedVector3Array(v), PackedInt32Array(f)]
	return _ico[level]


static func _mid(v: Array[Vector3], cache: Dictionary, a: int, b: int) -> int:
	var key := mini(a, b) * 100000 + maxi(a, b)
	if cache.has(key):
		return cache[key]
	v.append(((v[a] + v[b]) * 0.5).normalized())
	cache[key] = v.size() - 1
	return v.size() - 1
