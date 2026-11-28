class_name MarshTerrain
extends Node3D
## Teren Bagien Mgieł (wersja testowa), losowany przy każdej wyprawie (wg szkicu docs/Bagna_Mgiel_szkic.md):
##   - woda na stałym poziomie (Y = 0), a teren decyduje, co gdzie jest: kępy (sucho), płycizny, głębia,
##   - kręty kanał głębokiej wody przez całą mapę, od niego odnogi kończące się głębokimi stawami,
##   - lądowisko na suchej kępie, Kościany Kurhan (wydłużone wzgórze ok. 12 m) i arena (błotne jezioro),
##   - ślady wleczenia w błocie prowadzą do areny (droga do bossa bez znacznika),
##   - brzeg mapy: suchy wał ginący we mgle.
## Kolizja: HeightMapShape3D. W głębi kolizja leży na WADE_FLOOR (-1,15 m): farmer brodzi po pierś, nie tonie
## (widoczne dno zostaje głębokie). Woda: jedna płaszczyzna z shaderem, który czyta głębokość z tekstury wysokości.

@export var half_size := 200.0
## Oczko siatki w metrach; siatka ma zawsze 257 x 257 punktów (2^n + 1, dobre dla Jolt).
@export var cell := 2.0
## 0 = losowe ziarno przy każdej wyprawie.
@export var terrain_seed := 0

const SAMPLES := 257
const WATER_Y := 0.0
## Najniżej, gdzie da się stanąć (głębia: woda po pierś).
const WADE_FLOOR := -1.15
const PAD_Y := 0.45
const BUCKET := 24.0
const MAIN_HALF := 4.2
const MAIN_DEPTH := -2.8

## Lądowisko (start i ewakuacja).
var pad_center := Vector2.ZERO
var pad_radius := 9.0
## Kanały: {"points": PackedVector2Array, "half": float, "depth": float}; pierwszy to główny.
var channels: Array[Dictionary] = []
## Głębokie stawy: Vector4(x, z, promień, dno).
var pools: Array[Vector4] = []
## Kościany Kurhan: Vector4(x, z, promień, wysokość); kręgosłup olbrzyma: [początek (czaszka), koniec (ogon)].
var barrow := Vector4.ZERO
var spine_dir := Vector2.RIGHT
var spine: Array[Vector2] = []
## Arena Bogmawa: Vector4(x, z, promień, dno misy).
var arena := Vector4.ZERO
## Ślady wleczenia (łamane z 3 punktów) od areny w stronę lądowiska.
var grooves: Array[PackedVector2Array] = []
## Olbrzymy Mire Titan: {"pos": Vector2, "variant": int, "yaw": float, "r0": float}. Korzenie (MarshTitans) zgłaszają
## się przez add_root(), żeby rośliny, drzewa i znajdźki je omijały.
var titans: Array[Dictionary] = []
## Łęgi pijawek: Vector3(x, z, promień) w płyciźnie (wokół nich MarshDetails sadzi trzciny i lilie).
var leech_beds: Array[Vector3] = []
const LEECH_BEDS := 16
var rng := RandomNumberGenerator.new()
## Ziarno poziomu dla podsystemów (Seeds.derive(level_seed, "nazwa")): terrain_seed albo ziarno wyprawy.
var level_seed := 1
var water_material: ShaderMaterial

var _base := FastNoiseLite.new()
var _tuss := FastNoiseLite.new()
var _hill := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
## Odcinki kanałów w kubełkach siatki (szybkie liczenie odległości).
var _seg_a := PackedVector2Array()
var _seg_b := PackedVector2Array()
var _seg_half := PackedFloat32Array()
var _seg_depth := PackedFloat32Array()
var _buckets: Dictionary = {}
## Wysokości węzłów siatki (po zbudowaniu): dokładna wysokość widocznej ziemi.
var _grid := PackedFloat32Array()
var _roots: Array = []          # [a: Vector3, b: Vector3, r: float] - odcinki korzeni
var _root_buckets: Dictionary = {}

## Warianty modeli olbrzymów (art/models/marsh/titan_*.glb): promień pnia r0 z tools/blender/marsh_titan_models.py.
const TITAN_R0 := [8.5, 9.0, 8.0]
## Wał korzeni i błota wokół pnia (promień = r0 * TITAN_MOUND).
const TITAN_MOUND := 3.0
## Najmniej olbrzymów na mapie (losowane 4-5).
const TITANS_MIN := 4


func _ready() -> void:
	_layout()
	_grid = _heights()
	_layout_leech_beds()
	var instance := MeshInstance3D.new()
	instance.name = "Mesh"
	instance.mesh = _build_mesh(_grid)
	instance.material_override = _floor_material()
	instance.set_meta("no_outline", true)
	add_child(instance)
	_build_collision(_grid)
	_build_bounds()
	_build_water()
	_build_mud()


