extends RefCounted
## Nowe jaskinie lasu (krok 5 z docs/Las_nowy_styl_plan.md, przyjęte 2026-12-27). W grze tylko w nowym wyglądzie (look=new):
## miejsca losuje ForestTerrain, a wnętrza stawia ForestCaveSystem.
## Kilka nieregularnych komór połączonych krętymi korytarzami, wnęki z pleśnią, stalagmity, stalaktyty i kolumny.
##
## plan():  rzut z góry w układzie jaskini: wejście w (0, 0), w głąb idzie +X.
## place(): ustawia rzut na mapie z dala od kanionu, dołów, wioski, Polany, areny, lądowiska i innych jaskiń.
## Rock:    bryła z pola odległości (komory i korytarze wycięte z masywu), więc ściany, próg i kopiec to jedna skała.
##          Wysokości liczą się od podłogi, a podłoga to teren (mapa wysokości), tak jak dziś.

const PAINT := preload("res://art/materials/forest_giant.gdshader")

const WALL := 3.0            # grubość skały nad i obok komór
const CELL := 0.7            # oczko siatki skały (m)
const MAX_SLOPE := 0.16      # nachylenie podłogi między komorami (ok. 9 stopni)
## Tyle wolnego (m) od osi korytarza do nacieków: gracz, kamera i największy stwór mijają je bez ocierania.
const LANE := 1.9
## Tyle trójkątów kolizji wstawia się naraz (budowa w tle).
const SHAPE_TRIANGLES := 1250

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
		# Po obu stronach duże występy i półki na różnej wysokości; przy wnęce z pleśnią (5) ściana zostaje wolna.
		for form: Array in [[1, -lit, 2.6, 1.7, 2.2], [3, -lit, 0.5, 1.6, 1.5], [5, -lit, 2.2, 1.9, 2.4], [7, -lit, 0.8, 1.6, 1.7],
				[1, lit, 0.6, 1.6, 1.6], [3, lit, 2.4, 1.9, 2.4], [7, lit, 2.2, 1.6, 2.0]]:
			var k: int = form[0]
			var out := (pts[k + 1] - pts[k - 1]).orthogonal().normalized() * float(form[1])
			p["rocks"].append({"at": pts[k] + out * (float(hall["w"]) + float(form[3]) - 0.55), "y": form[2], "r": form[3], "flat": form[4], "edge": 0.2})
		var up := (pts[5] - pts[3]).orthogonal().normalized() * -lit
		p["drips"].append({"at": pts[4] + up * float(hall["w"]) * 0.72, "r": 0.5, "kind": "down", "room": hall["to"], "seed": rng.randi() % 1000, "tall": 0.3})
		_cluster(p, p["drips"][-1], rng, 4)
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
					_cluster(p, p["drips"][-1], rng, 4 if big else 3)
					break


static func _hall_niche(p: Dictionary, hall: Dictionary, i: int, side: float, y: float, r: float) -> void:
	var pts: Array[Vector2] = hall["pts"]
	var out := (pts[i + 1] - pts[i - 1]).orthogonal().normalized() * side
	p["niches"].append({"at": pts[i] + out * float(hall["w"]), "y": y, "r": r, "out": out.angle(), "room": hall["to"]})


## Kępa wokół dużego nacieku: kilka mniejszych, każdy innej wysokości i grubości, zrośnięte podstawami.
static func _cluster(p: Dictionary, main: Dictionary, rng: RandomNumberGenerator, count: int) -> void:
	var a := rng.randf_range(0, TAU)
	for k in count * 2:
		var hangs: bool = main["kind"] == "down" or (main["kind"] != "up" and k % 2 == 1)
		if main["kind"] in ["up", "down"] and k >= count:
			return
		a += rng.randf_range(1.0, 2.2)
		var r: float = float(main["r"]) * rng.randf_range(0.38, 0.72)
		var at: Vector2 = main["at"] + Vector2.from_angle(a) * (float(main["r"]) * 1.15 + r * rng.randf_range(0.7, 1.5))
		if hangs or _lane_free(p, at, r):
			p["drips"].append({"at": at, "r": r, "kind": "down" if hangs else "up", "room": main["room"], "seed": rng.randi() % 1000,
				"tall": float(main["tall"]) * rng.randf_range(0.35, 0.95), "small": true})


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
	if not hangs and not _lane_free(p, at, r):
		return false
	for other: Dictionary in p["drips"]:
		if at.distance_to(other["at"]) < (r + other["r"]) * 1.4 + 1.6:
			return false
	return true


