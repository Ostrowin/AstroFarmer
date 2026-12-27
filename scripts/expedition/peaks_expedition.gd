extends "res://scripts/expedition/expedition.gd"
## Wyprawa na Mroźne Szczyty, etap 1 „Pierwszy Śnieg” (w budowie; szkic: docs/Mrozne_Szczyty_szkic.md,
## plan rozgrywki: docs/Mrozne_Szczyty_etap1.md). Teren losowany przy każdej wyprawie (PeaksTerrain): dolina z lądowiskiem,
## masyw z kotłem na szczycie w wiecznej śnieżycy, szlak serpentynami, Parujące Źródła, zamarznięty robot,
## lodowiec ze szczelinami, zamarznięty strumień.
## Czytanie gór: gruby śnieg spowalnia (do 75%, szlak i skała nie), lód ślizga (mniejsza przyczepność farmera),
## w górach upadek z dużej wysokości boli (Player.fall_damage). Śnieżyca na szczycie: widać ok. 20-30 m.
## Znajdźki na terenie, po którym da się chodzić (część wyżej, na półkach), ulepszenie w kotle na szczycie.
## Wychłodzenie (zasada etapu 1, Warmth): pasek ciepła spada na mrozie (szybciej nocą i w śnieżycy), rośnie przy
## Heater Bloomach (HeatSource), w Parujących Źródłach i przy ciepłych szczelinach w kotle (EmberVent). Poniżej 35
## farmer wolniejszy i szron na ekranie, poniżej 15 dłuższy dash, przy zerze odmrożenie zabiera Kondycję.
## Dzikie krzaki Thermal Peppera przy basenach źródeł (PepperBush): zjedzony strąk (3. slot paska) grzeje.
## Reżyser (SpawnDirector, PEAKS_PACKS) wypuszcza stworzenia gór tam, gdzie śnieg pęka (SnowBurst, tylko na grubym
## śniegu): stada Shardskipperów (koziołkują, skok odrzuca) i Gale Pipery (podmuch odpycha i wychładza, wolą półki
## nad graczem), a na zboczu nad graczem Driftroller (śnieżna kula toczy się w dół; rozbity unosi się bezbronny).
## Nic nie wychodzi w ciepłej strefie źródeł, w kotle ani przy lądowisku w pierwszych sekundach.
## Cagefrondy (pułapki pod śniegiem przy szlaku i przy znajdźkach): nadepnięty łapie w klatkę na 3 s i wychładza.
## Rzucony Thermal Pepper (PPM) wybucha żarem: otwiera klatkę, rozbija skorupę Driftrollera, chwilę grzeje.
## Szczeliny lodowca: żyły Frost Core (FrostVein, przytrzymane E), z każdej wyprowadza lodowa pochylnia.
## Zamarznięty robot: po zaspie, lodowym grzbiecie, ramieniu i przedramieniu na dłoń; tam projekt Insulated Suit
## (warsztat: Frost Core + Mycelium Fiber, wychłodzenie ×0,6). Robot w bazie danych ma same znaki zapytania.
## Steamtusk (mini-boss, opcjonalny) śpi w największym basenie źródeł: szarże, potem gejzery; pokonany zostawia
## nasiona Heater Bloom i Thermal Pepper (uprawy w bazie). Puffmites krążą w parze nad basenami.
## Boss: Rimecat Pride w kotle na szczycie (RimecatPride: cztery kocury w zamieci, potem matka Hoarfrost z wyciem,
## szarżami, cięciem i lodowym pancerzem). Pokonana: projekt Ice Pick, Rimecat Pelt ×2, etap 2 Szczytów, latarnia
## ląduje w kotle.
## Poziom II (etap 2 „Zamieć i Lawina”, docs/Mrozne_Szczyty_etap2.md): PeaksStage2 dokłada zamiecie, lawiny od hałasu,
## cienki lód, lodospady, Frostskatera i Echoveila, Dolinę Kryształowych Golemów z Prism Wardenem, a kocioł przykrywa
## lodowa hala z Avalanche Matron (zamiast stada kocurów).
## Poziom III (etap 3 „Noc Polarna”, docs/Mrozne_Szczyty_etap3.md): PeaksStage3 (też w polu stage2) dokłada trzeszczący
## lodowiec, tunele, Arkę z The Mimic Crew i Serce Lodowca z Hjaltarem.
## Reszta zasad (Danger, ewakuacja, plecak) jak na łące.

