extends "res://scripts/fx/forest_giant_shapes.gd"
## SZKIC (arkusz 10 lasu): pajęczy obszar, wielkie pająki i dwie propozycje Królowej. Gra go nie używa.
## Obce, nie ziemskie: żywe wrzeciona. Ciało to szpula nawiniętego jedwabiu na pięciu grubych nogach, bez głowy i oczu.
## Czuły punkt to jeden świecący worek. Sieci to grube, nieprzezroczyste nici.
##   weaver - wielki pająk (2,6 m wysokości), takich będą trzy,
##   spindle - Królowa A: ogromne wrzeciono, pięć nóg i dwa długie ramiona tkające nad głową,
##   veil - Królowa B: dzwon z jedwabnych fałd, nogi schowane; unosi zasłonę i wtedy widać rdzeń.
## Przód patrzy w +Z. Poza: "calm" albo "attack".

const WHO := ["weaver", "spindle", "veil"]
const SHELL := Color(0.3, 0.13, 0.26)
const SHELL_DEEP := Color(0.05, 0.02, 0.06)
const SILK := Color(1.0, 0.94, 0.98)
const SILK_DEEP := Color(0.42, 0.34, 0.52)
const CORE := Color("ff5a6a")
const CORE_DEEP := Color("7a1238")

static var _done := {}


static func figure(who: String, pose := "calm") -> ArrayMesh:
	var key := who + "/" + pose
	if not _done.has(key):
		var g = new()
		g._rng.seed = Seeds.derive(10, who)
		g._kind = who
		_axes[who] = []
		g.call("_" + who, 1.0 if pose == "attack" else 0.0)
		_done[key] = g._dress(g._commit("spider"))
	return _done[key]


## Materiały: jedwab i pancerz malowane, rdzeń świeci na czerwono.
func _dress(m: ArrayMesh) -> ArrayMesh:
	for i in m.get_surface_count():
		var glow: bool = (m.surface_get_material(i) as ShaderMaterial).shader == GLOW
		var mat := ShaderMaterial.new()
		mat.shader = GLOW if glow else PAINT
		if glow:
			mat.set_shader_parameter("wave", 0.0)
			mat.set_shader_parameter("bright", CORE)
			mat.set_shader_parameter("deep", CORE_DEEP)
			mat.set_shader_parameter("glow", 1.3)
		else:
			mat.set_shader_parameter("paint_size", 1.6)
			mat.set_shader_parameter("paint", 0.25)
			mat.set_shader_parameter("land", 0.05)
			mat.set_shader_parameter("pale", 0.32)
		m.surface_set_material(i, mat)
	return m


# --- Klocki ------------------------------------------------------------------------------------------------

## Szpula: bryła obrotowa z profilu [promień, wysokość]; jedwab nawinięty w grube, krzywe zwoje.
func _spool(at: Vector3, line: Array, turns: float, deep: float, low: Color, high: Color, sides := 26, rows := 40) -> void:
	_grid("paint", rows, sides, func(i: int, u: float) -> Array:
		var t := 1.0 - i / float(rows - 1)
		var p := _on(line, t)
		var a := u * TAU
		var wound := pow(0.5 + 0.5 * sin(t * turns * TAU + a * 1.0 + 0.5 * sin(a * 2.0)), 0.7)
		var r := p.x * (1.0 + deep * (wound - 0.5) * smoothstep(0.0, 0.3, p.x))
		var c := low.lerp(high, clampf(wound * 0.9 + 0.15 * t, 0.0, 1.0))
		c.a = lerpf(0.45, 1.0, wound)
		return [at + Vector3(cos(a) * r, p.y, sin(a) * r), c, Vector2.ZERO])


## Gruba noga w jednym wysokim łuku, zakończona tępą stopą owiniętą jedwabiem.
func _leg(hip: Vector3, out: Vector3, reach: float, rise: float, thick: float, foot_y := 0.0) -> void:
	var side := out.cross(Vector3.UP)
	var knee := hip + out * reach * 0.42 + Vector3(0, rise, 0) + side * reach * 0.06
	var shin := hip + out * reach * 0.86 + Vector3(0, rise * 0.35 - hip.y * 0.35, 0)
	var foot := Vector3(hip.x, foot_y, hip.z) + out * reach
	_tube("paint", [hip - out * thick, knee, shin, foot], [thick * 0.95, thick * 1.2, thick * 0.7, thick * 0.5], 11, SHELL_DEEP, SHELL, 7)
	_tube("paint", [knee.lerp(shin, 0.35), knee.lerp(shin, 0.62)], [thick * 1.12, thick * 0.98], 11, SILK_DEEP, SILK, 3)
	_blob("paint", foot + Vector3(0, thick * 0.28, 0), Vector3(thick * 0.85, thick * 0.55, thick * 0.85), 8, 12, 0.04, SILK_DEEP, SILK)


