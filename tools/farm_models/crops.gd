extends RefCounted
## Uprawy farmy w nowym stylu (krok 6). W grze są gatunki z CropLook.IDS, pozostałe to szkic.
## Każdy etap to jedna siatka z jednym materiałem; u dojrzałych osobno to, co rusza kod: Head (korona Snappera) i Cap (kapelusz).
## make(id, etap 0..2, olbrzymia) zwraca węzeł "Stage".

const Kit := preload("res://art/source/look_frames/godot_src/kit.gd")
const SHADER := preload("res://art/materials/farm_crop.gdshader")
const SOIL := preload("res://art/materials/farm_crop_soil.gdshader")

const TEAL := Color("1f9a92")
const MINT := Color("37c08c")
const VIOLET := Color("a266ff")
const NIGHT := Color("5c36dc")
const PINK := Color("ff86bd")
const LILAC := Color("b18cf2")
const CYAN := Color("4fdcff")
const BERRY := Color("c8326c")
const CREAM := Color("f0d9b4")
const YELLOW := Color("ffc93c")
const CORAL := Color("f4683f")
const NAVY := Color("2b3aa0")
const PLUM := Color("9a3a96")
const MOON := Color("fff3c4")
const HOT := Color("f0439a")
const HONEY := Color("ff9a1f")

static var _mat: ShaderMaterial
static var _soil_mat: ShaderMaterial
static var _mote_mat: ShaderMaterial
static var _cache := {}

var _d := {}
var _big := 1.0  # mutacja Giant: o ile większy sam owoc


static func make(id: StringName, stage: int, giant := false) -> Node3D:
	var key := "%s%d%s" % [id, stage, "g" if giant else ""]
	if not _cache.has(key):
		var builder = new()
		builder._big = 1.5 if giant else 1.0
		_cache[key] = builder.call("_" + String(id), stage)
	var root := Node3D.new()
	root.name = "Stage"
	for part: Array in _cache[key]:
		var mi := MeshInstance3D.new()
		mi.name = part[0]
		mi.mesh = part[1]
		mi.position = part[2]
		if part[0] != "Body":
			mi.scale = Vector3.ONE * (1.45 if giant else 1.0)
		root.add_child(mi)
	return root


