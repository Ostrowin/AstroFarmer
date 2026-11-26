class_name Leech
extends Node3D
## Pijawka w łęgu (Bagna Mgieł, etap 1; plan: docs/Bagna_Mgiel_etap1.md). Pływa tuż pod taflą, garb grzbietu
## wystaje nad wodę, a za nią ciągnie się kilwater w kształcie V. Krąży po łęgu; gdy gracz wejdzie do wody blisko,
## płynie ku jego nogom i przysysa się (LeechSwarm). Nie wychodzi na ląd: gdy gracz stanie na suchym, krąży
## przy brzegu i po chwili wraca do łęgu. Nie da się jej zastrzelić (to teren, nie przeciwnik); Boomshroom zabija.

enum State { IDLE, CHASE, RETURN }

const MODEL := preload("res://art/models/marsh/leech.glb")
const IDLE_SPEED := 0.7
const CHASE_SPEED := 3.3
const SENSE := 6.0
const ATTACH_DIST := 0.9
const GIVE_UP := 2.0
const LEASH := 25.0

var state: State = State.IDLE
var bed_center := Vector3.ZERO
var bed_radius := 5.0
var terrain: MarshTerrain
var swarm: LeechSwarm
var dead := false

var _orbit := 0.0
var _orbit_dir := 1.0
var _orbit_r := 3.0
var _give_up := 0.0
var _speed := 0.0
var _model: Node3D
var _wake: MeshInstance3D
static var _wake_mesh: ArrayMesh
static var _wake_mat: StandardMaterial3D


func _ready() -> void:
	add_to_group("leech")
	_model = MODEL.instantiate() as Node3D
	var s := randf_range(0.9, 1.35)
	_model.scale = Vector3(1.8, 1.6, 1.0) * s  # grubsza niż w modelu: ma być widać garb nad wodą
	add_child(_model)
	MarshProps.apply(_model, "leech")
	_wake = MeshInstance3D.new()
	_wake.mesh = _get_wake_mesh()
	_wake.material_override = _wake_mat
	_wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wake.position = Vector3(0, 0.03, 0.05)
	add_child(_wake)
	_orbit = randf() * TAU
	_orbit_dir = 1.0 if randf() < 0.5 else -1.0
	_orbit_r = bed_radius * randf_range(0.3, 0.8)


func _physics_process(delta: float) -> void:
	if dead or swarm == null:
		return
	var player := swarm.player
	var target := global_position
	var speed := IDLE_SPEED
	var to_player := Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z)
	var player_wet := swarm.player_in_water()
	var from_bed := Vector2(global_position.x - bed_center.x, global_position.z - bed_center.z).length()
	match state:
		State.IDLE:
			_orbit += delta * _orbit_dir * IDLE_SPEED / maxf(_orbit_r, 0.5)
			target = bed_center + Vector3(cos(_orbit), 0, sin(_orbit)) * _orbit_r
			var pb := Vector2(player.global_position.x - bed_center.x, player.global_position.z - bed_center.z).length()
			if player_wet and pb < bed_radius + SENSE and swarm.can_attach():
				state = State.CHASE
				_give_up = 0.0
		State.CHASE:
			target = player.global_position
			speed = CHASE_SPEED
			if not player_wet or not swarm.can_attach():
				_give_up += delta
				if _give_up > GIVE_UP:
					state = State.RETURN
			else:
				_give_up = 0.0
				if to_player.length() < ATTACH_DIST and swarm.attach():
					_remove()
					return
			if from_bed > bed_radius + LEASH:
				state = State.RETURN
		State.RETURN:
			target = bed_center
			speed = IDLE_SPEED * 2.0
			if from_bed < bed_radius * 0.8:
				state = State.IDLE
	_move(target, speed, delta)


func _move(target: Vector3, speed: float, delta: float) -> void:
	var to := Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	var moved := 0.0
	if to.length() > 0.15:
		var dir := to.normalized()
		var step := minf(speed * delta, to.length())
		var next := global_position + dir * step
		# Nie wychodzi z wody: zatrzymuje się na brzegu.
		if terrain == null or terrain.water_depth(next.x, next.z) > 0.05 or terrain.water_depth(global_position.x, global_position.z) <= 0.05:
			global_position = next
			moved = step
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), minf(delta * 6.0, 1.0))
	_speed = lerpf(_speed, moved / maxf(delta, 0.001), minf(delta * 5.0, 1.0))
	global_position.y = MarshTerrain.WATER_Y + 0.015  # grzbiet nad taflą (woda jest nieprzezroczysta)
	_wake.visible = _speed > 0.4
	var k := clampf(_speed / CHASE_SPEED, 0.3, 1.2)
	_wake.scale = Vector3(k, 1.0, k * 1.2)


## Boomshroom: pijawka w zasięgu ginie.
func kill() -> void:
	if dead:
		return
	dead = true
	Effects.burst(get_parent(), global_position + Vector3(0, 0.1, 0), Color(0.5, 0.2, 0.08), 8)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3(1.2, 0.05, 1.2), 0.3)
	tween.tween_callback(queue_free)


func _remove() -> void:
	dead = true
	queue_free()


## Kilwater w kształcie V: dwa cienkie, bledniejące pasy od głowy do tyłu.
static func _get_wake_mesh() -> ArrayMesh:
	if _wake_mesh:
		return _wake_mesh
	_wake_mat = StandardMaterial3D.new()
	_wake_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wake_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_wake_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_wake_mat.vertex_color_use_as_albedo = true
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sgn in [-1.0, 1.0]:
		var n := 6
		for i in n:
			var u0 := i / float(n)
			var u1 := (i + 1) / float(n)
			var quad := []
			for u in [u0, u1]:
				var c := Vector3(sgn * 0.5 * u, 0.0, -1.1 * u)
				var w: float = 0.05 + 0.08 * u
				quad.append([c + Vector3(-w * 0.5, 0, 0), c + Vector3(w * 0.5, 0, 0), Color(0.8, 0.85, 0.78, 0.22 * (1.0 - u))])
			var a: Array = quad[0]
			var b: Array = quad[1]
			for v in [[a[0], a[2]], [b[0], b[2]], [a[1], a[2]], [a[1], a[2]], [b[0], b[2]], [b[1], b[2]]]:
				st.set_color(v[1])
				st.set_normal(Vector3.UP)
				st.add_vertex(v[0])
	_wake_mesh = st.commit()
	return _wake_mesh
