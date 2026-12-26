class_name MudIsland
extends StaticBody3D
## Kępa-wysepka w grzęzawisku areny (faza 2 Bogmaw Eldera): torfowy pagórek z turzycą wystający z błota.
## Bezpieczna (Bogmaw tam nie wyskoczy), ale po LIFE s stania tonie; po chwili wynurza się gdzie indziej.

const LIFE := 6.0
const RESPAWN := 6.0
const RADIUS := 1.3
const HEIGHT := 0.45

var boss: BogmawElder
var stood := 0.0
var sinking := false

var _respawn := 0.0
var _model: Node3D
var _shape: CollisionShape3D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var cyl := CylinderShape3D.new()
	cyl.radius = RADIUS
	cyl.height = 1.0
	_shape = CollisionShape3D.new()
	_shape.shape = cyl
	_shape.position.y = HEIGHT - 0.5
	add_child(_shape)
	_model = Node3D.new()
	add_child(_model)
	var mound := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = RADIUS * 0.9
	disc.bottom_radius = RADIUS * 1.25
	disc.height = 1.0
	disc.radial_segments = 20
	mound.mesh = disc
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.17, 0.13, 0.07)
	mat.roughness = 0.6
	mound.material_override = mat
	mound.position.y = HEIGHT - 0.5
	_model.add_child(mound)
	for i in 3:
		var tuft := MarshProps.instance("m_grass" if LandLook.wants_new(&"marsh") else ("tussock_a" if i % 2 == 0 else "tussock_b"))
		var a := TAU * i / 3.0 + randf() * 0.5
		tuft.position = Vector3(cos(a), 0, sin(a)) * RADIUS * 0.45 + Vector3(0, HEIGHT, 0)
		tuft.scale = Vector3.ONE * randf_range(0.9, 1.3)
		tuft.rotation.y = randf() * TAU
		_model.add_child(tuft)


## Czy punkt (stopy gracza) stoi na tej kępie.
func supports(p: Vector3) -> bool:
	if sinking or not visible:
		return false
	var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	return d < RADIUS + 0.2 and p.y > global_position.y + HEIGHT - 0.4


func relocate() -> void:
	if boss and is_instance_valid(boss):
		global_position = boss.island_spot()
	sinking = false
	stood = 0.0
	visible = true
	_shape.disabled = false
	_model.position.y = -1.2
	create_tween().tween_property(_model, "position:y", 0.0, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Effects.burst(get_parent(), global_position + Vector3(0, 0.4, 0), Color(0.2, 0.16, 0.08), 12)


func sink() -> void:
	if sinking:
		return
	sinking = true
	_respawn = RESPAWN
	_shape.disabled = true
	var tween := create_tween()
	tween.tween_property(_model, "position:y", -1.3, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: visible = false)
	Effects.burst(get_parent(), global_position + Vector3(0, 0.3, 0), Color(0.2, 0.16, 0.08), 16)


func _physics_process(delta: float) -> void:
	if sinking:
		if boss == null or not is_instance_valid(boss) or boss.dead:
			return
		_respawn -= delta
		if _respawn <= 0.0:
			relocate()
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player and supports(player.global_position):
		stood += delta
		# Tonąca kępa drży i zapada się coraz bardziej.
		_model.position.y = -0.25 * (stood / LIFE) + sin(stood * 30.0) * 0.015 * (stood / LIFE)
		if stood >= LIFE:
			sink()
