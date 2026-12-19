class_name PeaksTerrain
extends BiomeTerrain
## Teren Mroźnych Szczytów (wersja testowa, wg szkicu docs/Mrozne_Szczyty_szkic.md), losowany przy każdej wyprawie.
## Najpierw układ (szablon obrócony i odbity z ziarna, położenia z rozrzutem), dopiero potem szum:
##   - dolina z lądowiskiem, masyw ze szczytem (ok. 175 m) i kotłem na szczycie (arena, wieczna śnieżyca),
##   - szlak: półka wycięta w zboczu serpentynami od lądowiska do krawędzi kotła (zawsze da się przejść),
##   - Parujące Źródła: łańcuch tarasów w dół zbocza wzgórza (baseny, każdy niżej od poprzedniego),
##   - półka zamarzniętego robota pod klifem (twarzą do lądowiska),
##   - lodowiec z kotła ze szczelinami w poprzek, zamarznięty strumień przez dolinę,
##   - szczyty i granie na brzegach mapy, dalej wał ginący za górami tła.
##   - etap 2 (poziom II): Dolina Kryształowych Golemów, kotlinka bez śniegu (docs/Mrozne_Szczyty_etap2.md),
##   - etap 3 (poziom III): szerszy lodowiec, a w nim tunele, linie przesunięć, okna i Arka (GlacierIce), w kotle jezioro
##     pod płytą lodu (docs/Mrozne_Szczyty_etap3.md).
## Granie z szumu "ridged", warstwy skał (półki) płatami tylko na masywie, żleby promieniście od szczytu.
## Maski dla shadera ziemi w kolorze wierzchołków: R = śnieg, G = lód (1 = szczelina), B = szlak (żwir),
## A = ciepło źródeł (mech). Te same maski czytają zapytania snow_at / ice_at (spowolnienie, poślizg).

const SUMMIT_H := 175.0
const ARENA_R := 24.0
const PAD_R := 9.0
const BUCKET := 24.0
## Półki skalne co tyle metrów (z przesunięciem z szumu).
const TERRACE := 11.0
const TRAIL_HALF := 2.4
const TRAIL_EDGE := 6.5
## Dolina Kryształowych Golemów (etap 2): promień kotlinki i głębokość dna pod brzegiem.
const HOLLOW_R := 16.0
const HOLLOW_DEPTH := 2.6

## Etap (poziom wyprawy): 0 = z wyprawy (GameState.run), 1, 2, 3.
@export var stage := 0

## Lądowisko (start i ewakuacja), wysokość placu.
var pad_center := Vector2.ZERO
var pad_z := 3.0
## Środek kotła na szczycie i arena: Vector4(x, z, promień, dno).
var summit := Vector2.ZERO
var arena := Vector4.ZERO
## Zamarznięty robot: środek, kierunek twarzy (ku lądowisku) i wysokość półki.
var robot := Vector2.ZERO
var robot_facing := Vector2.DOWN
var shelf_z := 0.0
## Wzgórze źródeł i baseny: Vector4(x, z, promień, poziom wody), od najwyższego.
var springs_hill := Vector2.ZERO
var springs_center := Vector2.ZERO
var pools: Array[Vector4] = []
## Zagajnik szklanych drzew (środek).
var grove := Vector2.ZERO
## Szlak (łamana gęsta) i wysokość półki w każdym punkcie; droga od lądowiska.
var trail := PackedVector2Array()
var trail_z := PackedFloat32Array()
var trail_s := PackedFloat32Array()
## Rampa z końca szlaku w dół do wnętrza kotła.
var ramp := PackedVector2Array()
var ramp_z := PackedFloat32Array()
var ramp_s := PackedFloat32Array()
## Lodowiec (łamana od kotła w dół) i jego powierzchnia w każdym punkcie.
var glacier := PackedVector2Array()
var glacier_z := PackedFloat32Array()
var glacier_s := PackedFloat32Array()
const GLACIER_HALF := 16.0
## Etap 3: lodowiec szeroki na ok. 50 m (przy kotle węższy), brzeg łagodnie schodzi w zbocze przez GLACIER3_EDGE m.
const GLACIER3_HALF := 25.0
const GLACIER3_EDGE := 8.0
var glacier_half := GLACIER_HALF
## Co jest pod lodem (etap 3): tunele, linie przesunięć, okna, miejsce Arki. Null w etapach 1-2.
var ice3: GlacierIce
## Wierzch płyty lodu w kotle (etap 3).
var plate_y := 0.0
var _ark_y := 0.0
## Spadek lodowca wzdłuż Arki (w stronę dziobu): pod tym kątem leży kadłub i dno niszy.
var ark_slope := 0.0
## Zamarznięty strumień przez dolinę.
var stream := PackedVector2Array()
## Szczyty na brzegu mapy: Vector4(x, z, wysokość, promień).
var peaks: Array[Vector4] = []
## Kępy Heater Bloom (topią śnieg wokół): Vector3(x, z, skala).
var heaters: Array[Vector3] = []
## Kierunek wiatru (dokąd wieje) w XZ: zaspy po zawietrznej, pióra szronu, śnieg.
var wind := Vector2.RIGHT
## Dolina (etap 2): Vector3(x, z, promień), promień 0 = brak; wysokość dna.
var hollow := Vector3.ZERO
var hollow_z := 0.0

var _ang := 0.0
## Położenia w układzie szablonu (przed obrotem i odbiciem), z rozrzutem.
var _t_pad := Vector2.ZERO
var _t_summit := Vector2.ZERO
var _t_hill := Vector2.ZERO
var _flip := false
var _ridge := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
var _fine := FastNoiseLite.new()
var _warp := FastNoiseLite.new()
## Odcinki łamanych w kubełkach: nazwa -> {"a": PackedVector2Array, "b": ..., "s0": PackedFloat32Array, "buckets": {}}
var _lines: Dictionary = {}
var _snow := PackedFloat32Array()
var _heater_buckets: Dictionary = {}
var _ice := PackedFloat32Array()


