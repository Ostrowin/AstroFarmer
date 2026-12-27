extends "res://tests/_farm_sketch_hut.gd"
## SZKIC (krok 4c farmy): nowa brama obok chatki i rakiety z gry, dzień i noc. Przyjęta, więc zrzuty biorą model z gry.
##   Godot ... --fixed-fps 60 res://tests/_farm_sketch_gate.tscn -- look=new out=FOLDER
## Po "--": only=ref,front,back,night,... (kadry), measure (czas karty: stara i nowa brama).

var _gate: Node3D
var _old: Array[Node3D] = []


func _run() -> void:
	SHOT_LIST.merge({
		"front": [Vector3(-2.6, 2.2, -4.6), Vector3(0.3, 2.75, -14.0), Vector2(-2.5, -9.4), 54.0, "day"],
		"back": [Vector3(5.6, 2.3, -21.0), Vector3(-0.4, 2.9, -13.6), Vector2(2.6, -17.2), 54.0, "day"],
		"night": [Vector3(-2.6, 2.2, -4.6), Vector3(0.3, 2.75, -14.0), Vector2(-2.5, -9.4), 54.0, "night"],
	}, true)
	await super()


func _build() -> void:
	super()
	var place := level.get_node("Valley/ExpeditionGate") as Node3D
	_old.append_array([place.get_node("Model"), place.get_node("Glow")])
	_gate = place.get_node("FarmModel") as Node3D  # brama jest już w grze (FarmLook) i sama się zapala
	_swap(true)


func _swap(new: bool) -> void:
	super(true)  # chatka zawsze nowa
	if _gate:
		_gate.visible = new
		for n in _old:
			n.visible = not new


func _models() -> Array[Node]:
	return [_gate, player]
