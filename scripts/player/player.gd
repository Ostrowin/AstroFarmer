class_name Player
extends CharacterBody3D
## Postać gracza: ruch względem kamery, skok, kamera TPP za plecami
## (SpringArm3D, więc kamera nie przenika przez ściany) i Kondycja (zdrowie).
## Sterowanie jak w Risk of Rain 2: Ctrl włącza bieg (trwa, dopóki się ruszasz
## i nie strzelasz), Shift robi dash z czasem odnowienia.

signal health_changed(health: float, max_health: float)
signal died
## Nowy model farmera (przełącznik F7): rzeczy przypięte do kości modelu (pijawki) przenoszą się na nowy.
signal model_changed

const FARMER_V2 := "res://art/models/chars/farmer/farmer_b.glb"
const FARMER_V1 := "res://art/models/player.glb"
## Farmer v1 zamiast v2, do porównania w grze (etap 4c-4d planu postaci, docs/Postacie_plan.md):
## F7 w grze albo `-- farmer=v1` przy starcie. Znika w etapie 4d razem ze starym modelem.
static var farmer_v1 := false
static var _args_read := false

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
## Pojazd, w którym gracz siedzi (dziś żaden, miejsce na przyszłe); null = pieszo. Pojazd sam ustawia pozycję gracza.
var vehicle: Node3D = null
## Kondycja: spada od ataków i zimna na wyprawie.
var health := 100.0
## Mnożnik prędkości (ulepszenie wyprawy "Turbo-buty").
var speed_multiplier := 1.0
## Mnożnik od terenu (np. woda na bagnach spowalnia); ustawia go poziom, niezależnie od ulepszeń.
var terrain_multiplier := 1.0
## Chwilowe spowolnienie (np. spojrzenie Bog Basiliska); wraca do 1 po `slow_left` s (patrz slow()).
var slow_multiplier := 1.0
var slow_left := 0.0
## Przyczepność (lód na Mroźnych Szczytach: < 1): wolniej rusza, skręca i hamuje (ślizg). Ustawia ją poziom.
var traction := 1.0
## Obrażenia od upadku z dużej wysokości (włącza poziom, np. Mroźne Szczyty; w innych biomach bez obrażeń).
var fall_damage := false
const FALL_SAFE := 7.0
const FALL_DAMAGE_PER_M := 3.0
var _in_air := false
var _air_peak := 0.0
## Bieg włączony Ctrl; gaśnie, gdy przestajesz się ruszać albo strzelasz.
var sprinting := false
## Kierunek, w którym gracz chce iść (świat, długość 1; zero bez klawiszy). Animacje: start i stop biegu.
var move_direction := Vector3.ZERO
## Ile sekund do kolejnego dasha (0 = gotowy).
var dash_cooldown_left := 0.0
## Mnożnik czasu odnowienia dasha (wychłodzenie na Mroźnych Szczytach: przy dużym zimnie ×1,5).
var dash_cooldown_scale := 1.0
## Pchnięcie z zewnątrz (podmuch Gale Pipera): dodawane do ruchu, wygasa powoli (PUSH_DECAY m/s²), więc niesie
## kilka metrów, a nie gaśnie od razu jak odrzut.
var push_velocity := Vector3.ZERO
## Wspinaczka po lodospadzie (Mroźne Szczyty II, Ice Pick): bez grawitacji, w pionie climb_speed (ustawia PeaksStage2).
var climb := false
var climb_speed := 0.0
const PUSH_DECAY := 10.0
## Owinięty nicią (Kokon Królowej Pająków): nie chodzi, nie skacze i nie strzela, tylko sunie z prędkością `_pull`.
## Trwa ułamek sekundy i ten, kto trzyma, odnawia to co klatkę: gdy zniknie, gracz sam jest wolny.
const BOUND_KEEP := 0.12
var bound_left := 0.0
## Szarpnięcia w więzach: każde naciśnięcie dasha, bez czekania na odnowienie.
var tugs := 0
var _pull := Vector3.ZERO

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
## Kraina z nowym wyglądem: noc świeci sama, więc latarka na początku każdej nocy jest zgaszona, a F zapala ją tylko na
## tę noc. W starych krainach zostaje ustawienie z zapisu gry (GameState.flashlight_on).
var dark_start := false
var _lit_tonight := false


