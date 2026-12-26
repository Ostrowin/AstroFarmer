extends "res://scripts/expedition/expedition.gd"
## Wyprawa na Bagna Mgieł, etap 1 „Kraina Pijawek” (w budowie; plan: docs/Bagna_Mgiel_etap1.md).
## Teren losowany przy każdej wyprawie (MarshTerrain): kępy, płycizny, kanały głębokiej wody i stawy,
## Kościany Kurhan ze szkieletem olbrzyma, arena Bogmawa (błotne jezioro, ślady wleczenia).
## Reżyser (SpawnDirector, jak w lesie) wypuszcza stworzenia bagna, które wynurzają się z wody
## (WaterEmergence) poza polem widzenia: Razorwingi z wody, Puffer Frogi na kępach.
## Olbrzymy Mire Titan (MarshTitans): po korzeniach i najniższych konarach da się chodzić (sucho, bez spowolnienia);
## na konarach leżą lepsze znajdźki (nagroda za wspinaczkę po hubach). Blizny i huby świecą nocą.
## Pijawki (zasada etapu 1): łęgi w trzcinowych płyciznach (LeechBed), pijawki płyną ku nogom i przysysają się
## (LeechSwarm: do 5, każda 0,6 Kondycji/s); odpadają na suchym po 3 s, po dashu (jedna) i od Boomshrooma.
## Stilt Shoebille (10, stałe, w płyciznach): dziobią wszystko w zasięgu, strzał je płoszy. Bog Basilisk od reżysera.
## Głębiny: tęczowe kożuchy na głębokiej wodzie (DeepSpot "iron") - przytrzymane E daje Bog Iron; w najgłębszym
## stawie zatopiona skrzynia z reliktem (artefakt).
## Waders (warsztat, projekt na najwyższej hubie jednego olbrzyma, przed dziuplą): płycizna bez spowolnienia,
## pijawki się nie przysysają. Honey Tea (kuchnia): przyssane pijawki odpadają same po 2 s.
## Bonepicker (mini-boss, opcjonalny): gniazdo z kości na zboczu Kościanego Kurhanu (BoneNest); nurkuje z cieniem,
## kradnie z plecaka, w fazie 2 walczy na ziemi. Po pokonaniu gniazdo oddaje łupy (+2-3 znajdźki).
## Bogmaw Elder (boss areny, BogmawElder): zasadzki spod błotnego jeziora, w fazie 2 grzęzawisko (gracz ×0,5 poza
## kępami). Pokonany: etap 2 bagna, nagrody na brzegu, latarnia ląduje przy arenie.
## Woda spowalnia (płycizna 70%, głębia 45%; w głębi farmer brodzi po pierś), mgła leży kocem na wodzie
## (FogVolume z własnym shaderem), nocą ogniki, świetliki i świecące glony na kożuchu.
## Reszta zasad (Przebudzenie, burza, ewakuacja, plecak) jak na łące.

const MARSH_PICKUPS := 45
const MARSH_NIGHT_PICKUPS := 14
const MARSH_BUSHES := 8
## Część znajdziek leży w płyciźnie (na wodzie): ryzyko, bo tam wolniej.
const WATER_LOOT_CHANCE := 0.25
## Spowolnienie w wodzie (mnożnik prędkości gracza).
const SHALLOW_SPEED := 0.7
const DEEP_SPEED := 0.45
## Koc mgły: gęstość w dzień i w nocy.
const MIST_DAY := 0.16
const MIST_NIGHT := 0.3

## Szczegółowość odległych modeli na bagnie (większe = wcześniej uproszczone); przywracana po wyjściu.
const MESH_LOD_THRESHOLD := 2.5

var lights: MarshLights
var mist: FogVolume
## Styl bagna (A / B / C): niebo, mgła, światło, kolory; w wersji debug F6 przełącza.
var mood: MarshMood
var director: SpawnDirector
var titans: MarshTitans
var leeches: LeechSwarm
var leech_beds: Array[LeechBed] = []
var _leech_hint := false
var _gaze_hint := false
var shoebills: Array[StiltShoebill] = []
const SHOEBILLS := 10
var deep_spots: Array[DeepSpot] = []
const IRON_FILMS := Vector2i(6, 10)
## Znajdźki na konarach olbrzymów: jedna rzadka na drzewo.
const TITAN_LOOT := 1
var bonepicker: Bonepicker
var nest: BoneNest
var bogmaw: BogmawElder
var boss_defeated := false
## Spowolnienie w grzęzawisku areny (faza 2 Bogmawa).
const MIRE_SPEED := 0.5
## Znajdźki w gnieździe Bonepickera (oprócz skradzionych rzeczy).
const NEST_LOOT := Vector2i(2, 3)
var _mist_mat: ShaderMaterial
var _saved_lod := 1.0

