extends RefCounted
## Nowe jaskinie lasu (krok 5 z docs/Las_nowy_styl_plan.md, uwagi autora z 2026-12-27). NARZĘDZIE SZKICU, gra go nie używa.
## Kilka nieregularnych komór połączonych krętymi korytarzami, wnęki z pleśnią, stalagmity, stalaktyty i kolumny.
##
## plan():  rzut z góry w układzie jaskini: wejście w (0, 0), w głąb idzie +X.
## place(): ustawia rzut na mapie z dala od kanionu, dołów, wioski, Polany, areny, lądowiska i innych jaskiń.
## Rock:    bryła z pola odległości (komory i korytarze wycięte z masywu), więc ściany, próg i kopiec to jedna skała.
##          Wysokości liczą się od podłogi, a podłoga to teren (mapa wysokości), tak jak dziś.

const PAINT := preload("res://art/materials/forest_giant.gdshader")
const MOLD := preload("res://art/materials/forest_mold.gdshader")

const WALL := 3.0            # grubość skały nad i obok komór
const CELL := 0.8            # oczko siatki skały (m)
const MAX_SLOPE := 0.16      # nachylenie podłogi między komorami (ok. 9 stopni)
## Tyle wolnego (m) od osi korytarza do nacieków: gracz, kamera i największy stwór mijają je bez ocierania.
const LANE := 1.9

const ROCK_LIGHT := Color("6a5890")
const ROCK_DARK := Color("2c2050")
const ROCK_IN := Color("625aa8")
const ROCK_IN_DARK := Color("15133a")
const DRIP := Color("8478b4")
const MOLD_BRIGHT := Color("2cc4cc")


# --- Rzut z góry -----------------------------------------------------------------------------

## {"rooms": [{"at", "r": Vector2, "turn", "h"}], "halls": [{"pts": Array[Vector2], "w", "h", "from", "to"}], "niches", "rocks", "drips"}
static func plan(cave_seed: int, hollow: bool) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	for attempt in 60:
		rng.seed = Seeds.derive(cave_seed, "plan", attempt)
		var p := _try_plan(rng, hollow)
		if _apart(p):
			_furnish(p, rng, hollow)
			return p
	push_error("Jaskinia %d: nie ma układu bez nachodzących komór" % cave_seed)
	return {}


static func _try_plan(rng: RandomNumberGenerator, hollow: bool) -> Dictionary:
	var p := {"rooms": [], "halls": [], "niches": [], "rocks": [], "drips": [], "hollow": hollow}
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	# Przedsionek zakręca, więc światło z zewnątrz gaśnie po kilku krokach.
	var end := _hall(p, Vector2(-5.0, 0.0), 0.0, 14.0, side * rng.randf_range(0.6, 0.9), 3.2, 5.6, -1, 0)
	if hollow:
		end = _room(p, end, rng.randf_range(7.0, 8.0), 6.8, rng)
		end = _hall(p, end[0], end[1] + side * 0.5, 11.0, side * rng.randf_range(0.4, 0.7), 2.6, 4.8, 0, 1)
		end = _room(p, end, rng.randf_range(12.5, 13.5), 12.0, rng)
		var main: Dictionary = p["rooms"][1]
		for k in 2:  # wielka sala jest rozdrożem, obie odnogi to ślepe komory ze znajdźkami
			var a: float = end[1] + (side * rng.randf_range(0.55, 0.8) if k == 0 else -side * rng.randf_range(0.95, 1.2))
			var from: Vector2 = main["at"] + Vector2.from_angle(a) * edge(main, a) * 0.8
			var tip := _hall(p, from, a, rng.randf_range(10.0, 12.0), (side if k == 0 else -side) * rng.randf_range(0.3, 0.6), 2.5, 4.6, 1, 2 + k)
			_room(p, tip, rng.randf_range(7.5, 8.5) if k == 0 else rng.randf_range(6.0, 7.0), 7.5 if k == 0 else 6.0, rng)
	else:
		end = _room(p, end, rng.randf_range(6.3, 7.3), 6.4, rng)
		end = _hall(p, end[0], end[1] + side * 0.45, 10.0, side * rng.randf_range(0.4, 0.8), 2.6, 4.7, 0, 1)
		end = _room(p, end, rng.randf_range(9.4, 10.4), 8.8, rng)
		end = _hall(p, end[0], end[1] + side * rng.randf_range(0.3, 0.7), 9.0, side * rng.randf_range(0.3, 0.6), 2.45, 4.5, 1, 2)
		_room(p, end, rng.randf_range(5.2, 6.2), 5.6, rng)
	return p


## Korytarz: łuk od `from`, środek trochę węższy. Zwraca [koniec, kierunek].
static func _hall(p: Dictionary, from: Vector2, heading: float, length: float, bend: float, w: float, h: float, a: int, b: int) -> Array:
	var pts: Array[Vector2] = [from]
	var steps := 8
	var at := from
	for i in steps:
		at += Vector2.from_angle(heading + bend * (i + 0.5) / steps) * length / steps
		pts.append(at)
	p["halls"].append({"pts": pts, "w": w, "h": h, "from": a, "to": b})
	return [at, heading + bend]


## Komora na końcu korytarza: krzywa elipsa. Zwraca [wylot po drugiej stronie, kierunek].
static func _room(p: Dictionary, end: Array, r: float, h: float, rng: RandomNumberGenerator) -> Array:
	var heading: float = end[1]
	var room := {"r": Vector2(r * rng.randf_range(1.05, 1.2), r * rng.randf_range(0.8, 0.92)), "turn": rng.randf_range(-0.7, 0.7) + heading, "h": h}
	room["at"] = (end[0] as Vector2) + Vector2.from_angle(heading) * edge(room, heading) * 0.8
	p["rooms"].append(room)
	return [(room["at"] as Vector2) + Vector2.from_angle(heading) * edge(room, heading) * 0.75, heading]