func _core(at: Vector3, r: float) -> void:
	_blob("glow", at, Vector3(r, r * 1.15, r), 12, 18, 0.05, Color.WHITE, Color.WHITE)
	for k in 5:  # kilka nici trzyma worek
		var a := PI * 0.5 + (k + 0.5) * TAU / 5.0  # z przodu wolne: nić pośrodku robiła z worka oko ze źrenicą
		var out := Vector3(cos(a), 0, sin(a))
		_tube("paint", [at + Vector3(0, r * 1.2, 0), at + out * r * 1.06, at - Vector3(0, r * 1.2, 0)], [r * 0.09, r * 0.11, r * 0.09], 6, SILK_DEEP, SILK, 6)


# --- Postacie ----------------------------------------------------------------------------------------------

func _weaver(attack: float) -> void:
	var y := 1.25 + 0.35 * attack
	_spool(Vector3(0, y, 0), [Vector2(0.0, -0.75), Vector2(0.32, -0.55), Vector2(0.78, -0.1), Vector2(0.92, 0.25), Vector2(0.7, 0.7), Vector2(0.28, 1.15), Vector2(0.12, 1.5), Vector2(0.0, 1.58)], 7.0, 0.22, SILK_DEEP, SILK)
	_spool(Vector3(0, y - 0.05, 0), [Vector2(0.0, -0.4), Vector2(0.75, -0.28), Vector2(1.02, -0.02), Vector2(0.8, 0.14), Vector2(0.0, 0.18)], 1.0, 0.1, SHELL_DEEP, SHELL, 20, 14)
	for k in 5:
		var a := PI * 0.5 + (k + 0.5) * TAU / 5.0
		var out := Vector3(cos(a), 0, sin(a))
		var front := maxf(out.z, 0.0) * attack
		_leg(Vector3(0, y - 0.1, 0) + out * 0.75, out, 1.75 + 0.3 * front, 0.75 + 1.1 * front, 0.27, 1.5 * smoothstep(0.5, 1.0, front))
	_core(Vector3(0, y - 0.35 + 0.15 * attack, 0.86), 0.24)


func _spindle(attack: float) -> void:
	var y := 3.3 + 0.7 * attack
	# Trzy szpule jedna na drugiej, każda przesunięta, i krzywy szpic.
	_spool(Vector3(0, y, 0), [Vector2(0.0, -2.0), Vector2(0.55, -1.6), Vector2(1.75, -0.7), Vector2(2.15, 0.2), Vector2(1.7, 1.0), Vector2(1.0, 1.4)], 7.0, 0.2, SILK_DEEP, SILK, 34, 46)
	_spool(Vector3(0.15, y + 1.5, -0.2), [Vector2(0.0, -0.6), Vector2(1.0, -0.3), Vector2(1.45, 0.35), Vector2(1.05, 0.95), Vector2(0.55, 1.2)], 5.0, 0.2, SILK_DEEP, SILK, 30, 32)
	_tube("paint", [Vector3(0.15, y + 2.3, -0.2), Vector3(0.3, y + 3.4, -0.45), Vector3(0.05, y + 4.5, -0.95), Vector3(-0.35, y + 5.0, -1.5)], [0.72, 0.5, 0.26, 0.05], 14, SHELL, SHELL_DEEP, 7)
	_spool(Vector3(0, y - 0.35, 0), [Vector2(0.0, -0.8), Vector2(1.7, -0.6), Vector2(2.4, -0.05), Vector2(1.9, 0.3), Vector2(0.0, 0.4)], 1.0, 0.08, SHELL_DEEP, SHELL, 28, 16)
	for k in 5:
		var a := PI * 0.5 + (k + 0.5) * TAU / 5.0
		var out := Vector3(cos(a), 0, sin(a))
		_leg(Vector3(0, y - 0.5, 0) + out * 1.85, out, 4.3, 2.2, 0.62)
	# Dwa ramiona tkające: wysoko nad szczytem, między nimi napięta nić.
	var ends := []
	for s: float in [-1.0, 1.0]:
		var tip := Vector3((2.7 - 0.6 * attack) * s, y + 4.2 - 2.0 * attack, 1.5 + 3.4 * attack)
		_tube("paint", [Vector3(1.0 * s, y + 1.4, 0.3), Vector3(3.0 * s, y + 2.4, 0.1 + 1.2 * attack), Vector3(3.5 * s, y + 3.7 - 0.8 * attack, 0.7 + 2.0 * attack), tip], [0.42, 0.38, 0.24, 0.12], 11, SHELL_DEEP, SHELL, 7)
		_blob("paint", tip, Vector3(0.24, 0.24, 0.24), 8, 10, 0.05, SILK_DEEP, SILK)
		ends.append(tip)
	for k in 3:
		var drop := Vector3(0, -0.5 - 0.55 * k, 0.1 * k)
		_tube("paint", [ends[0], (ends[0] + ends[1]) * 0.5 + drop, ends[1]], [0.06, 0.075, 0.06], 6, SILK_DEEP, SILK, 8)
	_core(Vector3(0, y - 1.0 + 0.3 * attack, 2.2), 0.5)


