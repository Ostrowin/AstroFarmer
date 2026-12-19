class_name CryoPylon
extends ResonanceHarp
## Cryo Pylon (projekt od Hjaltara, etap 3 Szczytów): budowla w bazie stawiana i zabierana jak Rezonansowa Harfa.
## Trzy ramiona z blach Arki trzymają grono Frost Core wokół rdzenia Hjaltara. W najeździe zamraża szkodniki
## (Raid.DEFENDERS: zasięg 7 m, do 3 szkodników, „froze”).


func model_name() -> String:
	return "cryo_pylon"


func item_id() -> StringName:
	return &"cryo_pylon"


func get_status() -> String:
	return "Cryo Pylon · freezes raiders (7 m)"


func get_scan_info() -> Dictionary:
	return {"id": &"cryo_pylon", "name": "Cryo Pylon"}


func take_label() -> String:
	return "pylon"


func _process(delta: float) -> void:
	_t += delta
	_model.rotation.y += delta * 0.15
	_model.position.y = sin(_t * 1.1) * 0.015
