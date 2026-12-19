class_name Steamtusk
extends ForestCreature
## Steamtusk (mini-boss Parujących Źródeł, opcjonalny): niski garb w łuskach z trawertynu na sześciu krępych nogach,
## promienista paszcza z parą dużych kłów. Śpi w największym basenie; budzi się, gdy gracz wejdzie do basenu albo strzeli.
## Faza 1 (szarże): obraca się do gracza, łuski unoszą się, spod nich bucha żar i para (1 s zapowiedzi), szarża w linii
## przez tarasy (20 obrażeń, odrzut). Po szarży stoi zdyszany z uniesionymi łuskami: świecące szpary = słaby punkt (×2).
## Faza 2 (poniżej 50%): wraca do basenu i nurkuje; na tarasach biją gejzery (krąg bąbli 1,2 s, wrzątek parzy, para
## grzeje). Co trzy gejzery wynurza się na chwilę (×2). Pokonany: nasiona Heater Bloom i Thermal Pepper.

signal defeated
signal phase_changed(phase: int)

enum State { SLEEP, TURN, VENT, CHARGE, WINDED, RETURN, SUBMERGED, SURFACED }

const MODEL := "steamtusk"
const MODEL_VENT := "steamtusk_vent"
const WAKE_RADIUS := 3.0
const TURN_TIME := 0.7
const VENT_TIME := 1.0
const CHARGE_SPEED := 11.0
const CHARGE_MAX := 16.0
const WINDED_TIME := 2.5
const WALK_SPEED := 3.0
const HIT_RADIUS := 2.3
const DAMAGE := 20.0
const KNOCKBACK := 18.0
const WEAK_MULT := 2.0
const GEYSER_GAP := 1.6
const GEYSERS_PER_DIVE := 3
const SURFACE_TIME := 4.0
const SUBMERGE_DEPTH := 1.6

var state: State = State.SLEEP
var phase := 1
## Basen-legowisko: środek (na poziomie wody) i promień.
var pool_center := Vector3.ZERO
var pool_radius := 6.0
## Miejsca na gejzery (środki basenów Parujących Źródeł, x, y = poziom wody, z) i ich promienie (w).
var geyser_spots: Array[Vector4] = []
var charges := 0
var geysers := 0

var _t := 0.0
var _timer := 0.0
var _charge_dir := Vector3.FORWARD
var _charge_left := 0.0
var _hit_done := false
var _calm: Node3D
var _vent: Node3D
var _calm_parts: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _steam: GPUParticles3D
var _light: OmniLight3D
var _walk := 0.0
var _geyser_count := 0


func _ready() -> void:
	max_health = 360.0
	super._ready()
	collision_mask = 0


func scan_id() -> StringName:
	return &"steamtusk"


func scan_name() -> String:
	return "Steamtusk"


func _build() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 1.0
	shape.height = 3.6
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.rotation.x = PI / 2.0
	collision.position = Vector3(0, 1.0, 0)
	add_child(collision)
	_model = Node3D.new()
	add_child(_model)
	_calm = PeaksProps.instance(MODEL)
	_model.add_child(_calm)
	_vent = PeaksProps.instance(MODEL_VENT)
	_vent.visible = false
	_model.add_child(_vent)
	for n in ["Detail", "Scales"]:
		var part := _calm.find_child(n, true, false) as Node3D
		if part:
			_calm_parts.append(part)
	for k in 6:
		var leg := _calm.find_child("Leg%d" % k, true, false) as Node3D
		if leg:
			_legs.append(leg)
	_steam = PeaksProps.steam(1.4, 22, 1.4, Vector2.ZERO, 0.8)
	_steam.position = Vector3(0, 1.6, 0)
	_steam.amount_ratio = 0.25
	_model.add_child(_steam)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.45, 0.15)
	_light.omni_range = 6.0
	_light.light_energy = 0.3
	_light.position = Vector3(0, 1.5, 0)
	add_child(_light)


func awake() -> bool:
	return state != State.SLEEP and not dead


