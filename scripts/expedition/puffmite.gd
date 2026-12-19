class_name Puffmite
extends StaticBody3D
## Puffmite (Parujące Źródła, nieszkodliwy): puchata miętowa kulka z trojgiem oczu na słupkach, unosi się w parze
## nad basenem (krąży wokół niego), przed graczem odpływa. Można ją zeskanować (wpis w bazie danych).

const MODEL := "puffmite"
const FLEE_RADIUS := 4.0
const SPEED := 0.6

## Środek basenu (na poziomie wody) i promień krążenia.
var home := Vector3.ZERO
var orbit := 3.0

var _t := 0.0
var _angle := 0.0
var _model: Node3D
var _flee := Vector3.ZERO


func _ready() -> void:
	add_to_group("scan_body")
	collision_layer = 4
	collision_mask = 0
	var shape := SphereShape3D.new()
	shape.radius = 0.35
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)
	_model = PeaksProps.instance(MODEL)
	_model.scale = Vector3.ONE * 1.3
	add_child(_model)
	var steam := PeaksProps.steam(0.2, 6, 0.6, Vector2.ZERO, 0.3)
	steam.position = Vector3(0, -0.35, 0)
	add_child(steam)
	_angle = randf() * TAU
	_t = randf() * 10.0


func get_scan_info() -> Dictionary:
	return {"id": &"puffmite", "name": "Puffmite"}


func _process(delta: float) -> void:
	_t += delta
	_angle += delta * SPEED / maxf(orbit, 0.5)
	var target := home + Vector3(cos(_angle) * orbit, 1.2 + sin(_t * 1.3) * 0.25, sin(_angle) * orbit)
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player:
		var away := global_position - player.global_position
		away.y = 0.0
		if away.length() < FLEE_RADIUS:
			_flee = _flee.lerp(away.normalized() * (FLEE_RADIUS - away.length()) * 1.2, minf(delta * 3.0, 1.0))
		else:
			_flee = _flee.lerp(Vector3.ZERO, minf(delta, 1.0))
	global_position = global_position.lerp(target + _flee, minf(delta * 1.5, 1.0))
	_model.rotation.y += delta * 0.4
	_model.rotation.z = sin(_t * 2.1) * 0.12
