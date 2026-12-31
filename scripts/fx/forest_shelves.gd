class_name ForestShelves
extends Node3D
## Shelfcapy: grzyby-półki na ścianach kanionu i dołów, ułożone w schody (co ok. 1,15 m w górę,
## na zmianę w lewo i w prawo), po których da się wyjść z kanionu w połowie drogi albo z dołu
## bez szukania rampy. Wygląd: DetailGen "shelfcap" (kilka kształtów z ziarna, spód świeci bursztynem).

@export var terrain_path: NodePath
@export var canyon_stairs := 6
@export var pit_stairs := 3
@export var shelf_scale := 1.8

const STEP := 1.15
const ASIDE := 1.5  # o ile metrów w bok leży następny stopień (nowy wygląd)
const LAST := 0.7  # tyle zostaje z ostatniego stopnia na krawędź
const PROP := "shelfcap"

## Schody: każda to lista Transform3D półek (od dołu).
var stairs: Array = []

var _terrain: ForestTerrain
var _all: Array[Transform3D] = []


func _ready() -> void:
	_terrain = get_node(terrain_path) as ForestTerrain
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(_terrain.level_seed, "shelves")
	if LandLook.wants_new(&"mushroom"):
		_even_stairs(rng)
	else:
		for k in canyon_stairs:
			_canyon_stair(rng)
	var pits := _terrain.pits.duplicate()
	for k in mini(pit_stairs, pits.size()):
		_pit_stair(k, rng)
	if not LandLook.wants_new(&"mushroom"):  # w nowym wyglądzie rysuje je ForestDetails
		_build()


## Nowy wygląd: schody co równy odcinek kanionu, na przemian z obu stron, i tylko takie, które sięgają krawędzi.
## Każdy odcinek próbuje kilku miejsc; gdy żadne nie pasuje, bierze najwyższe.
## W kotlinie Królowej są osobne schody po obu bokach, więc na dojściach zostaje ich mniej.
func _even_stairs(rng: RandomNumberGenerator) -> void:
	_basin_stairs()
	for k in canyon_stairs:
		if absf(lerpf(0.15, 0.85, (k + 0.5) / canyon_stairs) - _terrain.basin_t) * _terrain.canyon_length() < ForestTerrain.BASIN + 6.0:
			continue
		var best: Array[Transform3D] = []
		var left := INF
		for attempt in 16:
			var t := lerpf(0.15, 0.85, (k + 0.5 + rng.randf_range(-0.3, 0.3)) / canyon_stairs)
			var side := 1.0 if (k + attempt) % 2 == 0 else -1.0
			if absf(t - _terrain.basin_t) * _terrain.canyon_length() < ForestTerrain.BASIN + 10.0:
				continue
			var made := _canyon_climb(t, side, 1.0 if attempt % 4 < 2 else -1.0)
			if float(made[1]) < left:
				left = made[1]
				best = made[0]
			if left <= 0.0:
				break
		_add_stair(best)


## Po jednych schodach na każdym boku kotliny, z dala od wejść i legowisk: uciec da się zawsze, nie tylko kanionem.
func _basin_stairs() -> void:
	var doors := _terrain.basin_doors()
	var dens := _terrain.web_dens.map(func(d: Vector2) -> float: return (d - _terrain.basin).angle())
	for side in 2:
		var best: Array[Transform3D] = []
		var least := INF
		var arc := fposmod(doors[1 - side] - doors[side], TAU)
		for k in 82:
			var a := doors[side] + arc * (k / 2) / 40.0
			var made := _basin_steps(a, 1.0 if k % 2 == 0 else -1.0)
			var steps: Array[Transform3D] = made[0]
			if steps.size() < 5 or steps.any(func(s: Transform3D) -> bool: return ForestTerrain.angle_gap((Vector2(s.origin.x, s.origin.z) - _terrain.basin).angle(), doors) < 0.6):
				continue
			# Brak do krawędzi liczy się najbardziej, potem odstęp od legowisk.
			var score := float(made[1]) * 4.0 + maxf(0.45 - ForestTerrain.angle_gap(a, dens), 0.0) * 4.0
			if score < least:
				least = score
				best = made[0]
		_add_stair(best)