const PEAKS_PICKUPS := 48
const PEAKS_NIGHT_PICKUPS := 14
const PEAKS_BUSHES := 8
## Gruby śnieg: mnożnik prędkości przy pełnym śniegu.
const SNOW_SPEED := 0.75
## Przyczepność na lodzie (1 = normalnie).
const ICE_TRACTION := 0.12

## Ciepłe szczeliny w kotle i krzaki Thermal Peppera w źródłach.
const VENTS := 3
## Cagefrondy na mapę.
const CAGEFRONDS := Vector2i(12, 18)
## Żyły Frost Core w szczelinach lodowca.
const VEINS := Vector2i(6, 10)
const PUFFMITES := 5
## Nagroda za Steamtuska: nasiona (sztuk każdego).
const STEAMTUSK_SEEDS := 3
const PELTS := 2
const PEPPER_BUSHES := Vector2i(3, 5)

var landmarks: PeaksLandmarks
var weather: PeaksWeather
var details: PeaksDetails
var warmth := Warmth.new()
var heat_sources: Array[HeatSource] = []
var vents: Array[EmberVent] = []
var pepper_bushes: Array[PepperBush] = []
var director: SpawnDirector
var cagefronds: Array[Cagefrond] = []
var veins: Array[FrostVein] = []
var steamtusk: Steamtusk
var pride: RimecatPride
var boss_defeated := false
## Etap 2 (poziom II); null na poziomie I.
var stage2: PeaksStage2
var puffmites: Array[Puffmite] = []
var _robot_fact := false
var _cage_hint := false
var _ice_hint := false
var _blizzard_hint := false
var _cold_hint := false
var _frostbite_hint := false
## Mnożnik prędkości od podłoża (śnieg); zimno mnoży się osobno.
var _ground_mult := 1.0

@onready var _terrain: PeaksTerrain = $Level/Terrain
@onready var _mountains: Node3D = $Level/Mountains


func _spawn_world() -> void:
	day_night.frost = 1.0
	day_night.aurora_dir = (_terrain.summit - _terrain.pad_center).normalized()
	_player.floor_snap_length = 0.6
	_player.fall_damage = true
	var pad := _terrain.pad_point()
	_beacon.global_position = pad
	($Level/PlayerSpawn as Node3D).global_position = pad + Vector3(0, 0.3, -1.0)
	landmarks = $Level/Landmarks as PeaksLandmarks
	weather = $Level/Weather as PeaksWeather
	details = $Level/Details as PeaksDetails
	if weather:
		weather.follow(_player)
	_environment.volumetric_fog_enabled = true
	_environment.volumetric_fog_density = 0.0
	_environment.volumetric_fog_albedo = Color(0.85, 0.9, 0.96)
	_environment.volumetric_fog_length = 120.0
	_environment.volumetric_fog_ambient_inject = 0.5
	_environment.volumetric_fog_sky_affect = 0.0
	_environment.volumetric_fog_temporal_reprojection_enabled = true
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(_terrain.level_seed, "pickups")
	for i in PEAKS_PICKUPS:
		_add_pickup(_roll_loot(), _loot_point(rng))
	for i in PEAKS_NIGHT_PICKUPS:
		_add_pickup(_roll_night_loot(), _loot_point(rng))
	# Ulepszenie w kotle na szczycie (w śnieżycy): trzeba wejść szlakiem i znaleźć je w zamieci.
	var buff: Dictionary = BUFFS.pick_random()
	var top := _terrain.arena_point() + Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6))
	if run.level >= 3:  # nie na płycie, która pęka: na brzegu jeziora, naprzeciw wejścia
		var far := _terrain.summit - (_terrain.ramp[0] - _terrain.summit).normalized() * 22.6
		top = Vector3(far.x, 0, far.y)
	top.y = _terrain.mesh_height_at(top.x, top.z)
	_add_pickup({"kind": "artifact", "buff": buff, "color": Color(1.0, 0.8, 0.3)}, top)
	for i in PEAKS_BUSHES:
		var bush := WildBush.new()
		bush.position = _terrain.random_point(rng, 16.0, 0.2, 40.0)
		_level.add_child(bush)
	GameState.add_upgrade(&"peaks_access")  # wpisy Szczytów w bazie danych
	_build_heat()
	_build_pepper_bushes()
	if GameState.has_upgrade(&"insulated_suit"):
		warmth.protection *= Warmth.SUIT
	if run.meal == &"ember_stew":
		warmth.protection *= Warmth.STEW
	(_player.interaction as ExpeditionInteraction).add_food_slot(&"thermal_pepper")
	_build_director()
	_build_cagefronds()
	_build_veins()
	_place_suit_plan()
	_build_steamtusk()
	_build_puffmites()
	if run.level >= 2:
		stage2 = PeaksStage3.new() if run.level >= 3 else PeaksStage2.new()
		stage2.name = "Stage2"
		add_child(stage2)
		stage2.setup(self, _terrain, _player, _level, _hud, day_night, weather, director)
	else:
		_build_pride()