## Odległość od środka komory do ściany w kierunku `a`.
static func edge(room: Dictionary, a: float) -> float:
	var r: Vector2 = room["r"]
	var d := Vector2.from_angle(a - float(room["turn"]))
	return 1.0 / sqrt(d.x * d.x / (r.x * r.x) + d.y * d.y / (r.y * r.y))


## Komory i korytarze, które się nie łączą, dzieli skała.
static func _apart(p: Dictionary) -> bool:
	var rooms: Array = p["rooms"]
	for i in rooms.size():
		for j in i:
			if rooms[i]["at"].distance_to(rooms[j]["at"]) < rooms[i]["r"].x + rooms[j]["r"].x + 3.0:
				return false
		for hall: Dictionary in p["halls"]:
			if hall["from"] == i or hall["to"] == i:
				continue
			for q: Vector2 in hall["pts"]:
				if q.distance_to(rooms[i]["at"]) < rooms[i]["r"].x + hall["w"] + 2.5:
					return false
	var halls: Array = p["halls"]
	for i in halls.size():
		for j in i:
			for q: Vector2 in halls[i]["pts"]:
				if Rock.hall_distance(halls[j], q)[0] < halls[i]["w"] + halls[j]["w"] + 2.0:
					return false
	return true


## Wnęki, głazy przy ścianach i nacieki. Mało, a duże.
static func _furnish(p: Dictionary, rng: RandomNumberGenerator, hollow: bool) -> void:
	# Pleśń po obu stronach wejścia: z daleka widać, że tu się wchodzi.
	var door: Dictionary = p["halls"][0]
	for side: float in [-1.0, 1.0]:
		_hall_niche(p, door, 5, side, 1.9, 0.9)
	# W każdym korytarzu jedna mała wnęka: światełko, do którego się idzie.
	for i in range(1, p["halls"].size()):
		var hall: Dictionary = p["halls"][i]
		var pts: Array[Vector2] = hall["pts"]
		var lit := 1.0 if rng.randf() < 0.5 else -1.0
		_hall_niche(p, hall, 5, lit, 1.6, 1.1)
		# Duże formy zamiast gładkich ścian: gruba półka, występ przy ziemi i naciek u stropu.
		for form: Array in [[3, -lit, 2.3, 2.3, 2.6], [6, -lit, 0.4, 1.9, 1.3], [2, lit, 1.1, 1.8, 1.8]]:
			var k: int = form[0]
			var out := (pts[k + 1] - pts[k - 1]).orthogonal().normalized() * float(form[1])
			p["rocks"].append({"at": pts[k] + out * (float(hall["w"]) + float(form[3]) - 0.75), "y": form[2], "r": form[3], "flat": form[4]})
		var up := (pts[5] - pts[3]).orthogonal().normalized() * -lit
		p["drips"].append({"at": pts[4] + up * float(hall["w"]) * 0.72, "r": 0.5, "kind": "down", "room": hall["to"], "seed": rng.randi() % 1000, "tall": 0.3})
	var rooms: Array = p["rooms"]
	for i in rooms.size():
		var room: Dictionary = rooms[i]
		var r: Vector2 = room["r"]
		var big := r.x > 10.0
		var used: Array[float] = []
		for k in (4 if big else 2):  # wnęki z pleśnią, z dala od wylotów korytarzy
			var a := _free_angle(p, i, used, rng, 2.4)
			if a == INF:
				continue
			used.append(a)
			var size := rng.randf_range(1.6, 2.3) * (1.25 if big else 1.0)
			p["niches"].append({"at": room["at"] + Vector2.from_angle(a) * edge(room, a) * 1.03, "y": rng.randf_range(1.3, 2.4), "r": size, "out": a, "room": i})
		for k in (5 if big else 3):
			var a := _free_angle(p, i, used, rng, 2.0)
			if a == INF:
				continue
			used.append(a)
			p["rocks"].append({"at": room["at"] + Vector2.from_angle(a) * edge(room, a) * 0.98, "y": rng.randf_range(0.0, 1.2), "r": rng.randf_range(1.3, 2.2)})
		var kinds := ["column", "column", "column", "pair", "pair", "pair", "up", "up", "down", "down", "down"] if big else ["column", "pair", "pair", "up", "down", "down"]
		if r.x < 7.0:
			kinds = ["column" if i == rooms.size() - 1 else "pair", "up", "down"]
		for kind: String in kinds:
			for attempt in 40:
				var a := rng.randf_range(0, TAU)
				var d := rng.randf_range(0.42, 0.62) if kind == "column" else rng.randf_range(0.5, 0.82)
				var at: Vector2 = room["at"] + Vector2.from_angle(a) * edge(room, a) * d
				var thick := {"column": rng.randf_range(0.8, 1.15), "pair": rng.randf_range(0.6, 0.85), "up": rng.randf_range(0.6, 1.0), "down": rng.randf_range(0.55, 0.9)}[kind] as float
				if big:
					thick *= 1.35
				if _spot_free(p, at, thick, kind == "down"):
					p["drips"].append({"at": at, "r": thick, "kind": kind, "room": i, "seed": rng.randi() % 1000, "tall": rng.randf_range(0.28, 0.45)})
					break


