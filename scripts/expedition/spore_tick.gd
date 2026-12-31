class_name SporeTick
extends ForestCreature
## Spore Tick: wielki kleszcz (3 m) z odwłokiem pełnym świecących woreczków zarodników. Rzadki, za to groźny.
## Chodzi także po stromych ścianach. Z kilku metrów przysiada, na ziemi pojawia się czerwony krąg, potem skacze
## w to miejsce. Trafienie: obrażenia i duża dawka zarodników (halucynacje; Spore Mask chroni).
## Po skoku chwilę dochodzi do siebie: wtedy najłatwiej trafić w worek. Przy śmierci pęka fioletowym puffem.

enum State { WALK, CROUCH, LEAP, REST }

const MODEL := preload("res://art/models/forest/spore_tick.glb")
## Wszystkie liczby Spore Ticka, do strojenia przez autora.
const TUNE := {
	"health": 90.0,
	"size": 2.4,  # razy model (1,3 m)
	"speed": 4.4,
	"leap_from": 8.0,  # z ilu metrów skacze
	"crouch": 0.85,  # zapowiedź
	"aim_until": 0.75,  # przez jaką część przysiadu jeszcze celuje
	"lead": 0.55,  # ile sekund ruchu gracza przewiduje
	"air": 0.65,
	"radius": 1.7,
	"damage": 20.0,
	"rest": 1.0,
	"cooldown": 1.0,
	"dose": 0.25,
	"fiber": 3,
}

var state: State = State.WALK
var leaps := 0
var hits := 0
## Miejsce trafienia (ustawia broń przed take_hit).
var last_hit_point := Vector3.INF

var _t := 0.0
var _cooldown := 1.0
var _timer := 0.0
var _aim := Vector3.ZERO
var _shape: Node3D
var _mark: GroundMark


func _ready() -> void:
	max_health = TUNE["health"]
	super._ready()
	floor_max_angle = deg_to_rad(80.0)  # wspina się po ścianach
	floor_snap_length = 0.8
	_mark = GroundMark.new()
	add_child(_mark)


func scan_id() -> StringName:
	return &"spore_tick"


func scan_name() -> String:
	return "Spore Tick"


## Czubek worka na grzbiecie: widać go też od przodu, nad pancerzem.
func crit_spot() -> Array:
	return [_model, Vector3(0, 0.49, -0.2) * float(TUNE["size"]), 0.26]


func _build() -> void:
	var shape := SphereShape3D.new()
	shape.radius = 0.7
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.7
	add_child(collision)
	# Baza sama zmienia skalę `_model` przy trafieniu, więc rozmiar siedzi w dziecku.
	_model = Node3D.new()
	add_child(_model)
	_shape = MODEL.instantiate() as Node3D
	_shape.scale = Vector3.ONE * float(TUNE["size"])
	_model.add_child(_shape)
	ForestProps.apply(_shape, "spore_tick")


func attack_tell() -> float:
	if state == State.CROUCH:
		return clampf(1.0 - _timer / float(TUNE["crouch"]), 0.0, 1.0)
	return 1.0 if state == State.LEAP else -1.0


func attack_zone() -> Array:
	return [_aim, TUNE["radius"]] if state == State.CROUCH or state == State.LEAP else []


func take_hit(amount: float, from := Vector3.INF) -> bool:
	var crit := not dead and not phantom and HeadSpot.struck(self, last_hit_point, _player())
	last_hit_point = Vector3.INF
	if crit:
		Effects.burst(get_parent(), HeadSpot.of(self).global_position, GroundMark.COLOR, 14)
	return super.take_hit(amount * (2.0 if crit else 1.0), from)


