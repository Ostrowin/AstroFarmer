class_name Rimecat
extends ForestCreature
## Rimecat (śnieżny kocur, boss Mroźnych Szczytów w stadzie z matką Hoarfrost): czworonóg z przednią parą ramion
## z hakami, czworo świecących oczu, grzywa z igieł szronu, organ ciepła w brzuchu. Krąży wokół gracza w śnieżycy
## (widać pary oczu). Stado (RimecatPride) wybiera, który skacze (zwykle ten, na którego gracz nie patrzy):
## zapowiedź 0,8 s (oczy rozbłyskują, ogon drga, przysiad), skok łukiem: 14 obrażeń i 10 ciepła. Nie skacze w ciepłą
## szczelinę. Żar (rzucony Thermal Pepper) go przepędza na chwilę.

enum State { CIRCLE, WINDUP, POUNCE, RETREAT, FLEE }

const MODEL := "rimecat"
const CIRCLE_SPEED := 0.45
const RUN_SPEED := 7.0
const WINDUP_TIME := 0.8
const POUNCE_TIME := 0.6
const POUNCE_HEIGHT := 1.4
const HIT_RADIUS := 1.7
const DAMAGE := 14.0
const CHILL := 10.0
const FLEE_TIME := 3.0

var state: State = State.CIRCLE
## Stado (RimecatPride): środek areny, ciepłe miejsca, wybór skoczka.
var pride: Node
var circle_radius := 10.0
var hits := 0

var _t := 0.0
var _timer := 0.0
var _angle := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _hit_done := false
var _body: Node3D
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _tail: Node3D
var _eyes: OmniLight3D
var _walk := 0.0


func _ready() -> void:
	if max_health == 20.0:
		max_health = 60.0
	super._ready()
	collision_mask = 0
	_angle = randf() * TAU


func scan_id() -> StringName:
	return &"rimecat"


func scan_name() -> String:
	return "Rimecat"


func _model_name() -> String:
	return MODEL


func _model_scale() -> float:
	return 1.0


func _build() -> void:
	var s := _model_scale()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.45 * s
	shape.height = 1.9 * s
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.rotation.x = PI / 2.0
	collision.position = Vector3(0, 0.7 * s, 0)
	add_child(collision)
	_model = Node3D.new()
	add_child(_model)
	_body = PeaksProps.instance(_model_name())
	_model.add_child(_body)
	for k in 4:
		var leg := _body.find_child("Leg%d" % k, true, false) as Node3D
		if leg:
			_legs.append(leg)
	for k in 2:
		var arm := _body.find_child("Arm%d" % k, true, false) as Node3D
		if arm:
			_arms.append(arm)
	_tail = _body.find_child("Tail", true, false) as Node3D
	_eyes = OmniLight3D.new()
	_eyes.light_color = Color(0.55, 0.95, 1.0)
	_eyes.omni_range = 3.0 * s
	_eyes.light_energy = 0.6
	_eyes.position = Vector3(0, 0.75 * s, 1.0 * s)
	add_child(_eyes)


func is_attacking() -> bool:
	return state == State.WINDUP or state == State.POUNCE


func attack_tell() -> float:
	if is_stunned() or not is_attacking():
		return -1.0
	return 1.0 if state == State.POUNCE else clampf(1.0 - _timer / _tell_time(WINDUP_TIME), 0.0, 0.99)


func attack_zone() -> Array:
	var player := _player()
	if state == State.POUNCE or player == null:
		return [Vector3(_to.x, _ground(_to.x, _to.z), _to.z), HIT_RADIUS * _model_scale()]
	return [player.global_position, HIT_RADIUS * _model_scale()]


## Stado wybrało tego kocura do skoku.
func attack() -> bool:
	if dead or state != State.CIRCLE or is_stunned():
		return false
	state = State.WINDUP
	_timer = _tell_time(WINDUP_TIME)
	return true


## Żar w pobliżu: kocur ucieka na chwilę.
func ember(_from_pos: Vector3) -> void:
	if dead:
		return
	state = State.FLEE
	_timer = FLEE_TIME
	GameState.learn(&"rimecat", "ember")


func _drop_entry() -> Dictionary:
	return {}


func _death_effect() -> void:
	Effects.burst(get_parent(), global_position + Vector3(0, 0.7, 0), Color(0.75, 0.92, 1.0), 26)


func _physics_process(delta: float) -> void:
	_t += delta
	_tick_status(delta)
	if dead:
		return
	var player := _player()
	if player == null:
		return
	if is_stunned():
		_animate(delta, 0.0)
		return
	_tick(delta, player)


