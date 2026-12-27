class_name StiltShoebill
extends StaticBody3D
## Stilt Shoebill (Bagna Mgieł, etap 1): wysoki ptak (2,6 m) na szczudłach nóg, stoi nieruchomo w płyciźnie jak
## martwa gałąź. Kto podejdzie na STRIKE_RANGE (gracz albo stworzenie), dostaje dziobem: najpierw cofa głowę
## (zapowiedź), potem nagłe dziobnięcie (16 obrażeń). Nie da się go zabić: strzał go płoszy, odlatuje susem
## na inną płyciznę. Bije też stworzenia, więc można wciągnąć w niego pościg.

enum State { STAND, WARN, STRIKE, RECOVER, FLEE }

## Ścieżki modeli zamiast preload: model wczytuje się przy pierwszym stworze, a nie przy kompilacji
## każdego skryptu, który odwołuje się do tej klasy (inaczej łąka wczytywała modele lasu i bagna).
const MODEL := "res://art/models/marsh/shoebill.glb"
const MODEL_STRIKE := "res://art/models/marsh/shoebill_strike.glb"
const STRIKE_RANGE := 4.0
const STRIKE_DAMAGE := 16.0
const WARN_TIME := 0.45
const STRIKE_TIME := 0.35
const RECOVER_TIME := 1.6
const FLEE_TIME := 2.2

var state: State = State.STAND
var terrain: MarshTerrain
var strikes := 0
var flights := 0

var _t := 0.0
var _timer := 0.0
var _target: Node3D
var _idle: Node3D
var _strike: Node3D
var _wing_l: Node3D
var _wing_r: Node3D
var _flee_from := Vector3.ZERO
var _flee_to := Vector3.ZERO


func _ready() -> void:
	add_to_group("shoebill")
	collision_layer = 4
	collision_mask = 0
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 2.4
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = Vector3(0, 1.4, 0)
	add_child(col)
	_idle = (load(MODEL) as PackedScene).instantiate() as Node3D
	add_child(_idle)
	MarshProps.apply(_idle, "shoebill")
	# Rozpostarte skrzydła widać tylko w locie (stojący ma je złożone na bokach).
	_wing_l = _idle.find_child("WingL", true, false) as Node3D
	_wing_r = _idle.find_child("WingR", true, false) as Node3D
	_show_wings(false)
	_strike = (load(MODEL_STRIKE) as PackedScene).instantiate() as Node3D
	_strike.visible = false
	add_child(_strike)
	MarshProps.apply(_strike, "shoebill")
	_t = randf() * 10.0
	rotation.y = randf() * TAU


func scan_id() -> StringName:
	return &"stilt_shoebill"


func get_scan_info() -> Dictionary:
	return {"id": scan_id(), "name": "Stilt Shoebill"}


## Strzał nie rani: płoszy (odlatuje na inną płyciznę).
func take_hit(_amount: float, _from := Vector3.INF) -> bool:
	if state != State.FLEE:
		_flee()
	return false


func _physics_process(delta: float) -> void:
	_t += delta
	match state:
		State.STAND:
			_target = _nearest_target()
			if _target:
				_face(_target.global_position, delta * 10.0)
				state = State.WARN
				_timer = WARN_TIME
				Sfx.play(&"snap", global_position)
			else:
				# Stoi jak gałąź: tylko czasem obraca głowę (całym ciałem, powoli).
				rotation.y += sin(_t * 0.3) * 0.002
		State.WARN:  # cofa głowę: przechyla się do tyłu
			_timer -= delta
			if is_instance_valid(_target):
				_face(_target.global_position, delta * 8.0)
			_idle.rotation.x = -0.18 * (1.0 - _timer / WARN_TIME)
			if _timer <= 0.0:
				state = State.STRIKE
				_timer = STRIKE_TIME
				_idle.visible = false
				_strike.visible = true
				_idle.rotation.x = 0.0
				_hit()
		State.STRIKE:
			_timer -= delta
			if _timer <= 0.0:
				state = State.RECOVER
				_timer = RECOVER_TIME
				_idle.visible = true
				_strike.visible = false
		State.RECOVER:
			_timer -= delta
			if _timer <= 0.0:
				state = State.STAND
		State.FLEE:  # sus w powietrze i lądowanie na innej płyciźnie
			_timer -= delta
			var k := clampf(1.0 - _timer / FLEE_TIME, 0.0, 1.0)
			var p := _flee_from.lerp(_flee_to, k)
			p.y += sin(k * PI) * 9.0
			global_position = p
			_idle.rotation.x = -0.5 * sin(k * PI)
			# Machanie skrzydłami: mocne przy starcie, szybowanie w połowie, hamowanie przed lądowaniem.
			var beat := 9.0 if k < 0.3 or k > 0.8 else 4.0
			var amp := 0.75 if k < 0.3 or k > 0.8 else 0.35
			_flap(sin(_t * beat) * amp + 0.1)
			if _timer <= 0.0:
				global_position = _flee_to
				_idle.rotation.x = 0.0
				_show_wings(false)
				state = State.RECOVER
				_timer = RECOVER_TIME


