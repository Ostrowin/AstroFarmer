extends "res://tests/_farm_sketch_hut.gd"
## SZKIC (krok 4d farmy): nowy warsztat obok chatki z gry, dzień i noc. Przyjęty, więc zrzuty biorą model z gry.
##   Godot ... --fixed-fps 60 res://tests/_farm_sketch_workshop.tscn -- look=new out=FOLDER
## Po "--": only=ref,front,back,night,... (kadry), measure (czas karty: stary i nowy warsztat).

var _shop: Node3D
var _old: Array[Node3D] = []


func _run() -> void:
	SHOT_LIST.merge({
		"front": [Vector3(-9.2, 2.0, 6.6), Vector3(-11.5, 1.7, 1.0), Vector2(-9.7, 2.7), 54.0, "day"],
		"back": [Vector3(-14.9, 2.1, 6.2), Vector3(-11.6, 1.75, 1.1), Vector2(-11.0, 3.6), 54.0, "day"],
		"night": [Vector3(-9.2, 2.0, 6.6), Vector3(-11.5, 1.7, 1.0), Vector2(-9.7, 2.7), 54.0, "night"],
		"wide": [Vector3(-7.4, 2.7, 10.4), Vector3(-10.2, 2.3, -0.4), Vector2(-7.6, 5.4), 54.0, "day"],
		"nightwide": [Vector3(-7.4, 2.7, 10.4), Vector3(-10.2, 2.3, -0.4), Vector2(-7.6, 5.4), 54.0, "night"],
	}, true)
	await super()


func _build() -> void:
	super()
	farm.logs()[0].global_position = Vector3(-17.0, 0, -1.0)
	farm.paddies()[0].global_position = Vector3(-3.0, 0, -12.0)
	var place := level.get_node("Valley/Workbench") as Node3D
	for child in place.get_children():
		if child is Node3D and not child is CollisionShape3D and child.name != "FarmModel":
			_old.append(child)
	_shop = place.get_node("FarmModel") as Node3D  # warsztat jest już w grze (FarmLook) i sam się zapala
	_swap(true)


func _swap(new: bool) -> void:
	super(true)  # chatka zawsze nowa
	if _shop:
		_shop.visible = new
		for n in _old:
			n.visible = not new


func _models() -> Array[Node]:
	return [_shop, player]