func _ready() -> void:
	add_to_group("peaks_world")  # chill() wołają stwory etapu 3
	super()
	_hud.show_warmth(true)
	_hud.set_warmth(warmth.value)


## Źródła ciepła: Heater Bloomy przy szlaku i w dolinie (ciało do skanowania) i ciepłe szczeliny na obrzeżu kotła.
func _build_heat() -> void:
	for h in _terrain.heaters:
		var src := HeatSource.new()
		src.radius = Warmth.BLOOM_RADIUS * h.z
		src.heat = Warmth.HEAT_BLOOM
		src.aim_height = 0.7 * h.z
		src.position = Vector3(h.x, _terrain.mesh_height_at(h.x, h.y), h.y)
		_level.add_child(src)
		heat_sources.append(src)
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(_terrain.level_seed, "vents")
	var a0 := rng.randf() * TAU
	for k in VENTS:
		var a := a0 + TAU * k / VENTS + rng.randf_range(-0.3, 0.3)
		var d := PeaksTerrain.ARENA_R * rng.randf_range(0.58, 0.7)
		if run.level >= 3:  # na brzegu jeziora, z dala od wejścia
			a = (_terrain.ramp[0] - _terrain.summit).angle() + TAU * (k + 0.75) / (VENTS + 0.5)
			d = 22.6
		var x := _terrain.summit.x + cos(a) * d
		var z := _terrain.summit.y + sin(a) * d
		var vent := EmberVent.new()
		vent.ground = _terrain.mesh_height_at
		vent.position = Vector3(x, _terrain.mesh_height_at(x, z), z)
		_level.add_child(vent)
		vents.append(vent)
		heat_sources.append(vent)


## Dzikie krzaki Thermal Peppera: na brzegach basenów Parujących Źródeł (w ciepłej strefie, nie w wodzie).
func _build_pepper_bushes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(_terrain.level_seed, "peppers")
	var want := rng.randi_range(PEPPER_BUSHES.x, PEPPER_BUSHES.y)
	var pools := _terrain.pools
	for attempt in 200:
		if pepper_bushes.size() >= want or pools.is_empty():
			break
		var pl: Vector4 = pools[rng.randi() % pools.size()]
		var a := rng.randf() * TAU
		var d := pl.z + rng.randf_range(1.8, 3.2)
		var x := pl.x + cos(a) * d
		var z := pl.y + sin(a) * d
		if _terrain.in_springs(x, z) or _terrain.slope_at(x, z) > 0.35:
			continue
		var ok := true
		for other in pepper_bushes:
			if Vector2(other.position.x - x, other.position.z - z).length() < 3.0:
				ok = false
				break
		if not ok:
			continue
		var bush := PepperBush.new()
		bush.pods = rng.randi_range(PepperBush.PODS.x, PepperBush.PODS.y)
		bush.position = Vector3(x, _terrain.mesh_height_at(x, z), z)
		bush.rotation.y = rng.randf() * TAU
		_level.add_child(bush)
		pepper_bushes.append(bush)


## Ciepło na sekundę w punkcie i jego źródło (do bazy danych): najmocniejsze z działających.
func heat_at(p: Vector3) -> Array:
	var best := 0.0
	var from: StringName = &""
	if _terrain.in_springs(p.x, p.z, 4.0):
		best = Warmth.HEAT_SPRING
		from = &"steam_springs"
	for node in get_tree().get_nodes_in_group("heat_source"):  # także żar rzuconego peppera
		var src := node as HeatSource
		if src and src.heat > best and src.warms(p):
			best = src.heat
			from = src.scan_id
	return [best, from]


