class_name Hjaltar
extends ForestCreature
## Hjaltar, the Glacier Wyrm (boss etapu 3 Mroźnych Szczytów, Serce Lodowca, docs/Mrozne_Szczyty_etap3.md). Życie 1500.
##   1. Spod lodu: krąży pod płytą (widać cień i rdzenie), wyskok pod graczem (1,2 s zapowiedzi, 30 obrażeń), leci łukiem
##      i nurkuje gdzie indziej; w płycie zostają przeręble. W powietrzu rdzenie ×2.
##   2. (poniżej 75%) Pełznie po płycie: oddech mrozu w stożku zamyka w lodowych grobach ciepłe szczeliny i Lantern Moth,
##      farmera zamraża na 1 s (15); uderzenie ogonem to pierścień do przeskoczenia (20). Oczy ×2.
##   3. (poniżej 50%) Lot: przelot z oddechem wzdłuż linii kryształków (25 i −20 ciepła), chronią tylko seraki, a każdy
##      przelot je kruszy. Potem 2 s wdechu na skraju kotła: paszcza ×2,5, 120 obrażeń strąca go na płytę (4 s, ×1,5).
##   4. (poniżej 25%) Kry: płyta pęka, Hjaltar płynie między krami, gryzie je (1 s zapowiedzi) i owija się wokół kry
##      gracza (rdzenie ×2).
## Ciało to WyrmRig; węzeł (kolizja) jedzie z głową, a kule kolizji z członami.

signal defeated(at: Vector3)
signal phase_changed(phase: int)

enum State { SLEEP, CIRCLE, CUE, BREACH, CRAWL, BREATH_CUE, BREATH, TAIL_CUE, TAIL, RISE, SOAR, LINE_CUE, PASS, INHALE, CRASH, SWIM, BITE_CUE, BITE,
	COIL, SINK }

const HEALTH := 1500.0
const PHASES: Array[float] = [0.75, 0.5, 0.25]
const BREACH_CUE := 1.2
const BREACH_TIME := 2.5
const BREACH_DAMAGE := 30.0
const BREACH_RADIUS := 3.4
const HOLE_RADIUS := 3.4
const CORE_MULT := 2.0
const CORE_RADIUS := 1.0
const EYE_MULT := 2.0
const EYE_RADIUS := 0.9
const BREATH_CUE := 1.0
const BREATH_TIME := 1.3
const BREATH_RANGE := 15.0
const BREATH_ANGLE := 0.5
const BREATH_DAMAGE := 15.0
const FREEZE_TIME := 1.0
const TAIL_CUE := 0.8
const TAIL_RADIUS := 11.0
const TAIL_DAMAGE := 20.0
const LINE_CUE := 1.5
const PASS_DAMAGE := 25.0
const PASS_CHILL := 20.0
const PASS_HALF := 2.6
const SERAC_PASSES := 3
const INHALE_TIME := 2.0
const MOUTH_MULT := 2.5
const MOUTH_RADIUS := 2.0
const INHALE_BREAK := 120.0
const STUN_TIME := 4.0
const STUN_MULT := 1.5
const BITE_CUE := 1.0
const BITE_DAMAGE := 20.0
const COIL_TIME := 4.0

var state := State.SLEEP
var phase := 1
var plate: IcePlate
var radius := GlacierIce.PLATE_R
var vents: Array[EmberVent] = []
var seracs: Array[FallingSerac] = []
var tombs: Array[IceTomb] = []
var last_hit_point := Vector3.INF
var inhale_damage := 0.0
var passes := 0
## Zamrożony farmer (sekundy): PeaksStage3 trzyma go w miejscu.
var player_frozen := 0.0

var rig: WyrmRig
var _t := 0.0
var _timer := 0.0
var _act := 3.0
var _a := 0.0
var _y := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _head := Vector3.ZERO
var _dir := Vector3.FORWARD
var _hit := false
var _breaths := 0
var _bites := 0
var _ring: MeshInstance3D
var _tell: Node3D
var _glow: OmniLight3D
var _breath: GPUParticles3D
var _shapes: Array[CollisionShape3D] = []


func _ready() -> void:
	max_health = HEALTH
	super._ready()
	collision_mask = 0
	collision_layer = 0


func scan_id() -> StringName:
	return &"hjaltar"


func scan_name() -> String:
	return "Hjaltar, the Glacier Wyrm"


