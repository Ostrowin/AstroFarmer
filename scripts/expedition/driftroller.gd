class_name Driftroller
extends ForestCreature
## Driftroller (Mroźne Szczyty, elita): lekki stwór-balon, który oblepia się śniegiem, żeby być ciężkim. Reżyser
## wypuszcza go na zboczu nad graczem; śnieżna kula toczy się w dół (przyspiesza ze spadkiem, skręca ku graczowi,
## tylko jeśli to wciąż w dół). Trafienie: 25 obrażeń i przewrócenie. Gdy uderzy w coś twardego albo stanie na
## płaskim, śnieg pęka i stwór unosi się bezbronny (pęcherz z workami gazu: każde trafienie ×2), powoli ucieka
## w górę zbocza. Strzały w kulę najpierw odbijają śnieg (skorupa). Łup: Frost Core (zawsze).

enum State { ROLL, BREAK, FLOAT }

const SHELL := "driftroller_shell"
const BARE := "driftroller_bare"
const R := 1.2
const FLOAT_Y := 1.7
const GRAVITY := 9.0
const MAX_SPEED := 10.0
const FRICTION := 1.6
const STEER := 2.2
const HIT_RADIUS := 1.9
const DAMAGE := 25.0
const KNOCKBACK := 16.0
## Śnieg na kuli (pochłania strzały, zanim pęknie).
const SNOW_HP := 30.0
const STALL_TIME := 1.2
const BREAK_TIME := 0.6
const FLEE_SPEED := 1.6
const BARE_MULT := 2.0

var state: State = State.ROLL
var speed := Vector3.ZERO
var snow := SNOW_HP
var hits := 0

var _t := 0.0
var _timer := 0.0
var _stall := 0.0
var _rolled := 0.0
var _shell: Node3D
var _bare: Node3D
var _spin: Node3D
var _hit_cool := 0.0
var _collision: CollisionShape3D


func _ready() -> void:
	max_health = 70.0
	super._ready()
	collision_mask = 0


func scan_id() -> StringName:
	return &"driftroller"


func scan_name() -> String:
	return "Driftroller"


func _build() -> void:
	var shape := SphereShape3D.new()
	shape.radius = R
	_collision = CollisionShape3D.new()
	_collision.shape = shape
	_collision.position.y = R
	add_child(_collision)
	_model = Node3D.new()
	add_child(_model)
	_spin = Node3D.new()  # obrót kuli wokół jej środka
	_spin.position.y = R
	_model.add_child(_spin)
	_shell = PeaksProps.instance(SHELL)
	_shell.position.y = -R
	_spin.add_child(_shell)
	_bare = PeaksProps.instance(BARE)
	_bare.visible = false
	_model.add_child(_bare)


func is_bare() -> bool:
	return state == State.FLOAT


func _drop_entry() -> Dictionary:
	return Pickup.entry_for(&"frost_core", 1)


## Kula: strzały odbijają śnieg (skorupa pęka, gdy go zabraknie). Rozbity: każde trafienie ×2.
func take_hit(amount: float, from := Vector3.INF) -> bool:
	if dead:
		return false
	if state == State.ROLL:
		snow -= amount
		Effects.burst(get_parent(), global_position + Vector3(0, R * 1.5, 0), Color(0.93, 0.96, 1.0), 8)
		if snow <= 0.0:
			_break()
		return false
	return super.take_hit(amount * (BARE_MULT if state == State.FLOAT else 1.0), from)


func ember(from: Vector3) -> void:
	if state == State.ROLL:
		_break()
	else:
		take_hit(6.0, from)


func _death_effect() -> void:
	Effects.burst(get_parent(), global_position + Vector3(0, FLOAT_Y, 0), Color(1.0, 0.7, 0.3), 28)


func _physics_process(delta: float) -> void:
	_t += delta
	_hit_cool = maxf(0.0, _hit_cool - delta)
	_tick_status(delta)
	if dead:
		return
	var player := _player()
	match state:
		State.ROLL:
			_roll(delta, player)
		State.BREAK:
			_timer -= delta
			var k := 1.0 - _timer / BREAK_TIME
			global_position.y = _ground(global_position.x, global_position.z) + FLOAT_Y * 0.6 * k
			_bare.position.y = -FLOAT_Y * 0.6 * k + FLOAT_Y * k
			if _timer <= 0.0:
				state = State.FLOAT
		State.FLOAT:
			_float(delta, player)


