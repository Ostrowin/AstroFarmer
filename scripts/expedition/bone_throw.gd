class_name BoneThrow
extends Node3D
## Kość rzucona przez Bonepickera (faza 2): leci po łuku i kręci się. Zatrzymuje się na pierwszej przeszkodzie
## świata (żebra olbrzyma, kępa, korzeń), trafiony gracz traci zdrowie. Chybiona leży chwilę na ziemi.

const GRAVITY := 9.8
const HIT_RADIUS := 0.9
const MAX_LIFE := 4.0

var damage := 14.0
var owner_boss: Node
var vel := Vector3.ZERO
var done := false

var _life := 0.0
var _spin := Vector3.ZERO
var _mesh: Node3D


func _ready() -> void:
	_mesh = MarshProps.instance("m_bone" if LandLook.wants_new(&"marsh") else "bone_small")
	_mesh.scale = Vector3.ONE * 0.32
	add_child(_mesh)
	_spin = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * randf_range(9.0, 13.0)


## Start i cel w świecie; `time` = czas lotu do celu (s).
func launch(from: Vector3, to: Vector3, time: float) -> void:
	global_position = from
	vel = (to - from) / time
	vel.y += 0.5 * GRAVITY * time


func _physics_process(delta: float) -> void:
	if done:
		return
	_life += delta
	if _life > MAX_LIFE:
		queue_free()
		return
	var prev := global_position
	vel.y -= GRAVITY * delta
	var next := prev + vel * delta
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(prev, next, 1)
	var hit := space.intersect_ray(query)
	var player := get_tree().get_first_node_in_group("player") as Player
	if player and player.health > 0.0:
		var c := player.global_position + Vector3(0, 0.9, 0)
		if Geometry3D.get_closest_point_to_segment(c, prev, next).distance_to(c) < HIT_RADIUS and (hit.is_empty() or prev.distance_to(c) < prev.distance_to(hit["position"])):
			if damage > 0.0:
				player.take_damage(damage, prev)
			_count("bone_hits")
			_shatter(c)
			return
	if not hit.is_empty():
		var collider: Object = hit["collider"]
		global_position = hit["position"]
		# Żebra olbrzyma (i inne przeszkody nad ziemią) dają osłonę.
		if not (collider is Node and (collider as Node).is_in_group("terrain")):
			_count("bones_blocked")
		_shatter(global_position)
		return
	global_position = next
	_mesh.rotation += _spin * delta


func _count(what: String) -> void:
	if owner_boss and is_instance_valid(owner_boss):
		owner_boss.set(what, int(owner_boss.get(what)) + 1)


func _shatter(at: Vector3) -> void:
	done = true
	Effects.burst(get_parent(), at, Color(0.85, 0.8, 0.68), 10)
	Sfx.play(&"throw", at)
	var tween := create_tween()
	tween.tween_interval(1.5)
	tween.tween_property(_mesh, "scale", Vector3.ONE * 0.01, 0.4)
	tween.tween_callback(queue_free)
