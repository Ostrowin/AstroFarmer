extends RefCounted
## Drzewa, skały i kosmiczna flora farmy (docs/Farma_nowy_styl_plan.md, krok 7).
## Kształty są wspólne dla krain: siatka zapisuje części i odcień, kolory podaje paleta w materiale (farm_flora.gdshader).
## make(gatunek, wariant, paleta, lod): lod 0 z bliska, 1 średni, 2 z daleka.

const Kit := preload("res://art/source/look_frames/godot_src/kit.gd")
const SHADER := preload("res://art/materials/farm_flora.gdshader")

## Gatunek -> ile ma różnych kształtów.
const VARIANTS := {"tree": 4, "jelly": 2, "cap": 3, "coral": 3, "boulder": 3, "pillar": 2, "crystal": 2,
	"plates": 2, "pipes": 2, "pillow": 2, "egg": 2, "curl": 2}
## Kolory części: [ciemny, jasny]. Część 5 to mech na skałach.
const PALETTES := {
	"tree_pink": [["55307a", "a068b4"], ["d8407e", "ffa0c0"]],
	"tree_yellow": [["55307a", "a068b4"], ["ff9a2c", "ffd850"]],
	"tree_teal": [["55307a", "a068b4"], ["2496bc", "74f0f0"]],
	"jelly": [["4a2c9a", "8f62e0"], ["e04c3c", "ff9a4c"], ["ff7a3c", "ffc860"], ["5a34b4", "a672f0"]],
	"cap": [["9a8cc4", "f0dcd8"], ["5a35b0", "9a68e6"], ["b04a80", "ff9a90"], ["d8c8f0", "fff0dc"]],
	"coral": [["6a3490", "b070d0"], ["e04a58", "ff8a58"], ["ffa040", "ffe070"]],
	"boulder": [["48496a", "9898b4"], [], [], [], [], ["2cb094", "60e8b0"]],
	"pillar": [["40416a", "8c8cac"], [], [], [], [], ["2cb094", "60e8b0"]],
	"crystal": [["7a3ad0", "ff9ae0"], ["48496a", "9898b4"]],
	"plates_a": [["2f2a78", "5a4ab0"], ["c83a88", "ff9ad0"], ["6a3cc0", "b488f4"], ["48c8d8", "c0fff8"]],
	"plates_b": [["2f2a78", "5a4ab0"], ["1c7fa4", "58d4e0"], ["6a3cc0", "b488f4"], ["ff8cc0", "ffd0e8"]],
	"pipes_a": [["c83a88", "ff94c8"], ["4a2c9a", "9a68e6"], ["ff8ad0", "ffe0f0"]],
	"pipes_b": [["5a34b4", "a878f0"], ["1c8f9a", "62e4d4"], ["38c8e8", "a0fff0"]],
	"pillow_a": [["2c48b8", "6a9cff"], ["9a68e6", "d0b0ff"], ["3a2f90", "6a5cd0"], ["ff8cc0", "ffd0e8"]],
	"pillow_b": [["b03a92", "f58ad0"], ["7a3ac0", "b888f8"], ["3a2f90", "6a5cd0"], ["58d8f0", "c0fff8"]],
	"egg_a": [["6a34b8", "c08cff"], ["1c8f98", "3cc8b4"]],
	"egg_b": [["2338b8", "4a7cff"], ["c83a78", "ff8cb4"]],
	"curl": [["4a2cA8", "9a62f0"], ["8a50f0", "e0a0ff"]],
	# Próba: te same kształty w palecie miodowej łąki (docs/Laka_nowy_styl_plan.md, punkt 3).
	"meadow_coral": [["22405c", "22789c"], ["22789c", "58c8c0"], ["e0a040", "ffe08a"]],
	"meadow_cap": [["44488c", "8a86c0"], ["442c84", "8a5ad0"], ["2a2868", "5a50b0"], ["a088e0", "d8c8ff"]],
	"meadow_curl": [["1c4870", "3c8ca0"], ["3c8ca0", "70e0d8"]],
	"meadow_boulder": [["38325c", "746c9c"], [], [], [], [], ["b46c30", "f8c044"]],
	"meadow_pillar": [["38325c", "746c9c"], [], [], [], [], ["b46c30", "f8c044"]],
	"meadow_crystal": [["2a30b0", "6a80ff"], ["38325c", "746c9c"]],
}
const PUSH := {"plates": 0.35, "pipes": 0.3, "egg": 0.3, "curl": 0.35}

static var _meshes := {}
static var _mats := {}

var _rng := RandomNumberGenerator.new()
var _d := {}
var _lod := 0


static func mesh(kind: String, variant: int, lod := 0) -> ArrayMesh:
	var key := "%s%d_%d" % [kind, variant, lod]
	if not _meshes.has(key):
		var b = new()
		b._rng.seed = hash(kind) + variant * 101
		b._lod = lod
		b.call("_" + kind, variant)
		_meshes[key] = b._done()
	return _meshes[key]


