class_name PeaksDetails
extends Node3D
## Roślinność, kamienie i lód Mroźnych Szczytów (wersja testowa), wszystko z generatora (FrostGen, PeaksProps):
##   dolina i niższe zbocza: zagajniki spiralnych sosen Frostspire, szronowa trawa tam, gdzie mało śniegu, osty,
##   zagajnik szklanych drzew Chimeglass (i kilka przy szlaku), Heater Bloomy w miejscach z PeaksTerrain.heaters,
##   zbocza: głazy ze śniegiem i porostem, piarg pod ścianami, sople pod krawędziami półek,
##   kocioł na szczycie: pióra szronu pod wiatr, lodowiec: seraki, źródła: kępki mchu.
## Rysowane przez MultiMesh w kawałkach mapy; pnie, duże głazy i seraki mają kolizję.

@export var terrain_path: NodePath
@export var chunk_size := 48.0

## Rozsiew w kępach: [rodzaj, kępy, sztuk w kępie (min, max), promień kępy, skala (min, max), gdzie]
const SCATTER := [
	["frost_grass", 900, Vector2i(2, 4), 2.5, Vector2(0.7, 1.3), "bare"],
	["frost_thistle", 240, Vector2i(1, 2), 2.0, Vector2(0.8, 1.25), "low"],
	["moss_tuft", 160, Vector2i(2, 4), 3.0, Vector2(0.7, 1.3), "springs"],
	["scree", 700, Vector2i(1, 2), 1.5, Vector2(0.7, 1.4), "scree"],
	["snow_rock_a", 260, Vector2i(1, 2), 4.0, Vector2(0.5, 1.8), "rock"],
	["snow_rock_b", 80, Vector2i(1, 1), 0.0, Vector2(1.4, 3.2), "rock"],
]
## Drzewa: [rodzaj, liczba, skala (min, max), promień pnia]
const TREES := [
	["frostspire_a", 70, Vector2(0.85, 1.2), 0.3],
	["frostspire_b", 55, Vector2(0.85, 1.2), 0.38],
	["frostspire_c", 35, Vector2(0.9, 1.15), 0.48],
]
const CHIMEGLASS := 18
const ICICLES := 360
const RIME := 170
const SERACS := 46
## Odległość, od której kawałek znika (m); powietrze jest przejrzyste, więc dalej niż na bagnie.
const VIEW := {"frost_grass": 50.0, "frost_thistle": 60.0, "moss_tuft": 55.0, "scree": 70.0, "snow_rock_a": 170.0,
	"snow_rock_b": 230.0, "frostspire_a": 220.0, "frostspire_b": 240.0, "frostspire_c": 260.0, "chimeglass_a": 200.0,
	"chimeglass_b": 220.0, "heater_bloom": 140.0, "icicles": 110.0, "rime": 90.0, "serac": 240.0}
const NO_SHADOW := ["frost_grass", "frost_thistle", "moss_tuft", "scree", "icicles", "rime"]

var placed: Dictionary = {}
## Pnie i bryły z kolizją: Vector4(x, y, z, promień).
var trunks: Array[Vector4] = []

var _terrain: PeaksTerrain
var _chunks: Dictionary = {}


func _ready() -> void:
	_terrain = get_node(terrain_path) as PeaksTerrain
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(_terrain.level_seed, "peaks_details")
	_scatter_trees(rng)
	_scatter_chimeglass(rng)
	_scatter_heaters(rng)
	_scatter(rng)
	_scatter_icicles(rng)
	_scatter_rime(rng)
	_scatter_seracs(rng)
	_build()


func _add(kind: String, t: Transform3D) -> void:
	if not _chunks.has(kind):
		_chunks[kind] = {}
	var key := Vector2i(floori(t.origin.x / chunk_size), floori(t.origin.z / chunk_size))
	var by_chunk: Dictionary = _chunks[kind]
	if not by_chunk.has(key):
		by_chunk[key] = []
	(by_chunk[key] as Array).append(t)
	placed[kind] = int(placed.get(kind, 0)) + 1


