extends "res://scripts/fx/forest_flora.gd"
## Kształty olbrzymów nowego lasu (przyjęte przez autora 2026-12-27): dzisiejszy Towercap, pięć krzywych, Tiercap
## (co szósty) i rzadki Stiltcap (1-2 na mapę). Ozdoby trzonu i nici zwisające z kapeluszy. Używa ich ForestMushrooms.
## Miejsca i wysokości bierze z ForestGiants.places(). Wzorcowy olbrzym ma 30 m, trzon 2,1 m i kapelusz 12 m promienia.

const Giants := preload("res://scripts/fx/forest_giants.gd")
const H := 30.0
const R := 2.1
const FORMS := ["old", "arc", "wave", "lean", "twins", "fork"]
const SPECIES := ["tiers", "stilts"]
## Co który olbrzym jest nowego gatunku.
const RARE := 6
const CAP := 12.0
const HANG_FAR := 90.0

const MOON := Color(0.42, 0.38, 0.6)
const MOON_DEEP := Color(0.13, 0.1, 0.27)
const PEARL := Color("d8d0ff")
const PEARL_DEEP := Color("5a4a98")
const OLIVE := Color(0.8, 0.78, 0.4)
const OLIVE_DEEP := Color(0.28, 0.28, 0.2)
const LIME := Color("c8e070")
const LIME_DEEP := Color("4a6a2a")
const SKIN := Color(0.4, 0.31, 0.66)
const SKIN_DEEP := Color(0.1, 0.07, 0.22)

static var _built := {}
## Koniec trzonu (w metrach wzorca) i dodatkowe kapelusze: rodzaj -> [[punkt, skala kapelusza, przechył], ...]
static var _tips := {}
## Osie trzonów we wzorcu: rodzaj -> [[[punkt, promień], ...], ...]. Z nich jest kolizja i miejsca półek.
static var _axes := {}
var _kind := ""


## Siatka jednej sylwetki. `kind` to forma Towercapa albo gatunek.
static func shape(kind: String) -> ArrayMesh:
	if not _built.has(kind):
		var g = new()
		g._rng.seed = Seeds.derive(8, "giant_" + kind)
		g._kind = kind
		_axes[kind] = []
		g.call("_" + kind)
		_built[kind] = g._finish(kind)
	return _built[kind]


static func tips(kind: String) -> Array:
	shape(kind)
	return _tips.get(kind, [])


# --- Trzony ------------------------------------------------------------------------------------------------

## Oś trzonu przez punkty. Zwraca [punkty, ramy] od stopy w górę.
static func spine(points: Array, steps: int, planted := false) -> Array:
	var line: Array[Vector3] = []
	for i in points.size() - 1:
		for k in steps:
			line.append((points[i] as Vector3).cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, points.size() - 1)], k / float(steps)))
	line.append(points[-1])
	var frames := []
	var side := Vector3.RIGHT
	for i in line.size():
		var d := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		if planted:  # stopa leży płasko na ziemi, dopiero wyżej trzon się wygina
			d = Vector3.UP.lerp(d, smoothstep(0.02, 0.2, i / float(line.size() - 1))).normalized()
		side = (side - d * side.dot(d)).normalized()
		frames.append([side, side.cross(d).normalized()])
	return [line, frames]


## Trzon: `radius(t)` w metrach, `skin(t, kąt)` to wypukłość (1 = gładko). Stopa rozlewa się korzeniami.
func _stalk(points: Array, radius: Callable, skin: Callable, light: Color, dark: Color, sides := 18, steps := 6, foot := 1.0) -> void:
	var made := spine(points, steps, foot > 0.0)
	var line: Array = made[0]
	var frames: Array = made[1]
	var axis := []
	for k in 9:
		var q := roundi(k / 8.0 * (line.size() - 1))
		axis.append([line[q], float(radius.call(q / float(line.size() - 1)))])
	(_axes[_kind] as Array).append(axis)
	line.reverse()
	frames.reverse()
	var n := line.size()
	var ph := _rng.randf_range(0, TAU)
	_grid("paint", n + 1, sides, func(i: int, u: float) -> Array:
		var k := maxi(i - 1, 0)  # pierwszy wiersz zamyka czubek
		var t := 1.0 - k / float(n - 1)
		var a := u * TAU
		var low := 1.0 - smoothstep(0.0, 0.14, t)
		var bump: float = skin.call(t, a)
		var r: float = float(radius.call(t)) * bump * (1.0 + foot * low * low * (1.15 + 0.45 * sin(a * 5.0 + ph)))
		if i == 0:
			r = 0.0
		var out: Vector3 = (frames[k][0] as Vector3) * cos(a) + (frames[k][1] as Vector3) * sin(a)
		# Kolor idzie za bryłą: grzbiety jasne, rowki ciemne.
		var c := dark.lerp(light, clampf(0.35 + (bump - 1.0) * 3.0 + 0.25 * smoothstep(0.0, 0.3, t), 0.0, 1.0))
		c.a = lerpf(0.45, 1.0, clampf(0.55 + (bump - 1.0) * 3.0, 0.0, 1.0)) * lerpf(1.0, 0.55, smoothstep(0.86, 1.0, t))
		return [(line[k] as Vector3) + out * r, c, Vector2(u, t)])


