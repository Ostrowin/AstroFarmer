class_name Thawborer
extends ForestCreature
## Thawborer (etap 3 Mroźnych Szczytów, szkic peaks_stage3_1_creatures): drążyciel z siedmiu przeświecających kielichów
## wsuniętych jeden w drugi jak luneta, w środku żarzący się sznur ciepła, głowa z pięciu gorących palców.
## Płynie pod lodem (wybrzuszenie, pomarańczowy blask, para; wtedy nie da się go trafić). Pod graczem zatrzymuje się,
## 1 s zapowiedzi, wyskakuje (15 obrażeń i podrzut), przez 3 s omiata palcami (10), chowa się i nurkuje. Głowa ×2.
## Otwór po nim paruje i grzeje jeszcze 20 s (+3 ciepła/s).

enum State { ROAM, HUNT, CUE, RISE, SWEEP, RETRACT }

const MODEL := "thawborer"
const CUPS := 7
const SPACING := 0.66
const SPEED := 4.6
const ROAM_SPEED := 1.8
const AGGRO := 15.0
const CUE_TIME := 1.0
const RISE_TIME := 0.3
const SWEEP_TIME := 3.0
const RETRACT_TIME := 0.5
const REST := Vector2(2.0, 3.5)
const EMERGE_DAMAGE := 15.0
const EMERGE_RADIUS := 1.7
const LAUNCH := 8.0
const SWEEP_DAMAGE := 10.0
const HEAD_MULT := 2.0
const HOLE_HEAT := 3.0
const HOLE_TIME := 20.0
const DROP_CHANCE := 0.3

var state := State.ROAM
var last_hit_point := Vector3.INF
## Czy w tym miejscu może płynąć: (Vector3) -> bool (lód lodowca albo podłoga tunelu). Puste = wszędzie.
var allowed: Callable
## Czy może polować: (Player) -> bool (np. gracz w tym samym tunelu). Puste = zawsze.
var can_hunt: Callable

var _t := 0.0
var _timer := 0.0
var _rest := 1.0
var _ext := 0.0
var _aim := 0.0
var _goal := Vector3.INF
var _home := Vector3.INF
var _hit_cd := 0.0
var _cups: Array[Node3D] = []
var _head: Node3D
var _hole: Node3D
var _under: Node3D
var _head_shape: CollisionShape3D
var _body_shape: CollisionShape3D
var _light: OmniLight3D
var _steam: GPUParticles3D


func _ready() -> void:
	max_health = 35.0
	super._ready()
	collision_mask = 0
	collision_layer = 0
	_t = randf() * 10.0


func scan_id() -> StringName:
	return &"thawborer"


func scan_name() -> String:
	return "Thawborer"


func _build() -> void:
	_head_shape = _sphere(0.75)
	_body_shape = _sphere(0.7)
	_model = Node3D.new()
	add_child(_model)
	var scene := PeaksProps.instance(MODEL)
	_under = Node3D.new()
	_model.add_child(_under)
	for n: String in ["Under0", "Under1"]:
		_take(scene, n, _under)
	_hole = _take(scene, "Hole", _model)
	for k in CUPS:
		_cups.append(_take(scene, "Cup%d" % k, _model))
	_head = _take(scene, "Head", _model)
	scene.free()
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.5, 0.15)
	_light.light_energy = 1.6
	_light.omni_range = 5.0
	_light.position.y = 0.8
	add_child(_light)
	_steam = PeaksProps.steam(0.8, 8, 1.1, Vector2.ZERO, 0.9)
	add_child(_steam)
	_show_body(false)


func _sphere(r: float) -> CollisionShape3D:
	var s := SphereShape3D.new()
	s.radius = r
	var cs := CollisionShape3D.new()
	cs.shape = s
	add_child(cs)
	return cs


static func _take(scene: Node, part: String, to: Node3D) -> Node3D:
	var n := scene.find_child(part, true, false) as Node3D
	n.owner = null
	n.get_parent().remove_child(n)
	to.add_child(n)
	return n