## Reżyser stworzeń gór: śnieg pęka na grubym śniegu, nic w źródłach, w kotle ani przy lądowisku.
func _build_director() -> void:
	director = SpawnDirector.new()
	director.name = "SpawnDirector"
	add_child(director)
	director.setup(_level, _terrain, _player)
	director.packs = SpawnDirector.PEAKS_PACKS
	director.spot_ok = _spawn_spot_ok
	director.spawner = _snow_burst
	director.add_safe_zone(_terrain.pad_point(), 14.0)
	for pl in _terrain.pools:  # ciepła strefa Parujących Źródeł
		director.add_safe_zone(Vector3(pl.x, 0, pl.y), pl.z + 9.0)


func _spawn_spot_ok(x: float, z: float, pack: Dictionary) -> bool:
	if _terrain.in_arena(x, z, 8.0) or _terrain.in_springs(x, z, 8.0) or _terrain.in_robot(x, z) or _terrain.in_hollow(x, z, 8.0):
		return false
	# Frostskater (etap 2) tylko na lodzie: lodowiec i zamarznięty strumień, nie w szczelinie.
	if pack.get("ice", false):
		var ice := _terrain.ice_at(x, z)
		return ice > 0.5 and ice < 0.9 and _terrain.slope_at(x, z) < 0.3 \
			and _terrain.line_distance("glacier", x, z) < _terrain.glacier_half * 0.7
	if _terrain.snow_at(x, z) < 0.5 or _terrain.ice_at(x, z) > 0.3 or _terrain.slope_at(x, z) > 0.45:
		return false
	# Driftroller tylko na zboczu wyraźnie nad graczem (toczy się w dół, na niego).
	if pack.get("uphill", false):
		return _terrain.mesh_height_at(x, z) > _player.global_position.y + 4.0 and _terrain.slope_at(x, z) > 0.12
	# Gale Piper woli półki nad graczem (z góry widzi i dmucha w dół).
	if pack.get("ledge", false) and _terrain.mesh_height_at(x, z) < _player.global_position.y + 1.5:
		return randf() < 0.25
	return true


func _snow_burst(at: Vector3, pack: Dictionary) -> Node3D:
	var b := SnowBurst.new()
	b.radius = 1.3 if int(pack.get("max", 1)) > 1 else 1.7
	b.ground = _terrain.mesh_height_at
	_level.add_child(b)
	b.global_position = Vector3(at.x, _terrain.mesh_height_at(at.x, at.z), at.z)
	return b


## Cagefrondy: pod śniegiem obok znajdziek (połowa) i na skraju szlaku; nie w źródłach, w kotle ani przy lądowisku.
func _build_cagefronds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(_terrain.level_seed, "cagefronds")
	var want := rng.randi_range(CAGEFRONDS.x, CAGEFRONDS.y)
	var loot: Array = _level.get_children().filter(func(n: Node) -> bool: return n is Pickup and (n as Pickup).kind != "artifact")
	for attempt in 400:
		if cagefronds.size() >= want:
			break
		var at: Vector3
		if attempt % 2 == 0 and not loot.is_empty():
			var p := (loot[rng.randi() % loot.size()] as Node3D).global_position
			var a := rng.randf() * TAU
			at = p + Vector3(cos(a), 0, sin(a)) * rng.randf_range(1.4, 2.2)
		else:
			var tt := rng.randf_range(0.08, 0.92)
			var tp := _terrain.trail_point(tt)
			var tq := _terrain.trail_point(tt + 0.01)
			var side := Vector3(tq.z - tp.z, 0, tp.x - tq.x).normalized()
			at = tp + side * rng.randf_range(1.6, 2.6) * (1.0 if rng.randf() < 0.5 else -1.0)
		if _terrain.in_springs(at.x, at.z, 4.0) or _terrain.in_arena(at.x, at.z, 4.0) or _terrain.near_pad(at.x, at.z, 8.0) \
				or _terrain.slope_at(at.x, at.z) > 0.3 or _terrain.ice_at(at.x, at.z) > 0.3 or _terrain.snow_at(at.x, at.z) < 0.55:
			continue
		var ok := true
		for other in cagefronds:
			if Vector2(other.position.x - at.x, other.position.z - at.z).length() < 6.0:
				ok = false
				break
		if not ok:
			continue
		var cage := Cagefrond.new()
		cage.position = Vector3(at.x, _terrain.mesh_height_at(at.x, at.z) - 0.03, at.z)
		cage.basis = _ground_basis(at, rng.randf() * TAU)  # rozeta leży na zboczu
		cage.ground_height = _terrain.mesh_height_at
		_level.add_child(cage)
		cagefronds.append(cage)


