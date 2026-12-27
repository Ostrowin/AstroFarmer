class_name PeaksStage2
extends Node
## Etap 2 Mroźnych Szczytów „Zamieć i Lawina” (poziom II, docs/Mrozne_Szczyty_etap2.md). Ta sama góra co w etapie 1
## (źródła, szczeliny, robot), a do tego:
##   - zamiecie (Whiteout): co 3-5 min na 40-60 s, widać ok. 15 m, wychłodzenie ×2, 5 s zapowiedzi; przez biel świecą
##     latarnia i źródła ciepła; tylko w zamieci przychodzą Echoveile; w Dolinie i w hali zamieci nie ma,
##   - lawiny od hałasu (AvalancheSlope): 3-5 stoków pod nawisami, strzał/wybuch/podmuch podnosi napięcie śniegu,
##     fala zasypuje (30 obrażeń, 3 dashe, −6 ciepła/s), za skałą bezpiecznie, zwały zostają do końca wyprawy,
##   - cienki lód nad szczelinami (ThinIce), lodospady z Ice Pickiem (IceFall, wspinaczka: Player.climb),
##   - reżyser: +30% punktów, limit 14, dochodzi Frostskater (na lodzie),
##   - Dolina Kryształowych Golemów (CrystalHollow) z Prism Wardenem (mini-boss): projekt Resonance Harp,
##     nasiona Snowglass Lily, Songglass Shard,
##   - lodowa hala zamiast kotła (IceHall) z Avalanche Matron (boss, 3 fazy): Matron Crest, etap 3, latarnia przed
##     wylotem hali.
## Wyprawa (peaks_expedition.gd) tworzy ten węzeł na poziomie II i pyta go o ciepło, podłoże i pasek bossa.

const SLOPES := Vector2i(3, 5)
const THIN_ICE := Vector2i(4, 6)
const ICEFALLS := Vector2i(3, 5)
const ECHOVEILS := Vector2i(1, 2)
const OLD_DEBRIS := 0.5
const CLIMB_SPEED := 2.5
const CLIMB_CHILL := 2.0
const BURY_DASHES := 3
const BURY_CHILL := 6.0
const WRAP_CHILL := 8.0
const FROSTSKATER_PACK := {"kind": "frostskater", "cost": 6.0, "min": 2, "max": 3, "weight": 0.8, "ice": true}
const DIRECTOR_RATE := 1.3
const DIRECTOR_CAP := 14
## Lawina zabija stwory do tylu punktów życia (Shardskipper, Frostskater, młode), większe ogłusza.
const SMALL_HEALTH := 30.0
const SHARDS_REWARD := 3
const LILY_SEEDS := 3

## Liczby etapu (PeaksStage3 ma swoje).
var slope_count := SLOPES
var whiteout_gap := Whiteout.GAP
var director_rate := DIRECTOR_RATE
var director_cap := DIRECTOR_CAP
var extra_packs: Array = [FROSTSKATER_PACK]

var expedition: Node
var terrain: PeaksTerrain
var player: Player
var level: Node3D
var hud: ExpeditionHud
var day_night: DayNight
var weather: PeaksWeather
var whiteout: Whiteout
var slopes: Array[AvalancheSlope] = []
var thin_ice: Array[ThinIce] = []
var icefalls: Array[IceFall] = []
var hollow: CrystalHollow
var warden: PrismWarden
var hall: IceHall
var matron: AvalancheMatron
var echoveils: Array[Echoveil] = []
var pups: Array[MatronPup] = []
var buried := false
var climbing: IceFall
var warden_defeated := false
var matron_defeated := false

var _bury_dashes := 0
var _bury_at := Vector3.ZERO
var _was_dashing := false
var _bury_mound: MeshInstance3D
var _hit_waves := {}
var _hints := {}
var _glows: Array[MeshInstance3D] = []
var _pup_wave := 0
var _pup_timer := -1.0
var _wave_shelter := false


