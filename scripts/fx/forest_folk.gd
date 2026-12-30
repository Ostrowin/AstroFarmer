extends "res://scripts/fx/forest_flora.gd"
## Leśne Sporekiny i dziadek krzak (przyjęte przez autora 2026-12-30, arkusz 11): zieleń, liście, gałązki, mech,
## jeden krzywy czub, płaszcz jak skóra grzyba z blaszkami od środka.
##   moss  - pękaty, w poduchach mchu,          twig - wysoki i chudy, z gałązkami na plecach,
##   leafy - płaszcz obszyty wielkimi liśćmi,   sprout - dziecko z kiełkiem na czubie,
##   elder - stary dziadek krzak: wielki, zarośnięty, przygarbiony, z brodą z mchu i laską.
## Każda postać to jedna siatka z kształtami mieszanymi MOVES: ruch to tylko zmiana ich wag (scripts/expedition/sporekin.gd).
## Przód patrzy w +Z. Kolory wierzchołków są liniowe.

const FOLK := ["moss", "twig", "leafy", "sprout", "elder"]
const POSES := {
	"calm": {"sing": 0.0, "fear": 0.0, "step": 0.0},
	"sing": {"sing": 1.0, "fear": 0.0, "step": 0.0},
	"fear": {"sing": 0.0, "fear": 1.0, "step": 0.0},
	"walk": {"sing": 0.15, "fear": 0.0, "step": 1.0},
}
## Kształty mieszane i ich pozy. `right` i `left` to dwie fazy kroku.
const MOVES := {
	"sing": {"sing": 1.0}, "fear": {"fear": 1.0}, "right": {"step": 1.0}, "left": {"step": -1.0}, "blink": {"blink": 1.0},
}
const INK := Color(0.012, 0.008, 0.02)
const WARM := Color("ffd890")
const WARM_DEEP := Color("e07838")
const GREEN := Color(0.3, 0.62, 0.06)
const GREEN_DEEP := Color(0.05, 0.13, 0.05)
const GREEN_LIGHT := Color(0.68, 0.95, 0.14)
# Każdy ma własną zieleń; tylko dziecko jest jasne i żółtawe. Spody liści są fioletowe, jak reszta lasu.
const SEA := Color(0.06, 0.36, 0.28)
const SEA_DEEP := Color(0.015, 0.09, 0.1)
const SEA_LIGHT := Color(0.22, 0.62, 0.46)
const EMERALD := Color(0.03, 0.46, 0.17)
const EMERALD_DEEP := Color(0.01, 0.12, 0.08)
const EMERALD_LIGHT := Color(0.24, 0.8, 0.3)
const BUSH := Color(0.13, 0.36, 0.09)
const BUSH_LIGHT := Color(0.4, 0.62, 0.16)
const UNDER := Color(0.3, 0.14, 0.5)
const OLIVE_SKIN := Color(0.5, 0.42, 0.14)
const OLIVE_SKIN_DEEP := Color(0.14, 0.12, 0.05)
const BARK := Color(0.42, 0.24, 0.12)
const BARK_DEEP := Color(0.1, 0.05, 0.04)
const GILL := Color(0.85, 0.7, 0.45)
const GILL_DEEP := Color(0.3, 0.17, 0.1)

## wysokość, szerokość, kolor skóry, kolor cienia, czub: [punkty względem szczytu], rozstaw oczu, wielkość oczu, wysokość oczu
const SHAPES := {
	"moss": {"tall": 1.12, "wide": 0.46, "skin": SEA, "deep": SEA_DEEP, "tuft": [Vector3(0.05, 0.16, -0.05), Vector3(0.26, 0.22, -0.02), Vector3(0.33, 0.02, 0.04)], "gap": 0.1, "eye": 0.078, "face": 0.62},
	"twig": {"tall": 1.42, "wide": 0.3, "skin": OLIVE_SKIN, "deep": OLIVE_SKIN_DEEP, "tuft": [Vector3(-0.04, 0.24, -0.08), Vector3(-0.2, 0.42, -0.16), Vector3(-0.42, 0.36, -0.1)], "gap": 0.075, "eye": 0.066, "face": 0.72},
	"leafy": {"tall": 1.2, "wide": 0.38, "skin": EMERALD, "deep": EMERALD_DEEP, "tuft": [Vector3(-0.06, 0.2, -0.04), Vector3(0.06, 0.38, -0.12), Vector3(0.27, 0.36, -0.1)], "gap": 0.09, "eye": 0.074, "face": 0.66},
	"sprout": {"tall": 0.7, "wide": 0.27, "skin": Color(0.55, 0.7, 0.16), "deep": Color(0.1, 0.2, 0.05), "tuft": [Vector3(0.02, 0.1, 0.0), Vector3(0.09, 0.2, 0.0), Vector3(0.06, 0.29, 0.0)], "gap": 0.075, "eye": 0.074, "face": 0.58},
	"elder": {"tall": 1.62, "wide": 0.72, "skin": BUSH, "deep": Color(0.03, 0.08, 0.04), "tuft": [Vector3(0.1, 0.18, 0.05), Vector3(0.36, 0.3, 0.12), Vector3(0.6, 0.06, 0.26)], "gap": 0.13, "eye": 0.075, "face": 0.6},
}

