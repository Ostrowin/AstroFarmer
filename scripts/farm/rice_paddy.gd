class_name RicePaddy
extends StaticBody3D
## Rice Paddy (projekt od Bogmaw Eldera): grządka wodna w bazie, stawiana na polu siatki jak Mushroom Log.
## Woda stoi sama (nie trzeba podlewać), ryż rośnie co cykl: siewki, zielone źdźbła, złote kłosy (dojrzały).
## E: zbiór dojrzałego ryżu (YIELD ziaren, poletko zaczyna od siewek), inaczej zabiera poletko do magazynu.

const MODEL := preload("res://art/models/marsh/rice_paddy.glb")
const MachineLook := preload("res://scripts/farm/machine_look.gd")
const RIPE := 2
const YIELD := Vector2i(2, 3)

## Etap ryżu: 0 = siewki, 1 = zielony, 2 = dojrzały.
var stage := 0

var _model: Node3D
var _stages: Array[Node3D] = []


func _ready() -> void:
	add_to_group("rice_paddy")
	collision_layer = 1
	collision_mask = 0
	var box := BoxShape3D.new()
	box.size = Vector3(1.7, 0.3, 1.7)
	var collision := CollisionShape3D.new()
	collision.shape = box
	collision.position.y = 0.12
	add_child(collision)
	refresh_look()


## Stary albo nowy model (FarmLook).
func refresh_look() -> void:
	if _model:
		_model.free()
	_stages.clear()
	_model = MachineLook.build("paddy") if MachineLook.active else MODEL.instantiate() as Node3D
	add_child(_model)
	if not MachineLook.active:
		MarshProps.apply(_model, "rice_paddy")
	for i in 3:
		_stages.append(_model.find_child("Rice%d" % i, true, false) as Node3D)
	_refresh()


func is_ripe() -> bool:
	return stage >= RIPE


func grow() -> void:
	if stage < RIPE:
		stage += 1
		_refresh()


## Zbiera dojrzały ryż; zwraca ile (0, gdy niedojrzały).
func harvest() -> int:
	if not is_ripe():
		return 0
	stage = 0
	_refresh()
	return randi_range(YIELD.x, YIELD.y)


func get_status() -> String:
	return "Rice Paddy · ready" if is_ripe() else "Rice Paddy · %d/%d" % [stage + 1, RIPE + 1]


func _refresh() -> void:
	for i in _stages.size():
		if _stages[i]:
			_stages[i].visible = i == stage