## Baza ustawiona wg normalnej terenu (oś Y wzdłuż normalnej), obrócona wokół niej o `yaw`.
func _ground_basis(at: Vector3, yaw: float) -> Basis:
	var e := 1.0
	var dx := _terrain.mesh_height_at(at.x + e, at.z) - _terrain.mesh_height_at(at.x - e, at.z)
	var dz := _terrain.mesh_height_at(at.x, at.z + e) - _terrain.mesh_height_at(at.x, at.z - e)
	var n := Vector3(-dx, 2.0 * e, -dz).normalized()
	var x := (Basis(Vector3.UP, yaw) * Vector3.RIGHT)
	x = (x - n * n.dot(x)).normalized()
	return Basis(x, n, x.cross(n)).orthonormalized()


## Żyły Frost Core: na dnie szczelin lodowca (co najmniej 8 m od siebie), ściana z kryształami w stronę lodowca.
func _build_veins() -> void:
	var g := _terrain.glacier
	if g.size() < 2:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(_terrain.level_seed, "veins")
	var want := rng.randi_range(VEINS.x, VEINS.y)
	var spots: Array[Vector3] = []
	for i in g.size() - 1:
		var a := g[i]
		var b := g[i + 1]
		var tan := (b - a).normalized()
		var side := Vector2(-tan.y, tan.x)
		var seg := a.distance_to(b)
		var s := 0.0
		while s < seg:
			for off: float in [-8.0, -6.0, -4.0, -2.0, 0.0, 2.0, 4.0, 6.0, 8.0]:
				var p := a + tan * s + side * off
				if _terrain.ice_at(p.x, p.y) < 0.85 or (_terrain.ice3 and _terrain.ice3.blocks(p.x, p.y)):
					continue
				var h := _terrain.mesh_height_at(p.x, p.y)
				var rim := maxf(_terrain.mesh_height_at(p.x + tan.x * 3.0, p.y + tan.y * 3.0), _terrain.mesh_height_at(p.x - tan.x * 3.0, p.y - tan.y * 3.0))
				if rim - h > 1.8:
					spots.append(Vector3(p.x, h, p.y))
			s += 1.5
	for i in range(spots.size() - 1, 0, -1):  # tasowanie z ziarna mapy (Array.shuffle losuje globalnie)
		var j := rng.randi_range(0, i)
		var swap := spots[i]
		spots[i] = spots[j]
		spots[j] = swap
	for p in spots:
		if veins.size() >= want:
			break
		var ok := true
		for v in veins:
			if Vector2(v.position.x - p.x, v.position.z - p.z).length() < 8.0:
				ok = false
				break
		if not ok:
			continue
		var gi := _terrain.glacier_dir(p.x, p.z)
		var vein := FrostVein.new()
		vein.wall_dir = Vector3(gi.x, 0, gi.y) * (1.0 if rng.randf() < 0.5 else -1.0)
		vein.amount = rng.randi_range(1, 2)
		vein.rim_height = 3.6
		vein.position = p
		_level.add_child(vein)
		veins.append(vein)


## Steamtusk w największym basenie Parujących Źródeł.
func _build_steamtusk() -> void:
	var pools := _terrain.pools
	if pools.is_empty():
		return
	var lair: Vector4 = pools[0]
	for pl in pools:
		if pl.z > lair.z:
			lair = pl
	steamtusk = Steamtusk.new()
	steamtusk.name = "Steamtusk"
	steamtusk.ground_height = _terrain.mesh_height_at
	steamtusk.pool_center = Vector3(lair.x, lair.w, lair.y)
	steamtusk.pool_radius = lair.z
	for pl in pools:
		steamtusk.geyser_spots.append(Vector4(pl.x, pl.w, pl.y, pl.z))
	_level.add_child(steamtusk)
	steamtusk.global_position = Vector3(lair.x, _terrain.mesh_height_at(lair.x, lair.y), lair.y)
	steamtusk.rotation.y = atan2(_terrain.pad_center.x - lair.x, _terrain.pad_center.y - lair.y)
	steamtusk.phase_changed.connect(func(_p: int) -> void: _hud.notify("The Steamtusk dives: watch the bubbles"))
	steamtusk.defeated.connect(_on_steamtusk_defeated)