static var _drawn := {}
static var _moving := {}


## Nieruchoma poza (szkice i zrzuty).
static func folk(who: String, pose: String) -> ArrayMesh:
	var key := who + "/" + pose
	if not _drawn.has(key):
		_drawn[key] = _paint_folk(_pose(who, POSES[pose]))
	return _drawn[key]


## Siatka do gry: spokój i pięć kształtów mieszanych.
static func moving(who: String) -> ArrayMesh:
	if _moving.has(who):
		return _moving[who]
	var full := _pose(who, {"full": 1.0})  # nic nie jest zapadnięte: stąd kolejność ścianek i zapasowe normalne
	var calm := _pose(who, {})
	var shapes := []
	for move: String in MOVES:
		shapes.append(_pose(who, MOVES[move]))
	var m := ArrayMesh.new()
	m.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for move: String in MOVES:
		m.add_blend_shape(move)
	for i in calm.get_surface_count():
		var whole := full.surface_get_arrays(i)
		var base := calm.surface_get_arrays(i)
		base[Mesh.ARRAY_INDEX] = whole[Mesh.ARRAY_INDEX]
		_mend(base, whole)
		var list := []
		for s: ArrayMesh in shapes:
			var arrays := s.surface_get_arrays(i)
			_mend(arrays, whole)
			list.append([arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_NORMAL], null])
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, base, list)
		m.surface_set_material(i, calm.surface_get_material(i))
	_moving[who] = _paint_folk(m)
	return m


static func _pose(who: String, p: Dictionary) -> ArrayMesh:
	var g = new()
	g._rng.seed = Seeds.derive(11, who)
	g._draw(who, p)
	return g._commit("sporekin")


## Zapadnięte części (zamknięte usta, mrugające oko) nie mają własnych normalnych.
static func _mend(arrays: Array, whole: Array) -> void:
	var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in n.size():
		if n[i].length() < 0.5:
			var spare: Vector3 = whole[Mesh.ARRAY_NORMAL][i]
			n[i] = spare if spare.length() > 0.5 else Vector3.UP
	arrays[Mesh.ARRAY_NORMAL] = n


static func _paint_folk(m: ArrayMesh) -> ArrayMesh:
	for i in m.get_surface_count():
		var glow: bool = (m.surface_get_material(i) as ShaderMaterial).shader == GLOW
		var mat := ShaderMaterial.new()
		mat.shader = GLOW if glow else PAINT
		if glow:
			mat.set_shader_parameter("wave", 0.0)
			mat.set_shader_parameter("bright", WARM)
			mat.set_shader_parameter("deep", WARM_DEEP)
			mat.set_shader_parameter("glow", 1.1)
		else:
			mat.set_shader_parameter("paint_size", 0.7)
			mat.set_shader_parameter("paint", 0.25)
			mat.set_shader_parameter("land", 0.05)
			mat.set_shader_parameter("pale", 0.34)  # zieleń zostaje zielona także w fioletowym świetle lasu
		m.surface_set_material(i, mat)
	return m


# --- Klocki ------------------------------------------------------------------------------------------------

## Mniej ścianek niż w szkicu: bryły są małe i widać je z kilku metrów.
func _blob(part: String, at: Vector3, size: Vector3, rows: int, columns: int, rough: float, low: Color, high: Color) -> void:
	super._blob(part, at, size, maxi(5, int(rows * 0.7)), maxi(6, int(columns * 0.65)), rough, low, high)