# --- Układ (losowanie) ------------------------------------------------------

func _layout() -> void:
	level_seed = terrain_seed if terrain_seed != 0 else Seeds.level()
	rng.seed = Seeds.derive(level_seed, "terrain")
	var s := rng.randi()
	_base.seed = s
	_base.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_base.frequency = 0.02
	_base.fractal_octaves = 4
	_tuss.seed = s + 1
	_tuss.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_tuss.frequency = 0.11
	_tuss.fractal_type = FastNoiseLite.FRACTAL_NONE
	_hill.seed = s + 2
	_hill.frequency = 0.05
	_detail.seed = s + 3
	_detail.frequency = 0.2
	pad_center = Vector2(rng.randf_range(-40.0, 40.0), rng.randf_range(-40.0, 40.0))
	channels.clear()
	pools.clear()
	_layout_main_channel()
	_layout_landmarks()
	_layout_branches()
	_layout_grooves()
	_build_buckets()
	_layout_titans()


## Główny kanał: krzywa przez całą mapę pod losowym kątem, 30-55 m obok lądowiska.
func _layout_main_channel() -> void:
	var angle := rng.randf_range(0.0, PI)
	var along := Vector2.from_angle(angle)
	var across := Vector2(-along.y, along.x)
	var offset := (30.0 + rng.randf() * 25.0) * (1.0 if rng.randf() < 0.5 else -1.0)
	var control: Array[Vector2] = []
	for i in 7:
		var u := lerpf(-half_size - 30.0, half_size + 30.0, i / 6.0)
		var w := offset + rng.randf_range(-35.0, 35.0)
		control.append(pad_center + along * u + across * w)
	var pts := _spline(control, 10)
	for i in pts.size():  # z dala od lądowiska
		var d := pts[i].distance_to(pad_center)
		if d < pad_radius + 24.0:
			pts[i] = pad_center + (pts[i] - pad_center).normalized() * (pad_radius + 24.0)
	channels.append({"points": pts, "half": MAIN_HALF, "depth": MAIN_DEPTH})


## Kurhan i arena: daleko od lądowiska, od kanału i od siebie, w różnych kierunkach.
func _layout_landmarks() -> void:
	var main: PackedVector2Array = channels[0]["points"]
	var barrow_angle := 0.0
	barrow = Vector4.ZERO
	for attempt in 400:
		var a := rng.randf_range(-PI, PI)
		var p := pad_center + Vector2.from_angle(a) * rng.randf_range(130.0, 175.0)
		if absf(p.x) > half_size - 45.0 or absf(p.y) > half_size - 45.0:
			continue
		if _poly_dist(p, main) < 30.0 * 1.3 + 8.0:
			continue
		barrow = Vector4(p.x, p.y, 30.0, 12.0)
		barrow_angle = a
		break
	if barrow == Vector4.ZERO:
		var p := -pad_center.normalized() * 120.0 if pad_center.length() > 1.0 else Vector2(120, 120)
		barrow = Vector4(p.x, p.y, 30.0, 12.0)
	spine_dir = Vector2.from_angle(rng.randf_range(-PI, PI))
	var c := Vector2(barrow.x, barrow.y)
	spine = [c - spine_dir * 13.0, c + spine_dir * 11.0]
	arena = Vector4.ZERO
	for attempt in 400:
		var a := rng.randf_range(-PI, PI)
		if absf(angle_difference(a, barrow_angle)) < deg_to_rad(100.0):
			continue
		var p := pad_center + Vector2.from_angle(a) * rng.randf_range(110.0, 150.0)
		if absf(p.x) > half_size - 40.0 or absf(p.y) > half_size - 40.0:
			continue
		if _poly_dist(p, main) < 16.0 + 14.0 or p.distance_to(c) < barrow.z + 16.0 + 40.0:
			continue
		arena = Vector4(p.x, p.y, 16.0, -1.4)
		break
	if arena == Vector4.ZERO:
		var p := pad_center - (c - pad_center).normalized() * 120.0
		arena = Vector4(clampf(p.x, -half_size + 40, half_size - 40), clampf(p.y, -half_size + 40, half_size - 40), 16.0, -1.4)


