class_name PeaksStage3
extends PeaksStage2
## Etap 3 Mroźnych Szczytów „Noc Polarna” (poziom III, docs/Mrozne_Szczyty_etap3.md). Ta sama góra i zasady etapu 2
## (zamiecie rzadziej, mniej stoków lawinowych, cienki lód, lodospady), bez Doliny i hali, a do tego:
##   - trzeszczący lodowiec (GlacierShift): nowe szczeliny z żyłami, przewracające się seraki, Rimeweavery i sieci,
##   - tunele (IceTunnel) bez wiatru, z Thawborerami; pod lodem krąży Hjaltar (GlacierWyrm),
##   - Arka w Lodowcu (FrozenArk): Ark Alloy, Ark Log, The Mimic Crew (mini-boss): projekt Cryo Rifle,
##   - Serce Lodowca w kotle (IcePlate): Hjaltar (boss, 4 fazy): Hjaltar's Tusk, Wyrm Core, projekt Cryo Pylon, latarnia.
## Korzysta z PeaksStage2 (wyprawa trzyma ten węzeł w polu `stage2`), nadpisuje to, co inne.

const THAWBORER_PACK := {"kind": "thawborer", "cost": 7.0, "min": 1, "max": 2, "weight": 0.8, "ice": true}
const RIMEWEAVER_COST := 8.0
const TUNNEL_BORERS := Vector2i(1, 2)
const SERACS := 16
const ALLOY := Vector2i(6, 8)
const ALLOY_REWARD := 3
const CORES := 2
const ARENA_SERACS := 7

var ice: GlacierIce
var shift: GlacierShift
var tunnels: Array[IceTunnel] = []
var borers: Array[Thawborer] = []
var weavers: Array[Rimeweaver] = []
var wyrm: GlacierWyrm
var ark: FrozenArk
var crew: MimicCrew
var plate: IcePlate
var hjaltar: Hjaltar
var mimic_defeated := false
var hjaltar_defeated := false
## Tunel, w którym jest gracz (-1 = żaden) i czy jest w Arce.
var tunnel := -1
var in_ark := false

var _director: SpawnDirector
var _seracs: Array[FallingSerac] = []
var _indoor := 0.0
var _blink: ColorRect
var _frozen_was := false


func _init() -> void:
	slope_count = Vector2i(2, 3)
	whiteout_gap = Vector2(300.0, 420.0)
	director_rate = 1.45
	director_cap = 16
	extra_packs = [FROSTSKATER_PACK, THAWBORER_PACK]


func setup(exp: Node, t: PeaksTerrain, p: Player, lvl: Node3D, h: ExpeditionHud, dn: DayNight, w: PeaksWeather,
		director: SpawnDirector) -> void:
	ice = t.ice3
	_director = director
	super.setup(exp, t, p, lvl, h, dn, w, director)
	_build_seracs()
	_build_tunnels()
	_build_shift()
	_build_wyrm()
	_build_ark()


# --- Budowa -------------------------------------------------------------------

## Zamiast hali: płyta lodu w kotle, seraki-osłony i Hjaltar pod spodem.
func _build_hall() -> void:
	plate = IcePlate.new()
	plate.name = "IcePlate"
	plate.position = Vector3(terrain.summit.x, terrain.plate_y, terrain.summit.y)
	level.add_child(plate)
	plate.setup(Seeds.derive(terrain.level_seed, "ice_plate"))
	hjaltar = Hjaltar.new()
	hjaltar.name = "Hjaltar"
	hjaltar.plate = plate
	hjaltar.vents = expedition.get("vents")
	hjaltar.ground_height = terrain.mesh_height_at
	level.add_child(hjaltar)
	hjaltar.defeated.connect(_on_hjaltar_defeated)
	hjaltar.phase_changed.connect(func(p: int) -> void:
		hud.notify(["", "", "It crawls out: its breath freezes", "It takes flight: hide behind a serac", "The plate breaks apart!"][p]))
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(terrain.level_seed, "arena_seracs")
	var a0 := rng.randf() * TAU
	for k in ARENA_SERACS:
		var a := a0 + TAU * k / ARENA_SERACS + rng.randf_range(-0.2, 0.2)
		var r := rng.randf_range(8.5, 16.5)
		var at := plate.global_position + Vector3(cos(a) * r, 0, sin(a) * r)
		hjaltar.seracs.append(_add_serac(at, k % 3, rng.randf() * TAU))
		var f := plate.floe_at(at)
		if f:
			f.anchored = true