func _tube(part: String, points: Array, radii: Array, sides: int, from: Color, to: Color, smooth := 4, lying := false) -> void:
	super._tube(part, points, radii, maxi(5, int(sides * 0.7)), from, to, maxi(2, int(smooth * 0.6)), lying)


## Kończyna z obłą dłonią albo stopą na końcu.
func _limb(points: Array, thick: float, end: Vector3, low: Color, high: Color) -> void:
	_tube("paint", points, [thick * 1.25, thick, thick * 0.85] if points.size() == 3 else [thick * 1.2, thick], 9, low, high, 5)
	_blob("paint", points[-1], end, 8, 12, 0.03, low, high)


## Gruby liść: wygięty, z jasnym nerwem. `dir` to kierunek wzrostu, `face` strona, w którą patrzy wierzch.
func _leaf(at: Vector3, dir: Vector3, face: Vector3, long: float, wide: float, bend: float, low: Color, high: Color) -> void:
	dir = dir.normalized()
	var side := dir.cross(face).normalized()
	var up := side.cross(dir).normalized()
	_grid("paint", 6, 6, func(i: int, u: float) -> Array:
		var t := 1.0 - i / 5.0
		var a := u * TAU
		var w := wide * pow(sin(PI * pow(lerpf(0.05, 1.0, t), 0.72)), 0.8) if t < 1.0 else 0.0
		var spine := at + dir * long * t - up * bend * long * t * t
		var c := low.lerp(high, clampf(0.35 + 0.5 * t + 0.35 * pow(absf(sin(a)), 6.0), 0.0, 1.0))
		if sin(a) < -0.05:  # spód liścia
			c = UNDER.lerp(UNDER * 0.45, 1.0 - t)
		c.a = lerpf(0.6, 1.0, t)
		return [spine + side * cos(a) * w + up * (sin(a) * wide * 0.13 - 0.25 * wide * cos(a) * cos(a) * (w / maxf(wide, 0.001))), c, Vector2.ZERO])


func _tuft_of_moss(at: Vector3, r: float, low := Color(0.03, 0.14, 0.12), high := SEA_LIGHT) -> void:
	for k in 4:
		var a := k * 2.4 + at.x * 7.0
		var off := Vector3(cos(a), 0.25, sin(a)) * r * (0.55 if k > 0 else 0.0)
		_blob("paint", at + off, Vector3.ONE * r * _rng.randf_range(0.6, 0.85), 7, 10, 0.12, low, high)


func _twig(from: Vector3, dir: Vector3, long: float, leaves: int) -> void:
	dir = dir.normalized()
	var side := dir.cross(Vector3.BACK).normalized()
	var kink := from + dir * long * 0.5 + side * long * 0.09
	var tip := from + dir * long - side * long * 0.05 + Vector3(0, long * 0.1, 0)
	_tube("paint", [from, kink, tip], [0.034, 0.026, 0.012], 7, BARK_DEEP, BARK, 4)
	for k in leaves:
		var t := lerpf(0.45, 1.0, (k + 1.0) / leaves)
		var p := from.lerp(kink, t * 2.0) if t < 0.5 else kink.lerp(tip, t * 2.0 - 1.0)
		var s := 1.0 if k % 2 == 0 else -1.0
		_leaf(p, dir * 0.6 + side * s + Vector3(0, 0.25, 0), Vector3.UP, 0.17, 0.06, 0.3, GREEN, GREEN_LIGHT)


# --- Postać ------------------------------------------------------------------------------------------------

