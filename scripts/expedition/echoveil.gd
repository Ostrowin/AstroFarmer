class_name Echoveil
extends ForestCreature
## Echoveil (etap 2 Mroźnych Szczytów, 1-2, tylko w zamieci): wirnik z zamieci (ok. 3,5 m), trzy wygięte skrzydła
## z błony wokół piasty ze spiralnym „uchem”. Trzyma się na granicy widoczności i powtarza dźwięki, które gra już ma
## (kroki, strzał, dźwięk kryształu), przesunięte i z pogłosem, żeby zwabić gracza na cienki lód albo pod nawis.
## Po każdym dźwięku 1,5 s „nasłuchuje” (skrzydła rozłożone, ucho świeci): wtedy obrywa ×2. Potem zachodzi od tyłu
## i owija: skrzydła zamykają się wokół gracza, ekran bieleje (2,5 s), −8 ciepła/s (wychłodzenie i biel nakłada
## PeaksStage2). Uwalniają 2 dashe albo strzał. Trafiony ucieka w zamieć; gdy zamieć mija, rozpada się w śnieg.
## W zamieci widać tylko jego fioletowe kropki (świecą przez mgłę).

enum State { APPROACH, MIMIC, LISTEN, STALK, WRAP, FLEE }

const MODEL := "echoveil"
const HOVER := 14.0
const HEIGHT := 2.6
const SPEED := 7.0
const LISTEN_TIME := 1.5
const LISTEN_MULT := 2.0
const STALK_TIME := 6.0
const WRAP_RANGE := 2.2
const WRAP_TIME := 2.5
const WRAP_DASHES := 2
const SOUNDS: Array[StringName] = [&"step_run", &"shot", &"chime"]
const DROP_CHANCE := 0.5

var state := State.APPROACH
## Miejsca, w które wabi (cienki lód, stoki): ustawia PeaksStage2.
var lures: Array[Vector3] = []
var wrapping := false
var mimics := 0

var _t := 0.0
var _timer := 0.0
var _goal := Vector3.ZERO
var _spin := 0.0
var _rotor: Node3D
var _ribbons: Node3D
var _dots: Array[MeshInstance3D] = []
var _dashes := 0
var _was_dashing := false
var _wrap_at := Vector3.ZERO


func _ready() -> void:
	max_health = 45.0
	super._ready()
	collision_mask = 0
	_pick_goal()


func scan_id() -> StringName:
	return &"echoveil"


func scan_name() -> String:
	return "Echoveil"


func _build() -> void:
	var shape := SphereShape3D.new()
	shape.radius = 1.3
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)
	_model = Node3D.new()
	add_child(_model)
	var scene := PeaksProps.instance(MODEL)
	_rotor = Node3D.new()
	_rotor.name = "RotorPivot"
	_model.add_child(_rotor)
	for n: String in ["Rotor", "RotorDetail"]:
		var part := scene.find_child(n, true, false) as Node3D
		if part:
			part.owner = null
			part.get_parent().remove_child(part)
			_rotor.add_child(part)
	_ribbons = scene.find_child("Ribbons", true, false) as Node3D
	if _ribbons:
		_ribbons.owner = null
		_ribbons.get_parent().remove_child(_ribbons)
		_model.add_child(_ribbons)
	scene.free()
	# Kropki widoczne przez zamieć (mgła ich nie gasi): jądro i końce skrzydeł.
	var dot_mat := StandardMaterial3D.new()
	dot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dot_mat.disable_fog = true
	dot_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dot_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dot_mat.albedo_color = Color(0.85, 0.6, 1.0, 1.0)
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.add_point(0.45, Color(1, 1, 1, 0.8))
	grad.set_color(grad.get_point_count() - 1, Color(1, 1, 1, 0))
	tex.gradient = grad
	dot_mat.albedo_texture = tex
	var quad := QuadMesh.new()
	quad.size = Vector2(0.34, 0.34)
	for k in 4:
		var dot := MeshInstance3D.new()
		dot.mesh = quad
		dot.material_override = dot_mat
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rotor.add_child(dot)
		if k > 0:
			var a := TAU * (k - 1) / 3.0
			dot.position = Vector3(cos(a) * 1.9, 0.3, sin(a) * 1.9)
		else:
			dot.scale = Vector3.ONE * 1.6
		_dots.append(dot)