func awake() -> bool:
	return state != State.SLEEP and not dead


func center() -> Vector3:
	return plate.global_position


func _build() -> void:
	rig = WyrmRig.new()
	rig.name = "Rig"
	add_child(rig)
	for k in WyrmRig.SEGS + 1:
		var s := SphereShape3D.new()
		s.radius = 2.2 if k == 0 else 1.9 * lerpf(1.0, 0.45, float(k) / WyrmRig.SEGS)
		var cs := CollisionShape3D.new()
		cs.shape = s
		add_child(cs)
		_shapes.append(cs)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(0.4, 0.85, 1.0)
	_glow.light_energy = 5.0
	_glow.omni_range = 13.0
	_glow.top_level = true
	add_child(_glow)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.94
	torus.outer_radius = 1.0
	torus.rings = 48
	_ring.mesh = torus
	_ring.material_override = PeaksProps.material("PkGlowIce")
	_ring.top_level = true
	_ring.visible = false
	add_child(_ring)
	_breath = _make_breath()
	add_child(_breath)


func _make_breath() -> GPUParticles3D:
	var p := PeaksProps.steam(0.7, 160, 2.2)
	p.name = "Breath"
	p.lifetime = 0.8
	p.preprocess = 0.0
	p.emitting = false
	p.top_level = true
	p.visibility_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
	var pm := p.process_material as ParticleProcessMaterial
	pm.direction = Vector3.BACK
	pm.spread = 16.0
	pm.initial_velocity_min = 16.0
	pm.initial_velocity_max = 22.0
	pm.gravity = Vector3.ZERO
	return p


## Pod płytą: zaczyna krążyć (wejście gracza na lód).
func wake() -> void:
	if state != State.SLEEP:
		return
	_y = center().y
	_a = randf() * TAU
	_head = _orbit(11.0, -3.4)
	rig.reset(_head, Vector3(-sin(_a), 0, cos(_a)))
	state = State.CIRCLE
	_timer = 5.0
	Sfx.play(&"roar", center(), 0.1)


func _orbit(r: float, h: float) -> Vector3:
	var c := center()
	return Vector3(c.x + cos(_a) * r, _y + h, c.z + sin(_a) * r)


func _drop_entry() -> Dictionary:
	return {}


func _exposed() -> bool:
	return state != State.SLEEP and state != State.CIRCLE and state != State.CUE and state != State.SINK


func take_hit(amount: float, from := Vector3.INF) -> bool:
	if dead or not _exposed():
		return false
	var mult := 1.0
	var hit := last_hit_point
	last_hit_point = Vector3.INF
	if hit != Vector3.INF:
		if state == State.INHALE and hit.distance_to(rig.mouth_point()) < MOUTH_RADIUS:
			mult = MOUTH_MULT
			inhale_damage += amount * mult
			GameState.learn(&"hjaltar", "mouth")
		elif (state == State.BREACH or state == State.COIL) and rig.core_distance(hit) < CORE_RADIUS:
			mult = CORE_MULT
			GameState.learn(&"hjaltar", "core")
		elif phase == 2 and rig.eye_distance(hit) < EYE_RADIUS:
			mult = EYE_MULT
			GameState.learn(&"hjaltar", "eyes")
	if state == State.CRASH:
		mult = maxf(mult, STUN_MULT)
	var lethal := super.take_hit(amount * mult, from)
	if not lethal and state == State.INHALE and inhale_damage >= INHALE_BREAK:
		_crash()
	return lethal


func _die() -> void:
	GameState.learn(scan_id(), "kill")
	dead = true
	collision_layer = 0
	state = State.SINK
	_timer = 3.5
	_breath.emitting = false
	_clear_tell()
	_ring.visible = false
	player_frozen = 0.0
	for t in tombs:
		if is_instance_valid(t):
			t.shatter()
	Sfx.play(&"roar", global_position, 0.15)
	killed.emit(self)
	defeated.emit(center())