## Drobinki światła dla mutacji Glowing.
static func motes(color: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		st.set_uv(Vector2(i / 8.0, 0.32 + 0.16 * (i % 3)))
		var r := 0.026 + 0.012 * (i % 2)
		for x: float in [-r, r]:
			for y: float in [-r, r]:
				for z: float in [-r, r]:
					for q: Vector3 in [Vector3(x, 0, 0), Vector3(0, y, 0), Vector3(0, 0, z)]:
						st.add_vertex(q)
	if _mote_mat == null:
		_mote_mat = ShaderMaterial.new()
		_mote_mat.shader = preload("res://art/materials/farm_mote.gdshader")
	st.set_material(_mote_mat)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.custom_aabb = AABB(Vector3(-0.7, 0, -0.7), Vector3(1.4, 1.7, 1.4))
	mi.set_instance_shader_parameter("tint", color)
	return mi


static func triangles(id: StringName, stage: int) -> int:
	make(id, stage).free()
	return _cache["%s%d" % [id, stage]].reduce(func(sum: int, p: Array) -> int: return sum + (p[1] as ArrayMesh).surface_get_array_index_len(0) / 3, 0)


## Niski kopczyk zamiast płaskiego krążka.
static func soil() -> MeshInstance3D:
	if _soil_mat == null:
		_soil_mat = ShaderMaterial.new()
		_soil_mat.shader = SOIL
	var mi := MeshInstance3D.new()
	mi.mesh = Kit.lathe([Vector2(0.47, -0.02), Vector2(0.4, 0.035), Vector2(0.2, 0.075), Vector2(0.001, 0.085)], 18)
	(mi.mesh as ArrayMesh).surface_set_material(0, _soil_mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# --- Gatunki ------------------------------------------------------------------

## Grube haki, a na każdym jedna wielka jagoda z pierścieniem jak mała planeta.
func _voidberry(stage: int) -> Array:
	_leaves([3, 4, 5][stage], [0.2, 0.36, 0.46][stage], [0.16, 0.3, 0.4][stage], 0.72, TEAL, 0.3)
	var hooks: Array = [[[0.0, 0.34, 0.05]], [[0.4, 0.66, 0.085], [3.3, 0.5, 0.07]], [[0.5, 1.12, 0.2], [2.7, 0.86, 0.155], [4.6, 0.7, 0.135]]][stage]
	for h: Array in hooks:
		var yaw := Basis(Vector3.UP, h[0])
		var s: float = h[1]
		var out: float = [0.13, 0.2, 0.33][stage]
		var fat: float = [0.035, 0.05, 0.062][stage]
		var pts := [Vector3(0.02, 0, 0), Vector3(out * 0.2, s * 0.45, 0), Vector3(out * 0.45, s * 0.85, 0), Vector3(out * 0.85, s, 0), Vector3(out * 1.15, s * 0.9, 0)]
		if float(h[2]) == 0.0:
			# Bez owocu: czubek zwija się w ślimak.
			pts.append_array([Vector3(out * 1.0, s * 0.78, 0), Vector3(out * 0.75, s * 0.84, 0)])
		_add(Kit.tube(pts, fat, fat * 0.62, 9, 3), func(p: Vector3) -> Color: return TEAL.lerp(MINT, clampf(p.y, 0.0, 1.0)), Transform3D(yaw))
		if float(h[2]) > 0.0:
			var r: float = h[2] * _big
			var at: Vector3 = yaw * Vector3(out * 1.17, s * 0.9 - r * 1.05, 0)
			_add(_ball(r, 14, 8), func(p: Vector3) -> Color: return NIGHT.lerp(VIOLET.lightened(0.18), smoothstep(-0.9, 0.35, p.y / r)), Transform3D(Basis(), at), {"glow": 0.35})
			_add(Kit.lathe([Vector2(0.001, r * 1.25), Vector2(r * 0.42, r * 0.98), Vector2(r * 0.62, r * 0.72)], 9), MINT, Transform3D(Basis(), at))
			if stage == 2:
				_add(Kit.lathe([Vector2(r * 1.15, -r * 0.1), Vector2(r * 1.8, 0), Vector2(r * 1.15, r * 0.1)], 20), PINK, Transform3D(yaw * Basis(Vector3(1, 0, 0.5).normalized(), 0.42), at), {"glow": 0.55})
	return _done()


## Gruba łodyga, sześć szerokich płatków i jeden wielki kryształ.
func _crystal_bloom(stage: int) -> Array:
	_leaves([3, 4, 4][stage], [0.18, 0.36, 0.46][stage], [0.16, 0.32, 0.42][stage], 0.7, TEAL, 0.0)
	var top: float = [0.16, 0.56, 0.86][stage]
	var fat: float = [0.045, 0.06, 0.08][stage]
	_add(Kit.tube([Vector3.ZERO, Vector3(0.05, top * 0.4, 0.02), Vector3(-0.03, top * 0.75, 0), Vector3(0, top, 0)], fat, fat * 0.8, 10, 2), func(p: Vector3) -> Color: return TEAL.lerp(VIOLET, smoothstep(0.3, 1.0, p.y / top)))
	if stage == 0:
		_crystal(Transform3D(Basis(), Vector3(0, top - 0.02, 0)), 0.055, 0.2)
	elif stage == 1:
		# Zamknięty pąk: płatki przytulone do kryształu.
		for i in 5:
			_add(_petal(0.36, 0.3, 0.1), LILAC if i % 2 else VIOLET.lightened(0.15), Transform3D(Basis(Vector3.UP, i * TAU / 5.0), Vector3(0, top - 0.03, 0)))
		_crystal(Transform3D(Basis(), Vector3(0, top + 0.02, 0)), 0.07, 0.36)
	else:
		for i in 6:
			_add(_petal(0.5, 0.52, 0.85), LILAC if i % 2 else VIOLET.lightened(0.1), Transform3D(Basis(Vector3.UP, i * TAU / 6.0), Vector3(0, top - 0.02, 0)))
		_crystal(Transform3D(Basis(), Vector3(0, top - 0.02, 0)), 0.14 * _big, 0.62 * _big)
		_crystal(Transform3D(Basis(Vector3.BACK, -0.55), Vector3(0.09, top, 0.03)), 0.08 * _big, 0.34 * _big)
		_crystal(Transform3D(Basis(Vector3(0.6, 0, 0.8), 0.6), Vector3(-0.08, top, 0.05)), 0.08 * _big, 0.3 * _big)
	return _done()


## Gruby hak z koroną sześciu pazurów nad żółtą przynętą. Koronę wychyla kod, pazury rozchyla shader.
func _snapper(stage: int) -> Array:
	_leaves([3, 5, 5][stage], [0.17, 0.3, 0.38][stage], [0.14, 0.26, 0.34][stage], 0.8, BERRY.darkened(0.15), 0.2)
	var s: float = [0.3, 0.68, 1.0][stage]
	_add(Kit.lathe([Vector2(0.17 * s + 0.03, -0.03), Vector2(0.21 * s + 0.03, 0.08 * s), Vector2(0.13 * s + 0.02, 0.22 * s), Vector2(0.05 * s, 0.28 * s)], 14), BERRY)
	var head := Vector3(0.2, 1.17, 0) * s
	_add(Kit.tube([Vector3(-0.05, 0.1, 0) * s, Vector3(-0.17, 0.6, 0) * s, Vector3(-0.15, 1.1, 0) * s, Vector3(0.02, 1.34, 0) * s, Vector3(0.18, 1.29, 0) * s, head], 0.075 * s + 0.01, 0.055 * s + 0.008, 10, 3),
		func(p: Vector3) -> Color: return BERRY.darkened(0.25).lerp(BERRY.lightened(0.08), clampf(p.y / s, 0.0, 1.0)))
	if stage == 0:
		_add(_ball(0.055, 10, 6), CREAM, Transform3D(Basis(), head))
		return _done()
	var parts := _done() if stage == 2 else []
	var at := Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO if stage == 2 else head)
	_add(Kit.lathe([Vector2(0.13, -0.05), Vector2(0.14, 0.02), Vector2(0.08, 0.09), Vector2(0.001, 0.11)], 14), BERRY.darkened(0.1), at)
	for i in 6:
		var a := i * TAU / 6.0
		var pts := [Vector3(0.09, -0.02, 0), Vector3(0.22, -0.13, 0), Vector3(0.235, -0.33, 0), Vector3(0.07, -0.52, 0)]
		_add(Kit.tube(pts, 0.072, 0.03, 8, 3), func(p: Vector3) -> Color: return CREAM.lerp(PINK, smoothstep(-0.3, -0.52, p.y)), at * Transform3D(Basis(Vector3.UP, -a)), {"claw": a} if stage == 2 else {})
	if stage == 2:
		_add(Kit.tube([Vector3.ZERO, Vector3(0, -0.1, 0), Vector3(0, -0.2, 0)], 0.025, 0.02, 6, 1), BERRY)
		_add(_ball(0.115, 12, 7), YELLOW, Transform3D(Basis(), Vector3(0, -0.28, 0)), {"glow": 0.8})
	else:
		return _done()
	parts.append(["Head", _mesh(), head])
	return parts


## Baryłkowaty trzon, a na nim kapelusz z płatów, które rozchylają się nad żarem, gdy farmer podchodzi.
func _boomshroom(stage: int) -> Array:
	var s: float = [0.3, 0.62, 1.0][stage]
	_add(Kit.lathe(_soft([Vector2(0.17, -0.05), Vector2(0.24, 0.1), Vector2(0.2, 0.32), Vector2(0.13, 0.56)]).map(func(q: Vector2) -> Vector2: return q * s), 16),
		func(p: Vector3) -> Color: return LILAC.darkened(0.25).lerp(CREAM, smoothstep(0.05, 0.4, p.y / s)))
	if stage > 0:
		_add(Kit.lathe([Vector2(0.15 * s, 0.42 * s), Vector2(0.29 * s, 0.34 * s), Vector2(0.17 * s, 0.38 * s)], 16), TEAL)
	if stage == 2:
		for q: Array in [[Vector3(0.36, 0, 0.14), 0.42], [Vector3(-0.3, 0, 0.24), 0.32]]:
			var small := Transform3D(Basis.from_scale(Vector3.ONE * float(q[1])), q[0])
			_add(Kit.lathe([Vector2(0.14, -0.05), Vector2(0.17, 0.1), Vector2(0.1, 0.3)], 9), CREAM.darkened(0.1), small)
			_add(_lobes([Vector2(0.1, 0.24), Vector2(0.3, 0.26), Vector2(0.28, 0.42), Vector2(0.001, 0.56)], 10, 5), CORAL, small)
	var closed := stage < 2
	var parts := [] if closed else _done()
	var at := Transform3D(Basis(), Vector3(0, 0.52 * s, 0) if closed else Vector3.ZERO)
	var profile := [Vector2(0.1, 0.03), Vector2(0.36, -0.03), Vector2(0.52, 0.06), Vector2(0.53, 0.2), Vector2(0.4, 0.37), Vector2(0.2, 0.46), Vector2(0.001, 0.48)]
	if closed:
		profile = [Vector2(0.1, 0.0), Vector2(0.3, -0.08), Vector2(0.37, 0.06), Vector2(0.34, 0.24), Vector2(0.22, 0.4), Vector2(0.001, 0.5)]
	profile = profile.map(func(q: Vector2) -> Vector2: return q * s)
	if not closed:
		_plates(profile)
		parts.append(["Cap", _mesh(), Vector3(0, 0.52, 0)])
		return parts
	_add(_lobes(profile, 24, 8), func(p: Vector3) -> Color:
		var lobe := absf(cos(atan2(p.z, p.x) * 4.0))
		return BERRY.darkened(0.1).lerp(CORAL.lerp(YELLOW, 0.35 * smoothstep(0.25, 0.48, p.y / s)), smoothstep(0.1, 0.55, lobe)), at)
	return _done()


## Kapelusz z sześciu osobnych, grubych płatów nad żarzącym się rdzeniem; shader je rozchyla.
func _plates(profile: Array) -> void:
	_add(Kit.lathe(_soft([Vector2(0.12, 0.0), Vector2(0.4, 0.02), Vector2(0.43, 0.14), Vector2(0.32, 0.31), Vector2(0.001, 0.4)]), 18), Color("7a1420"), Transform3D(), {"heat": func(_p: Vector3) -> float: return 1.0})
	var line := _soft(profile.slice(1))
	var steps := 6
	for k in 6:
		var mid := k * TAU / 6.0 + 0.3
		var v := PackedVector3Array()
		var ix := PackedInt32Array()
		var wide := steps + 3
		for j in line.size():
			var q: Vector2 = line[j]
			for i in range(-1, steps + 2):
				var u := clampf(i / float(steps), 0.0, 1.0)
				var a := mid + (u - 0.5) * TAU / 6.0 * 0.82
				var puff := 0.92 + 0.14 * sin(u * PI)
				if i < 0 or i > steps:
					puff *= 0.8  # bok płata schodzi w głąb: widać jego grubość
				v.append(Vector3(cos(a) * q.x * puff, q.y * lerpf(1.0, puff, 0.6), sin(a) * q.x * puff))
		for j in line.size() - 1:
			for i in wide - 1:
				var p := j * wide + i
				ix.append_array([p, p + 1, p + wide, p + 1, p + wide + 1, p + wide])
		_add(Kit.fin(v, ix), func(p: Vector3) -> Color:
			var side := absf(wrapf(atan2(p.z, p.x) - mid, -PI, PI)) / (TAU / 12.0 * 0.86)
			return CORAL.lerp(YELLOW, 0.4 * smoothstep(0.25, 0.48, p.y)).lerp(BERRY, smoothstep(0.7, 1.0, side) * 0.9), Transform3D(), {"plate": mid, "glow": 0.2})


## Perłowy pęcherz mgły w granatowym koszyku z trzech szerokich liści, wokół krążą krople. Kiełek to twarda łupina.
func _mistbloom(stage: int) -> Array:
	var pearl := func(p: Vector3) -> Color: return Color("8fa2ff").lerp(Color("f6f1ff"), smoothstep(-0.25, 0.2, p.y))
	if stage == 0:
		_add(_lobes([Vector2(0.001, -0.03), Vector2(0.13, 0.02), Vector2(0.15, 0.12), Vector2(0.08, 0.22), Vector2(0.001, 0.26)], 20, 5), Color("6d74a8"))
		_add(Kit.lathe([Vector2(0.135, 0.1), Vector2(0.17, 0.125), Vector2(0.135, 0.15)], 20), Color("d9e4ff"), Transform3D(Basis(Vector3(1, 0, 0.3).normalized(), 0.5), Vector3(0, 0.0, 0)), {"glow": 0.5})
		return _done()
	var top: float = [0.0, 0.42, 0.74][stage]
	var r: float = [0.0, 0.15, 0.27][stage] * _big
	_leaves([0, 4, 5][stage], [0.0, 0.34, 0.44][stage], [0.0, 0.26, 0.36][stage], 0.75, NAVY, 0.2)
	_add(Kit.tube([Vector3.ZERO, Vector3(-0.05, top * 0.5, 0), Vector3(0, top, 0)], 0.07 * (0.5 + stage * 0.25), 0.05 * (0.5 + stage * 0.25), 10, 3), func(p: Vector3) -> Color: return NAVY.lerp(Color("5a7be8"), clampf(p.y / top, 0.0, 1.0)))
	var bulb := Kit.lathe(_soft([Vector2(0.001, -1.0), Vector2(0.62, -0.78), Vector2(1.0, -0.05), Vector2(0.72, 0.68), Vector2(0.2, 1.12), Vector2(0.001, 1.3)].map(func(q: Vector2) -> Vector2: return q * r)), 18)
	var at := Vector3(0, top + r * 0.92, 0)
	_add(bulb, pearl, Transform3D(Basis(), at), {"glow": 0.55 if stage == 2 else 0.15})
	for i in 3:
		var hug := [Vector3(r * 0.25, -r * 1.02, 0), Vector3(r * 0.95, -r * 0.72, 0), Vector3(r * 1.16, 0.0, 0), Vector3(r * 0.95, r * 0.62, 0)]
		_add(Kit.tube(hug, r * 0.17, r * 0.07, 7, 3), NAVY.lightened(0.12), Transform3D(Basis(Vector3.UP, i * TAU / 3.0), at))
	if stage < 2:
		return _done()
	var parts := _done()
	for i in 4:
		var a := i * TAU / 4.0
		_add(_ball(0.05 + 0.02 * (i % 2), 8, 5), Color("dfe9ff"), Transform3D(Basis(), Vector3(cos(a) * 0.46, 0.12 * sin(a * 2.0 + 0.6), sin(a) * 0.46)), {"glow": 0.8})
	parts.append(["Orbs", _mesh(), at])
	return parts


## Wielki, skręcony półksiężyc z perłą, na pękatej nodze z trzema stopami. Skręt sprawia, że łuk widać z każdej strony.
func _moonpetal(stage: int) -> Array:
	var s: float = [0.36, 0.66, 1.0][stage]
	for i in 3:
		var foot := [Vector3(0.05, 0.2, 0) * s, Vector3(0.2, 0.12, 0) * s, Vector3(0.33, -0.02, 0) * s]
		_add(Kit.tube(foot, 0.11 * s, 0.07 * s, 8, 3), PLUM.darkened(0.2), Transform3D(Basis(Vector3.UP, 0.4 + i * TAU / 3.0)))
	_add(Kit.lathe(_soft([Vector2(0.12, 0.02), Vector2(0.17, 0.16), Vector2(0.12, 0.36), Vector2(0.075, 0.5), Vector2(0.001, 0.55)].map(func(q: Vector2) -> Vector2: return q * s)), 14), func(p: Vector3) -> Color: return PLUM.darkened(0.15).lerp(PLUM.lightened(0.25), clampf(p.y / (0.5 * s), 0.0, 1.0)))
	if stage == 0:
		_add(_ball(0.07, 10, 6), MOON, Transform3D(Basis(), Vector3(0, 0.23, 0)), {"glow": 0.4})
		return _done()
	var r: float = [0.0, 0.17, 0.36][stage] * _big
	var open := 1.5 if stage == 1 else 2.0
	var moon := Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, -0.16), Vector3(0, 0.5 * s + r * 1.05, 0))
	_add(_crescent(r, r * 0.38, -PI * 0.5 - open, -PI * 0.5 + open, 1.7), func(p: Vector3) -> Color: return Color("ffd35e").lerp(MOON, smoothstep(-r, r * 0.2, p.y)), moon, {"glow": 0.6 if stage == 2 else 0.2})
	_add(_ball(r * 0.33, 12, 7), Color("c9a6ff"), moon * Transform3D(Basis(), Vector3(0, r * 0.02, 0)), {"glow": 0.8 if stage == 2 else 0.3})
	return _done()