func _physics_process(delta: float) -> void:
	_t += delta
	_tick_status(delta)
	if not is_on_floor():
		velocity.y -= _gravity * delta
	if dead:
		_mark.visible = false
		velocity = Vector3(0, minf(velocity.y, 0.0), 0)
		move_and_slide()
		return
	_cooldown -= delta
	_timer -= delta
	var player := _player()
	var move := Vector3.ZERO
	if state == State.LEAP:
		if (is_on_floor() and velocity.y <= 0.0) or _timer < -2.0:
			_land(player)
		move_and_slide()
		return
	if is_stunned():
		if state == State.CROUCH:
			_calm(State.WALK)
	elif player:
		match state:
			State.WALK:
				var flat := _flat(player.global_position - global_position)
				_face(player.global_position, delta)
				if flat.length() < float(TUNE["leap_from"]) and _cooldown <= 0.0 and is_on_floor() and _may_attack():
					state = State.CROUCH
					_timer = _tell_time(TUNE["crouch"])
					_aim = player.global_position
					Sfx.play(&"bite", global_position)
				elif flat.length() < 3.0:  # czeka na skok: krąży, zamiast stać na graczu
					move = _circle_dir(flat, 4.0) * float(TUNE["speed"]) * 0.6
				else:
					move = _toward(player.global_position) * float(TUNE["speed"])
			State.CROUCH:
				var k := attack_tell()
				if k < float(TUNE["aim_until"]):
					var goal := player.global_position + _flat(player.velocity).limit_length(6.0) * float(TUNE["lead"])
					var off := _flat(goal - global_position).limit_length(float(TUNE["leap_from"]) + 1.5)
					goal = global_position + off
					_aim = _aim.lerp(goal, 1.0 - exp(-delta * 10.0))
					_aim.y = _ground(_aim.x, _aim.z) if ground_height.is_valid() else player.global_position.y
				_face(_aim, delta)
				_mark.show_at(_aim, TUNE["radius"], k, _under)
				if _timer <= 0.0:
					_leap()
					move_and_slide()
					return
			State.REST:
				if _timer <= 0.0:
					_calm(State.WALK)
	velocity.x = move.x
	velocity.z = move.z
	move_and_slide()
	_pose(move.length() / float(TUNE["speed"]), delta)


## Skok po łuku dokładnie w środek kręgu.
func _leap() -> void:
	var air: float = TUNE["air"]
	var to := _aim - global_position
	velocity = _flat(to) / air + Vector3(0, to.y / air + _gravity * air * 0.5, 0)
	state = State.LEAP
	_timer = air
	leaps += 1
	_shape.rotation.x = 0.0
	_shape.scale = Vector3.ONE * float(TUNE["size"])
	Sfx.play(&"dash", global_position, 0.1)


func _land(player: Player) -> void:
	if player and _flat(player.global_position - global_position).length() < float(TUNE["radius"]) + 0.3 \
			and absf(player.global_position.y - global_position.y) < 1.4 and _hurt(player, TUNE["damage"]):
		hits += 1
		GameState.learn(&"spore_tick", "bite")
		_dose(TUNE["dose"])
	Effects.burst(get_parent(), global_position + Vector3(0, 0.3, 0), Color(0.75, 0.4, 1.0), 16)
	Sfx.play(&"snap", global_position)
	_calm(State.REST)
	_timer = TUNE["rest"]
	_cooldown = float(TUNE["rest"]) + float(TUNE["cooldown"])
	velocity = Vector3.ZERO


func _calm(next: State) -> void:
	state = next
	_mark.visible = false


func _face(at: Vector3, delta: float) -> void:
	var flat := _flat(at - global_position)
	if flat.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(flat.x, flat.z), minf(delta * 8.0, 1.0))


## Podłoże pod kręgiem; bez reżysera (fantom, testy) płasko na wysokości celu.
func _under(x: float, z: float) -> float:
	return _ground(x, z) if ground_height.is_valid() else _aim.y


## Chód: podryg. Przysiad: opada i zadziera przód. Po skoku: przyklapnięty.
func _pose(walk: float, delta: float) -> void:
	var crouch := attack_tell() if state == State.CROUCH else 0.0
	var flat := 0.35 * crouch + (0.22 if state == State.REST else 0.0)
	var size: float = TUNE["size"]
	_shape.scale = _shape.scale.lerp(Vector3(size * (1.0 + flat * 0.3), size * (1.0 - flat), size * (1.0 + flat * 0.3)), minf(delta * 14.0, 1.0))
	_shape.rotation.x = lerpf(_shape.rotation.x, -0.3 * crouch, minf(delta * 14.0, 1.0))
	_shape.position.y = absf(sin(_t * 11.0)) * 0.1 * clampf(walk, 0.0, 1.0)


## Dawka zarodników dla gracza (halucynacje).
func _dose(amount := 0.25) -> void:
	var h := get_tree().get_first_node_in_group("hallucination") as Hallucination
	if h:
		h.add(amount)


func _drop_entry() -> Dictionary:
	return Pickup.entry_for(&"mycelium_fiber", TUNE["fiber"])


func _death_effect() -> void:
	Effects.burst(get_parent(), global_position + Vector3(0, 0.9, 0), Color(0.75, 0.4, 1.0), 40)
	var player := _player()
	if player and player.global_position.distance_to(global_position) < 3.0:
		_dose(0.12)
