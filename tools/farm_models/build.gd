extends SceneTree
## Zapisuje przyjęte budynki farmy jako gotowe sceny dla gry (art/models/buildings/farm_*.scn),
## drzewa, skały i florę jako wspólną bibliotekę (art/models/nature/land_flora.scn, wczytuje ją LandFlora),
## a uprawy jako jedną bibliotekę siatek (art/models/plants/farm_crops.scn, wczytuje ją CropLook).
## Uruchom po zmianie kształtu (kartę graficzną zostawia w spokoju):
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/farm_models/build.gd

const MODELS := {"farm_hut": "res://tools/farm_models/hut.gd", "farm_rocket": "res://tools/farm_models/rocket.gd",
	"farm_gate": "res://tools/farm_models/gate.gd", "farm_workshop": "res://tools/farm_models/workshop.gd"}


const Crops := preload("res://tools/farm_models/crops.gd")
const Flora := preload("res://tools/farm_models/flora.gd")
const Horizon := preload("res://tools/farm_models/horizon.gd")
const Machines := preload("res://tools/farm_models/machines.gd")
const MachineLook := preload("res://scripts/farm/machine_look.gd")


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	if "only=machines" in OS.get_cmdline_user_args():
		_build_machines()
		quit()
		return
	if "only=horizon" in OS.get_cmdline_user_args():  # same góry i jezioro, kilka sekund
		_build_horizon()
		_build_lake()
		quit()
		return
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
	_build_flora()
	_build_horizon()
	_build_lake()
	_build_machines()
	quit()


func _build_machines() -> void:
	var out := Node3D.new()
	out.name = "FarmMachines"
	for id in MachineLook.IDS:
		_entry(out, id, Machines.make(id))
	var scene := PackedScene.new()
	var error := scene.pack(out)
	if error == OK:
		error = ResourceSaver.save(scene, MachineLook.LIBRARY, ResourceSaver.FLAG_COMPRESS)
	print("farm_machines.scn: %d modele, %s" % [out.get_child_count(), error_string(error)])
	out.free()


func _build_lake() -> void:
	_save_meshes("FarmLake", {"bank": Horizon.lake_bank(), "water": Horizon.lake_water(), "island": Horizon.plain("island"), "lily0": Horizon.plain("lily", 0),
		"lily1": Horizon.plain("lily", 1), "lily2": Horizon.plain("lily", 2), "spring": Horizon.plain("spring"), "spring_water": Horizon.water(0)}, LakeShape.LIBRARY)


func _build_horizon() -> void:
	var meshes := {}
	for kind: String in FarmHorizon.VARIANTS:
		for variant: int in FarmHorizon.VARIANTS[kind]:
			meshes["%s%d" % [kind, variant]] = Horizon.mountain(kind, variant)
	_save_meshes("FarmHorizon", meshes, FarmHorizon.LIBRARY)


func _build_flora() -> void:
	var meshes := {}
	for kind: String in LandFlora.VARIANTS:
		for variant: int in LandFlora.VARIANTS[kind]:
			for lod in 3:
				meshes["%s%d_%d" % [kind, variant, lod]] = Flora.mesh(kind, variant, lod)
	_save_meshes("LandFlora", meshes, LandFlora.LIBRARY)


func _save_meshes(label: String, meshes: Dictionary, path: String) -> void:
	var out := Node3D.new()
	out.name = label
	for key: String in meshes:
		var mi := MeshInstance3D.new()
		mi.name = key
		mi.mesh = meshes[key]
		out.add_child(mi)
		mi.owner = out
	var scene := PackedScene.new()
	var error := scene.pack(out)
	if error == OK:
		error = ResourceSaver.save(scene, path, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d siatek, %s" % [path.get_file(), out.get_child_count(), error_string(error)])
	out.free()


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