static func _hall_niche(p: Dictionary, hall: Dictionary, i: int, side: float, y: float, r: float) -> void:
	var pts: Array[Vector2] = hall["pts"]
	var out := (pts[i + 1] - pts[i - 1]).orthogonal().normalized() * side
	p["niches"].append({"at": pts[i] + out * float(hall["w"]), "y": y, "r": r, "out": out.angle(), "room": hall["to"]})


static func _free_angle(p: Dictionary, i: int, used: Array[float], rng: RandomNumberGenerator, gap: float) -> float:
	var room: Dictionary = p["rooms"][i]
	for attempt in 40:
		var a := rng.randf_range(0, TAU)
		var at: Vector2 = room["at"] + Vector2.from_angle(a) * edge(room, a)
		var ok := true
		for hall: Dictionary in p["halls"]:
			ok = ok and Rock.hall_distance(hall, at)[0] > hall["w"] + gap
		for other in used:
			ok = ok and absf(angle_difference(a, other)) * edge(room, a) > gap * 1.6
		if ok:
			return a
	return INF


static func _spot_free(p: Dictionary, at: Vector2, r: float, hangs: bool) -> bool:
	for lane: Array in lanes(p):
		for i in lane.size() - 1:
			if not hangs and at.distance_to(Geometry2D.get_closest_point_to_segment(at, lane[i], lane[i + 1])) < r * 1.5 + LANE:
				return false
	for other: Dictionary in p["drips"]:
		if at.distance_to(other["at"]) < (r + other["r"]) * 1.4 + 1.6:
			return false
	return true


## Drogi przejścia: korytarze przedłużone do środka komór. Nic na nich nie stoi.
static func lanes(p: Dictionary) -> Array:
	var out := []
	for hall: Dictionary in p["halls"]:
		var lane: Array[Vector2] = []
		if hall["from"] >= 0:
			lane.append(p["rooms"][hall["from"]]["at"])
		lane.append_array(hall["pts"])
		lane.append(p["rooms"][hall["to"]]["at"])
		out.append(lane)
	return out


# --- Miejsce na mapie ---------------------------------------------------------------------------

## Układ razem z miejscem: gdy jeden się nie mieści, próbuje następnych. Zwraca [rzut, Transform2D] albo [].
static func settle(cave_seed: int, hollow: bool, terrain: ForestTerrain, taken: Array, rng: RandomNumberGenerator) -> Array:
	for k in 8:
		var p := plan(Seeds.derive(cave_seed, "try", k), hollow)
		var x: Variant = null if p.is_empty() else place(p, terrain, taken, rng, 800)
		if x != null:
			return [p, x]
	return []

## Szuka miejsca. Zwraca Transform2D (układ jaskini -> mapa) albo null. `taken`: kółka już postawionych jaskiń.
static func place(p: Dictionary, terrain: ForestTerrain, taken: Array, rng: RandomNumberGenerator, tries := 1500) -> Variant:
	var circles := Rock.footprint(p)
	var middle := Vector2.ZERO
	for c: Array in circles:
		middle += (c[0] as Vector2) / circles.size()
	var lim := terrain.half_size - 18.0
	for attempt in tries:
		var angle := rng.randf_range(-PI, PI)
		var spot := Vector2(rng.randf_range(-lim + 20.0, lim - 20.0), rng.randf_range(-lim + 20.0, lim - 20.0))
		var x := Transform2D(angle, spot - middle.rotated(angle))
		# Wejście mniej więcej w stronę lądowiska: gracz ma je zobaczyć, idąc od startu.
		if absf(angle_difference((-x.x).angle(), (terrain.pad_center - x.origin).angle())) > 1.75:
			continue
		var ok := true
		for c: Array in circles:
			if not _free(x * (c[0] as Vector2), c[1], terrain, lim, taken):
				ok = false
				break
		if ok and _free(x * Vector2(-9.0, 0.0), 3.5, terrain, lim, taken):  # wolny plac przed wejściem
			return x
	return null


static func _free(q: Vector2, r: float, terrain: ForestTerrain, lim: float, taken: Array) -> bool:
	if absf(q.x) > lim - r or absf(q.y) > lim - r or q.distance_to(terrain.pad_center) < 30.0 + r:
		return false
	for zone: Array in [[terrain.arena, 14.0], [terrain.village, 12.0], [terrain.glade, 10.0]]:
		var z: Vector4 = zone[0]
		if z.z > 0.0 and q.distance_to(Vector2(z.x, z.y)) < z.z + zone[1] + r:
			return false
	for t: Array in taken:
		if q.distance_to(t[0]) < t[1] + r + 8.0:
			return false
	return not terrain._blocked(q, r + 2.0)


## Wysokość podłogi każdej komory z terenu, z łagodnym spadkiem w korytarzach. Wejście stoi na ziemi.
static func set_floors(p: Dictionary, height: Callable) -> void:
	p["door_floor"] = height.call(Vector2.ZERO)
	for hall: Dictionary in p["halls"]:
		var from: Variant = null if hall["from"] < 0 else p["rooms"][hall["from"]]
		var f0: float = p["door_floor"] if from == null else from["floor"]
		var room: Dictionary = p["rooms"][hall["to"]]
		var run := 0.0
		for i in hall["pts"].size() - 1:
			run += hall["pts"][i].distance_to(hall["pts"][i + 1])
		room["floor"] = clampf(height.call(room["at"]), f0 - run * MAX_SLOPE, f0 + run * MAX_SLOPE)
		hall["f0"] = f0
		hall["f1"] = room["floor"]


# --- Skała ----------------------------------------------------------------------------------------