@onready var _terrain: MarshTerrain = $Level/Terrain


func _spawn_world() -> void:
	day_night.marsh = 1.0
	_apply_render_settings()
	# Nierówny teren: przyklejanie do podłoża przy schodzeniu z kęp.
	_player.floor_snap_length = 0.6
	var pad := _terrain.pad_point()
	_beacon.global_position = pad
	if LandLook.wants_new(&"marsh"):
		LandingPad.dress(_beacon, func() -> bool: return _evac_time >= 0.0).add_trim(["m_grass_tall", "m_bell"])
	($Level/PlayerSpawn as Node3D).global_position = pad + Vector3(0, 0.3, -1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(_terrain.level_seed, "pickups")
	for i in MARSH_PICKUPS:
		_add_pickup(_roll_loot(), _loot_point(rng))
	for i in MARSH_NIGHT_PICKUPS:
		_add_pickup(_roll_night_loot(), _loot_point(rng))
	# Ulepszenie na szczycie Kościanego Kurhanu (widać go z daleka, trzeba przejść bagno).
	var buff: Dictionary = BUFFS.pick_random()
	var top := _terrain.barrow_point()
	_add_pickup({"kind": "artifact", "buff": buff, "color": Color(1.0, 0.8, 0.3)}, top)
	for i in MARSH_BUSHES:
		var bush := WildBush.new()
		bush.position = _terrain.random_point(rng, 16.0)
		_level.add_child(bush)
	lights = $Level/Lights as MarshLights
	if lights:
		lights.follow(_player)
	titans = $Level/Titans as MarshTitans
	if titans:
		for t: Dictionary in titans.titans:
			var tops: Array[Vector3] = t["limb_tops"]
			for k in mini(TITAN_LOOT, tops.size()):
				var entry := _roll_loot()
				entry["rare"] = true
				_add_pickup(entry, tops[rng.randi() % tops.size()])
	_build_mist()
	_build_director()
	_build_leeches()
	_build_shoebills()
	_place_waders_plan()
	_build_deep()
	_build_bonepicker()
	_build_bogmaw()
	mood = MarshMood.new()
	add_child(mood)
	mood.setup(day_night, _environment, _sun, _level, _player, run.level)
	day_night.apply(GameState.time_of_day)


## Pijawki: przyssane do farmera (LeechSwarm) i łęgi w płyciznach (LeechBed).
func _build_leeches() -> void:
	leeches = LeechSwarm.new()
	leeches.name = "Leeches"
	_level.add_child(leeches)
	leeches.setup(_player, _terrain)
	leeches.attached_changed.connect(_on_leeches)
	leeches.immune = GameState.has_upgrade(&"waders")
	_player.set_waders(leeches.immune)  # widać je na farmerze
	if leeches.immune:
		GameState.learn(&"waders", "wade")
	if run.meal == &"honey_tea":
		leeches.self_detach = 2.0
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(_terrain.level_seed, "leeches")
	for bed_info in _terrain.leech_beds:
		var bed := LeechBed.new()
		bed.center = Vector3(bed_info.x, MarshTerrain.WATER_Y, bed_info.y)
		bed.radius = bed_info.z
		bed.count = rng.randi_range(5, 7)
		bed.terrain = _terrain
		bed.swarm = leeches
		_level.add_child(bed)
		leech_beds.append(bed)


## Stilt Shoebille: stoją w płyciznach, co najmniej 20 m od siebie, z dala od lądowiska i areny.
func _build_shoebills() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(_terrain.level_seed, "shoebills")
	for attempt in 400:
		if shoebills.size() >= SHOEBILLS:
			break
		var p := _terrain.random_spot(rng, -0.6, -0.15, 25.0, false)
		if p == Vector3.INF or _terrain.near_root(p.x, p.z, 2.0):
			continue
		var ok := true
		for s in shoebills:
			if Vector2(s.position.x - p.x, s.position.z - p.z).length() < 20.0:
				ok = false
				break
		if not ok:
			continue
		var bird := StiltShoebill.new()
		bird.terrain = _terrain
		bird.position = Vector3(p.x, MarshTerrain.WATER_Y, p.z)
		_level.add_child(bird)
		shoebills.append(bird)


## Projekt Waders leży na najwyższej hubie olbrzyma najbliższego lądowiska, przed dziuplą (dopóki gracz go nie ma).
func _place_waders_plan() -> void:
	if titans == null or titans.titans.is_empty():
		return
	if GameState.has_upgrade(&"plan_waders") or GameState.has_upgrade(&"waders"):
		return
	var pad := _terrain.pad_point()
	var best: Dictionary = titans.titans[0]
	for t: Dictionary in titans.titans:
		if (t["center"] as Vector3).distance_to(pad) < (best["center"] as Vector3).distance_to(pad):
			best = t
	var shelves: Array[Vector3] = best["shelves"]
	if shelves.is_empty():
		return
	var top := shelves[0]
	for s in shelves:
		if s.y > top.y:
			top = s
	_add_pickup(Pickup.plan_entry(&"plan_waders", "Waders"), top + Vector3(0, 0.05, 0))


## Bonepicker i jego gniazdo: na zboczu kurhanu, obok żeber olbrzyma (9 m w bok od kręgosłupa).
func _build_bonepicker() -> void:
	var at := nest_point()
	if at == Vector3.INF:
		return
	nest = BoneNest.new()
	nest.name = "BoneNest"
	_level.add_child(nest)
	nest.global_transform = Transform3D(_slope_basis(at), at - Vector3(0, 0.15, 0))
	bonepicker = Bonepicker.new()
	bonepicker.name = "Bonepicker"
	bonepicker.terrain = _terrain
	bonepicker.nest = nest
	bonepicker.ground_height = marsh_ground
	_level.add_child(bonepicker)
	bonepicker.global_position = nest.seat()
	var pad := _terrain.pad_point()
	bonepicker.rotation.y = atan2(pad.x - at.x, pad.z - at.z)
	bonepicker.stole.connect(func(e: Dictionary) -> void: _hud.notify("Stolen: %s" % PlantCatalog.item_name(e.get("item", &""))))
	bonepicker.dropped_loot.connect(func(e: Dictionary) -> void: _hud.notify("Dropped: %s" % PlantCatalog.item_name(e.get("item", &""))))
	bonepicker.stashed.connect(func(_e: Dictionary) -> void: _hud.notify("Taken to the nest"))
	bonepicker.phase_changed.connect(func(_p: int) -> void: _hud.notify("The Bonepicker lands"))
	bonepicker.killed.connect(_on_bonepicker_killed)


## Bogmaw Elder śpi pod błotnym jeziorem areny (oczy nad błotem na środku).
func _build_bogmaw() -> void:
	if _terrain.arena.z <= 0.0:
		return
	bogmaw = BogmawElder.new()
	bogmaw.name = "BogmawElder"
	bogmaw.terrain = _terrain
	bogmaw.arena_center = Vector3(_terrain.arena.x, BogmawElder.MUD_Y, _terrain.arena.y)
	bogmaw.arena_radius = _terrain.arena.z
	bogmaw.ground_height = marsh_ground
	_level.add_child(bogmaw)
	bogmaw.global_position = bogmaw.arena_center + Vector3(0, BogmawElder.EYES_Y, 0)
	bogmaw.rotation.y = atan2(_terrain.pad_center.x - _terrain.arena.x, _terrain.pad_center.y - _terrain.arena.y)
	bogmaw.phase_changed.connect(func(_p: int) -> void: _hud.notify("The arena turns to mire"))
	bogmaw.defeated.connect(_on_bogmaw_defeated)
	bogmaw.grabbed.connect(func() -> void: _hud.notify("Dash to break free!"))


## Boss pokonany: etap 2 bagna, latarnia przylatuje na brzeg areny (ewakuacja od razu).
func _on_bogmaw_defeated() -> void:
	boss_defeated = true
	run.add_awakening(15.0)
	_hud.notify("The Bogmaw Elder is defeated")
	_hud.notify("Marsh II unlocked")
	var a := Vector2(_terrain.arena.x, _terrain.arena.y)
	var dir := (_terrain.pad_center - a).normalized()
	var spot := a + dir * (_terrain.arena.z + 7.0)
	var target := Vector3(spot.x, marsh_ground(spot.x, spot.y), spot.y)
	var tw := create_tween()
	_beacon.global_position = target + Vector3(0, 40, 0)
	tw.tween_property(_beacon, "global_position", target, 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: _hud.notify("The beacon has landed"))


## Wysokość, na której ląduje rzucone nasiono: na wodzie i na błocie areny pływa po powierzchni.
func surface_y(p: Vector3) -> float:
	if _terrain.in_arena(p.x, p.z):
		return maxf(p.y, BogmawElder.MUD_Y)
	if _terrain.water_depth(p.x, p.z) > 0.0:
		return maxf(p.y, MarshTerrain.WATER_Y)
	return p.y


## Punkt gniazda: na suchym zboczu kurhanu, z boku szkieletu (poza żebrami), losowo z jednej strony.
func nest_point() -> Vector3:
	if _terrain.spine.size() < 2 or _terrain.barrow.z <= 0.0:
		return Vector3.INF
	var s0: Vector2 = _terrain.spine[0]
	var s1: Vector2 = _terrain.spine[1]
	var d := (s1 - s0).normalized()
	var perp := Vector2(-d.y, d.x)
	var first := 1.0 if _terrain.rng.randf() < 0.5 else -1.0
	for side in [first, -first]:
		for t in [0.42, 0.55, 0.3, 0.68]:
			for off in [9.0, 10.5, 8.0, 12.0]:
				var p: Vector2 = s0.lerp(s1, t) + perp * float(side) * float(off)
				if _terrain.water_depth(p.x, p.y) <= 0.0 and _terrain.in_barrow(p.x, p.y, -4.0):
					return Vector3(p.x, _terrain.mesh_height_at(p.x, p.y), p.y)
	return Vector3.INF


## Gniazdo leży na zboczu: oś Y częściowo wzdłuż normalnej terenu.
func _slope_basis(at: Vector3) -> Basis:
	var e := 1.5
	var dx := _terrain.mesh_height_at(at.x + e, at.z) - _terrain.mesh_height_at(at.x - e, at.z)
	var dz := _terrain.mesh_height_at(at.x, at.z + e) - _terrain.mesh_height_at(at.x, at.z - e)
	var n := Vector3(-dx, 2.0 * e, -dz).normalized().lerp(Vector3.UP, 0.3).normalized()
	var x := Vector3.RIGHT - n * n.dot(Vector3.RIGHT)
	x = x.normalized()
	return Basis(x, n, x.cross(n)).orthonormalized()


func _on_bonepicker_killed(_c: ForestCreature) -> void:
	var extra: Array = []
	if nest:
		for i in _terrain.rng.randi_range(NEST_LOOT.x, NEST_LOOT.y):
			extra.append(_roll_loot())
		nest.spill(extra)
	_hud.notify("The Bonepicker is defeated")


## Głębiny: kożuchy z Bog Iron w głębi kanałów i stawów (co najmniej 30 m od siebie) i skrzynia w najgłębszym stawie.
func _build_deep() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(_terrain.level_seed, "deep")
	var want := rng.randi_range(IRON_FILMS.x, IRON_FILMS.y)
	var pools := _terrain.pools.duplicate()
	pools.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.w < b.w)
	if not pools.is_empty():
		var pool: Vector4 = pools[0]
		var crate := DeepSpot.new()
		crate.kind = "crate"
		crate.radius = 2.2
		crate.dig_time = 3.0
		crate.position = Vector3(pool.x, MarshTerrain.WATER_Y, pool.y)
		_level.add_child(crate)
		crate.dug.connect(_on_crate_opened)
		deep_spots.append(crate)
	for attempt in 600:
		if deep_spots.size() >= want + 1:
			break
		var p := _terrain.random_spot(rng, -3.5, -1.2, 25.0, false)
		if p == Vector3.INF or _terrain.near_root(p.x, p.z, 1.0) or _terrain.in_titan(p.x, p.z, 4.0):
			continue
		var ok := true
		for s in deep_spots:
			if Vector2(s.position.x - p.x, s.position.z - p.z).length() < 30.0:
				ok = false
				break
		if not ok:
			continue
		var film := DeepSpot.new()
		film.kind = "iron"
		film.radius = rng.randf_range(2.2, 3.2)
		film.amount = rng.randi_range(1, 2)
		film.position = Vector3(p.x, MarshTerrain.WATER_Y, p.z)
		_level.add_child(film)
		deep_spots.append(film)