func setup(exp: Node, t: PeaksTerrain, p: Player, lvl: Node3D, h: ExpeditionHud, dn: DayNight, w: PeaksWeather,
		director: SpawnDirector) -> void:
	expedition = exp
	terrain = t
	player = p
	level = lvl
	hud = h
	day_night = dn
	weather = w
	add_to_group("peaks_noise")
	whiteout = Whiteout.new(Seeds.derive(terrain.level_seed, "whiteout"))
	whiteout.gap = whiteout_gap
	var run := expedition.get("run") as RunState
	if day_night:
		day_night.whiteout_density = Whiteout.FOG_DENSITY
		if run and run.meal == &"clearsight_tea":  # widać o 10 m dalej
			day_night.whiteout_density = 3.0 / (Whiteout.VISIBILITY + Whiteout.TEA_BONUS)
	if weather:
		weather.set_summit_storm(false)
	if director:
		var packs: Array = SpawnDirector.PEAKS_PACKS.duplicate()
		packs.append_array(extra_packs)
		director.packs = packs
		director.rate_mult = director_rate
		director.max_alive = director_cap
		if terrain.hollow.z > 0.0:
			director.add_safe_zone(terrain.hollow_point(), terrain.hollow.z + 8.0)
		director.spawned.connect(_on_spawned)
	_build_slopes()
	_build_thin_ice()
	_build_icefalls()
	_build_hollow()
	_build_hall()


# --- Budowa -------------------------------------------------------------------

## Stoki lawinowe: strome zbocze masywu (spadek co najmniej 14 m, średnio najwyżej 0,85 m na metr, bez urwisk),
## nad szlakiem albo blisko niego,
## z dala od lądowiska, kotła, źródeł, robota i Doliny, co najmniej 45 m od siebie.
func _build_slopes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(terrain.level_seed, "avalanche")
	var want := rng.randi_range(slope_count.x, slope_count.y)
	var candidates: Array = []
	for attempt in 1400:
		var top: Vector3
		if attempt % 3 == 2:  # także dalej od szlaku, po całym masywie
			var ang := rng.randf() * TAU
			var d := rng.randf_range(40.0, 150.0)
			top = Vector3(terrain.summit.x + cos(ang) * d, 0, terrain.summit.y + sin(ang) * d)
		else:
			var tp := terrain.trail_point(rng.randf_range(0.1, 0.92))
			var a := rng.randf() * TAU
			top = tp + Vector3(cos(a), 0, sin(a)) * rng.randf_range(12.0, 55.0)
		if not _slope_spot_ok(top.x, top.z):
			continue
		var path := _fall_line(top)
		if path.size() < 8:
			continue
		var drop := path[0].y - path[path.size() - 1].y
		var run := Vector2(path[0].x - path[path.size() - 1].x, path[0].z - path[path.size() - 1].z).length()
		if drop < 14.0 or drop > run * 0.85:  # stok, nie urwisko
			continue
		candidates.append({"path": path, "score": drop - terrain.line_distance("trail", top.x, top.z) * 0.1})
	candidates.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["score"]) > float(y["score"]))
	for c: Dictionary in candidates:
		if slopes.size() >= want:
			break
		var path: PackedVector3Array = c["path"]
		var ok := true
		for s in slopes:
			if s.top().distance_to(path[0]) < 45.0:
				ok = false
				break
		if ok:
			_add_slope(path, rng)


func _slope_spot_ok(x: float, z: float) -> bool:
	if terrain.near_pad(x, z, 45.0) or terrain.in_arena(x, z, 20.0) or terrain.in_springs(x, z, 25.0) \
			or terrain.in_robot(x, z, 15.0) or terrain.in_hollow(x, z, 20.0):
		return false
	if terrain.line_distance("glacier", x, z) < terrain.glacier_half + 4.0:
		return false
	var s := terrain.slope_at(x, z)
	return s > 0.18 and s < 0.75


## Linia spadku od punktu w dół (co 3 m, do 60 m), z wygładzeniem: zatrzymuje się na płaskim.
func _fall_line(top: Vector3) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var p := Vector2(top.x, top.z)
	var dir := Vector2.ZERO
	for i in 21:
		var y := terrain.mesh_height_at(p.x, p.y)
		pts.append(Vector3(p.x, y, p.y))
		var e := 1.5
		var g := Vector2(terrain.mesh_height_at(p.x + e, p.y) - terrain.mesh_height_at(p.x - e, p.y),
			terrain.mesh_height_at(p.x, p.y + e) - terrain.mesh_height_at(p.x, p.y - e)) / (2.0 * e)
		if g.length() < 0.08 and i > 6:
			break
		if g.length() > 1.1:  # urwisko: fala nie schodzi po pionowej ścianie
			break
		var down := -g.normalized()
		dir = down if dir == Vector2.ZERO else dir.lerp(down, 0.5).normalized()
		p += dir * 3.0
		if terrain.near_pad(p.x, p.y, 10.0) or terrain.in_springs(p.x, p.y, 4.0):
			break
	return pts