func _show_body(on: bool) -> void:
	for c in _cups:
		c.visible = on
	_head.visible = on
	_hole.visible = on
	_under.visible = not on
	collision_layer = 4 if on and not dead else 0


func out() -> bool:
	return state == State.RISE or state == State.SWEEP or state == State.RETRACT


func head_point() -> Vector3:
	return _head.global_position


func _drop_entry() -> Dictionary:
	return Pickup.entry_for(&"frost_core", 1) if randf() < DROP_CHANCE else {}


func _death_effect() -> void:
	Effects.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Color(1.0, 0.6, 0.25), 26)
	leave_hole()


## Gorący otwór: grzeje jeszcze 20 s.
func leave_hole() -> void:
	var src := HeatSource.new()
	src.scan_id = &"thawborer"
	src.scan_name = "Thawed Hole"
	src.radius = 2.8
	src.heat = HOLE_HEAT
	src.aim_height = 0.2
	src.position = global_position
	var parent := get_parent()
	parent.add_child(src)
	var scene := PeaksProps.instance(MODEL)
	_take(scene, "Hole", src)
	scene.free()
	var steam := PeaksProps.steam(0.6, 8, 1.2, Vector2.ZERO, 0.9)
	src.add_child(steam)
	src.get_tree().create_timer(HOLE_TIME).timeout.connect(func() -> void:
		if is_instance_valid(src):
			src.queue_free())


func take_hit(amount: float, from := Vector3.INF) -> bool:
	if dead or not out():
		return false
	var mult := 1.0
	if last_hit_point != Vector3.INF and last_hit_point.distance_to(head_point()) < 1.0:
		mult = HEAD_MULT
		GameState.learn(&"thawborer", "head")
	last_hit_point = Vector3.INF
	return super.take_hit(amount * mult, from)


func _physics_process(delta: float) -> void:
	_t += delta
	_tick_status(delta)
	if dead:
		return
	var player := _player()
	if player == null:
		return
	_hit_cd -= delta
	if is_stunned() and out():
		return
	_timer -= delta
	var to := _flat(player.global_position - global_position)
	match state:
		State.ROAM:
			_rest -= delta
			_wander(delta)
			if _rest <= 0.0 and to.length() < AGGRO and _may_hunt(player):
				state = State.HUNT
				_timer = 6.0
		State.HUNT:
			_swim(to, SPEED, delta)
			if to.length() < 0.7 or (_timer < 3.0 and to.length() < 2.2):
				_start_cue()
			elif _timer <= 0.0 or to.length() > AGGRO * 1.6 or not _may_hunt(player):
				_dive()
		State.CUE:
			_under.position = Vector3(sin(_t * 47.0), 0.0, cos(_t * 41.0)) * 0.05
			_under.scale = Vector3.ONE * (1.0 + 0.35 * (1.0 - _timer / CUE_TIME))
			_light.light_energy = 1.6 + 3.0 * (1.0 - _timer / CUE_TIME)
			if _timer <= 0.0:
				_emerge(player)
		State.RISE:
			_ext = 1.0 - clampf(_timer / RISE_TIME, 0.0, 1.0)
			if _timer <= 0.0:
				state = State.SWEEP
				_timer = SWEEP_TIME
		State.SWEEP:
			_ext = 1.0
			var want := atan2(to.x, to.z) + sin(_t * 3.1) * 0.9
			_aim = lerp_angle(_aim, want, clampf(3.2 * delta, 0.0, 1.0))
			if _hit_cd <= 0.0 and head_point().distance_to(player.global_position + Vector3(0, 1.0, 0)) < 1.5:
				_hit_cd = 0.9
				_hurt(player, SWEEP_DAMAGE)
			if _timer <= 0.0:
				state = State.RETRACT
				_timer = RETRACT_TIME
		State.RETRACT:
			_ext = clampf(_timer / RETRACT_TIME, 0.0, 1.0)
			if _timer <= 0.0:
				leave_hole()
				GameState.learn(&"thawborer", "hole")
				_dive()
	_pose()


