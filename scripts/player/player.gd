class_name Player
extends CharacterBody3D
## Postać gracza: ruch względem kamery, skok, kamera TPP za plecami
## (SpringArm3D, więc kamera nie przenika przez ściany) i Kondycja (zdrowie).
## Sterowanie jak w Risk of Rain 2: Ctrl włącza bieg (trwa, dopóki się ruszasz
## i nie strzelasz), Shift robi dash z czasem odnowienia.

signal health_changed(health: float, max_health: float)
signal died

@export var max_health := 100.0
@export var walk_speed := 5.0
@export var sprint_speed := 8.5
@export var jump_velocity := 5.5
@export var acceleration := 12.0
@export var turn_speed := 12.0
@export var dash_speed := 17.0
@export var dash_time := 0.18
@export var dash_cooldown := 2.0
@export var mouse_sensitivity := 0.0025
@export var min_pitch_deg := -70.0
@export var max_pitch_deg := 20.0

## Wyłączane np. podczas przejścia na wyprawę.
var input_enabled := true
## Pojazd, w którym gracz siedzi (Tractor); null = pieszo. Pojazd sam ustawia pozycję gracza.
var vehicle: Node3D = null
## Kondycja: spada od ataków i burzy na wyprawie.
var health := 100.0
## Mnożnik prędkości (ulepszenie wyprawy "Turbo-buty").
var speed_multiplier := 1.0
## Mnożnik od terenu (np. woda na bagnach spowalnia); ustawia go poziom, niezależnie od ulepszeń.
var terrain_multiplier := 1.0
## Chwilowe spowolnienie (np. spojrzenie Bog Basiliska); wraca do 1 po `slow_left` s (patrz slow()).
var slow_multiplier := 1.0
var slow_left := 0.0
## Bieg włączony Ctrl; gaśnie, gdy przestajesz się ruszać albo strzelasz.
var sprinting := false
## Ile sekund do kolejnego dasha (0 = gotowy).
var dash_cooldown_left := 0.0

var _dash_left := 0.0
var _dash_direction := Vector3.ZERO
## Po strzale postać przez chwilę patrzy tam, gdzie celuje kamera (jak w RoR2).
var _aim_time := 0.0
var _animator: PlayerAnimator

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _hurt_cooldown := 0.0

## Kroki: co ile metrów odgłos kroku (chód / bieg).
const STEP_WALK := 1.7
const STEP_RUN := 2.4
var _step_distance := 0.0
var _was_on_floor := true

## PlayerInteraction w bazie, ExpeditionInteraction na wyprawie.
@onready var interaction: Node = $Interaction
@onready var camera: Camera3D = $CameraPivot/CameraPitch/SpringArm3D/Camera3D
@onready var _visual: Node3D = $Visual
@onready var _yaw: Node3D = $CameraPivot
@onready var _pitch: Node3D = $CameraPivot/CameraPitch
@onready var _spring_arm: SpringArm3D = $CameraPivot/CameraPitch/SpringArm3D


## Latarka na hełmie: świeci tam, gdzie patrzy kamera (płynnie, bez kołysania
## w biegu); włącza się o zmierzchu, F gasi ją i zapala.
const FLASHLIGHT_ENERGY := 5.0
## Jak szybko snop dogania kierunek kamery (większe = ostrzej).
const FLASHLIGHT_FOLLOW := 9.0
## Warstwa renderowania modelu gracza: latarka nie rzuca jego cienia (migał w biegu).
const PLAYER_LAYER := 2
var flashlight: SpotLight3D


func _ready() -> void:
	health = max_health
	_build_flashlight()
	_spring_arm.add_excluded_object(get_rid())
	capture_mouse()
	var model := _visual.get_node_or_null("Model")
	if model:
		_animator = PlayerAnimator.new()
		_animator.name = "Animator"
		add_child(_animator)
		if not _animator.setup(model):
			_animator.queue_free()
			_animator = null