func _ready() -> void:
	_layout()
	_grid = _heights()
	# Etap 3: ziemia z wyciętymi tunelami i szczelinami, nad nimi pokrywy (GlacierIce); _grid to wierzch.
	var solid := ice3.carve(_grid) if ice3 else _grid
	var instance := MeshInstance3D.new()
	instance.name = "Mesh"
	instance.mesh = _build_mesh(solid)
	instance.material_override = _floor_material()
	instance.set_meta("no_outline", true)
	add_child(instance)
	_build_collision(solid)
	if ice3:
		add_child(ice3)
		ice3.finish(instance.material_override)
	_build_bounds()


func _bounds_height() -> float:
	return 700.0


# --- Układ (losowanie) ------------------------------------------------------

## Punkt szablonu (oś Y szablonu: od lądowiska ku szczytowi) w świecie: odbicie i obrót z ziarna.
func _tp(v: Vector2) -> Vector2:
	return Vector2(-v.x if _flip else v.x, v.y).rotated(_ang)


func _jit(r: float) -> Vector2:
	return Vector2(rng.randf_range(-r, r), rng.randf_range(-r, r))


func _layout() -> void:
	level_seed = terrain_seed if terrain_seed != 0 else Seeds.level()
	if stage <= 0:
		stage = GameState.run.level if GameState.run and GameState.run.biome == &"peaks" else 1
	rng.seed = Seeds.derive(level_seed, "terrain")
	var s := rng.randi()
	_ridge.seed = s
	_ridge.noise_type = FastNoiseLite.TYPE_PERLIN
	_ridge.frequency = 0.0075
	_ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridge.fractal_octaves = 5
	_ridge.fractal_lacunarity = 2.05
	_detail.seed = s + 1
	_detail.frequency = 0.035
	_detail.fractal_octaves = 4
	_fine.seed = s + 2
	_fine.frequency = 0.21
	_fine.fractal_type = FastNoiseLite.FRACTAL_NONE
	_warp.seed = s + 3
	_warp.frequency = 0.012
	_warp.fractal_octaves = 3
	_ang = rng.randf() * TAU
	_flip = rng.randf() < 0.5
	_t_pad = Vector2(0, -138) + _jit(14.0)
	_t_summit = Vector2(25, 100) + _jit(14.0)
	_t_hill = Vector2(-125, -30) + _jit(12.0)
	pad_center = _tp(_t_pad)
	summit = _tp(_t_summit)
	springs_hill = _tp(_t_hill)
	robot = _tp(Vector2(-45, 5) + _jit(10.0))
	robot_facing = (pad_center - robot).normalized()
	grove = _tp(Vector2(-50, -95) + _jit(8.0))
	wind = _tp(Vector2(1.0, 0.25)).normalized()
	_layout_lines()
	_layout_peaks()
	# Wysokości pomocnicze liczone po kolei, bo każda warstwa stoi na poprzedniej.
	shelf_z = _stage(robot.x, robot.y, 0)
	var ring := PackedFloat32Array()
	for i in 72:
		var a := TAU * i / 72.0
		for r: float in [ARENA_R + 3.0, ARENA_R + 6.0, ARENA_R + 9.0]:
			var p := summit + Vector2.from_angle(a) * r
			ring.append(_stage(p.x, p.y, 1))
	ring.sort()
	arena = Vector4(summit.x, summit.y, ARENA_R, ring[int(ring.size() * 0.35)] - 7.0)
	if stage >= 3:
		glacier_half = GLACIER3_HALF
		plate_y = arena.w + 2.5
	_layout_glacier_z()
	_layout_pools()
	_layout_trail_z()
	pad_z = maxf(1.0, _stage(pad_center.x, pad_center.y, 6))
	if stage == 2:
		_layout_hollow()
	if stage >= 3:
		var g3 := GlacierIce.new()
		g3.layout(self)
		var foot := Vector2(g3.ark.x, g3.ark.y) + g3.ark_out * 13.0
		_ark_y = _stage(foot.x, foot.y, 6)  # plac przed wyrwą równo z lodowcem
		var bow := g3.ark_bow_dir() * 20.0
		ark_slope = clampf((_stage(foot.x + bow.x, foot.y + bow.y, 6) - _stage(foot.x - bow.x, foot.y - bow.y, 6)) / 40.0, -0.8, 0.8)
		ice3 = g3
	_layout_heaters()