func _may_hunt(player: Player) -> bool:
	return not can_hunt.is_valid() or bool(can_hunt.call(player))


func _dive() -> void:
	state = State.ROAM
	_rest = randf_range(REST.x, REST.y)
	_ext = 0.0
	_under.scale = Vector3.ONE
	_under.position = Vector3.ZERO
	_light.light_energy = 1.6
	_goal = Vector3.INF
	_show_body(false)


func _start_cue() -> void:
	state = State.CUE
	_timer = CUE_TIME
	Sfx.play(&"snap", global_position, 0.2)
	GameState.learn(&"thawborer", "cue")


func _emerge(player: Player) -> void:
	state = State.RISE
	_timer = RISE_TIME
	_ext = 0.0
	_show_body(true)
	_light.light_energy = 3.0
	var v := _flat(player.global_position - global_position)
	_aim = atan2(v.x, v.z)
	rotation.y = 0.0
	Effects.burst(get_parent(), global_position + Vector3(0, 0.4, 0), Color(0.8, 0.93, 1.0), 30)
	Sfx.play(&"boom", global_position, 0.2)
	if v.length() < EMERGE_RADIUS and absf(player.global_position.y - global_position.y) < 2.0:
		if _hurt(player, EMERGE_DAMAGE):
			player.velocity.y = LAUNCH


func _wander(delta: float) -> void:
	if _home == Vector3.INF:
		_home = global_position
	if _goal == Vector3.INF or _flat(_goal - global_position).length() < 0.8:
		var a := randf() * TAU
		_goal = _home + Vector3(cos(a), 0, sin(a)) * randf_range(3.0, 8.0)
		if allowed.is_valid() and not bool(allowed.call(_goal)):
			_goal = _home
	_swim(_flat(_goal - global_position), ROAM_SPEED, delta)


## Ruch pod lodem: wybrzuszenie sunie po powierzchni; tam, gdzie nie wolno, zatrzymuje się.
func _swim(to: Vector3, speed: float, delta: float) -> void:
	if to.length() < 0.05:
		return
	var d := to.normalized()
	var next := global_position + d * minf(speed * delta, to.length())
	next.y = _ground(next.x, next.z)
	if allowed.is_valid() and not bool(allowed.call(next)):
		_goal = Vector3.INF
		if state == State.HUNT:
			_start_cue()
		return
	global_position = next
	rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), clampf(6.0 * delta, 0.0, 1.0))
	_under.position.y = sin(_t * 5.0) * 0.04


## Luneta: kielichy wzdłuż łuku, który wyrasta w górę i pochyla się w stronę `_aim`.
func _pose() -> void:
	if not out():
		return
	var dir := Basis(Vector3.UP, _aim - global_rotation.y) * Vector3.BACK
	var p := Vector3(0, -0.5, 0)
	var sway := 0.12 * sin(_t * 4.0)
	for k in CUPS + 1:
		var u := float(k) / CUPS
		var lean := (0.15 + 1.25 * u * u + sway * u) * _ext
		var tan := (Vector3.UP * cos(lean) + dir * sin(lean)).normalized()
		var x := tan.cross(dir).normalized()
		if x.length_squared() < 0.5:
			x = Vector3.RIGHT
		var b := Basis(x, tan, x.cross(tan)).orthonormalized()
		if k < CUPS:
			_cups[k].transform = Transform3D(b, p)
		else:
			_head.transform = Transform3D(b.scaled_local(Vector3.ONE * (0.9 + 0.1 * sin(_t * 6.0))), p + tan * 0.15)
		p += tan * SPACING * maxf(_ext, 0.05)
	_head_shape.position = _head.position + _head.basis.y.normalized() * 0.35
	_body_shape.position = _cups[3].position

## Czuły punkt (docs/Wrogowie_zasady.md): paszcza między palcami.
func crit_spot() -> Array:
	return [_head, Vector3(0, 0.3, 0), 0.28]