static func material(palette: String, far := false) -> ShaderMaterial:
	var key := palette + ("_far" if far else "")
	if not _mats.has(key):
		var low := PackedColorArray()
		var high := PackedColorArray()
		var rows: Array = PALETTES[palette]
		for i in 6:
			var row: Array = rows[i] if i < rows.size() and not (rows[i] as Array).is_empty() else rows[0]
			low.append(Color(row[0]))
			high.append(Color(row[1]))
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("low", low)
		m.set_shader_parameter("high", high)
		m.set_shader_parameter("lite", far)
		m.set_shader_parameter("push", PUSH.get(palette.get_slice("_", 0), 0.0))
		if palette == "jelly":
			m.set_shader_parameter("breathe", Vector2(5.0, 0.025))
		_mats[key] = m
	return _mats[key]


static func make(kind: String, variant: int, palette: String, lod := 0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(kind, variant, lod)
	mi.material_override = material(palette, lod == 2)
	return mi


static func triangles(kind: String, variant: int, lod: int) -> int:
	return mesh(kind, variant, lod).surface_get_array_index_len(0) / 3


# --- Drzewa ---------------------------------------------------------------------

## Drzewo z kadru: gruby, skręcony pień z korzeniami, powykręcane konary i płaskie poduchy szerokich liści.
func _tree(variant: int) -> void:
	var h: float = [7.4, 8.6, 6.4, 7.8][variant]
	var r: float = [0.62, 0.7, 0.66, 0.58][variant]
	var lean: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU) * h * [0.12, 0.05, 0.24, 0.16][variant]
	var bow: Vector3 = lean.cross(Vector3.UP).normalized() * h * 0.09
	var line := [Vector3(0, -0.5, 0), bow * 0.7 + Vector3(0, h * 0.2, 0), lean * 0.35 - bow + Vector3(0, h * 0.45, 0), lean * 0.7 + bow * 0.5 + Vector3(0, h * 0.68, 0), lean + Vector3(0, h * 0.88, 0)]
	_add(_trunk(line, r, r * 0.3, [16, 9, 5][_lod], [6, 3, 1][_lod], 3.4, 0.24), 0, _bark(h))
	var fine := Kit.smooth(line, 8)
	var count: int = [5, 6, 5, 4][variant]
	var turn := _rng.randf() * TAU
	for i in count:
		var t := lerpf(0.5, 0.86, i / float(count - 1))
		var b: Vector3 = fine[int(t * (fine.size() - 1))]
		var a := turn + i * 2.4 + _rng.randf_range(-0.25, 0.25)
		var d := Vector3(cos(a), 0, sin(a))
		var side := d.cross(Vector3.UP) * _rng.randf_range(-0.5, 0.5)
		var l := h * _rng.randf_range(0.34, 0.46) * (1.25 - t * 0.5)
		var tip := b + d * l + Vector3(0, l * _rng.randf_range(0.18, 0.5), 0)
		if _lod < 2 or i % 2 == 0:
			_add(Kit.tube([b, b + (d + side) * l * 0.35 - Vector3(0, l * 0.05, 0), b + (d + side * 0.6) * l * 0.7 + Vector3(0, l * 0.16, 0), tip], r * 0.4, r * 0.13, [8, 5, 3][_lod], [3, 2, 1][_lod]), 0, _bark(h), Transform3D(), {"sway": func(p: Vector3) -> float: return 0.05 * p.distance_to(b) / l})
		_crown(tip + Vector3(0, 0.15, 0), Vector3(1.0, 0.6, 0.88) * l * _rng.randf_range(0.5, 0.72), a)
	_crown((line[-1] as Vector3) + Vector3(0, 0.25, 0), Vector3(1.0, 0.68, 0.9) * h * 0.2, turn)
	# Zwinięte pędy, jak spirale przy ścieżce: znak, że to nie jest ziemskie drzewo.
	if _lod < 2:
		for i in 2:
			var from: Vector3 = fine[int((0.36 + 0.14 * i) * (fine.size() - 1))]
			var a := turn + 1.3 + i * 2.7
			var pts := _spiral(h * [0.3, 0.22][i], 1.25)
			_add(Kit.tube(pts, r * 0.19, r * 0.08, [8, 5][_lod], [3, 1][_lod]), 0, 0.85, Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -0.75), from), {"sway": func(p: Vector3) -> float: return 0.05 * p.length() / h * 3.0})


## Poducha liści: ciemniejszy, pełny środek i duże liście ułożone jak dachówki. Normalne całej poduchy, więc czyta się jako jedna plama.
func _crown(at: Vector3, r: Vector3, yaw: float) -> void:
	var basis := Basis(Vector3.UP, -yaw)
	var core := _ball(1.0, [12, 8, 6][_lod], [6, 5, 4][_lod])
	var bump := _rng.randf() * 9.0
	var arr := core.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for k in v.size():
		var q := v[k]
		q *= 0.86 + 0.14 * sin(atan2(q.z, q.x) * 3.0 + bump)
		q.y *= 0.55 if q.y < 0.0 else 1.0
		v[k] = q * r * [0.7, 0.78, 0.95][_lod]
	_add(Kit.fin(v, arr[Mesh.ARRAY_INDEX]), 1, func(p: Vector3) -> float: return clampf(0.42 + 0.45 * p.y / r.y, 0.15, 0.85), Transform3D(basis, at), {"sway": 0.06, "through": 0.35})
	var leaves: int = [84, 32, 9][_lod]
	var long: float = [0.62, 1.0, 1.7][_lod]
	for i in leaves:
		var y := 1.0 - 1.85 * (i + 0.5) / leaves
		var a := i * 2.39996
		var ring := sqrt(1.0 - y * y)
		var n := Vector3(cos(a) * ring, y, sin(a) * ring)
		var p := n * r * Vector3(1, 1.0 if y > 0 else 0.55, 1) * (0.86 + 0.14 * sin(a * 3.0 + bump)) * _rng.randf_range(0.86, 1.02)
		var out := (Vector3(n.x, -0.25 - 0.35 * _rng.randf(), n.z) + Vector3(_rng.randf_range(-0.5, 0.5), 0.0, _rng.randf_range(-0.5, 0.5))).normalized()
		var face := (n + Vector3.UP * 0.5).normalized()
		var x := out.cross(face).normalized()
		var size := long * _rng.randf_range(0.75, 1.25)
		var shade := clampf(0.6 + 0.28 * n.y + _rng.randf_range(-0.16, 0.2), 0.0, 1.0)
		_add(_leaf(), 1, shade, Transform3D(basis * Basis(x * size, face * size, out * size), at + basis * p), {"sway": 0.1, "through": 0.8, "normal": basis * (n + Vector3.UP * 0.35).normalized()})


