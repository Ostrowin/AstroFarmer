class_name HeatSource
extends StaticBody3D
## Źródło ciepła na Mroźnych Szczytach (wychłodzenie, Warmth): w promieniu `radius` grzeje o `heat` na sekundę.
## Heater Bloomy przy szlaku dostają takie ciało (można je zeskanować), ciepłe szczeliny w kotle to EmberVent.

var scan_id: StringName = &"heater_bloom"
var scan_name := "Heater Bloom"
var radius := 4.0
var heat := 6.0
## Wysokość kuli do celowania (skanowania) nad punktem źródła.
var aim_height := 0.7


func _ready() -> void:
	add_to_group("heat_source")
	collision_layer = 4
	collision_mask = 0
	var shape := SphereShape3D.new()
	shape.radius = 0.5
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = aim_height
	add_child(collision)


## Czy punkt jest w zasięgu ciepła (odległość w poziomie, do 4 m w pionie).
func warms(p: Vector3) -> bool:
	var o := global_position
	return Vector2(p.x - o.x, p.z - o.z).length() < radius and absf(p.y - o.y) < 4.0


func get_scan_info() -> Dictionary:
	return {"id": scan_id, "name": scan_name}