## Trzy grube łodygi, na każdej różowa kula z tępymi kolcami w pyłku.
func _glade_bloom(stage: int) -> Array:
	var s: float = [0.34, 0.68, 1.0][stage]
	_leaves([3, 4, 5][stage], 0.46 * s, 0.44 * s, 0.85, Color("2f9e8f"), 0.5)
	for h: Array in [[[0.0, 0.62, 0.0]], [[0.3, 0.98, 0.13], [2.9, 0.7, 0.1]], [[0.4, 1.0, 0.18], [2.5, 0.74, 0.15], [4.5, 0.56, 0.13]]][stage]:
		var yaw := Basis(Vector3.UP, h[0])
		var tall: float = h[1] * s
		var out := 0.26 * s
		_add(Kit.tube([Vector3(0.02, 0, 0), Vector3(out * 0.25, tall * 0.5, 0), Vector3(out, tall, 0)], 0.06 * s + 0.01, 0.042 * s + 0.008, 9, 3), func(p: Vector3) -> Color: return Color("1d7f86").lerp(MINT, clampf(p.y / tall, 0.0, 1.0)), Transform3D(yaw))
		var at := yaw * Vector3(out, tall, 0)
		if stage == 0:
			_add(_ball(0.06, 10, 6), HOT, Transform3D(Basis(), at))
			continue
		var r: float = h[2] * _big
		_add(_ball(r, 12, 7), HOT.darkened(0.12), Transform3D(Basis(), at), {"glow": 0.15})
		var spikes := 14 if stage == 2 else 9
		for i in spikes:
			var y := 1.0 - 2.0 * (i + 0.5) / spikes
			var a := i * 2.39996
			var dir := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			var long := r * (0.75 if stage == 2 else 0.35)
			var up := Basis(Quaternion(Vector3.UP, dir)) if absf(dir.y) < 0.999 else Basis()
			_add(Kit.lathe([Vector2(r * 0.24, 0), Vector2(r * 0.17, long * 0.7), Vector2(r * 0.2, long * 0.9), Vector2(0.001, long * 1.12)], 6),
				func(p: Vector3) -> Color: return HOT.lerp(YELLOW if stage == 2 else HOT.lightened(0.2), smoothstep(0.35, 0.8, p.y / long)), Transform3D(up, at + dir * r * 0.86), {"glow": 0.4 if stage == 2 else 0.0})
	return _done()


