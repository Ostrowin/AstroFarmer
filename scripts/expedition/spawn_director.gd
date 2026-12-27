class_name SpawnDirector
extends Node
## Reżyser przeciwników (jak w Risk of Rain 2), wspólny dla biomów: zbiera punkty z czasem
## (szybciej przy wyższym Przebudzeniu, x2 w burzy) i kupuje za nie grupy stworzeń, które
## pojawiają się 25–45 m od gracza, zawsze POZA kamerą (poza stożkiem widzenia albo zasłonięte terenem).
## Biom podaje listę grup (`packs`), sposób pojawienia się (`spawner`: w lesie kokon z grzybni,
## na bagnie wynurzenie z wody, w górach pękający śnieg), filtr miejsc (`spot_ok`) i wysokość podłoża (`ground`). Naraz najwyżej MAX_ALIVE stworzeń; zostawione daleko wracają do grzybni
## (znikają, połowa punktów wraca). Bezpieczne strefy (wioska, oczyszczona Polana) i pierwsze
## sekundy po lądowaniu są wolne od spawnu. Zabicie stworzenia: +2 Przebudzenia.

signal spawned(creatures: Array)

const CREDIT_RATE := 0.6
const MAX_ALIVE := 12
const MIN_DIST := 25.0
const MAX_DIST := 45.0
const DESPAWN_DIST := 90.0
const START_GRACE := 20.0
const KILL_AWAKENING := 2.0
## Grupy Grzybowego Lasu: rodzaj, koszt jednej sztuki, liczebność, waga losowania.
const PACKS := [
	{"kind": "sporebat", "cost": 4.0, "min": 3, "max": 5, "weight": 1.0},
	{"kind": "rotling", "cost": 6.0, "min": 2, "max": 4, "weight": 1.0},
	{"kind": "spore_tick", "cost": 5.0, "min": 1, "max": 3, "weight": 0.8},
	{"kind": "rot_thornback", "cost": 14.0, "min": 1, "max": 1, "weight": 0.5},
]
## Grupy Bagien Mgieł (etap 1; plan: docs/Bagna_Mgiel_etap1.md). "land" = tylko na suchej kępie.
const MARSH_PACKS := [
	{"kind": "razorwing", "cost": 4.0, "min": 2, "max": 4, "weight": 1.0},
	{"kind": "puffer_frog", "cost": 5.0, "min": 2, "max": 3, "weight": 0.9, "land": true},
	{"kind": "bog_basilisk", "cost": 14.0, "min": 1, "max": 1, "weight": 0.5},
]
## Grupy Mroźnych Szczytów (etap 1; plan: docs/Mrozne_Szczyty_etap1.md). Pojawiają się, gdy śnieg pęka (SnowBurst).
const PEAKS_PACKS := [
	{"kind": "shardskipper", "cost": 4.0, "min": 3, "max": 5, "weight": 1.0},
	{"kind": "gale_piper", "cost": 7.0, "min": 1, "max": 2, "weight": 0.7, "ledge": true},
	{"kind": "driftroller", "cost": 14.0, "min": 1, "max": 1, "weight": 0.45, "uphill": true},
]
## Latające: pojawiają się nad ziemią.
const FLYERS := ["sporebat", "razorwing"]

var credits := 0.0
var packs: Array = PACKS
## Mnożnik punktów i limit stworzeń (Szczyty II: +30%, 14).
var rate_mult := 1.0
var max_alive := MAX_ALIVE
var alive: Array[ForestCreature] = []
var enabled := true
## Wstrzymanie na czas walki z bossem (osobno od `enabled`).
var boss_pause := false
## Bezpieczne strefy: Vector4(x, y, z, promień).
var safe_zones: Array[Vector4] = []
var elapsed := 0.0

## (x, z, pack) -> bool: czy w tym miejscu może pojawić się grupa. Puste = reguły lasu (zbocze, doły).
var spot_ok: Callable
## (at: Vector3, pack) -> Node3D z sygnałem `hatched(node)`. Puste = kokon z grzybni.
var spawner: Callable
## (x, z) -> y: podłoże dla stworzeń. Puste = siatka terenu.
var ground: Callable
## Nowe jaskinie lasu: stwory znają przez nie drogę. Null = brak.
var guide: ForestCaveSystem

var _level: Node3D
## ForestTerrain albo MarshTerrain (wspólne: half_size, surface_point, mesh_height_at).
var _terrain: Node3D
var _player: Player
var _run: RunState
var _tick := 0.0
var _cocoons := 0


func setup(level: Node3D, terrain: Node3D, player: Player, run: RunState) -> void:
	_level = level
	_terrain = terrain
	_player = player
	_run = run


func add_safe_zone(center: Vector3, radius: float) -> void:
	safe_zones.append(Vector4(center.x, center.y, center.z, radius))


func rate() -> float:
	var awakening := _run.awakening if _run else 0.0
	var r := CREDIT_RATE * (1.0 + awakening / 50.0)
	if awakening >= 100.0:
		r *= 2.0
	return r * rate_mult


func _process(delta: float) -> void:
	if not enabled or boss_pause or _player == null:
		return
	elapsed += delta
	credits += rate() * delta
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 1.0
	_despawn_far()
	if elapsed < START_GRACE or alive.size() + _cocoons >= max_alive:
		return
	var pack := _pick_pack()
	if pack.is_empty():
		return
	var room := max_alive - alive.size() - _cocoons
	var count := mini(mini(int(pack["max"]), int(credits / float(pack["cost"]))), room)
	if count < int(pack["min"]) and count < room:
		return
	var at := find_spawn_point(pack)
	if at == Vector3.INF:
		return
	credits -= count * float(pack["cost"])
	spawn_pack(String(pack["kind"]), count, at)


