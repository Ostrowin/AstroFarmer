extends RefCounted
## Nowe olbrzymy lasu (krok 2 z docs/Las_nowy_styl_plan.md, przyjęte 2026-12-27): Towercap i Bellcap.
## ForestMushrooms używa ich w nowym wyglądzie lasu (look=new); szkic pokazuje tests/_forest_look_giants.gd.
## Gruby trzon z rozlaną stopą, łukiem i kołnierzem; kapelusz w kilku odmianach; 44 szerokie blaszki z rowkami.
##
## Siatki są jednostkowe: trzon ma promień 1 i wysokość 1 (od stopy w górę), kapelusz promień 1 (y = 0 na czubku trzonu).
## Łuk trzonu zaczyna się i kończy na osi, więc stopa i kapelusz stoją dokładnie tam, gdzie u starych olbrzymów.

const PAINT := preload("res://art/materials/forest_giant.gdshader")
const GILLS := preload("res://art/materials/forest_gills.gdshader")

## Decyzja autora: trzony grubsze o ok. 1/3.
const THICKER := 1.33
## Bok kawałka mapy (m): olbrzymy za plecami gracza się nie rysują.
const CHUNK := 100.0
const TOWER_VARIANTS := 4
const BELL_VARIANTS := 3

const STEM_LIGHT := Color("6a559c")
const STEM_DARK := Color("241a48")
const CAP_LIGHT := Color("7a4ab0")
const CAP_DARK := Color("38206c")
const CAP_SPOT := Color("a884d8")
const BELL_LIGHT := Color("2a6a80")
const BELL_DARK := Color("143a54")
const BELL_SPOT := Color("4a94a0")

## Wierzch kapelusza: (promień, wysokość) od środka do brzegu. Ostatni punkt to dolna krawędź, od niej idą blaszki.
const TOWER_CAPS := [
	[Vector2(0, 0.52), Vector2(0.32, 0.49), Vector2(0.66, 0.36), Vector2(0.94, 0.12), Vector2(1.1, -0.1), Vector2(0.96, -0.24)],  # kopuła
	[Vector2(0, 0.2), Vector2(0.35, 0.22), Vector2(0.74, 0.18), Vector2(0.99, 0.06), Vector2(1.05, -0.02), Vector2(1.0, -0.07)],  # szeroki, płaski
	[Vector2(0, 0.66), Vector2(0.16, 0.56), Vector2(0.45, 0.36), Vector2(0.82, 0.16), Vector2(1.05, -0.04), Vector2(1.0, -0.12)],  # z garbem
	[Vector2(0, 0.14), Vector2(0.3, 0.17), Vector2(0.62, 0.27), Vector2(0.92, 0.4), Vector2(1.06, 0.36), Vector2(1.0, 0.27)],  # lejek z podniesionym brzegiem
]
## To, co widać z dołu, różni odmiany najbardziej: przechył kapelusza (rad), falowanie brzegu i łuk trzonu.
const TOWER_LOOK := [[0.08, 1.0, 1.1], [0.3, 0.7, 1.9], [0.14, 2.4, 0.7], [0.12, 1.3, 1.5]]
const BELL_LOOK := [[0.1, 1.0, 2.4], [0.18, 1.0, 1.8], [0.05, 1.4, 2.9]]
const BELL_CAPS := [
	[Vector2(0, 1.0), Vector2(0.38, 0.93), Vector2(0.72, 0.64), Vector2(0.92, 0.22), Vector2(1.08, -0.14), Vector2(1.0, -0.26)],
	[Vector2(0, 1.22), Vector2(0.28, 1.08), Vector2(0.58, 0.7), Vector2(0.84, 0.24), Vector2(1.1, -0.12), Vector2(1.0, -0.24)],
	[Vector2(0, 0.82), Vector2(0.42, 0.79), Vector2(0.8, 0.54), Vector2(0.98, 0.16), Vector2(1.06, -0.16), Vector2(0.97, -0.28)],
]
## Trzon: (promień, wysokość). Rozlana stopa, zwężenie, zwisający kołnierz i czubek schowany w kapeluszu.
const TOWER_STEM := [Vector2(1.85, 0.0), Vector2(1.6, 0.016), Vector2(1.3, 0.04), Vector2(1.12, 0.085), Vector2(1.0, 0.2), Vector2(0.92, 0.33), Vector2(0.85, 0.46),
	Vector2(0.8, 0.6), Vector2(0.78, 0.72), Vector2(0.8, 0.82), Vector2(0.95, 0.895), Vector2(1.6, 0.9), Vector2(2.0, 0.912), Vector2(2.0, 0.932), Vector2(1.5, 0.95), Vector2(1.0, 0.968), Vector2(0.95, 1.04)]