## Schody od środka kotliny: pierwszy stopień pod kątem `a`, następne w stronę `way` (+1 / -1).
func _basin_steps(a: float, way: float) -> Array:
	var base := _terrain.mesh_height_at(_terrain.basin.x, _terrain.basin.y)
	var rim := func(aside: float) -> float:
		var q := _terrain.basin + Vector2.from_angle(a + way * aside / 25.0) * (ForestTerrain.BASIN + _terrain.canyon_wall + 3.0)
		return _terrain.mesh_height_at(q.x, q.y) - base
	return _climb(rim, func(aside: float, h: float) -> Transform3D:
		return _terrain.wall_mount_along(_terrain.basin, Vector2.from_angle(a + way * aside / 25.0), base, h, 36.0))


func _canyon_climb(t: float, side: float, way: float) -> Array:
	var length := maxf(_terrain.canyon_length(), 1.0)
	var out := side * (_terrain.canyon_floor_half + _terrain.canyon_wall)
	var base := _terrain.canyon_point(t, side * _terrain.canyon_floor_half * 0.8).y  # dno opada, liczy się to pod pierwszym stopniem
	var rim := func(aside: float) -> float: return _terrain.canyon_point(t + way * aside / length, out + side * 3.0).y - base
	return _climb(rim, func(aside: float, h: float) -> Transform3D:
		return _terrain.canyon_wall_mount(t + way * aside / length, side, h, base))


## Nowy wygląd: równe stopnie, każdy przesunięty w tę samą stronę wzdłuż ściany (jeden nad drugim gracz uderzałby głową),
## a ostatni tuż pod krawędzią, żeby starczyło skoku. `rim`: wysokość krawędzi nad dnem dla przesunięcia w bok (m),
## `mount`: miejsce na ścianie z przesunięcia i wysokości. Zwraca [półki od dołu, ile metrów zabrakło do krawędzi].
func _climb(rim: Callable, mount: Callable) -> Array:
	var list: Array[Transform3D] = []
	var count := 1
	var top := 0.0
	for turn in 4:  # krawędź liczy się tam, gdzie schody się kończą, a to zależy od liczby stopni
		top = maxf(float(rim.call((count - 1) * ASIDE)) - LAST, 0.6)
		count = maxi(count if turn == 3 else 1, ceili(top / STEP))
	var reached := 0.0
	for k in count:
		var h := top * (k + 1) / count
		var m: Transform3D = mount.call(k * ASIDE, h)
		# Ściana tu się kończy (punkt nie leży na zboczu): koniec schodów.
		if absf(_terrain.mesh_height_at(m.origin.x, m.origin.z) - m.origin.y) > 0.6 or _too_far(list, m):
			break
		list.append(m)
		reached = h
	# Próg za ostatnim stopniem wyższy niż skok gracza też jest brakiem.
	var lip := 0.0
	if not list.is_empty():
		var last := list[-1]
		for k in range(1, 9):
			var q := last.origin - last.basis.z.normalized() * (k * 0.35)
			lip = maxf(lip, _terrain.mesh_height_at(q.x, q.z) - last.origin.y - 1.2 - maxf(k - 4, 0) * 0.25)
	return [list, maxf(top - reached, lip)]


func _canyon_stair(rng: RandomNumberGenerator) -> void:
	var t := rng.randf_range(0.15, 0.85)
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	_add_stair(_canyon_steps(t, side)[0])


