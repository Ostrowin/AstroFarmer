extends "res://tests/_farm_sketch_flora.gd"
## SZKIC: trzy propozycje Sporekina na farmie, przy polu, gdzie mają kiedyś śpiewać roślinom. Farma bez zmian.
##   Godot ... --fixed-fps 60 res://tests/_forest_look_kin_farm.tscn -- look=new out=FOLDER only=kin

const Kin := preload("res://tools/forest_models/sporekins.gd")


func _build() -> void:
	super()
	# Pełne pole: 12 rzędów dojrzałych upraw. Hum stoi między nimi, tak jak kiedyś przy śpiewaniu roślinom.
	SHOT_LIST["kin"] = [Vector3(1.2, 2.3, 5.6), Vector3(4.2, 0.6, -3.5), Vector2(1.4, 1.6), 55.0, "day"]
	SHOT_LIST["kin_night"] = SHOT_LIST["kin"].slice(0, 4) + ["night"]
	for spot: Array in [["hum", 3.1, 1.7, "sing", -0.3], ["hum", 4.7, -1.2, "calm", -0.5], ["hum", 2.2, -4.0, "sing", 0.1], ["peek", 4.6, 1.5, "calm", -0.45], ["pipes", 5.9, 0.9, "calm", -0.6]]:
		var mi := MeshInstance3D.new()
		mi.mesh = Kin.figure(spot[0], spot[3])
		mi.rotation.y = spot[4]
		level.add_child(mi)
		mi.global_position = Vector3(spot[1], 0.0, spot[2])