class Rock:
	var p: Dictionary
	var lo: Vector2
	var nx := 0
	var ny := 0
	var nz := 0
	var solid := PackedFloat32Array()   # < 0 = skała
	var hollow := PackedFloat32Array()  # < 0 = wnętrze
	var floors := PackedFloat32Array()  # podłoga w kolumnie (x, z)
	var part := PackedInt32Array()      # komora najbliższa kolumnie
	const LOW := -1.6

	var _soft := FastNoiseLite.new()
	var _rough := FastNoiseLite.new()

	func _init(plan_: Dictionary, noise_seed: int) -> void:
		p = plan_
		_soft.seed = noise_seed
		_soft.frequency = 0.075
		_soft.fractal_octaves = 2
		_rough.seed = noise_seed + 1
		_rough.frequency = 0.26
		_rough.fractal_octaves = 1
		var hi := Vector2(-INF, -INF)
		lo = Vector2(INF, INF)
		var top := 0.0
		for c: Array in footprint(p):
			lo = lo.min((c[0] as Vector2) - Vector2.ONE * (c[1] + 5.0))
			hi = hi.max((c[0] as Vector2) + Vector2.ONE * (c[1] + 5.0))
		for room: Dictionary in p["rooms"]:
			top = maxf(top, room["h"])
		nx = ceili((hi.x - lo.x) / CELL) + 1
		nz = ceili((hi.y - lo.y) / CELL) + 1
		ny = ceili((top + WALL + 3.5 - LOW) / CELL) + 1
		solid.resize(nx * ny * nz)
		hollow.resize(nx * ny * nz)
		floors.resize(nx * nz)
		part.resize(nx * nz)
		for z in nz:
			for x in nx:
				_column(x, z)
		_fill_bubbles()

	## Puste miejsca w skale, do których nie ma wejścia, zamieniają się w skałę.
	func _fill_bubbles() -> void:
		var seen := PackedByteArray()
		seen.resize(solid.size())
		var door := ((Vector2(1.0, 0.0) - lo) / CELL).round()
		var queue := PackedInt32Array()
		queue.resize(solid.size())  # stały rozmiar: skracanie listy kopiowałoby ją za każdym razem
		queue[0] = (int(door.y) * ny + int((1.6 - LOW) / CELL)) * nx + int(door.x)
		seen[queue[0]] = 1
		var head := 0
		var tail := 1
		var steps := PackedInt32Array([1, -1, nx, -nx, nx * ny, -nx * ny])
		while head < tail:
			var i := queue[head]
			head += 1
			for s in steps:
				var j := i + s
				if j >= 0 and j < seen.size() and seen[j] == 0 and solid[j] > 0.0 and hollow[j] < 0.0:
					seen[j] = 1
					queue[tail] = j
					tail += 1
		for i in solid.size():
			if seen[i] == 0 and solid[i] > 0.0 and hollow[i] < 0.0:
				solid[i] = -solid[i]
				hollow[i] = -hollow[i]

	func _column(x: int, z: int) -> void:
		var q := lo + Vector2(x, z) * CELL
		# Najpierw odległości w rzucie (raz na kolumnę), potem tani przebieg po wysokości.
		var prims := []  # [odległość w rzucie jako ułamek, promień, wysokość]
		var weight := 0.0
		var floor_y := 0.0
		var near := INF
		var narrow := 0.0
		for i in p["rooms"].size():
			var room: Dictionary = p["rooms"][i]
			var r: Vector2 = room["r"]
			var d: Vector2 = (q - (room["at"] as Vector2)).rotated(-float(room["turn"]))
			# Nierówny obrys: wielkie wypukłości zamiast elipsy.
			var a := atan2(d.y, d.x)
			var lumpy := 1.0 + 0.1 * sin(a * 3.0 + i * 2.0) + 0.07 * sin(a * 5.0 + i * 4.3)
			var u := Vector2(d.x / r.x, d.y / r.y).length() / lumpy
			prims.append([u, minf(r.x, r.y), float(room["h"]), 0.2, u])
			var away := maxf(u - 1.0, 0.0) * r.y
			var w := 1.0 / (0.3 + away * away)
			weight += w
			floor_y += w * float(room["floor"])
			if away < near:
				near = away
				part[z * nx + x] = i
		for hall: Dictionary in p["halls"]:
			var dt: Array = hall_distance(hall, q)
			var t: float = dt[1]
			var w_here := float(hall["w"]) * (1.0 - 0.12 * sin(PI * t))
			var cover := float(dt[0])
			if hall["from"] < 0:  # przedsionek wystaje z kopca, więc wejście jest otwarte
				cover = maxf(cover, Vector2(maxf(3.6 - q.x, 0.0), maxf(cover - w_here, 0.0)).length())
			prims.append([float(dt[0]) / w_here, w_here, float(hall["h"]), 0.3, cover / w_here])
			var away := maxf(float(dt[0]) - w_here, 0.0)
			var w := 1.0 / (0.3 + away * away)
			weight += w
			floor_y += w * lerpf(hall["f0"], hall["f1"], smoothstep(0.0, 1.0, t))
			narrow = maxf(narrow, 1.0 - smoothstep(0.0, 1.5, away))
		floors[z * nx + x] = floor_y / weight
		var bumps := []
		for list: Array in [["niches", -1.0], ["rocks", 1.0]]:
			for n: Dictionary in p[list[0]]:
				var d: float = q.distance_to(n["at"])
				if d < float(n["r"]) + 6.0:
					bumps.append([d, float(n["y"]), float(n["r"]), list[1], float(n.get("flat", 1.0))])
		for y in ny:
			var h := LOW + y * CELL
			var inside := 1e3
			var hull := 1e3
			for s: Array in prims:
				var k: float = (h - s[2] * s[3]) / (s[2] * (1.0 - s[3]))
				var m: float = minf(s[1], s[2] * 0.7)
				var d: float = (sqrt(s[0] * s[0] + k * k) - 1.0) * m
				inside = _smin(inside, d, 1.2)
				# Kopiec zwęża się ku górze i stoi szeroko na ziemi.
				k = maxf(k, 0.0)
				hull = _smin(hull, (sqrt(s[4] * s[4] + k * k) - 1.0) * m, 4.0)
			var at := Vector3(q.x, h, q.y)
			var soft := _soft.get_noise_3d(at.x, at.y * 1.6, at.z)
			var rough := _rough.get_noise_3d(at.x, at.y * 2.0, at.z)
			var ledge := sin(h * 2.1 + soft * 5.0)  # szerokie półki skalne
			inside += (soft * 2.2 + rough * 1.5 + ledge * 0.35) * lerpf(1.0, 0.45, narrow)
			for b: Array in bumps:
				var d: float = Vector2(b[0], (h - b[1]) * b[4]).length() - b[2] + rough * 0.5
				inside = _smin(inside, d, 0.7) if b[3] < 0.0 else -_smin(-inside, d, 0.7)
			hull += -WALL + soft * 1.5 + rough * 0.6 + ledge * 0.3
			for b: Array in bumps:
				if b[3] < 0.0:  # za wnęką zostaje gruba skała
					hull = _smin(hull, Vector2(b[0], h - b[1]).length() - b[2] - 2.4, 2.0)
			if q.x > 6.0:  # w głębi zawsze zostaje co najmniej ok. 1,5 m skały, więc nie ma dziur
				hull = minf(hull, inside - 1.6)
			var i := (z * ny + y) * nx + x
			hollow[i] = inside
			solid[i] = maxf(hull, -inside)

	static func _smin(a: float, b: float, k: float) -> float:
		var h := maxf(k - absf(a - b), 0.0) / k
		return minf(a, b) - h * h * k * 0.25

	## [odległość od osi korytarza, ułamek drogi]
	static func hall_distance(hall: Dictionary, q: Vector2) -> Array:
		var pts: Array[Vector2] = hall["pts"]
		var best := INF
		var t := 0.0
		for i in pts.size() - 1:
			var c := Geometry2D.get_closest_point_to_segment(q, pts[i], pts[i + 1])
			var d := q.distance_to(c)
			if d < best:
				best = d
				t = (i + pts[i].distance_to(c) / maxf(pts[i].distance_to(pts[i + 1]), 0.001)) / (pts.size() - 1)
		return [best, t]

	## Kółka zajęte przez skałę: [Vector2, promień].
	static func footprint(p: Dictionary) -> Array:
		var out := []
		for room: Dictionary in p["rooms"]:
			out.append([room["at"], (room["r"] as Vector2).x + WALL])
		for hall: Dictionary in p["halls"]:
			for q: Vector2 in hall["pts"]:
				out.append([q, float(hall["w"]) + WALL])
		return out

	## Pole w dowolnym punkcie; y od podłogi.
	func sample(field: PackedFloat32Array, at: Vector3) -> float:
		var g := Vector3((at.x - lo.x) / CELL, (at.y - LOW) / CELL, (at.z - lo.y) / CELL)
		g = g.clamp(Vector3.ZERO, Vector3(nx, ny, nz) - Vector3.ONE * 1.001)
		var x := int(g.x)
		var y := int(g.y)
		var z := int(g.z)
		var f := g - Vector3(x, y, z)
		var i := (z * ny + y) * nx + x
		var up := nx
		var deep := nx * ny
		var a := lerpf(lerpf(field[i], field[i + 1], f.x), lerpf(field[i + up], field[i + up + 1], f.x), f.y)
		var b := lerpf(lerpf(field[i + deep], field[i + deep + 1], f.x), lerpf(field[i + deep + up], field[i + deep + up + 1], f.x), f.y)
		return lerpf(a, b, f.z)

	func floor_at(q: Vector2) -> float:
		var g := ((q - lo) / CELL).clamp(Vector2.ZERO, Vector2(nx, nz) - Vector2.ONE * 1.001)
		var x := int(g.x)
		var z := int(g.y)
		var i := z * nx + x
		return lerpf(lerpf(floors[i], floors[i + 1], g.x - x), lerpf(floors[i + nx], floors[i + nx + 1], g.x - x), g.y - z)

	## Wysokość sklepienia nad podłogą.
	func ceiling(q: Vector2) -> float:
		var h := 1.0
		while h < LOW + (ny - 2) * CELL and sample(solid, Vector3(q.x, h, q.y)) > 0.0:
			h += 0.2
		return h

	func normal(at: Vector3) -> Vector3:
		var e := 0.5
		return Vector3(sample(solid, at + Vector3(e, 0, 0)) - sample(solid, at - Vector3(e, 0, 0)),
			sample(solid, at + Vector3(0, e, 0)) - sample(solid, at - Vector3(0, e, 0)),
			sample(solid, at + Vector3(0, 0, e)) - sample(solid, at - Vector3(0, 0, e))).normalized()

	## Siatki: po jednej na wnętrze każdej komory (z jej połową korytarzy) i jedna na kopiec z zewnątrz.
	func meshes() -> Array[ArrayMesh]:
		var index := PackedInt32Array()
		index.resize(solid.size())
		index.fill(-1)
		var v := PackedVector3Array()
		var c := PackedColorArray()
		var group := PackedInt32Array()
		var outside: int = p["rooms"].size()
		var steps := [0, 1, nx, nx + 1, nx * ny, nx * ny + 1, nx * ny + nx, nx * ny + nx + 1]
		for z in nz - 1:
			for y in ny - 1:
				for x in nx - 1:
					var i := (z * ny + y) * nx + x
					var minus := 0
					for s: int in steps:
						minus += 1 if solid[i + s] < 0.0 else 0
					if minus == 0 or minus == 8:
						continue
					# Wierzchołek w środku przecięć krawędzi: obłe skały zamiast kostek.
					var sum := Vector3.ZERO
					var n := 0
					for e: Array in [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]:
						var da := solid[i + steps[e[0]]]
						var db := solid[i + steps[e[1]]]
						if (da < 0.0) == (db < 0.0):
							continue
						var pa := Vector3(e[0] & 1, (e[0] >> 1) & 1, e[0] >> 2)
						var pb := Vector3(e[1] & 1, (e[1] >> 1) & 1, e[1] >> 2)
						sum += pa.lerp(pb, da / (da - db))
						n += 1
					var at := (Vector3(x, y, z) + sum / n) * CELL + Vector3(lo.x, LOW, lo.y)
					var inner := absf(hollow[i]) < CELL * 1.8 and at.x > -1.0
					index[i] = v.size()
					group.append(part[z * nx + x] if inner else outside)
					c.append(_color(at, inner))
					v.append(at + Vector3(0, floor_at(Vector2(at.x, at.z)), 0))
		var tris := []
		for g in outside + 1:
			tris.append([])  # zwykłe listy: pakowana tablica w liście kopiuje się przy dopisywaniu
		var sums := PackedVector3Array()
		sums.resize(v.size())
		for z in range(1, nz - 1):
			for y in range(1, ny - 1):
				for x in range(1, nx - 1):
					var i := (z * ny + y) * nx + x
					var here := solid[i] < 0.0
					for axis: Array in [[1, nx, nx * ny], [nx, nx * ny, 1], [nx * ny, 1, nx]]:
						if here == (solid[i + axis[0]] < 0.0):
							continue
						var u: int = axis[1]
						var w: int = axis[2]
						var q := [index[i - u - w], index[i - w], index[i], index[i - u]]
						if q.min() < 0:
							continue
						if here:
							q.reverse()
						for t: Array in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
							var n := (v[t[2]] - v[t[0]]).cross(v[t[1]] - v[t[0]])
							for k: int in t:
								sums[k] += n
							(tris[group[q[0]]] as Array).append_array(t)
		var out: Array[ArrayMesh] = []
		for g in outside + 1:
			out.append(_compact(v, sums, c, PackedInt32Array(tris[g])))
		return out

	## Szerokie pasy warstw; przy podłodze i w zagłębieniach ciemniej.
	func _color(at: Vector3, inner: bool) -> Color:
		var soft := _soft.get_noise_3d(at.x + 90.0, at.y * 0.6, at.z)
		var band := smoothstep(-0.25, 0.25, sin(at.y * (2.1 if inner else 1.15) + soft * 4.0))
		var col := (ROCK_IN_DARK if inner else ROCK_DARK).lerp(ROCK_IN if inner else ROCK_LIGHT, (0.1 if inner else 0.3) + (0.9 if inner else 0.7) * band)
		col.a = lerpf(0.55, 1.0, smoothstep(-0.2, 1.4, at.y))
		return col

	static func _compact(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, tris: PackedInt32Array) -> ArrayMesh:
		var mesh := ArrayMesh.new()
		if tris.is_empty():
			return mesh
		var map := {}
		var out_v := PackedVector3Array()
		var out_n := PackedVector3Array()
		var out_c := PackedColorArray()
		var ix := PackedInt32Array()
		for i in tris:
			if not map.has(i):
				map[i] = out_v.size()
				out_v.append(v[i])
				out_n.append(n[i].normalized())
				out_c.append(c[i])
			ix.append(map[i])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = out_v
		arrays[Mesh.ARRAY_NORMAL] = out_n
		arrays[Mesh.ARRAY_COLOR] = out_c
		arrays[Mesh.ARRAY_INDEX] = ix
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh


