extends SceneTree
## Zapisuje przyjęte budynki farmy jako gotowe sceny dla gry (art/models/buildings/farm_*.scn),
## a uprawy jako jedną bibliotekę siatek (art/models/plants/farm_crops.scn, wczytuje ją CropLook).
## Uruchom po zmianie kształtu (kartę graficzną zostawia w spokoju):
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/farm_models/build.gd

const MODELS := {"farm_hut": "res://tools/farm_models/hut.gd", "farm_rocket": "res://tools/farm_models/rocket.gd",
	"farm_gate": "res://tools/farm_models/gate.gd", "farm_workshop": "res://tools/farm_models/workshop.gd"}


const Crops := preload("res://tools/farm_models/crops.gd")


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	for file: String in MODELS:
		var node := (load(MODELS[file]) as GDScript).new() as Node3D
		root.add_child(node)
		await process_frame
		var out := Node3D.new()
		out.name = file.to_pascal_case()
		for child in node.get_children():
			node.remove_child(child)
			out.add_child(child)
			_own(child, out)
		var scene := PackedScene.new()
		var error := scene.pack(out)
		if error == OK:
			error = ResourceSaver.save(scene, "res://art/models/buildings/%s.scn" % file, ResourceSaver.FLAG_COMPRESS)
		print("%s.scn: %s" % [file, error_string(error)])
		out.free()
		node.free()
	_build_crops()
	quit()


func _build_crops() -> void:
	var out := Node3D.new()
	out.name = "FarmCrops"
	for id in CropLook.IDS:
		for stage in 3:
			_entry(out, "%s_%d" % [id, stage], Crops.make(id, stage))
		_entry(out, "%s_2g" % id, Crops.make(id, 2, true))
	for extra: Array in [["soil", Crops.soil()], ["motes", Crops.motes(Color.WHITE)]]:
		var holder := Node3D.new()
		holder.add_child(extra[1])
		_entry(out, extra[0], holder)
	var scene := PackedScene.new()
	var error := scene.pack(out)
	if error == OK:
		error = ResourceSaver.save(scene, CropLook.LIBRARY, ResourceSaver.FLAG_COMPRESS)
	print("farm_crops.scn: %d modeli, %s" % [out.get_child_count(), error_string(error)])
	out.free()


func _entry(out: Node3D, key: String, node: Node3D) -> void:
	node.name = key
	out.add_child(node)
	_own(node, out)


func _own(node: Node, owner_node: Node) -> void:
	node.owner = owner_node
	for child in node.get_children():
		_own(child, owner_node)