## Szlak, lodowiec i strumień (łamane z szablonu, potem gęste krzywe).
func _layout_lines() -> void:
	# Szlak: serpentyny po stronie przeciwnej do robota i źródeł, od lądowiska do krawędzi kotła.
	var t_summit := _t_summit
	var t_pad := _t_pad
	var start := t_pad + (t_summit - t_pad).normalized() * 11.0
	var end := t_summit + Vector2(0.6, -0.8).normalized() * (ARENA_R + 7.0)
	var along := (end - start).normalized()
	var perp := Vector2(along.y, -along.x)
	if perp.x < 0.0:
		perp = -perp
	var legs := rng.randi_range(8, 10)
	var ctrl: Array[Vector2] = []
	for i in legs + 1:
		var t := float(i) / legs
		var p := start.lerp(end, t) + perp * 40.0 * sin(PI * t)
		if i > 0 and i < legs:
			p += perp * (18.0 if i % 2 else -18.0) * pow(sin(PI * t), 0.6) + _jit(3.0)
		ctrl.append(_tp(p))
	ctrl[0] = _tp(start)
	trail = _spline(ctrl, 8)
	trail_s = _cumulative(trail)
	_index_line("trail", trail, trail_s)
	# Lodowiec: z kotła w dół, w stronę robota (odbicie i obrót jak reszta).
	var g: Array[Vector2] = []
	for v in [Vector2(-20, 28), Vector2(-60, 50), Vector2(-100, 35), Vector2(-135, 5), Vector2(-160, -25)]:
		g.append(_tp(t_summit + v + _jit(6.0)))
	if stage >= 3:  # dłuższy jęzor: tunele i linie przesunięć mieszczą się poniżej stromego czoła
		g.append(_tp(t_summit + Vector2(-183, -58)))
	glacier = _spline(g, 8)
	glacier_s = _cumulative(glacier)
	_index_line("glacier", glacier, glacier_s)
	# Strumień: spod źródeł przez dolinę obok lądowiska.
	var st: Array[Vector2] = []
	var hill_t := _t_hill
	for v in [hill_t + Vector2(35, -30), Vector2(-62, -80), Vector2(-30, -94), Vector2(0, -104), Vector2(30, -110),
			Vector2(62, -118), Vector2(100, -134), Vector2(130, -150)]:
		st.append(_tp(v + _jit(5.0)))
	stream = _spline(st, 8)
	_index_line("stream", stream, _cumulative(stream))


## Szczyty na brzegu mapy (linia nieba): z dala od lądowiska, kotła, robota i źródeł.
func _layout_peaks() -> void:
	peaks.clear()
	for attempt in 300:
		if peaks.size() >= 6:
			break
		var a := rng.randf() * TAU
		var p := Vector2.from_angle(a) * rng.randf_range(170.0, 205.0)
		p = p.clamp(Vector2(-195, -195), Vector2(195, 195))
		if p.distance_to(pad_center) < 90.0 or p.distance_to(summit) < 70.0 or p.distance_to(robot) < 60.0:
			continue
		if p.distance_to(springs_hill) < 60.0:
			continue
		var ok := true
		for q in peaks:
			if p.distance_to(Vector2(q.x, q.y)) < 70.0:
				ok = false
		if ok:
			peaks.append(Vector4(p.x, p.y, rng.randf_range(85.0, 165.0), rng.randf_range(55.0, 85.0)))


## Powierzchnia lodowca: wygładzona i malejąca od kotła w dół (próbki terenu przed lodowcem).
func _layout_glacier_z() -> void:
	glacier_z.resize(glacier.size())
	for i in glacier.size():
		var acc := 0.0
		for k in 9:
			var o := Vector2.from_angle(TAU * k / 9.0) * (8.0 if k > 0 else 0.0)
			acc += _stage(glacier[i].x + o.x, glacier[i].y + o.y, 2)
		glacier_z[i] = acc / 9.0
	glacier_z = _movavg(glacier_z, 11 if stage < 3 else 17)
	for i in range(1, glacier_z.size()):
		glacier_z[i] = minf(glacier_z[i], glacier_z[i - 1])


## Parujące Źródła: łańcuch basenów w dół zbocza wzgórza, każdy 0,9-1,3 m niżej od poprzedniego.
func _layout_pools() -> void:
	pools.clear()
	var c0 := springs_hill + _tp(Vector2(7, -5)) - _tp(Vector2.ZERO)
	var dirs := [Vector2(10, -11), Vector2(20, -15), Vector2(30, -25), Vector2(40, -34), Vector2(47, -46)]
	var ctrl: Array[Vector2] = [c0]
	for v in dirs:
		ctrl.append(c0 + _tp(v) - _tp(Vector2.ZERO))
	var chain := _spline(ctrl, 2)
	var side := (_tp(Vector2(0.7, 0.7)) - _tp(Vector2.ZERO))
	var z_prev := INF
	for k in chain.size():
		var c := chain[k] + side * (rng.randf_range(0.5, 2.5) * (-1.0 if k % 2 else 1.0))
		var r := rng.randf_range(2.8, 4.3)
		var zb := _stage(c.x, c.y, 4)
		var z := zb if z_prev == INF else minf(zb, z_prev - rng.randf_range(0.9, 1.3))
		pools.append(Vector4(c.x, c.y, r, z))
		z_prev = z
	springs_center = Vector2.ZERO
	for p in pools:
		springs_center += Vector2(p.x, p.y)
	springs_center /= pools.size()


## Wysokość półki szlaku: pół na pół równe nachylenie od lądowiska do krawędzi kotła i wygładzony teren wokół,
## nigdy nie maleje ku szczytowi i nigdzie nie jest bardziej strome niż TRAIL_GRADE (przejścia w przód i wstecz).
## Na końcu rampa z krawędzi w dół do wnętrza kotła (osobna łamana "ramp").
const TRAIL_GRADE := 0.6