static func _lane_free(p: Dictionary, at: Vector2, r: float) -> bool:
	for lane: Array in lanes(p):
		for i in lane.size() - 1:
			if at.distance_to(Geometry2D.get_closest_point_to_segment(at, lane[i], lane[i + 1])) < r * 2.1 + LANE:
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


## Podłoga w punkcie rzutu i odległość od brzegu wnętrza: [wysokość, metry] (ujemne = w środku). Ta sama zasada co w Rock.
static func floor_at(p: Dictionary, q: Vector2) -> Array:
	var weight := 0.0
	var floor_y := 0.0
	var away_all := INF
	for i in p["rooms"].size():
		var room: Dictionary = p["rooms"][i]
		var r: Vector2 = room["r"]
		var d: Vector2 = (q - (room["at"] as Vector2)).rotated(-float(room["turn"]))
		var a := atan2(d.y, d.x)
		var lumpy := 1.0 + 0.1 * sin(a * 3.0 + i * 2.0) + 0.07 * sin(a * 5.0 + i * 4.3)
		var away := (Vector2(d.x / r.x, d.y / r.y).length() / lumpy - 1.0) * r.y
		away_all = minf(away_all, away)
		var w := 1.0 / (0.3 + pow(maxf(away, 0.0), 2.0))
		weight += w
		floor_y += w * float(room["floor"])
	for hall: Dictionary in p["halls"]:
		var dt := Rock.hall_distance(hall, q)
		var t: float = dt[1]
		var away := float(dt[0]) - float(hall["w"]) * (1.0 - 0.12 * sin(PI * t))
		away_all = minf(away_all, away)
		var w := 1.0 / (0.3 + pow(maxf(away, 0.0), 2.0))
		weight += w
		floor_y += w * lerpf(hall["f0"], hall["f1"], smoothstep(0.0, 1.0, t))
	return [floor_y / weight, away_all]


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
	var _block := FastNoiseLite.new()

	var _rows := []
	var _height: Callable

	## `height`: (punkt rzutu) -> wysokość ziemi. W grze to siatka terenu, więc skała stoi na tym, co widać; puste = własna podłoga.
	func _init(plan_: Dictionary, noise_seed: int, threads := true, height := Callable()) -> void:
		p = plan_
		_height = height
		_soft.seed = noise_seed
		_soft.frequency = 0.075
		_soft.fractal_octaves = 2
		_rough.seed = noise_seed + 1
		_rough.frequency = 0.26
		_rough.fractal_octaves = 1
		# Bryły skalne: w każdej komórce skała wystaje inaczej, więc ściana łamie się w występy i półki.
		_block.seed = noise_seed + 2
		_block.noise_type = FastNoiseLite.TYPE_CELLULAR
		_block.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
		_block.cellular_jitter = 0.8
		_block.frequency = 0.36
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
		_rows.resize(nz)
		if threads:
			var task := WorkerThreadPool.add_group_task(_row, nz, -1, false, "jaskinia")
			WorkerThreadPool.wait_for_group_task_completion(task)
		else:
			for z in nz:
				_row(z)
		for z in nz:
			solid.append_array(_rows[z][0])
			hollow.append_array(_rows[z][1])
			floors.append_array(_rows[z][2])
			part.append_array(_rows[z][3])
		_rows.clear()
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

	func _row(z: int) -> void:
		var s := PackedFloat32Array()
		var h := PackedFloat32Array()
		var f := PackedFloat32Array()
		var c := PackedInt32Array()
		s.resize(nx * ny)
		h.resize(nx * ny)
		f.resize(nx)
		c.resize(nx)
		for x in nx:
			_column(x, z, s, h, f, c)
		_rows[z] = [s, h, f, c]

	func _column(x: int, z: int, row_solid: PackedFloat32Array, row_hollow: PackedFloat32Array, row_floors: PackedFloat32Array, row_part: PackedInt32Array) -> void:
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
				row_part[x] = i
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
		row_floors[x] = float(_height.call(q)) if _height.is_valid() else floor_y / weight
		var away_all := INF
		for s: Array in prims:
			away_all = minf(away_all, (s[4] - 1.0) * s[1])
		if away_all > WALL + 5.0:  # daleko od jaskini jest samo powietrze
			for y in ny:
				row_hollow[y * nx + x] = 5.0
				row_solid[y * nx + x] = 5.0
			return
		var bumps := []
		for list: Array in [["niches", -1.0], ["rocks", 1.0]]:
			for n: Dictionary in p[list[0]]:
				var d: float = q.distance_to(n["at"])
				if d < float(n["r"]) + 6.0:
					bumps.append([d, float(n["y"]), float(n["r"]), list[1], float(n.get("flat", 1.0)), float(n.get("edge", 0.7))])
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
			var block := _block.get_noise_3d(at.x + soft * 3.0, at.y * 1.7, at.z + soft * 3.0)
			inside += (soft * 2.2 + rough * 0.8 + ledge * 0.3) * lerpf(1.0, 0.4, narrow) + (block * 0.75 if narrow < 0.01 else lerpf(block * 0.75, block * 0.8 - 0.55, narrow))  # w korytarzu bryły tylko poszerzają
			for b: Array in bumps:
				var d: float = Vector2(b[0], (h - b[1]) * b[4]).length() - b[2] + rough * 0.5
				inside = _smin(inside, d, 0.7) if b[3] < 0.0 else -_smin(-inside, d, b[5])
			hull += -WALL + soft * 1.5 + rough * 0.6 + ledge * 0.3
			for b: Array in bumps:
				if b[3] < 0.0:  # za wnęką zostaje gruba skała
					hull = _smin(hull, Vector2(b[0], h - b[1]).length() - b[2] - 2.4, 2.0)
			if depth(q) > 0.7:  # w głębi zawsze zostaje co najmniej ok. 1,5 m skały, więc nie ma dziur
				hull = minf(hull, inside - 1.6)
			var i := y * nx + x
			row_hollow[i] = inside
			row_solid[i] = maxf(hull, -inside)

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

	## 0 = przed wejściem, 1 = w głębi. Komory Groty mogą leżeć także za linią wejścia (x < 0), byle dalej od niego.
	static func depth(q: Vector2) -> float:
		return maxf(clampf((q.x + 1.0) / 10.0, 0.0, 1.0), smoothstep(12.0, 16.0, q.length()))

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
	func meshes() -> Array:
		var index := PackedInt32Array()
		index.resize(solid.size())
		index.fill(-1)
		var v := PackedVector3Array()
		var c := PackedColorArray()
		var uv := PackedVector2Array()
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
					# Ściana wnętrza to ta, która styka się z pustką w środku; reszta to kopiec z zewnątrz.
					var inner := false
					for s: int in steps:
						inner = inner or hollow[i + s] < 0.0
					inner = inner and depth(Vector2(at.x, at.z)) > 0.0
					index[i] = v.size()
					group.append(part[z * nx + x] if inner else outside)
					var rise := Vector3(solid[i + 1] - solid[i], solid[i + nx] - solid[i], solid[i + nx * ny] - solid[i]).normalized()
					var tone := _color(at, inner)
					# Szczeliny i załamania ciemnieją: metr przed ścianą w zagłębieniu jest ciaśniej niż na otwartej skale.
					tone.a *= lerpf(0.3, 1.0, smoothstep(0.35, 0.95, sample(solid, at + rise) ))
					c.append(tone)
					uv.append(Vector2(_mold_at(at) if inner else 0.0, 0.0))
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
							(tris[mini(mini(group[q[0]], group[q[1]]), mini(group[q[2]], group[q[3]]))] as Array).append_array(t)
		var out := []
		for g in outside + 1:
			out.append(_compact(v, sums, c, uv, PackedInt32Array(tris[g])))
		return out

	## Ile pleśni może tu rosnąć: pełno w głębi wnęki, zanika ok. metr za jej brzegiem.
	func _mold_at(at: Vector3) -> float:
		var best := 0.0
		for n: Dictionary in p["niches"]:
			var d := Vector3(at.x - n["at"].x, (at.y - float(n["y"])) * 1.15, at.z - n["at"].y).length()
			best = maxf(best, 1.0 - smoothstep(float(n["r"]) * 0.55, float(n["r"]) * 1.0 + 1.1, d))
		return best

	## Szerokie pasy warstw; przy podłodze i w zagłębieniach ciemniej.
	func _color(at: Vector3, inner: bool) -> Color:
		var soft := _soft.get_noise_3d(at.x + 90.0, at.y * 0.6, at.z)
		var band := smoothstep(-0.25, 0.25, sin(at.y * (2.1 if inner else 1.15) + soft * 4.0))
		var col := (ROCK_IN_DARK if inner else ROCK_DARK).lerp(ROCK_IN if inner else ROCK_LIGHT, (0.1 if inner else 0.3) + (0.9 if inner else 0.7) * band)
		col.a = lerpf(0.6, 1.0, smoothstep(-0.2, 1.4, at.y))
		return col

	static func _compact(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array, tris: PackedInt32Array) -> Array:
		if tris.is_empty():
			return []
		var map := {}
		var out_v := PackedVector3Array()
		var out_n := PackedVector3Array()
		var out_c := PackedColorArray()
		var out_uv := PackedVector2Array()
		var ix := PackedInt32Array()
		for i in tris:
			if not map.has(i):
				map[i] = out_v.size()
				out_v.append(v[i])
				out_n.append(n[i].normalized())
				out_c.append(c[i])
				out_uv.append(uv[i])
			ix.append(map[i])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = out_v
		arrays[Mesh.ARRAY_NORMAL] = out_n
		arrays[Mesh.ARRAY_COLOR] = out_c
		arrays[Mesh.ARRAY_TEX_UV] = out_uv
		arrays[Mesh.ARRAY_INDEX] = ix
		return arrays