## Pokonany Steamtusk: nasiona obu upraw na brzegu jego basenu.
func _on_steamtusk_defeated() -> void:
	_hud.notify("The Steamtusk is defeated")
	var c := steamtusk.pool_center
	var r := steamtusk.pool_radius + 2.2
	var k := 0
	for item: StringName in [&"seed_heater_bloom", &"seed_thermal_pepper"]:
		var a := 0.6 + k * 0.9
		var at := Vector3(c.x + cos(a) * r, 0, c.z + sin(a) * r)
		at.y = _terrain.mesh_height_at(at.x, at.z) + 0.05
		var entry := Pickup.entry_for(item, STEAMTUSK_SEEDS)
		entry["rare"] = true
		_add_pickup(entry, at)
		k += 1


func _build_puffmites() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(_terrain.level_seed, "puffmites")
	var pools := _terrain.pools
	for i in mini(PUFFMITES, pools.size() * 2):
		var pl: Vector4 = pools[i % pools.size()]
		var p := Puffmite.new()
		p.home = Vector3(pl.x, pl.w, pl.y)
		p.orbit = pl.z * rng.randf_range(0.4, 0.9)
		p.position = p.home + Vector3(p.orbit, 1.2, 0)
		_level.add_child(p)
		puffmites.append(p)


## Stado śnieżnych kocurów w kotle na szczycie (budzi się, gdy gracz wejdzie do kotła).
func _build_pride() -> void:
	pride = RimecatPride.new()
	pride.name = "RimecatPride"
	pride.arena_center = _terrain.arena_point()
	pride.arena_radius = PeaksTerrain.ARENA_R
	pride.ground = _terrain.mesh_height_at
	pride.level = _level
	pride.player = _player
	pride.vents = vents
	pride.weather = weather
	add_child(pride)
	pride.started.connect(func() -> void: _hud.notify("Eyes in the blizzard..."))
	pride.matriarch_entered.connect(func() -> void: _hud.notify("Hoarfrost"))
	pride.defeated.connect(_on_pride_defeated)


## Boss pokonany: nagrody w kotle, etap 2 Szczytów, latarnia ląduje na obrzeżu kotła (ewakuacja od razu).
func _on_pride_defeated() -> void:
	boss_defeated = true
	_hud.notify("Hoarfrost is defeated")
	_hud.notify("Frost Peaks II unlocked")
	GameState.unlock_biome_level(&"peaks", 2)
	var c := _terrain.arena_point()
	if not GameState.has_upgrade(&"plan_ice_pick") and not GameState.has_upgrade(&"ice_pick"):
		_add_pickup(Pickup.plan_entry(&"plan_ice_pick", "Ice Pick"), c + Vector3(0, 0.05, 0))
	for i in PELTS:
		var at := c + Vector3(cos(i * 2.4) * 2.0, 0, sin(i * 2.4) * 2.0)
		at.y = _terrain.mesh_height_at(at.x, at.z) + 0.05
		_add_pickup(Pickup.entry_for(&"rimecat_pelt", 1), at)
	var dir := Vector2(_terrain.pad_center - _terrain.summit).normalized()
	var spot := _terrain.summit + dir * (PeaksTerrain.ARENA_R * 0.55)
	var target := Vector3(spot.x, _terrain.mesh_height_at(spot.x, spot.y), spot.y)
	var tw := create_tween()
	_beacon.global_position = target + Vector3(0, 40, 0)
	tw.tween_property(_beacon, "global_position", target, 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: _hud.notify("The beacon has landed"))