## Bryła z kolizją o promieniu r nie wchodzi na szlak, rampę do kotła ani lądowisko.
func _clear(x: float, z: float, r: float) -> bool:
	var t := _terrain
	return t.line_distance("trail", x, z) > r + 2.0 and t.line_distance("ramp", x, z) > r + 2.0 and not t.near_pad(x, z, r + 2.0) \
		and not t.in_hollow(x, z, r + 3.0)


## Miejsce wolne od rzeczy, na których nic nie rośnie (lądowisko, szlak, strumień, robot, baseny, kocioł).
func _free(x: float, z: float, trail := 3.0, stream := 2.5) -> bool:
	var t := _terrain
	if absf(x) > t.half_size - 4.0 or absf(z) > t.half_size - 4.0:
		return false
	if t.near_pad(x, z, 3.0) or t.in_robot(x, z, 2.0) or t.in_springs(x, z, 0.8) or t.in_arena(x, z, 2.0) or t.in_hollow(x, z, 3.0):
		return false
	if t.line_distance("trail", x, z) < trail or t.line_distance("stream", x, z) < stream:
		return false
	return t.ice3 == null or not t.ice3.blocks(x, z, 1.0)  # etap 3: nic nad tunelami i przyszłymi szczelinami


func _ground(x: float, z: float) -> Vector3:
	return _terrain.global_transform * Vector3(x, _terrain.mesh_height_at(x, z) - 0.05, z)


func _scatter(rng: RandomNumberGenerator) -> void:
	var t := _terrain
	for row: Array in SCATTER:
		var kind: String = row[0]
		var per: Vector2i = row[2]
		var spread: float = row[3]
		var sr: Vector2 = row[4]
		var where: String = row[5]
		for c in int(row[1]):
			var center: Vector2
			if where == "springs":
				var a0 := rng.randf() * TAU
				center = t.springs_center + Vector2.from_angle(a0) * rng.randf_range(0.0, 28.0)
			else:
				center = Vector2(rng.randf_range(-t.half_size, t.half_size), rng.randf_range(-t.half_size, t.half_size))
			for i in rng.randi_range(per.x, per.y):
				var a := rng.randf() * TAU
				var p := center + Vector2.from_angle(a) * spread * sqrt(rng.randf())
				if not _free(p.x, p.y, 2.6 if where != "rock" else 4.0):
					continue
				var slope := t.slope_at(p.x, p.y)
				var rel := t.mesh_height_at(p.x, p.y) - t.pad_z
				var snow := t.snow_at(p.x, p.y)
				var ok := false
				match where:
					"bare":
						ok = snow < 0.45 and slope < 0.3 and rel < 55.0 and t.ice_at(p.x, p.y) < 0.2
					"low":
						ok = slope < 0.3 and rel < 70.0 and t.ice_at(p.x, p.y) < 0.2
					"springs":
						ok = slope < 0.35 and p.distance_to(t.springs_center) < 32.0
					"scree":
						ok = slope > 0.12 and slope < 0.4 and rel > 8.0
					"rock":
						ok = slope < 0.5 and t.line_distance("glacier", p.x, p.y) > 14.0
				if not ok:
					continue
				var s := rng.randf_range(sr.x, sr.y)
				var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s)
				var at := _ground(p.x, p.y)
				if kind.begins_with("snow_rock"):
					at.y -= 0.25 * s
					if kind == "snow_rock_b" or s > 1.3:
						if not _clear(p.x, p.y, 1.2 * s):
							continue
						_collide(at, 1.2 * s, 2.0 * s)
				_add(kind, Transform3D(basis, at))