static func _taper(from: float, mid: float, to: float) -> Callable:
	return func(t: float) -> float: return lerpf(lerpf(from, mid, smoothstep(0.0, 0.5, t)), to, smoothstep(0.5, 1.0, t))


## Grube bruzdy skręcone wokół trzonu.
static func _twisted(ribs: int, turns: float, deep: float) -> Callable:
	return func(t: float, a: float) -> float:
		return 1.0 + deep * (pow(0.5 + 0.5 * sin(a * ribs + t * turns * TAU), 0.8) - 0.5)


## Gruba, jasna wić owinięta wokół trzonu, na wpół w niego wrośnięta; ku górze coraz cieńsza.
func _vine(points: Array, radius: Callable, turns: float, thick: float) -> void:
	var made := spine(points, 9, true)
	var line: Array = made[0]
	var way := []
	var radii := []
	var from := int(line.size() * 0.03)
	var to := int(line.size() * 0.88)
	for i in range(from, to):
		var t := i / float(line.size() - 1)
		var a := t * turns * TAU
		var out: Vector3 = (made[1][i][0] as Vector3) * cos(a) + (made[1][i][1] as Vector3) * sin(a)
		var k := (i - from) / float(to - from - 1)
		way.append((line[i] as Vector3) + out * float(radius.call(t)) * lerpf(1.35, 1.02, smoothstep(0.0, 0.12, t)))
		radii.append(thick * lerpf(1.25, 0.45, k) * smoothstep(0.0, 0.04, k + 0.015) * smoothstep(1.0, 0.95, k))
	_tube("paint", way, radii, 7, Color(0.5, 0.32, 0.78), Color(1.0, 0.8, 1.15), 1)


## Szerokie, malowane, jaśniejsze bruzdy i kilka wielkich, obłych guzów.
static func _painted(ribs: int, turns: float, list: Array) -> Callable:
	return func(t: float, a: float) -> float:
		var out := 1.0 + 0.2 * (smoothstep(0.25, 0.75, 0.5 + 0.5 * sin(a * ribs + t * turns * TAU)) - 0.5)
		for c: Array in list:
			var d := Vector2((t - float(c[0])) * H / (R * 1.9), angle_difference(a, float(c[1])) * 0.9)
			out += float(c[2]) * exp(-d.length_squared() * 1.5)
		return out


## Falbana wokół trzonu na wysokości `t`: gruby, falisty, opadający płat. Szeroka pod kapeluszem to przyjęty kołnierz.
func _skirt(points: Array, t: float, inner: float, outer: float, drop: float, waves: int, light: Color, dark: Color) -> void:
	var made := spine(points, 9)
	var line: Array = made[0]
	var k := clampi(roundi(t * (line.size() - 1)), 1, line.size() - 2)
	var at: Vector3 = line[k]
	var x: Vector3 = made[1][k][0]
	var z: Vector3 = made[1][k][1]
	var y := z.cross(x).normalized()
	if y.y < 0.0:
		y = -y
	var ph := _rng.randf_range(0, TAU)
	var profile := [Vector2(0.0, 0.35), Vector2(0.25, 0.28), Vector2(0.7, 0.02), Vector2(1.0, -0.75), Vector2(1.02, -1.0), Vector2(0.9, -1.0), Vector2(0.55, -0.45), Vector2(0.0, -0.3)]
	_grid("paint", 9, 24, func(i: int, u: float) -> Array:
		var p := _on(profile, i / 8.0)
		var a := u * TAU
		var fold := sin(a * waves + ph)
		var r := lerpf(inner * 0.9, outer * (1.0 + 0.09 * fold), p.x)
		var c := dark.lerp(light, clampf(0.35 + 0.45 * p.x + 0.25 * fold * p.x, 0.0, 1.0))
		c.a = 1.0 if i < 6 else 0.5
		return [at + (x * cos(a) + z * sin(a)) * r + y * (p.y * drop + 0.16 * drop * fold * p.x), c, Vector2(u, 0.5)])