## Toczenie: grawitacja wzdłuż spadku, tarcie, skręt ku graczowi tylko w dół zbocza.
func _roll(delta: float, player: Player) -> void:
	if is_stunned():
		speed = speed.move_toward(Vector3.ZERO, FRICTION * 4.0 * delta)
	var p := global_position
	var e := 1.0
	var gx := (_ground(p.x + e, p.z) - _ground(p.x - e, p.z)) / (2.0 * e)
	var gz := (_ground(p.x, p.z + e) - _ground(p.x, p.z - e)) / (2.0 * e)
	var downhill := Vector3(-gx, 0, -gz)
	var slope := downhill.length()
	speed += downhill * GRAVITY * delta
	if player and slope > 0.05:
		var to := _flat(player.global_position - p).normalized()
		if to.dot(downhill.normalized()) > 0.2:
			speed += to * STEER * delta
	speed = speed.move_toward(Vector3.ZERO, FRICTION * delta).limit_length(MAX_SPEED)
	var step := speed * delta
	var next := p + step
	var h0 := _ground(p.x, p.z)
	var h1 := _ground(next.x, next.z)
	# Uderzenie w coś twardego: nagła ściana przed kulą (stromo w górę) albo pień.
	if speed.length() > 3.0 and h1 - h0 > step.length() * 1.2 + 0.05:
		_break()
		return
	global_position = Vector3(next.x, h1, next.z)
	_rolled += step.length()
	if speed.length() > 0.2:
		rotation.y = atan2(speed.x, speed.z)
		_spin.rotate_object_local(Vector3.RIGHT, step.length() / R)
	# Stanął na płaskim po toczeniu: skorupa pęka.
	if speed.length() < 0.6 and _rolled > 3.0:
		_stall += delta
		if _stall > STALL_TIME:
			_break()
			return
	else:
		_stall = 0.0
	if player and _hit_cool <= 0.0 and speed.length() > 2.0:
		var d := (player.global_position + Vector3(0, 0.9, 0)).distance_to(global_position + Vector3(0, R, 0))
		if d < HIT_RADIUS and _hurt(player, DAMAGE):
			hits += 1
			_hit_cool = 1.0
			player.knockback(global_position, KNOCKBACK)
			GameState.learn(scan_id(), "roll")


func _break() -> void:
	if state != State.ROLL:
		return
	state = State.BREAK
	_timer = BREAK_TIME
	snow = 0.0
	speed = Vector3.ZERO
	_shell.visible = false
	_bare.visible = true
	_bare.position.y = 0.0
	(_collision.shape as SphereShape3D).radius = 0.85  # pęcherz: mniejszy cel, wyżej
	_collision.position.y = FLOAT_Y
	Sfx.play(&"boom", global_position)
	get_tree().call_group(&"peaks_noise", &"noise", global_position, AvalancheSlope.BLAST_TENSION)  # Szczyty II: lawiny
	Effects.burst(get_parent(), global_position + Vector3(0, R, 0), Color(0.93, 0.96, 1.0), 44)
	GameState.learn(scan_id(), "break")


## Rozbity: unosi się i powoli ucieka w górę zbocza (od gracza), kołysze się.
func _float(delta: float, player: Player) -> void:
	var p := global_position
	var dir := Vector3.ZERO
	if player:
		dir = _flat(p - player.global_position).normalized()
	var e := 1.0
	var up := Vector3(_ground(p.x + e, p.z) - _ground(p.x - e, p.z), 0, _ground(p.x, p.z + e) - _ground(p.x, p.z - e))
	if up.length() > 0.05:
		dir = (dir + up.normalized()).normalized()
	if not is_stunned():
		p += dir * FLEE_SPEED * delta
	var ground := _ground(p.x, p.z)
	global_position = Vector3(p.x, ground + sin(_t * 1.6) * 0.12, p.z)
	_bare.position.y = FLOAT_Y
	if dir.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), minf(delta * 2.0, 1.0))
	_bare.rotation.z = sin(_t * 1.1) * 0.06
	_bare.rotation.x = sin(_t * 0.8) * 0.04