# --- Nacieki i pleśń ---------------------------------------------------------------------------------

## Najniższy czubek nacieku nad podłogą, nad drogą gracza (1,8 m) i stworów.
const HEAD_ROOM := 2.4


## Stalagmity, stalaktyty i kolumny jednej komory jako jedna siatka: grube, krzywe, z pierścieniami.
static func drips_mesh(rock: Rock, room: int) -> Array:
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
		var hang := minf(tall * 0.8, top - HEAD_ROOM)  # w niskim korytarzu krótszy albo wcale: nikt nie zahacza głową
		match d["kind"]:
			"column":
				parts.append(_drip(base - Vector3(0, 1.0, 0), top + 2.6, r, 0.62, lean, d["seed"], true))
			"pair":
				parts.append(_drip(base - Vector3(0, 1.0, 0), tall + 1.0, r, 0.34, lean, d["seed"], false))
				parts.append(_drip(base + Vector3(0, top + 1.5, 0), -(tall * 0.95 + 1.5), r * 0.85, 0.2, -lean, d["seed"] + 1, false, 1.5))
			"up":
				parts.append(_drip(base - Vector3(0, 1.0, 0), tall * 1.15 + 1.0, r, 0.36, lean, d["seed"], false))
			"down":
				if hang > 0.25:
					parts.append(_drip(base + Vector3(0, top + 1.5, 0), -(hang + 1.5), r, 0.18, lean, d["seed"], false, 1.5))
	return _join(parts)