## Kilka zwisających kołnierzy: [wysokość, wielkość].
static func _collars(list: Array) -> Callable:
	return func(t: float, a: float) -> float:
		var out := 1.0 + 0.04 * sin(a * 5.0)
		for c: Array in list:
			var d := t - float(c[0]) - 0.008 * sin(a * 3.0 + float(c[0]) * 30.0)
			out += float(c[1]) * (exp(-pow(d / 0.012, 2.0)) if d < 0.0 else exp(-pow(d / 0.045, 2.0)))
		return out


## Jaśniejszy, ciepły fiolet samych ozdób: ten sam kolor na wszystkich odmianach.
const TRIM := Color(0.62, 0.45, 0.85)


## Łuk: trzon odchodzi daleko w bok i wraca pod kapelusz. Wokół niego wije się jedna gruba listwa.
func _arc() -> void:
	var axis := [Vector3(0, -0.6, 0), Vector3(3.4, 4.5, 0.3), Vector3(8.6, 11, 1.0), Vector3(10.4, 18, 1.2), Vector3(7.0, 25.5, 0.6), Vector3(0, H + 0.6, 0)]
	_stalk(axis, _taper(2.0, 1.65, 1.4), _painted(6, 0.2, []), SKIN, SKIN_DEEP, 18, 6)
	_vine(axis, _taper(2.0, 1.65, 1.4), 4.6, 0.72)
	_skirt(axis, 0.92, 1.4, 3.3, 0.9, 5, SKIN, SKIN_DEEP)
	_tips["arc"] = [[Vector3(0, H, 0), 1.0, Vector2(0.32, 0.0)]]


## Litera S z falbaną z trzech fałd w połowie wysokości.
func _wave() -> void:
	var axis := [Vector3(0, -0.6, 0), Vector3(-3.6, 4.5, 0), Vector3(-5.0, 9, 0.8), Vector3(-2.6, 13.5, 1.4), Vector3(2.8, 17.5, 1.2), Vector3(5.4, 22, 0.6), Vector3(4.0, 26.5, 0), Vector3(0, H + 0.6, 0)]
	_stalk(axis, _taper(2.0, 1.7, 1.45), _painted(6, 0.3, []), SKIN, SKIN_DEEP, 18, 5)
	for k in 3:
		_skirt(axis, 0.36 + 0.055 * k, 1.6, 3.6 - 0.55 * k, 1.5, 6, TRIM, SKIN_DEEP)
	_skirt(axis, 0.93, 1.35, 3.2, 0.9, 5, SKIN, SKIN_DEEP)
	_tips["wave"] = [[Vector3(0, H, 0), 1.0, Vector2(-0.22, 0.12)]]


## Pochylony: gruba stopa w miejscu olbrzyma, kapelusz 6 m obok. Szerokie jasne bruzdy i trzy obłe guzy.
func _lean() -> void:
	var axis := [Vector3(0, -0.6, 0), Vector3(-1.4, 4, 0), Vector3(-0.6, 9, 0), Vector3(2.4, 17, 0.4), Vector3(5.0, 24, 0.3), Vector3(6.0, H + 0.6, 0)]
	_stalk(axis, _taper(2.5, 1.8, 1.35), _painted(5, 0.55, [[0.2, 0.2, 0.42], [0.42, 2.8, 0.34], [0.62, -0.9, 0.3]]), TRIM, SKIN_DEEP, 20, 6)
	_skirt(axis, 0.92, 1.25, 3.2, 0.9, 5, SKIN, SKIN_DEEP)
	_tips["lean"] = [[Vector3(6.0, H, 0), 1.0, Vector2(0.38, 0.0)]]


## Dwa trzony splecione jak lina, u góry i u dołu zrośnięte. Jaśniejszy oplata ciemniejszy.
func _twins() -> void:
	for n in 2:
		var points := []
		for k in 9:
			var t := k / 8.0
			var a := n * PI + t * TAU * 1.15
			var wide := 1.1 + 1.5 * sin(PI * t)
			points.append(Vector3(cos(a) * wide, lerpf(-0.6, H + 0.4, t), sin(a) * wide))
		_stalk(points, _taper(1.45, 1.2, 1.0) if n == 0 else _taper(1.2, 1.0, 0.95), _twisted(4, 0.5, 0.2), SKIN if n == 0 else TRIM, SKIN_DEEP, 12, 4, 0.8)
	_skirt([Vector3(0, 0, 0), Vector3(0, H * 0.5, 0), Vector3(0, H + 0.6, 0)], 0.91, 1.7, 3.6, 0.9, 5, SKIN, SKIN_DEEP)
	_tips["twins"] = [[Vector3(0, H, 0), 1.0, Vector2(0.1, -0.16)]]