func _ready() -> void:
	health = max_health
	if not _args_read:
		_args_read = true
		farmer_v1 = OS.get_cmdline_user_args().has("farmer=v1")
	_install_model()
	dark_start = LandLook.wants_new(LandLook.land_of(get_parent()))
	_build_flashlight()
	_spring_arm.add_excluded_object(get_rid())
	capture_mouse()
	# Ślady w śniegu i grzybni, odginanie roślin (shadery czytają je z parametrów globalnych).
	add_child(TrailMap.new())


## Model farmera (v2 albo v1, `farmer_v1`) i jego animacje. Przy zmianie: nowy model, nowy animator,
## sygnał model_changed (stary model jeszcze istnieje), potem stary znika.
func _install_model() -> void:
	var old := _visual.get_node_or_null("Model") as Node3D
	var path := FARMER_V1 if farmer_v1 else FARMER_V2
	var model := old
	if old == null or old.scene_file_path != path:
		model = (load(path) as PackedScene).instantiate() as Node3D
		model.transform = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)  # model patrzy w +Z, gracz w -Z
		if old:
			old.name = "ModelOld"
		model.name = "Model"
		_visual.add_child(model)
	if _animator:
		_animator.name = "AnimatorOld"
		_animator.queue_free()
	_animator = PlayerAnimatorV1.new() if farmer_v1 else PlayerAnimator.new()
	_animator.name = "Animator"
	add_child(_animator)
	if not _animator.setup(model):
		_animator.queue_free()
		_animator = null
	if old == model:
		return
	_apply_player_layer()
	if waders:
		set_waders(true)
	if vehicle and _animator:
		_animator.set_seated(true)
	model_changed.emit()
	if old:
		old.queue_free()


## F7: farmer v1 albo v2 (porównanie).
func toggle_farmer_model() -> void:
	farmer_v1 = not farmer_v1
	_install_model()


## Nazwa kości modelu dla nazwy z profilu humanoida (np. LeftLowerLeg); model v1 ma własne nazwy.
func bone_name(profile_bone: StringName) -> StringName:
	return _animator.bone_name(profile_bone) if _animator else profile_bone


## Model gracza na osobnej warstwie renderowania (latarka nie rzuca jego cienia).
func _apply_player_layer() -> void:
	for node in _visual.find_children("*", "VisualInstance3D", true, false):
		(node as VisualInstance3D).layers = 1 | (1 << (PLAYER_LAYER - 1))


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
	_apply_player_layer()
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
	if night <= 0.05:
		_lit_tonight = false
	flashlight.visible = night > 0.05 and (_lit_tonight if dark_start else GameState.flashlight_on)
	flashlight.light_energy = FLASHLIGHT_ENERGY * night


func _process(delta: float) -> void:
	_update_flashlight()
	var k := clampf(FLASHLIGHT_FOLLOW * delta, 0.0, 1.0)
	flashlight.position = flashlight.position.lerp(_flashlight_anchor(), k)
	flashlight.basis = Basis(flashlight.basis.get_rotation_quaternion().slerp(_flashlight_aim().get_rotation_quaternion(), k))


func toggle_flashlight() -> void:
	if dark_start:
		_lit_tonight = not _lit_tonight and GameState.night_amount(GameState.time_of_day) > 0.05
	else:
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
	elif event.is_action_pressed("debug_farmer_model"):
		toggle_farmer_model()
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
	if not is_on_floor() and not climb:
		velocity.y -= _gravity * delta

	dash_cooldown_left = maxf(0.0, dash_cooldown_left - delta)
	if slow_left > 0.0:
		slow_left -= delta
		if slow_left <= 0.0:
			slow_multiplier = 1.0
	var can_move := input_enabled and is_mouse_captured()
	if bound_left > 0.0:
		_tick_bound(delta, can_move)
		return
	if can_move and Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	var input := Vector2.ZERO
	if can_move:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (Basis(Vector3.UP, _yaw.rotation.y) * Vector3(input.x, 0.0, input.y)).normalized()
	move_direction = direction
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
		horizontal = horizontal.lerp(direction * speed, clampf(acceleration * traction * delta, 0.0, 1.0))
		velocity.x = horizontal.x
		velocity.z = horizontal.z
	if climb:
		velocity.y = climb_speed
	velocity += push_velocity
	move_and_slide()
	velocity -= push_velocity
	push_velocity = push_velocity.move_toward(Vector3.ZERO, PUSH_DECAY * delta)
	_update_fall()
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


