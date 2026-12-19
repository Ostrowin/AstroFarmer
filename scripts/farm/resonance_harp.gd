class_name ResonanceHarp
extends StaticBody3D
## Rezonansowa Harfa (projekt od Prism Wardena, etap 2 Szczytów): budowla w bazie stawiana na polu siatki jak Rice Paddy.
## Kamienny cokół w kryształowym nalocie, dwa kryształowe ramiona jak lira, siedem świecących strun. W najeździe gra
## (Raid.DEFENDERS: zasięg 8 m, przegania do 4 szkodników). Struny drżą i pierścienie rozchodzą się co jakiś czas.
## E: zabiera Harfę do magazynu.

const MODEL := "resonance_harp"

var _model: Node3D
var _t := 0.0


func _ready() -> void:
	add_to_group("resonance_harp")
	collision_layer = 1
	collision_mask = 0
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 1.6, 0.8)
	var collision := CollisionShape3D.new()
	collision.shape = box
	collision.position.y = 0.8
	add_child(collision)
	_model = PeaksProps.instance(model_name())
	add_child(_model)
	_t = randf() * 5.0


## Model i przedmiot w magazynie (CryoPylon ma swoje).
func model_name() -> String:
	return MODEL


func item_id() -> StringName:
	return &"resonance_harp"


func take_label() -> String:
	return "harp"


func get_status() -> String:
	return "Resonance Harp · lulls raiders (8 m)"


func get_scan_info() -> Dictionary:
	return {"id": &"resonance_harp", "name": "Resonance Harp"}


func _process(delta: float) -> void:
	_t += delta
	_model.rotation.y = sin(_t * 0.4) * 0.03
	_model.position.y = sin(_t * 1.3) * 0.01