## Rozwidlony: jeden trzon dzieli się w grubym zgrubieniu. Obie gałęzie idą od ziemi tą samą drogą, więc nie ma szwu;
## mniejsza jest do rozwidlenia schowana w większej.
func _fork() -> void:
	var main := [Vector3(0, -0.6, 0), Vector3(0.8, 5, 0), Vector3(0.5, 10.5, 0), Vector3(-1.8, 16, 0.3), Vector3(-2.8, 23, 0.2), Vector3(0, H + 0.6, 0)]
	var branch := [Vector3(0, -0.6, 0), Vector3(0.8, 5, 0), Vector3(0.7, 10.5, 0), Vector3(3.2, 14.4, 0.4), Vector3(7.0, 17.0, 0.9), Vector3(8.6, 20.8, 1.0)]
	var swell := func(t: float) -> float: return lerpf(2.4, 1.35, smoothstep(0.0, 1.0, t)) + 0.75 * exp(-pow((t - 0.38) / 0.1, 2.0))
	_stalk(main, swell, _painted(6, 0.25, []), SKIN, SKIN_DEEP, 18, 6)
	_stalk(branch, func(t: float) -> float: return lerpf(1.7, 0.85, smoothstep(0.35, 1.0, t)) + 0.35 * exp(-pow((t - 0.52) / 0.09, 2.0)), _painted(6, 0.25, []), SKIN, SKIN_DEEP, 18, 6, 0.01)
	_skirt(main, 0.92, 1.3, 3.2, 0.9, 5, SKIN, SKIN_DEEP)
	_skirt(branch, 0.93, 0.85, 1.8, 0.5, 5, SKIN, SKIN_DEEP)
	_tips["fork"] = [[Vector3(0, H, 0), 1.0, Vector2(-0.18, 0.0)], [Vector3(8.6, 20.4, 1.0), 0.46, Vector2(0.3, 0.1)]]


# --- Nowe gatunki ------------------------------------------------------------------------------------------

## Talerze Tiercapa: [wysokość, promień, kierunek przechyłu, przesunięcie w bok].
const TIERS := [[13.2, 6.0, 0.0, 1.7], [21.2, 8.6, 2.6, 2.4], [29.6, 4.8, 5.0, 0.9]]


## Tiercap: trzy talerze w dużych odstępach, każdy przesunięty i przechylony w inną stronę; między nimi widać trzon.
func _tiers() -> void:
	var axis := [Vector3(0, -0.6, 0), Vector3(-1.6, 6, 0.6), Vector3(1.0, 12.5, 1.4), Vector3(1.8, 18.5, -0.6), Vector3(-1.6, 24.5, -0.8), Vector3(0, H + 1.0, 0)]
	_stalk(axis, _taper(1.9, 1.35, 0.7), _twisted(4, 2.0, 0.3), MOON * 0.6, MOON_DEEP, 16, 5)
	for d: Array in TIERS:
		var y: float = d[0]
		var r: float = d[1]
		var at := _along(axis, y) + Vector3(sin(d[2] + 0.6), 0, cos(d[2] + 0.6)) * float(d[3])
		var lean := Basis(Vector3(cos(d[2]), 0, sin(d[2])), 0.2)
		var ph := float(d[2])
		var edge := func(a: float) -> float: return 1.0 + 0.09 * sin(a * 3.0 + ph) + 0.05 * sin(a * 7.0)
		var top := [Vector2(0.0, 0.2), Vector2(0.4, 0.17), Vector2(0.8, 0.06), Vector2(1.0, -0.06), Vector2(0.97, -0.17)]
		_grid("paint", 7, 24, func(i: int, u: float) -> Array:
			var p := _on(top, i / 6.0)
			var a := u * TAU
			var k: float = lerpf(1.0, edge.call(a), p.x)
			var c := MOON.lerp(MOON_DEEP, 0.75 * smoothstep(0.1, 0.7, 0.5 + 0.5 * sin(p.x * 17.0)) * (1.0 - smoothstep(0.85, 0.95, p.x)))
			return [at + lean * (Vector3(cos(a) * p.x * k, p.y - 0.05 * p.x * sin(a * 7.0), sin(a) * p.x * k) * r), c, Vector2(u, 0.5)])
		var ribs := 18
		_grid("glow", 4, ribs * 2, func(i: int, u: float) -> Array:
			var q := 1.0 - i / 3.0
			var a := u * TAU
			var k: float = lerpf(1.0, edge.call(a), q)
			var lift := 0.05 if i > 0 and roundi(u * ribs * 2.0) % 2 == 1 else 0.0
			return [at + lean * (Vector3(cos(a) * 0.97 * q * k, -0.17 - 0.12 * (1.0 - q) + lift - 0.05 * q * sin(a * 7.0), sin(a) * 0.97 * q * k) * r), Color.WHITE, Vector2(u * ribs, q)], false)
		# Krople na brzegu każdego talerza.
		for k in (0 if y < 15.0 else 7 if r > 6.0 else 5):  # najniższy talerz bez kropli, żeby nic nie wisiało nad głową
			var a := k * TAU / (7.0 if r > 6.0 else 5.0) + ph
			_strand(at + lean * (Vector3(cos(a), -0.15, sin(a)) * r * 0.93 * (edge.call(a) as float)), _rng.randf_range(0.9, 1.9), 0.3, 0.0)