## Słaby punkt otwarty: zdyszany po szarży (uniesione łuski) albo wynurzony w fazie 2.
func is_weak() -> bool:
	return state == State.WINDED or state == State.SURFACED


func _drop_entry() -> Dictionary:
	return {}


func take_hit(amount: float, from := Vector3.INF) -> bool:
	if dead:
		return false
	if state == State.SUBMERGED:
		return false  # pod wodą kule się odbijają
	if state == State.SLEEP:
		_wake()
	if is_weak():
		GameState.learn(scan_id(), "weak")
	var lethal := super.take_hit(amount * (WEAK_MULT if is_weak() else 1.0), from)
	if not lethal and phase == 1 and health <= max_health * 0.5:
		phase = 2
		state = State.RETURN
		_set_vent(false)
		phase_changed.emit(2)
	return lethal


func _die() -> void:
	super._die()
	defeated.emit()


func _death_effect() -> void:
	Effects.burst(get_parent(), global_position + Vector3(0, 1.2, 0), Color(1.0, 0.6, 0.3), 40)
	Effects.burst(get_parent(), global_position + Vector3(0, 1.6, 0), Color(0.95, 0.95, 1.0), 30)


func _wake() -> void:
	if state != State.SLEEP:
		return
	state = State.TURN
	_timer = TURN_TIME
	Sfx.play(&"alarm", global_position)  # zastępczo: ryk (dźwięki robi autor)


func _physics_process(delta: float) -> void:
	_t += delta
	_tick_status(delta)
	if dead:
		return
	var player := _player()
	if player == null:
		return
	var to := _flat(player.global_position - global_position)
	var moving := 0.0
	if is_stunned() and state != State.SUBMERGED:
		_animate(delta, 0.0)
		return
	match state:
		State.SLEEP:
			global_position.y = _ground(global_position.x, global_position.z)
			if to.length() < pool_radius + WAKE_RADIUS:
				_wake()
		State.TURN:
			_face(to, delta, 5.0)
			global_position.y = _ground(global_position.x, global_position.z)
			_timer -= delta
			if _timer <= 0.0:
				state = State.VENT
				_timer = VENT_TIME
				_set_vent(true)
				Effects.burst(get_parent(), global_position + Vector3(0, 1.8, 0), Color(0.95, 0.95, 1.0), 20)
		State.VENT:  # łuski w górę, żar i para: zaraz szarża
			_face(to, delta, 3.0)
			global_position.y = _ground(global_position.x, global_position.z)
			_timer -= delta
			_model.position.x = sin(_t * 40.0) * 0.04
			if _timer <= 0.0:
				_model.position.x = 0.0
				state = State.CHARGE
				_charge_dir = Vector3(sin(rotation.y), 0, cos(rotation.y))
				_charge_left = CHARGE_MAX
				_hit_done = false
				charges += 1
				Sfx.play(&"dash", global_position)
				GameState.learn(scan_id(), "charge")
		State.CHARGE:
			var step := _charge_dir * CHARGE_SPEED * delta
			var next := global_position + step
			var h0 := _ground(global_position.x, global_position.z)
			var h1 := _ground(next.x, next.z)
			if h1 - h0 > 0.8 or _charge_left <= 0.0:  # ściana tarasu albo koniec rozpędu
				_end_charge()
			else:
				global_position = Vector3(next.x, h1, next.z)
				_charge_left -= step.length()
				moving = 2.0
				if not _hit_done and (player.global_position + Vector3(0, 0.8, 0)).distance_to(global_position + Vector3(0, 1.0, 0)) < HIT_RADIUS:
					_hit_done = true
					if _hurt(player, DAMAGE):
						player.knockback(global_position, KNOCKBACK)
					_end_charge()
		State.WINDED:  # zdyszany, łuski uniesione: słaby punkt
			global_position.y = _ground(global_position.x, global_position.z)
			_timer -= delta
			if _timer <= 0.0:
				_set_vent(false)
				state = State.TURN
				_timer = TURN_TIME
		State.RETURN:  # faza 2: wraca do basenu
			var back := _flat(pool_center - global_position)
			if back.length() < 0.6:
				state = State.SUBMERGED
				_timer = GEYSER_GAP
				_geyser_count = 0
				Effects.burst(get_parent(), global_position + Vector3(0, 0.5, 0), Color(0.9, 0.95, 1.0), 30)
			else:
				_face(back, delta, 4.0)
				global_position += back.normalized() * minf(WALK_SPEED * delta, back.length())
				global_position.y = _ground(global_position.x, global_position.z)
				moving = 1.0
		State.SUBMERGED:  # pod wodą: gejzery na tarasach
			global_position.y = lerpf(global_position.y, pool_center.y - SUBMERGE_DEPTH, minf(delta * 3.0, 1.0))
			_timer -= delta
			if _timer <= 0.0:
				if _geyser_count >= GEYSERS_PER_DIVE:
					state = State.SURFACED
					_timer = SURFACE_TIME
					_set_vent(true)
					Effects.burst(get_parent(), global_position + Vector3(0, 1.5, 0), Color(0.9, 0.95, 1.0), 30)
				else:
					_spawn_geyser(player)
					_geyser_count += 1
					_timer = GEYSER_GAP
		State.SURFACED:  # wynurzony na chwilę: świecące szpary, ×2
			global_position.y = lerpf(global_position.y, _ground(global_position.x, global_position.z), minf(delta * 4.0, 1.0))
			_face(to, delta, 2.0)
			_timer -= delta
			if _timer <= 0.0:
				_set_vent(false)
				state = State.SUBMERGED
				_timer = GEYSER_GAP
				_geyser_count = 0
	_animate(delta, moving)