func _build_flashlight() -> void:
	flashlight = SpotLight3D.new()
	flashlight.name = "Flashlight"
	flashlight.light_color = Color(1.0, 0.95, 0.82)
	flashlight.spot_range = 24.0
	flashlight.spot_angle = 30.0
	flashlight.spot_attenuation = 0.6
	flashlight.spot_angle_attenuation = 1.6
	flashlight.shadow_enabled = true
	# Model gracza na osobnej warstwie i bez cienia od latarki (inaczej kapelusz i ręce
	# rzucają skaczące cienie w biegu).
	for node in _visual.find_children("*", "VisualInstance3D", true, false):
		(node as VisualInstance3D).layers = 1 | (1 << (PLAYER_LAYER - 1))
	flashlight.set("shadow_caster_mask", 0xFFFFF & ~(1 << (PLAYER_LAYER - 1)))
	add_child(flashlight)
	flashlight.position = _flashlight_anchor()
	flashlight.basis = _flashlight_aim()
	_update_flashlight()


## Punkt przed hełmem (nie zależy od animacji ani obrotu modelu).
func _flashlight_anchor() -> Vector3:
	var forward := -_yaw.global_basis.z
	forward.y = 0.0
	return Vector3(0, 1.75, 0) + forward.normalized() * 0.35


## Kierunek kamery, lekko w dół (pod nogi i przed siebie).
func _flashlight_aim() -> Basis:
	var pitch := clampf(_pitch.rotation.x * 0.6 - deg_to_rad(14.0), deg_to_rad(-45.0), deg_to_rad(10.0))
	return Basis.from_euler(Vector3(pitch, _yaw.rotation.y, 0.0))


func _update_flashlight() -> void:
	var bright := GameState.has_upgrade(&"lamp_mk2")
	flashlight.spot_range = 36.0 if bright else 24.0
	flashlight.spot_angle = 36.0 if bright else 30.0
	var night := GameState.night_amount(GameState.time_of_day)
	flashlight.visible = night > 0.05 and GameState.flashlight_on
	flashlight.light_energy = FLASHLIGHT_ENERGY * night


func _process(delta: float) -> void:
	_update_flashlight()
	var k := clampf(FLASHLIGHT_FOLLOW * delta, 0.0, 1.0)
	flashlight.position = flashlight.position.lerp(_flashlight_anchor(), k)
	flashlight.basis = Basis(flashlight.basis.get_rotation_quaternion().slerp(_flashlight_aim().get_rotation_quaternion(), k))


func toggle_flashlight() -> void:
	GameState.flashlight_on = not GameState.flashlight_on
	Sfx.play(&"flashlight", global_position)
	_update_flashlight()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and is_mouse_captured():
		var motion := event as InputEventMouseMotion
		_yaw.rotate_y(-motion.relative.x * mouse_sensitivity)
		_pitch.rotation.x = clampf(
			_pitch.rotation.x - motion.relative.y * mouse_sensitivity,
			deg_to_rad(min_pitch_deg), deg_to_rad(max_pitch_deg))
	elif event.is_action_pressed("flashlight"):
		toggle_flashlight()
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and not is_mouse_captured():
		capture_mouse()
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	_hurt_cooldown -= delta
	if vehicle:
		velocity = Vector3.ZERO
		_visual.rotation.y = vehicle.global_rotation.y
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta

	dash_cooldown_left = maxf(0.0, dash_cooldown_left - delta)
	if slow_left > 0.0:
		slow_left -= delta
		if slow_left <= 0.0:
			slow_multiplier = 1.0
	var can_move := input_enabled and is_mouse_captured()
	if can_move and Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	var input := Vector2.ZERO
	if can_move:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (Basis(Vector3.UP, _yaw.rotation.y) * Vector3(input.x, 0.0, input.y)).normalized()
	if can_move and Input.is_action_just_pressed("sprint"):
		sprinting = true
	if input.length_squared() < 0.01:
		sprinting = false
	if can_move and Input.is_action_just_pressed("dash"):
		dash(direction)

	if _dash_left > 0.0:
		_dash_left -= delta
		velocity.x = _dash_direction.x * dash_speed
		velocity.z = _dash_direction.z * dash_speed
	else:
		var speed := (sprint_speed if sprinting else walk_speed) * speed_multiplier * terrain_multiplier * slow_multiplier
		var horizontal := Vector3(velocity.x, 0.0, velocity.z)
		horizontal = horizontal.lerp(direction * speed, clampf(acceleration * delta, 0.0, 1.0))
		velocity.x = horizontal.x
		velocity.z = horizontal.z
	move_and_slide()
	_update_steps(delta)

	_aim_time = maxf(0.0, _aim_time - delta)
	if _aim_time > 0.0 and _dash_left <= 0.0:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, _yaw.rotation.y, clampf(turn_speed * 1.5 * delta, 0.0, 1.0))
	elif direction.length_squared() > 0.01:
		var target_yaw := atan2(-direction.x, -direction.z)
		_visual.rotation.y = lerp_angle(_visual.rotation.y, target_yaw, clampf(turn_speed * delta, 0.0, 1.0))
	if _animator:
		_animator.tick(delta, is_on_floor())
		_animator.update(self)


