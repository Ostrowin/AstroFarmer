class_name CombatWeapons
extends Node
## Bronie i zasady walki na arenie testowej (węzeł Interaction gracza). LPM: strzał (Thorn Lance: przytrzymaj i puść),
## PPM: luneta (Longshot), 1-7 i kółko: zmiana broni, E: „zbiór” osłabionego wroga (zasada Harvest).
## Każde trafienie przechodzi przez hit(), więc zasady, błysk, odrzut i rozpad działają tak samo dla każdej broni.

signal weapon_changed
signal hit_landed(amount: float, killed: bool, at: Vector3)
signal rule_fired(text: String)

const RAY_MASK := 1 | 4
const TARGET_MASK := 4
const ENEMY_GROUPS: Array[StringName] = [&"forest_creature", &"creature", &"critter"]
const PEAKS_KINDS: Array[StringName] = [&"shardskipper", &"rimecat", &"frostskater", &"hoarfrost"]

var tuning: CombatTuning
## Czyste wywołanie zatrzymania i wstrząsu: ustawia arena (HUD i kamera).
var feel: CombatFeel
var charge := 0.0
var combo := 0
var flow := 0
## Wróg, którego głowa jest teraz pod celownikiem lunety, i czy ostatnie trafienie było krytyczne.
var head_target: Node3D
var last_crit := false
## Luneta włączona z kodu (testy i zrzuty).
var hold_scope := false

var _cooldown := 0.0
var _combo_time := 0.0
var _flow_time := 0.0
var _empower := 0.0
var _heads_shown := false
## Osłabienie (Stagger): id stworzenia -> ostatnio zadane obrażenia.
var _poise := {}
var _target := {}

@onready var _player: CombatPlayer = get_parent()


func _ready() -> void:
	tuning = _player.tuning
	_player.slammed.connect(_on_slam)
	_player.dodged.connect(_on_dodge)


func _physics_process(delta: float) -> void:
	_cooldown -= delta
	_empower = maxf(0.0, _empower - delta)
	_combo_time -= delta
	if _combo_time <= 0.0:
		combo = 0
	_flow_time -= delta
	if _flow_time <= 0.0:
		flow = 0
	for id in _poise.keys():
		_poise[id] -= delta * 6.0
		if _poise[id] <= 0.0:
			_poise.erase(id)
	_target = _aim_ray(90.0)
	var aimed := shot_ray(_player.camera.global_position, -_player.camera.global_basis.z, 90.0)
	if aimed["crit"]:
		_target = {"position": aimed["at"], "collider": aimed["enemy"]}
	_mark_ripe()
	var can := _player.input_enabled and _player.is_mouse_captured()
	_tick_scope(hold_scope or (can and Input.is_action_pressed("use_offhand")))
	if not can:
		charge = 0.0
		return
	var held := Input.is_action_pressed("use_tool")
	if tuning.weapon == &"lance":
		if held and _cooldown <= 0.0:
			charge = minf(1.0, charge + delta / tuning.weapon_value("charge"))
			_player.stop_sprint()
			_player._aim_time = 0.3
		elif charge > 0.0:
			fire()
	elif held and _cooldown <= 0.0:
		fire()


func _unhandled_input(event: InputEvent) -> void:
	if not _player.is_mouse_captured():
		return
	var ids := CombatTuning.WEAPONS.keys()
	for i in ids.size():
		if event.is_action_pressed("slot_%d" % (i + 1)):
			select(ids[i])
			return
	if event.is_action_pressed("hotbar_next"):
		select(ids[posmod(ids.find(tuning.weapon) + 1, ids.size())])
	elif event.is_action_pressed("hotbar_prev"):
		select(ids[posmod(ids.find(tuning.weapon) - 1, ids.size())])
	elif event.is_action_pressed("interact"):
		harvest()


func select(id: StringName) -> void:
	tuning.weapon = id
	charge = 0.0
	_cooldown = 0.15
	weapon_changed.emit()