## Zatopiona skrzynia otwarta: relikt (artefakt) wypływa na wodę.
func _on_crate_opened(spot: DeepSpot) -> void:
	var buff: Dictionary = BUFFS.pick_random()
	_add_pickup({"kind": "artifact", "buff": buff, "color": Color(1.0, 0.8, 0.3)}, spot.global_position + Vector3(1.2, 0.05, 0))
	_hud.notify("A relic floats up")


func _on_leeches(count: int) -> void:
	if count > 0 and not _leech_hint:
		_leech_hint = true
		_hud.notify("Leeches! Dry ground shakes them off")


## Reżyser stworzeń bagna: wynurzenia z wody, żaby tylko na suchych kępach, nic w arenie.
func _build_director() -> void:
	director = SpawnDirector.new()
	director.name = "SpawnDirector"
	add_child(director)
	director.setup(_level, _terrain, _player, run)
	director.packs = SpawnDirector.MARSH_PACKS
	director.ground = marsh_ground
	director.spot_ok = _spawn_spot_ok
	director.spawner = _emerge
	director.add_safe_zone(_terrain.pad_point(), 14.0)


## Podłoże dla stworzeń: kępa albo tafla wody (żaby pływają, ważki nie schodzą pod wodę).
func marsh_ground(x: float, z: float) -> float:
	return maxf(_terrain.mesh_height_at(x, z), MarshTerrain.WATER_Y)


