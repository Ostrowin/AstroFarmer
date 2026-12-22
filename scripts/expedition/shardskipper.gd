class_name Shardskipper
extends ForestCreature
## Shardskipper (Mroźne Szczyty, stado 3-5): kolczasty kryształowy czworościan (ok. 1,1 m). Porusza się koziołkując:
## przetacza się przez przednią krawędź z dwóch kolców na następną trójkę (ok. 0,75 m na koziołek), w locie lekko
## podskakuje. Blisko gracza robi skok z przewrotem (zapowiedź: przysiad i drżenie) i uderza z rozpędu:
## 8 obrażeń i duży odrzut (przy krawędzi groźny, bo upadek boli). Po skoku chwilę stoi. Łup: Frost Core (40%).

enum State { IDLE, TUMBLE, WINDUP, LEAP, REST }

const MODEL := "shardskipper"
const SPIKE := 0.8
## Koziołek: obrót o 109,5° (kąt między kolcami) wokół krawędzi przednich kolców; środek przesuwa się o STEP.
## Po koziołku z przodu jest jeden kolec, więc w przerwie czworościan obraca się o 60° (wraca krawędź z przodu).
const CENTER_Y := SPIKE / 3.0
const PIVOT_Z := SPIKE * 0.4714
const TUMBLE_ANGLE := 1.9106
const STEP := SPIKE * 0.9428
const STEP_TIME := 0.36
const STEP_PAUSE := 0.2
const AGGRO_RANGE := 28.0
const LEAP_RANGE := 5.5
const WINDUP_TIME := 0.55
const LEAP_TIME := 0.5
const REST_TIME := 1.4
## Czeka na swoją kolej w takim kręgu wokół gracza (tylko z kolejką do ataku).
const WAIT_RADIUS := 4.2
const HIT_RADIUS := 1.4
const DAMAGE := 8.0
const KNOCKBACK := 15.0
const DROP_CHANCE := 0.4

var state: State = State.IDLE
var hits := 0

var _t := 0.0
var _timer := 0.0
var _step_t := -1.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
## Ułożenie czworościanu (narastające po koziołkach) i obrót o 60° w przerwie między nimi.
var _orient := Basis()
var _twist := -1.0
var _spin: Node3D
var _hit_done := false


func _ready() -> void:
	max_health = 18.0
	super._ready()
	collision_mask = 0  # ruch liczony ręcznie (koziołki), wysokość z terenu
	_timer = randf_range(0.0, 0.5)


func scan_id() -> StringName:
	return &"shardskipper"


func scan_name() -> String:
	return "Shardskipper"


func _build() -> void:
	var shape := SphereShape3D.new()
	shape.radius = 0.55
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.4
	add_child(collision)
	_model = Node3D.new()
	add_child(_model)
	_spin = PeaksProps.instance(MODEL)
	_model.add_child(_spin)


func _drop_entry() -> Dictionary:
	return Pickup.entry_for(&"frost_core", 1) if randf() < DROP_CHANCE else {}