## Zwarta kępa pięciu kielichów różnej wysokości, w środku każdego żar. Kształt inny niż Boomshroom.
func _cluster_shroom(stage: int) -> Array:
	var s: float = [0.36, 0.68, 1.0][stage]
	var cups: Array = [[[0.0, 0.0, 0.62, 0.3]], [[-0.08, 0.02, 0.86, 0.26], [0.2, 0.1, 0.55, 0.2], [0.02, -0.22, 0.6, 0.2]],
		[[-0.06, -0.04, 1.08, 0.27], [0.24, 0.02, 0.76, 0.23], [-0.24, 0.16, 0.62, 0.2], [0.08, 0.27, 0.42, 0.18], [-0.12, -0.28, 0.68, 0.2]]][stage]
	_add(Kit.lathe([Vector2(0.3 * s, -0.04), Vector2(0.34 * s, 0.05 * s), Vector2(0.22 * s, 0.16 * s), Vector2(0.001, 0.2 * s)], 14), NAVY)
	for q: Array in cups:
		var tall: float = q[2] * s
		var r: float = q[3] * s * (1.35 if _big > 1.0 else 1.0)
		var lean := Transform3D(Basis(), Vector3(float(q[0]) * 0.55, 0.02, float(q[1]) * 0.55) * s)
		if stage > 0:
			lean.basis = Basis(Vector3(q[1], 0, -float(q[0])).normalized(), Vector2(q[0], q[1]).length() * 0.8)
		var rim := r * (1.0 if stage == 2 else 0.74)
		var turn := float(q[0]) * 9.0 + float(q[1]) * 5.0
		# Pękaty kielich z grubym, wywiniętym brzegiem.
		_add(_wavy(Kit.lathe(_soft([Vector2(r * 0.46, -0.04), Vector2(r * 0.42, tall * 0.25), Vector2(r * 0.7, tall * 0.55), Vector2(rim * 0.72, tall * 0.8), Vector2(rim * 1.08, tall * 0.9)]), 16), tall, turn),
			func(p: Vector3) -> Color: return NAVY.lerp(Color("4c7dff"), smoothstep(0.1, 0.8, p.y / tall)), lean)
		_add(_wavy(Kit.lathe(_soft([Vector2(rim * 1.08, tall * 0.9), Vector2(rim * 1.2, tall * 0.96), Vector2(rim * 1.02, tall * 1.03), Vector2(rim * 0.78, tall * 0.98)]), 16), tall, turn),
			Color("8fb0ff"), lean, {"glow": 0.4 if stage == 2 else 0.1})
		_add(_wavy(Kit.lathe([Vector2(rim * 0.78, tall * 0.98), Vector2(rim * 0.6, tall * 0.88), Vector2(rim * 0.4, tall * 0.76), Vector2(0.001, tall * 0.72)], 16), tall, turn),
			func(p: Vector3) -> Color: return YELLOW.lerp(CORAL, smoothstep(tall * 0.8, tall * 0.98, p.y)), lean, {"glow": 1.1 if stage == 2 else 0.2})
	return _done()