## Drzewo-meduza: kapelusz jak dzwon z miękkim, falistym brzegiem i grube macki dookoła pnia.
func _jelly(variant: int) -> void:
	var h: float = [6.6, 5.4][variant]
	var r: float = [2.7, 2.3][variant]
	var bow: float = [0.45, -0.6][variant]
	_add(_trunk([Vector3(0, -0.5, 0), Vector3(bow, h * 0.3, 0.1), Vector3(-bow * 0.5, h * 0.58, -0.1), Vector3(0, h * 0.86, 0)], r * 0.17, r * 0.1, [14, 8, 5][_lod], [5, 3, 1][_lod], 2.0, 0.14), 0, _bark(h))
	var seg: int = [32, 16, 9][_lod]
	var wavy := func(m: ArrayMesh) -> ArrayMesh: return _wave(m, 7.0, r, h * 0.72)
	var outer := _soft([Vector2(r * 1.04, h * 0.7), Vector2(r * 1.02, h * 0.79), Vector2(r * 0.78, h * 0.95), Vector2(r * 0.4, h * 1.05), Vector2(0.001, h * 1.08)], [3, 2, 1][_lod])
	_add(wavy.call(Kit.lathe(outer, seg)), 1, func(p: Vector3) -> float: return smoothstep(h * 0.68, h * 1.05, p.y), Transform3D(), {"sway": 0.05, "through": 0.25})
	_add(wavy.call(Kit.lathe([Vector2(r * 0.1, h * 0.83), Vector2(r * 0.72, h * 0.79), Vector2(r * 1.04, h * 0.7)], seg)), 2, func(p: Vector3) -> float: return 1.0 - Vector2(p.x, p.z).length() / r, Transform3D(), {"glow": 0.55, "sway": 0.05})
	var n: int = [9, 9, 5][_lod]
	for i in n:
		var a := i * TAU / n + 0.2
		var d := Vector3(cos(a), 0, sin(a)) * r * 0.8
		var end := h * (0.2 + 0.16 * _rng.randf())
		var twist := Vector3(-d.z, 0, d.x) * 0.16 * (1.0 if i % 2 else -1.0)
		_add(Kit.tube([d + Vector3(0, h * 0.78, 0), d * 1.07 + twist + Vector3(0, h * 0.62, 0), d * 0.94 - twist + Vector3(0, lerpf(h * 0.7, end, 0.6), 0), d * 1.06 + twist + Vector3(0, end, 0)], r * 0.082, r * 0.028, [7, 5, 3][_lod], [4, 2, 1][_lod]), 3, func(p: Vector3) -> float: return 1.0 - p.y / (h * 0.75), Transform3D(), {"sway": func(p: Vector3) -> float: return 0.05 + 0.22 * clampf(1.0 - p.y / (h * 0.75), 0.0, 1.0)})


