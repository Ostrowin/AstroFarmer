class_name Frostskater
extends ForestCreature
## Frostskater (etap 2 Mroźnych Szczytów, stado 2-3): trójnóg-ślizgacz (ok. 3 m) z żaglem z przeświecającej błony na
## kryształowych drzewcach. Na lodzie (lodowiec, cienki lód, zamarznięty strumień) żegluje pętlami z wiatrem
## (do 12 m/s) i co kilka sekund przelatuje przez gracza, tnąc płozą (12 obrażeń, lekki odrzut). Celowo kruszy cienki
## lód wokół gracza (jest lekki, sam nie wpada). Na śniegu brnie niezdarnie (3 m/s). Strzał w żagiel go rozdziera:
## koniec żeglowania, obrywa ×1,5. Łup: Frost Core (30%).

enum State { GLIDE, PASS, TRUDGE, WINDUP, REST }

const MODEL := "frostskater"
const GLIDE_SPEED := 12.0
const TORN_SPEED := 4.5
const SNOW_SPEED := 3.0
const ORBIT := 7.5
const PASS_GAP := Vector2(2.4, 3.6)
const PASS_TIME := 1.3
const SLASH_RANGE := 1.9
const SLASH_DAMAGE := 12.0
const KNOCKBACK := 9.0
const TORN_MULT := 1.5
## Żagiel: trafienie wyżej niż tyle nad korzeniem.
const SAIL_HEIGHT := 1.15
const AGGRO := 40.0
const DROP_CHANCE := 0.3

var state := State.GLIDE
var torn := false
## Lód pod stworem 0..1: (x, z) -> float (ustawia wyprawa).
var ice_at: Callable
var last_hit_point := Vector3.INF

var _t := 0.0
var _timer := 0.0
var _vel := Vector3.ZERO
var _spin := 1.0
var _slashed := false
var _sail: Node3D
var _body: Node3D


func _ready() -> void:
	max_health = 30.0
	super._ready()
	collision_mask = 0
	_spin = 1.0 if randf() < 0.5 else -1.0
	_timer = randf_range(PASS_GAP.x, PASS_GAP.y)


func scan_id() -> StringName:
	return &"frostskater"


func scan_name() -> String:
	return "Frostskater"


func _build() -> void:
	var shape := SphereShape3D.new()
	shape.radius = 0.85
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.75
	add_child(collision)
	_model = Node3D.new()
	add_child(_model)
	_body = PeaksProps.instance(MODEL)
	_model.add_child(_body)
	_sail = _body.find_child("Sail", true, false) as Node3D


func _drop_entry() -> Dictionary:
	return Pickup.entry_for(&"frost_core", 1) if randf() < DROP_CHANCE else {}


func _death_effect() -> void:
	Effects.burst(get_parent(), global_position + Vector3(0, 0.7, 0), Color(0.65, 0.85, 1.0), 26)
	Sfx.play(&"snap", global_position)


func take_hit(amount: float, from := Vector3.INF) -> bool:
	if not dead and not torn and last_hit_point != Vector3.INF and last_hit_point.y - global_position.y > SAIL_HEIGHT:
		torn = true
		GameState.learn(&"frostskater", "sail")
		if _sail:
			_sail.scale = Vector3(1.0, 0.45, 0.7)
			_sail.rotation.z = 0.5
		Effects.burst(get_parent(), last_hit_point, Color(0.8, 0.7, 1.0), 14)
	last_hit_point = Vector3.INF
	return super.take_hit(amount * (TORN_MULT if torn else 1.0), from)


func on_ice() -> bool:
	if ice_at.is_valid() and float(ice_at.call(global_position.x, global_position.z)) > 0.45:
		return true
	return _thin_ice_here() != null


func _thin_ice_here() -> ThinIce:
	for n in get_tree().get_nodes_in_group("thin_ice"):
		var ice := n as ThinIce
		var q := ice.to_local(global_position)
		if absf(q.x) < ice.size.x * 0.5 + 0.5 and absf(q.z) < ice.size.y * 0.5 + 0.5:
			return ice
	return null


## Wysokość: teren albo cienki lód (Frostskater sunie po płycie, także po pękniętej: jest lekki).
func _floor_y() -> float:
	var ice := _thin_ice_here()
	if ice:
		return ice.global_position.y
	return _ground(global_position.x, global_position.z)


