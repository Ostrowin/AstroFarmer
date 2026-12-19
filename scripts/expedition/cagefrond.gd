class_name Cagefrond
extends ForestCreature
## Cagefrond (Mroźne Szczyty, pułapka stała, 12-18 na mapę przy szlaku i przy znajdźkach): rozeta siedmiu kryształowych
## liści pod skorupą śniegu, widać tylko lśniące końce (nocą świeci nerw liści). Nadepnięty zamyka się w klatkę:
## farmer stoi w miejscu do 3 s i traci ciepło (6/s). Wyjście: trzy dashe, strzał w świecącą bulwę (każdy strzał
## otwiera klatkę) albo żar (rzucony Thermal Pepper otwiera od razu). Po otwarciu liście opadają i po chwili
## pułapka jest znów gotowa (skorupa śniegu już nie wraca, więc drugi raz łatwiej ją zobaczyć).

enum State { ARMED, CLOSING, HOLDING, OPENING, RECOVER }

const MODEL := "cagefrond"
## Model ze szkicu powiększony: klatka sięga farmerowi do piersi.
const SCALE := 1.3
const TRIGGER_RADIUS := 1.1
const HOLD_TIME := 3.0
const CLOSE_TIME := 0.22
const OPEN_TIME := 0.6
const RECOVER_TIME := 6.0
const CHILL_PER_S := 6.0
const DASHES := 3
## Kąt zamknięcia liścia (od płaskiego do niemal pionowego).
const CLOSE_ANGLE := 1.42
const HOLD_RADIUS := 0.35

var state: State = State.ARMED
var catches := 0
var dashes := 0

var _timer := 0.0
var _fronds: Array[Node3D] = []
var _axes: Array[Vector3] = []
var _snow: Node3D
var _was_dashing := false
var _t := 0.0


func _ready() -> void:
	max_health = 30.0
	super._ready()
	collision_mask = 0


func scan_id() -> StringName:
	return &"cagefrond"


func scan_name() -> String:
	return "Cagefrond"


func _build() -> void:
	var shape := SphereShape3D.new()
	shape.radius = 0.35
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.15
	add_child(collision)
	_model = PeaksProps.instance(MODEL)
	_model.scale = Vector3.ONE * SCALE
	add_child(_model)
	_snow = _model.find_child("Snow", true, false) as Node3D
	for k in 7:
		var f := _model.find_child("Frond%d" % k, true, false) as Node3D
		if f == null:
			continue
		_fronds.append(f)
		# Oś zamknięcia: pozioma, prostopadła do kierunku liścia (od środka do nasady).
		var out := Vector3(f.position.x, 0, f.position.z).normalized()
		_axes.append(Vector3.UP.cross(out).normalized())
		f.set_meta("rest", f.basis)


func is_holding() -> bool:
	return state == State.HOLDING or state == State.CLOSING


## Pułapka nie ma łupu.
func _drop_entry() -> Dictionary:
	return {}


## Strzał w bulwę otwiera klatkę (trzymaną albo zamykającą się).
func _on_hit() -> void:
	if is_holding():
		GameState.learn(scan_id(), "free")
		_open()


## Żar (rzucony Thermal Pepper) otwiera klatkę od razu.
func ember(_from: Vector3) -> void:
	if dead:
		return
	if is_holding():
		GameState.learn(scan_id(), "ember")
		_open()
	take_hit(10.0)


func _death_effect() -> void:
	Effects.burst(get_parent(), global_position + Vector3(0, 0.3, 0), Color(0.6, 0.9, 1.0), 22)


func _physics_process(delta: float) -> void:
	_t += delta
	_tick_status(delta)
	if dead:
		return
	var player := _player()
	match state:
		State.ARMED:
			_pose(0.0)
			if player and not phantom and not is_stunned():
				var d := _flat(player.global_position - global_position).length()
				if d < TRIGGER_RADIUS and absf(player.global_position.y - global_position.y) < 1.2:
					_trigger()
		State.CLOSING:
			_timer -= delta
			_pose(1.0 - _timer / CLOSE_TIME)
			_hold(player, delta)
			if _timer <= 0.0:
				state = State.HOLDING
				_timer = HOLD_TIME
		State.HOLDING:
			_timer -= delta
			_pose(1.0 + sin(_t * 30.0) * 0.015 * float(dashes))
			_hold(player, delta)
			if player:
				var dashing := player.is_dashing()
				if dashing and not _was_dashing:
					dashes += 1
					Effects.burst(get_parent(), global_position + Vector3(0, 0.8, 0), Color(0.75, 0.92, 1.0), 10)
					if dashes >= DASHES:
						GameState.learn(scan_id(), "free")
						_open()
				_was_dashing = dashing
			if _timer <= 0.0 and state == State.HOLDING:
				_open()
		State.OPENING:
			_timer -= delta
			_pose(_timer / OPEN_TIME)
			if _timer <= 0.0:
				state = State.RECOVER
				_timer = RECOVER_TIME
		State.RECOVER:
			_pose(0.0)
			_timer -= delta
			if _timer <= 0.0:
				state = State.ARMED


func _trigger() -> void:
	state = State.CLOSING
	_timer = CLOSE_TIME
	catches += 1
	dashes = 0
	_was_dashing = true  # dash, którym gracz wbiegł, się nie liczy
	if _snow:
		_snow.visible = false
	Sfx.play(&"snap", global_position)
	Effects.burst(get_parent(), global_position + Vector3(0, 0.3, 0), Color(0.93, 0.96, 1.0), 28)
	GameState.learn(scan_id(), "trap")
	var world := _world()
	if world and world.has_method("caged"):
		world.call("caged")


func _open() -> void:
	state = State.OPENING
	_timer = OPEN_TIME
	Sfx.play(&"snap", global_position)


## Trzyma farmera w środku klatki i wychładza go.
func _hold(player: Player, delta: float) -> void:
	if player == null:
		return
	var off := _flat(player.global_position - global_position)
	if off.length() > HOLD_RADIUS:
		var p := global_position + off.limit_length(HOLD_RADIUS)
		player.global_position = Vector3(p.x, player.global_position.y, p.z)
	player.velocity.x = 0.0
	player.velocity.z = 0.0
	player.push_velocity = Vector3.ZERO
	var world := _world()
	if world and world.has_method("chill"):
		world.call("chill", CHILL_PER_S * delta)


func _world() -> Node:
	var level := get_parent()
	return level.get_parent() if level else null


## Ułożenie liści: 0 = płasko (otwarta), 1 = klatka.
func _pose(k: float) -> void:
	var u := clampf(k, 0.0, 1.05)
	for i in _fronds.size():
		var rest: Basis = _fronds[i].get_meta("rest")
		_fronds[i].basis = Basis(_axes[i], -CLOSE_ANGLE * u) * rest