func _physics_process(delta: float) -> void:
	_t += delta
	_tick_status(delta)
	if state == State.SLEEP:
		rig.visible = false
		_glow.visible = false
		return
	rig.visible = true
	_glow.visible = true
	_timer -= delta
	player_frozen = maxf(0.0, player_frozen - delta)
	var player := _player()
	if player == null:
		return
	if dead:
		_sink(delta)
		return
	_update_phase()
	match state:
		State.CIRCLE:
			_a += 0.55 * delta
			_go(_orbit(11.0, -3.4), delta)
			if _timer <= 0.0:
				if phase >= 2:
					_surface()
				else:
					_start_cue(player.global_position)
		State.CUE:
			_go(_head.move_toward(Vector3(_to.x, _y - 4.0, _to.z), 14.0 * delta), delta)
			var k := 1.0 - _timer / BREACH_CUE
			_ring.visible = true
			_ring.global_position = _to + Vector3(0, 0.12, 0)
			_ring.scale = Vector3(1, 1, 1) * lerpf(0.6, BREACH_RADIUS, k)
			_glow.global_position = _to + Vector3(0, 0.8, 0)
			_glow.light_energy = 2.0 + 9.0 * k
			if fmod(_t, 0.2) < delta:
				Effects.burst(get_parent(), _to + Vector3(0, 0.2, 0), Color(0.75, 0.92, 1.0), 8)
			if _timer <= 0.0:
				_breach(player)
		State.BREACH:
			_update_breach(delta)
		State.CRAWL:
			_crawl(player, delta)
		State.BREATH_CUE, State.BREATH:
			_update_breath(player, delta)
		State.TAIL_CUE, State.TAIL:
			_update_tail(player, delta)
		State.RISE:
			_go(_head.move_toward(_orbit(20.0, 13.0), 13.0 * delta), delta)
			if _timer <= 0.0:
				state = State.SOAR
				_timer = 3.0
		State.SOAR:
			_a += 0.6 * delta
			_go(_orbit(20.0, 13.0 + sin(_t) * 1.5), delta)
			if _timer <= 0.0:
				_start_line(player)
		State.LINE_CUE:
			_go(_head.move_toward(_from, 22.0 * delta), delta)
			if _timer <= 0.0:
				state = State.PASS
				_hit = false
				passes += 1
				Sfx.play(&"roar", _head, 0.2)
		State.PASS:
			_update_pass(player, delta)
		State.INHALE:
			_update_inhale(player, delta)
		State.CRASH:
			_go(_head.move_toward(_to, 24.0 * delta), delta)
			if _timer <= 0.0:
				if phase >= 4:
					_start_swim()
				else:
					state = State.RISE
					_timer = 1.8
		State.SWIM:
			_swim(player, delta)
		State.BITE_CUE, State.BITE:
			_update_bite(player, delta)
		State.COIL:
			_update_coil(player, delta)
	rig.spread = move_toward(rig.spread, 1.0 if state in [State.RISE, State.SOAR, State.LINE_CUE, State.PASS, State.INHALE] else 0.0, 0.9 * delta)
	_place_shapes()


func _go(to: Vector3, delta: float) -> void:
	_head = to
	rig.move_head(to, delta)
	if state != State.CUE:
		_glow.global_position = to + rig.forward() * 1.5
		_glow.light_energy = move_toward(_glow.light_energy, 5.0, 10.0 * delta)


func _place_shapes() -> void:
	global_position = _head
	collision_layer = 4 if _exposed() else 0
	for k in _shapes.size():
		var node := rig.head if k == 0 else rig.segs[k - 1]
		_shapes[k].position = node.global_position + (node.global_basis.z.normalized() * 0.6 if k == 0 else Vector3.ZERO) - global_position


func _update_phase() -> void:
	var f := health / max_health
	if phase < 4 and f < PHASES[phase - 1]:
		if phase == 3 and state == State.BREACH:
			return
		phase += 1
		_clear_tell()
		_ring.visible = false
		_breath.emitting = false
		rig.mouth_open = false
		phase_changed.emit(phase)
		match phase:
			2:
				if state == State.CUE:
					state = State.CIRCLE
				_timer = minf(_timer, 1.0) if state == State.CIRCLE else _timer
			3:
				state = State.RISE
				_timer = 1.8
				GameState.learn(&"hjaltar", "fly")
			4:
				_crash()


# --- Faza 1: spod lodu ----------------------------------------------------------

func _start_cue(at: Vector3) -> void:
	state = State.CUE
	_timer = BREACH_CUE
	var c := center()
	var v := _flat(at - c).limit_length(radius - 5.0)
	_to = Vector3(c.x + v.x, _y, c.z + v.z)
	Sfx.play(&"snap", _to, 0.1)


