class_name CombatPlayer
extends Player
## Gracz na arenie walki: ten sam Player, a dash i skok biorą zachowanie i liczby z CombatTuning.
## Warianty „roll” i „single” to dokładnie ruch z gry.

signal jumped(in_air: bool)
signal dashed
signal slammed(at: Vector3, speed: float)
## Atak trafił w czasie nietykalności dasha.
signal dodged

## Skok chwilę po zejściu z krawędzi i skok wciśnięty chwilę przed lądowaniem (s).
const COYOTE := 0.12
const BUFFER := 0.12

var tuning := CombatTuning.new()
var charges := 1.0
var air_jumps_left := 0
var slamming := false
var gliding := false
## Nie ginie (arena).
var immortal := false

## Luneta: 0 = zwykła kamera, 1 = pełne przybliżenie (kamera w hełmie, farmer niewidoczny).
var scope := 0.0
var scope_zoom := 6.0
var scoping := false
const SCOPE_TIME := 0.16

var _base_sensitivity := 0.0025
var _base_arm := 4.5
var _kick := 0.0
var _invuln := 0.0
var _carry := 0.0
var _coyote := 0.0
var _buffer := 0.0
var _jumping := false
var _blinking := false
var _dash_y := 0.0


func _install_model() -> void:
	if farmer_v1:
		super()
		return
	var model := _visual.get_node("Model")
	_animator = CombatAnimator.new()
	_animator.name = "Animator"
	add_child(_animator)
	if not _animator.setup(model):
		_animator.queue_free()
		_animator = null


func toggle_farmer_model() -> void:
	pass  # na arenie tylko farmer v2


func _ready() -> void:
	super()
	_base_sensitivity = mouse_sensitivity
	_base_arm = _spring_arm.spring_length
	apply_tuning()


## Po zmianie wariantu albo suwaka.
func apply_tuning() -> void:
	dash_speed = tuning.dash_value("speed")
	dash_time = tuning.dash_value("time")
	dash_cooldown = tuning.dash_value("cooldown")
	charges = minf(charges, max_charges()) if charges > 0.0 else 0.0
	jump_velocity = 5.5 if is_stock_jump() else speed_for(tuning.jump_value("height"))


func is_stock_jump() -> bool:
	return tuning.jump == &"single" and is_equal_approx(tuning.jump_value("height"), 1.5)


func speed_for(height: float) -> float:
	return sqrt(2.0 * _gravity * height)


func max_charges() -> float:
	return tuning.dash_value("charges")


func refill_dash() -> void:
	charges = minf(max_charges(), charges + 1.0)


func _physics_process(delta: float) -> void:
	var can_move := input_enabled and is_mouse_captured()
	charges = minf(max_charges(), charges + delta / maxf(dash_cooldown * dash_cooldown_scale, 0.01))
	_invuln = maxf(0.0, _invuln - delta)
	_tick_jump(delta, can_move)
	_tick_carry(delta)
	var was_air := not is_on_floor()
	var fall := velocity.y
	super(delta)
	if is_dashing() and tuning.dash_value("hover") > 0.0 and not is_on_floor():
		velocity.y = 0.0
	if _blinking and not is_dashing():
		_blinking = false
		_visual.visible = scope < 0.6
		# Pojawia się i staje (bez ślizgu z prędkości skoku).
		var flat := Vector2(velocity.x, velocity.z).limit_length(walk_speed)
		velocity = Vector3(flat.x, velocity.y, flat.y)
		Effects.burst(get_parent(), global_position + Vector3(0, 0.9, 0), Color(0.65, 1.0, 0.45), 26)
	if slamming and is_on_floor() and was_air:
		slamming = false
		slammed.emit(global_position, -fall)
	# Ile ładunków zostało: HUD czyta też stary licznik.
	dash_cooldown_left = 0.0 if charges >= 1.0 else (1.0 - charges) * dash_cooldown


func _tick_jump(delta: float, can_move: bool) -> void:
	if is_on_floor():
		_coyote = COYOTE
		air_jumps_left = int(tuning.jump_value("air_jumps"))
		_jumping = false
	else:
		_coyote = maxf(0.0, _coyote - delta)
	_buffer = maxf(0.0, _buffer - delta)
	var pressed := can_move and Input.is_action_just_pressed("jump")
	if pressed and is_on_floor():  # sam skok robi Player
		_jumping = true
		jumped.emit(false)
	elif pressed:
		if not try_air_jump():
			_buffer = BUFFER
	elif _buffer > 0.0 and is_on_floor() and tuning.jump != &"single":
		_buffer = 0.0
		_ground_jump()
	if can_move and Input.is_action_just_pressed("sprint") and not is_on_floor():
		slam()
	# Cięższy spadek i szybowanie.
	gliding = can_move and Input.is_action_pressed("jump") and wants_glide()
	if not is_on_floor() and not climb and velocity.y < 0.0 and not slamming:
		velocity.y -= _gravity * (tuning.jump_value("fall_gravity") - 1.0) * delta
		if gliding:
			velocity.y = maxf(velocity.y, -tuning.jump_value("glide_fall"))