## Drzewo-grzyb: baryłkowaty trzon z jednym kołnierzem, gruby kapelusz, szerokie blachy i wielkie łaty.
func _cap(variant: int) -> void:
	var h: float = [6.2, 4.6, 7.4][variant]
	var r: float = [2.6, 2.3, 2.5][variant]
	var bend: float = [0.35, -0.5, 0.2][variant]
	var top := Vector3(bend * 0.4, h * 0.78, 0)
	_add(_trunk([Vector3(0, -0.4, 0), Vector3(bend, h * 0.28, 0), Vector3(bend * 0.8, h * 0.55, 0), top], r * 0.27, r * 0.17, [14, 8, 5][_lod], [4, 2, 1][_lod], 0.7, 0.07), 0, func(p: Vector3) -> float: return smoothstep(-0.2, h * 0.6, p.y))
	var seg: int = [30, 16, 9][_lod]
	if _lod < 2:
		_add(_wave(Kit.lathe(_soft([Vector2(r * 0.17, h * 0.6), Vector2(r * 0.42, h * 0.5), Vector2(r * 0.4, h * 0.47), Vector2(r * 0.15, h * 0.53)], 2), seg / 2), 5.0, r * 0.42, h * 0.5), 3, 0.7, Transform3D(Basis(), Vector3(bend * 0.6, 0, 0)))
	var tilt := Transform3D(Basis(Vector3.BACK, -bend * 0.22), top)
	var dome := _soft([Vector2(r * 1.0, -r * 0.1), Vector2(r * 1.06, r * 0.08), Vector2(r * 0.9, r * 0.38), Vector2(r * 0.5, r * 0.64), Vector2(0.001, r * 0.72)], [3, 2, 1][_lod])
	_add(Kit.lathe(dome, seg), 1, func(p: Vector3) -> float: return smoothstep(-r * 0.1, r * 0.65, p.y), tilt)
	var gills := Kit.lathe([Vector2(r * 0.14, r * 0.02), Vector2(r * 0.6, r * 0.1), Vector2(r * 1.0, -r * 0.1)], [36, 24, 9][_lod])
	if _lod < 2:
		var arr := gills.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for k in v.size():
			var a := atan2(v[k].z, v[k].x)
			v[k].y -= r * 0.09 * maxf(cos(a * 12.0), 0.0) * smoothstep(r * 0.15, r * 0.5, Vector2(v[k].x, v[k].z).length()) * (1.0 - smoothstep(r * 0.9, r, Vector2(v[k].x, v[k].z).length()))
		gills = Kit.fin(v, arr[Mesh.ARRAY_INDEX])
	_add(gills, 2, func(p: Vector3) -> float: return 0.5 - p.y / (r * 0.14) * 0.5, tilt, {"glow": 0.22})
	if _lod < 2:
		for i in 7:
			var a := i * 2.4 + variant
			var q := 0.12 + 0.12 * i
			var out := minf(q, 0.86)
			var y := 0.72 * sqrt(maxf(1.0 - out * out * 0.94, 0.02))
			var n := Vector3(cos(a) * out * 0.75, y, sin(a) * out * 0.75).normalized()
			var size := r * _rng.randf_range(0.11, 0.2)
			_add(_ball(1.0, 10, 5), 3, 0.8, tilt * Transform3D(_facing(n) * Basis.from_scale(Vector3(size, size * 0.28, size)), Vector3(cos(a) * out * r, y * r * 0.985, sin(a) * out * r)))


## Niski koral: krótki gruby pień, kilka grubych ramion, a na każdym kielich z pękiem palców.
func _coral(variant: int) -> void:
	var h: float = [2.5, 2.0, 3.0][variant]
	var n: int = [6, 5, 7][variant]
	_add(_trunk([Vector3(0, -0.3, 0), Vector3(0.05, h * 0.12, 0), Vector3(0, h * 0.34, 0)], h * 0.15, h * 0.13, [12, 8, 5][_lod], [3, 2, 1][_lod], 0.8, 0.08), 0, _bark(h))
	for i in n:
		var a := i * TAU / n * (1.0 if i else 0.3) + variant
		var mid := 0.0 if i == 0 else 1.0
		var d := Vector3(cos(a), 0, sin(a)) * h * _rng.randf_range(0.42, 0.54) * mid
		var tip := d + Vector3(0, h * (_rng.randf_range(0.62, 0.8) if i else 0.9), 0)
		_add(Kit.tube([Vector3(0, h * 0.22, 0), d * 0.55 + Vector3(0, h * 0.36, 0), d * 0.98 + Vector3(0, h * 0.5, 0), tip], h * 0.075, h * 0.065, [8, 6, 4][_lod], [3, 2, 1][_lod]), 0, _bark(h), Transform3D(), {"sway": 0.02})
		var dir := (d * 0.35 + Vector3.UP * h * 0.5).normalized()
		var at := Transform3D(_facing(dir), tip)
		var cup := h * 0.15
		_add(Kit.lathe(_soft([Vector2(cup * 0.42, -cup * 0.4), Vector2(cup, cup * 0.35), Vector2(cup * 1.05, cup * 0.75), Vector2(0.001, cup * 0.5)], 2), [12, 8, 5][_lod]), 1, func(p: Vector3) -> float: return 0.4 + 0.5 * p.y / cup, at, {"sway": 0.03})
		if _lod == 2:
			_add(Kit.lathe([Vector2(cup, cup * 0.6), Vector2(cup * 1.25, cup * 1.7), Vector2(0.001, cup * 1.9)], 5), 2, 0.6, at, {"glow": 0.2})
			continue
		var fingers: int = [8, 7][_lod]
		for k in fingers:
			var b := k * TAU / (fingers - 1) if k else 0.0
			var f := Vector3(cos(b), 0, sin(b)) * (1.0 if k else 0.0)
			var tall := cup * _rng.randf_range(1.5, 2.1)
			_add(Kit.tube([f * cup * 0.6 + Vector3(0, cup * 0.3, 0), f * cup * 1.05 + Vector3(0, tall * 0.65, 0), f * cup * 1.2 + Vector3(0, tall * 1.2, 0)], cup * 0.27, cup * 0.1, [6, 4, 3][_lod], [2, 1, 1][_lod]), 2, func(p: Vector3) -> float: return smoothstep(0.2, 1.2, p.y / tall), at, {"sway": func(p: Vector3) -> float: return 0.03 + 0.05 * p.y / tall, "glow": 0.2})


# --- Skały ----------------------------------------------------------------------

