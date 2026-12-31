extends RefCounted
## Rośliny, głazy i półki lasu w nowym wyglądzie (krok 4 z docs/Las_nowy_styl_plan.md, przyjęte 2026-12-27).
## ForestDetails stawia je zamiast starych detali, gdy las ma nowy wygląd.
## Mało, a duże i obłe: 9 rodzajów zamiast 15. 4a: boczniak z nitkami, półka schodów, złamany trzon;
## 4b: średni grzyb, spirala, trawa, liście, krzew z bulwami, głaz, kłoda, Glowcapy. Bez twarzy, bez zieleni wachlarzy.
## Rośliny ziemi rosną w +Y od (0, 0, 0), ścienne w +Z od ściany (jak w DetailGen, którego nie ruszam).

const PAINT := preload("res://art/materials/forest_giant.gdshader")
const GLOW := preload("res://art/materials/forest_gills.gdshader")
const VARIANTS := 4
const CHUNK := 48.0
const WALL := ["shelf", "stair"]

const AMBER := Color("c8742e")
const AMBER_DEEP := Color("6a3424")
const AMBER_GLOW := Color("ffb84a")
const TEAL := Color("3fa890")
const TEAL_DEEP := Color("1a5a5c")
const VIOLET := Color("6a55a8")
const VIOLET_DEEP := Color("2a1d52")
const TAN := Color("d09a62")
const TAN_DEEP := Color("7a4a48")
const MOSS := Color("2a7a68")
const STONE := Color("5e4e88")
const STONE_DEEP := Color("241a44")

## Zagajniki: kilka rodzajów razem, żeby mapa nie była pusta, a między nimi było gdzie odpocząć wzrokowi.
const GROVES := 135
## Skład zagajnika: [najmniej, najwięcej, od środka (m), do (m), skala].
const GROVE := {
	"midcap": [2, 3, 0.0, 3.2, Vector2(0.9, 1.9)],
	"curl": [0, 2, 1.5, 4.5, Vector2(0.9, 1.6)],
	"leaves": [3, 5, 1.0, 5.0, Vector2(1.0, 2.0)],
	"bulbs": [0, 1, 2.0, 5.0, Vector2(0.9, 1.5)],
	"boulder": [0, 1, 2.5, 5.5, Vector2(0.8, 1.7)],
	"glowcap": [2, 4, 1.0, 5.5, Vector2(1.0, 1.8)],
	"grass": [12, 20, 0.8, 7.0, Vector2(0.9, 1.7)],
}
## Poza zagajnikami: [liczba miejsc, sztuk w miejscu, promień kępy, skala, największe nachylenie, w kanionie?]
const GROUND := {
	"boulder": [60, Vector2i(1, 3), 3.5, Vector2(0.7, 1.9), 0.55, true],
	"grass": [190, Vector2i(5, 9), 3.0, Vector2(0.9, 1.7), 0.4, true],
	"glowcap": [60, Vector2i(1, 3), 1.8, Vector2(1.0, 1.8), 0.4, true],
	"trunk": [24, Vector2i(1, 1), 0.0, Vector2(0.85, 1.35), 0.25, false],
	"stump": [22, Vector2i(1, 1), 0.0, Vector2(0.85, 1.5), 0.3, false],
}
const KINDS := ["midcap", "curl", "leaves", "bulbs", "boulder", "trunk", "grass", "glowcap", "stump", "shelf", "stair"]
const FAR := {"grass": 46.0, "glowcap": 80.0}

static var _cache := {}

var _parts := {"paint": [], "glow": []}
var _rng := RandomNumberGenerator.new()


static func mesh(kind: String, variant: int) -> ArrayMesh:
	var key := "%s#%d" % [kind, variant]
	if not _cache.has(key):
		var g = new()
		g._rng.seed = Seeds.derive(3, "flora_" + kind, variant)
		g.call("_" + kind, variant)
		_cache[key] = g._commit(kind)
	return _cache[key]


# --- Rodzaje ------------------------------------------------------------------------------------------

## Boczniak: jedna wielka, gruba półka i jedna lub dwie mniejsze. Zawsze z nitkami (stopień schodów nigdy), a od spodu ma
## grubą nasadę, która rozlewa się po skale albo trzonie.
func _shelf(variant: int) -> void:
	var tiers := [[Vector3(0, 0, 0), 1.0]]
	tiers.append([Vector3(0.75 if variant % 2 == 0 else -0.75, -0.6, 0), 0.62])
	if variant > 1:
		tiers.append([Vector3(-0.5 if variant % 2 == 0 else 0.6, 0.6, 0), 0.5])
	for t: Array in tiers:
		var at: Vector3 = t[0]
		var r: float = t[1]
		_bracket(at, r, 0.36)
		_root(at, r)
		for k in (3 if r > 0.9 else 2):
			var side := (k - 1.0) if r > 0.9 else (k * 2.0 - 1.0) * 0.6
			var from := at + Vector3(side * 0.42 * r, -0.32, (0.64 - 0.1 * absf(side)) * r)
			var long := _rng.randf_range(0.7, 1.5) * lerpf(0.5, 1.0, r)
			_tube("glow", [from, from + Vector3(0.03, -long * 0.5, 0.05), from + Vector3(0, -long, 0)], [0.036, 0.03, 0.022], 6, AMBER_GLOW, AMBER_GLOW)
			_blob("glow", from + Vector3(0, -long, 0), Vector3(0.08, 0.11, 0.08) * lerpf(0.75, 1.0, r), 6, 8, 0.0, AMBER_GLOW, AMBER_GLOW)


