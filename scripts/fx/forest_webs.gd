extends "res://scripts/fx/forest_giant_shapes.gd"
## Pajęczy obszar nowego lasu (przyjęty przez autora 2026-12-28, od 2026-12-30 w kotlinie kanionu): cienkie, nieprzezroczyste nici między ścianami i kolcami
## z jedwabiu, kilka zasłon, owinięte trzony, kokony. Stawia go ForestDetails tam, gdzie wskaże ForestTerrain.webs.

## Promień zwykłej nici (m). JEDYNE miejsce, w którym zmienia się grubość wszystkich nici obszaru.
const THREAD := 0.04
## Najmniejszy promień nici na ekranie, na metr odległości (ok. 1,5 piksela w 1080p): cieńsze migotałyby z daleka.
const THREAD_ON_SCREEN := 0.0009
## Nic, co wisi, nie schodzi niżej: gracz (1,8 m) i kamera przechodzą pod spodem.
const OVER_HEAD := 3.2

const SHELL := Color(0.3, 0.13, 0.26)
const SHELL_DEEP := Color(0.05, 0.02, 0.06)
# Jedwab matowy, przybrudzony liliowym cieniem: mały kontrast zwojów, inaczej błyszczał jak metal.
const SILK := Color(0.95, 0.88, 0.93)
const SILK_DEEP := Color(0.58, 0.45, 0.66)
const WEB_CORE := Color("ff5a6a")
const WEB_CORE_DEEP := Color("7a1238")


## Materiały: jedwab i pancerz malowane, rdzeń świeci na czerwono.
func _dress(m: ArrayMesh) -> ArrayMesh:
	for i in m.get_surface_count():
		var glow: bool = (m.surface_get_material(i) as ShaderMaterial).shader == GLOW
		var mat := ShaderMaterial.new()
		mat.shader = GLOW if glow else PAINT
		if glow:
			mat.set_shader_parameter("wave", 0.0)
			mat.set_shader_parameter("bright", WEB_CORE)
			mat.set_shader_parameter("deep", WEB_CORE_DEEP)
			mat.set_shader_parameter("glow", 1.3)
		else:
			mat.set_shader_parameter("paint_size", 1.6)
			mat.set_shader_parameter("paint", 0.25)
			mat.set_shader_parameter("land", 0.05)
			mat.set_shader_parameter("pale", 0.24)
			mat.set_shader_parameter("hair", THREAD_ON_SCREEN)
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


## Cienka nić. Promień jest zapisany w UV.x, żeby shader pilnował najmniejszej grubości na ekranie.
func _thread(points: Array, r: float, smooth := 7, sways := false) -> void:
	var radii := []
	for i in points.size():
		radii.append(r)
	_tube("paint", points, radii, 5, SILK_DEEP.lerp(SILK, 0.6), SILK, smooth)
	var part: Array = (_parts["paint"] as Array)[-1]
	var uv: PackedVector2Array = part[2]
	var columns: int = part[4]
	var rows := uv.size() / columns
	for i in uv.size():  # UV.y: 0 na końcach, 1 w środku nici, tyle się kołysze
		uv[i] = Vector2(r, sin(PI * clampf((i / columns - 1.0) / maxf(rows - 3.0, 1.0), 0.0, 1.0)) if sways else 0.0)
	part[2] = uv


# --- Obszar ------------------------------------------------------------------------------------------------

## Cały obszar jako jeden węzeł: siatka i kolizja tego, co stoi na ziemi. Nici, zasłony i wiszące kokony kolizji nie mają,
## za to wszystkie wiszą wyżej niż OVER_HEAD. Miejsce daje ForestTerrain.webs.
static func area(terrain: ForestTerrain, giants: Array[Dictionary], shelves: ForestShelves) -> Node3D:
	var root := Node3D.new()
	root.name = "Webs"
	var g = new()
	g._rng.seed = Seeds.derive(terrain.level_seed, "spider_field")
	g._terrain = terrain
	g._field(giants, terrain.basin, terrain.webs.z, shelves.stairs)
	var mi := MeshInstance3D.new()
	mi.name = "Silk"
	mi.mesh = g._dress(g._commit("webs"))
	mi.set_meta("no_outline", true)
	mi.set_meta("lowest", g.lowest)
	mi.set_meta("cocoons", g.cocoons)
	root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Solid"
	body.collision_layer = 1
	body.collision_mask = 0
	for e: Array in g._solid:  # [od, do, promień]
		var along: Vector3 = e[1] - e[0]
		var up := along.normalized()
		var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		var shape := CylinderShape3D.new()
		shape.radius = e[2]
		shape.height = along.length()
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.transform = Transform3D(Basis(side, up, side.cross(up)), (e[0] as Vector3) + along * 0.5)
		body.add_child(cs)
	root.add_child(body)
	return root