func _boulder(variant: int) -> void:
	var list: Array = [
		[[Vector3(0, 0.62, 0), Vector3(1.35, 0.95, 1.05), 1], [Vector3(-1.25, 0.25, 0.55), Vector3(0.7, 0.55, 0.65), 2]],
		[[Vector3(0, 0.95, 0), Vector3(0.95, 1.4, 0.9), 3], [Vector3(1.0, 0.28, 0.35), Vector3(0.75, 0.6, 0.7), 4]],
		[[Vector3(0, 0.3, 0), Vector3(1.05, 0.62, 0.8), 5]],
	][variant]
	for q: Array in list:
		_stone(_hewn(q[1], q[2]), 2.0, Transform3D(Basis(Vector3.UP, q[2] * 1.3), q[0]))


## Filar z kadru: cztery albo trzy ciosane bloki różnej wielkości, przesunięte i przechylone.
func _pillar(variant: int) -> void:
	var list: Array = [
		[[Vector3(0, 0.55, 0), Vector3(1.4, 1.0, 1.25), 0.05], [Vector3(0.22, 2.15, -0.1), Vector3(0.9, 0.95, 0.85), -0.1], [Vector3(-0.2, 3.4, 0.08), Vector3(1.12, 0.62, 0.95), 0.12], [Vector3(0.16, 4.55, 0.0), Vector3(0.72, 0.85, 0.7), -0.16]],
		[[Vector3(0, 0.5, 0), Vector3(1.2, 0.9, 1.1), -0.05], [Vector3(-0.2, 1.85, 0.1), Vector3(0.78, 0.75, 0.8), 0.14], [Vector3(0.14, 2.8, 0), Vector3(1.05, 0.5, 0.9), -0.12]],
	][variant]
	for i in list.size():
		var q: Array = list[i]
		_stone(_hewn(q[1], 20 + variant * 7 + i), 4.6, Transform3D(Basis(Vector3.UP, i * 1.1) * Basis(Vector3.BACK, q[2]), q[0]), 1.0 if i % 2 == 0 else 0.75)


## Ciosany głaz: blok ścięty kilkoma wielkimi płaszczyznami, z lekko startymi krawędziami.
func _hewn(half: Vector3, seed: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 77
	var cuts := []  # normalna, odległość (w skali bloku 1 x 1 x 1)
	for axis: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		cuts.append([(axis + Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.16, 0.16), rng.randf_range(-0.2, 0.2))).normalized(), rng.randf_range(0.86, 1.0)])
	for i in 5:
		var a := i * TAU / 5.0 + rng.randf_range(-0.4, 0.4)
		cuts.append([Vector3(cos(a), rng.randf_range(0.35, 0.95) * (1.0 if i % 3 else -0.6), sin(a)).normalized(), rng.randf_range(0.92, 1.08)])
	var m := _ball(1.0, [30, 16, 9][_lod], [17, 9, 5][_lod])
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for k in v.size():
		var d := v[k].normalized()
		var sum := 0.0
		for c: Array in cuts:
			var toward := d.dot(c[0])
			if toward > 0.05:
				sum += exp(-15.0 * float(c[1]) / toward)
		v[k] = d * minf(-log(sum) / 15.0, 1.5) * half
	return Kit.fin(v, arr[Mesh.ARRAY_INDEX])


func _stone(m: ArrayMesh, tall: float, t := Transform3D(), moss := 1.0) -> void:
	# Mech leży na górze i spływa po bokach nierównymi jęzorami.
	_add(m, 0, func(p: Vector3) -> float: return clampf(0.35 + 0.5 * (t * p).y / tall, 0.05, 1.0), t, {"moss": func(p: Vector3, n: Vector3) -> float:
		var drip := 0.5 + 0.5 * sin(atan2(p.z, p.x) * 3.0 + t.origin.y * 2.0 + 1.0)
		return maxf(smoothstep(0.35, 0.7, n.y), smoothstep(0.35 - 0.5 * drip, 0.75 - 0.4 * drip, p.y) * smoothstep(-0.25, 0.1, n.y) * drip) * moss})


## Gniazdo: jeden wielki kryształ i dwa, trzy małe, wyrastają z kamienia.
func _crystal(variant: int) -> void:
	_add(Kit.blob([["b", Vector3(0, 0.05, 0), Vector3(0.75, 0.3, 0.65), 0.25, 0.0, 0.0]], [0.24, 0.35, 0.5][_lod], 0.1, 1.2), 1, 0.5)
	var list: Array = [[[0.0, 0.0, 0.12, 0.36, 1.9], [0.42, 1.2, 0.5, 0.24, 1.1], [0.4, 3.5, 0.6, 0.2, 0.9]], [[0.1, 0.5, 0.2, 0.32, 1.5], [0.35, 2.6, 0.5, 0.28, 1.25], [0.45, 4.6, 0.65, 0.2, 0.8]]][variant]
	for q: Array in list:
		var d := Vector3(cos(q[1]), 0, sin(q[1]))
		var smooth := Kit.lathe([Vector2(q[3] * 0.7, -0.1), Vector2(q[3], q[4] * 0.3), Vector2(q[3] * 0.86, q[4] * 0.72), Vector2(0.001, q[4])], 6)
		var arr := smooth.surface_get_arrays(0)
		var v := PackedVector3Array()
		for i: int in arr[Mesh.ARRAY_INDEX]:
			v.append(arr[Mesh.ARRAY_VERTEX][i])
		_add(Kit.fin(v, PackedInt32Array(range(v.size()))), 0, func(p: Vector3) -> float: return p.y / float(q[4]), Transform3D(_facing((d * sin(q[2]) + Vector3.UP * cos(q[2])).normalized()), d * float(q[0]) + Vector3(0, 0.15, 0)), {"glow": 0.5, "sharp": true})