## Pasek życia bossa w walce (stado ważniejsze od Steamtuska); reżyser wtedy nie dosyła stworzeń.
func _update_boss_bar() -> void:
	if stage2:
		var info := stage2.boss_info()
		var fighting := not info.is_empty()
		var mini2 := steamtusk != null and is_instance_valid(steamtusk) and steamtusk.awake()
		if director:
			director.boss_pause = fighting or mini2
		var fights := stage2.fights()
		if mini2:
			fights[&"steamtusk"] = steamtusk.global_position
		_track_fights(fights)
		if fighting:
			_hud.show_boss(info["title"], info["fraction"], run.fight_level)
		elif mini2:
			_hud.show_boss("Steamtusk", steamtusk.health / steamtusk.max_health, run.fight_level)
		elif _hud.boss_visible():
			_hud.hide_boss()
		return
	var boss_fight := pride != null and pride.awake()
	var mini := steamtusk != null and is_instance_valid(steamtusk) and steamtusk.awake()
	if director:
		director.boss_pause = boss_fight or mini
	var fights := {}
	if boss_fight:
		fights[&"pride"] = pride.arena_center
	if mini:
		fights[&"steamtusk"] = steamtusk.global_position
	_track_fights(fights)
	if boss_fight:
		_hud.show_boss(pride.title(), pride.health_fraction(), run.fight_level)
	elif mini:
		_hud.show_boss("Steamtusk", steamtusk.health / steamtusk.max_health, run.fight_level)
	elif _hud.boss_visible():
		_hud.hide_boss()


## Projekt Insulated Suit na dłoni robota (dopóki gracz go nie ma).
func _place_suit_plan() -> void:
	if landmarks == null or GameState.has_upgrade(&"plan_insulated_suit") or GameState.has_upgrade(&"insulated_suit"):
		return
	var palm := landmarks.palm_point()
	if palm != Vector3.INF:
		_add_pickup(Pickup.plan_entry(&"plan_insulated_suit", "Insulated Suit"), palm + Vector3(0, 0.05, 0))


## Robot w bazie danych: wejście na dłoń (najwyższy punkt ramienia).
func _learn_robot() -> void:
	if _robot_fact or landmarks == null:
		return
	var palm := landmarks.palm_point()
	if palm != Vector3.INF and _player.global_position.distance_to(palm) < 3.5:
		_robot_fact = true
		GameState.learn(&"frozen_robot", "climb")


## Złapany w klatkę Cagefronda (podpowiedź raz na wyprawę).
func caged() -> void:
	if not _cage_hint:
		_cage_hint = true
		_hud.notify("Caged! Dash 3x or shoot the bulb")


## Natychmiastowa utrata ciepła (podmuch Gale Pipera, później kocury i klatki Cagefrond).
func chill(amount: float) -> void:
	warmth.chill(amount)
	_hud.set_warmth(warmth.value)


## Thermal Pepper zjedzony z paska (ExpeditionInteraction).
func eat_pepper() -> void:
	warmth.eat_pepper()
	_hud.set_warmth(warmth.value, true)


func warmth_value() -> float:
	return warmth.value


## Ciepło: krok paska i jego skutki (spowolnienie, dłuższy dash, odmrożenie), HUD i podpowiedzi.
func _update_warmth(delta: float) -> void:
	var p := _player.global_position
	var heat := heat_at(p)
	var night := GameState.night_amount(GameState.time_of_day)
	var blizzard := weather.blizzard_amount(p) if weather else 0.0
	var mult := stage2.chill_mult(p) if stage2 else 1.0
	var damage := warmth.tick(delta, night, blizzard, float(heat[0]), mult)
	if damage > 0.0:
		_player.take_damage(damage, Vector3.INF, true)
		if not _frostbite_hint:
			_frostbite_hint = true
			_hud.notify("Frostbite! Find warmth")
	if float(heat[0]) > 0.0 and heat[1] != &"":
		GameState.learn(heat[1], "warm")
	if not _cold_hint and warmth.value < Warmth.SLOW_BELOW:
		_cold_hint = true
		_hud.notify("Cold: find warmth or eat a pepper")
	_player.dash_cooldown_scale = warmth.dash_factor()
	_player.terrain_multiplier = _ground_mult * warmth.speed_factor()
	_hud.set_warmth(warmth.value, float(heat[0]) > 0.0)
	_hud.set_frost(warmth.frost())