func wants_glide() -> bool:
	return tuning.jump_value("glide_fall") > 0.0 and not is_on_floor() and velocity.y < 0.0 and not slamming


func _ground_jump() -> void:
	velocity.y = jump_velocity
	_jumping = true
	_coyote = 0.0
	jumped.emit(false)


## Skok w powietrzu: spóźniony z krawędzi (coyote) albo kolejny z zapasu.
func try_air_jump() -> bool:
	if vehicle or climb:
		return false
	if _coyote > 0.0 and not _jumping and tuning.jump != &"single":
		_ground_jump()
		return true
	if air_jumps_left <= 0:
		return false
	air_jumps_left -= 1
	slamming = false
	velocity.y = speed_for(tuning.jump_value("air_height"))
	# Drugi skok skręca tam, gdzie trzymasz klawisze.
	if move_direction.length_squared() > 0.01:
		var speed := maxf(Vector2(velocity.x, velocity.z).length(), walk_speed)
		velocity.x = move_direction.x * speed
		velocity.z = move_direction.z * speed
	_visual.scale = Vector3(0.82, 1.22, 0.82)
	create_tween().tween_property(_visual, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Effects.burst(get_parent(), global_position + Vector3(0, 0.1, 0), Color(0.75, 1.0, 0.6), 16)
	Sfx.play(&"dash", global_position)
	jumped.emit(true)
	return true


func slam() -> bool:
	if is_on_floor() or slamming or tuning.jump_value("slam_speed") <= 0.0:
		return false
	slamming = true
	_dash_left = 0.0
	velocity = Vector3(0.0, -tuning.jump_value("slam_speed"), 0.0)
	return true


# --- Dash ------------------------------------------------------------------------

func dash(direction := Vector3.ZERO) -> bool:
	if charges < 1.0 or is_dashing() or slamming:
		return false
	dash_cooldown_left = 0.0
	if not super(direction):
		return false
	charges -= 1.0
	_invuln = tuning.dash_value("invuln")
	if tuning.dash_value("hover") > 0.0:
		velocity.y = 0.0
	_carry = tuning.dash_value("carry") + dash_time if tuning.dash_value("carry") > 0.0 else 0.0
	if tuning.dash == &"blink":
		_blinking = true
		_visual.visible = false
	dashed.emit()
	return true


## Ślizg: po dashu mała przyczepność, więc prędkość zostaje i można z niej wyskoczyć.
func _tick_carry(delta: float) -> void:
	if _carry > 0.0:
		_carry -= delta
		traction = 0.12 if _carry > 0.0 else 1.0


func is_invulnerable() -> bool:
	return _invuln > 0.0


func take_damage(amount: float, from := Vector3.INF, silent := false) -> void:
	if not silent and is_invulnerable():
		dodged.emit()
		return
	if immortal:
		amount = minf(amount, maxf(0.0, health - 1.0))
	super(amount, from, silent)


## Odrzut przy ataku też nie działa w uniku.
func knockback(from: Vector3, force := 8.0) -> void:
	if not is_invulnerable():
		super(from, force)


## Cięcie: farmer staje przodem do celownika. Bez celowania (_aim_time), bo jego poza z pistoletem skręcałaby tułów.
# --- Luneta ------------------------------------------------------------------------

## Trzymanie lunety; dash, uderzenie w ziemię i szybki bieg ją przerywają.
func set_scoping(on: bool, zoom := 6.0, walk := 1.0) -> void:
	scoping = on and not is_dashing() and not slamming
	scope_zoom = zoom
	speed_multiplier = walk if scoping else 1.0
	if scoping:
		stop_sprint()


func _process(delta: float) -> void:
	super(delta)
	var before := scope
	scope = move_toward(scope, 1.0 if scoping else 0.0, delta / SCOPE_TIME)
	if scope > 0.0 or before > 0.0:
		var k := smoothstep(0.0, 1.0, scope)
		_spring_arm.spring_length = lerpf(_base_arm, 0.0, k)
		_visual.visible = scope < 0.6 and not _blinking
		# Czułość maleje razem z polem widzenia: ruch myszy przesuwa obraz tak samo szybko.
		mouse_sensitivity = _base_sensitivity / lerpf(1.0, scope_zoom, k)
	if _kick > 0.0:
		var back := _kick * minf(delta * 7.0, 1.0)
		_kick -= back
		_pitch.rotation.x -= back


## Kopnięcie broni: celownik podskakuje i wraca.
func kick(degrees: float) -> void:
	_kick += deg_to_rad(degrees)
	_pitch.rotation.x += deg_to_rad(degrees)


## Pole widzenia kamery (stopnie) z przybliżeniem lunety.
func scoped_fov(base: float) -> float:
	var zoom := pow(scope_zoom, smoothstep(0.0, 1.0, scope))
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(base) * 0.5) / zoom))


func play_slash(combo := 1) -> void:
	_aim_time = 0.0
	_visual.rotation.y = _yaw.rotation.y
	if _animator is CombatAnimator:
		(_animator as CombatAnimator).slash(combo)