## Gruby, skręcony pień z trzema ramionami, na każdym pękaty dzban z karbami, a z niego zwisa kropla miodu.
func _honeybell(stage: int) -> Array:
	var s: float = [0.34, 0.66, 1.0][stage]
	_leaves([3, 4, 5][stage], 0.42 * s, 0.42 * s, 0.8, Color("2c8f6f"), 0.2)
	var trunk := [Vector3.ZERO, Vector3(0.1, 0.3, 0.04) * s, Vector3(-0.07, 0.62, -0.03) * s, Vector3(0.02, 0.92, 0) * s]
	if stage == 1:
		trunk = [Vector3.ZERO, Vector3(-0.16, 0.35, 0) * s, Vector3(-0.2, 0.7, 0) * s, Vector3(0.0, 1.02, 0) * s]
	_add(Kit.tube(trunk, 0.1 * s + 0.005, 0.07 * s, 10, 3), func(p: Vector3) -> Color: return Color("5b2f6e").lerp(Color("a04a78"), clampf(p.y / (0.9 * s), 0.0, 1.0)))
	if stage == 0:
		_add(_ball(0.065, 10, 6), HONEY, Transform3D(Basis(), Vector3(0.01, 0.32, 0)))
		return _done()
	for h: Array in [[], [[0.0, 1.12, 0.15, 0.42]], [[0.5, 1.2, 0.19, 0.36], [2.6, 0.98, 0.16, 0.34], [4.6, 0.8, 0.14, 0.33]]][stage]:
		var yaw := Basis(Vector3.UP, h[0])
		var top: float = h[1] * (1.0 if stage == 2 else 0.8)
		var out: float = h[3]
		var r: float = h[2] * (1.0 if _big == 1.0 else 1.4)
		_add(Kit.tube([Vector3(0, top * (0.74 if stage == 1 else 0.62), 0), Vector3(out * 0.35, top * 0.95, 0), Vector3(out * 0.85, top, 0), Vector3(out, top * 0.9, 0)], 0.06 * s, 0.04 * s, 8, 3), Color("a04a78"), Transform3D(yaw))
		var at := yaw * Vector3(out, top * 0.92, 0)
		# Karby jak na glinianym dzbanie: trzy grube pierścienie.
		var jar := [Vector2(0.001, 0.05), Vector2(0.5, 0.0), Vector2(0.78, -0.3), Vector2(0.72, -0.46), Vector2(0.98, -0.75), Vector2(0.92, -0.95), Vector2(1.16, -1.3), Vector2(1.22, -1.5), Vector2(0.95, -1.52)]
		_add(Kit.lathe(_soft(jar.map(func(q: Vector2) -> Vector2: return q * r)), 14), func(p: Vector3) -> Color: return HONEY.darkened(0.12).lerp(HONEY.lightened(0.12), smoothstep(-0.2, -1.4, p.y / r)), Transform3D(Basis(), at), {"glow": 0.3 if stage == 2 else 0.0})
		if stage == 2:
			var drop := [Vector2(0.3, -1.3), Vector2(0.26, -1.75), Vector2(0.62, -2.3), Vector2(0.56, -2.75), Vector2(0.001, -3.05)]
			_add(Kit.lathe(drop.map(func(q: Vector2) -> Vector2: return q * r), 10), Color("ffe27c"), Transform3D(Basis(), at), {"glow": 1.0})
	return _done()