var cocoons := 0
var lowest := INF  # najniższe miejsce wiszących nici, zasłon i kokonów nad ziemią (m)
var _solid := []
var _terrain: ForestTerrain


## Wysokość nad ziemią. Na ścianie kotliny nikt nie chodzi, więc tam wystarczy, że nić z niej wystaje.
func _above(p: Vector3) -> float:
	var up := p.y - _terrain.mesh_height_at(p.x, p.z)
	return up + OVER_HEAD if up > -0.4 and _terrain.slope_at(p.x, p.z) > 0.3 else up


## Nić między dwoma punktami, obwisła o `sag` w środku, ale nigdy niżej niż OVER_HEAD nad ziemią.
func _hang(from: Vector3, to: Vector3, sag: float, r: float) -> void:
	var middle := from.lerp(to, 0.5) - Vector3(0, sag, 0)
	for attempt in 6:
		var low := INF
		for k in range(1, 10):
			var t := k / 10.0
			# ten sam łuk co w _tube: trzy punkty, krzywa sześcienna
			var p := from.cubic_interpolate(middle, from, to, t * 2.0) if t < 0.5 else middle.cubic_interpolate(to, from, to, t * 2.0 - 1.0)
			low = minf(low, _above(p))
		if low >= OVER_HEAD:
			lowest = minf(lowest, low)
			_thread([from, middle, to], r, 9, true)
			return
		middle.y += (OVER_HEAD - low) * 1.3 + 0.1
	# Pagórek nie pozwala: tej nici nie ma.