static func _along(axis: Array, y: float) -> Vector3:
	var line: Array = spine(axis, 8)[0]
	for i in line.size() - 1:
		if (line[i + 1] as Vector3).y >= y:
			return (line[i] as Vector3).lerp(line[i + 1], (y - line[i].y) / maxf(line[i + 1].y - line[i].y, 0.01))
	return line[-1]


## Stiltcap: wielka kula na czterech wygiętych nogach, pod którą da się przejść. Świecą pory od spodu.
func _stilts() -> void:
	var middle := Vector3(0, 21.5, 0)
	for k in 4:
		var a := k * TAU / 4.0 + _rng.randf_range(-0.25, 0.25)
		var out := Vector3(cos(a), 0, sin(a))
		var side := out.cross(Vector3.UP)
		var far := _rng.randf_range(4.4, 5.8)
		_stalk([out * far - Vector3(0, 0.7, 0), out * (far + 1.0) + side * 0.6 + Vector3(0, 4.5, 0), out * (far - 0.4) + side * 1.4 + Vector3(0, 10.0, 0), out * 2.6 + side * 0.6 + Vector3(0, 14.5, 0), out * 1.4 + Vector3(0, 18.0, 0)],
			_taper(0.95, 0.8, 1.5), _collars([[0.3 + 0.08 * k, 0.45], [0.62, 0.4]]), OLIVE, OLIVE_DEEP, 12, 5, 0.9)
	# Lampion: grube, skręcone żebra, a między nimi od spodu świecą długie szczeliny. Żadnych plamek, które udają oczy.
	var ribs := 11
	var ball := func(n: Vector3) -> Vector3:
		return n * Vector3(9.0, 6.8, 9.0) * (1.0 + 0.05 * sin(n.x * 4.0 + 1.0) + 0.04 * sin(n.z * 5.0))
	_grid("paint", 23, ribs * 6, func(i: int, u: float) -> Array:
		var e := PI * i / 22.0
		var a := u * TAU + 0.5 * cos(e)
		var n := Vector3(sin(e) * cos(a), cos(e), sin(e) * sin(a))
		var rib := pow(0.5 + 0.5 * cos(u * TAU * ribs), 0.6)
		var c := OLIVE_DEEP.lerp(OLIVE, clampf(0.75 * rib + 0.35 * n.y, 0.0, 1.0))
		c.a = lerpf(0.5, 1.0, rib)
		return [middle + (ball.call(n) as Vector3) * lerpf(0.9, 1.03, rib), c, Vector2(u, 0.5)])
	_grid("glow", 15, ribs * 6, func(i: int, u: float) -> Array:
		var e := lerpf(PI * 0.5, PI, i / 14.0)
		var a := u * TAU + 0.5 * cos(e)
		var n := Vector3(sin(e) * cos(a), cos(e), sin(e) * sin(a))
		var slit := smoothstep(0.0, 0.25, i / 14.0)
		return [middle + (ball.call(n) as Vector3) * lerpf(0.86, 0.955, slit), Color.WHITE, Vector2(0.0, lerpf(0.35, 1.0, slit))])
	for k in 6:  # woreczki zarodników
		var a := k * TAU / 6.0 + 0.4
		var n := Vector3(cos(a) * 0.72, -0.69, sin(a) * 0.72)
		_strand(middle + (ball.call(n) as Vector3) * 0.98, _rng.randf_range(1.6, 3.4), 0.24, 0.62)


# --- Zwisy -------------------------------------------------------------------------------------------------

## Miękko wygięta nić: gruba u nasady, zwęża się i kończy obłą kroplą. `sack` > 0: na końcu woreczek tej wielkości.
## `sag` to wygięcie w bok (m). COLOR.a = jak mocno kołysze się to miejsce.
func _strand(from: Vector3, long: float, thick: float, sack: float, sag := Vector3.ZERO) -> void:
	var drop := maxf(sack, thick * 1.25)
	var rows := 11
	_grid("hang", rows, 6, func(i: int, u: float) -> Array:
		var t := i / float(rows - 1)
		var a := u * TAU
		var y := -long * minf(t / 0.6, 1.0)
		var r := thick * (0.42 + 1.9 * pow(1.0 - minf(t / 0.6, 1.0), 2.2))
		if t > 0.6:
			var k := (t - 0.6) / 0.4
			y = -long - drop * 3.0 * (1.0 - pow(1.0 - k, 1.5))
			r = lerpf(thick * 0.42, drop, smoothstep(0.0, 0.7, k)) * sqrt(maxf(1.0 - pow(k, 6.0), 0.0))
		var q := clampf(-y / long, 0.0, 1.2)
		return [from + sag * (sin(q * PI * 0.85) + 0.35 * sin(q * TAU)) + Vector3(cos(a) * r, y, sin(a) * r), Color(1, 1, 1, t * t), Vector2(0.0, lerpf(0.55, 1.0, t))], false)


