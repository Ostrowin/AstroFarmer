class_name PepperBush
extends StaticBody3D
## Dziki krzak Thermal Peppera w Parujących Źródłach (etap 1 Mroźnych Szczytów): E zrywa strąki do plecaka
## (zjedzony strąk grzeje, rzucony wybucha żarem). Po zerwaniu zostają gołe łodygi. Interakcja rozpoznaje go
## po grupie "pepper_bush" (bez odwołania do klasy, jak inne obiekty biomów).

const MODEL := "thermal_pepper_bush"
const PODS := Vector2i(1, 2)

## Ile strąków jeszcze wisi (0 = zerwany).
var pods := 2
var _model: Node3D


func _ready() -> void:
	add_to_group("pepper_bush")
	collision_layer = 4
	collision_mask = 0
	var shape := SphereShape3D.new()
	shape.radius = 0.6
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.45
	add_child(collision)
	_model = PeaksProps.instance(MODEL)
	add_child(_model)
	_show_pods()


## Zrywa wszystkie strąki. Zwraca ile.
func pick() -> int:
	var got := pods
	if got <= 0:
		return 0
	pods = 0
	Effects.burst(get_parent(), global_position + Vector3(0, 0.6, 0), Color(1.0, 0.45, 0.15))
	_show_pods()
	return got


func get_scan_info() -> Dictionary:
	return {"id": &"thermal_pepper", "name": "Thermal Pepper"}


func _show_pods() -> void:
	var node := _model.find_child("Pods", true, false) as Node3D
	if node:
		node.visible = pods > 0
