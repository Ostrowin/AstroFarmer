class_name ScanBody
extends StaticBody3D
## Nieruchome ciało, które można zeskanować (Q): np. zamarznięty robot na Mroźnych Szczytach. Interakcja pokazuje jego
## nazwę (grupa "scan_body").

var scan_id: StringName
var scan_name := ""


func _ready() -> void:
	add_to_group("scan_body")


func get_scan_info() -> Dictionary:
	return {"id": scan_id, "name": scan_name}