func _breach(player: Player) -> void:
	state = State.BREACH
	_timer = BREACH_TIME
	_ring.visible = false
	_from = _to
	var c := center()
	var away := _flat(c - _from)
	var d := away.normalized() if away.length() > 4.0 else Vector3(cos(_t), 0, sin(_t))
	d = d.rotated(Vector3.UP, randf_range(-0.6, 0.6))
	_to = _from + d * 15.0
	var v := _flat(_to - c).limit_length(radius - 4.0)
	_to = Vector3(c.x + v.x, _y, c.z + v.z)
	_hit = false
	plate.break_hole(_from, HOLE_RADIUS)
	Sfx.play(&"roar", _from, 0.1)
	GameState.learn(&"hjaltar", "breach")
	if _flat(player.global_position - _from).length() < BREACH_RADIUS and absf(player.global_position.y - _y) < 4.0:
		_hurt(player, BREACH_DAMAGE)
		player.knockback(_from, 13.0)


func _update_breach(delta: float) -> void:
	var k := clampf(1.0 - _timer / BREACH_TIME, 0.0, 1.0)
	var u := minf(k / 0.62, 1.15)  # głowa nurkuje wcześniej niż ogon
	var p := _from.lerp(_to, u)
	p.y = _y - 4.0 + 13.5 * sin(clampf(u, 0.0, 1.15) * PI)
	_go(p, delta)
	if u > 0.93 and not _hit:
		_hit = true
		plate.break_hole(_to, HOLE_RADIUS * 0.8)
	if _timer <= 0.0:
		var c := center()
		_a = atan2(_head.z - c.z, _head.x - c.x)
		_head = _head.lerp(_orbit(11.0, -3.4), 0.3)
		state = State.CIRCLE
		_timer = randf_range(3.5, 5.5)


# --- Faza 2: na płycie ----------------------------------------------------------

func _surface() -> void:
	state = State.CRAWL
	_act = 2.5
	plate.break_hole(_head, 2.0)


## Obchodzi gracza w splotach.
func _crawl(player: Player, delta: float) -> void:
	var c := center()
	var r := _flat(_head - player.global_position)
	var tangent := Vector3.UP.cross(r.normalized())
	var want := (tangent + r.normalized() * clampf((9.0 - r.length()) / 5.0, -1.0, 1.0)).normalized()
	var off := _flat(_head - c)
	if off.length() > radius - 5.0:
		want = (want - off.normalized() * 1.5).normalized()
	_dir = _dir.slerp(want, clampf(2.2 * delta, 0.0, 1.0)).normalized()
	var next := _head + _dir * 5.5 * delta
	next.y = move_toward(_head.y, _y + 1.5, 6.0 * delta)
	_go(next, delta)
	_act -= delta
	if _act > 0.0:
		return
	var near_tail := INF
	for s in rig.segs:
		near_tail = minf(near_tail, _flat(s.global_position - player.global_position).length())
	if near_tail < 6.5 and randf() < 0.5:
		state = State.TAIL_CUE
		_timer = TAIL_CUE
		_to = Vector3(rig.segs[10].global_position.x, _y, rig.segs[10].global_position.z)
		return
	state = State.BREATH_CUE
	_timer = BREATH_CUE
	rig.mouth_open = true
	_hit = false
	# Na zmianę: w gracza i w ciepłą szczelinę, która jeszcze grzeje.
	_to = player.global_position
	var free := vents.filter(func(v: EmberVent) -> bool: return v.heat > 0.0)
	if _breaths % 2 == 0 and not free.is_empty():
		free.sort_custom(func(a: EmberVent, b: EmberVent) -> bool:
			return a.global_position.distance_to(_head) < b.global_position.distance_to(_head))
		_to = (free[0] as EmberVent).global_position
	_breaths += 1


