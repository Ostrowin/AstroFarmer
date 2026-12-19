class_name Rimeweaver
extends ForestCreature
## Rimeweaver (etap 3 Mroźnych Szczytów, szkic peaks_stage3_1_creatures): unosząca się soczewka z rozetą kryształów,
## wieńcem oczu-kropel i ośmioma przędnymi wiciami. Przylatuje do nowej szczeliny i rozpina nad nią szronowe sieci
## (RimeWeb): opuszcza się i rozkłada wici na 2 s, a przędzidło przyjmuje wtedy ×2. Potem krąży i strzela nicią:
## 1,2 s zapowiedzi (przędzidło świeci), farmer uwiązany (ruch ×0,5, −4 ciepła/s, 3 s, dash zrywa).
## Wychłodzenie od nici nakłada PeaksStage3 (pole `binding`).

enum State { TRAVEL, WEAVE, FLOAT, AIM, BIND, FLEE }

const MODEL := "rimeweaver"
const HEIGHT := 3.0
const WEAVE_HEIGHT := 1.1
const SPEED := 5.0
const WEAVE_TIME := 2.0
const WEAVE_MULT := 2.0
const ORBIT := 9.0
const RANGE := 17.0
const AIM_TIME := 1.2
const SHOT_GAP := Vector2(4.0, 6.5)
const BIND_TIME := 3.0
const BIND_SLOW := 0.5
const BIND_CHILL := 4.0
const DROP_CHANCE := 0.4

var state := State.FLOAT
## Miejsca na sieci (nad nową szczeliną): Transform3D, kolejno.
var spots: Array[Transform3D] = []
var binding := false
var webs := 0

var _t := 0.0
var _timer := 0.0
var _gap := 3.0
var _spin := 1.0
var _float: Node3D
var _weave: Node3D
var _spinner: OmniLight3D
var _thread: MeshInstance3D
var _was_dashing := false


func _ready() -> void:
	max_health = 40.0
	super._ready()
	collision_mask = 0
	_t = randf() * 10.0
	_spin = 1.0 if randf() < 0.5 else -1.0


func scan_id() -> StringName:
	return &"rimeweaver"


func scan_name() -> String:
	return "Rimeweaver"


func _build() -> void:
	var s := SphereShape3D.new()
	s.radius = 1.05
	var cs := CollisionShape3D.new()
	cs.shape = s
	add_child(cs)
	_model = Node3D.new()
	add_child(_model)
	var scene := PeaksProps.instance(MODEL)
	_float = Node3D.new()
	_weave = Node3D.new()
	_model.add_child(_float)
	_model.add_child(_weave)
	for n: String in ["FloatBody", "FloatDetail"]:
		Thawborer._take(scene, n, _float)
	for n: String in ["WeaveBody", "WeaveDetail"]:
		Thawborer._take(scene, n, _weave)
	scene.free()
	_weave.visible = false
	_spinner = OmniLight3D.new()
	_spinner.light_color = Color(0.6, 0.9, 1.0)
	_spinner.light_energy = 0.0
	_spinner.omni_range = 6.0
	_spinner.position.y = -0.6
	add_child(_spinner)


func _drop_entry() -> Dictionary:
	return Pickup.entry_for(&"frost_core", 1) if randf() < DROP_CHANCE else {}


func _death_effect() -> void:
	_release()
	Effects.burst(get_parent(), global_position, Color(0.8, 0.7, 1.0), 28)


func take_hit(amount: float, from := Vector3.INF) -> bool:
	var mult := 1.0
	if state == State.WEAVE:
		mult = WEAVE_MULT
		GameState.learn(&"rimeweaver", "spinner")
	return super.take_hit(amount * mult, from)


## Nowa szczelina: lecieć i tkać.
func weave(places: Array[Transform3D]) -> void:
	spots.append_array(places)
	if state == State.FLOAT:
		state = State.TRAVEL