func _scatter_trees(rng: RandomNumberGenerator) -> void:
	var t := _terrain
	var groves := FastNoiseLite.new()
	groves.seed = rng.randi()
	groves.frequency = 0.018
	for row: Array in TREES:
		var kind: String = row[0]
		var made := 0
		for attempt in int(row[1]) * 40:
			if made >= int(row[1]):
				break
			var p := Vector2(rng.randf_range(-t.half_size, t.half_size), rng.randf_range(-t.half_size, t.half_size))
			if groves.get_noise_2d(p.x, p.y) < 0.05 or not _free(p.x, p.y, 5.0, 4.0):
				continue
			if t.slope_at(p.x, p.y) > 0.22 or t.mesh_height_at(p.x, p.y) - t.pad_z > 48.0:
				continue
			if t.line_distance("glacier", p.x, p.y) < t.glacier_half + 8.0 or p.distance_to(t.grove) < 30.0:
				continue
			var s := rng.randf_range((row[2] as Vector2).x, (row[2] as Vector2).y)
			if not _clear(p.x, p.y, float(row[3]) * s):
				continue
			var at := _ground(p.x, p.y)
			_add(kind, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), at))
			_collide(at, float(row[3]) * s, FrostGen.TREE_HEIGHT[kind] * s * 0.6)
			made += 1


func _scatter_chimeglass(rng: RandomNumberGenerator) -> void:
	var t := _terrain
	var made := 0
	for attempt in 600:
		if made >= CHIMEGLASS:
			break
		var p: Vector2
		if made < 14:
			p = t.grove + Vector2.from_angle(rng.randf() * TAU) * 26.0 * sqrt(rng.randf())
		else:
			var k := rng.randi_range(10, t.trail.size() - 10)
			p = t.trail[k] + Vector2(rng.randf_range(-12, 12), rng.randf_range(-12, 12))
		if not _free(p.x, p.y, 4.0, 3.0) or t.slope_at(p.x, p.y) > 0.3:
			continue
		var kind := "chimeglass_b" if rng.randf() < 0.45 else "chimeglass_a"
		var s := rng.randf_range(0.85, 1.2)
		if not _clear(p.x, p.y, 0.3 * s):
			continue
		var at := _ground(p.x, p.y)
		_add(kind, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), at))
		_collide(at, 0.3 * s, FrostGen.TREE_HEIGHT[kind] * s * 0.6)
		made += 1


func _scatter_heaters(rng: RandomNumberGenerator) -> void:
	for h in _terrain.heaters:
		var at := _ground(h.x, h.y)
		_add("heater_bloom", Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * h.z), at))


## Sople: pod krawędzią półki (w górę zbocza od stromego miejsca do pierwszego płaskiego), zwisają nad ścianą.
func _scatter_icicles(rng: RandomNumberGenerator) -> void:
	var t := _terrain
	var made := 0
	for attempt in ICICLES * 30:
		if made >= ICICLES:
			break
		var p := Vector2(rng.randf_range(-t.half_size, t.half_size), rng.randf_range(-t.half_size, t.half_size))
		if t.slope_at(p.x, p.y) < 0.5 or t.mesh_height_at(p.x, p.y) - t.pad_z < 8.0:
			continue
		var e := 1.0
		var g := Vector2(t.mesh_height_at(p.x - e, p.y) - t.mesh_height_at(p.x + e, p.y),
			t.mesh_height_at(p.x, p.y - e) - t.mesh_height_at(p.x, p.y + e))
		if g.length() < 0.01:
			continue
		g = g.normalized()  # w dół zbocza
		var q := p
		var ok := false
		for k in 14:
			q -= g * 0.5
			if t.slope_at(q.x, q.y) < 0.28:
				ok = true
				break
		if not ok or not _free(q.x, q.y, 3.0, 2.0):
			continue
		var lip := q + g * 0.3
		var at := _terrain.global_transform * Vector3(lip.x, t.mesh_height_at(q.x, q.y) - 0.08, lip.y)
		var yaw := atan2(g.x, g.y)
		var s := rng.randf_range(0.6, 1.3)
		_add("icicles", Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), at))
		made += 1


