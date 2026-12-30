extends "res://scripts/fx/forest_webs.gd"
## Kształty pająków lasu (przyjęte przez autora 2026-12-30, arkusz 10b): Królowa i wielki pająk (Spindler).
## Obce, nie ziemskie: ciało z nawiniętego jedwabiu, pięć prostych szczudeł, bez głowy i oczu; czuły punkt to świecący worek.
## Przód patrzy w +Z, zero to ziemia pod ciałem. Nogami rusza SpiderRig, resztą stwory.

const CORE := Color("ff5a6a")
const CORE_DEEP := Color("7a1238")

## Nogi Królowej: kąt, pierwszy staw (zasięg, wysokość), drugi staw (zasięg, wysokość), stopa (zasięg, wysokość).
## Trzecia to ramię: w spokoju wisi nad ziemią i to ono bije. Dwie ostatnie stoją z tyłu, żeby Królowa się nie przewracała.
const QUEEN_LEGS := [[-0.75, 2.4, 7.4, 5.6, 5.2, 5.0, 0.0], [0.62, 2.7, 8.3, 6.3, 5.9, 6.3, 0.0], [-0.18, 1.9, 8.9, 4.6, 8.2, 6.6, 2.6], [1.9, 3.2, 5.6, 5.9, 4.6, 5.7, 0.0], [-2.2, 3.0, 6.2, 5.5, 3.8, 6.1, 0.0]]
const QUEEN_ARM := 2
const QUEEN_THICK := 0.36
const QUEEN_CORE := Vector3(0.1, 4.3, 1.55)
const QUEEN_CORE_R := 0.72
## Nogi Spindlera: kąt, staw (zasięg, wysokość nad biodrami), stopa (zasięg).
const SPINDLER_LEGS := [[0.35, 1.7, 1.5, 2.6], [1.75, 2.5, 0.7, 3.2], [2.95, 1.4, 1.9, 2.1], [4.15, 2.2, 1.1, 2.9], [5.35, 1.5, 0.4, 2.3]]
const SPINDLER_THICK := 0.19
const SPINDLER_HIPS := 2.5
const SPINDLER_CORE := Vector3(0, 1.75, 0.42)
const SPINDLER_CORE_R := 0.3

static var _meshes := {}
var _bone_of := {"paint": [], "glow": []}


## Gotowa siatka, budowana raz: "queen_hang" (wiszący kokon), "queen_veil" (fałdy, kształt mieszany "closed"),
## "queen_core" (wnętrze i worek), "spindler" (ciało).
static func part(kind: String) -> ArrayMesh:
	if not _meshes.has(kind):
		var g = new()
		g._rng.seed = Seeds.derive(10, kind)
		match kind:
			"queen_hang":
				g._hanging()
			"queen_core":
				g._veil_inside()
			"queen_veil":
				_meshes[kind] = _folding()
				return _meshes[kind]
			"spindler":
				g._spindler_body(0.0)
		_meshes[kind] = g._dress(g._commit("spider"))
	return _meshes[kind]


## Fałdy otwarte, z kształtem mieszanym "closed": 0 = rozchylone, 1 = zamknięte.
static func _folding() -> ArrayMesh:
	var both := []
	for open: float in [1.0, 0.0]:
		var g = new()
		g._veil_cloth(open)
		both.append(g._commit("spider").surface_get_arrays(0))
	var shape := []
	shape.resize(Mesh.ARRAY_MAX)
	for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
		shape[k] = both[1][k]
	shape.resize(3)
	var m := ArrayMesh.new()
	m.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	m.add_blend_shape("closed")
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, both[0], [shape])
	m.surface_set_material(0, _material("spider", "paint"))
	return new()._dress(m)


## Nogi jako jedna siatka z kośćmi: każdy odcinek to osobna kość, budowana od stawu wzdłuż +Y.
## `legs`: długości odcinków każdej nogi. Kości idą po kolei: noga 0 odcinek 0, 1, ...; noga 1 ...
static func legs_mesh(kind: String, legs: Array, thick: float) -> ArrayMesh:
	var key := kind + "/legs"
	if _meshes.has(key):
		return _meshes[key]
	var g = new()
	g._rng.seed = Seeds.derive(10, key)
	var bone := 0
	for lens: Array in legs:
		for i in lens.size():
			g._segment(i, lens.size(), lens[i], thick)
			g._mark_bone(bone)
			bone += 1
	var arrays: Array = g._commit("spider").surface_get_arrays(0)
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var at := 0
	for p in g._parts["paint"].size():
		var b: int = g._bone_of["paint"][p]
		for i in (g._parts["paint"][p][0] as PackedVector3Array).size():
			v[at].x -= b * 64.0
			at += 1
			bones.append_array([b, 0, 0, 0])
			weights.append_array([1.0, 0.0, 0.0, 0.0])
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.surface_set_material(0, _material("spider", "paint"))
	_meshes[key] = g._dress(m)
	return _meshes[key]