## Upadek: najwyższy punkt w powietrzu; po wylądowaniu niżej niż FALL_SAFE - obrażenia (jeśli włączone).
func _update_fall() -> void:
	if not is_on_floor():
		_air_peak = maxf(_air_peak, global_position.y) if _in_air else global_position.y
		_in_air = true
		return
	if _in_air:
		_in_air = false
		var drop := _air_peak - global_position.y
		if fall_damage and drop > FALL_SAFE:
			take_damage((drop - FALL_SAFE) * FALL_DAMAGE_PER_M)


## Po przeniesieniu gracza (teleport, lądowanie) liczenie upadku od nowa.
func reset_fall() -> void:
	_in_air = false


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

## Kamera dalej za pojazdem, żeby było go widać w całości.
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
	dash_cooldown_left = dash_cooldown * dash_cooldown_scale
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


## Prędkość, do której farmer się rozpędza (bieg albo sprint razem z ulepszeniami, terenem i spowolnieniem).
func run_speed() -> float:
	return (sprint_speed if sprinting else walk_speed) * speed_multiplier * terrain_multiplier * slow_multiplier


## Trzymaj gracza w więzach i ciągnij z tą prędkością (wołane co klatkę).
func bind(pull: Vector3) -> void:
	bound_left = BOUND_KEEP
	_pull = Vector3(pull.x, 0.0, pull.z)


## Wolny: dash jest od razu gotowy.
func unbind() -> void:
	bound_left = 0.0
	_pull = Vector3.ZERO
	dash_cooldown_left = 0.0


func is_bound() -> bool:
	return bound_left > 0.0


