class_name MimicTrue
extends ForestCreature
## Mimic bez przebrania (faza 2 The Mimic Crew, sala reaktorów; szkic peaks_stage3_2_mimic, 5e_reactor): latarnia
## z fioletowym sercem na czterech szczudłach i snop wstęg. Latarnia zawsze przyjmuje ×2.
##   Echo strzału: 0,6 s po strzale farmera fioletowy promień wraca tą samą linią tam, gdzie stał (10 obrażeń).
##   Smagnięcie wstęgami: 0,8 s zapowiedzi, krąg 4 m (12 obrażeń).
##   Wentyl reaktora (FrozenArk.vent) w promieniu 4 m: ogłuszony na 3 s i ×1,5.

signal struck(amount: float)

enum State { EMERGE, STALK, LASH_WIND, LASH, STUN }

const ECHO_DELAY := 0.6
const ECHO_DAMAGE := 10.0
const ECHO_GAP := 0.9
const LASH_WIND := 0.8
const LASH_RADIUS := 4.0
const LASH_DAMAGE := 12.0
const LASH_GAP := Vector2(2.5, 4.0)
const SPEED := 2.8
const LANTERN := Vector3(0, 2.35, 0)
const LANTERN_MULT := 2.0
const STUN_TIME := 3.0
const STUN_MULT := 1.5

var state := State.EMERGE
var ark: FrozenArk
var last_hit_point := Vector3.INF

var _t := 0.0
var _timer := 1.2
var _lash := 2.0
var _echo := 0.0
var _echoes: Array[Dictionary] = []
var _strips: Node3D
var _legs: Array[Node3D] = []
var _light: OmniLight3D
var _ring: MeshInstance3D


func _ready() -> void:
	max_health = 9999.0
	super._ready()
	collision_mask = 1


func scan_id() -> StringName:
	return &"mimic_crew"


func scan_name() -> String:
	return "The Mimic Crew"


func _build() -> void:
	var cap := CapsuleShape3D.new()
	cap.radius = 0.75
	cap.height = 3.3
	var cs := CollisionShape3D.new()
	cs.shape = cap
	cs.position.y = 1.65
	add_child(cs)
	_model = Node3D.new()
	add_child(_model)
	var scene := PeaksProps.instance("mimic_true")
	_model.add_child(scene)
	_strips = scene.find_child("Strips", true, false) as Node3D
	for k in 4:
		_legs.append(scene.find_child("Leg%d" % k, true, false) as Node3D)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.7, 0.45, 1.0)
	_light.light_energy = 2.2
	_light.omni_range = 8.0
	_light.position = LANTERN
	add_child(_light)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = LASH_RADIUS - 0.12
	torus.outer_radius = LASH_RADIUS
	_ring.mesh = torus
	_ring.material_override = PeaksProps.material("PkGlowViolet")
	_ring.position.y = 0.06
	_ring.visible = false
	add_child(_ring)


func _drop_entry() -> Dictionary:
	return {}


func take_hit(amount: float, _from := Vector3.INF) -> bool:
	if dead or state == State.EMERGE:
		return false
	var mult := 1.0
	if last_hit_point != Vector3.INF and last_hit_point.distance_to(global_transform * LANTERN) < 0.95:
		mult = LANTERN_MULT
		GameState.learn(&"mimic_crew", "lantern")
	last_hit_point = Vector3.INF
	if state == State.STUN:
		mult *= STUN_MULT
	_flash_t = 0.12
	_model.scale = Vector3.ONE * 1.08
	struck.emit(amount * mult)
	return false


func finish() -> void:
	if dead:
		return
	dead = true
	collision_layer = 0
	_ring.visible = false
	for k in 4:
		Effects.burst(get_parent(), global_position + Vector3(randf_range(-1, 1), 1.0 + k * 0.6, randf_range(-1, 1)), Color(0.8, 0.6, 1.0), 26)
	Sfx.play(&"death", global_position)
	var tw := create_tween()
	tw.tween_property(_model, "scale", Vector3(1.2, 0.05, 1.2), 0.6).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)


## Strzał farmera: po chwili wraca tą samą linią.
func shot(from: Vector3, to: Vector3) -> void:
	if dead or state == State.STUN or state == State.EMERGE or _echo > 0.0:
		return
	_echo = ECHO_GAP
	_echoes.append({"from": from, "to": to, "t": ECHO_DELAY})


## Para z wentyla blisko: ogłuszenie.
func steam_stun() -> void:
	if dead:
		return
	state = State.STUN
	_timer = STUN_TIME
	_ring.visible = false
	GameState.learn(&"mimic_crew", "vent")