## Nowe bryły należą do kości `bone`. Na czas liczenia normalnych stoją osobno, żeby się nie sklejały.
func _mark_bone(bone: int) -> void:
	var list: Array = _parts["paint"]
	for p in range((_bone_of["paint"] as Array).size(), list.size()):
		var v: PackedVector3Array = list[p][0]
		for i in v.size():
			v[i].x += bone * 64.0
		list[p][0] = v
		(_bone_of["paint"] as Array).append(bone)


## Odcinek nogi od stawu (0) wzdłuż +Y. Ostatni u Królowej (trzy odcinki) kończy się grubym, ostrym kolcem.
func _segment(i: int, count: int, long: float, thick: float) -> void:
	var tip := Vector3(0, long, 0)
	if count == 2:
		_tube("paint", [Vector3.ZERO, tip], [thick * 1.05, thick * 0.8] if i == 0 else [thick * 0.85, thick * 0.42], 10, SHELL_DEEP if i == 0 else SHELL, SHELL if i == 0 else SHELL_DEEP, 5)
		_blob("paint", Vector3.ZERO if i == 1 else tip, Vector3.ONE * thick * 1.25, 9, 12, 0.08, SILK_DEEP, SILK)
		return
	if i < 2:
		_tube("paint", [Vector3.ZERO, tip], [thick * 1.1, thick * 0.82] if i == 0 else [thick * 0.84, thick * 0.66], 10, SHELL_DEEP if i == 0 else SHELL, SHELL if i == 0 else SHELL_DEEP, 5)
		_blob("paint", tip, Vector3.ONE * thick * (1.25 if i == 0 else 1.0), 9, 12, 0.08, SILK_DEEP, SILK)
		return
	_tube("paint", [Vector3.ZERO, tip * 0.62], [thick * 0.66, thick * 0.6], 10, SHELL_DEEP, SHELL, 4)
	var from := tip * 0.56
	_tube("paint", [from, from.lerp(tip, 0.3), from.lerp(tip, 0.7) + Vector3(thick * 0.18, 0, 0), tip], [thick * 0.6, thick * 0.95, thick * 0.45, thick * 0.02], 10, SHELL_DEEP, Color(0.85, 0.62, 0.66), 5)


## Ciało Spindlera: krzywe, pionowe wrzeciono na pierścieniu bioder i czuły worek pod spodem z przodu.
func _spindler_body(attack: float) -> void:
	var y := SPINDLER_HIPS - 0.35 * attack
	var tilt := Vector3(0.18, 0, 0.25 + 0.5 * attack)
	_body_spool([Vector3(0, y - 1.1, 0) - tilt * 0.5, Vector3(0, y, 0), Vector3(0, y + 1.0, 0) + tilt * 0.4, Vector3(0, y + 2.0, 0) + tilt * 1.2],
		[Vector2(0.0, 0.05), Vector2(0.18, 0.4), Vector2(0.42, 0.78), Vector2(0.62, 0.55), Vector2(0.82, 0.24), Vector2(1.0, 0.03)], 8.0)
	_blob("paint", Vector3(0, y - 0.05, 0), Vector3(0.88, 0.24, 0.88), 9, 18, 0.1, SHELL_DEEP, SHELL)
	_core(Vector3(0, y - 0.75, 0.42 + 0.2 * attack), SPINDLER_CORE_R)


## Świecący worek: obły, gładki, bez nici i szczelin, żeby nie wyglądał na oko.
func _core(at: Vector3, r: float) -> void:
	_blob("glow", at, Vector3(r, r * 1.3, r), 14, 20, 0.0, Color.WHITE, Color.WHITE)
	_blob("paint", at + Vector3(0, r * 1.15, -r * 0.1), Vector3(r * 0.75, r * 0.4, r * 0.75), 8, 14, 0.06, SILK_DEEP, SILK)