## [półki od dołu, ile metrów zabrakło do krawędzi].
func _canyon_steps(t: float, side: float) -> Array:
	var floor_p := _terrain.canyon_point(t)
	var rim_p := _terrain.canyon_point(t, side * (_terrain.canyon_floor_half + _terrain.canyon_wall + 3.0))
	var top := rim_p.y - floor_p.y - 0.4
	var list: Array[Transform3D] = []
	var h := 1.1
	var k := 0
	while h < top and k < 16:
		var dt := (0.9 if k % 2 == 0 else -0.9) / maxf(_terrain.canyon_length(), 1.0)
		var m := _terrain.canyon_wall_mount(t + dt, side, h, floor_p.y)
		# Ściana tu się kończy (punkt nie leży na zboczu): koniec schodów.
		if absf(_terrain.mesh_height_at(m.origin.x, m.origin.z) - m.origin.y) > 0.6 or _too_far(list, m):
			break
		list.append(m)
		h += STEP
		k += 1
	return [list, maxf(top - h, 0.0)]


func _pit_stair(i: int, rng: RandomNumberGenerator) -> void:
	var pit: Vector4 = _terrain.pits[i]
	var centre := Vector2(pit.x, pit.y)
	var bottom := _terrain.mesh_height_at(pit.x, pit.y)
	var rim := _terrain.mesh_height_at(pit.x + pit.z * 1.6, pit.y)
	var a := _terrain.pit_ramps[i] + PI + rng.randf_range(-0.4, 0.4)
	if LandLook.wants_new(&"mushroom"):
		var brink := func(aside: float) -> float:
			var q := centre + Vector2.from_angle(a + aside / pit.z) * pit.z * 1.3
			return _terrain.mesh_height_at(q.x, q.y) - bottom
		_add_stair(_climb(brink, func(aside: float, h: float) -> Transform3D:
			return _terrain.wall_mount_along(centre, Vector2.from_angle(a + aside / pit.z), bottom, h, pit.z * 2.0))[0])
		return
	var list: Array[Transform3D] = []
	var h := 1.1
	while h < rim - bottom - 0.3 and list.size() < 10:
		var m := _terrain.wall_mount_along(centre, Vector2(cos(a), sin(a)), bottom, h, pit.z * 2.0)
		if absf(_terrain.mesh_height_at(m.origin.x, m.origin.z) - m.origin.y) > 0.6 or _too_far(list, m):
			break
		list.append(m)
		h += STEP
		a += 0.25
	_add_stair(list)


## Następna półka za daleko w bok od poprzedniej (zbocze łagodnieje u góry): koniec schodów.
static func _too_far(list: Array[Transform3D], m: Transform3D) -> bool:
	if list.is_empty():
		return false
	var prev: Vector3 = list[-1].origin
	return Vector2(m.origin.x - prev.x, m.origin.z - prev.z).length() > 3.0


func _add_stair(list: Array[Transform3D]) -> void:
	if list.is_empty():
		return
	stairs.append(list)
	for t in list:
		var mount := Transform3D(t.basis.scaled(Vector3.ONE * shelf_scale), t.origin - t.basis.z * 0.25)
		_all.append(mount)
		_collision(t)


func _collision(t: Transform3D) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var box := BoxShape3D.new()
	var s := shelf_scale
	box.size = Vector3(1.6 * s, 0.3 * s, 0.9 * s)
	var cs := CollisionShape3D.new()
	cs.shape = box
	cs.position = Vector3(0, -0.13 * s, 0.42 * s)
	body.add_child(cs)
	body.transform = t
	add_child(body)


func _build() -> void:
	if _all.is_empty():
		return
	# każda półka dostaje jeden z kształtów generatora (ziarno poziomu), jeden MultiMesh na kształt
	var groups := {}
	for i in _all.size():
		var v := Seeds.derive(_terrain.level_seed, "shelf", i) % DetailGen.VARIANTS
		if not groups.has(v):
			groups[v] = []
		(groups[v] as Array).append(_all[i])
	for v: int in groups:
		var list: Array = groups[v]
		var info := ForestProps.mesh(PROP, v)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = info[0]
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, (list[i] as Transform3D) * (info[1] as Transform3D))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Shelves_v%d" % v
		mmi.multimesh = mm
		add_child(mmi)