const BELL_STEM := [Vector2(1.9, 0.0), Vector2(1.55, 0.03), Vector2(1.2, 0.09), Vector2(1.0, 0.22), Vector2(0.91, 0.34), Vector2(0.85, 0.46),
	Vector2(0.81, 0.58), Vector2(0.78, 0.7), Vector2(0.76, 0.88), Vector2(0.8, 1.06)]


# --- Siatki -------------------------------------------------------------------------------

static func stem_mesh(bell: bool, variant: int) -> ArrayMesh:
	var rng := _rng(bell, variant, 1)
	var lobes := rng.randi_range(5, 7)
	var turn := rng.randf_range(0, TAU)
	var bow := float((BELL_LOOK if bell else TOWER_LOOK)[variant][2])
	var profile := _smooth(BELL_STEM if bell else TOWER_STEM, 2)
	profile.reverse()  # od góry, jak kapelusz: wtedy ścianki patrzą na zewnątrz
	var light := BELL_LIGHT.lerp(STEM_LIGHT, 0.45) if bell else STEM_LIGHT
	var dark := BELL_DARK.lerp(STEM_DARK, 0.45) if bell else STEM_DARK
	var point := func(i: int, u: float) -> Array:
		var p: Vector2 = profile[i]
		var a := u * TAU
		var foot := 1.0 - smoothstep(0.0, 0.13, p.y)
		var lobe := sin(a * lobes + turn + sin(a * 2.0 + turn) * 0.7)
		var r := p.x * (1.0 + foot * 0.2 * lobe + 0.05 * sin(a * 3.0 + turn * 2.0 + p.y * 4.0))
		var bend := _bend(p.y)
		var at := Vector3(cos(a) * r + bow * bend, p.y, sin(a) * r + bow * 0.35 * bend * sin(TAU * p.y))
		if p.x > 1.0 and p.y > 0.8:  # kołnierz lekko przechylony
			at.y += 0.013 * (p.x - 0.9) * cos(a + turn)
		var streak := 0.5 + 0.5 * sin(a * lobes + turn + 1.2)
		var c := dark.lerp(light, clampf(0.35 + 0.45 * smoothstep(0.0, 0.35, p.y) + 0.3 * streak, 0.0, 1.0))
		c.a = lerpf(1.0, 0.5, smoothstep(0.75, 0.9, p.y)) * lerpf(0.65, 1.0, smoothstep(0.0, 0.04, p.y))
		return [at, c, Vector2(u, p.y)]
	var stem_paint := _paint(0.0, 4.0)
	stem_paint.set_shader_parameter("paint", 0.2)
	stem_paint.set_shader_parameter("grain", 1.0)
	var mesh := ArrayMesh.new()
	_add_grid(mesh, profile.size(), 18 if bell else 24, point, stem_paint)
	return mesh