func _end_charge() -> void:
	state = State.WINDED
	_timer = WINDED_TIME
	Effects.burst(get_parent(), global_position + Vector3(0, 0.4, 0) + _charge_dir * 1.6, Color(0.93, 0.9, 0.85), 20)


## Gejzer: przy graczu, jeśli stoi w źródłach (na tarasie albo w basenie), inaczej w losowym basenie.
func _spawn_geyser(player: Player) -> void:
	geysers += 1
	var at := Vector3.INF
	var pp := player.global_position
	for spot in geyser_spots:
		if Vector2(pp.x - spot.x, pp.z - spot.z).length() < spot.w + 3.0:
			at = Vector3(pp.x + randf_range(-1.0, 1.0), spot.y, pp.z + randf_range(-1.0, 1.0))
			break
	if at == Vector3.INF and not geyser_spots.is_empty():
		var s: Vector4 = geyser_spots[randi() % geyser_spots.size()]
		at = Vector3(s.x + randf_range(-s.w, s.w) * 0.5, s.y, s.z + randf_range(-s.w, s.w) * 0.5)
	if at == Vector3.INF:
		return
	var g := Geyser.new()
	get_parent().add_child(g)
	g.global_position = Vector3(at.x, maxf(at.y, _ground(at.x, at.z)), at.z)


func _face(to: Vector3, delta: float, speed: float) -> void:
	if to.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(delta * speed, 1.0))


## Łuski uniesione (model z uniesionymi łuskami, więcej pary, żar) albo opuszczone.
func _set_vent(on: bool) -> void:
	_vent.visible = on
	for part in _calm_parts:
		part.visible = not on
	_steam.amount_ratio = 1.0 if on else 0.25
	_light.light_energy = 3.0 if on else 0.3


## Chód: nogi parami na przemian (szybciej w szarży), garb kołysze się, w miejscu oddycha.
func _animate(delta: float, moving: float) -> void:
	if _flash_t > 0.0:
		return
	_walk += delta * 7.0 * moving
	for k in _legs.size():
		var ph := _walk + (PI if (k + int(k / 2.0)) % 2 else 0.0)
		_legs[k].rotation.x = sin(ph) * 0.35 * minf(moving, 1.0)
	var breathe := 1.0 + sin(_t * 1.6) * 0.015
	_model.scale = Vector3(breathe, 2.0 - breathe, breathe)
	_model.rotation.z = sin(_walk) * 0.04 * minf(moving, 1.0)
	if is_stunned():
		_model.rotation.z = sin(_t * 18.0) * 0.05
