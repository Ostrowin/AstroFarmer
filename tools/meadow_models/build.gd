extends SceneTree
## Zapisuje trzy drzewa łąki i łuk do art/models/nature/meadow_trees.scn (wczytuje je MeadowLook)
## części Weepstalkera do art/models/creatures/weepstalker.scn i krater do art/models/nature/meadow_crater.scn.
## Uruchom po zmianie kształtu (karta graficzna nie jest potrzebna):
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/meadow_models/build.gd
## Po "--": trees (zapisuje same drzewa i łuk).

const Trees := preload("res://tools/meadow_models/trees.gd")
const Stalker := preload("res://tools/meadow_models/weepstalker.gd")
const STALKER := "res://art/models/creatures/weepstalker.scn"
const Crater := preload("res://tools/meadow_models/crater.gd")
const CRATER := "res://art/models/nature/meadow_crater.scn"
const OUT := "res://art/models/nature/meadow_trees.scn"


func _initialize() -> void:
	var out := Node3D.new()
	out.name = "MeadowTrees"
	for kind: String in Trees.VARIANTS:
		for variant: int in Trees.VARIANTS[kind]:
			for lod in (1 if kind == "arch" else 3):
				var mi := MeshInstance3D.new()
				mi.name = "%s%d_%d" % [kind, variant, lod]
				mi.mesh = Trees.make(kind, variant, lod)
				out.add_child(mi)
				mi.owner = out
				var arr := mi.mesh.surface_get_arrays(0)
				print("%s: %d trójkątów, %s" % [mi.name, (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3, mi.mesh.get_aabb().size.snappedf(0.1)])
	_save(out, OUT)
	if "trees" in OS.get_cmdline_user_args():
		quit()
		return
	var beast := Node3D.new()
	beast.name = "Weepstalker"
	for label: String in Stalker.PARTS:
		var mi := MeshInstance3D.new()
		mi.name = label
		mi.mesh = Stalker.part(label)
		beast.add_child(mi)
		mi.owner = beast
	_save(beast, STALKER)
	var crater := Node3D.new()
	crater.name = "MeadowCrater"
	for label: String in Crater.PARTS:
		for lod in 2:
			var mi := MeshInstance3D.new()
			mi.name = "%s_%d" % [label, lod]
			mi.mesh = Crater.part(label, lod)
			crater.add_child(mi)
			mi.owner = crater
			print("%s: %d trójkątów" % [mi.name, (mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3])
	_save(crater, CRATER)
	quit()


func _save(out: Node3D, path: String) -> void:
	var scene := PackedScene.new()
	var error := scene.pack(out)
	if error == OK:
		error = ResourceSaver.save(scene, path, ResourceSaver.FLAG_COMPRESS)
	print(path, ": ", error_string(error))
	out.free()
