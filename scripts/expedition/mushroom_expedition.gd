extends "res://scripts/expedition/expedition.gd"
## Wyprawa do Grzybowego Lasu (wersja testowa).
## Teren losowany przy każdej wyprawie (ForestTerrain): pagórki, uskoki, doły, kanion.
## Grzyby z brył wg szkicu (ForestMushrooms), w kanionie Hammer Capy.
## Reszta zasad (Danger, ewakuacja, plecak) jak na łące.

const FOREST_PICKUPS := 40
const FOREST_NIGHT_PICKUPS := 12
const FOREST_BUSHES := 10
## Znajdźki w jaskiniach: zwykła jaskinia i Grota Zarodników (najlepsze, ale halucynacje bez maski).
const CAVE_LOOT := 3
const SPORE_HOLLOW_LOOT := 5

## Reżyser przeciwników (spawn poza polem widzenia gracza).
var director: SpawnDirector
## Halucynacje od zarodników (Grota Zarodników, Spore Ticki).
var hallucination: Hallucination
var trade_panel: TradePanel
## Słoneczna Polana i jej mini-boss.
var glade: ForestGlade
var shepherd: RotShepherd
## Arena i boss etapu.
var puffking: Puffking
var boss_defeated := false
## Kotlina w kanionie (tylko nowy wygląd lasu): Królowa i trzy Spindlery. Zabite nie wracają w tej wyprawie.
var queen: SpiderQueen
var spindlers: Array[Spindler] = []
var _sporekin_thanked := GameState.has_upgrade(&"sporekin_ally")  # stan z początku wyprawy

@onready var _terrain: ForestTerrain = $Level/Terrain