func _layout_trail_z() -> void:
	var n := trail.size()
	var terrain_z := PackedFloat32Array()
	terrain_z.resize(n)
	for i in n:
		var acc := 0.0
		for k in 7:
			var o := Vector2.from_angle(TAU * k / 7.0) * (3.0 if k > 0 else 0.0)
			acc += _stage(trail[i].x + o.x, trail[i].y + o.y, 5)
		terrain_z[i] = acc / 7.0
	terrain_z = _movavg(terrain_z, 9)
	for i in range(1, n):
		terrain_z[i] = maxf(terrain_z[i], terrain_z[i - 1])
	var z0 := terrain_z[0]
	# Szlak dochodzi do krawędzi misy zawsze na wysokości jej brzegu: przecina grań wcięciem albo idzie nasypem.
	var z1 := arena.w + 8.5
	for i in n:
		terrain_z[i] = minf(terrain_z[i], z1)
	var total := trail_s[n - 1]
	trail_z.resize(n)
	for i in n:
		trail_z[i] = 0.5 * lerpf(z0, z1, trail_s[i] / total) + 0.5 * terrain_z[i]
	# Obwiednie: z każdego punktu da się dojść do końca (dolna) i nie dalej niż pozwala nachylenie od startu (górna),
	# potem nigdy w dół i nigdzie stromiej niż `grade`. Szlak za krótki na całe podejście: trochę stromiej.
	var grade := maxf(TRAIL_GRADE, (z1 - z0) / total * 1.05)
	for i in n:
		var lo := z1 - grade * (total - trail_s[i])
		var hi := z0 + grade * trail_s[i]
		trail_z[i] = clampf(trail_z[i], minf(lo, hi), hi)
	for i in range(1, n):
		trail_z[i] = maxf(trail_z[i], trail_z[i - 1])
	for i in range(1, n):
		trail_z[i] = minf(trail_z[i], trail_z[i - 1] + grade * (trail_s[i] - trail_s[i - 1]))
	# Rampa z końca szlaku do wnętrza kotła: liniowo w dół do dna misy.
	# Rampa od końca szlaku w dół do dna misy (za swoim początkiem nic nie wcina: _stage pomija ten kraniec).
	var end := trail[n - 1]
	var inner := summit + (end - summit).normalized() * ARENA_R * 0.45
	var bowl_z := arena.w + 8.0 * pow(0.45, 2.0)
	if stage >= 3:
		inner = summit + (end - summit).normalized() * ARENA_R * 0.93
		bowl_z = plate_y
	ramp = PackedVector2Array([end, end.lerp(inner, 0.5), inner])
	ramp_z = PackedFloat32Array([trail_z[n - 1], lerpf(trail_z[n - 1], bowl_z, 0.5), bowl_z])
	ramp_s = _cumulative(ramp)
	_index_line("ramp", ramp, ramp_s)


## Dolina Kryształowych Golemów: płaskie miejsce nisko (do 30 m nad lądowiskiem), z dala od lądowiska, szlaku,
## źródeł, robota, kotła, lodowca i strumienia; brzeg kotlinki możliwie równy (da się wejść z każdej strony).
## Ziarno osobne ("hollow"), żeby etap 2 nie zmieniał reszty układu mapy.
func _layout_hollow() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = Seeds.derive(level_seed, "hollow")
	var best := Vector3.ZERO
	var best_spread := INF
	var best_z := 0.0
	for attempt in 260:
		var c := Vector2(r.randf_range(-150, 150), r.randf_range(-150, 150))
		if c.distance_to(pad_center) < 50.0 or c.distance_to(springs_center) < 50.0 or c.distance_to(robot) < 45.0:
			continue
		if c.distance_to(summit) < 75.0 or c.distance_to(grove) < 28.0:
			continue
		if line_distance("trail", c.x, c.y) < HOLLOW_R + 12.0 or line_distance("glacier", c.x, c.y) < GLACIER_HALF + HOLLOW_R + 6.0:
			continue
		if line_distance("stream", c.x, c.y) < HOLLOW_R + 6.0:
			continue
		var ring := PackedFloat32Array()
		for i in 16:
			var q := c + Vector2.from_angle(TAU * i / 16.0) * HOLLOW_R * 1.25
			ring.append(_stage(q.x, q.y, 6))
		ring.sort()
		if ring[ring.size() - 1] - pad_z > 30.0:
			continue
		var spread := ring[ring.size() - 1] - ring[0]
		if spread < best_spread:
			best_spread = spread
			best = Vector3(c.x, c.y, HOLLOW_R)
			best_z = ring[ring.size() / 2] - HOLLOW_DEPTH
		if best_spread < 4.0:
			break
	hollow = best
	hollow_z = best_z


## Heater Bloomy: przy kominie, co kawałek przy szlaku (ciepłe przystanki), w dolinie i przy źródłach.
func _layout_heaters() -> void:
	heaters.clear()
	for k in range(4, trail.size() - 4, 7):
		var d := (trail[k + 1] - trail[k]).normalized()
		var sd := Vector2(-d.y, d.x) * (1.0 if k % 2 else -1.0)
		var p := trail[k] + sd * 3.6
		heaters.append(Vector3(p.x, p.y, rng.randf_range(0.8, 1.2)))
	var tries := 0
	while heaters.size() < 48 and tries < 3000:
		tries += 1
		var p := pad_center + Vector2(rng.randf_range(-150, 150), rng.randf_range(-150, 150))
		if absf(p.x) > half_size - 10.0 or absf(p.y) > half_size - 10.0:
			continue
		if p.distance_to(pad_center) < 16.0 or _stage(p.x, p.y, 7) - pad_z > 40.0:
			continue
		if hollow.z > 0.0 and p.distance_to(Vector2(hollow.x, hollow.y)) < hollow.z + 6.0:
			continue
		if line_distance("trail", p.x, p.y) < 4.0 or line_distance("stream", p.x, p.y) < 3.0:
			continue
		heaters.append(Vector3(p.x, p.y, rng.randf_range(0.7, 1.3)))
	for i in range(0, pools.size(), 3):
		var pl := pools[i]
		var p := Vector2(pl.x, pl.y) + _tp(Vector2(pl.z + 2.0, 0.5)) - _tp(Vector2.ZERO)
		heaters.append(Vector3(p.x, p.y, 0.9))
	_heater_buckets.clear()
	for i in heaters.size():
		var k := Vector2i(floori(heaters[i].x / 16.0), floori(heaters[i].y / 16.0))
		if not _heater_buckets.has(k):
			_heater_buckets[k] = []
		(_heater_buckets[k] as Array).append(i)