## Odnogi kanału kończące się stawami, plus dwa stawy bez kanału.
func _layout_branches() -> void:
	var main: PackedVector2Array = channels[0]["points"]
	var made := 0
	for attempt in 300:
		if made >= 5:
			break
		var i := rng.randi_range(int(main.size() * 0.1), int(main.size() * 0.9))
		var start := main[i]
		var tangent := (main[mini(i + 1, main.size() - 1)] - main[maxi(i - 1, 0)]).normalized()
		var dir := Vector2(-tangent.y, tangent.x) * (1.0 if rng.randf() < 0.5 else -1.0)
		dir = dir.rotated(rng.randf_range(-0.5, 0.5))
		var length := rng.randf_range(50.0, 110.0)
		var pr := rng.randf_range(9.0, 16.0)
		var control: Array[Vector2] = [start]
		for k in range(1, 4):
			var q: Vector2 = start + dir * length * k / 3.0
			if k < 3:
				q += Vector2(-dir.y, dir.x) * rng.randf_range(-14.0, 14.0)
			control.append(q)
		var end: Vector2 = control[-1]
		if not _pool_ok(end, pr):
			continue
		var pts := _spline(control, 8)
		if _path_blocked(pts):
			continue
		channels.append({"points": pts, "half": rng.randf_range(2.4, 3.0), "depth": rng.randf_range(-2.4, -1.8)})
		pools.append(Vector4(end.x, end.y, pr, rng.randf_range(-3.2, -2.4)))
		made += 1
	var extra := 0
	for attempt in 200:
		if extra >= 2:
			break
		var p := Vector2(rng.randf_range(-half_size + 30, half_size - 30), rng.randf_range(-half_size + 30, half_size - 30))
		var pr := rng.randf_range(9.0, 13.0)
		if _pool_ok(p, pr) and _poly_dist(p, main) > pr + 20.0:
			pools.append(Vector4(p.x, p.y, pr, rng.randf_range(-3.0, -2.4)))
			extra += 1


func _pool_ok(p: Vector2, r: float) -> bool:
	if absf(p.x) > half_size - 25.0 or absf(p.y) > half_size - 25.0:
		return false
	if p.distance_to(pad_center) < pad_radius + r + 25.0:
		return false
	if p.distance_to(Vector2(barrow.x, barrow.y)) < barrow.z * 1.3 + r:
		return false
	if p.distance_to(Vector2(arena.x, arena.y)) < arena.z + r + 22.0:
		return false
	for other in pools:
		if p.distance_to(Vector2(other.x, other.y)) < other.z + r + 15.0:
			return false
	return true


## Odnoga nie przecina lądowiska, kurhanu ani areny.
func _path_blocked(pts: PackedVector2Array) -> bool:
	for p in pts:
		if p.distance_to(pad_center) < pad_radius + 16.0:
			return true
		if p.distance_to(Vector2(barrow.x, barrow.y)) < barrow.z * 1.2:
			return true
		if p.distance_to(Vector2(arena.x, arena.y)) < arena.z + 10.0:
			return true
	return false


## Ślady wleczenia: trzy bruzdy od brzegu areny w stronę lądowiska.
func _layout_grooves() -> void:
	grooves.clear()
	var c := Vector2(arena.x, arena.y)
	var dir := (pad_center - c).normalized()
	var perp := Vector2(-dir.y, dir.x)
	for k in 3:
		var lateral := perp * (k - 1) * 1.7
		var d2 := dir.rotated(rng.randf_range(-0.08, 0.08))
		var start := c + dir * (arena.z + 3.0) + lateral
		var line := PackedVector2Array([start, start + d2 * 10.0 + perp * rng.randf_range(-0.8, 0.8), start + d2 * 25.0])
		grooves.append(line)


## Olbrzymy Mire Titan (poprawka autora 2026-11-25): 4-5 drzew, co najmniej 70 m od siebie, z dala od lądowiska,
## kurhanu, areny, kanałów i stawów (wał korzeni wokół pnia nie może zasypać kanału), ale najwyżej 85 m od kanału,
## żeby każdy miał korzeń-most. Co najmniej TITANS_MIN: gdy losowe próby zastawią mapę (ok. 1 na 100 map, np. trzy
## drzewa tak, że czwarte mieści się tylko w paru miejscach), wolne miejsca szuka się po siatce, a w ostateczności
## rozstawia od nowa. Mapy, które mieściły się od razu, wyglądają jak dotąd (te same losowania z `rng`).
func _layout_titans() -> void:
	titans.clear()
	var want := rng.randi_range(TITANS_MIN, 5)
	_scatter_titans(rng, want, 600)
	if titans.size() >= TITANS_MIN:
		return
	var extra := RandomNumberGenerator.new()
	extra.seed = Seeds.derive(level_seed, "titans_fill")
	var best: Array[Dictionary] = titans.duplicate()
	for retry in 6:
		_fill_titans(extra, TITANS_MIN)
		if titans.size() > best.size():
			best = titans.duplicate()
		if best.size() >= TITANS_MIN:
			break
		titans.clear()
		_scatter_titans(extra, want, 600)
	titans = best