func _add_serac(at: Vector3, kind: int, yaw: float) -> FallingSerac:
	var s := FallingSerac.new()
	s.kind = kind
	s.ground = terrain.mesh_height_at
	s.position = at - Vector3(0, 0.25, 0)
	s.rotation.y = yaw
	level.add_child(s)
	return s


## Pole seraków w górnej części lodowca i po jednym przy liniach przesunięć.
func _build_seracs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(terrain.level_seed, "seracs3")
	var spots: Array[Vector2] = []
	for ln in ice.lines:
		var mid := ln.a.lerp(ln.b, rng.randf_range(0.2, 0.6))
		var d := (ln.b - ln.a).normalized()
		spots.append(mid + Vector2(-d.y, d.x) * rng.randf_range(5.0, 5.4) * (1.0 if rng.randf() < 0.5 else -1.0))
	var glen := terrain.glacier_s[terrain.glacier_s.size() - 1]
	for attempt in 120:
		var s := rng.randf_range(18.0, glen * 0.5)
		spots.append(ice.gp(s, rng.randf_range(-1.0, 1.0) * (terrain.glacier_half_at(s) - 3.0)))
	for p in spots:
		if _seracs.size() >= SERACS:
			break
		if _serac_spot(p):
			_seracs.append(_add_serac(Vector3(p.x, terrain.mesh_height_at(p.x, p.y), p.y), rng.randi() % 3, rng.randf() * TAU))


func _serac_spot(p: Vector2) -> bool:
	if terrain.slope_at(p.x, p.y) > 0.4 or terrain.in_arena(p.x, p.y, 8.0) or p.distance_to(Vector2(ice.ark.x, ice.ark.y)) < 14.0:
		return false
	for ln in ice.lines:
		if ln.near(p).x < 4.6:
			return false
	for w in ice.windows:
		if p.distance_to(w["c"]) < 10.0:
			return false
	for tn in ice.tunnels:
		var q := tn.near(p)
		if p.distance_to(tn.pts[0]) < 10.5 or (q.x < 9.0 and q.y > tn.portal - 4.0):
			return false
	for s in _seracs:
		if Vector2(s.position.x, s.position.z).distance_to(p) < 5.0:
			return false
	return true


func _build_tunnels() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(terrain.level_seed, "tunnels")
	for k in ice.tunnels.size():
		var tn := ice.tunnels[k]
		var node := IceTunnel.new()
		node.name = "Tunnel%d" % k
		node.tunnel = tn
		node.ground = ice.top_at
		node.floor_material = (terrain.get_node("Mesh") as MeshInstance3D).material_override
		node.seed_value = Seeds.derive(terrain.level_seed, "tunnel", k)
		level.add_child(node)
		tunnels.append(node)
		(expedition.get("veins") as Array).append_array(node.veins)
		for j in rng.randi_range(TUNNEL_BORERS.x, TUNNEL_BORERS.y):
			var b := Thawborer.new()
			b.name = "TunnelBorer%d_%d" % [k, j]
			b.ground_height = func(x: float, z: float) -> float: return tn.point(tn.near(Vector2(x, z)).y).y + 0.05
			b.allowed = func(p: Vector3) -> bool:
				var q := tn.near(Vector2(p.x, p.z))
				return q.x < 2.4 and q.y > 5.0 and q.y < tn.portal - 2.0
			b.can_hunt = func(_p: Player) -> bool: return tunnel == k
			b.position = tn.point(lerpf(9.0, tn.portal - 4.0, (j + rng.randf()) / 2.0))
			level.add_child(b)
			borers.append(b)