# --- Łamane (kubełki do szybkiej odległości) ---------------------------------

static func _spline(control: Array[Vector2], per: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in control.size() - 1:
		var p0 := control[maxi(i - 1, 0)]
		var p1 := control[i]
		var p2 := control[i + 1]
		var p3 := control[mini(i + 2, control.size() - 1)]
		for k in per:
			var t := float(k) / per
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
				+ (3.0 * p1 - p0 - 3.0 * p2 + p3) * t3))
	out.append(control[control.size() - 1])
	return out


static func _cumulative(pts: PackedVector2Array) -> PackedFloat32Array:
	var s := PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		s.append(s[i - 1] + pts[i].distance_to(pts[i - 1]))
	return s


static func _movavg(a: PackedFloat32Array, w: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(a.size())
	var h := w / 2
	for i in a.size():
		var acc := 0.0
		for k in range(-h, h + 1):
			acc += a[clampi(i + k, 0, a.size() - 1)]
		out[i] = acc / (2 * h + 1)
	return out


func _index_line(key: String, pts: PackedVector2Array, s: PackedFloat32Array) -> void:
	# Tablice spakowane kopiują się przy przypisaniu, więc budowane lokalnie i wkładane do słownika na końcu.
	var A := PackedVector2Array()
	var B := PackedVector2Array()
	var S0 := PackedFloat32Array()
	var buckets := {}
	var reach := 42.0 if key == "glacier" and stage >= 3 else 30.0
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var idx := A.size()
		A.append(a)
		B.append(b)
		S0.append(s[i])
		var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2.ONE * reach
		var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2.ONE * reach
		for bx in range(floori(lo.x / BUCKET), floori(hi.x / BUCKET) + 1):
			for bz in range(floori(lo.y / BUCKET), floori(hi.y / BUCKET) + 1):
				var key2 := Vector2i(bx, bz)
				if not buckets.has(key2):
					buckets[key2] = PackedInt32Array()
				var arr: PackedInt32Array = buckets[key2]
				arr.append(idx)
				buckets[key2] = arr
	_lines[key] = {"a": A, "b": B, "s0": S0, "buckets": buckets}


## Odległość od łamanej i droga wzdłuż niej: Vector2(odległość, s); daleko (> ok. 30 m): (INF, 0).
func _line_info(key: String, x: float, z: float) -> Vector2:
	var info: Dictionary = _lines[key]
	var buckets: Dictionary = info["buckets"]
	var k := Vector2i(floori(x / BUCKET), floori(z / BUCKET))
	if not buckets.has(k):
		return Vector2(INF, 0.0)
	var p := Vector2(x, z)
	var best := INF
	var best_s := 0.0
	var A: PackedVector2Array = info["a"]
	var B: PackedVector2Array = info["b"]
	var S: PackedFloat32Array = info["s0"]
	for i: int in buckets[k]:
		var ab := B[i] - A[i]
		var l2 := ab.length_squared()
		var t := clampf((p - A[i]).dot(ab) / maxf(l2, 0.0001), 0.0, 1.0)
		var d := p.distance_to(A[i] + ab * t)
		if d < best:
			best = d
			best_s = S[i] + t * sqrt(l2)
	return Vector2(best, best_s)


func line_distance(key: String, x: float, z: float) -> float:
	return _line_info(key, x, z).x


static func _interp(s_arr: PackedFloat32Array, v_arr: PackedFloat32Array, s: float) -> float:
	if s <= s_arr[0]:
		return v_arr[0]
	var n := s_arr.size()
	if s >= s_arr[n - 1]:
		return v_arr[n - 1]
	var lo := 0
	var hi := n - 1
	while hi - lo > 1:
		var mid := (lo + hi) / 2
		if s_arr[mid] <= s:
			lo = mid
		else:
			hi = mid
	var t := (s - s_arr[lo]) / maxf(s_arr[hi] - s_arr[lo], 0.0001)
	return lerpf(v_arr[lo], v_arr[hi], t)


# --- Wysokość ----------------------------------------------------------------

func _ridged(x: float, z: float) -> float:
	return clampf(_ridge.get_noise_2d(x, z) * 0.75 + 0.5, 0.0, 1.0)


func height_at(x: float, z: float) -> float:
	return _stage(x, z, 7)


## Teren warstwa po warstwie: 0 = masyw, granie, szczyty brzegu, wzgórze źródeł, półki i żleby;
## 1 = półka robota z klifem; 2 = kocioł; 3 = lodowiec; 4 = strumień; 5 = baseny źródeł; 6 = szlak; 7 = lądowisko.
func _stage(x: float, z: float, upto: int) -> float:
	var p := Vector2(x, z)
	var R := _ridged(x, z)
	var D := _detail.get_noise_2d(x, z)
	var W2 := _warp.get_noise_2d(x, z)
	var dS := p.distance_to(summit)
	var massif := SUMMIT_H * pow(clampf(1.0 - dS / 175.0, 0.0, 1.0), 1.7)
	var h := massif * (0.5 + 0.75 * R)
	for pk in peaks:
		var d := p.distance_to(Vector2(pk.x, pk.y))
		if d < pk.w:
			h = maxf(h, pk.z * pow(1.0 - d / pk.w, 1.6) * (0.5 + 0.75 * R))
	var e := maxf(absf(x), absf(z))
	h += 70.0 * pow(smoothstep(130.0, 215.0, e), 1.3) * (0.45 + 0.8 * R)
	h += 3.0 + 4.0 * D
	var dH := p.distance_to(springs_hill)
	if dH < 55.0:
		h += 17.0 * pow(1.0 - dH / 55.0, 1.6)
	# Półki skalne płatami (tylko na masywie) i żleby promieniście od szczytu.
	var t := h / TERRACE + 0.7 * W2
	var fl := floorf(t)
	var hq := (fl + smoothstep(0.15, 0.85, t - fl) - 0.7 * W2) * TERRACE
	var patchy := smoothstep(-0.15, 0.25, W2 + 0.35 * D)
	h += (hq - h) * smoothstep(14.0, 34.0, h) * (0.2 + 0.6 * patchy) * clampf(1.2 - dS / 180.0, 0.0, 1.0)
	if dS < 170.0 and h > 30.0:
		var th := atan2(z - summit.y, x - summit.x)
		var gully := absf(sin(th * 13.0 + 3.0 * W2 + 1.5 * D))
		h -= 4.0 * smoothstep(0.9, 0.995, gully) * smoothstep(30.0, 60.0, h) * (1.0 - dS / 170.0)
	if upto < 1:
		return h
	# Półka robota (łagodnie przechodzi w zbocze) i klif za nim.
	var q := p - robot
	var dR := q.length()
	if dR < 75.0:
		h += (shelf_z - h) * pow(1.0 - smoothstep(30.0, 75.0, dR), 1.5)
		var along := q.dot(robot_facing)
		var lat := q.dot(Vector2(-robot_facing.y, robot_facing.x))
		var cliff := smoothstep(-10.0, -14.0, along) * pow(clampf(1.0 - absf(lat) / 40.0, 0.0, 1.0), 0.5)
		cliff *= 1.0 - smoothstep(45.0, 75.0, dR)
		h = maxf(h, h * (1.0 - cliff) + (shelf_z + 24.0 + 3.0 * D) * cliff)
	if upto < 2:
		return h
	# Kocioł na szczycie.
	if arena.z > 0.0 and dS < ARENA_R * 1.3:
		var bowl := arena.w + 8.0 * pow(dS / ARENA_R, 2.0)
		var w := 1.0 - smoothstep(ARENA_R, ARENA_R * 1.3, dS)
		if stage >= 3:  # Serce Lodowca: płaska płyta lodu i brzeg jeziora
			h += (plate_y - h) * w if h > plate_y or dS < ARENA_R else plate_y - h
		else:
			h -= (h - minf(h, bowl)) * w
	if upto < 3:
		return h
	# Lodowiec: wypukły jęzor nad wygładzoną linią, szczeliny w poprzek.
	if not glacier_z.is_empty():
		var gi := _line_info("glacier", x, z)
		var half := glacier_half_at(gi.y)
		var edge := glacier_edge(half)
		if gi.x < edge:
			var zg := _interp(glacier_s, glacier_z, gi.y) + 2.0 * (1.0 - pow(minf(gi.x / half, 1.0), 2.0))
			var gm := 1.0 - smoothstep(half * 0.9, edge, gi.x)
			h += (zg - h) * gm
			if _crevasse(gi, D, W2, x, z):
				h -= 3.5
	if upto < 4:
		return h
	var sd := line_distance("stream", x, z)
	if sd < 4.6:
		h -= 0.45 * (1.0 - smoothstep(2.4, 4.6, sd))
	if upto < 5:
		return h
	for pl in (pools if p.distance_to(springs_center) < 80.0 else []):
		var d := p.distance_to(Vector2(pl.x, pl.y))
		if d < pl.z:
			h = pl.w - 0.35
		elif d < pl.z + 1.3:
			h = pl.w + 0.12
		elif d < pl.z + 5.0:
			h += (pl.w + 0.05 - h) * (1.0 - smoothstep(pl.z + 1.3, pl.z + 5.0, d))
	if upto < 6:
		return h
	if hollow.z > 0.0:
		var dHo := p.distance_to(Vector2(hollow.x, hollow.y))
		if dHo < hollow.z * 1.45:
			var bowl := hollow_z + HOLLOW_DEPTH * pow(minf(dHo / hollow.z, 1.0), 2.0)
			h += (bowl - h) * (1.0 - smoothstep(hollow.z, hollow.z * 1.45, dHo))
	if not trail_z.is_empty():
		var ti := _line_info("trail", x, z)
		if ti.x < TRAIL_EDGE:
			var zt := _interp(trail_s, trail_z, ti.y)
			h += (zt - h) * (1.0 - smoothstep(TRAIL_HALF, TRAIL_EDGE, ti.x))
	if not ramp_z.is_empty():
		var ri := _line_info("ramp", x, z)
		if ri.x < TRAIL_EDGE and ri.y > 0.01:
			var zr := _interp(ramp_s, ramp_z, ri.y)
			h += (zr - h) * (1.0 - smoothstep(TRAIL_HALF, TRAIL_EDGE, ri.x))
	if upto < 7:
		return h
	if ice3 and ice3.ark.z > 0.0:  # plac przed wyrwą Arki
		var a0 := Vector2(ice3.ark.x, ice3.ark.y)
		var dA := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a0, a0 + ice3.ark_out * 12.0))
		# Nisza w zboczu na kadłub: bez niej Arka tkwiłaby w klifie i widać byłoby samą wyrwę.
		var qa := p - a0
		var al := qa.dot(ice3.ark_bow_dir())
		var deep := -qa.dot(ice3.ark_out)
		if al > -56.0 and al < 22.0 and deep > -8.0 and deep < 34.0:
			var bed := _ark_y + ark_slope * al - 0.4 + 0.12 * deep + 0.7 * D
			var k := (1.0 - smoothstep(14.0, 34.0, deep)) * smoothstep(-56.0, -42.0, al) * (1.0 - smoothstep(8.0, 22.0, al)) * smoothstep(-8.0, -1.0, deep)
			k *= smoothstep(7.0, 14.0, line_distance("trail", x, z))
			h += (minf(h, bed) - h) * k
		if dA < 11.0:
			h += (_ark_y - h) * (1.0 - smoothstep(5.0, 11.0, dA))
	var dP := p.distance_to(pad_center)
	if dP < PAD_R + 14.0:
		h += (pad_z - h) * (1.0 - smoothstep(PAD_R, PAD_R + 14.0, dP))
	return h