# --- Strzał ----------------------------------------------------------------------

func fire() -> void:
	var interval := tuning.weapon_value("interval")
	if tuning.rule_on(&"flow"):
		interval /= 1.0 + flow * tuning.value("rule", &"flow", "rate")
	_cooldown = interval
	_player.stop_sprint()
	match tuning.weapon:
		&"pistol":
			_player.play_shoot()
			_hitscan(aim_dir(), tuning.weapon_value("damage"), Color(1, 0.9, 0.45, 0.9))
			Sfx.play(&"shot", muzzle())
		&"scatter":
			_scatter()
		&"lance":
			_lance()
		&"lobber":
			_lob()
		&"arc":
			_arc()
		&"sickle":
			_sickle()
		&"longshot":
			if not _longshot():
				return
	var recoil := tuning.weapon_value("recoil")
	if recoil > 0.0:
		# W powietrzu odrzut niesie gracza, na ziemi tylko lekko cofa.
		var back := -aim_dir() * recoil
		if not _player.is_on_floor():
			_player.velocity += back
		else:
			_player.push(back * 0.35)
		_shake(recoil * 0.06)


func muzzle() -> Vector3:
	return _player.global_position + Vector3(0, 1.25, 0) + _player.camera.global_basis.x * 0.35


## Kierunek z lufy do punktu pod celownikiem.
func aim_dir() -> Vector3:
	var cam := _player.camera
	var to: Vector3 = _target.get("position", cam.global_position - cam.global_basis.z * 60.0)
	var dir := to - muzzle()
	# Punkt tuż przed kamerą albo za lufą: strzał prosto przed siebie.
	if dir.length() < 1.0 or dir.dot(-cam.global_basis.z) <= 0.0:
		return -cam.global_basis.z
	return dir.normalized()


func _aim_ray(reach: float) -> Dictionary:
	var cam := _player.camera
	return _ray(cam.global_position, cam.global_position - cam.global_basis.z * reach)


func _ray(from: Vector3, to: Vector3, skip: Array[RID] = []) -> Dictionary:
	var exclude: Array[RID] = [_player.get_rid()]
	exclude.append_array(skip)
	return _player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, RAY_MASK, exclude))


func _hitscan(dir: Vector3, amount: float, color: Color) -> void:
	var from := muzzle()
	var shot := shot_ray(from, dir, tuning.weapon_value("range"))
	Effects.beam(_world(), from, shot["at"], color)
	if shot["enemy"]:
		hit(shot["enemy"], amount, shot["at"], from, shot["crit"])
	elif shot["hit"]:
		Effects.burst(_world(), shot["at"], Color(0.9, 0.85, 0.7), 4)


func _scatter() -> void:
	_player.play_shoot()
	Sfx.play(&"shot", muzzle(), 0.15)
	Sfx.play(&"throw", muzzle())
	var base := aim_dir()
	var spread := deg_to_rad(tuning.weapon_value("spread"))
	var right := base.cross(Vector3.UP).normalized()
	var up := right.cross(base)
	var total := {}
	var from := muzzle()
	var reach := tuning.weapon_value("range")
	for i in int(tuning.weapon_value("pellets")):
		var a := randf() * TAU
		var r := sqrt(randf()) * spread
		var dir := (base + (right * cos(a) + up * sin(a)) * tan(r)).normalized()
		var shot := shot_ray(from, dir, reach)
		var end: Vector3 = shot["at"]
		Effects.beam(_world(), from, end, Color(0.95, 0.75, 0.35, 0.5))
		var target: Node3D = shot["enemy"]
		if target:
			# Nasiona słabną z odległością: pełna siła do połowy zasięgu.
			var k := clampf(2.0 - 2.0 * from.distance_to(end) / reach, 0.3, 1.0)
			if not total.has(target):
				total[target] = [0.0, end, false]
			total[target][0] += tuning.weapon_value("damage") * k * (tuning.weapon_value("critical") if shot["crit"] else 1.0)
			total[target][2] = total[target][2] or shot["crit"]
	for target: Object in total:
		last_crit = total[target][2]
		hit(target, total[target][0], total[target][1], from)