## Nasada pod półką: szeroka przy ścianie, zwęża się ku przodowi.
func _root(at: Vector3, r: float) -> void:
	_blob("paint", at + Vector3(0, -0.42 * r - 0.1, 0.0), Vector3(0.62 * r, 0.62 * r, 0.42 * r), 8, 14, 0.1, SHELF_DARK, SHELF_TOP)


## Półka schodów: ten sam blat co Shelfcap (y = 0, kolizja bez zmian), za to gruby, szeroki, z jasnym bursztynowym brzegiem.
func _stair(_variant: int) -> void:
	_bracket(Vector3(0, -0.02, 0), 1.18, 0.5, true)
	_root(Vector3(0, -0.12, 0), 1.1)


# Kolory wierzchołków są liniowe: te same liczby co w sRGB dawały w słońcu wyblakły róż.
const SHELF_TOP := Color(0.15, 0.065, 0.12)
const SHELF_DARK := Color(0.05, 0.022, 0.05)


func _bracket(at: Vector3, r: float, thick: float, flat := false) -> void:
	var ph := _rng.randf_range(0, TAU)
	var bend := func(a: float, k: float) -> float: return 1.0 + (0.12 * sin(a * 2.0 + ph) + 0.08 * sin(a * 3.0 + ph * 2.0)) * k
	var top := [Vector2(0.0, 0.0 if flat else 0.26), Vector2(0.45, 0.0 if flat else 0.22), Vector2(0.8, 0.0 if flat else 0.1), Vector2(0.95, -0.05), Vector2(1.03, -0.45), Vector2(0.97, -0.95)]
	var rim: Vector2 = top[-1]
	_grid("paint", 11, 26, func(i: int, u: float) -> Array:
		var p := _on(top, i / 10.0)
		var a := u * TAU
		var k: float = bend.call(a, p.x)
		var c := SHELF_TOP.lerp(SHELF_DARK, clampf(0.7 - 0.6 * smoothstep(0.1, 0.8, p.x) + 0.25 * sin(p.x * 13.0), 0.0, 1.0))
		c = c.lerp(Color(1.0, 0.4, 0.04) if flat else Color(0.5, 0.16, 0.04), (1.0 if flat else 0.7) * smoothstep(0.86, 0.95, p.x))
		return [at + Vector3(cos(a) * p.x * k * r, p.y * thick * (r if p.y > 0.0 else 1.0), sin(a) * p.x * k * r * 0.95 + 0.12 * r), c, Vector2.ZERO])
	_grid("glow", 4, 26, func(i: int, u: float) -> Array:
		var q := 1.0 - i / 3.0
		var a := u * TAU
		var k: float = bend.call(a, rim.x)
		return [at + Vector3(cos(a) * rim.x * q * k * r, rim.y * thick - 0.12 * thick * (1.0 - q), sin(a) * rim.x * q * k * r * 0.95 + 0.12 * r), Color.WHITE, Vector2(u * 14.0, 0.35 + 0.65 * q)], false)


## Średni grzyb: krzywy, gruby trzon i ciężki morski kapelusz, bez świecenia. Mały towarzysz obok.
func _midcap(variant: int) -> void:
	_shroom(Vector3.ZERO, _rng.randf_range(1.3, 1.9), _rng.randf_range(0.75, 0.95), variant)
	if variant != 1:
		var a := _rng.randf_range(0, TAU)
		_shroom(Vector3(cos(a), 0, sin(a)) * 0.85, _rng.randf_range(0.6, 0.9), _rng.randf_range(0.4, 0.5), variant + 1)


func _shroom(at: Vector3, h: float, r: float, variant: int) -> void:
	var lean := Vector2.from_angle(_rng.randf_range(0, TAU)) * h * 0.16
	_tube("paint", [at + Vector3(0, -0.2, 0), at + Vector3(-lean.x * 0.7, h * 0.4, -lean.y * 0.7), at + Vector3(lean.x, h, lean.y)], [r * 0.42, r * 0.25, r * 0.24], 12, TAN_DEEP, TAN)
	var tall: float = [0.62, 0.5, 0.8, 0.56][variant % 4]
	var line := [Vector2(0.0, tall), Vector2(0.4, tall * 0.94), Vector2(0.78, tall * 0.6), Vector2(1.0, 0.12), Vector2(1.03, -0.06), Vector2(0.9, -0.14), Vector2(0.4, 0.0), Vector2(0.0, 0.05)]
	var ph := _rng.randf_range(0, TAU)
	var tip := Basis(Vector3(lean.y, 0, -lean.x).normalized(), 0.22)
	_grid("paint", 13, 22, func(i: int, u: float) -> Array:
		var p := _on(line, i / 12.0)
		var a := u * TAU
		var k := 1.0 + 0.07 * p.x * sin(a * 2.0 + ph)
		var under := smoothstep(0.7, 0.85, i / 12.0)
		var spot := smoothstep(0.55, 0.75, 0.5 + 0.5 * sin(a * 2.0 + ph) * sin(p.x * 5.0 + ph))
		var c := TEAL.lerp(TEAL_DEEP, 0.7 * smoothstep(0.5, 1.0, p.x)).lerp(Color("86d8b8"), spot * 0.45 * (1.0 - under)).lerp(Color("8f7088"), under * 0.8)
		c.a = 1.0 - 0.55 * under
		return [at + Vector3(lean.x, h - 0.04, lean.y) + tip * Vector3(cos(a) * p.x * k * r, p.y * r, sin(a) * p.x * k * r), c, Vector2.ZERO])


