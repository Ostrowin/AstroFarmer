class_name Razorwing
extends ForestCreature
## Razorwing (Bagna Mgieł): obca ważka (rozpiętość ok. 1,9 m), metaliczny turkus w pomarańczowe pasy,
## cztery przezroczyste skrzydła. Stadem krąży nisko nad wodą wokół gracza, raz po raz robi gwałtowne
## skoki w bok (jak ważka), potem pojedynczo zawisa z boku (skrzydła brzęczą, oczy rozbłyskują) i rzuca
## się na wylot przez miejsce, gdzie gracz stoi. Ugryzienie 8. Unik: dash w bok; strzał w zawisie.
## Trafiona odskakuje. Ogłuszona albo złapana spada na wodę i chwilę leży. Łup: Toxin Gland (z szansą).

enum State { CIRCLE, WARN, DART, RECOVER, DOWN }

## Ścieżki modeli zamiast preload: model wczytuje się przy pierwszym stworze, a nie przy kompilacji
## każdego skryptu, który odwołuje się do tej klasy (inaczej łąka wczytywała modele lasu i bagna).
const MODEL := "res://art/models/marsh/razorwing.glb"
const BITE_DAMAGE := 8.0
const FLY_SPEED := 8.0
const DART_SPEED := 17.0
const DART_OVERSHOOT := 4.5
const WARN_TIME := 0.45
const DROP_CHANCE := 0.4

var state: State = State.CIRCLE
var darts := 0

var _t := 0.0
var _timer := 0.0
var _orbit := 0.0
var _orbit_r := 8.0
var _height := 1.8
var _jink := Vector3.ZERO
var _jink_t := 0.0
var _dart_from := Vector3.ZERO
var _dart_to := Vector3.ZERO
var _bit := false
var _wings: Array[Node3D] = []
var _wing_side: Array[float] = []
var _eyes: Array[ShaderMaterial] = []


func _ready() -> void:
	max_health = 15.0
	super._ready()
	collision_mask = 0  # lata swobodnie
	_orbit = randf() * TAU
	_orbit_r = randf_range(6.0, 10.0)
	_height = randf_range(1.4, 2.4)
	_timer = randf_range(2.0, 5.0)


func scan_id() -> StringName:
	return &"razorwing"


func scan_name() -> String:
	return "Razorwing"


func _build() -> void:
	var shape := SphereShape3D.new()
	shape.radius = 0.45
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)
	_model = (load(MODEL) as PackedScene).instantiate() as Node3D
	add_child(_model)
	MarshProps.apply(_model, "razorwing")
	for nm in ["WingFL", "WingFR", "WingBL", "WingBR"]:
		var w := _model.find_child(nm, true, false) as Node3D
		if w:
			_wings.append(w)
			_wing_side.append(1.0 if nm.ends_with("L") else -1.0)
			if LandLook.wants_new(&"marsh"):
				w.scale = Vector3(1.1, 1.0, 1.7)  # szersze skrzydła: czytelne z daleka
	var body := _model.find_child("Body", true, false) as MeshInstance3D
	if body:
		for i in body.mesh.get_surface_count():
			var src := body.mesh.surface_get_material(i)
			if src and src.resource_name.begins_with("RazorEye"):
				var m := (body.get_surface_override_material(i) as ShaderMaterial).duplicate() as ShaderMaterial
				body.set_surface_override_material(i, m)
				_eyes.append(m)


func _drop_entry() -> Dictionary:
	return Pickup.entry_for(&"toxin_gland", 1) if randf() < DROP_CHANCE else {}


func _death_effect() -> void:
	Effects.burst(get_parent(), global_position, Color(0.3, 0.9, 0.85), 18)


func _on_hit() -> void:
	# Trafiona odskakuje w górę i w bok, potem wraca do krążenia.
	if state != State.DOWN:
		state = State.RECOVER
		_timer = 0.9