## Losowe próby rozstawienia (do `want` drzew).
func _scatter_titans(r: RandomNumberGenerator, want: int, attempts: int) -> void:
	for attempt in attempts:
		if titans.size() >= want:
			break
		var variant := r.randi_range(0, TITAN_R0.size() - 1)
		var r0: float = TITAN_R0[variant]
		var p := Vector2(r.randf_range(-half_size + 50.0, half_size - 50.0), r.randf_range(-half_size + 50.0, half_size - 50.0))
		if _titan_spot_ok(p, r0):
			titans.append({"pos": p, "variant": variant, "yaw": r.randf_range(0.0, TAU), "r0": r0})


## Dosiewanie: wszystkie wolne miejsca na siatce co 6 m, jedno losowo, aż do `want` drzew albo do braku miejsc.
func _fill_titans(r: RandomNumberGenerator, want: int) -> void:
	var r0: float = TITAN_R0.max()  # najgrubszy wariant: zmieści się każdy
	while titans.size() < want:
		var free: Array[Vector2] = []
		var x := -half_size + 50.0
		while x <= half_size - 50.0:
			var z := -half_size + 50.0
			while z <= half_size - 50.0:
				if _titan_spot_ok(Vector2(x, z), r0):
					free.append(Vector2(x, z))
				z += 6.0
			x += 6.0
		if free.is_empty():
			return
		var variant := r.randi_range(0, TITAN_R0.size() - 1)
		titans.append({"pos": free[r.randi() % free.size()], "variant": variant, "yaw": r.randf_range(0.0, TAU), "r0": TITAN_R0[variant]})


## Czy olbrzym o promieniu pnia r0 zmieści się w p (warunki z _layout_titans).
func _titan_spot_ok(p: Vector2, r0: float) -> bool:
	var mound := r0 * TITAN_MOUND
	if p.distance_to(pad_center) < pad_radius + mound + 22.0:
		return false
	if p.distance_to(Vector2(barrow.x, barrow.y)) < barrow.z * 1.3 + mound + 10.0:
		return false
	if p.distance_to(Vector2(arena.x, arena.y)) < arena.z + mound + 20.0:
		return false
	for t in titans:
		if p.distance_to(t["pos"]) < 70.0:
			return false
	var nearest_channel := INF
	for ch in channels:
		var dc := _poly_dist(p, ch["points"])
		nearest_channel = minf(nearest_channel, dc)
		if dc < mound + float(ch["half"]) * 1.5 + 3.0:
			return false
	if nearest_channel > 85.0:  # każdy olbrzym przerzuca przez kanał co najmniej jeden korzeń-most
		return false
	for pool in pools:
		if p.distance_to(Vector2(pool.x, pool.y)) < mound + pool.z * 1.15 + 3.0:
			return false
	return true


## Łęgi pijawek: płycizna (-0,5..-0,12 m) z dala od lądowiska, areny i pni olbrzymów, co najmniej 25 m od siebie.
func _layout_leech_beds() -> void:
	leech_beds.clear()
	for attempt in 800:
		if leech_beds.size() >= LEECH_BEDS:
			break
		var x := rng.randf_range(-half_size + 20.0, half_size - 20.0)
		var z := rng.randf_range(-half_size + 20.0, half_size - 20.0)
		var h := mesh_height_at(x, z)
		if h < -0.5 or h > -0.12:
			continue
		if near_pad(x, z, 25.0) or in_arena(x, z, 10.0) or in_titan(x, z, 4.0) or in_barrow(x, z, 4.0):
			continue
		var r := rng.randf_range(4.0, 6.5)
		var shallow := 0
		for k in 8:  # łęg musi być płycizną także dookoła
			var a := TAU * k / 8.0
			var hk := mesh_height_at(x + cos(a) * r, z + sin(a) * r)
			if hk < 0.0 and hk > -0.8:
				shallow += 1
		if shallow < 6:
			continue
		var ok := true
		for bed in leech_beds:
			if Vector2(x - bed.x, z - bed.y).length() < 25.0:
				ok = false
				break
		if ok:
			leech_beds.append(Vector3(x, z, r))


## Najbliższy łęg pijawek, w którego zasięgu (promień + `margin`) jest punkt; -1, jeśli żaden.
func leech_bed_at(x: float, z: float, margin := 0.0) -> int:
	for i in leech_beds.size():
		var b := leech_beds[i]
		if Vector2(x - b.x, z - b.y).length() < b.z + margin:
			return i
	return -1