## Spirala: gruba zwinięta łodyga, mocna ciemna plama w kadrze.
func _curl(variant: int) -> void:
	for n in (1 if variant < 2 else 2):
		var turn := Basis(Vector3.UP, _rng.randf_range(0, TAU))
		var h := _rng.randf_range(1.6, 2.4) * (1.0 if n == 0 else 0.55)
		var size := h * 0.3
		var points := [Vector3(0, -0.2, 0), Vector3(-0.12 * h, h * 0.4, 0), Vector3(-0.1 * h, h * 0.8, 0)]
		var center := Vector3(-0.1 * h + size, h * 0.95, 0)
		for k in 15:
			var t := k / 14.0
			var a := PI - t * TAU * 1.45
			points.append(center + Vector3(cos(a), sin(a), 0.0) * size * lerpf(1.0, 0.16, t) + Vector3(0, 0, t * 0.1))
		var line := []
		var radii := []
		var off := Vector3(0.5, 0, 0.3) * n
		for k in points.size():
			line.append(turn * (points[k] as Vector3) + off)
			radii.append(h * lerpf(0.105, 0.035, pow(k / float(points.size() - 1), 0.8)))
		_tube("paint", line, radii, 9, VIOLET_DEEP, Color("7a52b8"), 3)


## Trawa: kilka szerokich, krótkich, wygiętych źdźbeł.
func _grass(_variant: int) -> void:
	for k in 7:
		var a := k * 2.4 + _rng.randf_range(-0.4, 0.4)
		var out := Vector3(cos(a), 0, sin(a))
		var h := _rng.randf_range(0.45, 0.85)
		_blade(out * 0.1, out, h, 0.105, VIOLET_DEEP, Color("8a72d0"), 0.55)


## Szerokie, mięsiste liście w rozecie.
func _leaves(variant: int) -> void:
	var n := 5 + variant % 2
	for k in n:
		var a := TAU * k / n + _rng.randf_range(-0.25, 0.25)
		var out := Vector3(cos(a), 0, sin(a))
		_blade(out * 0.1, out, _rng.randf_range(0.9, 1.3), 0.27, TEAL_DEEP, Color("4a8a90"), 0.95)


## Krzew: kopczyk wtopiony w ziemię i 3-5 bulw bardzo różnej wielkości, wyrastających z różnych stron.
func _bulbs(variant: int) -> void:
	var ph := _rng.randf_range(0, TAU)
	var line := [Vector2(0.0, 0.52), Vector2(0.35, 0.47), Vector2(0.62, 0.3), Vector2(0.9, 0.12), Vector2(1.3, 0.0), Vector2(1.7, -0.14)]
	_grid("paint", 11, 20, func(i: int, u: float) -> Array:
		var p := _on(line, i / 10.0)
		var a := u * TAU
		var arm := pow(0.5 + 0.5 * sin(a * 5.0 + ph), 1.4)  # spód rozlewa się nierównymi językami
		var rr := p.x * (1.0 + (0.3 * arm - 0.2) * smoothstep(0.5, 1.2, p.x))
		return [Vector3(cos(a) * rr, p.y + 0.08 * arm * smoothstep(0.6, 1.0, p.x), sin(a) * rr), VIOLET_DEEP.lerp(Color("7a64b4"), smoothstep(-0.05, 0.5, p.y)), Vector2.ZERO])
	var sizes := [0.46, 0.17, 0.3, 0.12, 0.22]
	for k in 3 + variant % 3:
		var a := ph + k * 2.4
		var r: float = sizes[k] * _rng.randf_range(0.9, 1.15)
		var out := Vector3(cos(a), 0, sin(a))
		var at: Vector3 = out * [0.42, 0.75, 0.6, 0.95, 0.3][k] + Vector3(0, [0.62, 0.42, 0.36, 0.24, 0.75][k], 0)
		_tube("paint", [out * 0.15 + Vector3(0, 0.25, 0), at], [r * 0.4, r * 0.3], 7, VIOLET_DEEP, VIOLET)
		_blob("paint", at, Vector3(r, r * 1.12, r), 9, 14, 0.04, Color("6a3a88"), Color("e0a0d4"))


## Głaz: prosta, obła bryła z łatą mchu od góry.
func _boulder(variant: int) -> void:
	var size := [Vector3(1.1, 0.75, 0.9), Vector3(0.9, 1.05, 0.8), Vector3(1.35, 0.6, 1.0), Vector3(0.8, 0.8, 0.75)][variant % 4] as Vector3
	_stone(Vector3(0, size.y * 0.35, 0), size)
	if variant % 2 == 0:
		_stone(Vector3(size.x * 0.95, size.y * 0.12, 0.3), size * 0.5)