## Pół szerokości lodowca w miejscu s (etap 3: przy kotle węższy, żeby nie wchodził na arenę).
func glacier_half_at(s: float) -> float:
	return glacier_half if stage < 3 else lerpf(13.0, glacier_half, smoothstep(5.0, 45.0, s))


## Gdzie kończy się wpływ lodowca na teren (w bok od osi).
func glacier_edge(half: float) -> float:
	return half * 1.5 if stage < 3 else half + GLACIER3_EDGE


func _crevasse(gi: Vector2, D: float, W2: float, x: float, z: float) -> bool:
	var glen := glacier_s[glacier_s.size() - 1]
	if gi.y < 25.0 or gi.y > glen - 15.0:
		return false
	var L := _fine.get_noise_2d(gi.y, gi.x)
	if gi.x > (9.0 if stage < 3 else 17.0) + 5.0 * L or D + 0.4 * L < -0.15:
		return false
	if ice3 and ice3.blocks(x, z):
		return false
	var ph := (gi.y + 9.0 * D + 14.0 * W2) / 11.0
	return absf(ph - floorf(ph) - 0.5) < 0.045 + 0.03 * D


# --- Maski (śnieg, lód, szlak, ciepło) ---------------------------------------

func _vertex_colors(heights: PackedFloat32Array) -> PackedColorArray:
	var cols := PackedColorArray()
	cols.resize(SAMPLES * SAMPLES)
	_snow.resize(SAMPLES * SAMPLES)
	_ice.resize(SAMPLES * SAMPLES)
	var ext := _extent()
	for iz in SAMPLES:
		var z := -ext + iz * cell
		for ix in SAMPLES:
			var x := -ext + ix * cell
			var i := iz * SAMPLES + ix
			var hl := heights[iz * SAMPLES + maxi(ix - 1, 0)]
			var hr := heights[iz * SAMPLES + mini(ix + 1, SAMPLES - 1)]
			var hu := heights[maxi(iz - 1, 0) * SAMPLES + ix]
			var hd := heights[mini(iz + 1, SAMPLES - 1) * SAMPLES + ix]
			var nrm := Vector3(-(hr - hl) / (2.0 * cell), 1.0, -(hd - hu) / (2.0 * cell)).normalized()
			var m := _masks(x, z, heights[i], nrm)
			if ice3 and ice3.carved(i):  # dno i ściany wycięć: głęboki błękit
				m = Color(0.0, 1.0, 0.0, 0.0)
			cols[i] = m
			_snow[i] = m.r
			_ice[i] = m.g
	return cols