func _veil(attack: float) -> void:
	var lift := 1.7 * attack
	# Trzy warstwy grubych, opadających fałd; przy ataku unoszą się i odsłaniają nogi oraz rdzeń.
	for layer in 3:
		var top := 5.6 - layer * 1.25
		var line := [Vector2(0.35 + 0.35 * layer, 0.35), Vector2(1.0 + 0.5 * layer, 0.1), Vector2(1.55 + 0.62 * layer + 0.5 * attack, -1.0), Vector2(1.95 + 0.7 * layer + 1.0 * attack, -2.3 + lift * 0.5), Vector2(2.05 + 0.75 * layer + 1.15 * attack, -2.75 + lift * 0.55)]
		var ph := layer * 1.1
		_grid("paint", 34, 60, func(i: int, u: float) -> Array:
			var out_side := i < 17
			var t := i / 16.0 if out_side else (33 - i) / 16.0
			var p := _on(line, t)
			var a := u * TAU
			var fold := sin(a * (7.0 + layer * 2.0) + ph + 0.8 * sin(a * 2.0))
			var r := p.x * (1.0 + 0.1 * t * fold) - (0.0 if out_side else 0.16)
			var c := SILK_DEEP.lerp(SILK, clampf(0.55 + 0.42 * fold * t, 0.0, 1.0)) if out_side else SHELL_DEEP.lerp(SHELL, 0.7)
			c.a = clampf(0.75 + 0.25 * fold, 0.4, 1.0)
			return [Vector3(cos(a) * r, top + p.y + 0.18 * t * t * sin(a * 3.0 + ph), sin(a) * r), c, Vector2.ZERO])
	# Zwinięty, krzywy czub.
	_tube("paint", [Vector3(0, 5.5, 0), Vector3(0.15, 6.6, -0.2), Vector3(0.75, 7.5, -0.35), Vector3(1.55, 7.45, -0.2), Vector3(1.6, 6.85, 0.0)], [0.75, 0.55, 0.36, 0.22, 0.08], 14, SILK, SILK_DEEP, 7)
	_blob("paint", Vector3(0, 2.6 + 0.6 * attack, 0), Vector3(1.3, 1.5, 1.3), 14, 20, 0.08, SHELL_DEEP, SHELL)
	for k in 7:
		var a := PI * 0.5 + (k + 0.5) * TAU / 7.0
		var out := Vector3(cos(a), 0, sin(a))
		_leg(Vector3(0, 2.1 + 0.5 * attack, 0) + out * 0.9, out, 1.75 + 1.9 * attack, 0.1 + 0.9 * attack, 0.38)
	_core(Vector3(0, 2.2 + 0.7 * attack, 1.35 + 0.5 * attack), 0.48)


# --- Obszar ------------------------------------------------------------------------------------------------

## Pajęczy obszar: owinięte trzony, sieci między nimi, kokony i nici po ziemi. Jedna siatka z grubych, pełnych nici.
static func field(terrain: ForestTerrain, giants: Array[Dictionary], center: Vector2, radius: float) -> Array:
	var g = new()
	g._rng.seed = Seeds.derive(terrain.level_seed, "spider_field")
	g._field(terrain, giants, center, radius)
	return [g._dress(g._commit("spider")), g._cocoons]


var _cocoons := 0