func _stone(at: Vector3, size: Vector3) -> void:
	var ph := Vector3(_rng.randf_range(0, 9), _rng.randf_range(0, 9), _rng.randf_range(0, 9))
	var cuts := []
	for f in 7:
		cuts.append(Vector3(sin(ph.x + f * 2.1), 0.75 * sin(ph.y + f * 1.7) + 0.2, cos(ph.z + f * 2.6)).normalized())
	_grid("paint", 15, 26, func(i: int, u: float) -> Array:
		var e := PI * i / 14.0
		var n := Vector3(sin(e) * cos(u * TAU), cos(e), sin(e) * sin(u * TAU))
		# Kilka wyraźnych ścięć: bryła o płaskich bokach, a nie ziemniak.
		var k := 1.0
		var face := n
		for cut: Vector3 in cuts:
			var reach := 0.8 / maxf(n.dot(cut), 0.05)
			if reach < k:
				k = reach
				face = cut
		var patch := face.y + 0.3 * sin(u * TAU * 2.0 + ph.x) + 0.16 * sin(u * TAU * 5.0 + ph.y)
		var moss := smoothstep(0.3, 0.36, patch) * smoothstep(-0.1, 0.1, n.y)
		var c := STONE_DEEP.lerp(Color(0.4, 0.33, 0.66), smoothstep(-0.35, 0.8, face.y)).lerp(Color(0.03, 0.4, 0.27), moss)
		c.a = lerpf(0.45, 1.0, smoothstep(-0.7, 0.1, n.y))
		return [at + n * size * k, c, Vector2.ZERO])


## Kłoda: zwalony olbrzym. Wygięty trzon z bruzdami, na jednym końcu resztka kapelusza z blaszkami, na drugim jasne,
## puste złamanie. Kolizja jak dziś: 7 x 1,3 m.
func _trunk(variant: int) -> void:
	var bow := _rng.randf_range(0.45, 0.75) * (1.0 if variant % 2 == 0 else -1.0)
	var ph := _rng.randf_range(0, TAU)
	# [położenie wzdłuż (0..1), promień, jasność wnętrza: 1 = jasny brzeg złamania, -1 = ciemny środek]
	var rows := [[0.16, 0.0, -1.0], [0.14, 0.4, -1.0], [0.05, 0.5, -0.4], [0.0, 0.56, 1.0], [-0.01, 0.68, 1.0], [0.02, 0.76, 0.0], [0.1, 0.7, 0.0], [0.2, 0.64, 0.0],
		[0.32, 0.6, 0.0], [0.45, 0.58, 0.0], [0.58, 0.57, 0.0], [0.7, 0.57, 0.0], [0.82, 0.58, 0.0], [0.93, 0.6, 0.0], [1.0, 0.5, 0.0], [1.0, 0.0, 0.0]]
	var spine := func(t: float) -> Vector3: return Vector3(lerpf(-3.4, 3.0, t), 0.5 + 0.18 * sin(t * PI), bow * sin(t * PI))
	_grid("paint", rows.size(), 28, func(i: int, u: float) -> Array:
		var row: Array = rows[i]
		var a := u * TAU
		var t: float = row[0]
		var ragged := 0.05 * sin(a * 3.0 + ph) + 0.03 * sin(a * 5.0) if i < 6 else 0.0
		var groove := 0.5 + 0.5 * sin(a * 8.0 + 0.8 * sin(t * 5.0 + ph))
		var out := Vector3(0, sin(a), cos(a))
		var rr: float = float(row[1]) * (1.0 + (0.09 * groove - 0.05) * (1.0 if row[2] == 0.0 else 0.0))
		var c := Color("33265e").lerp(Color("8a76be"), clampf(0.15 + 0.45 * out.y + 0.45 * groove, 0.0, 1.0)).lerp(Color("36a088"), smoothstep(0.62, 0.68, out.y + 0.22 * sin(t * 13.0 + ph)))
		if row[2] > 0.0:
			c = Color("d8c0e4")
		elif row[2] < 0.0:
			c = Color("8a6a9c").lerp(Color("120c22"), -float(row[2]))
		c.a = lerpf(0.5, 1.0, smoothstep(-0.9, -0.1, out.y))
		return [(spine.call(t + ragged) as Vector3) + out * rr, c, Vector2.ZERO])
	# Resztka kapelusza: stoi na sztorc, oderwany kawałek po jednej stronie, blaszkami w stronę trzonu.
	var tip := (spine.call(1.0) as Vector3) + Vector3(0.05, 0.25, 0)
	var line := [Vector2(0.0, 0.62), Vector2(0.55, 0.55), Vector2(1.1, 0.3), Vector2(1.45, 0.0), Vector2(1.42, -0.14)]
	var torn := func(a: float) -> float: return 1.0 - 0.5 * smoothstep(0.3, 0.9, sin(a + ph)) + 0.05 * sin(a * 5.0)
	var turn := Basis(Vector3(0, 0, 1), -PI * 0.5 + 0.25)
	_grid("paint", 9, 26, func(i: int, u: float) -> Array:
		var p := _on(line, i / 8.0)
		var a := u * TAU
		var k: float = lerpf(1.0, torn.call(a), smoothstep(0.3, 1.4, p.x))
		return [tip + turn * Vector3(cos(a) * p.x * k, p.y, sin(a) * p.x * k), Color("7a4ab0").lerp(Color("38206c"), 0.6 * smoothstep(0.7, 1.4, p.x)), Vector2.ZERO], false)
	_grid("glow", 4, 26, func(i: int, u: float) -> Array:
		var q := 1.0 - i / 3.0
		var a := u * TAU
		var k: float = lerpf(1.0, torn.call(a), smoothstep(0.3, 1.4, 1.42 * q))
		return [tip + turn * Vector3(cos(a) * 1.42 * q * k, -0.14 + 0.2 * (1.0 - q), sin(a) * 1.42 * q * k), Color.WHITE, Vector2(u * 22.0, q)], false)