## `height` < 0: zwisa. `waist`: grubość czubka albo pasa kolumny względem podstawy.
static func _drip(base: Vector3, height: float, r: float, waist: float, lean: Vector2, drip_seed: int, column: bool, sunk := 1.0) -> Array:
	var rows := 13 if r > 0.55 else 9
	var seg := 14 if r > 0.55 else 9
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
			shape = lerpf(1.35, waist, pow(t, 0.7)) * sqrt(maxf(1.0 - pow(t, 5.0), 0.0))
			# Szeroka stopa tuż nad ziemią (albo pod stropem); `sunk` to część schowana w skale.
			var free := maxf(absf(height) * t - sunk, 0.0)
			shape += 0.7 * exp(-free * 4.5) + 0.3 * exp(-free * 1.5)
		var curve := sin(t * PI) if column else 2.2 * t * t  # stalagmit krzywi się ku czubkowi
		var ring := 1.0 + 0.1 * sin(t * 17.0 + drip_seed)  # wałki narastania
		for i in seg + 1:
			var a := TAU * (i % seg) / seg
			var rr := r * shape * ring * (1.0 + 0.12 * sin(a * 3.0 + drip_seed + t * 2.0))
			v.append(base + Vector3(cos(a) * rr + lean.x * curve, height * t, sin(a) * rr + lean.y * curve))
			var col := ROCK_IN.lerp(DRIP, clampf(0.25 + 0.55 * t + 0.25 * sin(t * 17.0 + drip_seed), 0.0, 1.0))
			var low := 1.0 - smoothstep(0.0, 0.7, absf(height) * t - sunk)
			col = col.lerp(Color("2a2154"), low * 0.8)  # stopa przechodzi w kolor podłogi
			col.a = lerpf(1.0, 0.75, low)
			c.append(col)
	for j in rows:
		for i in seg:
			var a := j * (seg + 1) + i
			var b := a + seg + 1
			ix.append_array([a, a + 1, b, a + 1, b + 1, b] if height > 0.0 else [a, b, a + 1, a + 1, b, b + 1])
	return [v, c, ix]