## Kotlina w kanionie: nici wiszą na jej ścianach i na krzywych kolcach z jedwabiu, które wyrastają z krawędzi.
## Dno zostaje prawie puste: cztery kolce do chowania się i trzy kępy kokonów, z dala od wejść, schodów i legowisk.
func _field(giants: Array[Dictionary], center: Vector2, radius: float, stairs: Array) -> void:
	var ground := func(q: Vector2) -> Vector3: return Vector3(q.x, _terrain.mesh_height_at(q.x, q.y), q.y)
	var base := (ground.call(center) as Vector3).y
	var doors := _terrain.basin_doors()
	var climbs := []  # kąty stopni schodów
	var tops := []  # i ich końców
	for stair: Array in stairs:
		var o: Vector3 = (stair[0] as Transform3D).origin
		if _terrain.in_webs(o.x, o.z, 8.0):
			for step: Transform3D in stair:
				climbs.append((Vector2(step.origin.x, step.origin.z) - center).angle())
			tops.append(climbs[-1])
	# Słupy dookoła, osobno po każdej stronie kanionu: [oś od dna po ścianie do czubka kolca, wysokość krawędzi nad dnem].
	var sides := []
	for side in 2:
		var row := []
		var from := doors[side] + 0.55
		var arc := fposmod(doors[1 - side] - doors[side], TAU) - 1.1
		var count := maxi(ceili(arc / 0.62), 2)
		for k in count + 1:
			var post := _post(center, base, from + arc * k / count, tops)
			if not post.is_empty():
				row.append(post)
		sides.append(row)
	var hung := 0
	var hub := Vector3(center.x, base + 17.0, center.y)
	for row: Array in sides:
		for i in row.size():
			var axis: Array = row[i][0]
			var rim: float = row[i][1]
			# Korona: od czubków kolców nad środek, pod nią wisi Królowa.
			var top := _at_height(axis, rim + 9.0)
			var end := hub + Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * 1.6
			_hang(top, end, 1.6, THREAD * 1.1)
			if i % 2 == 0:  # kokony wiszą nad wysokością kamery i poza miejscem, po którym chodzi Królowa
				_cocoon(top.lerp(end, 0.22) - Vector3(0, 1.0, 0), _rng.randf_range(1.0, 2.4), _rng.randf_range(0.5, 0.85))
			if i + 2 < row.size():  # długie nici nad co drugim kolcem
				_hang(_at_height(axis, rim + 4.0), _at_height(row[i + 2][0], row[i + 2][1] + 3.0), 2.2, THREAD)
			if i + 1 == row.size():
				continue
			var other: Array = row[i + 1][0]
			var stop: float = row[i + 1][1]
			var gap := (axis[0][0] as Vector3).distance_to(other[0][0])
			var middle := center.angle_to_point(Vector2((axis[0][0] as Vector3).x + (other[0][0] as Vector3).x, (axis[0][0] as Vector3).z + (other[0][0] as Vector3).z) * 0.5)
			var climb := ForestTerrain.angle_gap(middle, climbs) < 0.35
			for k in 3 if climb else 7:  # przy schodach tylko wysoko, żeby nic nie wisiało przed oczami
				var down := lerpf(7.0, 5.5 - rim, k / 6.0)
				_hang(_at_height(axis, rim + down), _at_height(other, stop + down - 1.2), gap * (0.05 + 0.025 * k), THREAD)
			if not climb and hung < 3 and _curtain(_at_height(axis, rim + 5.5), _at_height(other, stop + 5.0)):
				hung += 1
	# Nad oboma wejściami: grube pasma od ściany do ściany i dwa kokony. Od nich widać, że zaczyna się czyjś teren.
	if not (sides[0] as Array).is_empty() and not (sides[1] as Array).is_empty():
		for pair: Array in [[sides[0][0], sides[1][-1]], [sides[1][0], sides[0][-1]]]:
			for k in 4:
				_hang(_at_height(pair[0][0], pair[0][1] + 6.0 - 2.6 * k), _at_height(pair[1][0], pair[1][1] + 5.0 - 2.4 * k), 1.6 + 0.5 * k, THREAD * 1.3)
			for t: float in [0.3, 0.64]:
				_cocoon(_at_height(pair[0][0], pair[0][1] + 6.0).lerp(_at_height(pair[1][0], pair[1][1] + 5.0), t) - Vector3(0, 1.4, 0), _rng.randf_range(1.2, 2.6), _rng.randf_range(0.55, 0.85))
	# Olbrzymy tuż za krawędzią są owinięte.
	for giant in giants:
		var b: Vector3 = giant["base"]
		if Vector2(b.x, b.z).distance_to(center) < radius + 14.0:
			for axis: Array in giant["axes"]:
				_wrap(axis)
	# Nici po ziemi, promieniście: niskie, grube wałki, tylko na dnie kotliny.
	for k in 8:
		var a := k * TAU / 8.0 + _rng.randf_range(-0.12, 0.12)
		var points := []
		for j in 6:
			var q := center + Vector2.from_angle(a + 0.05 * sin(j * 1.7 + k)) * lerpf(5.0, radius - _rng.randf_range(0.5, 2.5), j / 5.0)
			points.append((ground.call(q) as Vector3) + Vector3(0, 0.03, 0))
		_thread(points, THREAD * 1.25, 5, false)
	# Rzeczy na dnie: siedem miejsc pod ścianami.
	var places: Array[Vector2] = []
	var turn := _rng.randf_range(0, TAU)
	for k in 48:
		var a := turn + k * 2.4
		var q := center + Vector2.from_angle(a) * radius * _rng.randf_range(0.82, 0.9)
		if places.size() < 7 and ForestTerrain.angle_gap(a, doors) > 0.6 and ForestTerrain.angle_gap(a, climbs) > 0.24 \
				and places.all(func(o: Vector2) -> bool: return o.distance_to(q) > 5.5) and _terrain.web_dens.all(func(o: Vector2) -> bool: return o.distance_to(q) > 4.5):
			places.append(q)
	for n in places.size():
		var q := places[n]
		if n < 3:
			_clump(q)
			continue
		var foot: Vector3 = ground.call(q)
		_spike(foot, Vector3(center.x - q.x, 0, center.y - q.y).normalized(), _rng.randf_range(5.0, 7.5))