## Złamany trzon olbrzyma: rozlana stopa, u góry krzywy, obły brzeg i ciemny środek.
func _stump(variant: int) -> void:
	var h: float = [3.2, 4.6, 2.4, 3.8][variant % 4]
	var lean := Vector2.from_angle(_rng.randf_range(0, TAU)) * 0.45
	var ph := _rng.randf_range(0, TAU)
	var line := [Vector2(1.5, 0.0), Vector2(1.1, 0.08), Vector2(0.86, 0.22), Vector2(0.76, 0.5), Vector2(0.74, 0.82), Vector2(0.82, 0.96), Vector2(0.72, 1.02), Vector2(0.5, 0.94), Vector2(0.34, 0.72), Vector2(0.0, 0.66)]
	_grid("paint", 22, 22, func(i: int, u: float) -> Array:
		var p := _on(line, 1.0 - i / 21.0)
		var a := u * TAU
		var foot := 1.0 - smoothstep(0.0, 0.2, p.y)
		var r := p.x * (1.0 + 0.2 * foot * sin(a * 5.0 + ph) + 0.05 * sin(a * 3.0 + ph))
		# Jedno skośne złamanie: z jednej strony wysoki kolec, z drugiej niski, nierówny brzeg.
		var spike := pow(0.5 + 0.5 * cos(a - ph), 2.2)
		var broken := smoothstep(0.45, 0.95, p.y) * (0.62 * spike - 0.2 + 0.035 * sin(a * 4.0 + ph))
		var inside := 1.0 if i < 8 else 0.0
		var c := STEM_DARK.lerp(STEM_LIGHT, clampf(0.25 + 0.6 * p.y + 0.2 * sin(a * 5.0 + ph), 0.0, 1.0)).lerp(Color("150f2a"), inside * smoothstep(0.78, 0.6, p.x)).lerp(Color("c8b0dc"), smoothstep(0.1, 0.0, absf(p.y - 0.99)) * 0.75)
		return [Vector3(cos(a) * r + lean.x * p.y * p.y, (p.y + broken) * h - 0.25, sin(a) * r + lean.y * p.y * p.y), c, Vector2.ZERO])
	_bracket_on(Vector3(lean.x * 0.3, h * 0.55, 0.72 + lean.y * 0.3), 0.55)


func _bracket_on(at: Vector3, r: float) -> void:
	_bracket(at, r, 0.2)


const STEM_LIGHT := Color("6a559c")
const STEM_DARK := Color("241a48")


## Glowcapy: kępa małych grzybków z nóżkami; świeci sam kapelusz, słabo.
func _glowcap(variant: int) -> void:
	for k in 4 + variant:
		var a := k * 2.4
		var d := 0.12 + 0.13 * k * _rng.randf_range(0.7, 1.2)
		var at := Vector3(cos(a) * d, 0, sin(a) * d)
		var h := _rng.randf_range(0.2, 0.55)
		var r := _rng.randf_range(0.13, 0.25)
		_tube("paint", [at + Vector3(0, -0.08, 0), at + Vector3(0.03, h, 0.02)], [0.035, 0.025], 6, VIOLET_DEEP, Color("b0a0d8"))
		var line := [Vector2(0.0, 0.8), Vector2(0.6, 0.66), Vector2(1.0, 0.18), Vector2(0.92, -0.08), Vector2(0.25, 0.0)]
		_grid("glow", 7, 12, func(i: int, u: float) -> Array:
			var p := _on(line, i / 6.0)
			return [at + Vector3(0.03 + cos(u * TAU) * p.x * r, h + p.y * r, 0.02 + sin(u * TAU) * p.x * r), Color.WHITE, Vector2(0.0, 0.55 + 0.45 * p.x)])


# --- Klocki ----------------------------------------------------------------------------------------------

## Punkt gładkiej krzywej przez `line` w ułamku `t`.
static func _on(line: Array, t: float) -> Vector2:
	var f := clampf(t, 0.0, 1.0) * (line.size() - 1)
	var i := mini(int(f), line.size() - 2)
	var p: Vector2 = line[i]
	return p.cubic_interpolate(line[i + 1], line[maxi(i - 1, 0)], line[mini(i + 2, line.size() - 1)], f - i)


## Siatka z wierszy i kolumn zamknięta wokół; wiersze od góry w dół. `point(wiersz, u)` -> [pozycja, kolor, UV].
## `closed`: bryła, której ścianki mają patrzeć na zewnątrz (odwraca je, gdy kształt wyszedł na lewą stronę).
func _grid(part: String, rows: int, columns: int, point: Callable, closed := true) -> void:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	var w := columns + 1
	for i in rows:
		for j in w:
			var q: Array = point.call(i, float(j) / columns)
			v.append(v[i * w] if j == columns else q[0])
			c.append(q[1])
			uv.append(q[2])
	for i in rows - 1:
		for j in columns:
			var a := i * w + j
			ix.append_array([a, a + w, a + 1, a + 1, a + w, a + w + 1])
	if closed:
		var middle := Vector3.ZERO
		for q in v:
			middle += q / v.size()
		var volume := 0.0
		for i in range(0, ix.size(), 3):
			volume += (v[ix[i]] - middle).dot((v[ix[i + 1]] - middle).cross(v[ix[i + 2]] - middle))
		if volume > 0.0:  # w Godocie przód ścianki ma kolejność zgodną z zegarem, więc dobra bryła ma tu wartość ujemną
			for i in range(0, ix.size(), 3):
				var swap := ix[i + 1]
				ix[i + 1] = ix[i + 2]
				ix[i + 2] = swap
	(_parts[part] as Array).append([v, c, uv, ix, w])