## Powierzchnia 0: wierzch, 1: blaszki.
static func cap_mesh(bell: bool, variant: int) -> ArrayMesh:
	var profile: Array = _smooth((BELL_CAPS if bell else TOWER_CAPS)[variant], 2)
	var look: Array = (BELL_LOOK if bell else TOWER_LOOK)[variant]
	var lean := Basis(Vector3.RIGHT, look[0])
	var rng := _rng(bell, variant, 2)
	var phase := Vector2(rng.randf_range(0, TAU), rng.randf_range(0, TAU))
	var light := BELL_LIGHT if bell else CAP_LIGHT
	var dark := BELL_DARK if bell else CAP_DARK
	var spot := BELL_SPOT if bell else CAP_SPOT
	var spots: Array[Vector3] = []  # kilka wielkich plam zamiast drobnych kropek: x, z, promień
	for k in (3 if bell else 6):
		var a := k * 2.4 + phase.x
		var d := 0.25 + 0.55 * fposmod(k * 0.62, 1.0)
		spots.append(Vector3(cos(a) * d, sin(a) * d, rng.randf_range(0.13, 0.24)))
	var gills := 24 if bell else 44
	var rim: Vector2 = profile[-1]
	var top := func(i: int, u: float) -> Array:
		var p: Vector2 = profile[i]
		var at := _bent(Vector3(cos(u * TAU) * p.x, p.y, sin(u * TAU) * p.x), phase, look[1])
		var edge := smoothstep(0.7, 1.0, p.x)
		var c := light.lerp(dark, 0.55 * edge)
		var k := 0.0
		for s in spots:
			var wobble := 1.0 + 0.2 * sin(atan2(at.z - s.y, at.x - s.x) * 3.0 + s.x * 20.0)
			k = maxf(k, 1.0 - smoothstep(s.z * 0.75, s.z * 1.05, Vector2(at.x - s.x, at.z - s.y).length() * wobble))
		at.y += 0.018 * k * (1.0 - edge)
		c = c.lerp(spot, k * 0.75)
		c.a = 1.0
		return [lean * at, c, Vector2(u, p.x)]
	# Blaszki idą od krawędzi do trzonu; grzbiet w parzystej kolumnie, rowek w nieparzystej.
	var y_in := 0.16 if bell else 0.0
	var line := [Vector2(rim.x, rim.y), Vector2(0.94, lerpf(rim.y, y_in, 0.12)), Vector2(0.75, lerpf(rim.y, y_in, 0.5)),
		Vector2(0.5, lerpf(rim.y, y_in, 0.85)), Vector2(0.28, y_in), Vector2(0.1, y_in)]
	var under := func(i: int, u: float) -> Array:
		var p: Vector2 = line[i]
		var column := roundi(u * gills * 2.0)
		var at := _bent(Vector3(cos(u * TAU) * p.x, p.y, sin(u * TAU) * p.x), phase, look[1])
		if i > 0 and column % 2 == 1:  # na samej krawędzi blaszki leżą na brzegu wierzchu, więc nie ma szpar
			at.y += p.x * TAU / gills * 0.55
		return [lean * at, Color.WHITE, Vector2(u * gills, clampf((p.x - 0.1) / 0.9, 0.0, 1.0))]
	var mesh := ArrayMesh.new()
	_add_grid(mesh, profile.size(), gills * 2, top, _paint(0.025, 5.0))
	_add_grid(mesh, line.size(), gills * 2, under, _gill_paint(bell))
	return mesh


## Nierówny, miejscami opadający brzeg; ta sama funkcja dla wierzchu i blaszek.
static func _bent(p: Vector3, phase: Vector2, waves: float) -> Vector3:
	var r := Vector2(p.x, p.z).length()
	var a := atan2(p.z, p.x)
	var k := r * r * r
	var wide := 1.0 + 0.05 * k * sin(a * 3.0 + phase.x) + 0.03 * k * sin(a * 5.0 + phase.y)
	return Vector3(p.x * wide, p.y - 0.06 * k * (0.5 + 0.5 * sin(a * 2.0 + phase.y)) - 0.03 * waves * k * sin(a * 5.0 + phase.x), p.z * wide)


## Siatka obrotowa: `point(wiersz, u 0..1)` zwraca [pozycja, kolor, UV]. Normalne gładkie, także na szwie.
static func _add_grid(mesh: ArrayMesh, rows: int, columns: int, point: Callable, material: Material) -> void:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var w := columns + 1
	for i in rows:
		for j in w:
			var q: Array = point.call(i, float(j) / columns)
			v.append(v[i * w] if j == columns else q[0])
			c.append(q[1])
			uv.append(q[2])
	var sum := PackedVector3Array()
	sum.resize(v.size())
	var index := PackedInt32Array()
	for i in rows - 1:
		for j in columns:
			var a := i * w + j
			for t: Array in [[a, a + w, a + 1], [a + 1, a + w, a + w + 1]]:
				var n := (v[t[2]] - v[t[0]]).cross(v[t[1]] - v[t[0]])
				if n.length_squared() < 1e-14:
					continue
				index.append_array(t)
				for k: int in t:
					sum[k - columns if k % w == columns else k] += n
	for i in rows:
		if v[i * w].distance_to(v[i * w + columns / 2]) < 1e-5:  # środek kapelusza: jeden punkt
			for j in range(1, columns):
				sum[i * w] += sum[i * w + j]
			for j in range(1, columns):
				sum[i * w + j] = sum[i * w]
		sum[i * w + columns] = sum[i * w]
	for i in sum.size():
		sum[i] = sum[i].normalized()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = sum
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = index
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)