# --- Flora ------------------------------------------------------------------------

## Talerzowiec: cztery grube, falujące talerze w dwóch kolorach, na czubku pąk.
func _plates(variant: int) -> void:
	var n: int = [4, 3][variant]
	var seg: int = [22, 12, 7][_lod]
	var y := 0.24
	_add(Kit.tube([Vector3(0, -0.1, 0), Vector3(0.04, 0.5, 0), Vector3(0, 0.3 * n + 0.2, 0)], 0.13, 0.07, [8, 5, 3][_lod], 2), 0, 0.5, Transform3D(), {"sway": 0.01})
	for i in n:
		var r: float = [[0.56, 0.74, 0.44, 0.52], [0.62, 0.4, 0.5]][variant][i]
		var shift := Vector3(cos(i * 2.6), 0, sin(i * 2.6)) * 0.11
		var m := Kit.lathe(_soft([Vector2(0.05, 0.0), Vector2(r * 0.7, 0.03), Vector2(r, 0.13), Vector2(r * 0.97, 0.2), Vector2(r * 0.6, 0.13), Vector2(0.001, 0.12)], [2, 1, 1][_lod]), seg)
		_add(_wave(m, 5.0, r, 0.0, i * 1.7, 0.09), 1 + i % 2, func(p: Vector3) -> float: return clampf(0.15 + 0.85 * Vector2(p.x, p.z).length() / r, 0.0, 1.0), Transform3D(Basis(Vector3.RIGHT, 0.06 * (1 if i % 2 else -1)), shift + Vector3(0, y, 0)), {"sway": 0.012 + 0.012 * i, "through": 0.3})
		y += 0.3
	_add(_ball(0.13, 8, 5), 3, 0.8, Transform3D(Basis.from_scale(Vector3(1, 1.35, 1)), Vector3(0, y - 0.02, 0)), {"glow": 0.6, "sway": 0.05})


## Organki: pęk grubych rur różnej wysokości z wywiniętym kołnierzem, w środku ciepłe światło.
func _pipes(variant: int) -> void:
	var list: Array = [[[0.0, 0.0, 1.15, 0.2], [0.3, 0.6, 0.78, 0.17], [0.32, 2.5, 0.92, 0.17], [0.3, 4.2, 0.52, 0.15], [0.5, 5.4, 0.36, 0.13]], [[0.12, 0.4, 0.9, 0.2], [0.3, 2.4, 0.62, 0.17], [0.32, 4.4, 0.42, 0.15]]][variant]
	for q: Array in list:
		var r: float = q[3]
		var h: float = q[2]
		var d := Vector3(cos(q[1]), 0, sin(q[1]))
		var t := Transform3D(_facing((Vector3.UP + d * float(q[0]) * 0.45).normalized()), d * float(q[0]))
		var seg: int = [14, 9, 6][_lod]
		_add(Kit.lathe(_soft([Vector2(r * 1.15, -0.1), Vector2(r * 0.86, h * 0.35), Vector2(r * 0.92, h * 0.78), Vector2(r * 1.0, h * 0.88)], [2, 1, 1][_lod]), seg), 0, func(p: Vector3) -> float: return p.y / h, t, {"sway": 0.012})
		_add(Kit.lathe(_soft([Vector2(r * 1.0, h * 0.86), Vector2(r * 1.5, h * 0.94), Vector2(r * 1.52, h * 0.99), Vector2(r * 1.05, h), Vector2(r * 0.72, h * 0.93)], [2, 1, 1][_lod]), seg), 1, 0.7, t, {"sway": 0.012})
		_add(Kit.lathe([Vector2(r * 0.74, h * 0.94), Vector2(0.001, h * 0.84)], seg), 2, 0.6, t, {"glow": 0.8, "sway": 0.012})