func _physics_process(delta: float) -> void:
	_t += delta
	_tick_status(delta)
	if dead:
		return
	var player := _player()
	if player == null:
		return
	if is_stunned():
		_release()
		return
	var target := player.global_position + Vector3(0, 1.0, 0)
	var to := target - global_position
	_timer -= delta
	_weave.visible = state == State.WEAVE
	_float.visible = not _weave.visible
	_spinner.light_energy = move_toward(_spinner.light_energy, 4.0 if state == State.AIM else (1.5 if state == State.WEAVE else 0.4), 8.0 * delta)
	match state:
		State.TRAVEL:
			if spots.is_empty():
				state = State.FLOAT
				return
			var goal := spots[0].origin + Vector3(0, WEAVE_HEIGHT, 0)
			_fly(goal, SPEED, delta)
			if global_position.distance_to(goal) < 0.4:
				state = State.WEAVE
				_timer = WEAVE_TIME
		State.WEAVE:
			rotation.y += delta * 1.4
			global_position.y += sin(_t * 9.0) * 0.01
			if _timer <= 0.0:
				_spin_web(spots.pop_front())
				state = State.TRAVEL if not spots.is_empty() else State.FLOAT
		State.FLOAT:
			var away := _flat(global_position - player.global_position)
			var r := away.normalized() if away.length() > 0.1 else Vector3.RIGHT
			var goal := player.global_position + (r * ORBIT).rotated(Vector3.UP, 0.5 * _spin)
			goal.y = maxf(_ground(goal.x, goal.z), player.global_position.y - 1.0) + HEIGHT + sin(_t * 1.1) * 0.5
			if to.length() < RANGE * 1.8:
				_fly(goal, SPEED * 0.55, delta)
			_gap -= delta
			if _gap <= 0.0 and to.length() < RANGE:
				state = State.AIM
				_timer = AIM_TIME
				GameState.learn(&"rimeweaver", "aim")
		State.AIM:
			_model.rotation.x = lerpf(_model.rotation.x, -0.5, clampf(5.0 * delta, 0.0, 1.0))
			_look(to, delta)
			if _timer <= 0.0:
				_shoot(player, to)
		State.BIND:
			_hold(player)
			if _timer <= 0.0:
				_release()
	if state != State.AIM:
		_model.rotation.x = lerpf(_model.rotation.x, 0.0, clampf(3.0 * delta, 0.0, 1.0))
	_model.rotation.z = sin(_t * 0.9) * 0.08


func _look(to: Vector3, delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), clampf(4.0 * delta, 0.0, 1.0))


func _fly(goal: Vector3, speed: float, delta: float) -> void:
	var d := goal - global_position
	if d.length() < 0.01:
		return
	global_position += d.normalized() * minf(speed * delta, d.length())
	_look(d, delta)


func _spin_web(at: Transform3D) -> void:
	var web := RimeWeb.new()
	web.transform = at
	get_parent().add_child(web)
	webs += 1
	GameState.learn(&"rimeweaver", "weave")
	Sfx.play(&"chime", at.origin, 0.2)


func _shoot(player: Player, to: Vector3) -> void:
	_gap = randf_range(SHOT_GAP.x, SHOT_GAP.y)
	var query := PhysicsRayQueryParameters3D.create(global_position, global_position + to, 1)
	var blocked := not get_world_3d().direct_space_state.intersect_ray(query).is_empty()
	if blocked or to.length() > RANGE + 2.0 or player.is_dashing():
		Effects.beam(get_parent(), global_position + Vector3(0, -0.6, 0), global_position + to.normalized() * RANGE, Color(0.85, 0.95, 1.0, 0.7))
		state = State.FLOAT
		return
	state = State.BIND
	_timer = BIND_TIME
	binding = true
	_was_dashing = true
	player.slow(BIND_SLOW, BIND_TIME)
	GameState.learn(&"rimeweaver", "bind")
	Sfx.play(&"snap", player.global_position, 0.2)
	if _thread == null:
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.03
		cyl.bottom_radius = 0.03
		cyl.height = 1.0
		cyl.radial_segments = 5
		_thread = MeshInstance3D.new()
		_thread.mesh = cyl
		_thread.material_override = PeaksProps.material("PkGlowIce")
		_thread.top_level = true
		_thread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_thread)
	_thread.visible = true


## Nić do farmera; dash ją zrywa.
func _hold(player: Player) -> void:
	var a := global_position + Vector3(0, -0.6, 0)
	var b := player.global_position + Vector3(0, 1.0, 0)
	var v := b - a
	var y := v.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	_thread.global_transform = Transform3D(Basis(x, y * v.length(), x.cross(y)), (a + b) * 0.5)
	var dashing := player.is_dashing()
	if dashing and not _was_dashing:
		player.slow_left = 0.01
		GameState.learn(&"rimeweaver", "free")
		_release()
	_was_dashing = dashing


func _release() -> void:
	binding = false
	if _thread:
		_thread.visible = false
	if state == State.BIND:
		state = State.FLOAT

## Czuły punkt (docs/Wrogowie_zasady.md): przędzidło pod soczewką.
func crit_spot() -> Array:
	return [_model, Vector3(0, -0.6, 0), 0.22]