## Ładowana: im dłużej trzymana, tym mocniej; przebija wszystkie cele do ściany.
func _lance() -> void:
	var power := charge
	charge = 0.0
	_player.play_shoot()
	Sfx.play(&"shot", muzzle())
	Sfx.play(&"snap", muzzle())
	var from := muzzle()
	var dir := aim_dir()
	var to := from + dir * tuning.weapon_value("range")
	var skip: Array[RID] = []
	var hits := []
	for i in 12:
		var shot := shot_ray(from, dir, tuning.weapon_value("range"), skip)
		if shot["enemy"] == null:
			to = shot["at"]
			break
		hits.append(shot)
		skip.append((shot["enemy"] as CollisionObject3D).get_rid())
	Effects.beam(_world(), from, to, Color(1.0, 0.5, 0.2, 0.4 + 0.6 * power))
	if power >= 1.0:
		Effects.beam(_world(), from, to, Color(1.0, 0.85, 0.6, 1.0))
		_shake(0.5)
	for h: Dictionary in hits:
		hit(h["enemy"], tuning.weapon_value("damage") * lerpf(0.2, 1.0, power * power), h["at"], from, h["crit"])


func _lob() -> void:
	_player.play_shoot()
	Sfx.play(&"throw", muzzle())
	var pod := LobbedPod.new()
	pod.weapons = self
	pod.damage = tuning.weapon_value("damage")
	pod.radius = tuning.weapon_value("radius")
	pod.velocity = (aim_dir() + Vector3(0, 0.18, 0)).normalized() * tuning.weapon_value("arc_speed")
	pod.skip = _player.get_rid()
	_world().add_child(pod)
	pod.global_position = muzzle()


## Prąd: łapie cel najbliżej celownika (bez celowania co do piksela) i przeskakuje na następne.
func _arc() -> void:
	_player.play_shoot()
	var from := muzzle()
	var dir := aim_dir()
	var best: Node3D = null
	var best_score := 0.86
	for e in enemies():
		var to := _center(e) - from
		if to.length() > tuning.weapon_value("range") or not _sees(from, e):
			continue
		var score := to.normalized().dot(dir)
		if score > best_score:
			best_score = score
			best = e
	if best == null:
		_spark(from, from + dir * 2.5)
		return
	Sfx.play(&"stun", from, 0.2)
	var done: Array[Node3D] = []
	var at := from
	var amount := tuning.weapon_value("damage")
	while best and done.size() < int(tuning.weapon_value("chains")):
		var c := _center(best)
		_spark(at, c)
		done.append(best)
		at = c
		var target := best
		best = null
		var near := tuning.weapon_value("chain_range")
		for e in enemies():
			if e in done:
				continue
			var d := _center(e).distance_to(at)
			if d < near:
				near = d
				best = e
		hit(target, amount, c, from)
		amount *= 0.75


## Łamana iskra.
func _spark(a: Vector3, b: Vector3) -> void:
	var p := a
	var n := clampi(int(a.distance_to(b) / 1.2), 2, 8)
	for i in n:
		var q := a.lerp(b, float(i + 1) / n)
		if i < n - 1:
			q += Vector3(randf_range(-0.25, 0.25), randf_range(-0.25, 0.25), randf_range(-0.25, 0.25))
		Effects.beam(_world(), p, q, Color(0.5, 0.9, 1.0, 0.95))
		p = q