## Słup nici pod kątem `a`: po ścianie od dna do krawędzi, a na krawędzi krzywy kolec pochylony do środka.
func _post(center: Vector2, base: float, a: float, tops: Array) -> Array:
	if ForestTerrain.angle_gap(a, tops) < 0.16:  # nie na szczycie schodów
		a += 0.2
	var axis := []
	var h := 0.5
	while h < 24.0:
		var m := _terrain.wall_mount_along(center, Vector2.from_angle(a), base, h, ForestTerrain.BASIN + _terrain.canyon_wall + 1.5).origin
		if Vector2(m.x, m.z).distance_to(center) < ForestTerrain.BASIN * 0.8:
			break  # wyżej ściany już nie ma
		axis.append([m, 0.4])
		h += 1.5
	if axis.size() < 3:
		return []
	var q := center + Vector2.from_angle(a) * (ForestTerrain.BASIN + _terrain.canyon_wall + 1.8)
	var foot := Vector3(q.x, _terrain.mesh_height_at(q.x, q.y), q.y)
	if _terrain.cave_at(q.x, q.y, 1.5) >= 0:
		return []
	for p: Vector3 in _spike(foot, Vector3(center.x - q.x, 0, center.y - q.y).normalized(), _rng.randf_range(9.0, 12.0)):
		if p.y > (axis[-1][0] as Vector3).y + 0.3:
			axis.append([p, 0.4])
	return [axis, foot.y - base]


## Krzywy kolec z jedwabiu; zwraca punkty jego osi.
func _spike(foot: Vector3, inward: Vector3, tall: float) -> Array:
	var points := [foot - Vector3(0, 0.6, 0), foot + Vector3(0, tall * 0.4, 0) - inward * 0.7, foot + Vector3(0, tall * 0.8, 0) + inward * 0.6, foot + Vector3(0, tall, 0) + inward * 2.6]
	_tube("paint", points, [0.75, 0.48, 0.32, 0.1], 11, SILK_DEEP, SILK, 6)
	for j in 3:
		_solid.append([points[j], points[j + 1], [0.5, 0.4, 0.2][j]])
	return points


## Ciasna kępa: kokon na ziemi i trzy owinięte średnie grzyby.
func _clump(at_floor: Vector2) -> void:
	for k in 4:
		var q := at_floor + Vector2.from_angle(k * 2.4) * (0.0 if k == 0 else _rng.randf_range(1.5, 2.0))
		var at := Vector3(q.x, _terrain.mesh_height_at(q.x, q.y), q.y)
		var s := _rng.randf_range(0.8, 1.7)
		if k == 0:
			_spool(at - Vector3(0, 0.2, 0), [Vector2(0.75 * s, 0.0), Vector2(0.95 * s, 0.7 * s), Vector2(0.7 * s, 1.6 * s), Vector2(0.2 * s, 2.1 * s), Vector2(0.0, 2.15 * s)], 5.0, 0.2, SILK_DEEP, SILK, 16, 22)
			cocoons += 1
			_solid.append([at, at + Vector3(0, 1.9 * s, 0), 0.82 * s])
			continue
		_tube("paint", [at - Vector3(0, 0.2, 0), at + Vector3(0.1, 0.9, 0) * s, at + Vector3(0, 1.8, 0.1) * s], [0.42 * s, 0.26 * s, 0.26 * s], 10, SHELL_DEEP, SHELL, 4)
		_solid.append([at, at + Vector3(0, 1.9 * s, 0.1 * s), 0.27 * s])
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
	for lap in 1:
		var way := []
		var radii := []
		for k in 96:
			var t := k / 95.0
			var h := lerpf(0.3 + lap * 1.2, 11.0 + lap * 2.0, t)
			var p := _at_height(axis, h)
			var r := 0.0  # prawdziwa grubość trzonu na tej wysokości; nić jest w niego na wpół wtopiona
			for j in range(1, axis.size()):
				if (axis[j][0] as Vector3).y >= p.y or j == axis.size() - 1:
					r = lerpf(axis[j - 1][1], axis[j][1], clampf((p.y - axis[j - 1][0].y) / maxf(axis[j][0].y - axis[j - 1][0].y, 0.01), 0.0, 1.0))
					break
			r *= lerpf(1.35, 0.98, smoothstep(0.0, 0.25, t)) * 1.14  # przy ziemi trzon się rozlewa; zapas, żeby bruzdy nie ucinały nici
			var a := t * TAU * 5.0 + 0.5 * sin(t * 9.0) * (1.0 if lap == 0 else -1.0)
			way.append(p + Vector3(cos(a), 0, sin(a)) * r)
			radii.append((0.42 + 0.1 * sin(t * 17.0)) * sin(PI * lerpf(0.06, 0.94, t)) + 0.05)
		_tube("paint", way, radii, 6, SILK_DEEP, SILK, 2)