## Krzywa przez punkty, bez kantów.
static func _smooth(points: Array, steps: int) -> Array:
	var out := []
	for i in points.size() - 1:
		var a: Vector2 = points[maxi(i - 1, 0)]
		var b: Vector2 = points[i]
		var c: Vector2 = points[i + 1]
		var d: Vector2 = points[mini(i + 2, points.size() - 1)]
		for k in steps:
			var p := b.cubic_interpolate(c, a, d, float(k) / steps)
			out.append(Vector2(maxf(p.x, 0.0), p.y))
	out.append(points[-1])
	return out


static func _rng(bell: bool, variant: int, part: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1000 + variant * 10 + part + (500 if bell else 0)
	return rng


static func _paint(wave: float, size: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PAINT
	m.set_shader_parameter("wave", wave)
	m.set_shader_parameter("paint_size", size)
	return m


static func _gill_paint(bell: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = GILLS
	if bell:  # róż to tylko mały dodatek: słabszy od turkusu
		m.set_shader_parameter("bright", Color("ff6ac8"))
		m.set_shader_parameter("deep", Color("6a1a68"))
		m.set_shader_parameter("glow", 0.9)
	return m


# --- Ustawienie ------------------------------------------------------------------------------

## Opis olbrzymów i Bellcapów z ForestMushrooms: {"base", "up", "height", "radius", "stem", "spin", "bell", "variant"};
## `stem` to nowa grubość. Miejsca i wysokości bez zmian.
static func places(giants: Array[Dictionary], bells: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for g in giants:
		out.append({"base": g["base"], "up": Basis.from_euler(g["tilt"]).y, "height": g["height"], "radius": g["radius"],
			"stem": float(g["stem"]) * THICKER, "spin": g["spin"], "bell": false})
	for b in bells:
		var radius: float = b["radius"]
		out.append({"base": b["base"], "up": Basis.from_euler(b["tilt"]).y, "height": float(b["height"]) - 0.1 * radius, "radius": radius,
			"stem": 0.1 + radius * 0.2, "spin": b["spin"], "bell": true})
	_untangle(out)
	return out


## To samo dla gotowego, starego lasu (szkic). Bellcapów skrypt gry nie zapamiętuje, więc powtarzamy jego losowanie:
## to samo ziarno daje te same miejsca.
static func places_of(old: ForestMushrooms) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive((old.get("_terrain") as ForestTerrain).level_seed, "mushrooms")
	old._place_giants(rng)
	return places(old.giants, old._place_bells(rng))


## Punkt na skórze trzonu `height` m nad ziemią, od strony `out` (wektor poziomy długości 1). Dla roślin na trzonach.
static func on_stem(g: Dictionary, height: float, out: Vector3) -> Vector3:
	if g.get("kind", "old") != "old":
		return _on_axes(g, height, out)
	var x := transforms(g)[0]
	var length := x.basis.y.length()
	var y := clampf((height + 0.5) / length, 0.0, 1.0)
	var bow: float = (BELL_LOOK if g["bell"] else TOWER_LOOK)[g["variant"]][2]
	var bend := _bend(y)
	var r := _radius(BELL_STEM if g["bell"] else TOWER_STEM, y) * float(g["stem"])
	return x * Vector3(bow * bend, y, bow * 0.35 * bend * sin(TAU * y)) + out * r * 0.95


## Krzywy olbrzym (ForestGiantShapes): punkt na tym trzonie, który jest najbliżej strony `out`.
static func _on_axes(g: Dictionary, height: float, out: Vector3) -> Vector3:
	var base: Vector3 = g["base"]
	if g["kind"] == "tiers":  # wyżej jest pierwszy talerz
		height = minf(height, float(g["height"]) * 0.33)
	var best := base
	var far := -INF
	for axis: Array in g["axes"]:
		for i in range(1, axis.size()):
			var a: Vector3 = axis[i - 1][0]
			var b: Vector3 = axis[i][0]
			if b.y < base.y + height and i < axis.size() - 1:
				continue
			var t := clampf((base.y + height - a.y) / maxf(b.y - a.y, 0.01), 0.0, 1.0)
			var p := a.lerp(b, t) + out * lerpf(axis[i - 1][1], axis[i][1], t) * 0.95
			if (p - base).dot(out) > far:
				far = (p - base).dot(out)
				best = p
			break
	return best


## Łuk trzonu: zero przy ziemi (tam stoi kolizja) i zero pod kapeluszem.
static func _bend(y: float) -> float:
	return sin(PI * clampf(y, 0.0, 1.0)) * smoothstep(0.0, 0.55, y)


static func _radius(profile: Array, y: float) -> float:
	for i in profile.size() - 1:
		var p: Vector2 = profile[i]
		var q: Vector2 = profile[i + 1]
		if y <= q.y:
			return lerpf(p.x, q.x, clampf((y - p.y) / maxf(q.y - p.y, 0.0001), 0.0, 1.0))
	return (profile[-1] as Vector2).x


## Odmiana i obrót kapelusza tak dobrane, żeby zachodzące na siebie olbrzymy się rozmijały. Miejsca i wysokości bez zmian.
static func _untangle(at: Array[Dictionary]) -> void:
	var near: Array[PackedInt32Array] = []
	var frames: Array[Transform3D] = []
	var towers := 0
	for i in at.size():
		var g := at[i]
		g["variant"] = i % (BELL_VARIANTS if g["bell"] else TOWER_VARIANTS)
		if g["bell"]:
			continue
		towers = i + 1
		var list := PackedInt32Array()
		for j in at.size():
			if j != i and not at[j]["bell"] and _top(g).distance_to(_top(at[j])) < (float(g["radius"]) + float(at[j]["radius"])) * 1.12:
				list.append(j)
		near.append(list)
		frames.append(_cap_frame(g))
	for turn in 2:  # kolejne przejścia, bo sąsiad też mógł się obrócić
		var clean := true
		for i in towers:
			if near[i].is_empty():
				continue
			var g := at[i]
			var first: int = g["variant"]
			var spin: float = g["spin"]
			var best := 1 << 30
			var other := g.duplicate()
			for k in TOWER_VARIANTS * 8:
				other["variant"] = (first + k) % TOWER_VARIANTS
				other["spin"] = spin + float(k / TOWER_VARIANTS) * TAU / 8.0
				var frame := _cap_frame(other)
				var hits := 0
				for j in near[i]:
					hits += _inside(frame, other["variant"], frames[j], at[j]["variant"], best - hits)
					if hits < best:
						hits += _inside(frames[j], at[j]["variant"], frame, other["variant"], best - hits)
					if hits >= best:
						break
				if hits < best:
					best = hits
					g["variant"] = other["variant"]
					g["spin"] = other["spin"]
					frames[i] = frame
				if best == 0:
					break
			clean = clean and best == 0
		if clean:
			return
	# Nadal zachodzą: węższe kapelusze, najpierw mniejszy z pary, potem większy. Miejsca i wysokości zostają.
	var least: Array[float] = []
	for i in towers:
		least.append(float(at[i]["radius"]) * 0.7)
	for i in towers:
		for j in near[i]:
			if j > i:
				continue
			var small := i if float(at[i]["radius"]) < float(at[j]["radius"]) else j
			for k: int in [small, i + j - small]:
				while float(at[k]["radius"]) > least[k] and overlap(at[i], at[j]) > 0:
					at[k]["radius"] = float(at[k]["radius"]) * 0.94


static func _top(g: Dictionary) -> Vector3:
	return (g["base"] as Vector3) + (g["up"] as Vector3) * float(g["height"])


static var _ring := _circle()


static func _circle() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 10:
		out.append(Vector2.from_angle(TAU * i / 10.0))
	return out


## Ile punktów jednego kapelusza leży wewnątrz drugiego (0 = rozmijają się).
static func overlap(a: Dictionary, b: Dictionary) -> int:
	var fa := _cap_frame(a)
	var fb := _cap_frame(b)
	return _inside(fa, a["variant"], fb, b["variant"], 1 << 30) + _inside(fb, b["variant"], fa, a["variant"], 1 << 30)


## Punkty kapelusza `a` wewnątrz kapelusza `b`; przerywa po `enough` trafieniach.
static func _inside(a: Transform3D, va: int, b: Transform3D, vb: int, enough: int) -> int:
	var to := b.affine_inverse() * a
	var pa: Array = TOWER_CAPS[va]
	var pb: Array = TOWER_CAPS[vb]
	var rim := (pb[-1] as Vector2).y
	var hits := 0
	for r: float in [1.05, 0.8, 0.5]:
		for y: float in [_height(pa, r), (pa[-1] as Vector2).y * r]:
			var start := to * Vector3(0, y, 0)
			for i in 10:
				var q := start + to.basis.x * (_ring[i].x * r) + to.basis.z * (_ring[i].y * r)
				var d := q.x * q.x + q.z * q.z
				if d > 1.1664 or q.y > 0.75 or q.y < -0.35:
					continue
				d = sqrt(d)
				if q.y < _height(pb, d) + 0.04 and q.y > minf(rim * d, 0.0) - 0.05:
					hits += 1
					if hits >= enough:
						return hits
	return hits


static func _cap_frame(g: Dictionary) -> Transform3D:
	return transforms(g)[1] * Transform3D(Basis(Vector3.RIGHT, TOWER_LOOK[g["variant"]][0]), Vector3.ZERO)


## Wysokość wierzchu kapelusza w odległości `r` od środka.
static func _height(profile: Array, r: float) -> float:
	for i in profile.size() - 2:
		var p: Vector2 = profile[i]
		var q: Vector2 = profile[i + 1]
		if r <= q.x:
			return lerpf(p.y, q.y, (r - p.x) / maxf(q.x - p.x, 0.001))
	return (profile[-2] as Vector2).y


## Stare grupy: trzony olbrzymów, kapelusze olbrzymów, trzony Bellcapów, kapelusze Bellcapów.
static func old_nodes(old: ForestMushrooms) -> Array[MultiMeshInstance3D]:
	var out: Array[MultiMeshInstance3D] = []
	for n in old.get_children():
		if n is MultiMeshInstance3D and n.name != &"Glowcaps":
			out.append(n)
	return out


## Cały las nowych olbrzymów, podzielony na kawałki mapy.
static func build(at: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.name = "NewGiants"
	var groups := {}
	for i in at.size():
		var g := at[i]
		var base: Vector3 = g["base"]
		var variant: int = g.get("variant", i % (BELL_VARIANTS if g["bell"] else TOWER_VARIANTS))
		var key := [g["bell"], variant, floori(base.x / CHUNK), floori(base.z / CHUNK)]
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(g)
	var meshes := {}
	for key: Array in groups:
		var kind := [key[0], key[1]]
		if not meshes.has(kind):
			meshes[kind] = [stem_mesh(key[0], key[1]), cap_mesh(key[0], key[1])]
		var stems: Array[Transform3D] = []
		var caps: Array[Transform3D] = []
		for g: Dictionary in groups[key]:
			var pair := transforms(g)
			stems.append(pair[0])
			caps.append(pair[1])
		_add_group(root, meshes[kind][0], stems)
		_add_group(root, meshes[kind][1], caps)
	return root


## [trzon, kapelusz] jednego grzyba. Stopa jest wkopana, kapelusz zostaje na starej wysokości.
static func transforms(g: Dictionary) -> Array[Transform3D]:
	var up: Vector3 = g["up"]
	var side := up.cross(Vector3(0, 0, 1)).normalized()
	var turn := Basis(side, up, side.cross(up)) * Basis(Vector3.UP, g["spin"])
	var sunk := 0.5 if not g["bell"] else 0.3
	var base: Vector3 = g["base"] - up * sunk
	var length: float = float(g["height"]) + sunk
	var r: float = g["stem"]
	var out: Array[Transform3D] = [
		Transform3D(turn * Basis.from_scale(Vector3(r, length, r)), base),
		Transform3D(turn * Basis.from_scale(Vector3.ONE * float(g["radius"])), base + up * length)]
	return out


static func _add_group(root: Node3D, mesh: Mesh, at: Array[Transform3D]) -> void:
	var mm := MultiMeshInstance3D.new()
	mm.multimesh = MultiMesh.new()
	mm.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mm.multimesh.mesh = mesh
	mm.multimesh.instance_count = at.size()
	for i in at.size():
		mm.multimesh.set_instance_transform(i, at[i])
	mm.set_meta("no_outline", true)
	root.add_child(mm)