## Gruba rura przez punkty. `smooth`: ile kroków między punktami. `lying`: mech od góry (kłoda).
func _tube(part: String, points: Array, radii: Array, sides: int, from: Color, to: Color, smooth := 4, lying := false) -> void:
	var line := []
	var thick := []
	for i in points.size() - 1:
		for k in smooth:
			var t := k / float(smooth)
			line.append((points[i] as Vector3).cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, points.size() - 1)], t))
			thick.append(lerpf(radii[i], radii[i + 1], smoothstep(0.0, 1.0, t)))
	line.append(points[-1])
	thick.append(radii[-1])
	line.reverse()
	thick.reverse()
	var n := line.size()
	var side := Vector3.ZERO
	var frames := []
	for i in n:
		var d: Vector3 = ((line[mini(i + 1, n - 1)] as Vector3) - (line[maxi(i - 1, 0)] as Vector3)).normalized()
		if side == Vector3.ZERO:
			side = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		side = (side - d * side.dot(d)).normalized()
		frames.append([side, side.cross(d).normalized()])
	# Dwa dodatkowe wiersze zamykają końce obłą czapką.
	_grid(part, n + 2, sides, func(i: int, u: float) -> Array:
		var k := clampi(i - 1, 0, n - 1)
		var r: float = thick[k] if i > 0 and i <= n else 0.0
		var a := u * TAU
		var out: Vector3 = (frames[k][0] as Vector3) * cos(a) + (frames[k][1] as Vector3) * sin(a)
		var t := 1.0 - k / float(n - 1)
		var c := from.lerp(to, clampf(t + 0.12 * sin(a * 3.0), 0.0, 1.0))
		if lying:
			c = STEM_DARK.lerp(STEM_LIGHT, clampf(0.35 + 0.5 * out.y + 0.15 * sin(a * 6.0), 0.0, 1.0)).lerp(MOSS, 0.85 * smoothstep(0.55, 0.85, out.y + 0.25 * sin(t * 11.0)))
			c.a = lerpf(0.5, 1.0, smoothstep(-0.8, 0.0, out.y))
		return [(line[k] as Vector3) + out * r, c, Vector2(0.0, 1.0) if part == "glow" else Vector2.ZERO])


## Bryła: wiersze od góry; `rough` to wielkie nierówności.
func _blob(part: String, at: Vector3, size: Vector3, rows: int, columns: int, rough: float, low: Color, high: Color) -> void:
	var ph := _rng.randf_range(0, 9)
	_grid(part, rows, columns, func(i: int, u: float) -> Array:
		var e := PI * i / float(rows - 1)
		var n := Vector3(sin(e) * cos(u * TAU), cos(e), sin(e) * sin(u * TAU))
		var k := 1.0 + rough * (sin(u * TAU * 2.0 + ph) * sin(e * 2.0) + 0.5 * sin(u * TAU * 3.0 + ph * 2.0) * sin(e))
		return [at + n * size * k, low.lerp(high, 0.5 + 0.5 * n.y), Vector2(0.0, 1.0)])


## Liść albo źdźbło: spłaszczona, wygięta rura, zamknięta z obu stron, więc nie potrzebuje rysowania od tyłu.
func _blade(at: Vector3, out: Vector3, length: float, width: float, low: Color, high: Color, droop: float) -> void:
	var side := out.cross(Vector3.UP)
	var rows := 7
	_grid("paint", rows, 6, func(i: int, u: float) -> Array:
		var t := 1.0 - i / float(rows - 1)
		var a := u * TAU
		var spine := at + out * length * (0.25 * t + droop * 0.55 * t * t) + Vector3.UP * length * (t - droop * 0.55 * t * t)
		var wide := width * (sin(PI * pow(lerpf(0.12, 1.0, t), 0.75)) if t < 1.0 else 0.0)
		var up := (Vector3.UP * 0.5 - out * 0.5).normalized()
		var c := low.lerp(high, t * 0.9 + 0.1 * cos(a * 2.0))
		c.a = lerpf(0.5, 1.0, smoothstep(0.0, 0.4, t))
		return [spine + side * cos(a) * wide + up * sin(a) * wide * 0.22, c, Vector2(0.0, t)])


func _commit(kind: String) -> ArrayMesh:
	var out := ArrayMesh.new()
	for part: String in ["paint", "glow"]:
		if (_parts[part] as Array).is_empty():
			continue
		var v := PackedVector3Array()
		var c := PackedColorArray()
		var uv := PackedVector2Array()
		var ix := PackedInt32Array()
		var sums := {}
		for p: Array in _parts[part]:
			var from := v.size()
			v.append_array(p[0])
			c.append_array(p[1])
			uv.append_array(p[2])
			for i: int in p[3]:
				ix.append(from + i)
		for i in range(0, ix.size(), 3):
			var n := (v[ix[i + 2]] - v[ix[i]]).cross(v[ix[i + 1]] - v[ix[i]])
			for k in 3:
				sums[v[ix[i + k]]] = (sums.get(v[ix[i + k]], Vector3.ZERO) as Vector3) + n
		var normals := PackedVector3Array()
		for q in v:
			normals.append((sums.get(q, Vector3.UP) as Vector3).normalized())
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = c
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_INDEX] = ix
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(out.get_surface_count() - 1, _material(kind, part))
	return out