func _update_breath(player: Player, delta: float) -> void:
	var v := _flat(_to - _head)
	var dist := v.length()
	if dist > 0.5:
		_dir = _dir.slerp(v.normalized(), clampf(4.0 * delta, 0.0, 1.0)).normalized()
	# W zapowiedzi podnosi głowę i celuje, przy strzelaniu do dalekiej szczeliny podpełza.
	var speed := 7.0 if dist > BREATH_RANGE * 0.7 else 0.8
	var next := _head + _dir * speed * delta
	next.y = move_toward(_head.y, _y + 2.6, 3.0 * delta)
	_go(next, delta)
	if state == State.BREATH_CUE:
		if _timer <= 0.0:
			state = State.BREATH
			_timer = BREATH_TIME
			_breath.emitting = true
			Sfx.play(&"roar", _head, 0.2)
		return
	_aim_breath(_dir + Vector3(0, -0.12, 0))
	var m := rig.mouth_point()
	if not _hit and _in_cone(m, player.global_position) and not player.is_dashing():
		_hit = true
		if _hurt(player, BREATH_DAMAGE):
			player_frozen = FREEZE_TIME
			GameState.learn(&"hjaltar", "frozen")
		_entomb_moth(player)
	for vent in vents:
		if vent.heat > 0.0 and _in_cone(m, vent.global_position):
			_entomb(vent)
	if _timer <= 0.0:
		_breath.emitting = false
		rig.mouth_open = false
		state = State.CRAWL
		_act = randf_range(2.6, 3.8)


func _aim_breath(dir: Vector3) -> void:
	var f := dir.normalized()
	var up := Vector3.UP if absf(f.y) < 0.95 else Vector3.RIGHT
	_breath.global_transform = Transform3D(Basis.looking_at(-f, up), rig.mouth_point())


func _in_cone(m: Vector3, p: Vector3) -> bool:
	var v := _flat(p - m)
	return v.length() < BREATH_RANGE and v.normalized().angle_to(_dir) < BREATH_ANGLE and absf(p.y - _y) < 3.5


func _entomb(vent: EmberVent) -> IceTomb:
	var t := IceTomb.new()
	t.vent = vent
	get_parent().add_child(t)
	t.global_position = vent.global_position
	tombs.append(t)
	GameState.learn(&"ice_tomb", "vent")
	return t


func _entomb_moth(player: Player) -> void:
	var moth := get_tree().get_first_node_in_group("lantern_moth") as LanternMoth
	if moth == null or moth.frozen:
		return
	var t := IceTomb.new()
	t.moth = moth
	get_parent().add_child(t)
	var at := player.global_position + _dir * 3.0
	var v := _flat(at - center()).limit_length(radius - 2.0)
	t.global_position = Vector3(center().x + v.x, _y, center().z + v.z)
	moth.global_position = t.global_position + Vector3(0, 1.0, 0)
	tombs.append(t)


func _update_tail(player: Player, delta: float) -> void:
	_go(_head + _dir * 1.5 * delta, delta)
	if state == State.TAIL_CUE:
		_ring.visible = true
		_ring.global_position = _to + Vector3(0, 0.2, 0)
		_ring.scale = Vector3.ONE * (1.0 + 0.3 * sin(_t * 30.0))
		if _timer <= 0.0:
			state = State.TAIL
			_timer = 0.8
			_hit = false
			Sfx.play(&"boom", _to)
			Effects.burst(get_parent(), _to + Vector3(0, 0.4, 0), Color(0.85, 0.95, 1.0), 40)
		return
	var r := TAIL_RADIUS * (1.0 - _timer / 0.8)
	_ring.scale = Vector3.ONE * maxf(r, 0.5)
	var d := _flat(player.global_position - _to).length()
	if not _hit and absf(d - r) < 0.9 and player.is_on_floor():
		_hit = true
		_hurt(player, TAIL_DAMAGE)
		GameState.learn(&"hjaltar", "tail")
	if _timer <= 0.0:
		_ring.visible = false
		state = State.CRAWL
		_act = randf_range(1.8, 3.0)


# --- Faza 3: lot ----------------------------------------------------------------

func _start_line(player: Player) -> void:
	state = State.LINE_CUE
	_timer = LINE_CUE
	var c := center()
	var p := player.global_position
	_dir = _flat(p - _head).normalized()
	_from = Vector3(p.x, 0, p.z) - _dir * 26.0
	_to = Vector3(p.x, 0, p.z) + _dir * 30.0
	_from.y = _y + 6.5
	_to.y = _y + 6.5
	_tell = Node3D.new()
	_tell.top_level = true
	add_child(_tell)
	for i in 34:
		var q := _from.lerp(_to, i / 33.0)
		if _flat(q - c).length() > radius + 2.0:
			continue
		var side := Vector3.UP.cross(_dir)
		for k in 2:
			var ln := randf_range(0.5, 1.1)
			var spike := MeshInstance3D.new()
			spike.mesh = _spike_mesh()
			_tell.add_child(spike)
			spike.global_position = Vector3(q.x, _y + 0.02, q.z) + side * randf_range(-PASS_HALF, PASS_HALF)
			spike.scale = Vector3(1, 0.05, 1)
			spike.rotation = Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
			create_tween().tween_property(spike, "scale", Vector3(1, ln, 1), LINE_CUE).set_trans(Tween.TRANS_QUAD)