func tug() -> void:
	tugs += 1
	_visual.scale = Vector3(1.2, 0.85, 1.2)
	create_tween().tween_property(_visual, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _tick_bound(delta: float, can_move: bool) -> void:
	bound_left -= delta
	sprinting = false
	move_direction = Vector3.ZERO
	push_velocity = Vector3.ZERO
	_dash_left = 0.0
	_aim_time = 0.0
	if can_move and Input.is_action_just_pressed("dash"):
		tug()
	velocity.x = _pull.x
	velocity.z = _pull.z
	move_and_slide()
	velocity.x = 0.0  # stoi w więzach, więc nogi nie biegną
	velocity.z = 0.0
	_update_fall()
	if _animator:
		_animator.tick(delta, is_on_floor())
		_animator.update(self)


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


## Po strzale postać przez chwilę patrzy tam, gdzie celuje kamera.
func is_aiming() -> bool:
	return _aim_time > 0.0


# --- Kondycja ----------------------------------------------------------------

## Waders (ulepszenie z Bagien Mgieł): kombinezon i buty farmera wyglądają jak gumowe spodniobuty po pierś
## (te same siatki, więc gną się z modelem). Materiały to kopie stylizowanych, tylko kolor i połysk gumy.
## Farmer v2 ma jedną siatkę z kolorem w wierzchołkach, a części ubrania w drugim kanale UV (UV2.x, kontrakt:
## PART_OVERALLS, PART_BOOTS): kopia siatki, w której trójkąty ogrodniczek i butów idą do osobnej powierzchni
## z gumowym materiałem.
const WADERS_BIB := Color(0.16, 0.2, 0.12)
const WADERS_BOOT := Color(0.11, 0.13, 0.08)
const PART_OVERALLS := 1
const PART_BOOTS := 2
var waders := false


func set_waders(on: bool) -> void:
	waders = on
	for node in _visual.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		if mi.has_meta(&"plain_mesh") or _has_parts(mi.mesh):
			_set_waders_parts(mi, on)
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


## Siatka z częściami ubrania w UV2 (farmer v2).
func _has_parts(mesh: Mesh) -> bool:
	for i in mesh.get_surface_count():
		if mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_TEX_UV2:
			return true
	return false


func _set_waders_parts(mi: MeshInstance3D, on: bool) -> void:
	if not mi.has_meta(&"plain_mesh"):
		mi.set_meta(&"plain_mesh", mi.mesh)
	if not on:
		mi.mesh = mi.get_meta(&"plain_mesh")
		return
	if not mi.has_meta(&"waders_mesh"):
		mi.set_meta(&"waders_mesh", _waders_mesh(mi.get_meta(&"plain_mesh")))
	mi.mesh = mi.get_meta(&"waders_mesh")
	Stylize.apply(mi)


## Kopia siatki: trójkąty ogrodniczek i butów (UV2.x) w osobnej powierzchni z gumą. Kolor w wierzchołkach gumy
## zachowuje jasność brudu i przetarć (względem średniej części), buty ciemniejsze niż kombinezon.
func _waders_mesh(plain: Mesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in plain.get_surface_count():
		var arrays := plain.surface_get_arrays(s)
		var material := plain.surface_get_material(s)
		var flags: int = plain.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		var uv2 = arrays[Mesh.ARRAY_TEX_UV2]
		var colors = arrays[Mesh.ARRAY_COLOR]
		var index = arrays[Mesh.ARRAY_INDEX]
		var keep := PackedInt32Array()
		var rubber := PackedInt32Array()
		if uv2 is PackedVector2Array and colors is PackedColorArray and index is PackedInt32Array:
			for t in range(0, (index as PackedInt32Array).size(), 3):
				var parts := 0
				for k in 3:
					var part := roundi((uv2 as PackedVector2Array)[index[t + k]].x)
					parts += 1 if part == PART_OVERALLS or part == PART_BOOTS else 0
				var tri := PackedInt32Array([index[t], index[t + 1], index[t + 2]])
				if parts == 3:
					rubber.append_array(tri)
				else:
					keep.append_array(tri)
		if rubber.is_empty():
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
			out.surface_set_material(out.get_surface_count() - 1, material)
			continue
		var cloth := arrays.duplicate()
		cloth[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, cloth, [], {}, flags)
		out.surface_set_material(out.get_surface_count() - 1, material)
		var gum := arrays.duplicate()
		gum[Mesh.ARRAY_INDEX] = rubber
		gum[Mesh.ARRAY_COLOR] = _rubber_colors(uv2, colors)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, gum, [], {}, flags)
		var mat := (material.duplicate() if material else StandardMaterial3D.new()) as BaseMaterial3D
		mat.resource_name = "PL2_Waders"
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = WADERS_BIB
		mat.roughness = 0.22
		mat.metallic_specular = 0.75
		out.surface_set_material(out.get_surface_count() - 1, mat)
	return out


func _rubber_colors(uv2: PackedVector2Array, colors: PackedColorArray) -> PackedColorArray:
	var mean := {PART_OVERALLS: 0.0, PART_BOOTS: 0.0}
	var count := {PART_OVERALLS: 0, PART_BOOTS: 0}
	for i in colors.size():
		var part := roundi(uv2[i].x)
		if mean.has(part):
			mean[part] += colors[i].get_luminance()
			count[part] += 1
	var boot := Color(WADERS_BOOT.r / WADERS_BIB.r, WADERS_BOOT.g / WADERS_BIB.g, WADERS_BOOT.b / WADERS_BIB.b)
	var out := colors.duplicate()
	for i in colors.size():
		var part := roundi(uv2[i].x)
		if not mean.has(part):
			continue
		var avg: float = mean[part] / maxf(count[part], 1)
		var f := clampf(colors[i].get_luminance() / maxf(avg, 0.01), 0.7, 1.25)
		var tinted := (boot if part == PART_BOOTS else Color.WHITE) * f
		tinted.a = colors[i].a  # alfa w wierzchołkach = maska świecenia (kontrakt), zostaje
		out[i] = tinted
	return out


## Obrażenia od wroga (cios, pocisk, kałuża): rosną z poziomem Danger wyprawy. Każdy atak stwora woła tę metodę;
## środowisko (zimno, upadek, lawina na stoku) woła zwykłe take_damage.
func take_enemy_damage(amount: float, from := Vector3.INF, silent := false) -> void:
	take_damage(amount * (GameState.run.enemy_damage_mult() if GameState.run else 1.0), from, silent)


## Obrażenia. `silent` = ciągłe obrażenia (zimno, chmura): bez odrzutu, dźwięku i przerwy.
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


## Pchnięcie (poziome) w kierunku `v`: niesie kilka metrów (podmuch Gale Pipera).
func push(v: Vector3) -> void:
	push_velocity += Vector3(v.x, 0.0, v.z)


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