func _field(terrain: ForestTerrain, giants: Array[Dictionary], center: Vector2, radius: float) -> void:
	var ground := func(q: Vector2) -> Vector3: return terrain.surface_point(q.x, q.y)
	# Słupy, na których wiszą sieci: prawdziwe trzony olbrzymów w pobliżu i wysokie, krzywe kolce z jedwabiu.
	var posts := []
	for giant in giants:
		var b: Vector3 = giant["base"]
		if Vector2(b.x, b.z).distance_to(center) > radius + 9.0:
			continue
		for axis: Array in giant["axes"]:
			posts.append(axis)
			_wrap(axis)
	for k in 9:
		var a := k * TAU / 9.0 + _rng.randf_range(-0.2, 0.2)
		var q := center + Vector2.from_angle(a) * radius * _rng.randf_range(0.82, 1.02)
		var foot: Vector3 = ground.call(q)
		var inward := Vector3(center.x - q.x, 0, center.y - q.y).normalized()
		var tall := _rng.randf_range(7.0, 12.0)
		var points := [foot - Vector3(0, 0.6, 0), foot + Vector3(0, tall * 0.4, 0) - inward * 0.7, foot + Vector3(0, tall * 0.8, 0) + inward * 0.6, foot + Vector3(0, tall, 0) + inward * 2.6]
		_tube("paint", points, [0.85, 0.52, 0.32, 0.1], 11, SILK_DEEP, SILK, 6)
		var axis := []
		for p: Vector3 in points:
			axis.append([p, 0.4])
		posts.append(axis)
	# Sieci: między sąsiednimi słupami, trochę wyżej niż głowa, żeby dało się wejść.
	posts.sort_custom(func(a: Array, b: Array) -> bool: return Vector2(a[0][0].x - center.x, a[0][0].z - center.y).angle() < Vector2(b[0][0].x - center.x, b[0][0].z - center.y).angle())
	for i in posts.size():
		var a: Array = posts[i]
		var b: Array = posts[(i + 1) % posts.size()]
		var gap := (a[0][0] as Vector3).distance_to(b[0][0])
		if gap > 5.0 and gap < 30.0:
			_net(_at_height(a, 9.0), _at_height(b, 9.0), _at_height(a, 3.6), _at_height(b, 3.6), i % 3 != 0)
	# Długie nici przez środek: korona, pod którą stoi Królowa.
	for i in posts.size():
		var top := _at_height(posts[i], 10.5)
		var hub := Vector3(center.x, (ground.call(center) as Vector3).y + 13.0, center.y) + Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * 1.6
		_tube("paint", [top, top.lerp(hub, 0.5) - Vector3(0, 1.6, 0), hub], [0.13, 0.1, 0.12], 6, SILK_DEEP, SILK, 7)
		if i % 2 == 0:  # kokony wiszą nad wysokością kamery
			_cocoon(top.lerp(hub, 0.45) - Vector3(0, 1.6, 0), _rng.randf_range(1.0, 2.4), _rng.randf_range(0.5, 0.85))
	# Nici po ziemi, promieniście: niskie, grube wałki.
	for k in 16:
		var a := k * TAU / 16.0 + _rng.randf_range(-0.12, 0.12)
		var points := []
		for j in 6:
			var q := center + Vector2.from_angle(a + 0.05 * sin(j * 1.7 + k)) * lerpf(5.0, radius + _rng.randf_range(1.0, 6.0), j / 5.0)
			points.append((ground.call(q) as Vector3) + Vector3(0, 0.03, 0))
		_tube("paint", points, [0.05, 0.11, 0.14, 0.13, 0.1, 0.03], 6, SILK_DEEP, SILK, 5)
	# Owinięte średnie grzyby i kokony na ziemi.
	for k in 15:
		var q := center + Vector2.from_angle(k * 2.4) * lerpf(9.0, radius, _rng.randf())
		var at: Vector3 = ground.call(q)
		var s := _rng.randf_range(0.8, 1.7)
		if k % 3 == 0:
			_spool(at - Vector3(0, 0.2, 0), [Vector2(0.75 * s, 0.0), Vector2(0.95 * s, 0.7 * s), Vector2(0.7 * s, 1.6 * s), Vector2(0.2 * s, 2.1 * s), Vector2(0.0, 2.15 * s)], 5.0, 0.2, SILK_DEEP, SILK, 16, 22)
			_cocoons += 1
			continue
		_tube("paint", [at - Vector3(0, 0.2, 0), at + Vector3(0.1, 0.9, 0) * s, at + Vector3(0, 1.8, 0.1) * s], [0.42 * s, 0.26 * s, 0.26 * s], 10, SHELL_DEEP, SHELL, 4)
		_spool(at + Vector3(0, 1.75 * s, 0.1 * s), [Vector2(0.35 * s, -0.12 * s), Vector2(1.0 * s, -0.1 * s), Vector2(1.05 * s, 0.1 * s), Vector2(0.6 * s, 0.5 * s), Vector2(0.0, 0.66 * s)], 2.5, 0.12, SILK_DEEP, SILK, 18, 14)