## Znajdźka: 70% w dolinie i niższych zboczach, 30% wyżej (półki, przy szlaku); nigdy w pniu ani bryle.
func _loot_point(rng: RandomNumberGenerator) -> Vector3:
	for attempt in 12:
		var high := rng.randf() < 0.3
		var p := _terrain.random_point(rng, 14.0, 0.28, INF if high else 45.0)
		if details and _near_trunk(p, 1.2):
			continue
		return p + Vector3(0, 0.05, 0)
	return _terrain.random_point(rng)


func _near_trunk(p: Vector3, r: float) -> bool:
	for t in details.trunks:
		if Vector2(p.x - t.x, p.z - t.z).length() < t.w + r:
			return true
	return false


func _add_pickup(entry: Dictionary, at: Vector3) -> void:
	var pickup := Pickup.new()
	pickup.setup(entry)
	pickup.position = at
	_level.add_child(pickup)


func _process(delta: float) -> void:
	super._process(delta)
	if _ending:
		return
	var night := GameState.night_amount(GameState.time_of_day)
	if landmarks:
		landmarks.set_night(night)
	if weather:
		weather.set_night(night)
		# Mgła wolumetryczna (śnieżyca) tylko blisko szczytu; z daleka czapę udaje tania kula.
		_environment.volumetric_fog_enabled = weather.near_summit(_player.global_position)
		# Góry tła liczą mgłę same (nie łapie ich mgła wolumetryczna), więc w śnieżycy ich nie rysujemy.
		if _mountains:
			_mountains.visible = weather.blizzard_amount(_player.global_position) < 0.25
	_update_ground()
	_update_warmth(delta)
	_learn_robot()
	_update_boss_bar()
	for v in veins:
		v.set_night(night)


## Czytanie gór pod stopami: gruby śnieg spowalnia (szlak, skała i żwir nie), lód ślizga.
func _update_ground() -> void:
	var p := _player.global_position
	if not _player.is_on_floor():
		return
	var ground := _terrain.mesh_height_at(p.x, p.z)
	var on_terrain := p.y < ground + 0.6
	var snow := _terrain.snow_at(p.x, p.z) if on_terrain else 0.0
	var ice := _terrain.ice_at(p.x, p.z) if on_terrain else 0.0
	_ground_mult = lerpf(1.0, SNOW_SPEED, smoothstep(0.45, 0.9, snow))
	if stage2:
		_ground_mult *= stage2.ground_mult(p)  # zwały lawin
	_player.traction = lerpf(1.0, ICE_TRACTION, smoothstep(0.35, 0.7, ice))
	if stage2 is PeaksStage3:  # tunel, Arka, płyta lodu: bez zasad terenu nad głową
		var footing := (stage2 as PeaksStage3).footing()
		if footing != INF:
			_player.traction = footing
			_ground_mult = stage2.ground_mult(p)
			return
	if not _ice_hint and ice > 0.6:
		_ice_hint = true
		_hud.notify("Ice: slippery")
	if not _blizzard_hint and weather and weather.blizzard_amount(p) > 0.4:
		_blizzard_hint = true
		_hud.notify("Blizzard")


func _apply_level_2() -> void:
	pass  # etap 2 buduje PeaksStage2 w _spawn_world (potrzebuje reżysera i pogody)


func _level_2_hint() -> String:
	return "The glacier is alive: watch the glowing cracks" if run.level >= 3 else "Whiteouts and avalanches: listen to the snow"


## Strzał farmera (ExpeditionInteraction): na poziomie II hałas i trafienia w nawis, drzewa, golemy.
func shot_fired(from: Vector3, to: Vector3, collider: Object) -> void:
	if stage2:
		stage2.shot_fired(from, to, collider)


## Cryo Rifle: strzał w wodę (Serce Lodowca) robi krę. Zwraca true, jeśli pocisk skończył w wodzie.
func cryo_splash(from: Vector3, to: Vector3) -> bool:
	return stage2 is PeaksStage3 and (stage2 as PeaksStage3).cryo_splash(from, to)


## Latarnia ląduje w punkcie (po bossie), ewakuacja od razu.
func land_beacon(target: Vector3) -> void:
	var tw := create_tween()
	_beacon.global_position = target + Vector3(0, 40, 0)
	tw.tween_property(_beacon, "global_position", target, 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: _hud.notify("The beacon has landed"))
