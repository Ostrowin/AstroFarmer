class_name BoneNest
extends StaticBody3D
## Gniazdo Bonepickera na zboczu Kościanego Kurhanu: misa z gałęzi i kości (ok. 3 m), wyściółka z trawy i piór.
## Skradzione z plecaka rzeczy leżą w nim jako świecące kule (`store`); po pokonaniu sępa gniazdo oddaje je
## razem z dodatkowymi znajdźkami (`spill`). Da się na nim stanąć.

const MODEL := preload("res://art/models/marsh/bone_nest.glb")
const ORB_COLOR := Color(1.0, 0.78, 0.3)
const SCALE := 1.15

var stored: Array[Dictionary] = []
var spilled := false

var _orbs: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _t := 0.0

static var _orb_mat: StandardMaterial3D


func _ready() -> void:
	add_to_group("bone_nest")
	collision_layer = 1
	collision_mask = 0
	var model: Node3D
	if LandLook.wants_new(&"marsh"):
		model = MarshProps.instance("m_nest")
	else:
		model = MODEL.instantiate() as Node3D
		MarshProps.apply(model, "bone_nest")
	model.scale = Vector3.ONE * SCALE
	add_child(model)
	var shape := CylinderShape3D.new()
	shape.radius = 1.45 * SCALE
	shape.height = 0.35
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = 0.1
	add_child(col)
	_light = OmniLight3D.new()
	_light.light_color = ORB_COLOR
	_light.light_energy = 0.0
	_light.omni_range = 5.0
	_light.position.y = 0.8
	add_child(_light)


## Świecący materiał skradzionych rzeczy (kula w szponach i w gnieździe).
static func orb_material() -> StandardMaterial3D:
	if _orb_mat == null:
		_orb_mat = StandardMaterial3D.new()
		_orb_mat.albedo_color = ORB_COLOR
		_orb_mat.emission_enabled = true
		_orb_mat.emission = ORB_COLOR
		_orb_mat.emission_energy_multiplier = 3.0
		_orb_mat.roughness = 0.3
	return _orb_mat


## Miejsce, w którym siedzi sęp (środek misy).
func seat() -> Vector3:
	return global_transform * Vector3(0, 0.22, 0)


func store(entry: Dictionary) -> void:
	stored.append(entry)
	var orb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.14
	sphere.height = 0.28
	orb.mesh = sphere
	orb.material_override = orb_material()
	var a := randf() * TAU
	orb.position = Vector3(cos(a), 0, sin(a)) * randf_range(0.1, 0.55) + Vector3(0, 0.32, 0)
	add_child(orb)
	_orbs.append(orb)
	_light.light_energy = 1.2


## Gniazdo oddaje skradzione rzeczy i `extra` (opisy znajdziek). Zwraca, ile znajdziek wypadło.
func spill(extra: Array = []) -> int:
	var parent := get_parent()
	var entries: Array = stored.duplicate()
	entries.append_array(extra)
	stored.clear()
	for orb in _orbs:
		orb.queue_free()
	_orbs.clear()
	_light.light_energy = 0.0
	spilled = true
	if parent == null:
		return 0
	for i in entries.size():
		var a := TAU * i / maxf(1.0, entries.size()) + 0.3
		var pickup := Pickup.new()
		pickup.setup(entries[i])
		parent.add_child(pickup)
		pickup.global_position = global_transform * (Vector3(cos(a), 0, sin(a)) * (0.55 + 0.25 * (i % 2)) + Vector3(0, 0.25, 0))
	if not entries.is_empty():
		Effects.burst(parent, global_position + Vector3(0, 0.6, 0), ORB_COLOR, 20)
	return entries.size()


func _process(delta: float) -> void:
	if _orbs.is_empty():
		return
	_t += delta
	_light.light_energy = 1.0 + 0.3 * sin(_t * 2.2)
	for i in _orbs.size():
		_orbs[i].position.y = 0.32 + 0.04 * sin(_t * 1.7 + i)
