class_name LobbedPod
extends Node3D
## Pocisk Spore Lobbera (arena walki): leci łukiem i pęka przy pierwszym zderzeniu.

var weapons: CombatWeapons
var velocity := Vector3.ZERO
var damage := 20.0
var radius := 3.0
var skip: RID
var _life := 4.0


func _ready() -> void:
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.14
	mesh.height = 0.28
	ball.mesh = mesh
	ball.material_override = PlantVisuals.material(Color(0.65, 1.0, 0.35), 1.5)
	add_child(ball)


func _physics_process(delta: float) -> void:
	velocity.y -= 14.0 * delta
	var to := global_position + velocity * delta
	var q := PhysicsRayQueryParameters3D.create(global_position, to, CombatWeapons.RAY_MASK, [skip])
	var got := get_world_3d().direct_space_state.intersect_ray(q)
	_life -= delta
	if got.is_empty() and _life > 0.0:
		global_position = to
		return
	var at: Vector3 = got.get("position", to)
	if is_instance_valid(weapons):
		Sfx.play(&"boom", at)
		weapons.blast(at, radius, damage, Color(0.65, 1.0, 0.35))
	queue_free()