func _add_slope(path: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	var slope := AvalancheSlope.new()
	slope.name = "Avalanche%d" % slopes.size()
	slope.path = path
	slope.path_s = PackedFloat32Array([0.0])
	for i in range(1, path.size()):
		slope.path_s.append(slope.path_s[i - 1] + Vector2(path[i].x - path[i - 1].x, path[i].z - path[i - 1].z).length())
	slope.ground = terrain.mesh_height_at
	slope.on_front = avalanche_front
	# Skały-osłony na stoku: trzy-cztery głazy przy linii spadku.
	var total := slope.path_s[slope.path_s.size() - 1]
	for k in rng.randi_range(3, 4):
		var s := total * (0.3 + 0.18 * k) + rng.randf_range(-2.0, 2.0)
		var c := slope.point_at(s)
		var fd := slope.fall_dir(s)
		var side := Vector3.UP.cross(fd).normalized()
		var at := c + side * rng.randf_range(2.5, 6.0) * (1.0 if k % 2 else -1.0)
		var r := rng.randf_range(1.4, 1.9)
		at.y = terrain.mesh_height_at(at.x, at.z) + r * 0.45
		slope.rocks.append(Vector4(at.x, at.y, at.z, r))
	slope.position = path[0] + Vector3(0, 0.4, 0)  # przed add_child: _ready buduje wg położenia
	level.add_child(slope)
	if rng.randf() < OLD_DEBRIS:
		slope.add_debris(0.65)  # stare zwały: szlak trzeba obejść od lądowania
	slopes.append(slope)


## Cienki lód: płyty nad szczelinami lodowca (oś X wzdłuż szczeliny), co najmniej 11 m od siebie i 5 m od żył.
func _build_thin_ice() -> void:
	var g := terrain.glacier
	if g.size() < 2:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(terrain.level_seed, "thin_ice")
	var want := rng.randi_range(THIN_ICE.x, THIN_ICE.y)
	var spots: Array[Vector3] = []
	var total := terrain.glacier_s[terrain.glacier_s.size() - 1]
	var s := 25.0
	while s < total - 15.0:
		var i := 0
		while i < terrain.glacier_s.size() - 2 and terrain.glacier_s[i + 1] < s:
			i += 1
		var k := (s - terrain.glacier_s[i]) / maxf(terrain.glacier_s[i + 1] - terrain.glacier_s[i], 0.001)
		var c := g[i].lerp(g[i + 1], k)
		var along := (g[i + 1] - g[i]).normalized()
		var side := Vector2(-along.y, along.x)
		var best := Vector3.INF
		var best_depth := 1.8
		for off: float in [-8.0, -6.0, -4.0, -2.0, 0.0, 2.0, 4.0, 6.0, 8.0]:
			var p := c + side * off
			if terrain.ice_at(p.x, p.y) < 0.85 or (terrain.ice3 and terrain.ice3.blocks(p.x, p.y)):
				continue
			var h := terrain.mesh_height_at(p.x, p.y)
			var rim := maxf(terrain.mesh_height_at(p.x + along.x * 3.0, p.y + along.y * 3.0), terrain.mesh_height_at(p.x - along.x * 3.0, p.y - along.y * 3.0))
			if rim - h > best_depth:
				best_depth = rim - h
				best = Vector3(p.x, 0.0, p.y)
		if best != Vector3.INF:
			spots.append(best)
		s += 1.0
	for i in range(spots.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := spots[i]
		spots[i] = spots[j]
		spots[j] = tmp
	for p in spots:
		if thin_ice.size() >= want:
			break
		var ok := true
		for t in thin_ice:
			if Vector2(t.position.x - p.x, t.position.z - p.z).length() < 11.0:
				ok = false
		for v in expedition.get("veins"):
			if Vector2((v as Node3D).global_position.x - p.x, (v as Node3D).global_position.z - p.z).length() < 5.0:
				ok = false
		if not ok:
			continue
		var gd := terrain.glacier_dir(p.x, p.z)
		var rim := maxf(terrain.mesh_height_at(p.x + gd.x * 3.0, p.z + gd.y * 3.0), terrain.mesh_height_at(p.x - gd.x * 3.0, p.z - gd.y * 3.0))
		var ice := ThinIce.new()
		ice.name = "ThinIce%d" % thin_ice.size()
		ice.depth = maxf(1.5, rim - terrain.mesh_height_at(p.x, p.z))
		ice.position = Vector3(p.x, rim + 0.02, p.z)
		# Szczelina w poprzek lodowca: X płyty prostopadle do kierunku jęzora.
		ice.rotation.y = atan2(gd.x, gd.y)
		level.add_child(ice)
		thin_ice.append(ice)


## Lodospady: strome ściany (co najmniej 7 m na 6 m) z płaską półką na górze i stopą, na której da się stanąć.
func _build_icefalls() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(terrain.level_seed, "icefalls")
	var want := rng.randi_range(ICEFALLS.x, ICEFALLS.y)
	var found: Array = []
	for attempt in 2500:
		var x := rng.randf_range(-terrain.half_size + 25.0, terrain.half_size - 25.0)
		var z := rng.randf_range(-terrain.half_size + 25.0, terrain.half_size - 25.0)
		if terrain.near_pad(x, z, 25.0) or terrain.in_arena(x, z, 15.0) or terrain.in_springs(x, z, 10.0) \
				or terrain.in_robot(x, z, 12.0) or terrain.in_hollow(x, z, 10.0):
			continue
		if terrain.line_distance("glacier", x, z) < terrain.glacier_half + 3.0:
			continue
		if terrain.slope_at(x, z) > 0.3:
			continue
		var e := 2.0
		var g := Vector2(terrain.mesh_height_at(x + e, z) - terrain.mesh_height_at(x - e, z),
			terrain.mesh_height_at(x, z + e) - terrain.mesh_height_at(x, z - e))
		if g.length() < 0.01:
			continue
		var up := g.normalized()
		var h0 := terrain.mesh_height_at(x, z)
		# Krawędź: pierwszy punkt w górę, za którym robi się płasko.
		var lip := Vector3.INF
		for k in range(3, 16):
			var q := Vector2(x, z) + up * k
			var hq := terrain.mesh_height_at(q.x, q.y)
			var hn := terrain.mesh_height_at(q.x + up.x * 2.0, q.y + up.y * 2.0)
			if hq - h0 > 6.5 and hn - hq < 0.8 and terrain.slope_at(q.x + up.x * 2.0, q.y + up.y * 2.0) < 0.3:
				lip = Vector3(q.x, hq, q.y)
				break
		if lip == Vector3.INF or lip.y - h0 > 22.0 or Vector2(lip.x - x, lip.z - z).length() > 9.0:
			continue
		var score := terrain.line_distance("trail", x, z)
		found.append({"base": Vector3(x, h0, z), "lip": lip, "up": up, "score": score if score != INF else 200.0})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) < float(b["score"]))
	for f: Dictionary in found:
		if icefalls.size() >= want:
			break
		var base: Vector3 = f["base"]
		var ok := true
		for i in icefalls:
			if i.base.distance_to(base) < 50.0:
				ok = false
				break
		if not ok:
			continue
		var up: Vector2 = f["up"]
		var lip: Vector3 = f["lip"]
		var fall := IceFall.new()
		fall.name = "IceFall%d" % icefalls.size()
		fall.base = base
		fall.lip = lip
		var tp := Vector2(lip.x, lip.z) + up * 2.0
		fall.top = Vector3(tp.x, terrain.mesh_height_at(tp.x, tp.y), tp.y)
		fall.out = Vector3(-up.x, 0, -up.y)
		fall.width = 6.0
		level.add_child(fall)
		icefalls.append(fall)
		# Nagroda za wspinaczkę: znajdźki na półce.
		var rng2 := RandomNumberGenerator.new()
		rng2.seed = Seeds.derive(terrain.level_seed, "icefall_loot", icefalls.size())
		for k in 2:
			var at := fall.top + Vector3(rng2.randf_range(-2.0, 2.0), 0, rng2.randf_range(-2.0, 2.0))
			at.y = terrain.mesh_height_at(at.x, at.z) + 0.05
			var entry: Dictionary = Pickup.entry_for(&"frost_core", 2) if k == 0 else expedition.call("_roll_loot")
			if k == 0:
				entry["rare"] = true
			expedition.call("_add_pickup", entry, at)