## Niska: oszronione łuski trzymają wielką, popękaną bulwę, a w cienkich szczelinach widać żar.
func _heater_bloom(stage: int) -> Array:
	var s: float = [0.42, 0.7, 1.0][stage]
	var r := 0.3 * s * (1.35 if _big > 1.0 else 1.0)
	if stage > 0:
		_ember_bulb(r, 0.7 if stage == 2 else 0.35)
	for ring: int in [1, 2, 2][stage]:
		var count := 5 if ring else 6
		for i in count:
			var a: float = (i + ring * 0.5) * TAU / count
			var long: float = [0.5, 0.42][ring] * s
			var lean: float = [[0.1, 0.1], [0.3, 0.08], [0.95, 0.42]][stage][ring]
			var t := Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, lean), Basis(Vector3.UP, a) * Vector3(0, 0.0, [0.24, 0.27][ring] * s * (1.0 if stage else 0.2)))
			_add(_scale_leaf(long, long * 0.52), func(p: Vector3) -> Color: return Color("3f6fc4").lerp(Color("e6f4ff"), smoothstep(0.1, 0.85, p.y / long)), t)
	return _done()


## Popękana bulwa: ciemne, wypukłe płyty różnej wielkości, a w cienkich szczelinach między nimi żar.
func _ember_bulb(r: float, glow: float) -> void:
	var shape := func(d: Vector3, out: float) -> Vector3:
		var tip := pow(maxf(d.y, 0.0), 3.0) * 0.22  # lekko spiczasty czubek
		return Vector3(d.x * out, (d.y * 1.02 + tip) * out + 1.0, d.z * out) * r
	var core := _ball(1.0, 16, 9)
	var arr := core.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for k in v.size():
		v[k] = shape.call(v[k], 0.9)
	_add(Kit.fin(v, arr[Mesh.ARRAY_INDEX]), Color("ff7a1c"), Transform3D(), {"glow": glow})
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var seeds: Array[Vector3] = []
	for i in 13:
		var y := 0.97 - 1.55 * (i + 0.5) / 13.0
		var a := i * 2.39996 + rng.randf_range(-0.45, 0.45)
		y = clampf(y + rng.randf_range(-0.1, 0.1), -0.7, 0.97)
		seeds.append(Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)))
	var n := 14
	for c in seeds:
		var u := c.cross(Vector3.RIGHT if absf(c.x) < 0.8 else Vector3.UP).normalized()
		var w := c.cross(u)
		var pts := PackedVector3Array([shape.call(c, 1.07)])
		var ix := PackedInt32Array()
		for ring in 3:
			for k in n:
				var d := u * cos(k * TAU / n) + w * sin(k * TAU / n)
				var reach := 0.9
				for other in seeds:
					if other != c and d.dot(other) > 0.01:
						reach = minf(reach, atan2(1.0 - c.dot(other), d.dot(other)))
				reach -= 0.045 + 0.02 * sin(k * 2.7 + c.y * 9.0)  # szczelina: raz węższa, raz szersza
				var at: float = reach * [0.62, 0.97, 1.0][ring]
				pts.append(shape.call(c * cos(at) + d * sin(at), [1.06, 0.99, 0.86][ring]))
				var q := 1 + ring * n + k
				var q2 := 1 + ring * n + (k + 1) % n
				if ring == 0:
					ix.append_array([0, q2, q])
				else:
					ix.append_array([q - n, q2 - n, q, q2 - n, q2, q])
		var tone := Color("8c1630").lerp(Color("c22a34"), rng.randf())
		_add(Kit.fin(pts, ix), func(p: Vector3) -> Color: return tone.darkened(0.25).lerp(tone.lightened(0.1), smoothstep(0.4, 2.0, p.y / r)))


## Dłoń z grubych, zakręconych płomieni: strąki rosną do góry, a między segmentami prześwituje żar.
func _thermal_pepper(stage: int) -> Array:
	var s: float = [0.36, 0.66, 1.0][stage]
	_leaves([3, 4, 5][stage], 0.44 * s, 0.44 * s, 0.85, Color("2a7d86"), 0.0)
	_add(Kit.lathe(_soft([Vector2(0.2, -0.04), Vector2(0.22, 0.1), Vector2(0.12, 0.28), Vector2(0.001, 0.34)].map(func(q: Vector2) -> Vector2: return q * s)), 12), Color("23606e"))
	if stage == 0:
		_add(Kit.tube([Vector3(0, 0.08, 0), Vector3(0.03, 0.18, 0), Vector3(-0.02, 0.28, 0)], 0.05, 0.015, 8, 3), CORAL)
		return _done()
	for h: Array in [[], [[0.2, 0.5, 0.08], [2.3, 0.42, 0.07], [4.3, 0.36, 0.07]], [[0.2, 1.05, 0.125], [1.7, 0.76, 0.105], [3.3, 0.9, 0.115], [4.8, 0.62, 0.1]]][stage]:
		var tall: float = h[1]
		var fat: float = h[2] * (1.35 if _big > 1.0 else 1.0)
		var yaw := Basis(Vector3.UP, h[0])
		var line := Kit.smooth([Vector3(0.05, 0.16 * s, 0), Vector3(0.2, 0.3 * s + tall * 0.1, 0), Vector3(0.3, tall * 0.62, 0.02), Vector3(0.17, tall * 0.92, 0.05), Vector3(0.24, tall * 1.16, 0.08)], 3)
		_add(_segmented(line, fat), func(p: Vector3) -> Color: return Color("c22238").lerp(Color("ff9a2e"), smoothstep(0.35, 1.1, p.y / tall)), Transform3D(yaw), {"glow": 0.35 if stage == 2 else 0.05})
		if stage == 2:
			# Jasny rdzeń widać w przewężeniach.
			_add(Kit.tube(line, fat * 0.8, fat * 0.18, 6, 1), YELLOW, Transform3D(yaw), {"glow": 1.0})
	return _done()