func _physics_process(delta: float) -> void:
	_t += delta
	_tick_status(delta)
	if dead:
		return
	var player := _player()
	if player == null:
		return
	_echo -= delta
	_update_echoes(player, delta)
	_timer -= delta
	var to := _flat(player.global_position - global_position)
	var want := Vector3.ZERO
	match state:
		State.EMERGE:
			_model.scale = Vector3.ONE * clampf(1.0 - _timer / 1.2, 0.05, 1.0)
			if _timer <= 0.0:
				_model.scale = Vector3.ONE
				state = State.STALK
		State.STALK:
			_lash -= delta
			var side := Vector3.UP.cross(to.normalized()) * sin(_t * 0.5)
			want = (to.normalized() * (1.0 if to.length() > 3.0 else -0.2) + side * 0.8).limit_length(1.0)
			if _lash <= 0.0 and to.length() < LASH_RADIUS + 0.8:
				state = State.LASH_WIND
				_timer = LASH_WIND
				_ring.visible = true
		State.LASH_WIND:
			_strips.scale = _strips.scale.lerp(Vector3(0.6, 1.5, 0.6), clampf(6.0 * delta, 0.0, 1.0))
			_ring.scale = Vector3.ONE * (0.3 + 0.7 * (1.0 - _timer / LASH_WIND))
			if _timer <= 0.0:
				state = State.LASH
				_timer = 0.45
				_ring.visible = false
				Sfx.play(&"dash", global_position)
				if to.length() < LASH_RADIUS and absf(player.global_position.y - global_position.y) < 2.0:
					_hurt(player, LASH_DAMAGE)
					GameState.learn(&"mimic_crew", "lash")
		State.LASH:
			_strips.rotation.y += 16.0 * delta
			_strips.scale = _strips.scale.lerp(Vector3(1.7, 0.4, 1.7), clampf(12.0 * delta, 0.0, 1.0))
			if _timer <= 0.0:
				state = State.STALK
				_lash = randf_range(LASH_GAP.x, LASH_GAP.y)
		State.STUN:
			_model.rotation.z = sin(_t * 22.0) * 0.04
			if _timer <= 0.0:
				_model.rotation.z = 0.0
				state = State.STALK
	if state != State.LASH_WIND and state != State.LASH:
		_strips.scale = _strips.scale.lerp(Vector3.ONE, clampf(3.0 * delta, 0.0, 1.0))
		_strips.rotation = Vector3(sin(_t * 1.3) * 0.1, _strips.rotation.y + delta * 0.3, sin(_t * 1.7) * 0.1)
	if is_stunned():
		want = Vector3.ZERO
	velocity.x = move_toward(velocity.x, want.x * SPEED, 10.0 * delta)
	velocity.z = move_toward(velocity.z, want.z * SPEED, 10.0 * delta)
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	move_and_slide()
	if to.length() > 0.5 and state != State.STUN:
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), clampf(2.0 * delta, 0.0, 1.0))
	var v := Vector2(velocity.x, velocity.z).length()
	for k in _legs.size():  # szczudła: po przekątnej, stukają jak patyki
		var ph := _t * (3.0 + v * 2.2) + (PI if k % 2 else 0.0)
		_legs[k].rotation = Vector3(sin(ph) * 0.14 * minf(v, 1.5), 0, cos(ph) * 0.07 * minf(v, 1.5))
	_light.light_energy = 2.2 + sin(_t * 3.0) * 0.5


func _update_echoes(player: Player, delta: float) -> void:
	for e: Dictionary in _echoes.duplicate():
		e["t"] = float(e["t"]) - delta
		if float(e["t"]) > 0.0:
			continue
		_echoes.erase(e)
		var a: Vector3 = e["to"]
		var b: Vector3 = e["from"]
		var end := b + (b - a).normalized() * 2.0
		Effects.beam(get_parent(), a, end, Color(0.75, 0.4, 1.0, 0.95))
		Sfx.play(&"shot", b, 0.2)
		GameState.learn(&"mimic_crew", "echo")
		var c := player.global_position + Vector3(0, 1.1, 0)
		var ab := end - a
		var k := clampf((c - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		if c.distance_to(a + ab * k) < 0.65 and not player.is_dashing():
			_hurt(player, ECHO_DAMAGE)

## Czuły punkt (docs/Wrogowie_zasady.md): serce w latarni.
func crit_spot() -> Array:
	return [_model, LANTERN, 0.3]
