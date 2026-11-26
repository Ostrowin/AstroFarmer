class_name PufferFrog
extends ForestCreature
## Puffer Frog (Bagna Mgieł): brodawkowata ropucha (ok. 0,8 m). Skacze ku graczowi ciężkimi susami
## (po kępach i po wodzie), a gdy podejdzie na 3 m, nadyma się (1 s: rośnie, kolce, świecące worki jadu)
## i pęka **chmurą toksyny** (promień 3,5 m, 4 s, 5 Kondycji/s). Chmura zostaje na miejscu jak pułapka,
## żaba flaczeje i chwilę odpoczywa. Trafiona w czasie nadymania pęka od razu, więc najlepiej strzelać
## z daleka. Łup: Toxin Gland (z szansą).

enum State { IDLE, HOP, INFLATE, REST }

const MODEL := preload("res://art/models/marsh/puffer_frog.glb")
const MODEL_INFLATED := preload("res://art/models/marsh/puffer_frog_inflated.glb")
const AGGRO_RANGE := 26.0
const TRIGGER_RANGE := 3.0
const HOP_DIST := 1.9
const HOP_TIME := 0.42
const HOP_PAUSE := 0.7
const INFLATE_TIME := 1.0
const REST_TIME := 6.0
const DROP_CHANCE := 0.4

var state: State = State.IDLE
var clouds := 0

var _t := 0.0
var _timer := 0.0
var _hop_from := Vector3.ZERO
var _hop_to := Vector3.ZERO
var _hop_t := -1.0
var _calm: Node3D
var _puffed: Node3D


func _ready() -> void:
	max_health = 20.0
	super._ready()
	collision_mask = 0  # ruch liczony ręcznie (susy), wysokość z podłoża bagna
	_timer = randf_range(0.2, HOP_PAUSE)


func scan_id() -> StringName:
	return &"puffer_frog"


func scan_name() -> String:
	return "Puffer Frog"


func _build() -> void:
	var shape := SphereShape3D.new()
	shape.radius = 0.5
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.4
	add_child(collision)
	_model = Node3D.new()
	add_child(_model)
	_calm = MODEL.instantiate() as Node3D
	_model.add_child(_calm)
	MarshProps.apply(_calm, "puffer_frog")
	_puffed = MODEL_INFLATED.instantiate() as Node3D
	_puffed.visible = false
	_model.add_child(_puffed)
	MarshProps.apply(_puffed, "puffer_frog")


func is_inflated() -> bool:
	return state == State.INFLATE


func _drop_entry() -> Dictionary:
	return Pickup.entry_for(&"toxin_gland", 1) if randf() < DROP_CHANCE else {}


func _on_hit() -> void:
	if state == State.INFLATE:
		_burst()


func _die() -> void:
	if state == State.INFLATE:
		_burst()
	super._die()


func _death_effect() -> void:
	Effects.burst(get_parent(), global_position + Vector3(0, 0.4, 0), Color(0.7, 0.9, 0.3), 20)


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
	var floor_y := _ground(global_position.x, global_position.z)
	if is_stunned():
		_hop_t = -1.0
		global_position.y = floor_y
		_set_puffed(false)
		if state == State.INFLATE:
			state = State.REST
			_timer = 1.0
		_animate(delta)
		return
	match state:
		State.IDLE:
			if dist < AGGRO_RANGE:
				state = State.HOP
		State.HOP:
			if _hop_t >= 0.0:
				_hop_t += delta / HOP_TIME
				var k := minf(_hop_t, 1.0)
				var p := _hop_from.lerp(_hop_to, k)
				p.y = lerpf(_hop_from.y, _ground(p.x, p.z), k) + sin(k * PI) * 0.5
				global_position = p
				if _hop_t >= 1.0:
					_hop_t = -1.0
					global_position.y = _ground(p.x, p.z)
					_timer = HOP_PAUSE
					Sfx.play(&"step_soil", global_position)
			else:
				global_position.y = floor_y
				if dist < TRIGGER_RANGE:
					state = State.INFLATE
					_timer = INFLATE_TIME
					_set_puffed(true)
					Sfx.play(&"stun", global_position)
				elif dist > AGGRO_RANGE * 1.3:
					state = State.IDLE
				else:
					_timer -= delta
					if _timer <= 0.0:
						_hop_from = global_position
						var step := minf(HOP_DIST, maxf(dist - 1.5, 0.5))
						_hop_to = global_position + to.normalized() * step
						_hop_t = 0.0
			if dist > 0.05:
				rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(delta * 6.0, 1.0))
		State.INFLATE:  # rośnie i drży, potem pęka chmurą
			global_position.y = floor_y
			_timer -= delta
			if _timer <= 0.0:
				_burst()
		State.REST:  # sflaczała, odpoczywa
			global_position.y = floor_y
			_timer -= delta
			if _timer <= 0.0:
				state = State.HOP
				_timer = HOP_PAUSE
	_animate(delta)


func _burst() -> void:
	if state != State.INFLATE:
		return
	clouds += 1
	state = State.REST
	_timer = REST_TIME
	_set_puffed(false)
	var parent := get_parent()
	if parent and not phantom:
		var cloud := ToxicCloud.new()
		parent.add_child(cloud)
		cloud.global_position = Vector3(global_position.x, global_position.y, global_position.z)
	Effects.burst(get_parent(), global_position + Vector3(0, 0.6, 0), Color(0.75, 1.0, 0.25), 26)


func _set_puffed(on: bool) -> void:
	if _calm == null:
		return
	_calm.visible = not on
	_puffed.visible = on


func _animate(_delta: float) -> void:
	if _model == null or _flash_t > 0.0:
		return
	match state:
		State.INFLATE:
			var k := 1.0 - clampf(_timer / INFLATE_TIME, 0.0, 1.0)
			_model.scale = Vector3.ONE * lerpf(0.75, 1.1, k)
			_model.rotation.z = sin(_t * 40.0) * 0.06 * k
		State.REST:
			_model.scale = Vector3(1.1, 0.8, 1.1)  # sflaczała
			_model.rotation.z = 0.0
		_:
			# Oddech: podgardle pulsuje; w locie lekko wyciągnięta.
			var breathe := 1.0 + sin(_t * 3.0) * 0.03
			_model.scale = Vector3(breathe, 2.0 - breathe, breathe) if _hop_t < 0.0 else Vector3(0.92, 1.12, 0.92)
			_model.rotation.z = sin(_t * 20.0) * 0.12 if is_stunned() else 0.0