func _drop_entry() -> Dictionary:
	return Pickup.entry_for(&"frost_core", 1) if randf() < DROP_CHANCE else {}


func _death_effect() -> void:
	_release()
	Effects.burst(get_parent(), global_position, Color(0.8, 0.6, 1.0), 30)


func take_hit(amount: float, from := Vector3.INF) -> bool:
	if dead:
		return false
	var mult := LISTEN_MULT if state == State.LISTEN else 1.0
	if state == State.LISTEN:
		GameState.learn(&"echoveil", "listen")
	if wrapping:
		GameState.learn(&"echoveil", "free")
		_release()
	var lethal := super.take_hit(amount * mult, from)
	if not lethal:
		_flee()
	return lethal


## Koniec zamieci: rozpada się w śnieg (bez łupu).
func dissolve() -> void:
	if dead:
		return
	_release()
	dead = true
	collision_layer = 0
	Effects.burst(get_parent(), global_position, Color(0.92, 0.94, 1.0), 26)
	var tw := create_tween()
	tw.tween_property(_model, "scale", Vector3.ONE * 0.05, 0.6)
	tw.tween_callback(queue_free)


func _physics_process(delta: float) -> void:
	_t += delta
	_tick_status(delta)
	if dead:
		return
	var player := _player()
	if player == null:
		return
	var target := player.global_position + Vector3(0, 1.0, 0)
	_timer -= delta
	match state:
		State.APPROACH:
			_fly(_goal, SPEED, delta)
			if global_position.distance_to(_goal) < 1.5 or _timer < -8.0:
				state = State.MIMIC
				_timer = 0.4
		State.MIMIC:
			_hover(delta)
			if _timer <= 0.0:
				_mimic()
				state = State.LISTEN
				_timer = LISTEN_TIME
		State.LISTEN:
			_hover(delta)
			if _timer <= 0.0:
				if mimics >= 2 and randf() < 0.6:
					state = State.STALK
					_timer = STALK_TIME
				else:
					_pick_goal()
		State.STALK:  # od tyłu, nisko, do owinięcia
			var back := -player.camera.global_basis.z if player.camera else Vector3.FORWARD
			back = Vector3(back.x, 0, back.z).normalized()
			var behind := player.global_position - back * 2.5 + Vector3(0, 1.2, 0)
			var goal := behind if global_position.distance_to(target) > 4.0 else target
			_fly(goal, SPEED * 1.2, delta)
			if global_position.distance_to(target) < WRAP_RANGE and not player.is_dashing():
				_wrap(player)
			elif _timer <= 0.0:
				_pick_goal()
		State.WRAP:
			_hold(player, delta)
			if _timer <= 0.0:
				_release()
				_flee()
		State.FLEE:
			_fly(_goal, SPEED * 1.6, delta)
			if _timer <= 0.0:
				_pick_goal()
	_pose(delta, player)


## Punkt zawisu: przy przynęcie (cienki lód, stok) za nią, albo na granicy widoczności.
func _pick_goal() -> void:
	state = State.APPROACH
	_timer = 0.0
	var player := _player()
	var center := player.global_position if player else global_position
	var best := Vector3.INF
	for l in lures:
		if l.distance_to(center) < 35.0 and (best == Vector3.INF or l.distance_to(center) < best.distance_to(center)):
			best = l
	if best != Vector3.INF:
		var away := _flat(best - center).normalized()
		_goal = best + away * 4.0 + Vector3(0, HEIGHT, 0)
	else:
		var a := randf() * TAU
		_goal = center + Vector3(cos(a), 0, sin(a)) * HOVER + Vector3(0, HEIGHT, 0)
	_goal.y = _ground(_goal.x, _goal.z) + HEIGHT