## Zasłona z jedwabiu: gruby, nieprzezroczysty płat z fałdami i postrzępionym dołem, wyżej niż głowa gracza.
## Zwraca false, gdy pod spodem jest za mało miejsca (pagórek): wtedy zasłony nie ma.
func _curtain(a: Vector3, b: Vector3) -> bool:
	for k in 13:
		var q := k / 12.0
		if _above(a.lerp(b, q) - Vector3(0, 4.0 * q * (1.0 - q) * a.distance_to(b) * 0.13, 0)) < OVER_HEAD + 0.8:
			return false
	var along := (b - a).normalized()
	var out := along.cross(Vector3.UP).normalized()
	var long := a.distance_to(b)
	var ph := _rng.randf_range(0, 9)
	_grid("paint", 14, 72, func(i: int, u: float) -> Array:
		var t := i / 13.0
		var back := u > 0.5
		var q := (1.0 - u) * 2.0 if back else u * 2.0
		var fold := sin(q * long * 1.5 + ph) * 0.7 + sin(q * long * 3.1 + ph * 2.0) * 0.3
		var top := a.lerp(b, q) - Vector3(0, 4.0 * q * (1.0 - q) * long * 0.13, 0)
		var room := maxf(_above(top) - OVER_HEAD, 0.2)  # dół zasłony zostaje nad głową gracza
		var drop := (3.6 + 1.3 * sin(q * 9.0 + ph) + 0.9 * sin(q * 23.0 + ph)) * sin(PI * lerpf(0.12, 0.88, q))
		drop = minf(drop, room)
		if i == 13:
			lowest = minf(lowest, _above(top - Vector3(0, drop, 0)))
		var at := top - Vector3(0, drop * t, 0) + out * (0.4 * fold * (0.3 + 0.7 * t) + (0.09 if back else -0.09)) + along * 0.25 * sin(t * 5.0 + q * 7.0) * t
		var c := SILK_DEEP.lerp(SILK, clampf(0.5 + 0.45 * fold, 0.0, 1.0))
		c.a = clampf(0.8 + 0.2 * fold, 0.5, 1.0)
		return [at, c, Vector2.ZERO])
	return true


func _cocoon(from: Vector3, long: float, r: float) -> void:
	long = minf(long, _above(from) - r * 2.6 - OVER_HEAD)
	if long < 0.4:
		return
	cocoons += 1
	lowest = minf(lowest, _above(from) - long - r * 2.6)
	_thread([from, from - Vector3(0.05, long + r * 0.2, 0)], THREAD * 0.9, 2, false)
	_spool(from - Vector3(0.05, long + r * 2.6, 0), [Vector2(0.0, 0.0), Vector2(r * 0.6, r * 0.35), Vector2(r, r * 1.2), Vector2(r * 0.6, r * 2.2), Vector2(r * 0.12, r * 2.7), Vector2(0.0, r * 2.75)], 5.0, 0.2, SILK_DEEP, SILK, 14, 20)
