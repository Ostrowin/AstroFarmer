class_name MatronPup
extends ForestCreature
## Młode Avalanche Matron (faza 3 walki, etap 2 Szczytów): okrągłe, ok. 1,5 m, z tarczką-muszlą na głowie. Szarżuje
## w linii, pchając śnieg (8 obrażeń i odrzut). Tarczka z przodu przyjmuje połowę obrażeń, z tyłu obrywa ×1,5.
## Sopel z sufitu zabija je od razu.

enum State { WALK, WINDUP, CHARGE, REST }

const MODEL := "matron_pup"
const WALK_SPEED := 3.5
const CHARGE_SPEED := 10.0
const WINDUP := 0.6
const CHARGE_TIME := 1.0
const REST := 1.0
const DAMAGE := 8.0
const KNOCKBACK := 10.0
const FRONT_MULT := 0.5
const BACK_MULT := 1.5

var state := State.WALK
## Granica: hala (środek, promień), żeby nie wybiegły przez wylot.
var arena_center := Vector3.ZERO
var arena_radius := 24.0

var _t := 0.0
var _timer := 0.0
var _dir := Vector3.FORWARD
var _hit := false
var _body: Node3D


func _ready() -> void:
	max_health = 25.0
	super._ready()
	collision_mask = 0
	_timer = randf_range(0.5, 1.5)


func scan_id() -> StringName:
	return &"avalanche_pup"


func scan_name() -> String:
	return "Avalanche Pup"


func _build() -> void:
	var shape := SphereShape3D.new()
	shape.radius = 0.6
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.5
	add_child(collision)
	_model = Node3D.new()
	add_child(_model)
	_body = PeaksProps.instance(MODEL)
	_model.add_child(_body)


func _drop_entry() -> Dictionary:
	return {}


func _death_effect() -> void:
	Effects.burst(get_parent(), global_position + Vector3(0, 0.5, 0), Color(0.85, 0.9, 1.0), 18)


func take_hit(amount: float, from := Vector3.INF) -> bool:
	var mult := 1.0
	if from != Vector3.INF:
		var facing := Vector3(sin(rotation.y), 0, cos(rotation.y))
		var to := _flat(from - global_position).normalized()
		var d := facing.dot(to)
		if d > 0.3:
			mult = FRONT_MULT
		elif d < -0.3:
			mult = BACK_MULT
			GameState.learn(&"avalanche_pup", "back")
	return super.take_hit(amount * mult, from)


func _physics_process(delta: float) -> void:
	_t += delta
	_tick_status(delta)
	if dead:
		return
	var player := _player()
	if player == null:
		return
	var to := _flat(player.global_position - global_position)
	var dist := to.length()
	if is_stunned():
		_place(delta, Vector3.ZERO)
		return
	_timer -= delta
	match state:
		State.WALK:
			_face(to, delta)
			_place(delta, to.normalized() * WALK_SPEED)
			if _timer <= 0.0 and dist < 12.0:
				state = State.WINDUP
				_timer = WINDUP
				_dir = to.normalized()
		State.WINDUP:
			_face(_dir, delta)
			_body.position.y = absf(sin(_t * 25.0)) * 0.08
			_place(delta, Vector3.ZERO)
			if _timer <= 0.0:
				state = State.CHARGE
				_timer = CHARGE_TIME
				_hit = false
				Effects.burst(get_parent(), global_position, Color(0.92, 0.95, 1.0), 8)
		State.CHARGE:
			_place(delta, _dir * CHARGE_SPEED)
			if not _hit and dist < 1.4:
				_hit = true
				if _hurt(player, DAMAGE):
					player.knockback(global_position, KNOCKBACK)
			if _timer <= 0.0:
				state = State.REST
				_timer = REST
		State.REST:
			_place(delta, Vector3.ZERO)
			if _timer <= 0.0:
				state = State.WALK
				_timer = randf_range(1.0, 2.2)


func _place(delta: float, vel: Vector3) -> void:
	var next := global_position + vel * delta
	var off := _flat(next - arena_center)
	if off.length() > arena_radius:
		next = arena_center + off.normalized() * arena_radius
		if state == State.CHARGE:
			_timer = 0.0
	global_position = Vector3(next.x, _ground(next.x, next.z), next.z)
	if state != State.WINDUP:
		_body.position.y = absf(sin(_t * 9.0)) * 0.05 * minf(vel.length(), 1.0)


func _face(dir: Vector3, delta: float) -> void:
	if dir.length_squared() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), clampf(6.0 * delta, 0.0, 1.0))