func _spawn_spot_ok(x: float, z: float, pack: Dictionary) -> bool:
	if _terrain.in_arena(x, z, 8.0):
		return false
	var depth := _terrain.water_depth(x, z)
	if pack.get("land", false):
		return depth <= 0.0 and not _terrain.in_barrow(x, z)
	return depth > 0.15


func _emerge(at: Vector3, pack: Dictionary) -> Node3D:
	var e := WaterEmergence.new()
	e.radius = 1.6 if int(pack.get("max", 1)) > 1 else 2.2
	_level.add_child(e)
	e.global_position = Vector3(at.x, marsh_ground(at.x, at.z), at.z)
	return e


## Znajdźki: większość na kępach, część w płyciźnie (leżą na wodzie).
func _loot_point(rng: RandomNumberGenerator) -> Vector3:
	if rng.randf() < WATER_LOOT_CHANCE:
		var p := _terrain.random_spot(rng, -0.55, -0.05, 14.0, false)
		if p != Vector3.INF:
			return Vector3(p.x, MarshTerrain.WATER_Y + 0.02, p.z)
	return _terrain.random_point(rng)


func _add_pickup(entry: Dictionary, at: Vector3) -> void:
	var pickup := Pickup.new()
	pickup.setup(entry)
	pickup.position = at
	_level.add_child(pickup)