func _build_hollow() -> void:
	if terrain.hollow.z <= 0.0:
		return
	hollow = CrystalHollow.new()
	hollow.name = "CrystalHollow"
	hollow.radius = terrain.hollow.z
	hollow.ground = terrain.mesh_height_at
	hollow.level_seed = terrain.level_seed
	hollow.position = terrain.hollow_point()  # przed add_child: _ready buduje wg położenia
	level.add_child(hollow)
	warden = hollow.warden
	warden.defeated.connect(_on_warden_defeated)
	warden.woke.connect(func() -> void: hud.notify("Prism Warden"))
	for tree in hollow.trees:
		tree.chimed.connect(_on_tree_chimed)


func _build_hall() -> void:
	hall = IceHall.new()
	hall.name = "IceHall"
	hall.radius = PeaksTerrain.ARENA_R * 1.15
	hall.ground = terrain.mesh_height_at
	var c := terrain.summit
	var r0 := terrain.ramp[0]
	var m := (r0 - c).normalized()
	hall.mouth = Vector3(m.x, 0, m.y)
	hall.on_front = hall_front
	hall.position = Vector3(c.x, terrain.arena.w, c.y)  # przed add_child: _ready buduje wg położenia
	level.add_child(hall)
	matron = AvalancheMatron.new()
	matron.name = "AvalancheMatron"
	matron.ground_height = terrain.mesh_height_at
	matron.hall = hall
	level.add_child(matron)
	var back := hall.global_position - hall.mouth * hall.radius * 0.45
	matron.global_position = Vector3(back.x, terrain.mesh_height_at(back.x, back.z), back.z)
	matron.rotation.y = atan2(hall.mouth.x, hall.mouth.z)
	matron.defeated.connect(_on_matron_defeated)
	matron.roared.connect(func() -> void: hud.notify("Hide behind a pillar!"))
	matron.pups_requested.connect(_spawn_pups)
	matron.phase_changed.connect(func(p: int) -> void:
		if p == 2:
			hud.notify("Her bellows swell: shoot the sac")
		elif p == 3:
			hud.notify("Frenzy: watch the ceiling"))