## Wielka gwiazda śniegu z grubych, ściętych kryształów, leży jak talerz na lodowej łodydze: środek widać z każdej strony.
func _snowglass_lily(stage: int) -> Array:
	var s: float = [0.34, 0.64, 1.0][stage]
	var ice := Color("5fb6d8")
	for i in [3, 4, 5][stage]:
		var a: float = 0.3 + i * TAU / [3, 4, 5][stage]
		_shard(Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 1.15), Vector3(0, 0.05 * s, 0)), 0.1 * s, 0.4 * s, 0.45, Color("2f7fae"), Color("c9f1f4"), 0.0)
	_add(Kit.tube([Vector3.ZERO, Vector3(0.05, 0.28, 0) * s, Vector3(0, 0.6, 0) * s], 0.075 * s + 0.008, 0.055 * s + 0.006, 6, 2), func(p: Vector3) -> Color: return Color("2f7fae").lerp(ice, clampf(p.y / (0.6 * s), 0.0, 1.0)))
	var at := Vector3(0, 0.63 * s, 0)
	if stage < 2:
		# Zamknięta: płatki zebrane w grot.
		for i in [1, 4][stage]:
			_shard(Transform3D(Basis(Vector3.UP, i * TAU / 4.0) * Basis(Vector3.RIGHT, 0.2 * stage), at * 0.96), 0.12 * s + 0.01, 0.46 * s, 0.6, Color("e06aa8"), Color("ffe3f0"), 0.2)
		return _done()
	var face := Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, 0.26), at + Vector3(0, 0.1, 0))
	for i in 6:
		var arm := face * Transform3D(Basis(Vector3.UP, i * TAU / 6.0) * Basis(Vector3.RIGHT, 1.2), Vector3.ZERO)
		var long := 0.5 * (1.4 if _big > 1.0 else 1.0)
		# Ramiona wyrastają z pierścienia, osobno i z rozwidleniem jak u płatka śniegu.
		var root := arm * Transform3D(Basis(), Vector3(0, 0.13, 0))
		_shard(root, long * 0.2, long, 0.8, Color("8ccdf2"), Color("fff6fa"), 0.4)
		for side: float in [-1.0, 1.0]:
			_shard(root * Transform3D(Basis(Vector3.BACK, side * 0.95), Vector3(0, long * 0.42, 0)), long * 0.14, long * 0.44, 0.8, Color("ffb6d8"), Color("ffffff"), 0.4)
	_add(Kit.lathe([Vector2(0.14, -0.04), Vector2(0.22, -0.045), Vector2(0.24, 0.0), Vector2(0.22, 0.045), Vector2(0.14, 0.04), Vector2(0.14, -0.04)], 6), Color("3f86c9"), face, {"glow": 0.15})
	_add(_ball(0.18 * _big, 14, 8), Color("ff5fa8"), face * Transform3D(Basis(), Vector3(0, 0.06, 0)), {"glow": 0.9})
	return _done()


# --- Bryły ----------------------------------------------------------------------

func _leaves(count: int, length: float, width: float, droop: float, color: Color, turn: float) -> void:
	for i in count:
		var l: float = length * [1.0, 0.86, 0.94][i % 3]
		_add(Kit.leaf(l, width, droop, 0.18), func(p: Vector3) -> Color: return color.darkened(0.3).lerp(color.lightened(0.12), clampf(p.z / l * 1.3, 0.0, 1.0)), Transform3D(Basis(Vector3.UP, turn + i * TAU / count), Vector3(0, 0.05, 0)))


func _petal(length: float, width: float, droop: float) -> ArrayMesh:
	return Kit.leaf(length, width, droop, 0.22)


## Gruba, miękka łuska stojąca wzdłuż Y, wypukła na zewnątrz (+Z).
func _scale_leaf(h: float, w: float) -> ArrayMesh:
	var profile := _soft([Vector2(0.001, 0.0), Vector2(w * 0.42, h * 0.12), Vector2(w * 0.5, h * 0.45), Vector2(w * 0.3, h * 0.8), Vector2(0.001, h)])
	var mesh := Kit.lathe(profile, 8)
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for k in v.size():
		var u := v[k].y / h
		v[k] = Vector3(v[k].x, v[k].y, v[k].z * 0.38 + sin(u * PI) * h * 0.12)
	return Kit.fin(v, arr[Mesh.ARRAY_INDEX])


## Rura z grubych segmentów, zwężona ku końcowi.
func _segmented(line: Array, fat: float) -> ArrayMesh:
	var dense := Kit.smooth(line, 2)
	var tube := Kit.tube(dense, 1.0, 1.0, 8, 1)
	var arr := tube.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n := dense.size()
	for k in v.size():
		var j := mini(k / 9, n - 1) if k < n * 9 else (0 if k == n * 9 else n - 1)
		var u := j / float(n - 1)
		var wide := fat * (1.0 - 0.8 * u * u) * (0.72 + 0.36 * absf(sin(u * PI * 4.0 + 0.35)))
		v[k] = dense[j] + (v[k] - dense[j]) * wide
	return Kit.fin(v, arr[Mesh.ARRAY_INDEX])


## Ścięty kryształ wzdłuż Y; `flat` spłaszcza go w osi Z.
func _shard(t: Transform3D, r: float, h: float, flat: float, low: Color, high: Color, glow: float) -> void:
	var smooth := Kit.lathe([Vector2(r * 0.45, 0), Vector2(r, h * 0.45), Vector2(r * 0.8, h * 0.72), Vector2(0.001, h)], 6)
	var arr := smooth.surface_get_arrays(0)
	var v := PackedVector3Array()
	for i: int in arr[Mesh.ARRAY_INDEX]:
		v.append((arr[Mesh.ARRAY_VERTEX][i] as Vector3) * Vector3(1, 1, flat))
	_add(Kit.fin(v, PackedInt32Array(range(v.size()))), func(p: Vector3) -> Color: return low.lerp(high, smoothstep(0.05, 0.85, p.y / h)), t, {"glow": glow, "sharp": true})