## Szpula na krzywej osi: `line` to [ułamek wysokości, promień].
func _body_spool(axis: Array, line: Array, turns: float) -> void:
	var made := spine(axis, 9)
	var way: Array = made[0]
	var n := way.size()
	_grid("paint", n, 24, func(i: int, u: float) -> Array:
		var k := n - 1 - i
		var t := k / float(n - 1)
		var a := u * TAU
		var wound := 0.5 + 0.5 * sin(t * turns * TAU + a + 0.5 * sin(a * 2.0))
		var r := 0.0
		for j in range(1, line.size()):
			if t <= line[j].x or j == line.size() - 1:
				r = lerpf(line[j - 1].y, line[j].y, smoothstep(line[j - 1].x, line[j].x, t))
				break
		var c := SILK_DEEP.lerp(SILK, wound)
		c.a = lerpf(0.7, 1.0, wound)
		return [(way[k] as Vector3) + ((made[1][k][0] as Vector3) * cos(a) + (made[1][k][1] as Vector3) * sin(a)) * r * (1.0 + 0.14 * (wound - 0.5)), c, Vector2.ZERO])


## Królowa B w spokoju: przekrzywiony, poszarpany kokon wisi na cienkich niciach 2 m nad ziemią. Z rozdarcia u dołu
## sączy się czerwone światło. Najszerszy jest w dwóch trzecich, zwęża się ku dołowi, więc nie przypomina choinki.
func _hanging() -> void:
	var axis := func(t: float) -> Vector3:  # 0 = góra, 1 = dół
		return Vector3(-1.5 + 3.3 * t - 0.5 * sin(t * PI), 12.6 - 10.0 * t, 0.7 * sin(t * 2.6))
	var fat := [Vector2(0.0, 0.18), Vector2(0.16, 0.62), Vector2(0.4, 1.55), Vector2(0.62, 2.25), Vector2(0.8, 1.95), Vector2(0.94, 1.1), Vector2(1.0, 0.75)]
	var radius := func(t: float) -> float:
		for j in range(1, fat.size()):
			if t <= fat[j].x:
				return lerpf(fat[j - 1].y, fat[j].y, smoothstep(0.0, 1.0, (t - fat[j - 1].x) / (fat[j].x - fat[j - 1].x)))
		return fat[-1].y
	# Cztery owinięte płaty zachodzą na siebie; każdy ma inny, poszarpany brzeg.
	for layer in 4:
		var from := [0.0, 0.2, 0.42, 0.6][layer] as float
		var to := [0.42, 0.66, 0.88, 1.0][layer] as float
		var ph := layer * 2.1
		_grid("paint", 18, 72, func(i: int, u: float) -> Array:
			var out_side := i < 12
			var k := i / 11.0 if out_side else (17 - i) / 5.0 * 0.45 + 0.55
			var a := u * TAU
			var rag := 0.05 * sin(a * 3.0 + ph) + 0.045 * sin(a * 7.0 - ph) + 0.035 * sin(a * 13.0 + ph)
			var t := lerpf(from, to + rag, k)
			var fold := sin(a * 5.0 + t * 9.0 + ph) * 0.6 + sin(a * 11.0 - t * 6.0) * 0.4  # fałdy idą skosem, jak przy owijaniu
			var r := (radius.call(clampf(t, 0.0, 1.0)) as float) * (1.0 + 0.07 * fold) + 0.1 * (3 - layer) * k * k + (0.12 * k * k if out_side else -0.1)
			var c := SILK_DEEP.lerp(SILK, clampf(0.5 + 0.5 * fold, 0.0, 1.0)) if out_side else SHELL_DEEP
			c.a = clampf(0.78 + 0.22 * fold - 0.25 * smoothstep(0.85, 1.0, k), 0.4, 1.0)
			return [(axis.call(t) as Vector3) + Vector3(cos(a) * r, 0, sin(a) * r), c, Vector2.ZERO])
	# Długie strzępy zwisają z dołu, nierówne.
	for k in 11:
		var a := k * TAU / 11.0 + 0.4 * sin(k * 2.7)
		var t := 0.86 + 0.1 * absf(sin(k * 1.9))
		var at: Vector3 = (axis.call(t) as Vector3) + Vector3(cos(a), 0, sin(a)) * (radius.call(t) as float) * 1.03
		var long := 0.7 + 1.5 * absf(sin(k * 4.1))
		_tube("paint", [at + Vector3(0, 0.5, 0), at - Vector3(0, long * 0.5, 0) + Vector3(cos(a), 0, sin(a)) * 0.12, at - Vector3(0.1 * sin(k), long, 0)], [0.24, 0.16, 0.02], 7, SILK, SILK_DEEP, 5)
	# Czerwony żar w rozdarciu.
	_blob("glow", (axis.call(0.965) as Vector3) + Vector3(0, -0.1, 0.1), Vector3(0.82, 0.62, 0.82), 12, 20, 0.05, Color.WHITE, Color.WHITE)
	# Cienkie nici, na których wisi, i kilka owiniętych wokół.
	for k in 9:
		var a := k * TAU / 9.0 + 0.3 * sin(k * 3.1)
		var start: Vector3 = (axis.call(0.02 + 0.05 * (k % 3)) as Vector3) + Vector3(cos(a), 0, sin(a)) * 0.25
		_thread([start, start + Vector3(cos(a) * 1.4, 2.2, sin(a) * 1.4), start + Vector3(cos(a) * (3.4 + k % 3), 4.6 + 0.6 * (k % 2), sin(a) * (3.4 + k % 3))], THREAD * 0.9, 5)
	for lap in 3:
		var way := []
		for k in 25:
			var t := lerpf(0.2 + 0.2 * lap, 0.5 + 0.18 * lap, k / 24.0)
			var a := k / 24.0 * TAU * 1.7 + lap * 2.0
			way.append((axis.call(t) as Vector3) + Vector3(cos(a), 0, sin(a)) * ((radius.call(t) as float) * 1.1 + 0.16))
		_thread(way, THREAD, 2)