## Poduszka: pikowana bryła z grubych klinów, które schodzą się w dołku, z trzema szpilkami różnej wysokości na środku.
## Bez kropek i bez par kulek: nie może wyglądać jak zwierzę z oczami.
func _pillow(variant: int) -> void:
	var list: Array = [[[0.0, 0.0, 0.66, 6.0], [0.78, 2.2, 0.34, 5.0]], [[0.0, 0.0, 0.52, 5.0]]][variant]
	for q: Array in list:
		var r: float = q[2]
		var lobes: float = q[3]
		var c := Vector3(cos(q[1]), 0, sin(q[1])) * float(q[0])
		var m := Kit.lathe(_soft([Vector2(r * 0.72, -r * 0.1), Vector2(r * 1.02, r * 0.22), Vector2(r * 0.92, r * 0.56), Vector2(r * 0.5, r * 0.78), Vector2(r * 0.18, r * 0.66), Vector2(0.001, r * 0.56)], [2, 1, 1][_lod]), [int(lobes) * 6, int(lobes) * 3, int(lobes) * 2][_lod])
		var arr := m.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var seam := func(p: Vector3) -> float: return pow(absf(cos(atan2(p.z, p.x) * lobes * 0.5)), 0.6)
		for k in v.size():
			var push: float = 0.72 + 0.28 * seam.call(v[k])
			v[k] = Vector3(v[k].x * push, v[k].y * lerpf(1.0, push, 0.7), v[k].z * push)
		_add(Kit.fin(v, arr[Mesh.ARRAY_INDEX]), 0, func(p: Vector3) -> float: return clampf(0.1 + 0.9 * seam.call(p) * lerpf(0.6, 1.0, p.y / (r * 0.8)), 0.0, 1.0), Transform3D(Basis(), c))
		if _lod == 2 or q[0] > 0.0:
			continue
		for i in 3:
			var a := 0.4 + i * TAU / 3.0
			var from := Vector3(cos(a) * r * 0.08, r * 0.5, sin(a) * r * 0.08)
			var tip := from + Vector3(cos(a) * 0.16, [0.72, 0.36, 0.52][i], sin(a) * 0.16) * (r / 0.6)
			_add(Kit.tube([from, from.lerp(tip, 0.5) - Vector3(cos(a), 0, sin(a)) * 0.03, tip], 0.045, 0.03, [7, 4][_lod], [2, 1][_lod]), 2, 0.6, Transform3D(), {"sway": 0.02})
			_add(_ball([0.11, 0.075, 0.09][i], [9, 6][_lod], [6, 4][_lod]), 3, 0.8, Transform3D(Basis(), tip), {"sway": 0.03, "glow": 0.6})


## Jajowata roślina z kadru: pękata bulwa z kilku grubych klinów skręconych jak śruba i czubek w drugim kolorze. Bez poziomych pierścieni.
func _egg(variant: int) -> void:
	var r: float = [0.42, 0.33][variant]
	var tall: float = r * [2.5, 2.1][variant]
	var seg: int = [35, 20, 10][_lod]
	var rows: int = [16, 9, 4][_lod]
	var pr := []
	for i in rows + 1:
		var t := i / float(rows)
		pr.append(Vector2(maxf(r * sin(PI * pow(0.1 + 0.88 * t, 0.85)), 0.02), t * tall))
	var m := Kit.lathe(pr, seg)
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var rib := func(p: Vector3) -> float: return absf(cos(atan2(p.z, p.x) * 2.5 + p.y / tall * 6.5))
	for k in v.size():
		var push: float = 0.78 + 0.28 * rib.call(v[k])
		v[k] = Vector3(v[k].x * push, v[k].y, v[k].z * push)
	var lean := Transform3D(Basis(Vector3.BACK, 0.12), Vector3(0, -0.06, 0))
	_add(Kit.fin(v, arr[Mesh.ARRAY_INDEX]), 0, func(p: Vector3) -> float: return smoothstep(0.1, 0.8, rib.call(p)) * lerpf(0.75, 1.0, p.y / tall), lean, {"sway": func(p: Vector3) -> float: return 0.03 * p.y})
	_add(Kit.lathe(_soft([Vector2(r * 0.5, tall * 0.86), Vector2(r * 0.4, tall * 0.98), Vector2(0.001, tall * 1.34)], 2), [12, 8, 5][_lod]), 1, func(p: Vector3) -> float: return (p.y / tall - 0.85) * 2.0, lean, {"sway": 0.04})


## Spirala z kadru: gruby pęd zwinięty na końcu, zwężony ku środkowi.
func _curl(variant: int) -> void:
	var h: float = [2.6, 1.7][variant]
	var pts := _spiral(h, 1.3)
	var r := h * 0.075
	_add(Kit.tube(pts, r, r * 0.42, [10, 7, 4][_lod], [3, 2, 1][_lod]), 0, func(p: Vector3) -> float: return p.y / h, Transform3D(), {"sway": func(p: Vector3) -> float: return 0.05 * clampf(p.y / h, 0.0, 1.0)})
	_add(_ball(r * 0.95, [10, 7, 5][_lod], [6, 4, 3][_lod]), 1, 0.7, Transform3D(Basis(), pts[-1]), {"sway": 0.05, "glow": 0.7})


## Linia zwiniętego pędu wysokości h, w płaszczyźnie XY.
func _spiral(h: float, turns: float) -> Array:
	var pts := [Vector3(0, -0.08 * h, 0), Vector3(h * 0.07, h * 0.3, 0), Vector3(-h * 0.03, h * 0.7, 0)]
	for i in 11:
		var t := i / 10.0
		var a := PI - t * TAU * turns
		var q := h * 0.23 * (1.0 - t * 0.84)
		pts.append(Vector3(h * 0.2 + cos(a) * q, h * 0.92 + sin(a) * q, 0.0))
	return pts


# --- Bryły -------------------------------------------------------------------------