func _flee() -> void:
	state = State.FLEE
	_timer = 2.2
	var player := _player()
	var away := _flat(global_position - (player.global_position if player else global_position)).normalized()
	if away == Vector3.ZERO:
		away = Vector3.RIGHT
	_goal = global_position + away * 18.0
	_goal.y = _ground(_goal.x, _goal.z) + HEIGHT


## Powtórzony dźwięk: przesunięty i z pogłosem (drugi, cichszy po chwili).
func _mimic() -> void:
	mimics += 1
	var id: StringName = SOUNDS[randi() % SOUNDS.size()]
	Sfx.play(id, global_position, 0.25)
	get_tree().create_timer(0.28).timeout.connect(func() -> void:
		if is_instance_valid(self):
			Sfx.play(id, global_position + Vector3(3, 0, 2), 0.3))
	GameState.learn(&"echoveil", "mimic")


func _wrap(player: Player) -> void:
	state = State.WRAP
	_timer = WRAP_TIME
	wrapping = true
	_dashes = 0
	_was_dashing = true
	_wrap_at = player.global_position
	GameState.learn(&"echoveil", "wrap")


func _release() -> void:
	wrapping = false


func _hold(player: Player, delta: float) -> void:
	global_position = global_position.lerp(player.global_position + Vector3(0, 1.1, 0), clampf(10.0 * delta, 0.0, 1.0))
	player.global_position = Vector3(_wrap_at.x, player.global_position.y, _wrap_at.z)
	player.velocity.x = 0.0
	player.velocity.z = 0.0
	player.push_velocity = Vector3.ZERO
	var dashing := player.is_dashing()
	if dashing and not _was_dashing:
		_dashes += 1
		if _dashes >= WRAP_DASHES:
			GameState.learn(&"echoveil", "free")
			_release()
			_flee()
	_was_dashing = dashing


func _hover(delta: float) -> void:
	var g := _goal + Vector3(sin(_t * 0.7) * 1.2, sin(_t * 1.3) * 0.4, cos(_t * 0.6) * 1.2)
	global_position = global_position.lerp(g, clampf(1.5 * delta, 0.0, 1.0))


func _fly(goal: Vector3, speed: float, delta: float) -> void:
	var d := goal - global_position
	var step := speed * delta
	global_position += d.normalized() * minf(step, d.length())
	var floor_y := _ground(global_position.x, global_position.z) + 1.2
	global_position.y = maxf(global_position.y, floor_y)


## Tarcza zwrócona do gracza, wiruje (wolniej, gdy nasłuchuje); owijając, skrzydła zwijają się wokół gracza.
func _pose(delta: float, player: Player) -> void:
	var to := player.global_position + Vector3(0, 1.0, 0) - global_position
	if to.length_squared() > 0.01:
		var n := to.normalized()
		var x := n.cross(Vector3.UP)
		if x.length_squared() < 0.01:
			x = Vector3.RIGHT
		x = x.normalized()
		var z := x.cross(n).normalized()
		var spin_rate := 1.2 if state == State.LISTEN else (9.0 if state == State.WRAP else 4.0)
		_spin += spin_rate * delta
		_rotor.global_basis = Basis(x, n, z) * Basis(Vector3.UP, _spin)
	var cup := 0.6 if state == State.WRAP else (1.15 if state == State.LISTEN else 1.0)
	_rotor.scale = _rotor.scale.lerp(Vector3(cup, 1.0, cup), clampf(6.0 * delta, 0.0, 1.0))
	if _ribbons:
		_ribbons.rotation = Vector3(sin(_t * 2.3) * 0.25, sin(_t * 1.1) * 0.4, sin(_t * 1.7) * 0.2)
	var glow := 1.0 + (0.6 if state == State.LISTEN else 0.0)
	if _dots.size() > 0:
		_dots[0].scale = Vector3.ONE * 1.6 * glow