func _tick(delta: float, player: Player) -> void:
	var moving := 0.0
	var pp := player.global_position
	match state:
		State.CIRCLE:
			_angle += delta * CIRCLE_SPEED * (1.0 if get_instance_id() % 2 == 0 else -1.0)
			var target := pp + Vector3(cos(_angle), 0, sin(_angle)) * circle_radius
			moving = _move_to(target, RUN_SPEED * 0.55, delta)
			_face(_flat(pp - global_position), delta, 4.0)
			_eyes.light_energy = 0.6
		State.WINDUP:  # oczy rozbłyskują, ogon drga, przysiad
			_face(_flat(pp - global_position), delta, 8.0)
			_timer -= delta
			_eyes.light_energy = 0.6 + 4.0 * (1.0 - _timer / _tell_time(WINDUP_TIME))
			_body.position.y = -0.15 * (1.0 - _timer / _tell_time(WINDUP_TIME)) * _model_scale()
			if _timer <= 0.0:
				_body.position.y = 0.0
				var at := Vector3(pp.x, 0, pp.z)
				if pride and pride.has_method("warm_at") and bool(pride.call("warm_at", pp)):
					state = State.RETREAT  # nie skacze w ciepłą szczelinę
					_timer = 1.0
				else:
					state = State.POUNCE
					_from = global_position
					_to = at
					_timer = 0.0
					_hit_done = false
					Sfx.play(&"dash", global_position)
		State.POUNCE:
			_timer += delta / POUNCE_TIME
			var k := minf(_timer, 1.0)
			var p := _from.lerp(_to, k)
			p.y = lerpf(_from.y, _ground(_to.x, _to.z), k) + sin(k * PI) * POUNCE_HEIGHT
			global_position = p
			_pounce_pose(1.0 - absf(k * 2.0 - 1.0))
			if not _hit_done and (pp + Vector3(0, 0.8, 0)).distance_to(global_position + Vector3(0, 0.6, 0)) < HIT_RADIUS * _model_scale():
				_hit_done = true
				_strike(player)
			if _timer >= 1.0:
				global_position.y = _ground(global_position.x, global_position.z)
				_pounce_pose(0.0)
				state = State.RETREAT
				_timer = 1.2
		State.RETREAT:
			var away := _flat(global_position - pp).normalized()
			if away == Vector3.ZERO:
				away = Vector3.FORWARD
			moving = _move_to(pp + away * circle_radius, RUN_SPEED, delta)
			_face(_flat(pp - global_position), delta, 6.0)
			_timer -= delta
			if _timer <= 0.0:
				state = State.CIRCLE
				_angle = atan2(global_position.z - pp.z, global_position.x - pp.x)
		State.FLEE:
			var away := _flat(global_position - pp).normalized()
			if away == Vector3.ZERO:
				away = Vector3.FORWARD
			moving = _move_to(pp + away * (circle_radius + 6.0), RUN_SPEED, delta)
			_face(away, delta, 8.0)
			_timer -= delta
			if _timer <= 0.0:
				state = State.CIRCLE
				_angle = atan2(global_position.z - pp.z, global_position.x - pp.x)
	_animate(delta, moving)


func _strike(player: Player) -> void:
	if not _hurt(player, DAMAGE):
		return
	hits += 1
	var world := _world()
	if world and world.has_method("chill"):
		world.call("chill", CHILL)
	GameState.learn(&"rimecat", "pounce")


func _world() -> Node:
	var level := get_parent()
	return level.get_parent() if level else null


## Ruch w stronę punktu (z wysokością terenu); zwraca 0..1 (czy szedł).
func _move_to(target: Vector3, speed: float, delta: float) -> float:
	var d := _flat(target - global_position)
	if d.length() < 0.2:
		global_position.y = _ground(global_position.x, global_position.z)
		return 0.0
	var step := d.normalized() * minf(speed * delta, d.length())
	var nx := global_position + step
	global_position = Vector3(nx.x, _ground(nx.x, nx.z), nx.z)
	return clampf(speed / RUN_SPEED, 0.3, 1.0)


func _face(to: Vector3, delta: float, speed: float) -> void:
	if to.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(delta * speed, 1.0))


## Skok: nogi do tyłu, ramiona z hakami w przód, ogon prosto.
func _pounce_pose(k: float) -> void:
	for leg in _legs:
		leg.rotation.x = 0.7 * k
	for arm in _arms:
		arm.rotation.x = -1.1 * k
	if _tail:
		_tail.rotation.x = 0.5 * k


## Skradanie: nogi parami, ramiona lekko, ogon kołysze się i drga przed skokiem.
func _animate(delta: float, moving: float) -> void:
	if _flash_t > 0.0 or state == State.POUNCE:
		return
	_walk += delta * 8.0 * moving
	for k in _legs.size():
		var ph := _walk + (PI if (k == 1 or k == 2) else 0.0)
		_legs[k].rotation.x = sin(ph) * 0.4 * moving
	for k in _arms.size():
		_arms[k].rotation.x = sin(_walk + PI * k) * 0.2 * moving
	if _tail:
		var flick := 0.6 if state == State.WINDUP else 0.12
		_tail.rotation.y = sin(_t * (18.0 if state == State.WINDUP else 2.0)) * flick
		_tail.rotation.x = 0.0
	_body.rotation.z = sin(_walk) * 0.03 * moving