func _spawn_world() -> void:
	day_night.canopy = 1.0
	# Nierówny teren: przyklejanie do podłoża przy schodzeniu ze zboczy.
	_player.floor_snap_length = 0.6
	var pad := _terrain.pad_point()
	_beacon.global_position = pad
	($Level/PlayerSpawn as Node3D).global_position = pad + Vector3(0, 0.3, -1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(_terrain.level_seed, "pickups")

	for i in FOREST_PICKUPS:
		_add_pickup(_roll_loot(), _loot_point(rng))
	for i in FOREST_NIGHT_PICKUPS:
		_add_pickup(_roll_night_loot(), _loot_point(rng))

	# Jaskinie: znajdźki w głębi; w Grocie Zarodników rzadkie próbki i Odłamek gwiazdy.
	var caves := $Level/Caves as ForestCaves
	if caves:
		for ci in _terrain.caves.size():
			if caves.is_spore_hollow(ci):
				for entry in [Pickup.entry_for(&"sample_glowmoss", 1), Pickup.entry_for(&"sample_glowmoss", 1),
						Pickup.entry_for(&"starfall_shard", 1), _roll_loot(), _roll_loot()]:
					_add_pickup(entry, caves.inside_point(ci, rng), ci)
			else:
				for k in CAVE_LOOT:
					_add_pickup(_roll_loot(), caves.inside_point(ci, rng), ci)

	if caves and caves.system:
		caves.system.cave_ready.connect(_settle_cave_loot)

	# Ulepszenie w środku kanionu, między Hammer Capami: ryzyko za nagrodę. W nowym lesie leży pod Królową.
	var buff: Dictionary = BUFFS.pick_random()
	_add_pickup({"kind": "artifact", "buff": buff, "color": Color(1.0, 0.8, 0.3)}, _terrain.canyon_point(_terrain.basin_t, 0.0))

	for i in FOREST_BUSHES:
		var bush := WildBush.new()
		bush.position = _outside_webs(rng)
		_level.add_child(bush)

	# Hammer Capy wyrastają ze ścian kanionu (na przemian z lewej i prawej) i biją w jego dno.
	var spots := _terrain.hammer_spots()
	for i in spots.size():
		var hammer := HammerCap.new()
		hammer.transform = _terrain.canyon_wall_mount(spots[i], 1.0 if i % 2 == 0 else -1.0, rng.randf_range(2.6, 3.4))
		hammer.ground_height = _terrain.mesh_height_at
		hammer.phase = i * 0.55
		_level.add_child(hammer)

	director = SpawnDirector.new()
	director.name = "SpawnDirector"
	add_child(director)
	director.setup(_level, _terrain, _player)
	director.rate_mult = SpawnDirector.FOREST_RATE
	director.max_alive = SpawnDirector.FOREST_ALIVE
	director.plan_ahead = true
	director.guide = ($Level/Caves as ForestCaves).system
	var village := $Level/Village as SporekinVillage
	if village and _terrain.village.z > 0.0:
		director.add_safe_zone(village.center(), village.radius() + 12.0)
	director.add_safe_zone(_terrain.pad_point(), 14.0)
	trade_panel = TradePanel.new()
	trade_panel.closed.connect(_on_trade_closed)
	trade_panel.traded.connect(func(id: StringName) -> void:
		var offer := Trades.get_offer(id)
		_hud.notify("Learned: " + String(offer["name"]) if offer.get("plan", false) else "+ " + String(offer["name"]))
		_hud.refresh())
	(_player.interaction as ExpeditionInteraction).trade_requested.connect(_open_trade)

	glade = $Level/Glade as ForestGlade
	if glade and _terrain.glade.z > 0.0:
		shepherd = glade.spawn_shepherd(_level, director)
		if shepherd:
			shepherd.killed.connect(_on_shepherd_killed)
			shepherd.phase_changed.connect(func(_p: int) -> void: _hud.notify("The Shepherd plants his staff"))
		glade.cleansed.connect(func() -> void: director.add_safe_zone(glade.center(), glade.radius() + 6.0))

	# The Puffking śpi na środku areny (droga: grubiejąca grzybnia).
	puffking = Puffking.new()
	puffking.arena_center = _terrain.arena_point()
	puffking.arena_radius = _terrain.arena.z
	puffking.ground_height = _terrain.mesh_height_at
	_level.add_child(puffking)
	puffking.global_position = _terrain.arena_point()
	puffking.phase_changed.connect(func(_p: int) -> void: _hud.notify("The Puffking bursts!"))
	puffking.defeated.connect(_on_puffking_defeated)

	if _terrain.webs.z > 0.0:
		_spawn_spiders()

	hallucination = Hallucination.new()
	hallucination.name = "Hallucination"
	hallucination.add_to_group("hallucination")
	add_child(hallucination)
	hallucination.setup(_player, _level, _hud)
	hallucination.guide = ($Level/Caves as ForestCaves).system
	if run.meal == &"stew":
		hallucination.resist = 0.5


func _spawn_spiders() -> void:
	var middle := _terrain.surface_point(_terrain.webs.x, _terrain.webs.y)
	queen = SpiderQueen.new()
	var all: Array[GiantSpider] = [queen]
	for den in _terrain.web_dens:
		var s := Spindler.new()
		spindlers.append(s)
		all.append(s)
	for i in all.size():
		var s := all[i]
		s.ground_height = _terrain.mesh_height_at
		s.home = middle
		s.home_radius = _terrain.webs.z - (3.0 if i == 0 else 1.0)  # do ścian kotliny, a Królowa jest szeroka
		_level.add_child(s)
		var at: Vector2 = _terrain.basin if i == 0 else _terrain.web_dens[i - 1]
		var p := _terrain.surface_point(at.x, at.y)
		var yaw := Seeds.derive(_terrain.level_seed, "spider", i) % 628 / 100.0
		if i == 0:
			queen.hang_at(p, yaw)
		else:
			(s as Spindler).den = p
			s.settle(p, yaw)
	queen.defeated.connect(_on_queen_defeated)
	queen.grabbed.connect(func() -> void: _hud.notify("Dash to break free!"))
	# Pierwsze odtworzenie dźwięku wczytuje plik (5-12 ms), więc w walce by szarpnęło: wczytujemy je tutaj.
	for id: StringName in [&"dash", &"snap", &"throw", &"boom", &"roar", &"death"]:
		for letter in Sfx.candidates(id):
			Sfx.streams(id, letter)


## Losowe miejsce w lesie, ale nie w pajęczym obszarze: tam nic nie leży ani nie rośnie.
func _outside_webs(rng: RandomNumberGenerator) -> Vector3:
	var p := _terrain.random_point(rng)
	for attempt in 20:
		if not (_terrain as ForestTerrain).in_webs(p.x, p.z, 2.0):
			break
		p = _terrain.random_point(rng)
	return p


## Znajdźki: większość w lesie, część na dnie dołów i w kanionie (trzeba tam zejść).
func _loot_point(rng: RandomNumberGenerator) -> Vector3:
	var roll := rng.randf()
	if roll < 0.15 and not _terrain.pits.is_empty():
		var pit: Vector4 = _terrain.pits.pick_random()
		var a := rng.randf_range(0, TAU)
		var d := rng.randf_range(0.0, pit.z * 0.35)
		return _terrain.surface_point(pit.x + cos(a) * d, pit.y + sin(a) * d)
	if roll < 0.3:
		var at := _terrain.canyon_point(rng.randf_range(0.1, 0.9), rng.randf_range(-3.5, 3.5))
		while _terrain.in_webs(at.x, at.z, 4.0):  # u Królowej leży tylko ulepszenie
			at = _terrain.canyon_point(rng.randf_range(0.1, 0.9), rng.randf_range(-3.5, 3.5))
		return at
	return _outside_webs(rng)


## Jaskinia stoi: znajdźki, które wypadły w skale, trafiają na najbliższą podłogę, do której da się dojść.
func _settle_cave_loot(cave: int) -> void:
	var system := ($Level/Caves as ForestCaves).system
	for n in _level.get_children():
		if n is Pickup and n.get_meta("cave", -1) == cave:
			(n as Pickup).position = system.settled_point(cave, (n as Pickup).position)


## `cave`: numer jaskini, w której leży, albo -1.
func _add_pickup(entry: Dictionary, at: Vector3, cave := -1) -> void:
	var pickup := Pickup.new()
	pickup.setup(entry)
	if cave >= 0:
		pickup.set_meta("cave", cave)
	pickup.position = at
	_level.add_child(pickup)


func _ready() -> void:
	super._ready()
	_hud.add_child(trade_panel)


func _process(delta: float) -> void:
	super._process(delta)
	if _terrain.village.z > 0.0 and _terrain.in_village(_player.global_position.x, _player.global_position.z):
		GameState.learn(&"sporekin", "visit")
	var boss_fight := puffking != null and is_instance_valid(puffking) and puffking.awake() and not puffking.dead
	# W trakcie walki z bossem reżyser nie dosyła stworzeń (walka ma być czytelna).
	var queen_fight := queen != null and is_instance_valid(queen) and queen.awake() and not queen.dead
	if director:
		director.boss_pause = boss_fight or queen_fight
	for s in spindlers:
		if is_instance_valid(s):
			s.hush = queen_fight
	var mini_fight := shepherd != null and is_instance_valid(shepherd) and shepherd.awake() and not shepherd.dead
	var fights := {}
	if boss_fight:
		fights[&"puffking"] = puffking.global_position
	if mini_fight:
		fights[&"shepherd"] = shepherd.global_position
	if queen_fight:
		fights[&"spider_queen"] = queen.global_position
	_track_fights(fights)
	if boss_fight:
		_hud.show_boss("The Puffking", puffking.fight_fraction(), run.fight_level)
	elif queen_fight:
		_hud.show_boss("Spider Queen", queen.health / queen.max_health, run.fight_level)
	elif mini_fight:
		_hud.show_boss("Rot Shepherd", shepherd.health / shepherd.max_health, run.fight_level)
	elif _hud.boss_visible():
		_hud.hide_boss()


## Boss pokonany: latarnia przylatuje na arenę (ewakuacja od razu), etap 2 odblokowany.
func _on_puffking_defeated() -> void:
	boss_defeated = true
	_hud.notify("The Puffking is defeated")
	_hud.notify("Forest II unlocked")
	var target := _terrain.surface_point(_terrain.arena.x + 6.0, _terrain.arena.y)
	var tw := create_tween()
	_beacon.global_position = target + Vector3(0, 40, 0)
	tw.tween_property(_beacon, "global_position", target, 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: _hud.notify("The beacon has landed"))


func _on_queen_defeated() -> void:
	_hud.notify("The Spider Queen is defeated")
	if not _sporekin_thanked:
		_hud.notify("The Sporekins trust you")


## Strzał gracza: Sporekini w pobliżu chowają się w płaszcze.
func shot_fired(from: Vector3, to: Vector3, _collider: Object) -> void:
	for kin in get_tree().get_nodes_in_group("sporekin"):
		(kin as Sporekin).hear_shot(from, to)


func _on_shepherd_killed(_c: ForestCreature) -> void:
	_hud.notify("The glade is free")
	_hud.notify("Lantern Moth joins you")
	if get_tree().get_first_node_in_group("lantern_moth") == null:
		add_companion()


func _open_trade() -> void:
	if _ending or trade_panel.visible:
		return
	_player.input_enabled = false
	_hud.modal = true
	trade_panel.open(run)


func _on_trade_closed() -> void:
	_hud.modal = false
	if not _ending:
		_player.input_enabled = true
		_player.capture_mouse()


## Las ma na razie jeden poziom.
func _apply_level_2() -> void:
	pass