# --- Nacieki i pleśń ---------------------------------------------------------------------------------

## Stalagmity, stalaktyty i kolumny jednej komory jako jedna siatka: grube, krzywe, z pierścieniami.
static func drips_mesh(rock: Rock, room: int) -> ArrayMesh:
	var parts := []
	for d: Dictionary in rock.p["drips"]:
		if d["room"] != room:
			continue
		var at: Vector2 = d["at"]
		var top := rock.ceiling(at)
		var r: float = d["r"]
		var base := Vector3(at.x, rock.floor_at(at), at.y)
		var tall: float = top * float(d["tall"])
		var lean := Vector2.from_angle(d["seed"]) * r * 0.35
		match d["kind"]:
			"column":
				parts.append(_drip(base - Vector3(0, 1.0, 0), top + 2.6, r, 0.62, lean, d["seed"], true))
			"pair":
				parts.append(_drip(base - Vector3(0, 1.0, 0), tall + 1.0, r, 0.16, lean, d["seed"], false))
				parts.append(_drip(base + Vector3(0, top + 1.5, 0), -(tall * 0.95 + 1.5), r * 0.85, 0.12, -lean, d["seed"] + 1, false, 1.5))
			"up":
				parts.append(_drip(base - Vector3(0, 1.0, 0), tall * 1.15 + 1.0, r, 0.2, lean, d["seed"], false))
			"down":
				parts.append(_drip(base + Vector3(0, top + 1.5, 0), -(tall * 0.8 + 1.5), r, 0.1, lean, d["seed"], false, 1.5))
				for k in 3:  # mniejsze stalaktyty wokół dużego
					var off := Vector2.from_angle(float(d["seed"]) + k * 2.3) * r * (1.7 + 0.4 * k)
					var up := rock.ceiling(at + off)
					parts.append(_drip(Vector3(at.x + off.x, rock.floor_at(at + off) + up + 1.0, at.y + off.y), -(tall * (0.5 - 0.1 * k) + 1.0), r * (0.55 - 0.08 * k), 0.1, lean * 0.3, d["seed"] + k, false))
	return _join(parts)


