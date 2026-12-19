extends StaticBody3D
## Kadłub Arki jako cel skanera (wpis Frozen Ark w bazie danych).


func get_scan_info() -> Dictionary:
	return {"id": &"frozen_ark", "name": "Frozen Ark"}