func _masks(x: float, z: float, h: float, nrm: Vector3) -> Color:
	var p := Vector2(x, z)
	var D := _detail.get_noise_2d(x, z)
	var L := _fine.get_noise_2d(x, z)
	var slope := 1.0 - nrm.y
	var rel := h - pad_z
	var alt := smoothstep(12.0, 36.0, rel)
	var flat := 1.0 - smoothstep(0.19, 0.33, slope)
	var lee := clampf(nrm.x * wind.x + nrm.z * wind.y, 0.0, 1.0)
	var patch := smoothstep(-0.02, 0.28, D + 0.15 * L)
	var snow := flat * (alt * clampf(0.8 + 0.6 * lee + 0.25 * D, 0.0, 1.0) + (1.0 - alt) * patch * 0.95)
	snow = clampf(snow + 0.35 * lee * flat * smoothstep(10.0, 30.0, rel), 0.0, 1.0)
	var warm := 1.0 - smoothstep(20.0, 34.0, p.distance_to(springs_center))
	snow *= 1.0 - warm
	if hollow.z > 0.0:  # w Dolinie nie pada śnieg (brzeg poszarpany szumem)
		snow *= smoothstep(hollow.z * 0.95, hollow.z * 1.2 + 2.0 * D, p.distance_to(Vector2(hollow.x, hollow.y)))
	var trail_m := 1.0 - smoothstep(2.8, 4.0, line_distance("trail", x, z))
	snow *= 1.0 - 0.85 * trail_m
	var melt := 0.0
	var hk := Vector2i(floori(x / 16.0), floori(z / 16.0))
	for bx in range(hk.x - 1, hk.x + 2):
		for bz in range(hk.y - 1, hk.y + 2):
			for hi: int in _heater_buckets.get(Vector2i(bx, bz), []):
				var ht := heaters[hi]
				var d := p.distance_to(Vector2(ht.x, ht.y))
				if d < 8.0 * ht.z:
					melt = maxf(melt, exp(-pow(d / (2.4 * ht.z), 2.0)))
	snow *= 1.0 - melt
	snow *= smoothstep(PAD_R - 1.0, PAD_R + 4.0, p.distance_to(pad_center))
	var ice := 0.0
	var gi := _line_info("glacier", x, z)
	var half := glacier_half_at(gi.y)
	if gi.x < glacier_edge(half):
		var gm := 1.0 - smoothstep(half * 0.9, glacier_edge(half), gi.x)
		ice = gm * clampf(0.55 + 0.45 * smoothstep(0.0, 0.4, D), 0.0, 1.0) * 0.8
		if _crevasse(gi, D, _warp.get_noise_2d(x, z), x, z):
			ice = 1.0
	ice = maxf(ice, (1.0 - smoothstep(2.2, 3.0, line_distance("stream", x, z))) * 0.8)
	ice *= 1.0 - trail_m
	var gravel := maxf(trail_m, melt * 0.6)
	return Color(snow, ice, gravel, warm)