## `height` < 0: zwisa. `waist`: grubość czubka albo pasa kolumny względem podstawy.
static func _drip(base: Vector3, height: float, r: float, waist: float, lean: Vector2, drip_seed: int, column: bool, sunk := 1.0) -> Array:
	var rows := 15
	var seg := 14
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for j in rows + 1:
		var t := float(j) / rows
		var shape: float
		if column:
			var k := absf(t * 2.0 - 1.0)
			shape = lerpf(waist, 1.45, pow(k, 3.0))
		else:
			shape = lerpf(1.35, waist, pow(t, 0.7)) * sqrt(maxf(1.0 - pow(t, 8.0), 0.0))
			# Szeroka stopa tuż nad ziemią (albo pod stropem); `sunk` to część schowana w skale.
			shape += 0.75 * exp(-maxf(absf(height) * t - sunk, 0.0) * 2.2)
		var ring := 1.0 + 0.1 * sin(t * 17.0 + drip_seed)  # wałki narastania
		for i in seg + 1:
			var a := TAU * (i % seg) / seg
			var rr := r * shape * ring * (1.0 + 0.12 * sin(a * 3.0 + drip_seed + t * 2.0))
			v.append(base + Vector3(cos(a) * rr + lean.x * sin(t * PI), height * t, sin(a) * rr + lean.y * sin(t * PI)))
			var col := ROCK_IN.lerp(DRIP, clampf(0.25 + 0.55 * t + 0.25 * sin(t * 17.0 + drip_seed), 0.0, 1.0))
			col.a = lerpf(0.6, 1.0, smoothstep(0.0, 0.2, t))
			c.append(col)
	for j in rows:
		for i in seg:
			var a := j * (seg + 1) + i
			var b := a + seg + 1
			ix.append_array([a, a + 1, b, a + 1, b + 1, b] if height > 0.0 else [a, b, a + 1, a + 1, b, b + 1])
	return [v, c, ix]


