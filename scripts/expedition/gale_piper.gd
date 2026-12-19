class_name GalePiper
extends ForestCreature
## Gale Piper (Mroźne Szczyty, 1-2): pęk rur jak organy na czterech rurach-szczudłach (ok. 2,9 m). Trzyma się
## 8-13 m od gracza, woli półki nad nim. Atak: wciąga powietrze (1,2 s: błona-płuco między rurami nadyma się,
## rury świecą fioletem i gwiżdżą), potem dmucha mroźnym podmuchem w stożku 10 m: odpycha o kilka metrów
## i zabiera 12 ciepła, bez obrażeń. Strzał w nadęte płuco: podwójne obrażenia, podmuch przepada, Piper się
## zatacza. Przed podmuchem chroni skała (podmuch nie przechodzi przez teren). Łup: Frost Core (25%).

enum State { WALK, INHALE, BLOW, COOLDOWN, STAGGER }

const MODEL := "gale_piper"
const NEAR := 8.0
const FAR := 13.0
const AGGRO_RANGE := 34.0
const SPEED := 2.0
const INHALE_TIME := 1.2
const BLOW_TIME := 0.6
const COOLDOWN := 3.2
const STAGGER_TIME := 1.4
const GUST_RANGE := 10.0
## Połowa kąta stożka podmuchu (stopnie).
const GUST_ANGLE := 32.0
## Pchnięcie podmuchu (m/s na start; z wygasaniem gracza niesie ok. 7 m) i mały podrzut.
const GUST_PUSH := 12.0
const GUST_LIFT := 4.0
const GUST_CHILL := 12.0
const LUNG_MULT := 2.0
const EYE_Y := 1.9
const DROP_CHANCE := 0.25

var state: State = State.WALK
var gusts := 0

var _t := 0.0
var _timer := 1.5
var _walk := 0.0
var _gust_dir := Vector3.FORWARD
var _lung: Node3D
var _legs: Array[Node3D] = []
var _body: Node3D
var _light: OmniLight3D


func _ready() -> void:
	max_health = 40.0
	super._ready()
	collision_mask = 0


func scan_id() -> StringName:
	return &"gale_piper"


func scan_name() -> String:
	return "Gale Piper"


func _build() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.5
	shape.height = 2.6
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 1.45
	add_child(collision)
	_model = Node3D.new()
	add_child(_model)
	_body = PeaksProps.instance(MODEL)
	_model.add_child(_body)
	_lung = _body.find_child("Lung", true, false) as Node3D
	for k in 4:
		var leg := _body.find_child("Leg%d" % k, true, false) as Node3D
		if leg:
			_legs.append(leg)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.75, 0.45, 1.0)
	_light.omni_range = 5.0
	_light.light_energy = 0.0
	_light.position = Vector3(0, 1.6, 0)
	add_child(_light)


func is_inhaling() -> bool:
	return state == State.INHALE


func _drop_entry() -> Dictionary:
	return Pickup.entry_for(&"frost_core", 1) if randf() < DROP_CHANCE else {}


## Strzał w nadęte płuco (w czasie wciągania): podwójne obrażenia, podmuch przepada.
func take_hit(amount: float, from := Vector3.INF) -> bool:
	if state == State.INHALE and not dead:
		GameState.learn(scan_id(), "lung")
		var lethal := super.take_hit(amount * LUNG_MULT, from)
		if not lethal:
			state = State.STAGGER
			_timer = STAGGER_TIME
			Effects.burst(get_parent(), global_position + Vector3(0, 1.5, 0), Color(1.0, 0.5, 0.8), 16)
		return lethal
	return super.take_hit(amount, from)


func _death_effect() -> void:
	Effects.burst(get_parent(), global_position + Vector3(0, 1.4, 0), Color(0.8, 0.6, 1.0), 26)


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
	global_position.y = _ground(global_position.x, global_position.z)
	if is_stunned():
		_set_inhale(0.0)
		_animate(delta, 0.0)
		if state == State.INHALE:
			state = State.COOLDOWN
			_timer = COOLDOWN
		return
	var moving := 0.0
	match state:
		State.WALK:
			if dist < AGGRO_RANGE:
				_face(to, delta, 3.0)
				var dir := Vector3.ZERO
				if dist > FAR:
					dir = to.normalized()
				elif dist < NEAR:
					dir = -to.normalized()
				if dir != Vector3.ZERO:
					var step := dir * SPEED * delta
					var nx := global_position + step
					if absf(_ground(nx.x, nx.z) - global_position.y) < 1.2:  # nie schodzi z półki w przepaść
						global_position = nx
						moving = 1.0
				_timer -= delta
				if _timer <= 0.0 and dist < GUST_RANGE + 3.0 and _sees(player):
					state = State.INHALE
					_timer = INHALE_TIME
					Sfx.play(&"alarm", global_position)  # zastępczo: gwizd rur (dźwięki robi autor)
		State.INHALE:
			_face(to, delta, 4.0)
			_timer -= delta
			_set_inhale(1.0 - _timer / INHALE_TIME)
			if _timer <= 0.0:
				state = State.BLOW
				_timer = BLOW_TIME
				_gust_dir = to.normalized() if dist > 0.01 else Vector3(sin(rotation.y), 0, cos(rotation.y))
				_blow(player)
		State.BLOW:
			_timer -= delta
			_set_inhale(_timer / BLOW_TIME)
			if _timer <= 0.0:
				state = State.COOLDOWN
				_timer = COOLDOWN
		State.COOLDOWN:
			_set_inhale(0.0)
			_timer -= delta
			if _timer <= 0.0:
				state = State.WALK
				_timer = randf_range(0.5, 1.5)
		State.STAGGER:
			_set_inhale(maxf(0.0, _timer / STAGGER_TIME - 0.5))
			_timer -= delta
			if _timer <= 0.0:
				state = State.COOLDOWN
				_timer = COOLDOWN * 0.5
	_animate(delta, moving)