# --- Kroki -------------------------------------------------------------------

func _update_steps(delta: float) -> void:
	var on_floor := is_on_floor()
	if on_floor and not _was_on_floor:
		_step()
	_was_on_floor = on_floor
	if not on_floor or _dash_left > 0.0:
		return
	var speed := Vector2(velocity.x, velocity.z).length()
	if speed < 0.6:
		# Po zatrzymaniu pierwszy krok pada szybko.
		_step_distance = STEP_WALK * 0.6
		return
	_step_distance += speed * delta
	if _step_distance >= (STEP_RUN if sprinting else STEP_WALK):
		_step_distance = 0.0
		_step()


func _step() -> void:
	var id := &"step_run" if sprinting else (&"step_soil" if on_tilled_soil() else &"step_grass")
	Sfx.play(id, global_position)


## Czy gracz stoi na zaoranej grządce (węzły w grupie "tilled").
func on_tilled_soil() -> bool:
	for node in get_tree().get_nodes_in_group("tilled"):
		var mesh := node as MeshInstance3D
		if mesh == null:
			continue
		var box := mesh.global_transform * mesh.get_aabb()
		if global_position.x >= box.position.x and global_position.x <= box.end.x 				and global_position.z >= box.position.z and global_position.z <= box.end.z:
			return true
	return false


# --- Ruch specjalny ----------------------------------------------------------

# --- Pojazdy -----------------------------------------------------------------

## Kamera dalej za pojazdem, żeby było widać traktor i siewnik.
const VEHICLE_CAMERA_DISTANCE := 7.5
const CAMERA_DISTANCE := 4.5


func enter_vehicle(target: Node3D) -> void:
	vehicle = target
	velocity = Vector3.ZERO
	sprinting = false
	_dash_left = 0.0
	($Collision as CollisionShape3D).set_deferred("disabled", true)
	if target is CollisionObject3D:
		_spring_arm.add_excluded_object((target as CollisionObject3D).get_rid())
	_spring_arm.spring_length = VEHICLE_CAMERA_DISTANCE
	if _animator:
		_animator.set_seated(true)


func exit_vehicle(at: Vector3) -> void:
	if vehicle is CollisionObject3D:
		_spring_arm.remove_excluded_object((vehicle as CollisionObject3D).get_rid())
	vehicle = null
	global_position = at
	velocity = Vector3.ZERO
	($Collision as CollisionShape3D).set_deferred("disabled", false)
	_spring_arm.spring_length = CAMERA_DISTANCE
	if _animator:
		_animator.set_seated(false)


func in_vehicle() -> bool:
	return vehicle != null