func _sickle() -> void:
	combo = combo % 3 + 1
	_combo_time = tuning.weapon_value("interval") + 0.5
	_player.play_slash(combo)
	Sfx.play(&"throw", muzzle(), 0.12)
	var dir := -_player.camera.global_basis.z
	var flat := Vector3(dir.x, 0.0, dir.z).normalized()
	_player.push(flat * tuning.weapon_value("lunge"))
	var last := combo == 3
	var amount := tuning.weapon_value("damage") * (tuning.weapon_value("finisher") if last else 1.0)
	var reach := tuning.weapon_value("range") * (1.2 if last else 1.0)
	var half := deg_to_rad(tuning.weapon_value("width") * (1.4 if last else 1.0)) * 0.5
	var origin := _player.global_position + Vector3(0, 1.0, 0)
	_player.get_parent().add_child(SlashArc.make(origin, flat, reach, half, combo))
	for e in enemies():
		var to := _center(e) - origin
		var side := Vector3(to.x, 0.0, to.z)
		if to.length() < reach + 0.5 and absf(to.y) < 2.2 and (side.length() < 0.7 or absf(side.angle_to(flat)) < half) and _sees(origin, e):
			hit(e, amount, _center(e) - to.normalized() * 0.3, origin)


# --- Snajperka ---------------------------------------------------------------------

## Luneta: trzyma przybliżenie i pokazuje głowy wrogów, których nie zasłania ściana.
func _tick_scope(held: bool) -> void:
	var on := held and tuning.weapon == &"longshot"
	if on or _player.scoping:
		_player.set_scoping(on, tuning.weapon_value("zoom"), tuning.weapon_value("aim_walk"))
	head_target = null
	var show := _player.scope > 0.5
	if not show and not _heads_shown:
		return
	_heads_shown = show
	if show:
		var shot := scope_ray()
		head_target = shot["enemy"] if shot["crit"] else null
	for e in enemies():
		var spot := HeadSpot.of(e)
		if spot:
			spot.visible = show and _clear(_player.camera.global_position, spot.global_position, e)
			spot.set_hot(e == head_target)


## Co trafi strzał: {enemy, at, crit}. Liczy się to, co bliżej: ściana, ciało czy czuły punkt. `skip` = już przebite.
func shot_ray(from: Vector3, dir: Vector3, reach: float, skip: Array[RID] = []) -> Dictionary:
	var got := _ray(from, from + dir * reach, skip)
	var out := {"enemy": null, "at": got.get("position", from + dir * reach), "crit": false, "hit": not got.is_empty()}
	var wall := _player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * reach, 1, [_player.get_rid()]))
	var best: float = from.distance_to(wall["position"]) if not wall.is_empty() else reach
	var body := INF
	if is_enemy(got.get("collider")):
		out["enemy"] = got["collider"]
		body = from.distance_to(got["position"])
	for e in enemies():
		var spot := HeadSpot.of(e)
		if spot == null or (e as CollisionObject3D).get_rid() in skip:
			continue
		var d := spot.ray_hit(from, dir)
		# Punkt za innym wrogiem się nie liczy; za własnym ciałem tak (bryła zderzeń jest większa niż model).
		if d < 0.0 or d >= best or (d > body and e != out["enemy"]):
			continue
		best = d
		out = {"enemy": e, "at": from + dir * d, "crit": true, "hit": true}
	return out


## To, co jest dokładnie pod celownikiem.
func scope_ray() -> Dictionary:
	var cam := _player.camera
	return shot_ray(cam.global_position, -cam.global_basis.z, tuning.weapon_value("range"))


## Strzał tylko z lunety. false = bez strzału.
func _longshot() -> bool:
	if _player.scope < 0.9:
		_cooldown = 0.3
		rule_fired.emit("Hold RMB to aim")
		return false
	var shot := scope_ray()
	var from := muzzle()
	_player.play_shoot()
	_player.kick(1.1)
	Sfx.play(&"shot", from, 0.02)
	Sfx.play(&"boom", from)
	# Smuga zaczyna się kilka metrów przed lunetą, bo tuż przy niej zasłoniłaby cel.
	var cam := _player.camera
	var near := cam.global_position - cam.global_basis.z * minf(9.0, cam.global_position.distance_to(shot["at"]) * 0.5) - cam.global_basis.y * 0.25
	Effects.beam(_world(), near, shot["at"], Color(0.7, 1.0, 0.85, 0.55))
	var enemy: Node3D = shot["enemy"]
	if enemy == null:
		Effects.burst(_world(), shot["at"], Color(0.9, 0.85, 0.7), 6)
		return true
	hit(enemy, tuning.weapon_value("damage"), shot["at"], from, shot["crit"])
	return true