func _death_effect() -> void:
	Effects.burst(get_parent(), global_position + Vector3(0, 0.4, 0), Color(0.6, 0.95, 1.0), 26)
	Sfx.play(&"stun", global_position)  # zastępczo: brzęk kryształu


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
	if is_stunned():
		if _step_t >= 0.0:
			_end_step()
		global_position.y = _ground(global_position.x, global_position.z)
		_pose(0.0, 0.0, sin(_t * 30.0) * 0.1)
		return
	match state:
		State.IDLE:
			global_position.y = _ground(global_position.x, global_position.z)
			_pose(0.0, sin(_t * 2.0) * 0.02)
			if dist < AGGRO_RANGE:
				state = State.TUMBLE
		State.TUMBLE:
			if _step_t >= 0.0:  # koziołek: korzeń stoi, model przetacza się przez przednią krawędź
				_step_t += delta / STEP_TIME
				var k := minf(_step_t, 1.0)
				global_position.y = lerpf(_from.y, _ground(_to.x, _to.z), k)
				_pose(k, sin(k * PI) * 0.1)
				if _step_t >= 1.0:
					_end_step()
			elif _twist >= 0.0:  # przerwa: obrót o 60°, z przodu znów krawędź
				_twist += delta / STEP_PAUSE
				global_position.y = _ground(global_position.x, global_position.z)
				if _twist >= 1.0:
					_orient = (Basis(Vector3.UP, PI / 3.0) * _orient).orthonormalized()
					_twist = -1.0
				_pose(0.0, 0.0)
			else:
				global_position.y = _ground(global_position.x, global_position.z)
				_pose(0.0, 0.0)
				var facing := 0.0
				var leaps := dist < LEAP_RANGE and _may_attack()
				var heading := _circle_dir(to, WAIT_RADIUS) if dist < LEAP_RANGE and not leaps else to
				if dist > 0.05:
					rotation.y = lerp_angle(rotation.y, atan2(heading.x, heading.z), minf(delta * 12.0, 1.0))
					facing = absf(angle_difference(rotation.y, atan2(heading.x, heading.z)))
				if leaps:
					state = State.WINDUP
					_timer = _tell_time(WINDUP_TIME)
				elif dist > AGGRO_RANGE * 1.3:
					state = State.IDLE
				elif facing < 0.45:  # koziołek dopiero, gdy krawędź jest zwrócona do gracza
					_from = global_position
					_to = global_position + Vector3(sin(rotation.y), 0, cos(rotation.y)) * STEP
					_step_t = 0.0
		State.WINDUP:  # przysiad: drży, spłaszcza się
			global_position.y = _ground(global_position.x, global_position.z)
			rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(delta * 10.0, 1.0))
			var k := 1.0 - _timer / _tell_time(WINDUP_TIME)
			_pose(0.0, 0.0, sin(_t * 45.0) * 0.05 * k)
			_model.scale = Vector3(1.0 + 0.15 * k, 1.0 - 0.2 * k, 1.0 + 0.15 * k)
			_timer -= delta
			if _timer <= 0.0:
				_model.scale = Vector3.ONE
				state = State.LEAP
				_hit_done = false
				var target := _landing(player)
				_from = global_position
				_to = Vector3(target.x, 0, target.z)
				_step_t = 0.0
				Sfx.play(&"dash", global_position)
		State.LEAP:  # skok łukiem, w locie pełny przewrót
			_step_t += delta / LEAP_TIME
			var k := minf(_step_t, 1.0)
			var p := _from.lerp(_to, k)
			p.y = lerpf(_from.y, _ground(_to.x, _to.z), k) + sin(k * PI) * 1.1
			global_position = p
			_spin.transform = Transform3D(Basis(), Vector3(0, CENTER_Y, 0)) \
				* Transform3D(Basis(Vector3.RIGHT, TAU * k) * _orient, Vector3.ZERO) * Transform3D(Basis(), Vector3(0, -CENTER_Y, 0))
			if not _hit_done and global_position.distance_to(player.global_position + Vector3(0, 0.6, 0)) < HIT_RADIUS:
				_hit_done = true
				_strike(player)
			if _step_t >= 1.0:
				_step_t = -1.0
				global_position.y = _ground(global_position.x, global_position.z)
				_pose(0.0, 0.0)
				state = State.REST
				_timer = REST_TIME
		State.REST:
			global_position.y = _ground(global_position.x, global_position.z)
			_pose(0.0, 0.0)
			_timer -= delta
			if _timer <= 0.0:
				state = State.TUMBLE


## Miejsce lądowania: trochę za graczem.
func _landing(player: Player) -> Vector3:
	return player.global_position + _flat(player.global_position - global_position).normalized() * 0.6


func attack_tell() -> float:
	if is_stunned():
		return -1.0
	match state:
		State.WINDUP:
			return clampf(1.0 - _timer / _tell_time(WINDUP_TIME), 0.0, 0.99)
		State.LEAP:
			return 1.0
	return -1.0


func attack_zone() -> Array:
	var player := _player()
	if state == State.LEAP or player == null:
		return [Vector3(_to.x, _ground(_to.x, _to.z), _to.z), HIT_RADIUS]
	return [_landing(player), HIT_RADIUS]


func _strike(player: Player) -> void:
	if not _hurt(player, DAMAGE):
		return
	hits += 1
	player.knockback(global_position, KNOCKBACK)
	GameState.learn(scan_id(), "knock")


## Koniec koziołka: korzeń przeskakuje o STEP w przód, ułożenie bierze obrót koziołka, zaczyna się obrót o 60°.
func _end_step() -> void:
	_step_t = -1.0
	_orient = (Basis(Vector3.RIGHT, TUMBLE_ANGLE) * _orient).orthonormalized()
	var fwd := Vector3(sin(rotation.y), 0, cos(rotation.y))
	global_position = Vector3(_from.x, 0, _from.z) + fwd * STEP
	global_position.y = _ground(global_position.x, global_position.z)
	_twist = 0.0
	_pose(0.0, 0.0)
	Sfx.play(&"step_soil", global_position)


## Ułożenie modelu: k = postęp koziołka (0..1), hop = podskok, wobble = drżenie na boki.
func _pose(k: float, hop: float, wobble := 0.0) -> void:
	var u := k * k * (3.0 - 2.0 * k)
	var tw := maxf(_twist, 0.0)
	var o := Basis(Vector3.UP, PI / 3.0 * tw * tw * (3.0 - 2.0 * tw)) * _orient
	var c := Vector3(0, CENTER_Y, 0)
	var pivot := Vector3(0, 0, PIVOT_Z)
	_spin.transform = Transform3D(Basis(Vector3.FORWARD, wobble), Vector3(0, hop, 0)) \
		* Transform3D(Basis(), pivot) * Transform3D(Basis(Vector3.RIGHT, TUMBLE_ANGLE * u), Vector3.ZERO) * Transform3D(Basis(), -pivot) \
		* Transform3D(Basis(), c) * Transform3D(o, Vector3.ZERO) * Transform3D(Basis(), -c)
