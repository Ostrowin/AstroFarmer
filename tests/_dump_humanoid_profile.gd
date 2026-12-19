extends SceneTree
## Zrzut profilu humanoida Godota (SkeletonProfileHumanoid) dla budowniczego szkieletu w Blenderze
## (tools/blender/chars/skeleton.py, kontrakt: docs/Postacie_kontrakt.md). Jedno źródło nazw i osi kości:
## Blender bierze z pliku nazwy, rodziców, pozy referencyjne (osie) i kości-końce, a nie z własnej kopii.
## Wynik: tools/blender/chars/humanoid_profile.json; w konsoli, w którą stronę zgina stawy obrót wokół +X.
## Uruchom (po zmianie wersji Godota):
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/_dump_humanoid_profile.gd

const OUT := "res://tools/blender/chars/humanoid_profile.json"


func _init() -> void:
	var profile := SkeletonProfileHumanoid.new()
	var skel := Skeleton3D.new()
	var bones := []
	for i in profile.bone_size:
		var bone_name := profile.get_bone_name(i)
		skel.add_bone(bone_name)
	for i in profile.bone_size:
		var parent := profile.get_bone_parent(i)
		skel.set_bone_parent(i, skel.find_bone(parent) if parent != &"" else -1)
		skel.set_bone_rest(i, profile.get_reference_pose(i))
	skel.reset_bone_poses()
	for i in profile.bone_size:
		var g := skel.get_bone_global_rest(i)
		bones.append({
			"name": String(profile.get_bone_name(i)),
			"parent": String(profile.get_bone_parent(i)),
			"tail": String(profile.get_bone_tail(i)),
			"tail_direction": profile.get_tail_direction(i),
			"group": String(profile.get_group(i)),
			"required": profile.is_required(i),
			# Globalnie w Godocie (Y w górę, przód +Z): kolumny osi X, Y, Z i początek.
			"x": _v(g.basis.x), "y": _v(g.basis.y), "z": _v(g.basis.z), "origin": _v(g.origin),
		})
	var data := {"godot": Engine.get_version_info()["string"], "profile": "SkeletonProfileHumanoid", "bones": bones}
	var file := FileAccess.open(ProjectSettings.globalize_path(OUT), FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "  "))
	file.close()
	print("zapis %s: %d kości" % [OUT, bones.size()])

	# Kierunek zginania: obrót o +kąt wokół osi X kości przesuwa jej koniec wzdłuż jej osi Z
	# (Rx * Y = (0, cos, sin)). Dla zasady "+X zgina jak skurcz mięśnia" sprawdź: kolano do tyłu, łokieć do przodu.
	for bone_name in ["LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "LeftShoulder", "LeftUpperArm", "LeftLowerArm",
			"RightLowerArm", "Spine", "Neck", "LeftIndexProximal"]:
		var z := skel.get_bone_global_rest(skel.find_bone(bone_name)).basis.z
		print("%s: obrót +X przesuwa koniec w stronę %s" % [bone_name, z.snappedf(0.001)])
	skel.free()
	quit()


func _v(v: Vector3) -> Array:
	return [snappedf(v.x, 0.00001), snappedf(v.y, 0.00001), snappedf(v.z, 0.00001)]