## Pień: rura z garbami skręconymi wokół osi, u dołu rozlana w korzenie.
func _trunk(line: Array, r0: float, r1: float, seg: int, sub: int, twist: float, ridge: float) -> ArrayMesh:
	var q := Kit.smooth(line, sub)
	var n := q.size()
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	var up := Vector3(0.123, 0.2, 0.97).normalized()
	var length: float = (line[-1] as Vector3).y - (line[0] as Vector3).y
	for j in n:
		var t: Vector3 = ((q[mini(j + 1, n - 1)] as Vector3) - (q[maxi(j - 1, 0)] as Vector3)).normalized()
		var x := t.cross(up).normalized()
		up = x.cross(t).normalized()
		var u := j / float(n - 1)
		var root := exp(-maxf((q[j] as Vector3).y, 0.0) / (r0 * 1.1))
		var r := lerpf(r0, r1, pow(u, 0.8)) + r0 * 0.75 * root
		for i in seg:
			var a := TAU * i / seg
			var bump := cos(a * 4.0 + u * twist * TAU * 0.5)
			var rr := r * (1.0 + (ridge + 0.3 * root) * bump)
			v.append((q[j] as Vector3) + (x * cos(a) + up * sin(a)) * rr)
	for j in n - 1:
		for i in seg:
			var a := j * seg + i
			var b := j * seg + (i + 1) % seg
			ix.append_array([a, b, a + seg, b, b + seg, a + seg])
	return Kit.fin(v, ix)


## Falisty brzeg: im dalej od osi, tym mocniej.
func _wave(m: ArrayMesh, lobes: float, r: float, y0: float, turn := 0.0, power := 0.045) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for k in v.size():
		var out := Vector2(v[k].x, v[k].z).length() / r
		var low := smoothstep(0.55, 1.0, out)
		var s := sin(atan2(v[k].z, v[k].x) * lobes + turn)
		v[k] = Vector3(v[k].x * (1.0 + 0.04 * low * s), v[k].y + low * s * r * power, v[k].z * (1.0 + 0.04 * low * s))
	return Kit.fin(v, arr[Mesh.ARRAY_INDEX])


func _leaf() -> ArrayMesh:
	return Kit.fin(PackedVector3Array([Vector3(0, 0, -0.1), Vector3(-0.3, 0.05, 0.32), Vector3(0.3, 0.05, 0.32), Vector3(-0.24, 0.0, 0.7), Vector3(0.24, 0.0, 0.7), Vector3(0, -0.18, 1.1)]), PackedInt32Array([0, 1, 2, 1, 3, 2, 2, 3, 4, 3, 5, 4]))


func _ball(r: float, seg: int, rings: int) -> ArrayMesh:
	var p := []
	for i in rings + 1:
		p.append(Vector2(maxf(sin(PI * i / rings) * r, 0.001), -cos(PI * i / rings) * r))
	return Kit.lathe(p, seg)


func _soft(points: Array, n: int) -> Array:
	return Kit.smooth(points.map(func(q: Vector2) -> Vector3: return Vector3(q.x, q.y, 0)), n).map(func(q: Vector3) -> Vector2: return Vector2(maxf(q.x, 0.001), q.y))


## Obrót, który stawia oś Y w kierunku n.
func _facing(n: Vector3) -> Basis:
	return Basis(Quaternion(Vector3.UP, n)) if n.y > -0.999 else Basis(Vector3.RIGHT, PI)


func _bark(h: float) -> Callable:
	return func(p: Vector3) -> float: return clampf(0.15 + 0.75 * p.y / h, 0.0, 1.0)


# --- Siatka ------------------------------------------------------------------------

func _value(v: Variant, p: Vector3) -> float:
	return (v as Callable).call(p) if v is Callable else float(v)


## o: sway, glow, through, moss (punkt, normalna), normal (wspólna), sharp (bez wygładzania szwu).
func _add(m: ArrayMesh, part: int, shade: Variant, t := Transform3D(), o := {}) -> void:
	if _d.is_empty():
		_d = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "uv": PackedVector2Array(), "uv2": PackedVector2Array(), "i": PackedInt32Array()}
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	if not o.has("sharp") and not o.has("normal"):
		var shared := {}
		for k in v.size():
			var key := v[k].snappedf(0.001)
			shared[key] = (shared.get(key, Vector3.ZERO) as Vector3) + n[k]
		for k in v.size():
			var sum := (shared[v[k].snappedf(0.001)] as Vector3).normalized()
			if sum.dot(n[k]) > 0.5:
				n[k] = sum
	var turn := t.basis.inverse().transposed()
	var base: int = _d["v"].size()
	for k in v.size():
		var p := t * v[k]
		var nn := (turn * n[k]).normalized()
		_d["v"].append(p)
		_d["n"].append(o["normal"] if o.has("normal") else nn)
		var moss: float = (o["moss"] as Callable).call(v[k], nn) if o.has("moss") else 0.0
		_d["c"].append(Color(clampf(_value(shade, v[k]), 0.0, 1.0), moss, 0.0, lerpf(0.5, 1.0, smoothstep(0.0, 0.5, p.y))))
		_d["uv"].append(Vector2(part, _value(o.get("sway", 0.0), v[k])))
		_d["uv2"].append(Vector2(o.get("glow", 0.0), o.get("through", 0.0)))
	for i: int in arr[Mesh.ARRAY_INDEX]:
		_d["i"].append(base + i)


func _done() -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _d["v"]
	arr[Mesh.ARRAY_NORMAL] = _d["n"]
	arr[Mesh.ARRAY_COLOR] = _d["c"]
	arr[Mesh.ARRAY_TEX_UV] = _d["uv"]
	arr[Mesh.ARRAY_TEX_UV2] = _d["uv2"]
	arr[Mesh.ARRAY_INDEX] = _d["i"]
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out