# --- Zdarzenia ----------------------------------------------------------------

## Hałas (strzał, wybuch, podmuch): napięcie śniegu na pobliskich stokach. Grupa "peaks_noise".
func noise(at: Vector3, amount: float) -> void:
	for s in slopes:
		s.noise(at, amount)


## Strzał farmera (ExpeditionInteraction._fire): hałas, trafienie w nawis, drzewo Songglass, golema.
func shot_fired(from: Vector3, to: Vector3, collider: Object) -> void:
	noise(from, AvalancheSlope.SHOT_TENSION)
	if collider is Node and (collider as Node).has_meta("avalanche_slope"):
		var slope := (collider as Node).get_meta("avalanche_slope") as AvalancheSlope
		if slope:
			slope.add_tension(AvalancheSlope.HIT_TENSION)
			Effects.burst(level, to, Color(0.95, 0.97, 1.0), 10)
			GameState.learn(&"avalanche", "shoot")
	elif collider is SongglassTree:
		(collider as SongglassTree).chime()
	elif collider is Node and (collider as Node).has_meta("golem") and warden:
		warden.wake()


func _on_tree_chimed(tree: SongglassTree) -> void:
	if warden and not warden.dead and tree.global_position.distance_to(warden.global_position) < 8.0:
		warden.resonate(PrismWarden.TREE_RING)


func _on_spawned(creatures: Array) -> void:
	for c in creatures:
		if c is Frostskater:
			(c as Frostskater).ice_at = terrain.ice_at


## Czoło lawiny na stoku: farmer (30 i zasypanie, chyba że za skałą), stwory (małe giną, duże ogłuszone).
func avalanche_front(slope: AvalancheSlope, c: Vector3, dir: Vector3, half: float) -> void:
	_front_hits(slope, c, dir, half, slope.sheltered)


## Czoło lawiny w hali (od wylotu w głąb): za filarem bezpiecznie.
func hall_front(h: IceHall, c: Vector3, dir: Vector3, half: float) -> void:
	_front_hits(h, c, dir, half, h.sheltered)


func _front_hits(source: Object, c: Vector3, dir: Vector3, half: float, sheltered: Callable) -> void:
	var key := source.get_instance_id()
	if not _hit_waves.has(key):
		_hit_waves[key] = {}
	var done: Dictionary = _hit_waves[key]
	var side := Vector3.UP.cross(dir).normalized()
	var p := player.global_position
	var v := p - c
	if not done.has(player) and absf(v.dot(dir)) < 2.8 and absf(v.dot(side)) < half and absf(v.y) < 4.0:
		done[player] = true
		if bool(sheltered.call(p)):
			GameState.learn(&"avalanche", "shelter")
			_hint("shelter", "Sheltered!")
		else:
			if source is IceHall:  # lawina z ryku Matrony to jej atak, lawina na stoku to środowisko
				player.take_enemy_damage(AvalancheSlope.DAMAGE, c - dir * 3.0)
			else:
				player.take_damage(AvalancheSlope.DAMAGE, c - dir * 3.0)
			_bury()
	for n in get_tree().get_nodes_in_group("forest_creature"):
		var cr := n as ForestCreature
		if cr == null or cr.dead or done.has(cr) or cr == matron or cr == warden:
			continue
		var w := cr.global_position - c
		if absf(w.dot(dir)) < 2.8 and absf(w.dot(side)) < half and absf(w.y) < 4.0:
			done[cr] = true
			if cr.max_health <= SMALL_HEALTH:
				cr.take_hit(999.0, c)
			else:
				cr.stun(3.0)