## Zwisy Towercapa w układzie kapelusza (promień 12 m): jeden pęk przy brzegu, 3-5 nici różnej długości.
static func cap_hang(variant: int) -> ArrayMesh:
	var key := "hang%d" % variant
	if not _built.has(key):
		var g = new()
		g._rng.seed = Seeds.derive(8, key)
		var line: Array = Giants.TOWER_CAPS[variant]
		var rim: Vector2 = line[-1]
		var lean := Basis(Vector3.RIGHT, Giants.TOWER_LOOK[variant][0])
		var middle := 0.7 + variant * 1.9
		for k in [4, 3, 5, 4][variant]:
			var a: float = middle + (k - 1.5) * 0.11 + g._rng.randf_range(-0.02, 0.02)
			var r: float = 0.93 - 0.05 * (k % 2)
			var side: Vector3 = Vector3(-sin(a), 0, cos(a)) * g._rng.randf_range(0.35, 0.8) * (1.0 if k % 2 == 0 else -1.0)
			g._strand(lean * (Vector3(cos(a) * r, lerpf(0.0, rim.y, r) + 0.02, sin(a) * r) * CAP), [3.2, 6.2, 4.4, 2.2, 5.2][k] * g._rng.randf_range(0.9, 1.15), 0.26, 0.0, side)
		_built[key] = g._finish("cap")
	return _built[key]


# --- Składanie ---------------------------------------------------------------------------------------------

func _finish(kind: String) -> ArrayMesh:
	var hang: Array = _parts.get("hang", [])
	_parts.erase("hang")
	var mesh_out := _commit("giant")
	for i in mesh_out.get_surface_count():
		mesh_out.surface_set_material(i, _skin(kind, mesh_out.surface_get_material(i).shader == GLOW, 0.0))
	if not hang.is_empty():
		_parts = {"paint": [], "glow": hang}
		var extra := _commit("giant")
		mesh_out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, extra.surface_get_arrays(0))
		mesh_out.surface_set_material(mesh_out.get_surface_count() - 1, _skin(kind, true, 0.55))
	return mesh_out


func _init() -> void:
	_parts["hang"] = []