## Pióra szronu na krawędzi kotła, rosną pod wiatr (lokalne +X obrócone przeciw wiatrowi).
func _scatter_rime(rng: RandomNumberGenerator) -> void:
	var t := _terrain
	var yaw := atan2(t.wind.y, -t.wind.x)  # +X modelu -> przeciw wiatrowi
	for k in RIME:
		var p := t.summit + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(PeaksTerrain.ARENA_R * 0.85, PeaksTerrain.ARENA_R * 1.7)
		var at := _ground(p.x, p.y) + Vector3(0, rng.randf_range(0.0, 0.5), 0)
		var s := rng.randf_range(0.7, 1.4)
		_add("rime", Transform3D(Basis(Vector3.UP, yaw + rng.randf_range(-0.3, 0.3)).scaled(Vector3.ONE * s), at))
	for k in 34:
		var p := t.summit + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(PeaksTerrain.ARENA_R * 0.95, PeaksTerrain.ARENA_R * 1.5)
		var s := rng.randf_range(0.8, 2.2)
		if not _clear(p.x, p.y, 1.2 * s):
			continue
		var at := _ground(p.x, p.y) - Vector3(0, 0.25 * s, 0)
		_add("snow_rock_b" if s > 1.6 else "snow_rock_a", Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), at))
		if s > 1.3:
			_collide(at, 1.2 * s, 2.0 * s)


func _scatter_seracs(rng: RandomNumberGenerator) -> void:
	var t := _terrain
	var made := 0
	for attempt in SERACS * 20:
		if made >= SERACS:
			break
		var c := t.glacier[rng.randi_range(3, t.glacier.size() - 3)] + Vector2(rng.randf_range(-17, 17), rng.randf_range(-17, 17))
		if t.line_distance("glacier", c.x, c.y) > 16.0 or t.in_arena(c.x, c.y, 4.0):
			continue
		var s := rng.randf_range(0.8, 1.4)
		if not _clear(c.x, c.y, 2.6 * s) or (t.ice3 and t.ice3.blocks(c.x, c.y, 2.5)):
			continue
		var at := _ground(c.x, c.y) - Vector3(0, 0.3, 0)
		var basis := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25))
		_add("serac", Transform3D(basis.scaled(Vector3.ONE * s), at))
		_collide(at, 2.6 * s, 6.0 * s)
		made += 1


func _collide(at: Vector3, radius: float, height: float) -> void:
	trunks.append(Vector4(at.x, at.y, at.z, radius))
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = height
	var collision := CollisionShape3D.new()
	collision.shape = cyl
	collision.position = Vector3(0, height * 0.5 - 0.5, 0)
	body.position = at
	body.add_child(collision)
	add_child(body)


func _build() -> void:
	for kind: String in _chunks:
		var by_chunk: Dictionary = _chunks[kind]
		for key: Vector2i in by_chunk:
			var groups := {}
			var base := Seeds.derive(1, kind, key.x * 7919 + key.y * 104729)
			var list: Array = by_chunk[key]
			for i in list.size():
				var v := (base + (i % 2) * 3) % FrostGen.VARIANTS
				if not groups.has(v):
					groups[v] = []
				(groups[v] as Array).append(list[i])
			for v: int in groups:
				var part: Array = groups[v]
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = PeaksProps.mesh(kind, v)
				mm.instance_count = part.size()
				for i in part.size():
					mm.set_instance_transform(i, part[i])
				var mmi := MultiMeshInstance3D.new()
				mmi.name = "%s_%d_%d_v%d" % [kind, key.x, key.y, v]
				mmi.multimesh = mm
				mmi.visibility_range_end = float(VIEW.get(kind, 70.0))
				mmi.visibility_range_end_margin = 10.0
				mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
				if kind in NO_SHADOW:
					mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(mmi)