## Skleja części [pozycje, kolory, trójkąty, opcjonalnie UV] w tablice jednej siatki, z gładkimi normalnymi.
static func _join(parts: Array) -> Array:
	if parts.is_empty():
		return []
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for part: Array in parts:
		var from := v.size()
		v.append_array(part[0])
		c.append_array(part[1])
		if part.size() > 3:
			uv.append_array(part[3])
		uv.resize(v.size())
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
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = ix
	return arrays


## Oprawa wejścia: gruby wałek grzyba na brzegu otworu i pleśń po bokach, najwięcej przy progu.
## Środek wałka leży w skale, więc prześwit zostaje.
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
		return []
	for turn in 2:  # wygładzenie: wałek nie powtarza każdego zęba skały
		var old := ring.duplicate()
		for i in range(1, angles - 1):
			ring[i] = (old[i - 1] + old[i] * 2.0 + old[i + 1]) * 0.25
	var center := Vector3(x, 1.4, middle.y)
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	var seg := 14
	var uv := PackedVector2Array()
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
			# Strona patrząca do otworu i na gracza, najmocniej nad progiem.
			uv.append(Vector2(smoothstep(0.1, 0.9, -cos(a) * 0.55 + sin(a) * 0.6) * (1.0 - smoothstep(1.2, 3.4, at.y - ground)) * 0.95, 0.0))
	for j in rows:
		for k in seg:
			var a := j * (seg + 1) + k
			var b := a + seg + 1
			ix.append_array([a, a + 1, b, a + 1, b + 1, b])
	return [[v, c, ix, uv]]


# --- Gotowa jaskinia ---------------------------------------------------------------------------------

## Węzeł z kawałkami "Room0", "Room1"… (wnętrza, każdy można schować) i "Hill" (kopiec), z kolizją.
static func build(rock: Rock) -> Node3D:
	var root := Node3D.new()
	root.name = "NewCave"
	for piece: Dictionary in pieces(rock):
		root.add_child(assemble(piece))
	return root


## Dane kawałków: tablice siatek i trójkąty kolizji. Liczy się w tle, więc nie tworzy żadnych zasobów: siatka zrobiona
## w wątku czeka na główny wątek, a ten w finish_now() czeka na tło.
static func pieces(rock: Rock) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var walls := rock.meshes()
	for i in walls.size():
		var hill := i == walls.size() - 1
		var extra := _join(door_parts(rock)) if hill else drips_mesh(rock, i)
		var piece := {"name": "Hill" if hill else "Room%d" % i, "meshes": [walls[i], extra], "shapes": []}
		for arrays: Array in piece["meshes"]:
			if arrays.is_empty():
				continue
			# Kolizja w porcjach: silnik buduje ją przy wstawianiu, więc cały kopiec naraz zacinałby grę.
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for from in range(0, index.size(), SHAPE_TRIANGLES * 3):
				var faces := PackedVector3Array()
				for k in range(from, mini(from + SHAPE_TRIANGLES * 3, index.size())):
					faces.append(v[index[k]])
				piece["shapes"].append(faces)
		out.append(piece)
	return out


## Węzeł jednego kawałka. Tylko w głównym wątku. `shapes` = false: kolizję dokłada potem add_shape().
static func assemble(piece: Dictionary, shapes := true) -> Node3D:
	var node := Node3D.new()
	node.name = piece["name"]
	for i in piece["meshes"].size():
		if (piece["meshes"][i] as Array).is_empty():
			continue
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, piece["meshes"][i])
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = _stone("rim" if i == 1 else "hill") if piece["name"] == "Hill" else _stone("wall")
		mi.set_meta("no_outline", true)
		if i == 0 and piece["name"] != "Hill":  # cień od słońca rzuca kopiec, wnętrze jest w nim schowane
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mi)
	if shapes:
		for faces: PackedVector3Array in piece["shapes"]:
			add_shape(node, faces)
	return node