## Pleśń w jednej wnęce: kępka spłaszczonych poduszek przyklejonych do skały. Pusta tablica = nie ma gdzie rosnąć.
static func mold_parts(rock: Rock, niche: Dictionary, count: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([niche["at"], niche["y"]])
	var parts := []
	var center := Vector3(niche["at"].x, niche["y"], niche["at"].y)
	var out := Vector3(cos(niche["out"]), 0.0, sin(niche["out"]))
	var hearts: Array[Vector3] = []  # pleśń rośnie w kilku kępach, nie pojedynczo
	for k in 4:
		hearts.append((out + Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.5, 0.6), rng.randf_range(-0.7, 0.7))).normalized())
	for k in count:
		var dir := (hearts[k % 4] + Vector3(rng.randfn(0.0, 0.16), rng.randfn(0.0, 0.16), rng.randfn(0.0, 0.16))).normalized()
		var at := center - out * 0.3
		if rock.sample(rock.solid, at) < 0.0:
			continue
		var steps := 0
		while rock.sample(rock.solid, at) > 0.02 and steps < 60:
			at += dir * 0.07
			steps += 1
		if steps == 60 or at.y < 0.15:
			continue
		var n := rock.normal(at)
		var r := rng.randf_range(0.22, 0.42) * (1.0 if k > 3 else 1.7)
		at.y += rock.floor_at(Vector2(at.x, at.z))
		parts.append(_cushion(at - n * r * 0.12, n, r, rng.randf()))
	return parts


static func _cushion(at: Vector3, n: Vector3, r: float, tone: float) -> Array:
	var side := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var other := n.cross(side)
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	var seg := 12
	var rows := 5
	for j in rows + 1:
		var e := PI * 0.5 * j / rows
		for i in seg + 1:
			var a := TAU * (i % seg) / seg
			var rr := r * cos(e) * (1.0 + 0.14 * sin(a * 3.0 + tone * 9.0))
			v.append(at + side * cos(a) * rr + other * sin(a) * rr + n * sin(e) * r * 0.5)
			c.append(Color(sin(e), tone, 0.0))  # R: środek poduszki świeci mocniej, G: własny rytm
	for j in rows:
		for i in seg:
			var a := j * (seg + 1) + i
			var b := a + seg + 1
			ix.append_array([a, b, a + 1, a + 1, b, b + 1])
	return [v, c, ix]