## Śnieg w punkcie (0..1): gruby śnieg spowalnia.
func snow_at(x: float, z: float) -> float:
	return _sample(_snow, x, z)


## Lód w punkcie (0..1; 1 = szczelina): ślisko.
func ice_at(x: float, z: float) -> float:
	return _sample(_ice, x, z)


func _sample(arr: PackedFloat32Array, x: float, z: float) -> float:
	if arr.is_empty():
		return 0.0
	var ext := _extent()
	var fx := clampf((x + ext) / cell, 0.0, SAMPLES - 1.001)
	var fz := clampf((z + ext) / cell, 0.0, SAMPLES - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var u := fx - ix
	var v := fz - iz
	var a := lerpf(arr[iz * SAMPLES + ix], arr[iz * SAMPLES + ix + 1], u)
	var b := lerpf(arr[(iz + 1) * SAMPLES + ix], arr[(iz + 1) * SAMPLES + ix + 1], u)
	return lerpf(a, b, v)


# --- Zapytania ---------------------------------------------------------------

func pad_point() -> Vector3:
	return surface_point(pad_center.x, pad_center.y)


func near_pad(x: float, z: float, margin := 0.0) -> bool:
	return Vector2(x, z).distance_to(pad_center) < PAD_R + margin


func in_arena(x: float, z: float, margin := 0.0) -> bool:
	return Vector2(x, z).distance_to(summit) < ARENA_R + margin


func arena_point() -> Vector3:
	return surface_point(summit.x, summit.y)


func robot_point() -> Vector3:
	return global_transform * Vector3(robot.x, shelf_z, robot.y)


func in_robot(x: float, z: float, margin := 0.0) -> bool:
	return Vector2(x, z).distance_to(robot + robot_facing * 3.0) < 20.0 + margin


## W Dolinie Kryształowych Golemów (etap 2; bez Doliny zawsze false).
func in_hollow(x: float, z: float, margin := 0.0) -> bool:
	return hollow.z > 0.0 and Vector2(x, z).distance_to(Vector2(hollow.x, hollow.y)) < hollow.z + margin


func hollow_point() -> Vector3:
	return surface_point(hollow.x, hollow.y) if hollow.z > 0.0 else Vector3.INF


func in_springs(x: float, z: float, margin := 0.0) -> bool:
	for pl in pools:
		if Vector2(x, z).distance_to(Vector2(pl.x, pl.y)) < pl.z + 1.3 + margin:
			return true
	return false


## Kierunek lodowca (wzdłuż jęzora) przy punkcie: kierunek najbliższego odcinka linii lodowca.
func glacier_dir(x: float, z: float) -> Vector2:
	var p := Vector2(x, z)
	var best := INF
	var dir := Vector2(0, 1)
	for i in glacier.size() - 1:
		var a := glacier[i]
		var b := glacier[i + 1]
		var ab := b - a
		var k := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var d := p.distance_to(a + ab * k)
		if d < best:
			best = d
			dir = ab.normalized()
	return dir


## Punkt na szlaku (t = 0 przy lądowisku, 1 przy kotle), na wysokości półki.
func trail_point(t: float) -> Vector3:
	var s := clampf(t, 0.0, 1.0) * trail_s[trail_s.size() - 1]
	var i := 0
	while i < trail_s.size() - 2 and trail_s[i + 1] < s:
		i += 1
	var k := (s - trail_s[i]) / maxf(trail_s[i + 1] - trail_s[i], 0.0001)
	var p := trail[i].lerp(trail[i + 1], k)
	return global_transform * Vector3(p.x, lerpf(trail_z[i], trail_z[i + 1], k), p.y)


## Losowe miejsce, po którym da się chodzić (nachylenie < max_slope), z dala od lądowiska, robota i basenów.
func random_point(r: RandomNumberGenerator, pad_clear := 14.0, max_slope := 0.25, max_rel_h := INF) -> Vector3:
	for attempt in 80:
		var x := r.randf_range(-half_size + 12.0, half_size - 12.0)
		var z := r.randf_range(-half_size + 12.0, half_size - 12.0)
		if near_pad(x, z, pad_clear) or in_robot(x, z, 2.0) or in_springs(x, z, 1.0) or in_hollow(x, z, 2.0):
			continue
		if slope_at(x, z) > max_slope or mesh_height_at(x, z) - pad_z > max_rel_h:
			continue
		return surface_point(x, z)
	var a := r.randf_range(0, TAU)
	return surface_point(pad_center.x + cos(a) * (PAD_R + 5.0), pad_center.y + sin(a) * (PAD_R + 5.0))


func _floor_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://art/materials/peaks_floor.gdshader")
	m.set_shader_parameter("noise_tex", preload("res://art/materials/ground_noise.tres"))
	# Kierunek wiatru dla wszystkich shaderów naraz (zaspy, czapa chmur, zamieć).
	ShaderGlobals.set_wind_dir(wind)
	var pv: Array[Vector4] = []
	for pl in pools:
		pv.append(pl)
	while pv.size() < 16:
		pv.append(Vector4.ZERO)
	m.set_shader_parameter("pools", pv.slice(0, 16))
	m.set_shader_parameter("pool_count", mini(pools.size(), 16))
	m.set_shader_parameter("hollow", Vector4(hollow.x, hollow.y, hollow.z, 1.0 if hollow.z > 0.0 else 0.0))
	return m
