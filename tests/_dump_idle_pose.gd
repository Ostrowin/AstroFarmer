extends SceneTree
## Poza z klipu UAL na szkielecie farmera jako obroty kości względem pozy spoczynkowej (osie kości jak w Blenderze),
## dla klipów liczonych w Blenderze (start i stop biegu zaczynają się i kończą w Idle).
## Wynik: tools/blender/chars/idle_pose.json. Uruchom:
##   Godot_console --headless --path . --script res://tests/_dump_idle_pose.gd

const UAL := "res://art/third_party/quaternius_ual1/UAL1_Standard.glb"
const FARMER := "res://art/models/chars/farmer/farmer_b.glb"
const OUT := "res://tools/blender/chars/idle_pose.json"


func _init() -> void:
	process_frame.connect(_go, CONNECT_ONE_SHOT)


func _go() -> void:
	var scene := (load(UAL) as PackedScene).instantiate()
	var lib := (scene.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation_library(&"")
	var model := (load(FARMER) as PackedScene).instantiate() as Node3D
	root.add_child(model)
	var player := AnimationPlayer.new()
	model.add_child(player)
	player.add_animation_library(&"", lib)
	var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	player.play(&"Idle")
	player.seek(0.0, true)
	var bones := {}
	for i in skel.get_bone_count():
		var rest := skel.get_bone_rest(i)
		var q := rest.basis.get_rotation_quaternion().inverse() * skel.get_bone_pose_rotation(i)
		bones[skel.get_bone_name(i)] = [q.w, q.x, q.y, q.z]
	var hips := skel.find_bone("Hips")
	var d := skel.get_bone_rest(hips).basis.inverse() * (skel.get_bone_pose_position(hips) - skel.get_bone_rest(hips).origin)
	var file := FileAccess.open(OUT, FileAccess.WRITE)
	file.store_string(JSON.stringify({"clip": "Idle", "time": 0.0, "hips": [d.x, d.y, d.z], "bones": bones}, "\t"))
	file.close()
	print("POZA zapisana: %d kości, biodra %s" % [bones.size(), d])
	model.free()
	scene.free()
	quit()