func _physics_process(delta: float) -> void:
	_t += delta
	_tick_status(delta)
	if dead:
		return
	var player := _player()
	if player == null:
		return
	if is_stunned() and state != State.DOWN:
		state = State.DOWN
	var buzz := 34.0
	var glow := 1.0
	match state:
		State.CIRCLE:
			_orbit += delta * FLY_SPEED / _orbit_r
			# Skoki w bok jak u ważki: co chwilę nagłe przesunięcie, które zaraz wygasa.
			_jink_t -= delta
			if _jink_t <= 0.0:
				_jink_t = randf_range(0.6, 1.6)
				_jink = Vector3(randf_range(-1, 1), randf_range(-0.3, 0.4), randf_range(-1, 1)).normalized() * randf_range(1.5, 3.0)
			_jink = _jink.lerp(Vector3.ZERO, minf(delta * 3.0, 1.0))
			var c := player.global_position
			var goal := Vector3(c.x + cos(_orbit) * _orbit_r, 0.0, c.z + sin(_orbit) * _orbit_r) + _jink
			goal.y = _ground(goal.x, goal.z) + _height + sin(_t * 2.3) * 0.3
			_move_toward(goal, FLY_SPEED * 1.5, delta)
			_timer -= delta
			if _timer <= 0.0 and _flat(global_position - c).length() < 14.0:
				state = State.WARN
				_timer = WARN_TIME
				Sfx.play(&"bite", global_position)
		State.WARN:  # zawisa z boku, brzęczy szybciej, oczy rozbłyskują
			_timer -= delta
			buzz = 60.0
			glow = 4.0
			_look_at_dir(player.global_position - global_position)
			if _timer <= 0.0:
				state = State.DART
				_bit = false
				_dart_from = global_position
				var target := player.global_position + Vector3(0, 1.0, 0)
				var dir := (target - global_position)
				dir.y *= 0.3
				_dart_to = target + dir.normalized() * DART_OVERSHOOT
		State.DART:  # na wylot przez miejsce gracza
			buzz = 20.0
			var to := _dart_to - global_position
			if to.length() < 0.4:
				_end_dart()
			else:
				global_position += to.normalized() * minf(DART_SPEED * delta, to.length())
				_look_at_dir(to)
			if not _bit and (player.global_position + Vector3(0, 1.0, 0)).distance_to(global_position) < 1.1:
				_bit = true
				if _hurt(player, BITE_DAMAGE):
					Sfx.play(&"bite", global_position)
		State.RECOVER:
			_timer -= delta
			var away := _flat(global_position - player.global_position).normalized()
			_move_toward(global_position + away * 5.0 + Vector3(0, 2.0, 0), FLY_SPEED * 1.2, delta)
			if _timer <= 0.0:
				state = State.CIRCLE
				_timer = randf_range(2.5, 5.5)
		State.DOWN:  # spada na wodę i leży, póki ogłuszona
			buzz = 0.0
			var floor_y := _ground(global_position.x, global_position.z) + 0.15
			if global_position.y > floor_y:
				global_position.y = maxf(floor_y, global_position.y - 9.0 * delta)
			if not is_stunned():
				state = State.RECOVER
				_timer = 1.0
	# Nie schodzi pod wodę ani w kępy.
	var min_y := _ground(global_position.x, global_position.z) + (0.15 if state == State.DOWN else 0.5)
	global_position.y = maxf(global_position.y, min_y)
	_animate(buzz, glow)


func _end_dart() -> void:
	darts += 1
	state = State.RECOVER
	_timer = 1.2


func _move_toward(goal: Vector3, speed: float, delta: float) -> void:
	var to := goal - global_position
	var step := minf(speed * delta, to.length())
	if step > 0.001:
		global_position += to.normalized() * step
		_look_at_dir(to)


func _look_at_dir(dir: Vector3) -> void:
	var flat := _flat(dir)
	if flat.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(flat.x, flat.z), 0.25)


func _animate(buzz: float, glow: float) -> void:
	# Przednia i tylna para skrzydeł w przeciwnej fazie (jak u ważki); leżąca: skrzydła płasko.
	for i in _wings.size():
		var phase := 0.0 if i < 2 else PI
		var a := sin(_t * buzz + phase) * 0.55 if buzz > 0.0 else -0.15
		_wings[i].rotation.z = a * _wing_side[i]
	if _model:
		_model.position.y = sin(_t * 5.0) * 0.05 if buzz > 0.0 else 0.0
		_model.rotation.x = -0.25 if state == State.DART else 0.0
	for m in _eyes:
		m.set_shader_parameter("strength_in", 1.6 * glow)
		m.set_shader_parameter("strength_out", 1.6 * glow)