## Koc mgły nad całą mapą: mgła wolumetryczna Godota ograniczona do prostopadłościanu nad wodą.
func _build_mist() -> void:
	_environment.volumetric_fog_enabled = true
	_environment.volumetric_fog_density = 0.002
	_environment.volumetric_fog_albedo = Color(0.85, 0.87, 0.76)
	_environment.volumetric_fog_length = 90.0
	_environment.volumetric_fog_detail_spread = 2.0
	_environment.volumetric_fog_ambient_inject = 0.6
	_environment.volumetric_fog_sky_affect = 0.0
	_environment.volumetric_fog_temporal_reprojection_enabled = true
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.05
	noise.fractal_octaves = 3
	var tex := NoiseTexture3D.new()
	tex.width = 64
	tex.height = 32
	tex.depth = 64
	tex.seamless = true
	tex.noise = noise
	_mist_mat = ShaderMaterial.new()
	_mist_mat.shader = preload("res://art/materials/marsh_mist.gdshader")
	_mist_mat.set_shader_parameter("noise3d", tex)
	mist = FogVolume.new()
	mist.name = "Mist"
	mist.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	mist.size = Vector3(_terrain.half_size * 2.6, 7.0, _terrain.half_size * 2.6)
	mist.position = Vector3(0, 1.5, 0)
	mist.material = _mist_mat
	_level.add_child(mist)
	_update_mist()