static func _material(kind: String, part: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	if part == "paint":
		m.shader = PAINT
		m.set_shader_parameter("paint_size", 1.6)
		m.set_shader_parameter("paint", 0.2 if kind in ["boulder", "trunk", "bulbs"] else 0.3)
		m.set_shader_parameter("land", {"shelf": 0.1, "stair": 0.1, "midcap": 0.2, "leaves": 0.35, "bulbs": 0.35, "boulder": 0.15, "trunk": 0.35}.get(kind, 0.55))
		m.set_shader_parameter("sway", {"grass": 0.1, "leaves": 0.07}.get(kind, 0.0))
		return m
	m.shader = GLOW
	m.set_shader_parameter("wave", 0.0)
	if kind == "trunk":
		m.set_shader_parameter("glow", 0.5)  # zwykły turkus blaszek, przygasły
	elif kind == "glowcap":
		m.set_shader_parameter("bright", Color("7fe8c8"))
		m.set_shader_parameter("deep", Color("2f8a88"))
		m.set_shader_parameter("glow", 0.9)
	else:
		m.set_shader_parameter("bright", AMBER_GLOW)
		m.set_shader_parameter("deep", AMBER)
		m.set_shader_parameter("glow", 0.9)
	return m


# --- Rozsiew -------------------------------------------------------------------------------------------------

## Miejsca wszystkich detali na mapie: rodzaj -> Array[Transform3D].
static func places(terrain: ForestTerrain, giants: Array[Dictionary], shelves: ForestShelves) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(terrain.level_seed, "forest_flora")
	var out := {}
	for kind: String in KINDS:
		out[kind] = []
	for n in GROVES:
		var center := terrain.random_point(rng, 9.0, rng.randf() < 0.85, true)
		for kind: String in GROVE:
			var row: Array = GROVE[kind]
			for i in rng.randi_range(row[0], row[1]):
				var off := Vector2.from_angle(rng.randf_range(0, TAU)) * rng.randf_range(row[2], row[3])
				_put(out, terrain, rng, kind, center.x + off.x, center.z + off.y, row[4], 0.4)
	for kind: String in GROUND:
		var row: Array = GROUND[kind]
		for n in int(row[0]):
			var center := terrain.random_point(rng, 8.0, not row[5], true)
			for i in rng.randi_range(row[1].x, row[1].y):
				var off := Vector2.from_angle(rng.randf_range(0, TAU)) * float(row[2]) * sqrt(rng.randf())
				_put(out, terrain, rng, kind, center.x + off.x, center.z + off.y, row[3], row[4])
	var walls: Array = []
	for i in 85:
		walls.append(_mounted(terrain.canyon_wall_mount(rng.randf_range(0.12, 0.88), 1.0 if rng.randf() < 0.5 else -1.0, rng.randf_range(1.6, terrain.canyon_depth * 0.85)), rng.randf_range(0.9, 2.3), rng))
	for i in 700:  # uskoki i ściany dołów
		var x := rng.randf_range(-138, 138)
		var z := rng.randf_range(-138, 138)
		if terrain.slope_at(x, z) < 0.55 or terrain.cave_at(x, z, 1.5) >= 0 or terrain.in_canyon(x, z):
			continue
		var d := terrain.downhill(x, z)
		walls.append(_mounted(Transform3D(Basis(Vector3.UP.cross(d).normalized(), Vector3.UP, d), terrain.surface_point(x, z) + Vector3(0, 0.6, 0)), rng.randf_range(0.8, 1.6), rng))
	for g in giants:
		for k in rng.randi_range(0, 2):
			var a := rng.randf_range(0, TAU)
			var d := Vector3(cos(a), 0, sin(a))
			var at := ForestMushrooms.NEW_GIANTS.on_stem(g, rng.randf_range(2.5, minf(16.0, float(g["height"]) * 0.55)), d)
			walls.append(_mounted(Transform3D(Basis(Vector3.UP.cross(d).normalized(), Vector3.UP, d), at), rng.randf_range(0.9, 2.2), rng))
	# Przy schodach nie ma ozdobnych półek: gracz ma od razu widzieć, po czym się wchodzi.
	out["shelf"] = walls.filter(func(t: Transform3D) -> bool:
		for stair: Array in shelves.stairs:
			for step: Transform3D in stair:
				if step.origin.distance_to(t.origin) < 9.0:
					return false
		return true)
	out["stair"] = []
	for stair: Array in shelves.stairs:
		for t: Transform3D in stair:
			out["stair"].append(Transform3D(t.basis.scaled(Vector3.ONE * shelves.shelf_scale), t.origin - t.basis.z * 0.25))
	return out


static func _put(out: Dictionary, terrain: ForestTerrain, rng: RandomNumberGenerator, kind: String, x: float, z: float, scale_range: Vector2, steepest: float) -> void:
	if kind in ["trunk", "boulder", "stump"] and terrain.on_pit_ramp(x, z):
		return
	var slope := terrain.slope_at(x, z)
	if slope > steepest or terrain.cave_at(x, z, 3.0) >= 0 or terrain.in_pit(x, z, 0.5) or terrain.in_glade(x, z, 2.0) or terrain.in_village(x, z, 0.0) \
			or terrain.in_arena(x, z, 0.0) or terrain.in_webs(x, z, {"trunk": 6.0, "boulder": 4.0, "stump": 3.0}.get(kind, 1.0)) or Vector2(x, z).distance_to(terrain.pad_center) < terrain.pad_radius + 4.0:
		return
	var s := rng.randf_range(scale_range.x, scale_range.y)
	out[kind].append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * s), terrain.surface_point(x, z) - Vector3(0, 0.05 + slope * 0.6, 0)))