## Skleja części [pozycje, kolory, trójkąty] w jedną siatkę z gładkimi normalnymi.
static func _join(parts: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if parts.is_empty():
		return mesh
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for part: Array in parts:
		var from := v.size()
		v.append_array(part[0])
		c.append_array(part[1])
		for i: int in part[2]:
			ix.append(from + i)
	var sum := {}
	for i in range(0, ix.size(), 3):
		var n := (v[ix[i + 2]] - v[ix[i]]).cross(v[ix[i + 1]] - v[ix[i]])
		for k in 3:
			var key := v[ix[i + k]]
			sum[key] = (sum.get(key, Vector3.ZERO) as Vector3) + n
	var normals := PackedVector3Array()
	for q in v:
		normals.append((sum.get(q, Vector3.UP) as Vector3).normalized())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_INDEX] = ix
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Oprawa wejścia: gruby wałek grzyba na brzegu otworu i pleśń po bokach, najwięcej przy progu.
## Zwraca [części wałka, części pleśni]. Środek wałka leży w skale, więc prześwit zostaje.
static func door_parts(rock: Rock) -> Array:
	var angles := 15
	var middle := Vector2.ZERO
	var ring: Array[Vector3] = []
	var x := -2.0
	while x < 6.0 and ring.size() < angles:  # pierwszy przekrój, w którym skała zamyka się wokół otworu
		x += 0.25
		ring.clear()
		var hall: Dictionary = rock.p["halls"][0]
		var pts: Array[Vector2] = hall["pts"]
		middle = pts[0]
		for i in pts.size() - 1:
			if pts[i].x <= x and pts[i + 1].x > x:
				middle = pts[i].lerp(pts[i + 1], (x - pts[i].x) / (pts[i + 1].x - pts[i].x))
		for i in angles:
			var a := lerpf(-0.25, PI + 0.25, float(i) / (angles - 1))
			var d := 1.5
			while d < 6.0 and rock.sample(rock.solid, Vector3(x, 1.4 + sin(a) * d, middle.y + cos(a) * d)) > 0.0:
				d += 0.1
			if d >= 6.0 and sin(a) > 0.0:
				break
			ring.append(Vector3(x - 0.2, 1.4 + sin(a) * minf(d, 4.2), middle.y + cos(a) * minf(d, 4.2)))
	if ring.size() < angles:
		return [[], []]
	for turn in 2:  # wygładzenie: wałek nie powtarza każdego zęba skały
		var old := ring.duplicate()
		for i in range(1, angles - 1):
			ring[i] = (old[i - 1] + old[i] * 2.0 + old[i + 1]) * 0.25
	var center := Vector3(x, 1.4, middle.y)
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	var seg := 14
	var molds := []
	var rows := (angles - 1) * 3
	var ground := rock.floor_at(Vector2(x, middle.y))
	for j in rows + 1:
		var t := float(j) / 3.0
		var i := mini(int(t), angles - 2)
		var at := ring[i].cubic_interpolate(ring[i + 1], ring[maxi(i - 1, 0)], ring[mini(i + 2, angles - 1)], t - i)
		var out := (at - center).normalized()
		var thick := 0.95 + 0.12 * sin(j * 0.9) + 0.25 * smoothstep(2.2, 0.0, at.y)
		at += out * thick * 0.35 + Vector3.LEFT * 0.75
		at.y += ground
		for k in seg + 1:
			var a := TAU * (k % seg) / seg
			var side := out * cos(a) + Vector3.LEFT * sin(a)
			v.append(at + side * thick)
			var col := Color("5a4590").lerp(Color("b09ce0"), clampf(0.35 + 0.5 * sin(a) + 0.2 * sin(j * 0.9), 0.0, 1.0))
			col.a = 1.0
			c.append(col)
		if at.y - ground < 3.0 and j % 2 == 0:
			for k in 3:
				var a := PI * (0.62 + 0.2 * k + 0.05 * sin(j * 3.0))  # strona patrząca na gracza i do otworu
				var side := out * cos(a) + Vector3.LEFT * sin(a)
				molds.append(_cushion(at + side * thick * 0.97, side, 0.24 + 0.14 * absf(sin(j * 2.3 + k * 1.7)), fposmod(j * 0.37 + k * 0.21, 1.0)))
	for j in rows:
		for k in seg:
			var a := j * (seg + 1) + k
			var b := a + seg + 1
			ix.append_array([a, a + 1, b, a + 1, b + 1, b])
	return [[[v, c, ix]], molds]


# --- Gotowa jaskinia ---------------------------------------------------------------------------------

## Węzeł z kawałkami "Room0", "Room1"… (wnętrza, każdy można schować) i "Hill" (kopiec), z kolizją.
static func build(rock: Rock) -> Node3D:
	var root := Node3D.new()
	root.name = "NewCave"
	var stone := ShaderMaterial.new()
	stone.shader = PAINT
	stone.set_shader_parameter("paint_size", 3.0)
	stone.set_shader_parameter("paint", 0.35)
	stone.set_shader_parameter("strata", 1.0)
	var rim := ShaderMaterial.new()
	rim.shader = PAINT
	rim.set_shader_parameter("paint", 0.4)
	var mold := ShaderMaterial.new()
	mold.shader = MOLD
	var walls := rock.meshes()
	for i in walls.size():
		var node := Node3D.new()
		node.name = "Hill" if i == walls.size() - 1 else "Room%d" % i
		root.add_child(node)
		_piece(node, walls[i], stone, true)
		if i == walls.size() - 1:
			var door := door_parts(rock)
			_piece(node, _join(door[0]), rim, true)
			_piece(node, _join(door[1]), mold, false)
			break
		_piece(node, drips_mesh(rock, i), stone, true)
		var cushions := []
		for niche: Dictionary in rock.p["niches"]:
			if niche["room"] == i:
				cushions.append_array(mold_parts(rock, niche, 36))
		_piece(node, _join(cushions), mold, false)
	return root


static func _piece(node: Node3D, mesh: ArrayMesh, material: Material, blocks: bool) -> void:
	if mesh.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.set_meta("no_outline", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if blocks else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)
	if not blocks:
		return
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group("cave")
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(mesh.get_faces())
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	node.add_child(body)