func _crystal(t: Transform3D, r: float, h: float) -> void:
	var smooth := Kit.lathe([Vector2(r * 0.7, 0), Vector2(r, h * 0.3), Vector2(r * 0.9, h * 0.68), Vector2(0.001, h)], 6)
	# Osobne punkty dla każdej ścianki: ostre krawędzie bez błyszczącego materiału.
	var arr := smooth.surface_get_arrays(0)
	var v := PackedVector3Array()
	for i: int in arr[Mesh.ARRAY_INDEX]:
		v.append(arr[Mesh.ARRAY_VERTEX][i])
	_add(Kit.fin(v, PackedInt32Array(range(v.size()))), func(p: Vector3) -> Color: return VIOLET.lerp(CYAN, smoothstep(0.0, 0.35, p.y / h)).lerp(Color("a8f2ff"), smoothstep(0.75, 1.0, p.y / h) * 0.6), t, {"glow": 0.5, "sharp": true})


## Nierówny brzeg kielicha: im wyżej, tym mocniej faluje.
func _wavy(mesh: ArrayMesh, tall: float, turn: float) -> ArrayMesh:
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for k in v.size():
		var a := atan2(v[k].z, v[k].x)
		var up := smoothstep(0.5, 1.0, v[k].y / tall)
		var wide := 1.0 + up * 0.1 * sin(a * 2.0 + turn)
		v[k] = Vector3(v[k].x * wide, v[k].y + up * 0.05 * tall * sin(a * 3.0 + turn), v[k].z * wide)
	return Kit.fin(v, arr[Mesh.ARRAY_INDEX])


## Rogal: gruby w środku, na końcach ostry; `twist` obraca rogi wokół pionu w przeciwne strony.
func _crescent(r: float, fat: float, from: float, to: float, twist := 0.0) -> ArrayMesh:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	var n := 16
	var seg := 10
	for j in n + 1:
		var a := lerpf(from, to, j / float(n))
		var thick := fat * maxf(sin(PI * j / n), 0.02)
		var out := Vector3(cos(a), sin(a), 0)
		for i in seg:
			var b := TAU * i / seg
			v.append((out * (r - (fat - thick) * 0.25) + (out * cos(b) + Vector3.BACK * sin(b) * 1.15) * thick).rotated(Vector3.UP, (j / float(n) - 0.5) * twist))
	for j in n:
		for i in seg:
			var p := j * seg + i
			var q := j * seg + (i + 1) % seg
			ix.append_array([p, q, p + seg, q, q + seg, p + seg])
	return Kit.fin(v, ix)


func _ball(r: float, seg: int, rings: int) -> ArrayMesh:
	var p := []
	for i in rings + 1:
		p.append(Vector2(maxf(sin(PI * i / rings) * r, 0.001), -cos(PI * i / rings) * r))
	return Kit.lathe(p, seg)


## Obrotowa bryła z klinami jak nadęta poduszka.
func _lobes(profile: Array, seg: int, lobes: int) -> ArrayMesh:
	var m := Kit.lathe(_soft(profile), seg)
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for k in v.size():
		var push := 0.86 + 0.14 * absf(cos(atan2(v[k].z, v[k].x) * lobes * 0.5))
		v[k] = Vector3(v[k].x * push, v[k].y * lerpf(1.0, push, 0.5), v[k].z * push)
	return Kit.fin(v, arr[Mesh.ARRAY_INDEX])


func _soft(points: Array) -> Array:
	return Kit.smooth(points.map(func(q: Vector2) -> Vector3: return Vector3(q.x, q.y, 0)), 2).map(func(q: Vector3) -> Vector2: return Vector2(maxf(q.x, 0.001), q.y))


# --- Siatka -------------------------------------------------------------------

func _add(mesh: ArrayMesh, color: Variant, t := Transform3D(), o := {}) -> void:
	if _d.is_empty():
		_d = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "uv": PackedVector2Array(), "uv2": PackedVector2Array(), "i": PackedInt32Array()}
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var base: int = _d["v"].size()
	if not o.has("sharp"):
		var shared := {}
		for k in v.size():
			var key := v[k].snappedf(0.001)
			shared[key] = (shared.get(key, Vector3.ZERO) as Vector3) + n[k]
		for k in v.size():
			var sum := (shared[v[k].snappedf(0.001)] as Vector3).normalized()
			if sum.dot(n[k]) > 0.5:
				n[k] = sum
	for k in v.size():
		var p := t * v[k]
		var c: Color = (color.call(v[k]) if color is Callable else color) as Color
		c = c.srgb_to_linear()
		c.a = lerpf(0.55, 1.0, smoothstep(0.0, 0.4, p.y)) if not o.has("claw") else 1.0
		_d["v"].append(p)
		_d["n"].append((t.basis * n[k]).normalized())
		_d["c"].append(c)
		_d["uv"].append(Vector2(o.get("glow", 0.0), 0.8))
		_d["uv2"].append(Vector2(o["claw"], 1.0) if o.has("claw") else (Vector2(o["plate"], 2.0) if o.has("plate") else Vector2((o["heat"] as Callable).call(v[k]), -1.0) if o.has("heat") else Vector2.ZERO))
	for i: int in arr[Mesh.ARRAY_INDEX]:
		_d["i"].append(base + i)


func _done() -> Array:
	return [["Body", _mesh(), Vector3.ZERO]]


func _mesh() -> ArrayMesh:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _d["v"]
	arr[Mesh.ARRAY_NORMAL] = _d["n"]
	arr[Mesh.ARRAY_COLOR] = _d["c"]
	arr[Mesh.ARRAY_TEX_UV] = _d["uv"]
	arr[Mesh.ARRAY_TEX_UV2] = _d["uv2"]
	arr[Mesh.ARRAY_INDEX] = _d["i"]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, _mat)
	_d = {}
	return mesh