## Zasypany: stoi w miejscu w kopcu śniegu, 3 dashe uwalniają, w tym czasie −6 ciepła/s.
func _bury() -> void:
	if buried:
		return
	buried = true
	_bury_dashes = 0
	_was_dashing = true
	_bury_at = player.global_position
	_set_climb(null)
	GameState.learn(&"avalanche", "buried")
	_hint("bury", "Buried! Dash 3x")
	if _bury_mound == null:
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 1.3
		s.material = PeaksProps.material("PkSnow")
		_bury_mound = MeshInstance3D.new()
		_bury_mound.name = "BuryMound"
		_bury_mound.mesh = s
		_bury_mound.top_level = true
		add_child(_bury_mound)
	_bury_mound.visible = true
	_bury_mound.global_position = _bury_at + Vector3(0, 0.45, 0)
	_bury_mound.scale = Vector3(1.1, 1.0, 1.1)


func _update_bury(delta: float) -> void:
	if not buried:
		return
	player.global_position = Vector3(_bury_at.x, player.global_position.y, _bury_at.z)
	player.velocity.x = 0.0
	player.velocity.z = 0.0
	player.push_velocity = Vector3.ZERO
	expedition.call("chill", BURY_CHILL * delta)
	var dashing := player.is_dashing()
	if dashing and not _was_dashing:
		_bury_dashes += 1
		_bury_mound.scale = Vector3(1.1, 1.0 - 0.28 * _bury_dashes, 1.1)
		Effects.burst(level, _bury_at + Vector3(0, 0.8, 0), Color(0.95, 0.97, 1.0), 12)
		if _bury_dashes >= BURY_DASHES:
			buried = false
			_bury_mound.visible = false
			GameState.learn(&"avalanche", "dig")
	_was_dashing = dashing


# --- Co klatkę ------------------------------------------------------------------

func _process(delta: float) -> void:
	if player == null:
		return
	_update_whiteout(delta)
	_update_bury(delta)
	_update_wraps(delta)
	_update_bosses(delta)
	_learn_places()


func _physics_process(delta: float) -> void:
	if player == null:
		return
	_update_climb(delta)


func _update_whiteout(delta: float) -> void:
	var event := whiteout.tick(delta)
	match event:
		"cue":
			hud.notify("The wind rises...")
		"start":
			hud.notify("Whiteout!")
			GameState.learn(&"whiteout", "see")
			_spawn_echoveils()
		"end":
			for e in echoveils:
				if is_instance_valid(e):
					e.dissolve()
			echoveils.clear()
			GameState.learn(&"whiteout", "survive")
	var shelter := 1.0 - shelter_amount(player.global_position)
	var amount := whiteout.amount * shelter
	if day_night:
		day_night.whiteout = amount
	if weather:
		weather.whiteout = amount
	var blind := 0.0
	for e in echoveils:
		if is_instance_valid(e) and e.wrapping:
			blind = 1.0
	var wind := signf(terrain.wind.x) if absf(terrain.wind.x) > 0.1 else 1.0
	hud.set_whiteout(maxf(whiteout.cue * 0.6, amount * 0.55) * shelter, blind, wind)
	_update_glows(amount)


## Jak bardzo punkt jest osłonięty od zamieci (Dolina, hala): 0 = wcale, 1 = całkiem.
func shelter_amount(p: Vector3) -> float:
	var k := 0.0
	if hollow:
		var d := Vector2(p.x - hollow.global_position.x, p.z - hollow.global_position.z).length()
		k = 1.0 - smoothstep(hollow.radius, hollow.radius + 8.0, d)
	if hall and hall.inside(p):
		k = 1.0
	return k


## Mnożnik wychłodzenia z zamieci i wspinaczki.
func chill_mult(p: Vector3) -> float:
	var m := lerpf(whiteout.chill_mult(), 1.0, shelter_amount(p))
	if climbing:
		m *= CLIMB_CHILL
	return m


## Mnożnik prędkości od zwałów lawin.
func ground_mult(p: Vector3) -> float:
	var m := 1.0
	for s in slopes:
		m = minf(m, s.slow_at(p))
	return m