static func _skin(kind: String, glow: bool, hang: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = GLOW if glow else PAINT
	if not glow:
		m.set_shader_parameter("paint_size", 4.0)
		m.set_shader_parameter("paint", 0.25)
		m.set_shader_parameter("land", 0.15 if kind in SPECIES else 0.55)
		m.set_shader_parameter("grain", 0.0 if kind in SPECIES else 0.6)
		return m
	m.set_shader_parameter("wave", 0.0)
	m.set_shader_parameter("hang", hang)
	var colors: Array = {"tiers": [PEARL, PEARL_DEEP, 0.8], "stilts": [LIME, LIME_DEEP, 0.95]}.get(kind, [Color(0.45, 0.93, 0.92), Color(0.12, 0.5, 0.6), 1.0])
	m.set_shader_parameter("bright", colors[0])
	m.set_shader_parameter("deep", colors[1])
	m.set_shader_parameter("glow", colors[2])
	return m


# --- Wybór i ustawienie ------------------------------------------------------------------------------------

## Dobiera rodzaj każdemu olbrzymowi i ustawia go tak, żeby kapelusze się rozmijały. Dopisuje do opisu:
## "kind", "axes" (osie trzonów w świecie: [[punkt, promień], ...]) i "spores" ([punkt, promień], skąd lecą zarodniki).
static func arrange(at: Array[Dictionary], terrain: ForestTerrain, level_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(level_seed, "giant_shapes")
	var big: Array[Dictionary] = []
	for g in at:
		if not g["bell"]:
			big.append(g)
	for g in _flat_spots(big, terrain, rng.randi_range(1, 2)):
		g["kind"] = "stilts"
	var used := {}
	for i in big.size():
		var g := big[i]
		if g.has("kind"):
			continue
		if i % RARE == 3:
			g["kind"] = "tiers"
			continue
		# Najrzadszy w okolicy kształt, a przy remisie najrzadszy na mapie: sąsiedzi się różnią.
		var best := ""
		var least := INF
		for form: String in FORMS:
			var score := float(used.get(form, 0)) * 0.1 + rng.randf() * 0.05
			for other in big:
				if other.get("kind", "") == form and (other["base"] as Vector3).distance_to(g["base"]) < 45.0:
					score += 1.0
			if score < least:
				least = score
				best = form
		g["kind"] = best
		used[best] = int(used.get(best, 0)) + 1
	_part(big)
	for g in big:
		var f := frame(g)
		var wide := f.basis.x.length()
		if g["kind"] == "old":
			var x := Giants.transforms(g)
			var line := []
			for k in 9:
				var h := float(g["height"]) * k / 8.0
				line.append([Giants.on_stem(g, h, Vector3.ZERO), float(g["stem"]) * Giants._radius(Giants.TOWER_STEM, k / 8.0) * 0.85 if k < 7 else float(g["stem"]) * 0.75])
			g["axes"] = [line]
			g["spores"] = [x[1].origin, g["radius"]]
			continue
		shape(g["kind"])
		var world := []
		for axis: Array in _axes[g["kind"]]:
			var line := []
			for q: Array in axis:
				line.append([f * (q[0] as Vector3), float(q[1]) * wide])
			world.append(line)
		g["axes"] = world
		match g["kind"]:
			"tiers":
				g["spores"] = [f * Vector3(0, 20.5, 0), 8.0 * wide]
			"stilts":
				g["spores"] = [f * Vector3(0, 15.0, 0), 5.0 * wide]
			_:
				g["spores"] = [caps(g)[0].origin, g["radius"]]


## Stiltcap ma cztery nogi szeroko rozstawione, więc staje tylko na płaskim i z dala od jaskiń.
static func _flat_spots(big: Array[Dictionary], terrain: ForestTerrain, count: int) -> Array[Dictionary]:
	var list := []
	for g in big:
		var b: Vector3 = g["base"]
		if terrain.cave_at(b.x, b.z, 14.0) >= 0 or terrain.canyon_info(b.x, b.z).x < terrain.canyon_floor_half + terrain.canyon_wall + 9.0:
			continue
		var worst := 0.0
		for k in 8:
			var q := Vector2(b.x, b.z) + Vector2.from_angle(k * TAU / 8.0) * 6.0
			worst = maxf(worst, absf(terrain.mesh_height_at(q.x, q.y) - b.y))
		list.append([worst, g])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var out: Array[Dictionary] = []
	for e: Array in list:
		if e[0] > 1.6 and not out.is_empty():
			break
		if out.all(func(o: Dictionary) -> bool: return (o["base"] as Vector3).distance_to(e[1]["base"]) > 70.0):
			out.append(e[1])
		if out.size() == count:
			break
	return out


## Bryły kapeluszy jednego olbrzyma: [układ, odmiana profilu z ForestGiants.TOWER_CAPS].
static func solids(g: Dictionary) -> Array:
	var kind: String = g["kind"]
	if kind == "old":
		return [[Giants._cap_frame(g), g["variant"]]]
	var f := frame(g)
	if kind == "tiers":
		var out := []
		for d: Array in TIERS:
			out.append([f * Transform3D(Basis(Vector3(cos(d[2]), 0, sin(d[2])), 0.2).scaled(Vector3.ONE * float(d[1])), Vector3(sin(d[2] + 0.6) * float(d[3]), d[0], cos(d[2] + 0.6) * float(d[3]))), 1])
		return out
	if kind == "stilts":
		var ball := Transform3D(Basis.from_scale(Vector3(8.8, 11.0, 8.8)), Vector3(0, 21.5, 0))
		return [[f * ball, 0], [f * ball * Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO), 0]]
	var out := []
	for t in caps(g):
		out.append([t * Transform3D(Basis(Vector3.RIGHT, Giants.TOWER_LOOK[g["variant"]][0]), Vector3.ZERO), g["variant"]])
	return out


## Ile punktów jednego olbrzyma leży w kapeluszach drugiego (0 = rozmijają się).
static func overlap(a: Dictionary, b: Dictionary) -> int:
	return _hits(solids(a), solids(b), 1 << 30)


static func _hits(a: Array, b: Array, enough: int) -> int:
	var hits := 0
	for x: Array in a:
		for y: Array in b:
			var fx: Transform3D = x[0]
			var fy: Transform3D = y[0]
			if fx.origin.distance_to(fy.origin) > (fx.basis.x.length() + fy.basis.x.length()) * 1.15:
				continue
			hits += Giants._inside(fx, x[1], fy, y[1], enough - hits)
			if hits < enough:
				hits += Giants._inside(fy, y[1], fx, x[1], enough - hits)
			if hits >= enough:
				return hits
	return hits


## Obraca olbrzymy, aż kapelusze się rozminą; jeśli to nie wystarczy, zwęża je. Miejsca i wysokości bez zmian.
static func _part(big: Array[Dictionary]) -> void:
	var near: Array[PackedInt32Array] = []
	var solid := []
	for i in big.size():
		var list := PackedInt32Array()
		for j in big.size():
			var gap := Vector2(big[i]["base"].x - big[j]["base"].x, big[i]["base"].z - big[j]["base"].z).length()
			if j != i and gap < (float(big[i]["radius"]) + float(big[j]["radius"])) * 1.1 + 14.0:
				list.append(j)
		near.append(list)
		solid.append(solids(big[i]))
	for turn in 3:
		var clean := true
		for i in big.size():
			var g := big[i]
			var spin: float = g["spin"]
			var best := 1 << 30
			var best_spin := spin
			for k in 10:
				g["spin"] = spin + TAU * k / 10.0
				var mine := solids(g) if k > 0 else solid[i] as Array
				var hits := 0
				for j in near[i]:
					hits += _hits(mine, solid[j], best - hits)
					if hits >= best:
						break
				if hits < best:
					best = hits
					best_spin = g["spin"]
					solid[i] = mine
				if best == 0:
					break
			g["spin"] = best_spin
			clean = clean and best == 0
		if clean:
			return
	for i in big.size():
		for j in near[i]:
			if j > i:
				continue
			for k: int in ([i, j] if float(big[i]["radius"]) < float(big[j]["radius"]) else [j, i]):
				var least := maxf(float(big[k]["radius"]) * 0.65, 6.0)
				while float(big[k]["radius"]) > least and _hits(solid[i], solid[j], 1) > 0:
					big[k]["radius"] = float(big[k]["radius"]) * 0.93
					solid[k] = solids(big[k])


## Układ całego grzyba we wzorcu: metry wzorca -> świat. Stopa stoi tam, gdzie dziś.
static func frame(g: Dictionary) -> Transform3D:
	var pair := Giants.transforms(g)
	var turn := pair[1].basis.orthonormalized()
	var wide: float = float(g["radius"]) / CAP if g["kind"] in SPECIES else float(g["stem"]) / R
	return Transform3D(turn * Basis.from_scale(Vector3(wide, float(g["height"]) / H, wide)), g["base"])


## Kapelusze jednego Towercapa w świecie. Skala kapelusza jest równa we wszystkich osiach.
static func caps(g: Dictionary) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var f := frame(g)
	var turn := f.basis.orthonormalized()
	for tip: Array in tips(g["kind"]):
		var lean := Basis.from_euler(Vector3(tip[2].y, 0, -tip[2].x))
		out.append(Transform3D(turn * lean * Basis.from_scale(Vector3.ONE * float(g["radius"]) * float(tip[1])), f * (tip[0] as Vector3)))
	return out


## Cały las: kawałki mapy jak w ForestGiants.build(). Bellcapy bez zmian.
static func forest(at: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.name = "NewGiants"
	var bells: Array[Dictionary] = []
	var groups := {}
	for g in at:
		if g["bell"]:
			bells.append(g)
			continue
		var base: Vector3 = g["base"]
		var where := Vector2i(floori(base.x / Giants.CHUNK), floori(base.z / Giants.CHUNK))
		if g["kind"] == "old":
			var pair := Giants.transforms(g)
			_into(groups, ["old_stem", g["variant"], where], pair[0])
			_into(groups, ["cap", g["variant"], where], pair[1])
			continue
		_into(groups, ["body", g["kind"], where], frame(g))
		if g["kind"] in SPECIES:
			continue
		for t in caps(g):
			_into(groups, ["cap", g["variant"], where], t)
			_into(groups, ["hang", g["variant"], where], t * Transform3D(Basis.from_scale(Vector3.ONE / CAP), Vector3.ZERO))
	var meshes := {}
	for key: Array in groups:
		var list: Array[Transform3D] = []
		list.assign(groups[key])
		var made := [key[0], key[1]]
		if not meshes.has(made):
			match key[0]:
				"body": meshes[made] = shape(key[1])
				"cap": meshes[made] = Giants.cap_mesh(false, key[1])
				"old_stem": meshes[made] = Giants.stem_mesh(false, key[1])
				_: meshes[made] = cap_hang(key[1])
		var m: Mesh = meshes[made]
		Giants._add_group(root, m, list)
		if key[0] == "hang":
			var mmi := root.get_child(-1) as MultiMeshInstance3D
			mmi.name = "Hang%d" % root.get_child_count()
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_end = HANG_FAR + Giants.CHUNK * 0.7  # liczone od środka kawałka mapy
	root.add_child(Giants.build(bells))
	return root


static func _into(groups: Dictionary, key: Array, t: Transform3D) -> void:
	if not groups.has(key):
		groups[key] = []
	groups[key].append(t)