func _build_shift() -> void:
	shift = GlacierShift.new()
	shift.name = "GlacierShift"
	level.add_child(shift)
	shift.setup(ice, terrain.mesh_height_at, player, Seeds.derive(terrain.level_seed, "shift"))
	shift.seracs = _seracs
	shift.cued.connect(func(_l: Array[int]) -> void:
		hud.notify("The glacier groans...")
		GameState.learn(&"glacier_shift", "cue"))
	shift.opened.connect(_on_line_opened)


func _build_wyrm() -> void:
	wyrm = GlacierWyrm.new()
	wyrm.name = "GlacierWyrm"
	wyrm.ice = ice
	wyrm.tunnels = tunnels
	wyrm.player = player
	level.add_child(wyrm)
	wyrm.cued.connect(func(k: int) -> void:
		if k == tunnel:
			hud.notify("Something is coming: find a niche!"))


func _build_ark() -> void:
	if ice.ark.z <= 0.0:
		return
	ark = FrozenArk.new()
	ark.name = "FrozenArk"
	var at := Vector3(ice.ark.x, 0, ice.ark.y)
	at.y = terrain.mesh_height_at(at.x, at.z) - 0.15
	# Wyrwa (-X modelu) w stronę lodowca, dziób (+Z) wzdłuż lodowca i w lód; po której stronie lodowca stoi Arka,
	# rozstrzyga, czy dziób patrzy w górę, czy w dół (model nie jest lustrzany).
	var x := -Vector3(ice.ark_out.x, 0, ice.ark_out.y).normalized()
	var bow := x.cross(Vector3.UP).normalized()
	var pitch := atan(terrain.ark_slope) - 0.16
	var z := (bow * cos(pitch) + Vector3.UP * sin(pitch)).normalized()
	ark.transform = Transform3D(Basis(x, z.cross(x).normalized(), z).orthonormalized(), at)
	level.add_child(ark)
	ark.entered.connect(_on_ark_entered)
	ark.left.connect(func() -> void: hud.set_whiteout(0.0, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(terrain.level_seed, "ark_loot")
	var spots: Array[Vector3] = [Vector3(0, 0, 23.0), Vector3(2.5, 0, 21.0), Vector3(-2.5, 0, 1.0), Vector3(2.0, 0, -2.5), Vector3(-25.0, 0, 2.5),
		Vector3(24.0, 0, 5.0), Vector3(30.5, 0, 0.5), FrozenArk.ring_point(140, 12.5), FrozenArk.ring_point(235, 11.5), FrozenArk.ring_point(30, 12.6)]
	for i in range(spots.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := spots[i]
		spots[i] = spots[j]
		spots[j] = tmp
	for k in rng.randi_range(ALLOY.x, ALLOY.y):
		expedition.call("_add_pickup", Pickup.entry_for(&"ark_alloy", 1), ark.from_inside(spots[k] + Vector3(0, 0.05, 0)))
	var pages: Array[Vector3] = [Vector3(-24.5, 0, -1.5), Vector3(-1.5, 0, 24.0), Vector3(0.0, 0, 3.0)]
	for k in pages.size():
		expedition.call("_add_pickup", _page(k + 1), ark.from_inside(pages[k] + Vector3(0, 0.05, 0)))
	crew = MimicCrew.new()
	crew.name = "MimicCrew"
	add_child(crew)
	crew.setup(ark, player)
	crew.chill = func(amount: float) -> void: expedition.call("chill", amount)
	crew.woke.connect(func() -> void: hud.notify("They move when you move. Scan them [Q]"))
	crew.phase_changed.connect(func(_p: int) -> void: hud.notify("The core flees to the reactor hall"))
	crew.defeated.connect(_on_mimic_defeated)


## Strona dziennika Arki (tekst pisze autor, na razie znaki zapytania w bazie danych).
static func _page(k: int) -> Dictionary:
	var e := Pickup.entry_for(&"ark_log", 1)
	e["how"] = ["page_one", "page_two", "page_three", "page_four"][k - 1]
	return e


# --- Zdarzenia ----------------------------------------------------------------

## Nowa szczelina: 1-2 żyły Frost Core na dnie i Rimeweavery, które ją zasnują.
func _on_line_opened(k: int) -> void:
	var ln := ice.lines[k]
	var d2 := (ln.b - ln.a).normalized()
	var across := Vector3(-d2.y, 0, d2.x)
	GameState.learn(&"glacier_shift", "open")
	for j in randi_range(1, 2):
		var q := ln.a + d2 * (1.6 + 4.5 * j)
		var v := FrostVein.new()
		v.ramp = false
		v.amount = randi_range(1, 2)
		v.wall_dir = across * (1.0 if j % 2 else -1.0)
		v.position = Vector3(q.x, terrain.mesh_height_at(q.x, q.y), q.y)
		level.add_child(v)
		(expedition.get("veins") as Array).append(v)
	var places: Array[Transform3D] = []
	for dist: float in [3.2, 8.4]:
		var q := ln.a + d2 * dist
		var s2 := Vector2(across.x, across.z) * 4.6  # za wyciętymi węzłami siatki: prawdziwy brzeg
		var ya := terrain.mesh_height_at(q.x + s2.x, q.y + s2.y)
		var yb := terrain.mesh_height_at(q.x - s2.x, q.y - s2.y)
		var z := (across * 9.2 + Vector3(0, clampf(ya - yb, -6.0, 6.0), 0)).normalized()
		var x := Vector3.UP.cross(z).normalized()
		places.append(Transform3D(Basis(x, z.cross(x), z), Vector3(q.x, (ya + yb) * 0.5 + 0.05, q.y)))
	weavers = weavers.filter(func(w: Variant) -> bool: return is_instance_valid(w) and not w.dead)
	while weavers.size() < clampi(shift.shifts, 1, 2):
		var w := Rimeweaver.new()
		w.name = "Rimeweaver"
		w.ground_height = terrain.mesh_height_at
		w.director_cost = RIMEWEAVER_COST
		level.add_child(w)
		var a := randf() * TAU
		w.global_position = places[0].origin + Vector3(cos(a) * 26.0, 14.0, sin(a) * 26.0)
		weavers.append(w)
	weavers[k % weavers.size()].weave(places)


func _on_spawned(creatures: Array) -> void:
	super._on_spawned(creatures)
	for c in creatures:
		if c is Thawborer:
			(c as Thawborer).allowed = func(p: Vector3) -> bool:
				var i := terrain.ice_at(p.x, p.z)
				return i > 0.3 and i < 0.95 and not terrain.in_arena(p.x, p.z, 6.0)
			(c as Thawborer).can_hunt = func(p: Player) -> bool:
				return tunnel < 0 and not in_ark and terrain.ice_at(p.global_position.x, p.global_position.z) > 0.3


func shot_fired(from: Vector3, to: Vector3, collider: Object) -> void:
	if in_ark:
		crew.shot_fired(from, to, collider)
	elif tunnel < 0:
		super.shot_fired(from, to, collider)


## Cryo Rifle: strzał w wodę jeziora robi małą krę. Zwraca true, jeśli pocisk skończył w wodzie.
func cryo_splash(from: Vector3, to: Vector3) -> bool:
	var at := plate.water_hit(from, to)
	if at == Vector3.INF:
		return false
	plate.cryo_floe(at)
	GameState.learn(&"cryo_rifle", "floe")
	return true


# --- Co klatkę ------------------------------------------------------------------

func _process(delta: float) -> void:
	if player == null:
		return
	_update_place(delta)
	super._process(delta)
	for w in weavers:
		if is_instance_valid(w) and w.binding:
			expedition.call("chill", Rimeweaver.BIND_CHILL * delta)
			_hint("bind", "Bound! Dash to break free")
	for web in get_tree().get_nodes_in_group("rime_web"):
		if (web as RimeWeb).stuck:
			_hint("stick", "Stuck! Dash")
	if wyrm and wyrm.seen_through_window(player.global_position):
		GameState.learn(&"hjaltar", "window")
	var blind := 0.0
	if crew and in_ark:
		blind = crew.cloud * 0.6
	if _update_frozen():
		blind = 0.35
	if blind > 0.0:
		hud.set_whiteout(0.0, blind)


## Gdzie jest gracz: tunel, Arka, na zewnątrz. Reżyser nie dosyła pod lód, w środku ciemniej i bez śniegu.
func _update_place(delta: float) -> void:
	var p := player.global_position
	if not in_ark and p.y < terrain.mesh_height_at(p.x, p.z) - 30.0:  # zabezpieczenie: pod lodem nie ma dna świata
		player.global_position = terrain.surface_point(p.x, p.z) + Vector3(0, 0.6, 0)
		player.velocity = Vector3.ZERO
		player.reset_fall()
		return
	if ark and not ark.inside and ark.at_breach(p):
		_travel(ark.from_inside(FrozenArk.ENTRY), PI)
		ark.enter()
	elif ark and ark.inside and ark.to_inside(p).z < FrozenArk.EXIT_Z:
		var out := ark.outside_point()
		out.y = terrain.mesh_height_at(out.x, out.z) + 0.4
		var d := out - ark.global_position
		_travel(out, atan2(-d.x, -d.z))
		ark.leave()
	var was_in := in_ark
	in_ark = ark != null and ark.inside
	var at := {} if in_ark else ice.tunnel_at(player.global_position)
	var was := tunnel
	tunnel = -1 if at.is_empty() else int(at["k"])
	if tunnel >= 0:
		if float(at["f"]) < 4.0:
			player.reset_fall()  # zaspa pod otworem
		if was < 0:
			GameState.learn(&"ice_tunnel", "enter")
		if ice.in_niche(player.global_position):
			GameState.learn(&"ice_tunnel", "niche")
	_director.enabled = not in_ark and tunnel < 0
	var want := 1.0 if in_ark else (0.45 if tunnel >= 0 else 0.0)
	_indoor = want if in_ark != was_in else move_toward(_indoor, want, 1.5 * delta)
	if day_night:
		day_night.indoor = _indoor
	if weather:
		weather.indoor = in_ark or tunnel >= 0


func _travel(to: Vector3, yaw: float) -> void:
	player.global_position = to
	player.velocity = Vector3.ZERO
	player.push_velocity = Vector3.ZERO
	player.reset_fall()
	(player.get_node("CameraPivot") as Node3D).rotation.y = yaw
	if _blink == null:
		_blink = ColorRect.new()
		_blink.name = "Blink"
		_blink.color = Color(0.02, 0.03, 0.05, 1.0)
		_blink.set_anchors_preset(Control.PRESET_FULL_RECT)
		_blink.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.add_child(_blink)
	_blink.modulate.a = 1.0
	create_tween().tween_property(_blink, "modulate:a", 0.0, 0.7)


func _on_ark_entered() -> void:
	_hint("ark", "The Frozen Ark")
	GameState.learn(&"frozen_ark", "enter")
	# Stwory z powierzchni nie czekają nad głową.
	for c in _director.alive.duplicate():
		if is_instance_valid(c):
			_director.credits += c.director_cost * 0.5
			c.queue_free()
	_director.alive.clear()


## Oddech Hjaltara zamraża farmera na 1 s (dash uwalnia).
func _update_frozen() -> bool:
	if hjaltar == null or not is_instance_valid(hjaltar):
		return false
	if hjaltar.player_frozen <= 0.0:
		return false
	if player.is_dashing():
		hjaltar.player_frozen = 0.0
		player.slow_left = 0.01
		return false
	player.slow(0.02, 0.15)
	_hint("frozen", "Frozen! Dash")
	return true


func shelter_amount(p: Vector3) -> float:
	if in_ark or tunnel >= 0 or terrain.in_arena(p.x, p.z, 2.0):
		return 1.0
	return super.shelter_amount(p)


func chill_mult(p: Vector3) -> float:
	return FrozenArk.CHILL if in_ark else super.chill_mult(p)


func ground_mult(p: Vector3) -> float:
	var m := 1.0 if in_ark or tunnel >= 0 else super.ground_mult(p)
	for web in get_tree().get_nodes_in_group("rime_web"):
		if (web as RimeWeb).supports(p):
			m *= RimeWeb.SLOW
	return m


## Przyczepność tam, gdzie nie działają zasady terenu (tunel, Arka, płyta lodu). INF = zwykły teren.
func footing() -> float:
	for web in get_tree().get_nodes_in_group("rime_web"):
		if (web as RimeWeb).supports(player.global_position):
			return 1.0
	if in_ark:
		return 1.0
	if tunnel >= 0:
		return 0.75
	if terrain.in_arena(player.global_position.x, player.global_position.z, -2.0):
		return 0.3
	return INF


# --- Bossowie -------------------------------------------------------------------

func _update_bosses(_delta: float) -> void:
	if hjaltar and is_instance_valid(hjaltar) and hjaltar.state == Hjaltar.State.SLEEP and not hjaltar_defeated:
		if plate.contains(player.global_position, -1.5) and absf(player.global_position.y - plate.global_position.y) < 3.0:
			hjaltar.wake()
			wyrm.enabled = false
			hud.notify("Hjaltar, the Glacier Wyrm")
			GameState.learn(&"glacier_heart", "enter")


func boss_info() -> Dictionary:
	if hjaltar and is_instance_valid(hjaltar) and hjaltar.awake():
		return {"title": "Hjaltar, the Glacier Wyrm", "fraction": hjaltar.health / hjaltar.max_health}
	if crew and in_ark and crew.awake():
		return {"title": "The Mimic Crew", "fraction": crew.fraction()}
	return {}


func fights() -> Dictionary:
	var out := {}
	if hjaltar and is_instance_valid(hjaltar) and hjaltar.awake():
		out[&"hjaltar"] = plate.global_position
	if crew and crew.awake():  # załoga walczy tylko w Arce
		out[&"mimic_crew"] = player.global_position if in_ark else Vector3.INF
	return out


func _on_mimic_defeated(at: Vector3) -> void:
	mimic_defeated = true
	hud.notify("The Mimic Crew falls silent")
	var c := ark.to_inside(at)
	c.y = 0.05
	if not GameState.has_upgrade(&"plan_cryo_rifle") and not GameState.has_upgrade(&"cryo_rifle"):
		expedition.call("_add_pickup", Pickup.plan_entry(&"plan_cryo_rifle", "Cryo Rifle"), ark.from_inside(c))
	var d := (FrozenArk.REACTOR_ROOM + Vector3(-2.0, 0.05, 0) - c).normalized()
	expedition.call("_add_pickup", Pickup.entry_for(&"ark_alloy", ALLOY_REWARD), ark.from_inside(c + d * 1.6))
	expedition.call("_add_pickup", _page(4), ark.from_inside(c + d.rotated(Vector3.UP, 1.2) * 1.6))


func _on_hjaltar_defeated(_at: Vector3) -> void:
	hjaltar_defeated = true
	expedition.set("boss_defeated", true)
	hud.notify("Hjaltar sinks into the deep")
	plate.freeze_over()
	var c := plate.global_position
	# Nagrody na zamarzniętym jeziorze przy końcu szlaku, latarnia obok.
	var r := (terrain.ramp[0] - terrain.summit).normalized()
	var items: Array[Dictionary] = [Pickup.entry_for(&"hjaltar_tusk", 1), Pickup.entry_for(&"wyrm_core", CORES)]
	if not GameState.has_upgrade(&"plan_cryo_pylon"):
		items.append(Pickup.plan_entry(&"plan_cryo_pylon", "Cryo Pylon"))
	for k in items.size():
		var d := r.rotated(0.35 * (k - 1)) * (GlacierIce.PLATE_R - 4.0)
		expedition.call("_add_pickup", items[k], c + Vector3(d.x, 0.12, d.y))
	var b := r.rotated(0.9) * (GlacierIce.PLATE_R - 6.0)
	expedition.call("land_beacon", c + Vector3(b.x, 0.05, b.y))