## Czy punkt leży w pniu olbrzyma (albo bliżej niż `margin` od jego podstawy).
func in_titan(x: float, z: float, margin := 0.0) -> bool:
	for t in titans:
		if Vector2(x, z).distance_to(t["pos"]) < float(t["r0"]) * 2.2 + margin:
			return true
	return false


## Korzeń olbrzyma jako łańcuch odcinków (od MarshTitans), do omijania przez rośliny i znajdźki.
func add_root(pts: PackedVector3Array, radii: PackedFloat32Array) -> void:
	for i in pts.size() - 1:
		var idx := _roots.size()
		var r := maxf(radii[i], radii[i + 1])
		_roots.append([pts[i], pts[i + 1], r])
		var lo := Vector2i(floori((minf(pts[i].x, pts[i + 1].x) - r) / BUCKET), floori((minf(pts[i].z, pts[i + 1].z) - r) / BUCKET))
		var hi := Vector2i(floori((maxf(pts[i].x, pts[i + 1].x) + r) / BUCKET), floori((maxf(pts[i].z, pts[i + 1].z) + r) / BUCKET))
		for bx in range(lo.x, hi.x + 1):
			for bz in range(lo.y, hi.y + 1):
				var key := Vector2i(bx, bz)
				var list: PackedInt32Array = _root_buckets.get(key, PackedInt32Array())
				list.append(idx)
				_root_buckets[key] = list


## Czy w rzucie z góry punkt leży pod korzeniem (albo bliżej niż `margin` od jego boku).
func near_root(x: float, z: float, margin := 0.0) -> bool:
	var key := Vector2i(floori(x / BUCKET), floori(z / BUCKET))
	if not _root_buckets.has(key):
		return false
	var p := Vector2(x, z)
	for i: int in _root_buckets[key]:
		var seg: Array = _roots[i]
		var a: Vector3 = seg[0]
		var b: Vector3 = seg[1]
		if _seg_dist(p, Vector2(a.x, a.z), Vector2(b.x, b.z)) < float(seg[2]) + margin:
			return true
	return false


## Ile odcinków korzeni zgłoszono (do testów).
func root_segment_count() -> int:
	return _roots.size()