## Punkt osi trzonu na danej wysokości nad jego stopą.
static func _at_height(axis: Array, h: float) -> Vector3:
	var base: Vector3 = axis[0][0]
	for i in range(1, axis.size()):
		var a: Vector3 = axis[i - 1][0]
		var b: Vector3 = axis[i][0]
		if b.y >= base.y + h or i == axis.size() - 1:
			return a.lerp(b, clampf((base.y + h - a.y) / maxf(b.y - a.y, 0.01), 0.0, 1.0))
	return base


## Jedwab owija dolną część trzonu grubymi, krzywymi zwojami.
func _wrap(axis: Array) -> void:
	for lap in 2:
		var way := []
		var radii := []
		for k in 44:
			var t := k / 43.0
			var h := lerpf(0.3 + lap * 1.2, 11.0 + lap * 2.0, t)
			var p := _at_height(axis, h)
			var r := 0.0  # prawdziwa grubość trzonu na tej wysokości; nić jest w niego na wpół wtopiona
			for j in range(1, axis.size()):
				if (axis[j][0] as Vector3).y >= p.y or j == axis.size() - 1:
					r = lerpf(axis[j - 1][1], axis[j][1], clampf((p.y - axis[j - 1][0].y) / maxf(axis[j][0].y - axis[j - 1][0].y, 0.01), 0.0, 1.0))
					break
			r *= lerpf(1.35, 0.98, smoothstep(0.0, 0.3, t))  # przy ziemi trzon się rozlewa
			var a := t * TAU * (3.2 + lap * 0.7) + 0.5 * sin(t * 9.0) * (1.0 if lap == 0 else -1.0)
			way.append(p + Vector3(cos(a), 0, sin(a)) * r)
			radii.append((0.34 + 0.12 * sin(t * 17.0)) * sin(PI * lerpf(0.06, 0.94, t)) + 0.05)
		_tube("paint", way, radii, 6, SILK_DEEP, SILK, 2)


## Sieć z grubych nici: rama, promienie i trzy krzywe łuki. `torn`: bez środka, żeby nie zasłaniała widoku.
func _net(a: Vector3, b: Vector3, c: Vector3, d: Vector3, torn: bool) -> void:
	var middle := (a + b + c + d) * 0.25
	var rim := [a, a.lerp(b, 0.5) - Vector3(0, 0.8, 0), b, b.lerp(d, 0.5).lerp(middle, 0.1), d, d.lerp(c, 0.5) + Vector3(0, 0.7, 0), c, c.lerp(a, 0.5).lerp(middle, 0.1)]
	for k in 8:
		_tube("paint", [rim[k], (rim[k] as Vector3).lerp(rim[(k + 1) % 8], 0.5).lerp(middle, 0.05), rim[(k + 1) % 8]], [0.12, 0.09, 0.12], 6, SILK_DEEP, SILK, 3)
		_tube("paint", [rim[k], middle.lerp(rim[k], 0.32 if torn else 0.04)], [0.1, 0.055], 6, SILK, SILK_DEEP, 2)
	for ring: float in ([0.55, 0.78] if torn else [0.3, 0.55, 0.78]):
		for k in 8:
			if torn and _rng.randf() < 0.25:
				continue
			var p := middle.lerp(rim[k], ring)
			var q := middle.lerp(rim[(k + 1) % 8], ring)
			_tube("paint", [p, p.lerp(q, 0.5).lerp(middle, 0.12), q], [0.065, 0.05, 0.065], 5, SILK_DEEP, SILK, 3)


func _cocoon(from: Vector3, long: float, r: float) -> void:
	_cocoons += 1
	_tube("paint", [from, from - Vector3(0.05, long, 0)], [0.09, 0.07], 6, SILK_DEEP, SILK, 2)
	_spool(from - Vector3(0.05, long + r * 2.6, 0), [Vector2(0.0, 0.0), Vector2(r * 0.6, r * 0.35), Vector2(r, r * 1.2), Vector2(r * 0.6, r * 2.2), Vector2(r * 0.12, r * 2.7), Vector2(0.0, r * 2.75)], 5.0, 0.2, SILK_DEEP, SILK, 14, 20)