func _physics_process(delta: float) -> void:
	_t += delta
	_tick_status(delta)
	if dead:
		return
	var player := _player()
	if player == null:
		return
	if is_stunned():
		_vel = _vel.move_toward(Vector3.ZERO, 20.0 * delta)
		_move(delta)
		_pose(delta, 0.0)
		return
	var to := _flat(player.global_position - global_position)
	var dist := to.length()
	var ice := on_ice()
	if dist > AGGRO:
		_vel = _vel.move_toward(Vector3.ZERO, 6.0 * delta)
		_move(delta)
		_pose(delta, 0.0)
		return
	var speed := (TORN_SPEED if torn else GLIDE_SPEED) if ice else SNOW_SPEED
	match state:
		State.GLIDE, State.TRUDGE:
			state = State.GLIDE if ice else State.TRUDGE
			_timer -= delta
			var want: Vector3
			if ice:  # pętle wokół gracza: styczna + powrót na orbitę
				var radial := -to.normalized() if dist > 0.1 else Vector3.FORWARD
				var tangent := Vector3.UP.cross(radial) * _spin
				want = (tangent + radial * clampf((ORBIT - dist) / ORBIT, -1.0, 1.0) * 1.4).normalized()
			else:
				want = to.normalized()
			_steer(want, speed, 2.2 if ice else 5.0, delta)
			if _timer <= 0.0 and dist < 20.0:
				state = State.PASS if ice else State.WINDUP
				_timer = PASS_TIME if ice else 0.5
				_slashed = false
			if not ice and dist < SLASH_RANGE + 0.3 and state == State.TRUDGE:
				state = State.WINDUP
				_timer = 0.5
				_slashed = false
		State.PASS:  # przelot przez gracza z cięciem płozą
			_timer -= delta
			_steer(to.normalized(), speed * 1.15, 4.0, delta)
			_try_slash(player, dist)
			if _timer <= 0.0:
				state = State.GLIDE
				_spin = -_spin
				_timer = randf_range(PASS_GAP.x, PASS_GAP.y)
		State.WINDUP:  # na śniegu: przysiad i cięcie z bliska
			_timer -= delta
			_vel = _vel.move_toward(Vector3.ZERO, 10.0 * delta)
			if _timer <= 0.0:
				_try_slash(player, dist)
				state = State.REST
				_timer = 0.9
		State.REST:
			_timer -= delta
			_vel = _vel.move_toward(Vector3.ZERO, 8.0 * delta)
			if _timer <= 0.0:
				state = State.GLIDE
				_timer = randf_range(PASS_GAP.x, PASS_GAP.y)
	_crack_ice(player)
	_move(delta)
	_pose(delta, _vel.length() / GLIDE_SPEED)


func _steer(want: Vector3, speed: float, turn: float, delta: float) -> void:
	if state == State.GLIDE or state == State.PASS:
		want = _keep_on_ice(want)
	_vel = _vel.lerp(want * speed, clampf(turn * delta, 0.0, 1.0))


## Żegluje tylko po lodzie: gdy przed nim kończy się lód, skręca w stronę, gdzie lód jest.
func _keep_on_ice(want: Vector3) -> Vector3:
	if not ice_at.is_valid() or want == Vector3.ZERO:
		return want
	var ahead := global_position + want * 3.0
	if float(ice_at.call(ahead.x, ahead.z)) > 0.45:
		return want
	for a: float in [0.6, -0.6, 1.2, -1.2, 1.9, -1.9, PI]:
		var d := want.rotated(Vector3.UP, a)
		var q := global_position + d * 3.0
		if float(ice_at.call(q.x, q.z)) > 0.45:
			return d
	return want


func _move(delta: float) -> void:
	global_position += _vel * delta
	global_position.y = _floor_y()
	if _vel.length_squared() > 0.2:
		rotation.y = lerp_angle(rotation.y, atan2(_vel.x, _vel.z), clampf(8.0 * delta, 0.0, 1.0))


func _try_slash(player: Player, dist: float) -> void:
	if _slashed or dist > SLASH_RANGE:
		return
	_slashed = true
	if _hurt(player, SLASH_DAMAGE):
		player.knockback(global_position, KNOCKBACK)
		GameState.learn(&"frostskater", "slash")
	Sfx.play(&"snap", global_position)


## Lekki ślizgacz kruszy cienki lód wokół gracza: płyta pod nim albo pod graczem pęka szybciej.
func _crack_ice(player: Player) -> void:
	var here := _thin_ice_here()
	if here == null or here.broken:
		return
	if player.global_position.distance_to(here.global_position) < 12.0:
		here.step_on()
		here.boost = 1.0


## Przechył w zakrętach, kołysanie na płozach, łopot żagla; na śniegu chwiejny krok.
func _pose(delta: float, speed_k: float) -> void:
	var bank := 0.0
	if _vel.length_squared() > 1.0:
		var fwd := Vector3(sin(rotation.y), 0, cos(rotation.y))
		bank = clampf(fwd.cross(_vel.normalized()).y * 2.0, -0.35, 0.35)
	_body.rotation.z = lerpf(_body.rotation.z, -bank, clampf(5.0 * delta, 0.0, 1.0))
	var wobble := 0.0 if state == State.GLIDE or state == State.PASS else sin(_t * 9.0) * 0.08
	_body.rotation.x = wobble
	_body.position.y = sin(_t * 3.0) * 0.04 + (0.0 if speed_k > 0.3 else absf(sin(_t * 6.0)) * 0.05)
	if _sail and not torn:
		_sail.rotation.y = sin(_t * 7.0) * 0.06 * (0.4 + speed_k)
		_sail.rotation.z = sin(_t * 5.3) * 0.04