static func add_shape(node: Node3D, faces: PackedVector3Array) -> void:
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group("cave")
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	node.add_child(body)


static var _materials := {}


## `part`: "wall" (wnętrze), "hill" (kopiec z zewnątrz: spokojna skała i łaty mchu zamiast smug), "rim" (brzeg wejścia).
static func _stone(part: String) -> ShaderMaterial:
	if not _materials.has(part):
		var m := ShaderMaterial.new()
		m.shader = PAINT
		m.set_shader_parameter("paint_size", 3.0)
		m.set_shader_parameter("paint", 0.4 if part == "rim" else 0.35)
		m.set_shader_parameter("strata", {"wall": 1.0, "hill": 0.3}.get(part, 0.0))
		m.set_shader_parameter("moss", 1.0 if part == "hill" else 0.0)
		m.set_shader_parameter("mold", 0.4)
		_materials[part] = m
	return _materials[part]


# --- Budowa w tle ---------------------------------------------------------------------------------

## Liczy jaskinię w wątkach, a potem dokłada do sceny po jednym kawałku na klatkę.
##   var job := Job.new(rzut, ziarno); add_child(job); await job.done
class Job extends Node3D:
	signal done
	var rock: Rock
	var paths: Paths
	var worst_ms := 0.0  # najdłuższy krok w głównym wątku
	var _task := -1
	var _pieces: Array[Dictionary] = []
	var _node: Node3D
	var _plan: Dictionary
	var _seed: int
	var _height: Callable

	func _init(plan_: Dictionary, noise_seed: int, height := Callable()) -> void:
		_plan = plan_
		_height = height
		_seed = noise_seed

	## Klasa wewnętrzna nie widzi funkcji pliku, w którym stoi. Wczytane w głównym wątku: load() w tle czeka na główny
	## wątek, a ten w finish_now() czeka na tło.
	var _gen: GDScript

	func _ready() -> void:
		_gen = load("res://scripts/fx/forest_cave_gen.gd")
		_task = WorkerThreadPool.add_task(_work, false, "jaskinia")

	func _work() -> void:
		# Bez podziału na wiersze: czekanie na inne zadania w zadaniu mogłoby zająć wszystkie wątki.
		var made := Rock.new(_plan, _seed, false, _height)
		var list: Array[Dictionary] = _gen.pieces(made)
		paths = Paths.new(made)
		rock = made
		_pieces = list

	static var _last_frame := -1

	## Najwyżej jeden krok w klatce na wszystkie jaskinie razem, inaczej trzy naraz zacinałyby grę.
	func _process(_delta: float) -> void:
		if _last_frame == Engine.get_process_frames():
			return
		if _step():
			_last_frame = Engine.get_process_frames()

	## Zwraca true, gdy krok coś wstawił do sceny.
	func _step() -> bool:
		if _task >= 0:
			if not WorkerThreadPool.is_task_completed(_task):
				return false
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
		var started := Time.get_ticks_usec()
		if not _pieces.is_empty():
			var piece := _pieces[0]
			if _node == null:
				_node = _gen.assemble(piece, false)
				add_child(_node)
			elif not piece["shapes"].is_empty():
				_gen.add_shape(_node, piece["shapes"].pop_back())
			else:
				_pieces.pop_front()
				_node = null
			worst_ms = maxf(worst_ms, (Time.get_ticks_usec() - started) / 1000.0)
			return true
		set_process(false)
		done.emit()
		return false

	## Gracz już stoi przed wejściem: reszta naraz, bez czekania.
	func finish_now() -> void:
		if _task >= 0:
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
		while is_processing():
			_step()

	func _exit_tree() -> void:
		if _task >= 0:
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1


# --- Droga dla stworów -------------------------------------------------------------------------------