static func _spline(control: Array[Vector2], per: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in control.size() - 1:
		var p0 := control[maxi(i - 1, 0)]
		var p1 := control[i]
		var p2 := control[i + 1]
		var p3 := control[mini(i + 2, control.size() - 1)]
		for k in per:
			var t := k / float(per)
			var t2 := t * t
			var t3 := t2 * t
			pts.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	pts.append(control[-1])
	return pts


static func _poly_dist(p: Vector2, pts: PackedVector2Array) -> float:
	var best := INF
	for i in pts.size() - 1:
		best = minf(best, _seg_dist(p, pts[i], pts[i + 1]))
	return best


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _build_buckets() -> void:
	_seg_a.clear()
	_seg_b.clear()
	_seg_half.clear()
	_seg_depth.clear()
	_buckets.clear()
	for ch in channels:
		var pts: PackedVector2Array = ch["points"]
		var half: float = ch["half"]
		for i in pts.size() - 1:
			var idx := _seg_a.size()
			_seg_a.append(pts[i])
			_seg_b.append(pts[i + 1])
			_seg_half.append(half)
			_seg_depth.append(ch["depth"])
			var reach := half * 1.5 + 1.0
			var lo := Vector2i(floori((minf(pts[i].x, pts[i + 1].x) - reach) / BUCKET), floori((minf(pts[i].y, pts[i + 1].y) - reach) / BUCKET))
			var hi := Vector2i(floori((maxf(pts[i].x, pts[i + 1].x) + reach) / BUCKET), floori((maxf(pts[i].y, pts[i + 1].y) + reach) / BUCKET))
			for bx in range(lo.x, hi.x + 1):
				for bz in range(lo.y, hi.y + 1):
					var key := Vector2i(bx, bz)
					var list: PackedInt32Array = _buckets.get(key, PackedInt32Array())
					list.append(idx)
					_buckets[key] = list


# --- Wysokość ----------------------------------------------------------------

## Wysokość widocznego terenu w punkcie (x, z) względem wody (Y = 0).
func height_at(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var t := _tuss.get_noise_2d(x, z)
	var h := -0.12 + 0.75 * _base.get_noise_2d(x, z)
	h += 0.45 * pow(maxf(0.0, t), 1.6)  # kępy
	# Kanały (kubełki) i stawy.
	var key := Vector2i(floori(x / BUCKET), floori(z / BUCKET))
	if _buckets.has(key):
		for i: int in _buckets[key]:
			var half := _seg_half[i]
			var d := _seg_dist(p, _seg_a[i], _seg_b[i])
			if d < half * 1.5:
				var depth := _seg_depth[i]
				h = minf(h, depth + (h - depth) * smoothstep(half * 0.35, half * 1.5, d))
	for pool in pools:
		var dp := p.distance_to(Vector2(pool.x, pool.y))
		if dp < pool.z * 1.15:
			h = minf(h, pool.w + (h - pool.w) * smoothstep(pool.z * 0.45, pool.z * 1.12, dp))
	# Lądowisko: sucha, płaska kępa.
	var pd := p.distance_to(pad_center)
	if pd < pad_radius + 12.0:
		h = lerpf(h, PAD_Y, 1.0 - smoothstep(pad_radius, pad_radius + 12.0, pd))
	# Kościany Kurhan: wydłużony wzdłuż kręgosłupa, nierówny.
	if barrow.z > 0.0:
		var r := p - Vector2(barrow.x, barrow.y)
		var along := r.dot(spine_dir) / 1.2
		var across := r.dot(Vector2(-spine_dir.y, spine_dir.x)) / 0.88
		var dk := Vector2(along, across).length()
		if dk < barrow.z * 1.05:
			var dome := barrow.w * pow(maxf(0.0, 1.0 - pow(dk / barrow.z, 2.0)), 1.35)
			dome += 1.1 * _hill.get_noise_2d(x, z) * minf(1.0, dome / 2.0)
			dome += 0.25 * _detail.get_noise_2d(x, z) * minf(1.0, dome)
			h = maxf(h, dome - 0.15)
	# Arena: podwyższony brzeg z błota i misa jeziora.
	if arena.z > 0.0:
		var da := p.distance_to(Vector2(arena.x, arena.y))
		if da < arena.z + 10.0:
			h = lerpf(h, 0.38 + 0.06 * t, 1.0 - smoothstep(arena.z + 2.5, arena.z + 10.0, da))
			if da < arena.z:
				h = minf(h, arena.w * pow(1.0 - pow(da / arena.z, 2.0), 0.6) - 0.02)
		if da < arena.z + 35.0:
			var g := 0.0
			for line in grooves:
				g = maxf(g, 1.0 - smoothstep(0.0, 1.3, _poly_dist(p, line)))
			if g > 0.0 and h > -0.3:
				h -= 0.15 * g
	# Olbrzymy: wał korzeni i błota wokół pnia.
	for ti in titans:
		var tp: Vector2 = ti["pos"]
		var mr: float = float(ti["r0"]) * TITAN_MOUND
		var dt := p.distance_to(tp)
		if dt < mr:
			h = maxf(h, 1.3 * (1.0 - pow(dt / mr, 2.0)) + 0.15 * t)
	# Brzeg mapy: suchy wał (dalej i tak stoją ściany).
	var edge := maxf(absf(x), absf(z))
	if edge > half_size - 20.0:
		h += pow(smoothstep(half_size - 20.0, half_size + 40.0, edge), 1.5) * 16.0
	return h


## Wysokość na trójkątach siatki (ten sam podział co w _build_mesh: a-b-c i b-d-c).
func mesh_height_at(x: float, z: float) -> float:
	var ext := _extent()
	var fx := clampf((x + ext) / cell, 0.0, SAMPLES - 1.001)
	var fz := clampf((z + ext) / cell, 0.0, SAMPLES - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var u := fx - ix
	var v := fz - iz
	var a := _grid[iz * SAMPLES + ix]
	var b := _grid[iz * SAMPLES + ix + 1]
	var c := _grid[(iz + 1) * SAMPLES + ix]
	var d := _grid[(iz + 1) * SAMPLES + ix + 1]
	if u + v <= 1.0:
		return a + (b - a) * u + (c - a) * v
	return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)


## Głębokość wody w punkcie (0 = sucho).
func water_depth(x: float, z: float) -> float:
	return maxf(0.0, WATER_Y - mesh_height_at(x, z))


## Wysokość, na której się stoi (w głębi: dno do brodzenia).
func walk_height(x: float, z: float) -> float:
	return maxf(mesh_height_at(x, z), WADE_FLOOR)


## Punkt na widocznej ziemi.
func surface_point(x: float, z: float) -> Vector3:
	var y := mesh_height_at(x, z) if not _grid.is_empty() else height_at(x, z)
	return global_transform * Vector3(x, y, z)


## Punkt, na którym się stoi (ziemia albo dno do brodzenia w głębi).
func floor_point(x: float, z: float) -> Vector3:
	return global_transform * Vector3(x, walk_height(x, z), z)


## Nachylenie (0 = płasko, 1 = pion).
func slope_at(x: float, z: float) -> float:
	var e := 1.0
	var dx := mesh_height_at(x + e, z) - mesh_height_at(x - e, z)
	var dz := mesh_height_at(x, z + e) - mesh_height_at(x, z - e)
	return 1.0 - Vector3(-dx, 2.0 * e, -dz).normalized().y


func pad_point() -> Vector3:
	return surface_point(pad_center.x, pad_center.y)


func near_pad(x: float, z: float, margin := 0.0) -> bool:
	return Vector2(x, z).distance_to(pad_center) < pad_radius + margin


func in_barrow(x: float, z: float, margin := 0.0) -> bool:
	if barrow.z <= 0.0:
		return false
	var r := Vector2(x, z) - Vector2(barrow.x, barrow.y)
	var along := r.dot(spine_dir) / 1.2
	var across := r.dot(Vector2(-spine_dir.y, spine_dir.x)) / 0.88
	return Vector2(along, across).length() < barrow.z + margin


func barrow_point() -> Vector3:
	return surface_point(barrow.x, barrow.y)


func in_arena(x: float, z: float, margin := 0.0) -> bool:
	return arena.z > 0.0 and Vector2(x - arena.x, z - arena.y).length() < arena.z + margin


func arena_point() -> Vector3:
	return global_transform * Vector3(arena.x, 0.035, arena.y)


## Losowe miejsce w obszarze gry o wysokości terenu w [h_min, h_max] (np. sucho: 0.08..4, płycizna: -0.6..0),
## z dala od lądowiska; nigdy na arenie. Zwraca punkt na widocznej ziemi (albo Vector3.INF, jeśli się nie udało).
func random_spot(r: RandomNumberGenerator, h_min: float, h_max: float, pad_clear := 14.0, allow_barrow := true) -> Vector3:
	for attempt in 60:
		var x := r.randf_range(-half_size + 12.0, half_size - 12.0)
		var z := r.randf_range(-half_size + 12.0, half_size - 12.0)
		if near_pad(x, z, pad_clear) or in_arena(x, z, 6.0) or in_titan(x, z, 2.0):
			continue
		if not allow_barrow and in_barrow(x, z, 4.0):
			continue
		var h := mesh_height_at(x, z)
		if h < h_min or h > h_max:
			continue
		return surface_point(x, z)
	return Vector3.INF


## Losowy suchy punkt (znajdźki, krzewy).
func random_point(r: RandomNumberGenerator, pad_clear := 14.0) -> Vector3:
	var p := random_spot(r, 0.08, 6.0, pad_clear, false)
	if p == Vector3.INF:
		var a := r.randf_range(0, TAU)
		return surface_point(pad_center.x + cos(a) * (pad_radius + 4.0), pad_center.y + sin(a) * (pad_radius + 4.0))
	return p


## Udział suchego lądu w obszarze gry (do testów i strojenia).
func dry_fraction(samples := 2000) -> float:
	var r := RandomNumberGenerator.new()
	r.seed = 99
	var dry := 0
	for i in samples:
		if mesh_height_at(r.randf_range(-half_size, half_size), r.randf_range(-half_size, half_size)) > 0.0:
			dry += 1
	return dry / float(samples)


# --- Siatka, kolizja, woda ----------------------------------------------------

func _extent() -> float:
	return (SAMPLES - 1) * cell * 0.5


func _heights() -> PackedFloat32Array:
	var heights := PackedFloat32Array()
	heights.resize(SAMPLES * SAMPLES)
	var ext := _extent()
	for iz in SAMPLES:
		var z := -ext + iz * cell
		for ix in SAMPLES:
			heights[iz * SAMPLES + ix] = height_at(-ext + ix * cell, z)
	return heights


func _build_mesh(heights: PackedFloat32Array) -> ArrayMesh:
	var ext := _extent()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	verts.resize(SAMPLES * SAMPLES)
	normals.resize(SAMPLES * SAMPLES)
	for iz in SAMPLES:
		for ix in SAMPLES:
			var i := iz * SAMPLES + ix
			var hl := heights[iz * SAMPLES + maxi(ix - 1, 0)]
			var hr := heights[iz * SAMPLES + mini(ix + 1, SAMPLES - 1)]
			var hu := heights[maxi(iz - 1, 0) * SAMPLES + ix]
			var hd := heights[mini(iz + 1, SAMPLES - 1) * SAMPLES + ix]
			verts[i] = Vector3(-ext + ix * cell, heights[i], -ext + iz * cell)
			normals[i] = Vector3(-(hr - hl) / (2.0 * cell), 1.0, -(hd - hu) / (2.0 * cell)).normalized()
	var indices := PackedInt32Array()
	indices.resize((SAMPLES - 1) * (SAMPLES - 1) * 6)
	var n := 0
	for iz in SAMPLES - 1:
		for ix in SAMPLES - 1:
			var a := iz * SAMPLES + ix
			var b := a + 1
			var c := a + SAMPLES
			var d := c + 1
			indices[n] = a
			indices[n + 1] = b
			indices[n + 2] = c
			indices[n + 3] = b
			indices[n + 4] = d
			indices[n + 5] = c
			n += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Mapa wysokości ma odstęp 1 j., więc kształt jest skalowany o `cell`, a wysokości dzielone przez `cell`.
## W głębi kolizja leży na WADE_FLOOR (dno do brodzenia).
func _build_collision(heights: PackedFloat32Array) -> void:
	var body := StaticBody3D.new()
	body.name = "Ground"
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group("terrain")
	add_child(body)
	var data := PackedFloat32Array()
	data.resize(heights.size())
	for i in heights.size():
		data[i] = maxf(heights[i], WADE_FLOOR) / cell
	var shape := HeightMapShape3D.new()
	shape.map_width = SAMPLES
	shape.map_depth = SAMPLES
	shape.map_data = data
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.scale = Vector3.ONE * cell
	body.add_child(collision)


func _build_bounds() -> void:
	var body := StaticBody3D.new()
	body.name = "Bounds"
	body.collision_layer = 1
	add_child(body)
	var wall := half_size + 8.0
	for side in [Vector3(0, 0, wall), Vector3(0, 0, -wall), Vector3(wall, 0, 0), Vector3(-wall, 0, 0)]:
		var shape := BoxShape3D.new()
		shape.size = Vector3(wall * 2.0, 200.0, 1.0) if side.x == 0.0 else Vector3(1.0, 200.0, wall * 2.0)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = side
		body.add_child(collision)


## Tekstura wysokości terenu (dla shadera wody: głębokość pod powierzchnią).
func height_texture() -> ImageTexture:
	var img := Image.create(SAMPLES, SAMPLES, false, Image.FORMAT_RF)
	for iz in SAMPLES:
		for ix in SAMPLES:
			img.set_pixel(ix, iz, Color(_grid[iz * SAMPLES + ix], 0, 0))
	return ImageTexture.create_from_image(img)


func _build_water() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * _extent() * 2.0
	water_material = ShaderMaterial.new()
	water_material.shader = preload("res://art/materials/marsh_water.gdshader")
	water_material.set_shader_parameter("height_tex", height_texture())
	water_material.set_shader_parameter("extent", _extent())
	water_material.set_shader_parameter("cell", cell)
	water_material.set_shader_parameter("samples", float(SAMPLES))
	water_material.set_shader_parameter("noise_tex", preload("res://art/materials/ground_noise.tres"))
	var water := MeshInstance3D.new()
	water.name = "Water"
	water.mesh = plane
	water.material_override = water_material
	water.position = Vector3(0, WATER_Y, 0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.set_meta("no_outline", true)
	add_child(water)


## Błotne jezioro areny (nad wodą, żeby ją zakryć).
func _build_mud() -> void:
	if arena.z <= 0.0:
		return
	var disc := CylinderMesh.new()
	disc.top_radius = arena.z + 0.8
	disc.bottom_radius = arena.z + 0.8
	disc.height = 0.04
	disc.radial_segments = 64
	var m := ShaderMaterial.new()
	m.shader = preload("res://art/materials/marsh_mud.gdshader")
	m.set_shader_parameter("noise_tex", preload("res://art/materials/ground_noise.tres"))
	m.set_shader_parameter("center", Vector2(arena.x, arena.y))
	var mud := MeshInstance3D.new()
	mud.name = "MudLake"
	mud.mesh = disc
	mud.material_override = m
	mud.position = Vector3(arena.x, 0.035, arena.y)
	mud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mud.set_meta("no_outline", true)
	add_child(mud)


func _floor_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://art/materials/marsh_floor.gdshader")
	m.set_shader_parameter("noise_tex", preload("res://art/materials/ground_noise.tres"))
	m.set_shader_parameter("barrow", barrow)
	m.set_shader_parameter("spine_dir", spine_dir)
	m.set_shader_parameter("arena", arena)
	var segs: Array[Vector4] = []
	for line in grooves:
		for i in line.size() - 1:
			segs.append(Vector4(line[i].x, line[i].y, line[i + 1].x, line[i + 1].y))
	var count := mini(segs.size(), 8)
	while segs.size() < 8:
		segs.append(Vector4.ZERO)
	m.set_shader_parameter("grooves", segs.slice(0, 8))
	m.set_shader_parameter("groove_count", count)
	return m