## Ciepło widać przez zamieć: łuny nad Heater Bloomami, szczelinami i źródłami (mgła ich nie gasi).
func _update_glows(amount: float) -> void:
	if amount <= 0.01 and _glows.is_empty():
		return
	if _glows.is_empty():
		var quad := QuadMesh.new()
		quad.size = Vector2(1.6, 1.6)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.disable_fog = true
		mat.albedo_color = Color(1.0, 0.55, 0.2, 1.0)
		var tex := GradientTexture2D.new()
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		var grad := Gradient.new()
		grad.set_color(0, Color(1, 1, 1, 1))
		grad.set_color(1, Color(1, 1, 1, 0))
		tex.gradient = grad
		mat.albedo_texture = tex
		quad.material = mat
		for n in get_tree().get_nodes_in_group("heat_source"):
			var src := n as HeatSource
			if src == null or (hollow and src == hollow.heat):
				continue
			var g := MeshInstance3D.new()
			g.mesh = quad
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.top_level = true
			add_child(g)
			g.global_position = src.global_position + Vector3(0, 1.2, 0)
			_glows.append(g)
		for pl in terrain.pools:
			var g := MeshInstance3D.new()
			g.mesh = quad
			g.scale = Vector3.ONE * 2.5
			g.top_level = true
			add_child(g)
			g.global_position = Vector3(pl.x, pl.w + 1.5, pl.y)
			_glows.append(g)
	for g in _glows:
		g.visible = amount > 0.02
		g.transparency = 1.0 - amount * 0.85


func _spawn_echoveils() -> void:
	var count := randi_range(ECHOVEILS.x, ECHOVEILS.y)
	if shelter_amount(player.global_position) > 0.5:
		return
	var lures: Array[Vector3] = []
	for t in thin_ice:
		if not t.broken:
			lures.append(t.global_position)
	for s in slopes:
		if s.state == AvalancheSlope.State.CALM:
			lures.append(s.point_at(s.length() * 0.5))
	for k in count:
		var a := randf() * TAU
		var at := player.global_position + Vector3(cos(a), 0, sin(a)) * 18.0
		at.y = terrain.mesh_height_at(at.x, at.z) + Echoveil.HEIGHT
		var e := Echoveil.new()
		e.name = "Echoveil%d" % k
		e.ground_height = terrain.mesh_height_at
		e.lures = lures
		level.add_child(e)
		e.global_position = at
		echoveils.append(e)


## Owinięty przez Echoveila: biel na ekranie (w _update_whiteout) i −8 ciepła/s.
func _update_wraps(delta: float) -> void:
	for e in echoveils.duplicate():
		if not is_instance_valid(e) or e.dead:
			echoveils.erase(e)
			continue
		if e.wrapping:
			expedition.call("chill", WRAP_CHILL * delta)
			_hint("wrap", "Wrapped! Dash 2x or shoot")


## Wspinaczka po lodospadzie (Ice Pick): pchanie w ścianę = w górę, od ściany = puszcza; na górze krok na półkę.
func _update_climb(_delta: float) -> void:
	if buried:
		return
	var p := player.global_position
	if climbing == null:
		for f in icefalls:
			if not f.at_wall(p):
				continue
			if player.move_direction.dot(-f.out) < 0.5:
				continue
			if not _has_pick():
				_hint("pick", "An Ice Pick could climb this")
				continue
			_set_climb(f)
			GameState.learn(&"icefall", "climb")
			break
		return
	var f := climbing
	var into := player.move_direction.dot(-f.out)
	if player.move_direction.dot(f.out) > 0.5 or player.is_dashing():
		_set_climb(null)
		return
	player.climb_speed = CLIMB_SPEED if into > 0.3 else 0.0
	var lateral := (p - f.base).dot(f.right())
	var w := f.wall_point(p.y, lateral)
	player.global_position = Vector3(w.x, p.y, w.z)
	if p.y >= f.lip.y + 0.15:
		player.global_position = f.top + Vector3(0, 0.3, 0)
		_set_climb(null)
		player.reset_fall()
		GameState.learn(&"icefall", "top")


func _set_climb(f: IceFall) -> void:
	climbing = f
	player.climb = f != null
	player.climb_speed = 0.0


func _has_pick() -> bool:
	return GameState.has_upgrade(&"ice_pick")


# --- Bossowie -------------------------------------------------------------------