func _face(to: Vector3, delta: float, speed: float) -> void:
	if to.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(delta * speed, 1.0))


## Czy z wysokości oczu widać gracza (teren nie zasłania).
func _sees(player: Player) -> bool:
	var from := global_position + Vector3(0, EYE_Y, 0)
	var target := player.global_position + Vector3(0, 1.0, 0)
	var query := PhysicsRayQueryParameters3D.create(from, target, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Podmuch: smugi śniegu w stożku; gracz w stożku i w zasięgu (i nie za skałą) leci w tył i traci ciepło.
func _blow(player: Player) -> void:
	gusts += 1
	_gust_effect()
	Sfx.play(&"dash", global_position)  # zastępczo: świst podmuchu
	get_tree().call_group(&"peaks_noise", &"noise", global_position, AvalancheSlope.GUST_TENSION)  # Szczyty II: lawiny
	if phantom:
		return
	var to := _flat(player.global_position - global_position)
	if to.length() > GUST_RANGE or rad_to_deg(_gust_dir.angle_to(to.normalized())) > GUST_ANGLE or not _sees(player):
		return
	player.push(_gust_dir * GUST_PUSH)
	player.velocity.y = maxf(player.velocity.y, GUST_LIFT)
	var world: Node = get_parent().get_parent() if get_parent() else null
	if world and world.has_method("chill"):
		world.call("chill", GUST_CHILL)
	GameState.learn(scan_id(), "gust")


func _gust_effect() -> void:
	var p := GPUParticles3D.new()
	p.amount = 60
	p.lifetime = 0.7
	p.one_shot = true
	p.explosiveness = 0.75
	p.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0, 1)
	pm.spread = GUST_ANGLE * 0.7
	pm.initial_velocity_min = 11.0
	pm.initial_velocity_max = 17.0
	pm.gravity = Vector3(0, -1.0, 0)
	pm.damping_min = 2.0
	pm.damping_max = 4.0
	pm.particle_flag_align_y = true
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.4
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.9))
	grad.set_color(1, Color(1, 1, 1, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.06, 0.9)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(0.92, 0.96, 1.0)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material = mat
	p.draw_pass_1 = mesh
	get_parent().add_child(p)
	p.global_position = global_position + Vector3(0, 2.2, 0) + _gust_dir * 0.6
	p.global_basis = Basis.looking_at(-_gust_dir, Vector3.UP)
	p.emitting = true
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)


## Nadymanie płuca i fioletowe światło rur (0..1).
func _set_inhale(k: float) -> void:
	if _lung:
		var s := 1.0 + 0.55 * k
		_lung.scale = Vector3(s, s * 1.05, s)
	_light.light_energy = 3.0 * k


## Chód na szczudłach: nogi parami na przemian, tułów kołysze się; w miejscu lekko oddycha.
func _animate(delta: float, moving: float) -> void:
	if _flash_t > 0.0:
		return
	_walk += delta * (6.0 * moving)
	for k in _legs.size():
		var ph := _walk + (PI if k % 2 else 0.0)
		_legs[k].rotation.x = sin(ph) * 0.32 * moving
		_legs[k].rotation.z = maxf(0.0, cos(ph)) * 0.12 * moving * (1.0 if k < 2 else -1.0)
	var sway := sin(_walk * 2.0) * 0.04 * moving + sin(_t * 1.3) * 0.015
	_body.position.y = absf(sin(_walk)) * 0.06 * moving
	_body.rotation.z = sway
	_body.rotation.x = 0.06 * moving
	if is_stunned():
		_body.rotation.z = sin(_t * 18.0) * 0.08
	elif state == State.STAGGER:
		_body.rotation.z = sin(_t * 9.0) * 0.12