## Losuje grupę, na którą stać reżysera (co najmniej minimalna liczebność).
func _pick_pack() -> Dictionary:
	var options: Array = []
	var total := 0.0
	for p: Dictionary in packs:
		if credits >= float(p["cost"]) * int(p["min"]):
			options.append(p)
			total += float(p["weight"])
	if options.is_empty():
		return {}
	var roll := randf() * total
	for p: Dictionary in options:
		roll -= float(p["weight"])
		if roll <= 0.0:
			return p
	return options[-1]


## Punkt 25–45 m od gracza, na terenie do chodzenia, poza kamerą i poza strefami bezpiecznymi.
## Vector3.INF, jeśli nie znalazł.
func find_spawn_point(pack: Dictionary = {}) -> Vector3:
	var origin := _player.global_position
	var lim: float = _terrain.half_size - 10.0
	for attempt in 30:
		var a := randf() * TAU
		var d := randf_range(MIN_DIST, MAX_DIST)
		var x := origin.x + cos(a) * d
		var z := origin.z + sin(a) * d
		if absf(x) > lim or absf(z) > lim:
			continue
		if spot_ok.is_valid():
			if not bool(spot_ok.call(x, z, pack)):
				continue
		elif _terrain.slope_at(x, z) > 0.45 or _terrain.in_pit(x, z, 2.0) or (_terrain is ForestTerrain and _terrain.blocked_spot(x, z)):
			continue
		var p: Vector3 = _terrain.surface_point(x, z)
		if in_safe_zone(p) or is_visible(p):
			continue
		return p
	return Vector3.INF


func in_safe_zone(p: Vector3) -> bool:
	for zone in safe_zones:
		if Vector2(p.x - zone.x, p.z - zone.z).length() < zone.w:
			return true
	return false


## Czy gracz widzi ten punkt: w stożku kamery i nie zasłonięty terenem.
func is_visible(p: Vector3) -> bool:
	var cam := _player.camera
	if cam == null:
		return false
	var target := p + Vector3(0, 1.0, 0)
	if not cam.is_position_in_frustum(target):
		return false
	var from := cam.global_position
	var query := PhysicsRayQueryParameters3D.create(from, target, 1, [_player.get_rid()])
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return true
	return (hit["position"] as Vector3).distance_to(target) < 1.0


## Kokon (albo wynurzenie) w punkcie `at`; potem wychodzi `count` stworzeń rodzaju `kind`.
func spawn_pack(kind: String, count: int, at: Vector3) -> Node3D:
	var pack := _pack(kind)
	var source: Node3D
	if spawner.is_valid():
		source = spawner.call(at, pack)
	else:
		source = SporeCocoon.new()
		_level.add_child(source)
		source.global_position = at
	_cocoons += count
	source.connect(&"hatched", func(c: Node3D) -> void: _hatch(c, kind, count))
	return source


func _pack(kind: String) -> Dictionary:
	for p: Dictionary in packs:
		if p["kind"] == kind:
			return p
	return {"kind": kind, "cost": 4.0}


func _ground_at(x: float, z: float) -> float:
	return float(ground.call(x, z)) if ground.is_valid() else float(_terrain.mesh_height_at(x, z))


func _hatch(source: Node3D, kind: String, count: int) -> void:
	_cocoons = maxi(0, _cocoons - count)
	var made: Array = []
	var cost := float(_pack(kind).get("cost", 4.0))
	for i in count:
		var creature := make_creature(kind)
		creature.ground_height = _ground_at
		creature.director_cost = cost
		creature.guide = guide
		var a := TAU * i / maxf(count, 1)
		var off := Vector3(cos(a), 0, sin(a)) * 1.2
		var p := source.global_position + off
		p.y = _ground_at(p.x, p.z) + (1.5 if kind in FLYERS else 0.3)
		_level.add_child(creature)
		creature.global_position = p
		creature.killed.connect(_on_killed)
		alive.append(creature)
		made.append(creature)
	spawned.emit(made)


static func make_creature(kind: String) -> ForestCreature:
	match kind:
		"sporebat":
			return Sporebat.new()
		"spore_tick":
			return SporeTick.new()
		"rot_thornback":
			return RotThornback.new()
		"razorwing":
			return Razorwing.new()
		"puffer_frog":
			return PufferFrog.new()
		"bog_basilisk":
			return BogBasilisk.new()
		"shardskipper":
			return Shardskipper.new()
		"gale_piper":
			return GalePiper.new()
		"driftroller":
			return Driftroller.new()
		"frostskater":
			return Frostskater.new()
		"thawborer":
			return Thawborer.new()
		"rimeweaver":
			return Rimeweaver.new()
	return Rotling.new()


func _on_killed(creature: ForestCreature) -> void:
	alive.erase(creature)
	if _run:
		_run.add_awakening(KILL_AWAKENING)


## Stworzenia zostawione daleko wracają do grzybni (połowa punktów wraca do puli).
func _despawn_far() -> void:
	var origin := _player.global_position
	for c in alive.duplicate():
		if not is_instance_valid(c):
			alive.erase(c)
			continue
		if c.global_position.distance_to(origin) > DESPAWN_DIST:
			credits += c.director_cost * 0.5
			alive.erase(c)
			c.queue_free()