static var _spike: CylinderMesh


static func _spike_mesh() -> CylinderMesh:
	if _spike == null:
		_spike = CylinderMesh.new()
		_spike.top_radius = 0.0
		_spike.bottom_radius = 0.16
		_spike.height = 1.0
		_spike.radial_segments = 5
		_spike.material = PeaksProps.material("PkGlowIce")
	return _spike


func _clear_tell() -> void:
	if _tell and is_instance_valid(_tell):
		_tell.queue_free()
	_tell = null


## Za serakiem (po stronie zawietrznej oddechu) jest bezpiecznie.
func sheltered(p: Vector3) -> bool:
	for s in seracs:
		if not is_instance_valid(s):
			continue
		var v := _flat(p - s.global_position)
		var along := v.dot(_dir)
		if along > 0.0 and along < 5.0 and absf(v.dot(Vector3.UP.cross(_dir))) < FallingSerac.RADII[s.kind] + 0.5:
			return true
	return false


func _update_pass(player: Player, delta: float) -> void:
	rig.mouth_open = true
	_breath.emitting = true
	var next := _head.move_toward(_to, 21.0 * delta)
	_go(next, delta)
	_aim_breath(_dir * 0.55 + Vector3(0, -0.85, 0))
	var front := next + _dir * 4.0
	var v := _flat(player.global_position - front)
	if not _hit and absf(v.dot(_dir)) < 2.6 and absf(v.dot(Vector3.UP.cross(_dir))) < PASS_HALF + 0.3 and absf(player.global_position.y - _y) < 4.0:
		_hit = true
		if sheltered(player.global_position):
			GameState.learn(&"hjaltar", "shelter")
		elif _hurt(player, PASS_DAMAGE):
			get_tree().call_group(&"peaks_world", &"chill", PASS_CHILL)
	if next.distance_to(_to) > 0.5:
		return
	_breath.emitting = false
	_clear_tell()
	_wear_seracs()
	state = State.INHALE
	_timer = INHALE_TIME + 0.9
	inhale_damage = 0.0
	var c := center()
	var out := _flat(_head - c).normalized()
	_to = Vector3(c.x, 0, c.z) + out * (radius + 3.0)
	_to.y = _y + 7.0
	_a = atan2(out.z, out.x)


## Każdy przelot kruszy seraki przy linii; po trzech się rozpadają.
func _wear_seracs() -> void:
	for s in seracs.duplicate():
		if not is_instance_valid(s):
			seracs.erase(s)
			continue
		var v: Vector3 = _flat(s.global_position - _from)
		if absf(v.dot(Vector3.UP.cross(_dir))) < 7.0:
			s.wear += 1
			Effects.burst(get_parent(), s.global_position + Vector3(0, 2.5, 0), Color(0.8, 0.93, 1.0), 16)
			if s.wear >= SERAC_PASSES:
				seracs.erase(s)
				s.crumble()


## Wdech na skraju kotła: najpierw zawraca (0,9 s), potem 2 s z otwartą paszczą.
func _update_inhale(player: Player, delta: float) -> void:
	var face := _flat(player.global_position - _head).normalized()
	var turning := _timer > INHALE_TIME
	var goal := _to + (face * 2.5 if not turning else -face * 1.5) + Vector3(0, sin(_t * 1.5) * 0.4, 0)
	_go(_head.move_toward(goal, (9.0 if turning else 2.2) * delta), delta)
	rig.mouth_open = not turning
	if not turning and fmod(_t, 0.12) < delta:
		var m := rig.mouth_point()
		Effects.beam(get_parent(), m + face * randf_range(4.0, 8.0) + Vector3(randf_range(-3, 3), randf_range(-3, 2), randf_range(-3, 3)), m,
			Color(0.9, 0.96, 1.0, 0.35))
	if _timer <= 0.0:
		rig.mouth_open = false
		state = State.SOAR
		_timer = randf_range(1.5, 2.5)