func _update_mist() -> void:
	var night := GameState.night_amount(GameState.time_of_day)
	_mist_mat.set_shader_parameter("density", lerpf(MIST_DAY, MIST_NIGHT, night))
	_mist_mat.set_shader_parameter("albedo", Color(0.92, 0.92, 0.8).lerp(Color(0.5, 0.62, 0.72), night))
	_mist_mat.set_shader_parameter("emission", Color(0.05, 0.045, 0.03).lerp(Color(0.03, 0.08, 0.09), night))
	if mood:
		mood.apply_mist(_mist_mat, night)
	if titans:
		titans.set_night(night)


func _process(delta: float) -> void:
	super._process(delta)
	if _ending:
		return
	# Woda spowalnia: płycizna do 70%, głębia (brodzenie po pierś) do 45%.
	var d := _terrain.water_depth(_player.global_position.x, _player.global_position.z)
	if _player.global_position.y > MarshTerrain.WATER_Y + 0.4:
		d = 0.0  # na korzeniu albo konarze olbrzyma: sucho
	_update_boss_bar()
	_learn_titans()
	if not _gaze_hint and _player.slow_left > 0.0:
		for node in get_tree().get_nodes_in_group("forest_creature"):
			if node is BogBasilisk and (node as BogBasilisk).gazing:
				_gaze_hint = true
				_hud.notify("Don't look it in the eyes")
				break
	var shallow := 1.0 if GameState.has_upgrade(&"waders") else SHALLOW_SPEED  # Waders: płycizna bez spowolnienia
	var k := lerpf(1.0, shallow, smoothstep(0.05, 0.35, d))
	_player.terrain_multiplier = lerpf(k, DEEP_SPEED, smoothstep(0.6, 1.0, d))
	# Grzęzawisko (faza 2 Bogmawa): poza kępami ×0,5.
	if bogmaw and is_instance_valid(bogmaw) and bogmaw.mires(_player.global_position):
		_player.terrain_multiplier = minf(_player.terrain_multiplier, MIRE_SPEED)
	if _mist_mat:
		_update_mist()


## Olbrzymy w bazie danych: przejście po korzeniu i wejście na konar.
var _titan_facts := 0


func _learn_titans() -> void:
	if _titan_facts >= 2 or titans == null:
		return
	var p := _player.global_position
	if _titan_facts == 0 and p.y > MarshTerrain.WATER_Y + 0.4 and _terrain.near_root(p.x, p.z, 1.5):
		GameState.learn(&"mire_titan", "root")
		_titan_facts = 1
	if p.y > 15.0:
		GameState.learn(&"mire_titan", "root")
		GameState.learn(&"mire_titan", "climb")
		_titan_facts = 2


## Pasek życia bossa w trakcie walki (Bogmaw Elder ważniejszy od Bonepickera); reżyser wtedy nie dosyła stworzeń.
func _update_boss_bar() -> void:
	var boss_fight := bogmaw != null and is_instance_valid(bogmaw) and bogmaw.awake()
	var mini_fight := bonepicker != null and is_instance_valid(bonepicker) and bonepicker.awake()
	if director:
		director.boss_pause = boss_fight or mini_fight
	if boss_fight:
		_hud.show_boss("Bogmaw Elder", bogmaw.health / bogmaw.max_health)
	elif mini_fight:
		_hud.show_boss("Bonepicker", bonepicker.health / bonepicker.max_health)
	elif _hud.boss_visible():
		_hud.hide_boss()


## Wydajność (pomiar: tests/_marsh_bench.tscn): odległe modele wcześniej przechodzą na uproszczone wersje.
## Ustawienie należy do głównego okna (wspólne dla wszystkich scen), więc wraca po wyjściu z bagna.
func _apply_render_settings() -> void:
	_saved_lod = get_viewport().mesh_lod_threshold
	get_viewport().mesh_lod_threshold = MESH_LOD_THRESHOLD


func _exit_tree() -> void:
	if is_inside_tree():
		get_viewport().mesh_lod_threshold = _saved_lod


## Bagno ma na razie jeden poziom.
func _apply_level_2() -> void:
	pass