func _update_bosses(delta: float) -> void:
	if warden and not warden.awake() and not warden.dead and hollow:
		if Vector2(player.global_position.x - warden.global_position.x, player.global_position.z - warden.global_position.z).length() \
				< CrystalHollow.GOLEM_RING + 1.5:
			warden.wake()
	if matron and not matron.awake() and not matron.dead and hall and hall.inside(player.global_position):
		matron.wake()
		hud.notify("Avalanche Matron")
	if matron and matron.phase >= 3 and not matron.dead:
		pups = pups.filter(func(p: MatronPup) -> bool: return is_instance_valid(p) and not p.dead)
		if pups.is_empty() and _pup_wave == 1:
			if _pup_timer < 0.0:
				_pup_timer = 20.0
			_pup_timer -= delta
			if _pup_timer <= 0.0:
				_spawn_pups(randi_range(3, 4))


## Młode wychodzą ze śniegu w hali (jak pękający śnieg), dwie fale na walkę.
func _spawn_pups(count: int) -> void:
	if hall == null or _pup_wave >= 2:
		return
	_pup_wave += 1
	_pup_timer = -1.0
	for k in count:
		var a := randf() * TAU
		var r := hall.radius * randf_range(0.25, 0.6)
		var at := hall.global_position + Vector3(cos(a), 0, sin(a)) * r
		at.y = terrain.mesh_height_at(at.x, at.z)
		Effects.burst(level, at + Vector3(0, 0.5, 0), Color(0.95, 0.97, 1.0), 20)
		var pup := MatronPup.new()
		pup.name = "Pup%d_%d" % [_pup_wave, k]
		pup.ground_height = terrain.mesh_height_at
		pup.arena_center = hall.global_position
		pup.arena_radius = hall.radius * 0.8
		level.add_child(pup)
		pup.global_position = at
		pups.append(pup)


## Pasek bossa: Matrona ważniejsza od Wardena. Pusty słownik = brak walki.
func boss_info() -> Dictionary:
	if matron and matron.awake():
		return {"title": "Avalanche Matron", "fraction": matron.health / matron.max_health}
	if warden and warden.awake():
		return {"title": "Prism Warden", "fraction": warden.health / warden.max_health}
	return {}


## Trwające walki dla Expedition._track_fights: klucz -> miejsce.
func fights() -> Dictionary:
	var out := {}
	if matron and matron.awake():
		out[&"matron"] = hall.global_position
	if warden and warden.awake():
		out[&"warden"] = warden.global_position
	return out


func _on_warden_defeated() -> void:
	warden_defeated = true
	hud.notify("The Prism Warden shatters")
	var c := warden.global_position
	var k := 0
	if not GameState.has_upgrade(&"plan_resonance_harp"):
		expedition.call("_add_pickup", Pickup.plan_entry(&"plan_resonance_harp", "Resonance Harp"), c + Vector3(0, 0.05, 0))
	for item: StringName in [&"seed_snowglass_lily", &"songglass_shard"]:
		var a := 0.8 + k * 2.2
		var at := c + Vector3(cos(a), 0, sin(a)) * 2.2
		at.y = terrain.mesh_height_at(at.x, at.z) + 0.05
		var entry := Pickup.entry_for(item, LILY_SEEDS if item == &"seed_snowglass_lily" else SHARDS_REWARD)
		entry["rare"] = true
		expedition.call("_add_pickup", entry, at)
		k += 1


func _on_matron_defeated() -> void:
	matron_defeated = true
	expedition.set("boss_defeated", true)
	hud.notify("The Avalanche Matron is defeated")
	hud.notify("Frost Peaks III unlocked")
	GameState.unlock_biome_level(&"peaks", 3)
	for p in pups:
		if is_instance_valid(p) and not p.dead:
			p.take_hit(999.0, p.global_position)
	var c := matron.global_position
	var at := c + Vector3(0, 0, 0)
	at.y = terrain.mesh_height_at(at.x, at.z) + 0.05
	var crest := Pickup.entry_for(&"matron_crest", 1)
	expedition.call("_add_pickup", crest, at)
	# Latarnia ląduje przed wylotem hali.
	var spot := hall.global_position + hall.mouth * (hall.radius + 6.0)
	var target := Vector3(spot.x, terrain.mesh_height_at(spot.x, spot.z), spot.z)
	expedition.call("land_beacon", target)


func _learn_places() -> void:
	var p := player.global_position
	if hollow and not _hints.has("hollow") and hollow.contains(p):
		_hints["hollow"] = true
		GameState.learn(&"crystalsong_hollow", "enter")
		hud.notify("Crystalsong Hollow")
	if hall and not _hints.has("hall") and hall.inside(p):
		_hints["hall"] = true
		GameState.learn(&"ice_hall", "enter")


func _hint(key: String, text: String) -> void:
	if not _hints.has(key):
		_hints[key] = true
		hud.notify(text)