## Królowa jest lekko przekrzywiona: przesunięcie środka na wysokości `y`.
static func _lean_at(y: float) -> Vector3:
	return Vector3(0.95 * sin(y * 0.21), 0, -0.05 * y + 0.012 * y * y)


## Cztery warstwy fałd. `attack` 0 = zamknięte, 1 = rozchylone z przodu jak kurtyna.
func _veil_cloth(attack: float) -> void:
	for layer in 4:
		var top := 11.2 - layer * 2.35
		var fall := 4.6 - layer * 0.12
		var wide := 1.5 + layer * 0.78
		var ph := layer * 1.7
		var gap := lerpf(-0.03, 0.5 + 0.17 * layer, attack)
		_grid("paint", 20, 92, func(i: int, u: float) -> Array:
			var t := i / 19.0
			var lining := u > 0.5
			var q := (1.0 - u) * 2.0 if lining else u * 2.0
			var open := gap * smoothstep(-0.1, 0.55, t)
			var a := PI * 0.5 + open + q * (TAU - 2.0 * open)
			var fold := sin(a * (6.0 + layer) + ph + 0.9 * sin(a * 2.0 + ph)) * 0.65 + sin(a * 13.0 + ph * 2.0) * 0.35
			# Dół nierówny: długie strzępy obok krótkich.
			var rag := 0.75 * sin(a * 3.0 + ph) + 0.6 * sin(a * 5.0 - ph) + 0.55 * sin(a * 11.0 + ph)
			var y := top - fall * t - rag * 0.55 * pow(t, 3.0)
			y = maxf(y, 0.25 + 0.25 * sin(a * 7.0))
			var r := lerpf(0.3 + 0.32 * layer, wide, pow(t, 0.62)) * (1.0 + 0.13 * t * fold) + attack * 1.1 * t * t - (0.15 if lining else 0.0)
			var c := SHELL_DEEP if lining else SILK_DEEP.lerp(SILK, clampf(0.5 + 0.5 * fold, 0.0, 1.0))
			c.a = 1.0 if lining else clampf(0.8 + 0.2 * fold - 0.25 * smoothstep(0.85, 1.0, t), 0.4, 1.0)
			return [Vector3(cos(a) * r, y, sin(a) * r) + _lean_at(y), c, Vector2.ZERO], false)


## Pod fałdami: rozdarty węzeł na szczycie, ciemność i świecący worek.
func _veil_inside() -> void:
	# Szczyt: rozdarty węzeł, z którego Królowa zwisa na dwóch nierównych niciach.
	var head: Vector3 = Vector3(0, 11.0, 0) + _lean_at(11.0)
	_tube("paint", [head - Vector3(0, 0.8, 0), head + Vector3(0.15, 0.6, 0), head + Vector3(-0.35, 1.5, -0.2)], [0.75, 0.42, 0.1], 12, SILK, SILK_DEEP, 6)
	_tube("paint", [head, head + Vector3(0.7, 0.8, 0.1), head + Vector3(1.0, 1.5, 0.35)], [0.4, 0.2, 0.05], 10, SILK, SILK_DEEP, 5)
	# Ciemne wnętrze.
	_blob("paint", Vector3(0, 4.6, -0.4) + _lean_at(4.6), Vector3(1.8, 3.6, 1.3), 16, 22, 0.05, Color(0.02, 0.006, 0.02), Color(0.05, 0.015, 0.04))
	_core(QUEEN_CORE, QUEEN_CORE_R)