## Dash w kierunku ruchu (bez wciśniętego kierunku: tam, gdzie patrzy kamera).
func dash(direction := Vector3.ZERO) -> bool:
	if vehicle or dash_cooldown_left > 0.0:
		return false
	if direction.length_squared() < 0.01:
		direction = Basis(Vector3.UP, _yaw.rotation.y) * Vector3.FORWARD
	_dash_direction = Vector3(direction.x, 0.0, direction.z).normalized()
	_dash_left = dash_time
	dash_cooldown_left = dash_cooldown
	_visual.rotation.y = atan2(-_dash_direction.x, -_dash_direction.z)
	_visual.scale = Vector3(0.8, 0.9, 1.3)
	create_tween().tween_property(_visual, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play(&"dash", global_position)
	Effects.burst(get_parent(), global_position + Vector3(0, 0.2, 0), Color(0.85, 0.85, 0.9), 10)
	return true


## Spowolnij do `mult` prędkości na `seconds` s (silniejsze spowolnienie wygrywa).
func slow(mult: float, seconds: float) -> void:
	if slow_left <= 0.0 or mult <= slow_multiplier:
		slow_multiplier = mult
	slow_left = maxf(slow_left, seconds)


func is_dashing() -> bool:
	return _dash_left > 0.0


## Strzał i inne akcje bojowe przerywają bieg (jak w RoR2).
func stop_sprint() -> void:
	sprinting = false


## Animacja strzału na górze ciała + obrót w stronę celowania.
func play_shoot() -> void:
	_aim_time = 0.8
	if _animator:
		_animator.shoot()


func animation_state() -> StringName:
	return _animator.state if _animator else &""


# --- Kondycja ----------------------------------------------------------------

## Obrażenia. `silent` = ciągłe obrażenia (burza): bez odrzutu, dźwięku i przerwy.
## Waders (ulepszenie z Bagien Mgieł): kombinezon i buty farmera wyglądają jak gumowe spodniobuty po pierś
## (te same siatki, więc gną się z modelem). Materiały to kopie stylizowanych, tylko kolor i połysk gumy.
const WADERS_BIB := Color(0.16, 0.2, 0.12)
const WADERS_BOOT := Color(0.11, 0.13, 0.08)
var waders := false


func set_waders(on: bool) -> void:
	waders = on
	for node in _visual.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if src == null:
				continue
			var bib := src.resource_name.begins_with("PL_Overalls")
			if not bib and not src.resource_name.begins_with("PL_Boots"):
				continue
			if not on:
				mi.set_surface_override_material(i, null)
				continue
			var rubber := src.duplicate() as BaseMaterial3D
			rubber.albedo_color = WADERS_BIB if bib else WADERS_BOOT
			rubber.roughness = 0.22
			rubber.metallic_specular = 0.75
			mi.set_surface_override_material(i, rubber)


func take_damage(amount: float, from := Vector3.INF, silent := false) -> void:
	if health <= 0.0:
		return
	if not silent:
		if _hurt_cooldown > 0.0:
			return
		_hurt_cooldown = 0.5
		Sfx.play(&"hurt", global_position)
		if from != Vector3.INF:
			var push := global_position - from
			push.y = 0.0
			velocity += push.normalized() * 7.0 + Vector3.UP * 3.0
		_visual.scale = Vector3(1.25, 0.75, 1.25)
		create_tween().tween_property(_visual, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	health = maxf(0.0, health - amount)
	health_changed.emit(health, max_health)
	if health <= 0.0:
		died.emit()


## Odrzut bez obrażeń (np. Boomshroom w bazie).
func knockback(from: Vector3, force := 8.0) -> void:
	var push := global_position - from
	push.y = 0.0
	if push.length_squared() < 0.001:
		push = Vector3.BACK
	velocity += push.normalized() * force + Vector3.UP * force * 0.5
	_visual.scale = Vector3(1.2, 0.8, 1.2)
	create_tween().tween_property(_visual, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func heal(amount: float) -> void:
	if health <= 0.0:
		return
	health = minf(max_health, health + amount)
	health_changed.emit(health, max_health)


func add_max_health(amount: float) -> void:
	max_health += amount
	heal(amount)


func is_mouse_captured() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


func capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