## Czy nic nie zasłania punktu: ani ściana, ani inny wróg.
func _clear(from: Vector3, to: Vector3, owner_enemy: Node3D) -> bool:
	return _ray(from, to, [(owner_enemy as CollisionObject3D).get_rid()]).is_empty()


# --- Trafienie -------------------------------------------------------------------

## Jedno trafienie: zasady, obrażenia, błysk, odrzut, zatrzymanie klatki, a przy śmierci rozpad.
## `crit` = trafienie w czuły punkt: obrażenia × mnożnik broni.
func hit(target: Object, amount: float, at: Vector3, from: Vector3, crit := false) -> bool:
	var enemy := target as Node3D
	if not is_enemy(enemy):
		last_crit = false
		return false
	if crit:
		last_crit = true
		amount *= tuning.weapon_value("critical")
	if last_crit:
		Sfx.play(&"snap", _player.global_position)
	var id := enemy.get_instance_id()
	if _empower > 0.0:
		amount *= tuning.value("rule", &"perfect", "bonus")
		_empower = 0.0
		rule_fired.emit("Empowered hit")
	if tuning.rule_on(&"stagger"):
		if enemy.has_method("is_stunned") and enemy.call("is_stunned"):
			amount *= tuning.value("rule", &"stagger", "bonus")
		else:
			_poise[id] = float(_poise.get(id, 0.0)) + amount
			if _poise[id] >= float(enemy.get("max_health")) * tuning.value("rule", &"stagger", "poise") and amount < float(enemy.get("health")):
				_poise.erase(id)
				enemy.call("stun", tuning.value("rule", &"stagger", "stun"))
				rule_fired.emit("Stagger")
	var model := enemy.get(&"_model") as Node3D
	if "last_hit_point" in enemy:
		enemy.set("last_hit_point", at)
	# Stworzenie w połowie śmierci traci model, więc zabieramy go na sygnał `killed`.
	var corpse := _take_corpse.bind(at)
	var forest := enemy is ForestCreature
	if forest:
		(enemy as ForestCreature).killed.connect(corpse, CONNECT_ONE_SHOT)
	var killed: bool = enemy.call("take_hit", amount, from)
	if forest and not killed and (enemy as ForestCreature).killed.is_connected(corpse):
		(enemy as ForestCreature).killed.disconnect(corpse)
	if not killed:
		HitFx.flash(model, clampf(0.55 + amount / 40.0, 0.6, 1.4))
		_knock(enemy, from, tuning.weapon_value("knock"))
	Effects.burst(_world(), at, Color(1, 0.6, 0.3), 5)
	if feel:
		feel.impact(amount, killed)
	hit_landed.emit(amount, killed, at)
	last_crit = false
	if killed:
		_on_kill()
	return killed


func _take_corpse(creature: Node3D, at: Vector3) -> void:
	creature.get(&"_model").scale = Vector3.ONE
	var spot := HeadSpot.of(creature)
	if spot:
		spot.free()
	HitFx.set_ripe(creature.get(&"_model"), false)
	HitFx.set_tell(creature.get(&"_model"), 0.0)
	HitFx.take_corpse(creature, _world(), at, style_for(creature))


static func style_for(creature: Node) -> Dictionary:
	return HitFx.CRYSTAL if creature.has_method("scan_id") and creature.call("scan_id") in PEAKS_KINDS else HitFx.SPORES


func _knock(enemy: Node3D, from: Vector3, meters: float) -> void:
	if meters <= 0.0 or not enemy is CharacterBody3D or enemy is TrainingDummy:
		return
	var away := enemy.global_position - from
	away.y = 0.0
	var power := meters * (tuning.value("feel", &"feel", "knockback"))
	(enemy as CharacterBody3D).move_and_collide(away.normalized() * power)