func _crash() -> void:
	_clear_tell()
	_breath.emitting = false
	rig.mouth_open = false
	state = State.CRASH
	_timer = STUN_TIME + 0.8
	var c := center()
	var v := _flat(_head - c).limit_length(7.0)
	_to = Vector3(c.x + v.x, _y + 1.2, c.z + v.z)
	Sfx.play(&"boom", _to)
	if phase == 3:
		GameState.learn(&"hjaltar", "crash")
	get_tree().create_timer(0.8).timeout.connect(func() -> void:
		if is_instance_valid(self) and not dead:
			for k in 6:
				Effects.burst(get_parent(), _to + Vector3(cos(k) * 4.0, 0.3, sin(k) * 4.0), Color(0.8, 0.93, 1.0), 20)
			if phase >= 4 and plate and not plate.broken:
				plate.shatter()
				GameState.learn(&"glacier_heart", "floes"))


# --- Faza 4: kry ----------------------------------------------------------------

func _start_swim() -> void:
	state = State.SWIM
	_timer = 4.0
	for s in seracs:
		if is_instance_valid(s):
			s.crumble()
	seracs.clear()
	var c := center()
	_a = atan2(_head.z - c.z, _head.x - c.x)


func _swim(_p: Player, delta: float) -> void:
	_a += 0.45 * delta
	var goal := _orbit(13.0 + 4.0 * sin(_t * 0.4), -0.5)
	_go(_head.move_toward(goal, 10.0 * delta), delta)
	if _timer > 0.0:
		return
	_bites += 1
	if _bites % 3 == 0:
		state = State.COIL
		_timer = COIL_TIME
		return
	state = State.BITE_CUE
	_timer = BITE_CUE
	var v := _flat(_p.global_position - center()).limit_length(radius - 1.0)
	_to = Vector3(center().x + v.x, _y, center().z + v.z)


func _update_bite(player: Player, delta: float) -> void:
	if state == State.BITE_CUE:
		_go(_head.move_toward(_to + Vector3(0, -4.0, 0), 22.0 * delta), delta)
		_ring.visible = true
		_ring.global_position = _to + Vector3(0, 0.15, 0)
		_ring.scale = Vector3.ONE * lerpf(1.0, 2.8, 1.0 - _timer / BITE_CUE)
		if fmod(_t, 0.15) < delta:
			Effects.burst(get_parent(), _to + Vector3(randf_range(-2, 2), 0.1, randf_range(-2, 2)), Color(0.5, 0.75, 0.95), 5)
		if _timer <= 0.0:
			_ring.visible = false
			state = State.BITE
			_timer = 1.1
			rig.mouth_open = true
			plate.break_hole(_to, 1.5)
			GameState.learn(&"hjaltar", "bite")
			if _flat(player.global_position - _to).length() < 2.8 and player.global_position.y < _y + 3.0:
				_hurt(player, BITE_DAMAGE)
		return
	var k := 1.0 - _timer / 1.1
	_go(_head.move_toward(_to + Vector3(0, 4.5 * sin(k * PI), 0), 16.0 * delta), delta)
	if _timer <= 0.0:
		rig.mouth_open = false
		state = State.SWIM
		_timer = randf_range(2.5, 4.0)
		var c := center()
		_a = atan2(_head.z - c.z, _head.x - c.x)


## Owija się wokół kry gracza: rdzenie na wierzchu.
func _update_coil(player: Player, delta: float) -> void:
	var v := _flat(_head - player.global_position)
	var a := atan2(v.z, v.x) + 1.1
	var goal := player.global_position + Vector3(cos(a), 0, sin(a)) * 6.0
	goal.y = _y + 0.6
	_go(_head.move_toward(goal, 11.0 * delta), delta)
	if _timer <= 0.0:
		state = State.SWIM
		_timer = 2.5
		var c := center()
		_a = atan2(_head.z - c.z, _head.x - c.x)


func _sink(delta: float) -> void:
	var down := Vector3(center().x, _y - 24.0, center().z)
	_go(_head.move_toward(down, 8.0 * delta), delta)
	_glow.light_energy = maxf(0.0, _timer)
	if _timer <= 0.0:
		queue_free()

## Czuły punkt (docs/Wrogowie_zasady.md): gardło w paszczy.
func crit_spot() -> Array:
	return [rig.head, Vector3(0, -0.55, 1.9), 0.75]