## Mapa przejść jaskini: którędy obejść zakręt, kolumnę albo stalagmit. Punkty w układzie jaskini (x, z).
class Paths:
	const STEP := 0.7
	const BODY := 0.75  # promień największego stwora z zapasem
	var _grid := AStarGrid2D.new()
	var _lo: Vector2

	func _init(rock: Rock) -> void:
		_lo = rock.lo
		_grid.region = Rect2i(0, 0, rock.nx, rock.nz)
		_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_grid.update()
		for z in rock.nz:
			for x in rock.nx:
				var q := _lo + Vector2(x, z) * STEP
				# Cała wysokość gracza i stwora, nie tylko pas: nawis na wysokości głowy też zatrzymuje.
				var room := INF
				for h: float in [0.5, 0.9, 1.3, 1.7]:
					room = minf(room, rock.sample(rock.solid, Vector3(q.x, h, q.y)))
				_grid.set_point_solid(Vector2i(x, z), room < BODY * 0.9)
		for d: Dictionary in rock.p["drips"]:
			if d["kind"] == "down":
				continue
			var reach := float(d["r"]) * 1.5 + BODY
			var from := Vector2i(((d["at"] as Vector2) - Vector2.ONE * reach - _lo) / STEP)
			var to := Vector2i(((d["at"] as Vector2) + Vector2.ONE * reach - _lo) / STEP) + Vector2i.ONE
			for z in range(maxi(from.y, 0), mini(to.y + 1, rock.nz)):
				for x in range(maxi(from.x, 0), mini(to.x + 1, rock.nx)):
					if (_lo + Vector2(x, z) * STEP).distance_to(d["at"]) < reach:
						_grid.set_point_solid(Vector2i(x, z), true)

	func covers(q: Vector2) -> bool:
		return _grid.region.has_point(Vector2i(((q - _lo) / STEP).round()))

	## Czy na tym polu można stać.
	func open(q: Vector2) -> bool:
		var id := Vector2i(((q - _lo) / STEP).round())
		return _grid.region.has_point(id) and not _grid.is_point_solid(id)

	## Najbliższy punkt mapy przejść.
	func clamp_in(q: Vector2) -> Vector2:
		return q.clamp(_lo + Vector2.ONE * STEP, _lo + Vector2(_grid.region.size - Vector2i(2, 2)) * STEP)

	## Najbliższy punkt, do którego można iść prosto. Gdy droga jest wolna, to sam cel.
	func next(from: Vector2, to: Vector2) -> Vector2:
		if not covers(from) or not covers(to) or clear(from, to):
			return to
		var a := _open(from)
		var b := _open(to)
		if a.x < 0 or b.x < 0:
			return to
		var way := _grid.get_id_path(a, b)
		if way.size() < 2:
			return to
		var best := _lo + Vector2(way[1]) * STEP
		for i in range(2, way.size()):
			var q := _lo + Vector2(way[i]) * STEP
			if not clear(from, q):
				break
			best = q
		return best

	func clear(a: Vector2, b: Vector2) -> bool:
		var n := ceili(a.distance_to(b) / (STEP * 0.5))
		for i in range(1, n + 1):
			var id := Vector2i(((a.lerp(b, float(i) / n) - _lo) / STEP).round())
			if _grid.region.has_point(id) and _grid.is_point_solid(id):
				return false
		return true

	## Najbliższe wolne pole, do którego prowadzi droga od wejścia; INF, gdy nie ma go w pobliżu (ok. 5 m).
	func reachable(q: Vector2) -> Vector2:
		var door := _open(Vector2(1.0, 0.0))
		var id := Vector2i(((q - _lo) / STEP).round())
		if door.x < 0:
			return Vector2.INF
		if open(q) and not _grid.get_id_path(door, id).is_empty():
			return q
		for ring in range(1, 8):
			var best := Vector2.INF
			for z in range(-ring, ring + 1):
				for x in range(-ring, ring + 1):
					var at := id + Vector2i(x, z)
					if maxi(absi(x), absi(z)) != ring or not _grid.region.has_point(at) or _grid.is_point_solid(at):
						continue
					var spot := _lo + Vector2(at) * STEP
					if spot.distance_squared_to(q) < best.distance_squared_to(q) and not _grid.get_id_path(door, at).is_empty():
						best = spot
			if best != Vector2.INF:
				return best
		return Vector2.INF

	## Najbliższe wolne pole (stwór przy samej ścianie stoi na polu zajętym).
	func _open(q: Vector2) -> Vector2i:
		var id := Vector2i(((q - _lo) / STEP).round())
		for ring in 5:
			for z in range(-ring, ring + 1):
				for x in range(-ring, ring + 1):
					var at := id + Vector2i(x, z)
					if maxi(absi(x), absi(z)) == ring and _grid.region.has_point(at) and not _grid.is_point_solid(at):
						return at
		return Vector2i(-1, -1)
