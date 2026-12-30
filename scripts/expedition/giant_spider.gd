class_name GiantSpider
extends ForestCreature
## Wspólna baza Spindlera i Królowej Pająków: chodzą po ziemi na szczudłach (SpiderRig), omijają trzony, nie skaczą od trafień.
## Bryła zderzeń to walec wysoko nad ziemią, więc gracz przechodzi pod nimi i między nogami.

const SHAPES := preload("res://scripts/fx/forest_spiders.gd")
const MARK := Color(1.0, 0.16, 0.2)

## Środek i promień pajęczego obszaru: pająki z niego nie wychodzą.
var home := Vector3.ZERO
var home_radius := 22.0
## Miejsce trafienia (ustawia broń przed take_hit).
var last_hit_point := Vector3.INF

var rig: SpiderRig
var _body: Node3D
var _core: Node3D
var _yaw := 0.0
var _y := 0.0
var _tilt := Vector3.UP
var _lift := 0.0
var _slump := 0.0
var _mark: MeshInstance3D
var _mark_mat: StandardMaterial3D


func _ready() -> void:
	super._ready()
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	_mark = MeshInstance3D.new()
	_mark.mesh = ImmediateMesh.new()
	_mark.top_level = true
	_mark.visible = false
	_mark.set_meta("no_outline", true)
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark_mat = StandardMaterial3D.new()
	_mark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mark_mat.albedo_color = MARK
	_mark_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mark.material_override = _mark_mat
	add_child(_mark)


func _make_rig(kind: String, points: Array, thick: float, core: Vector3) -> void:
	_model = Node3D.new()
	_model.top_level = true
	add_child(_model)
	_body = Node3D.new()
	_model.add_child(_body)
	_core = Node3D.new()
	_core.position = core
	_body.add_child(_core)
	rig = SpiderRig.new()
	rig.setup(kind, points, thick)
	rig.ground = _ground
	_model.add_child(rig)


func _capsule(radius: float, from: float, to: float) -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = to - from
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = (from + to) * 0.5
	add_child(cs)


func _add_mesh(kind: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = kind
	mi.mesh = SHAPES.part(kind)
	_body.add_child(mi)
	return mi


## Postaw od razu w tym miejscu (stopy na ziemi).
func settle(at: Vector3, yaw := 0.0) -> void:
	_y = _ground(at.x, at.z)
	global_position = Vector3(at.x, _y, at.z)
	_yaw = yaw
	_tilt = Vector3.UP
	rig.body = Transform3D(Basis(Vector3.UP, _yaw), global_position)
	rig.plant()
	_y = float(rig.stance()[0])
	_walk(Vector3.ZERO, 0.0)


## Jeden krok ruchu: `move` to prędkość w poziomie. Trzony i kolce zatrzymują, pagórki nie.
func _walk(move: Vector3, delta: float) -> void:
	if delta > 0.0:
		if move.length() > 0.01:
			var next := global_position + move * delta
			var off := _flat(next - home)
			if off.length() > home_radius and off.dot(move) > 0.0:
				move = move.slide(off.normalized())
		var stand: Array = rig.stance()
		# Ciało trzyma się nad stopami, ale nigdy nie zanurza się w pagórku pod sobą.
		var goal := _ground(global_position.x, global_position.z) if rig.dangling else maxf(float(stand[0]), _ground(global_position.x, global_position.z) - 0.6)
		_y = lerpf(_y, goal, 1.0 - exp(-delta * 5.0))
		var up: Vector3 = Vector3.UP if rig.dangling else Vector3.UP.lerp(stand[1], 0.45).normalized()
		_tilt = _tilt.lerp(up, 1.0 - exp(-delta * 4.0)).normalized()
		velocity = Vector3(move.x, 0, move.z)
		move_and_slide()
		global_position.y = _y + _lift
	var turn := Basis(Quaternion(Vector3.UP, _tilt)) * Basis(Vector3.UP, _yaw)
	rig.body = Transform3D(turn, global_position - Vector3(0, _slump, 0))
	_model.global_position = global_position  # przed nogami, bo ich kości liczą się w świecie
	rig.tick(delta)
	_body.global_transform = rig.body


func _turn_to(at: Vector3, delta: float, speed: float) -> void:
	var to := _flat(at - global_position)
	if to.length() > 0.3:
		_yaw = rotate_toward(_yaw, atan2(to.x, to.z), speed * delta)


## Czerwony krąg: tu spadnie cios. Układa się na ziemi punkt po punkcie, więc pagórek go nie zasłania. `k` 0..1 = jak blisko do ciosu.
func _show_mark(at: Vector3, radius: float, k: float) -> void:
	_mark.visible = true
	_mark.global_transform = Transform3D(Basis.IDENTITY, at)
	_mark_mat.albedo_color = Color(MARK, lerpf(0.4, 1.0, k))
	var ring := _mark.mesh as ImmediateMesh
	ring.clear_surfaces()
	ring.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var wide := 0.1 + 0.03 * radius
	for i in 41:
		var out := Vector3(cos(i * TAU / 40.0), 0, sin(i * TAU / 40.0))
		for r: float in [radius - wide, radius]:
			var p := out * r
			ring.surface_add_vertex(Vector3(p.x, _ground(at.x + p.x, at.z + p.z) + 0.12 - at.y, p.z))
	ring.surface_end()


## Czy strzał przeszedł przez czuły worek: prosta z kamery gracza przez miejsce trafienia na ciele.
func _hit_core() -> bool:
	if last_hit_point == Vector3.INF:
		return false
	var spot := HeadSpot.of(self)
	var player := _player()
	if spot == null or player == null or player.camera == null:
		return false
	var eye := player.camera.global_position
	return spot.ray_hit(eye, (last_hit_point - eye).normalized()) > 0.0


## Nogi stoją na ziemi, więc model nie podskakuje od trafień jak u małych stworów: jest błysk.
func take_hit(amount: float, _from := Vector3.INF) -> bool:
	if dead:
		return false
	var crit := _hit_core()
	last_hit_point = Vector3.INF
	health = maxf(0.0, health - amount * (2.0 if crit else 1.0))
	HitFx.flash(_model, 1.3 if crit else 0.6)
	if crit:
		Effects.burst(get_parent(), _core.global_position, MARK, 14)
	if health <= 0.0:
		_die()
		return true
	_on_hit()
	return false


## Śmierć: szczudła się uginają, ciało osiada na ziemi i rozpada się w strzępy jedwabiu.
func _die() -> void:
	dead = true
	collision_layer = 0
	_mark.visible = false
	GameState.learn(scan_id(), "kill")
	killed.emit(self)
	_death_effect()
	_drop()
	var tween := create_tween()
	tween.tween_property(self, "_slump", _fall_depth(), 1.1).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.9)
	tween.tween_callback(set_physics_process.bind(false))  # teraz model tylko maleje, nogi go nie ustawiają
	tween.tween_callback(func() -> void: Effects.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Color(0.95, 0.88, 0.95), 70))
	tween.tween_property(_model, "scale", Vector3.ONE * 0.02, 0.35).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


func _fall_depth() -> float:
	return 1.2


func _death_effect() -> void:
	Effects.burst(get_parent(), _core.global_position, MARK, 40)
	Sfx.play(&"death", global_position)