func _show_wings(on: bool) -> void:
	for w in [_wing_l, _wing_r]:
		if w:
			(w as Node3D).visible = on
	if not on:
		_flap(0.0)


## Kąt skrzydeł w górę (obrót wokół osi ciała; lewe +, prawe -).
func _flap(lift: float) -> void:
	if _wing_l:
		_wing_l.rotation.z = lift
	if _wing_r:
		_wing_r.rotation.z = -lift


func is_flying() -> bool:
	return state == State.FLEE


## Gracz albo stworzenie w zasięgu dzioba (przed lub obok ptaka).
func _nearest_target() -> Node3D:
	var best: Node3D = null
	var bd := STRIKE_RANGE
	var player := get_tree().get_first_node_in_group("player") as Player
	if player and player.health > 0.0:
		var d := _flat_dist(player.global_position)
		if d < bd:
			best = player
			bd = d
	for node in get_tree().get_nodes_in_group("forest_creature"):
		var fc := node as ForestCreature
		if fc and not fc.dead and not fc.phantom:
			var d := _flat_dist(fc.global_position)
			if d < bd:
				best = fc
				bd = d
	return best


func _hit() -> void:
	strikes += 1
	Sfx.play(&"bite", global_position)
	var fwd := global_transform.basis.z
	var tip := global_position + fwd * 2.2
	Effects.burst(get_parent(), Vector3(tip.x, MarshTerrain.WATER_Y + 0.1, tip.z), Color(0.75, 0.8, 0.72), 12)
	var player := get_tree().get_first_node_in_group("player") as Player
	if player and _flat_dist(player.global_position) < STRIKE_RANGE + 0.5:
		player.take_enemy_damage(STRIKE_DAMAGE, global_position)
		GameState.learn(scan_id(), "strike")
	for node in get_tree().get_nodes_in_group("forest_creature"):
		var fc := node as ForestCreature
		if fc and not fc.dead and _flat_dist(fc.global_position) < STRIKE_RANGE + 0.5:
			fc.take_hit(STRIKE_DAMAGE, global_position)


func _flee() -> void:
	flights += 1
	_strike.visible = false
	_idle.visible = true
	_show_wings(true)
	GameState.learn(scan_id(), "scare")
	Sfx.play(&"roar", global_position)
	_flee_from = global_position
	_flee_to = global_position
	if terrain:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var fallback := Vector3.INF
		for attempt in 120:
			var a := rng.randf_range(0.0, TAU)
			var d := rng.randf_range(22.0, 60.0)
			var x := global_position.x + cos(a) * d
			var z := global_position.z + sin(a) * d
			if absf(x) > terrain.half_size - 15.0 or absf(z) > terrain.half_size - 15.0:
				continue
			if terrain.in_arena(x, z, 4.0) or terrain.near_pad(x, z, 15.0) or terrain.in_titan(x, z, 2.0):
				continue
			var h := terrain.mesh_height_at(x, z)
			if h > -0.7 and h < -0.1:
				_flee_to = Vector3(x, MarshTerrain.WATER_Y, z)
				break
			if h < -0.05 and fallback == Vector3.INF:
				fallback = Vector3(x, MarshTerrain.WATER_Y, z)
		if _flee_to == global_position and fallback != Vector3.INF:
			_flee_to = fallback  # brak płycizny w okolicy: byle woda
	state = State.FLEE
	_timer = FLEE_TIME
	_idle.visible = true
	_strike.visible = false
	_face(_flee_to, 1.0)


func _face(p: Vector3, weight: float) -> void:
	var d := Vector2(p.x - global_position.x, p.z - global_position.z)
	if d.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.y), clampf(weight, 0.0, 1.0))


func _flat_dist(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()