func _on_kill() -> void:
	if not tuning.rule_on(&"flow"):
		return
	flow = mini(flow + 1, int(tuning.value("rule", &"flow", "stacks")))
	_flow_time = tuning.value("rule", &"flow", "keep")
	_player.refill_dash()


func _on_dodge() -> void:
	if not tuning.rule_on(&"perfect") or _empower > 0.0:
		return
	_empower = 3.0
	rule_fired.emit("Perfect dodge")
	if feel:
		feel.slow(tuning.value("rule", &"perfect", "slow"), tuning.value("rule", &"perfect", "slow_time"))


func is_empowered() -> bool:
	return _empower > 0.0


func _on_slam(at: Vector3, _speed: float) -> void:
	Sfx.play(&"boom", at)
	_shake(1.0)
	blast(at + Vector3(0, 0.3, 0), tuning.jump_value("slam_radius"), tuning.jump_value("slam_damage"), Color(0.95, 0.85, 0.6))


## Wybuch: najwięcej w środku, połowa na brzegu.
func blast(at: Vector3, radius: float, amount: float, color: Color) -> void:
	_world().add_child(SlashArc.ring(at, radius, color))
	Effects.burst(_world(), at, color, 30)
	for e in enemies():
		var d := maxf(0.0, _center(e).distance_to(at) - 0.5)
		if d < radius:
			hit(e, amount * lerpf(1.0, 0.5, d / radius), _center(e), at)


# --- Zbiór (Harvest) ----------------------------------------------------------------

func is_ripe(enemy: Node3D) -> bool:
	return tuning.rule_on(&"harvest") and not enemy is TrainingDummy \
		and float(enemy.get("health")) <= float(enemy.get("max_health")) * tuning.value("rule", &"harvest", "threshold")


func _mark_ripe() -> void:
	for e in enemies():
		var on := is_ripe(e)
		if on != bool(e.get_meta(&"ripe", false)):
			e.set_meta(&"ripe", on)
			HitFx.set_ripe(e.get(&"_model"), on)


func ripe_target() -> Node3D:
	var best: Node3D = null
	var near := tuning.value("rule", &"harvest", "reach")
	for e in enemies():
		var d := _center(e).distance_to(_player.global_position + Vector3(0, 1, 0))
		if d < near and is_ripe(e):
			near = d
			best = e
	return best


func harvest() -> bool:
	var e := ripe_target()
	if e == null:
		return false
	var c := _center(e)
	var dir := c - _player.global_position
	dir.y = 0.0
	if dir.length() > 1.4:
		_player.push(dir.normalized() * 11.0)
	_player.play_slash()
	_player.heal(tuning.value("rule", &"harvest", "heal"))
	Effects.fly_to(_world(), c, _player, Color(1.0, 0.8, 0.3))
	Sfx.play(&"harvest", c)
	rule_fired.emit("Harvested")
	return hit(e, 9999.0, c, _player.global_position)


# --- Pomocnicze --------------------------------------------------------------------

func is_enemy(obj: Object) -> bool:
	if not is_instance_valid(obj) or not obj is Node3D or not obj.has_method("take_hit") or (obj.has_method("is_dead") and obj.call("is_dead")):
		return false
	return ENEMY_GROUPS.any(func(g: StringName) -> bool: return (obj as Node).is_in_group(g))


func enemies() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for g in ENEMY_GROUPS:
		for n in get_tree().get_nodes_in_group(g):
			if is_enemy(n) and not n in out:
				out.append(n)
	return out


func _center(e: Node3D) -> Vector3:
	return e.global_position + Vector3(0, 0.1 if e is Sporebat else 0.7, 0)


func _sees(from: Vector3, e: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, _center(e), 1)
	return _player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _world() -> Node:
	return _player.get_parent()


func _shake(power: float) -> void:
	if feel:
		feel.shake(power)