static func _mounted(mount: Transform3D, s: float, rng: RandomNumberGenerator) -> Transform3D:
	return Transform3D((Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)) * mount.basis.orthonormalized()).scaled(Vector3.ONE * s), mount.origin)


## Wszystko w kawałkach mapy, po jednym wariancie na kawałek i rodzaj.
## Kolizja tego, co jest za duże, żeby przez to przejść. Kształt głazu idzie z jego siatki, reszta to proste bryły.
static func add_collision(root: Node3D, at: Dictionary) -> void:
	for kind: String in ["trunk", "stump", "boulder", "midcap"]:
		var number := 0
		for spot: Array in _variants_of(at[kind], kind):
			var t: Transform3D = spot[0]
			var s := t.basis.get_scale().x
			if kind == "midcap" and s < 1.2:
				continue
			var cs := CollisionShape3D.new()
			match kind:
				"trunk":
					var box := BoxShape3D.new()
					box.size = Vector3(6.6, 1.25, 1.5) * s
					cs.shape = box
					cs.position = Vector3(-0.2, 0.55, 0.4 if int(spot[1]) % 2 == 0 else -0.4) * s  # kłoda jest wygięta w tę stronę
				"boulder":
					cs.shape = _hull(spot[1], s)
				_:
					var c := CylinderShape3D.new()
					c.radius = (0.85 if kind == "stump" else 0.24) * s
					c.height = mesh(kind, spot[1]).get_aabb().size.y * (0.75 if kind == "stump" else 0.6) * s
					cs.shape = c
					cs.position.y = c.height * 0.5
			var body := StaticBody3D.new()
			body.name = "Solid_%s_%d" % [kind, number]
			number += 1
			body.collision_layer = 1
			body.collision_mask = 0
			body.transform = Transform3D(t.basis.orthonormalized(), t.origin)
			body.add_child(cs)
			root.add_child(body)


static var _hulls := {}


## Obrys głazu z kilkudziesięciu punktów siatki, w skali egzemplarza (kształtów nie wolno skalować węzłem).
static func _hull(variant: int, s: float) -> ConvexPolygonShape3D:
	if not _hulls.has(variant):
		_hulls[variant] = mesh("boulder", variant).create_convex_shape(true, true).points
	var points := PackedVector3Array()
	for p: Vector3 in _hulls[variant]:
		points.append(p * s)
	var out := ConvexPolygonShape3D.new()
	out.points = points
	return out


## [miejsce, odmiana] w tym samym podziale, w jakim rysuje je build().
static func _variants_of(list: Array, kind: String) -> Array:
	var count := {}
	var out := []
	for t: Transform3D in list:
		var key := _chunk(t)
		var i: int = count.get(key, 0)
		count[key] = i + 1
		out.append([t, _variant(kind, key, i % 2)])
	return out


static func _chunk(t: Transform3D) -> Vector2i:
	return Vector2i(floori(t.origin.x / CHUNK), floori(t.origin.z / CHUNK))


## Dwie odmiany na kawałek mapy (trawa jedna), więc sąsiednie kawałki wyglądają inaczej.
static func _variant(kind: String, key: Vector2i, half: int) -> int:
	return (posmod(key.x * 7 + key.y * 13 + hash(kind), VARIANTS) + (0 if kind == "grass" else half)) % VARIANTS


static func build(at: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Flora"
	for kind: String in at:
		var chunks := {}
		for t: Transform3D in at[kind]:
			var key := _chunk(t)
			if not chunks.has(key):
				chunks[key] = []
			chunks[key].append(t)
		for key: Vector2i in chunks:
			for half in 2:
				var list: Array = []
				for i in range(half, chunks[key].size(), 2):
					list.append(chunks[key][i])
				if list.is_empty() or (kind == "grass" and half == 1):
					if not list.is_empty():
						_add_group(root, kind, _variant(kind, key, 0), list)
					continue
				_add_group(root, kind, _variant(kind, key, half), list)
	return root


static func _add_group(root: Node3D, kind: String, variant: int, list: Array) -> void:
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "%s_%d" % [kind, root.get_child_count()]
	mmi.multimesh = MultiMesh.new()
	mmi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mmi.multimesh.mesh = mesh(kind, variant)
	mmi.multimesh.instance_count = list.size()
	for i in list.size():
		mmi.multimesh.set_instance_transform(i, list[i])
	mmi.visibility_range_end = FAR.get(kind, 110.0)
	mmi.visibility_range_end_margin = 8.0
	mmi.set_meta("no_outline", true)
	if not kind in ["trunk", "stump", "boulder", "midcap"]:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)