func _draw(who: String, p: Dictionary) -> void:
	var f: Dictionary = SHAPES[who]
	var sing: float = p.get("sing", 0.0)
	var fear: float = p.get("fear", 0.0)
	var step: float = p.get("step", 0.0)
	# Te same bryły w każdej pozie: czego nie widać, zapada się w punkt. Dzięki temu pozy dają się mieszać.
	var full: bool = p.has("full")
	var awake := 1.0 if full else (1.0 - smoothstep(0.4, 0.6, sing)) * (1.0 - float(p.get("blink", 0.0)))
	var shut := 1.0 if full else smoothstep(0.4, 0.6, sing)
	var old := who == "elder"
	var tall: float = float(f["tall"]) * (1.0 + 0.05 * sing - 0.3 * fear)
	var wide: float = float(f["wide"]) * (1.0 + 0.14 * fear)
	var skin: Color = f["skin"]
	var deep: Color = f["deep"]
	var face_t: float = f["face"]
	var size := wide / 0.38
	var hunch := (0.32 if old else 0.0) * (1.0 - 0.6 * sing)  # dziadek pochyla się do przodu
	var bent := func(t: float) -> float: return hunch * t * t - 0.05 * smoothstep(0.75, 1.0, t)
	_blob("paint", Vector3(0, tall * 0.5, bent.call(0.5) as float), Vector3(wide * 0.66, tall * 0.44, wide * 0.62), 14, 20, 0.0, Color(0.02, 0.03, 0.02), Color(0.07, 0.07, 0.04))
	# Płaszcz to skóra grzyba: pierwsza połowa obwodu wierzch, druga połowa blaszki od środka.
	var gap := func(t: float) -> float:
		var around := exp(-pow((t - face_t) / 0.17, 2.0))
		return lerpf(0.1 + (0.78 if old else 0.6) * around + 0.7 * sing * (1.0 - t) * smoothstep(0.0, 0.25, t), 0.03 + (0.55 if old else 0.36) * around, fear)
	var ribs := 9.0
	var skin_at := func(t: float, a: float) -> Vector3:
		var shape := lerpf(wide * (1.06 if not old else 1.0), wide * 0.75, smoothstep(0.0, 0.55, t)) * sqrt(maxf(1.0 - pow(maxf(t - 0.52, 0.0) / 0.48, 2.3), 0.0)) + 0.012
		if old:
			shape *= 1.0 + 0.16 * sin(PI * t) * (0.5 - 0.5 * sin(a))  # garb z tyłu
		var lump := 0.045 * sin(a * 3.0 + t * 5.0) + 0.03 * sin(a * ribs) * (1.0 - smoothstep(0.0, 0.5, t))
		var r := shape * (1.0 + lump) + 0.16 * sing * size * absf(cos(a)) * sin(PI * minf(t * 1.6, 1.0))
		return Vector3(cos(a) * r, 0.09 + tall * t, sin(a) * r + (bent.call(t) as float))
	_grid("paint", 20, 64, func(i: int, u: float) -> Array:
		var t := 1.0 - i / 19.0
		var lining := u > 0.5
		var q := (1.0 - u) * 2.0 if lining else u * 2.0
		var open: float = gap.call(t)
		var a := PI * 0.5 + open + q * (TAU - 2.0 * open)
		var at: Vector3 = skin_at.call(t, a)
		var hem := 1.0 - smoothstep(0.0, 0.14, t)
		at.y += 0.035 * hem * size * (sin(a * 7.0 + 1.0) + 0.6 * sin(a * 13.0))
		at.z -= 0.09 * absf(step) * hem * (0.5 - 0.5 * sin(a))
		if lining:
			at -= Vector3(cos(a), 0, sin(a)) * 0.038 * size + Vector3(0, 0.02, 0)
			var blade := 0.5 + 0.5 * sin(a * 15.0)
			return [at, GILL_DEEP.lerp(GILL, blade), Vector2.ZERO]
		# Spokojna skóra: ciemny dół, jaśniejszy czub, miękkie fałdy. Wzór robią warstwy liści i mchu, nie plamy.
		var c := deep.lerp(skin, clampf(0.4 + 0.65 * t + 0.22 * sin(a * ribs), 0.0, 1.0))
		c = c.lerp(GILL, smoothstep(0.045, 0.0, minf(q, 1.0 - q)))
		c.a = lerpf(1.0, 0.7, hem)
		return [at, c, Vector2.ZERO], false)
	# Jeden krzywy czub wyrasta z płaszcza: zaczyna się w jego wnętrzu, tą samą grubością i kolorem, więc nie ma linii łączenia.
	var peak := Vector3(0, 0.09 + tall * 0.97, bent.call(0.97) as float)
	var line := [Vector3(0, 0.09 + tall * 0.8, bent.call(0.8) as float), peak - Vector3(0, 0.02 * size, 0)]
	for q: Vector3 in f["tuft"]:
		var up := q * Vector3(1.0, 1.0 + 0.35 * sing, 1.0)
		line.append(peak + up.lerp(Vector3(q.x * 0.8, -0.1 * size - q.y * 0.4, -0.3 * size), fear * 0.85))
	if not old:
		_tube("paint", line, [wide * 0.6, 0.2 * size, 0.135 * size, 0.075 * size, 0.02 * size], 16, skin, skin.lerp(GREEN_LIGHT, 0.12), 7)
	var tip: Vector3 = line[-1]
	var tip_dir := (tip - (line[-2] as Vector3)).normalized()
	# Twarz: świecące oczy w cieniu, przy śpiewie zamknięte.
	var eye_y := 0.09 + tall * face_t
	var front := wide * 0.6 + (bent.call(face_t) as float) + 0.012 * fear
	for s: float in [-1.0, 1.0]:
		var eye := Vector3(float(f["gap"]) * s, eye_y, front)
		var r: float = f["eye"]
		_tube("glow", [eye + Vector3(-r * 0.85, -r * 0.15, 0.015) * shut, eye + Vector3(0, r * 0.4, 0.035) * shut, eye + Vector3(r * 0.85, -r * 0.15, 0.015) * shut], [0.012 * shut, 0.016 * shut, 0.012 * shut], 5, Color.WHITE, Color.WHITE, 4)
		# Oko: przy mrugnięciu spłaszcza się w kreskę, przy śpiewie znika.
		var lid := maxf(awake, 0.0 if shut > 0.5 else 0.1)
		var seen := 0.0 if shut > 0.5 and not full else 1.0
		_blob("glow", eye, Vector3(r * seen, r * 1.2 * lid, r * 0.48 * seen), 10, 16, 0.0, Color.WHITE, Color.WHITE)
		_blob("paint", eye + Vector3(0.022 * fear, -r * 0.1 * lid, r * 0.36 * seen), Vector3(r * 0.5 * seen, r * 0.68 * lid, r * 0.25 * seen) * (1.0 - 0.35 * fear), 8, 12, 0.0, INK, INK)
		if old:  # zmęczone, mądre powieki
			_blob("paint", eye + Vector3(0, r * lerpf(0.1, 0.72, lid), r * 0.1), Vector3(r * 1.12, r * 0.55, r * 0.6) * seen, 8, 14, 0.05, deep, skin)
		var hand := Vector3((wide * 0.26 + 0.3 * sing * size) * s, 0.09 + tall * (0.36 + 0.08 * sing), wide * 0.88 + (bent.call(0.36) as float) - 0.08 * sing)
		if old and s > 0.0:  # ręka na lasce
			hand = Vector3(wide * 0.86, 0.09 + tall * 0.5, wide * 0.95)
		hand = hand.lerp(Vector3(wide * 0.2 * s, 0.09 + tall * 0.42, wide * 0.9), smoothstep(0.4, 0.6, fear))
		_limb([Vector3(wide * 0.36 * s, 0.09 + tall * 0.42, 0.1 * size), hand - Vector3(0, 0, 0.03)], 0.04 * size, Vector3(0.062, 0.055, 0.055) * minf(size, 1.4), BARK_DEEP, BARK)
		_limb([Vector3(wide * 0.27 * s, 0.2, 0), Vector3(wide * 0.3 * s, 0.05, 0.07 + 0.17 * step * s)], 0.052 * size, Vector3(0.09, 0.052, 0.13) * minf(size, 1.5), BARK_DEEP, BARK)
	# Usta widać tylko przy śpiewie.
	_blob("glow", Vector3(0, eye_y - tall * 0.13, front + 0.005), Vector3(0.045, 0.06, 0.03) * minf(size, 1.4) * shut, 9, 12, 0.0, Color.WHITE, Color.WHITE)
	var on := func(t: float, a: float, out := 0.0) -> Vector3:
		return (skin_at.call(t, a) as Vector3) + Vector3(cos(a), 0, sin(a)) * out
	# Zachodzące na siebie warstwy liści albo płatów mchu; twarz zostaje odsłonięta.
	var layers := func(rows: Array, low: Color, high: Color, droop: float) -> void:
		for row in rows.size():
			var e: Array = rows[row]  # [wysokość, ile, długość, szerokość]
			var clear := 0.42 + 0.35 * sing * (1.0 - float(e[0])) + (0.55 if absf(float(e[0]) - face_t) < 0.2 else 0.0)
			for k in int(e[1]):
				var a := PI * 0.5 + clear + (k + 0.5 * (row % 2)) / float(e[1]) * (TAU - 2.0 * clear)
				var tone := _rng.randf_range(0.0, 0.35) + 0.3 * row / maxf(rows.size() - 1.0, 1.0)
				_leaf(on.call(e[0], a, 0.012), Vector3(cos(a) * droop, -1.0, sin(a) * droop), Vector3(cos(a), 0.3, sin(a)), float(e[2]) * _rng.randf_range(0.88, 1.12), e[3], -0.12, low.lerp(high, tone * 0.5), low.lerp(high, 0.45 + tone))
	match who:
		"moss":  # trzy poduchy mchu jedna nad drugą i mech spływający z czuba
			layers.call([[0.26, 9, 0.27, 0.17], [0.47, 8, 0.27, 0.17], [0.68, 7, 0.26, 0.16]], SEA_DEEP, SEA_LIGHT, 0.32)
			for e: Array in [[0.92, 0.6], [0.9, 2.4], [0.93, 4.4], [0.84, 3.5], [0.84, 5.6], [0.14, 0.3], [0.13, 2.8], [0.12, 4.7]]:
				_tuft_of_moss(on.call(e[0], e[1], -0.02), _rng.randf_range(0.09, 0.13))
			for k in 4:
				_tuft_of_moss((line[2] as Vector3).lerp(line[4], k / 3.2) + Vector3(0, 0.05, -0.03), 0.075 - 0.01 * k)
		"twig":  # skóra jak kora, liście tylko na gałązkach i przy dole
			layers.call([[0.2, 9, 0.2, 0.07]], OLIVE_SKIN_DEEP, BUSH_LIGHT, 0.35)
			for e: Array in [[0.86, 4.2, 0.55, 5], [0.78, 5.2, 0.48, 4], [0.66, 4.75, 0.4, 4], [0.8, 3.5, 0.32, 3]]:
				var a: float = e[1]
				_twig(on.call(e[0], a, -0.03), Vector3(cos(a) * 0.7, 1.0 - 1.1 * fear, sin(a) * 0.7), e[2], e[3])
			_twig(tip - tip_dir * 0.05, tip_dir + Vector3(0, 0.5, 0), 0.2, 3)
			for k in 3:
				_leaf((line[1] as Vector3).lerp(line[3], k / 3.0), Vector3(0.7 * sin(k * 2.4), 0.2, -0.8), Vector3.UP, 0.17, 0.06, 0.4, BUSH, BUSH_LIGHT)
		"leafy":  # wielkie liście w trzech warstwach, te same wspinają się po czubie
			layers.call([[0.26, 10, 0.32, 0.12], [0.47, 9, 0.31, 0.12], [0.7, 8, 0.28, 0.11]], EMERALD_DEEP, EMERALD_LIGHT, 0.42)
			for k in 6:
				var a := PI * 1.5 + (k - 2.5) * 0.75
				_leaf(on.call(0.93, a, 0.0), Vector3(cos(a) * 0.7, -0.75, sin(a) * 0.7), Vector3(cos(a), 0.4, sin(a)), 0.24, 0.1, -0.1, EMERALD, EMERALD_LIGHT)
			for k in 4:
				var s := 1.0 if k % 2 == 0 else -1.0
				_leaf((line[1] as Vector3).lerp(line[3], 0.25 + k * 0.22), Vector3(0.5 * s, -0.4, -0.6), Vector3.UP, 0.19, 0.075, 0.25, EMERALD, EMERALD_LIGHT)
			_leaf(tip, tip_dir + Vector3(0.2, 0.2, 0), Vector3.UP, 0.32, 0.11, 0.5, EMERALD, EMERALD_LIGHT)
			_leaf(tip, tip_dir + Vector3(-0.5, 0.5, 0.3), Vector3.UP, 0.22, 0.08, 0.4, EMERALD, EMERALD_LIGHT)
		"sprout":
			layers.call([[0.24, 8, 0.17, 0.085], [0.45, 7, 0.16, 0.08]], Color(0.22, 0.36, 0.05), Color(0.85, 1.0, 0.25), 0.4)
			for s: float in [-1.0, 1.0]:
				_leaf(tip, Vector3(s, 0.45 - 0.5 * fear, 0.1), Vector3.UP, 0.24, 0.1, 0.35, GREEN, GREEN_LIGHT)
		"elder":
			layers.call([[0.24, 13, 0.4, 0.15], [0.42, 12, 0.4, 0.15], [0.6, 11, 0.38, 0.14], [0.78, 9, 0.36, 0.14]], Color(0.03, 0.12, 0.04), BUSH_LIGHT, 0.5)
			# Zamiast czapki korona krzaka: krzywa, rozrośnięta, najszersza u góry; kaptur znika w liściach.
			var root := Vector3(0, 0.09 + tall * 0.86, bent.call(0.86) as float)
			var crown := 1.0 - 0.35 * fear
			for k in 9:
				var a := k * 2.4 + 0.5
				var spread := lerpf(0.35, 0.95, fposmod(k * 0.62, 1.0))
				var dir := Vector3(cos(a) * spread + 0.18, 1.0 * crown, sin(a) * spread * 0.8 - 0.15)
				_twig(root + Vector3(cos(a), 0, sin(a)) * 0.2, dir, (0.62 + 0.3 * fposmod(k * 0.37, 1.0)) * crown, 5)
			for ring in 4:
				var lift: float = [0.02, 0.22, 0.42, 0.56][ring] * crown
				var wide_at: float = [0.34, 0.5, 0.56, 0.3][ring]
				var many: int = [9, 12, 12, 7][ring]
				for k in many:
					var a := (k + 0.5 * (ring % 2)) * TAU / many
					var at := root + Vector3(cos(a) * wide_at + 0.16 * lift, lift + 0.05 * sin(a * 3.0), sin(a) * wide_at * 0.85 - 0.06)
					_leaf(at, Vector3(cos(a), -0.25 + 0.42 * ring + 0.3 * sin(k * 2.7), sin(a)), Vector3(cos(a) * 0.3, 1.0, sin(a) * 0.3), _rng.randf_range(0.26, 0.38), 0.13, 0.3, Color(0.04, 0.15, 0.05).lerp(BUSH, 0.3 * ring), BUSH.lerp(BUSH_LIGHT, _rng.randf_range(0.2, 0.9)))
			_blob("paint", root + Vector3(0.04, 0.26 * crown, -0.06), Vector3(0.44, 0.4 * crown, 0.38), 12, 18, 0.12, Color(0.02, 0.07, 0.03), BUSH * 0.7)
			for e: Array in [[0.2, 0.6], [0.16, 2.6], [0.13, 4.7]]:
				_tuft_of_moss(on.call(e[0], e[1], 0.0), _rng.randf_range(0.12, 0.17), Color(0.05, 0.13, 0.05), BUSH_LIGHT)
			# Mech zwisa z brzegu kaptura po obu stronach twarzy, a nie jak broda pod oczami.
			for s: float in [-1.0, 1.0]:
				for k in 5:
					var t := face_t + 0.16 - 0.065 * k
					var open: float = gap.call(t)
					var from: Vector3 = on.call(t, PI * 0.5 - s * (open + 0.2), 0.03)
					var long := (0.62 - 0.07 * k + 0.1 * sin(k * 2.9 + s)) * (1.0 - 0.45 * fear)
					_tube("paint", [from + Vector3(0, 0.04, -0.02), from + Vector3(0.1 * s, -long * 0.5, 0.05), from + Vector3(0.09 * s + 0.03 * sin(k * 1.7), -long, 0.02)], [0.05, 0.058, 0.01], 8, BUSH, Color(0.55, 0.62, 0.3), 5)
			# Laska to żywy, zwinięty pęd; ze strachu chowa ją pod liście.
			var cane := 1.0 if full else 1.0 - smoothstep(0.4, 0.6, fear)
			var nook := Vector3(0, tall * 0.4, 0)
			var x := wide * 0.9
			var z := wide * 1.02
			var way := [Vector3(x + 0.1, 0.0, z + 0.05), Vector3(x - 0.05, 0.45, z), Vector3(x + 0.06, 0.95, z), Vector3(x + 0.0, 1.35, z)]
			var thick := [0.055, 0.05, 0.045, 0.042]
			for k in 13:
				var t := k / 12.0
				var a := PI - t * TAU * 1.4
				way.append(Vector3(x + 0.17, 1.5, z) + Vector3(cos(a), sin(a), 0.0) * 0.17 * lerpf(1.0, 0.2, t))
				thick.append(lerpf(0.042, 0.016, t))
			for k in way.size():
				way[k] = nook.lerp(way[k], cane)
				thick[k] *= cane
			_tube("paint", way, thick, 7, BARK, BUSH_LIGHT, 4)
			for e: Array in [[1, 1.0], [2, -1.0], [3, -1.0]]:
				_leaf(way[e[0]], Vector3(float(e[1]) * 0.8, 0.5, 0.2), Vector3.UP, 0.2 * cane, 0.07 * cane, 0.4, BUSH, BUSH_LIGHT)
