class_name ClipMeasure
## Pomiar klipu kroku na modelu (testy i narzędzia w tests/): z jaką prędkością postać musi iść, żeby klip nie
## ślizgał stóp, i w której fazie lewa stopa jest najdalej z przodu (znacznik synchronizacji przejść).
## Rodzic musi być w drzewie sceny (pozy liczy szkielet).

## {speed: m/s, średnia prędkość nasady palców opartej o ziemię względem ciała (kostka przetacza się nad stopą
##  i zawyża wynik), phase: 0..1, lewa stopa najdalej z przodu}.
static func measure(parent: Node, model_path: String, library: AnimationLibrary, clip: StringName, samples := 120) -> Dictionary:
	var model := (load(model_path) as PackedScene).instantiate() as Node3D
	parent.add_child(model)
	var player := AnimationPlayer.new()
	model.add_child(player)
	player.add_animation_library(&"", library)
	player.play(clip)
	var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var toes := [skel.find_bone("LeftToes"), skel.find_bone("RightToes")]
	var left_foot := skel.find_bone("LeftFoot")
	var rest := skel.get_bone_global_rest(toes[0]).origin.y
	var length := player.current_animation_length
	var step := length / float(samples)
	var prev := []
	var dist := 0.0
	var time := 0.0
	var front := -INF
	var phase := 0.0
	for k in samples + 1:
		player.seek(k * step, true)
		var pos := [skel.get_bone_global_pose(toes[0]).origin, skel.get_bone_global_pose(toes[1]).origin]
		var z := skel.get_bone_global_pose(left_foot).origin.z
		if k < samples and z > front:
			front = z
			phase = k / float(samples)
		if k > 0:
			for f in 2:
				if pos[f].y < rest + 0.02 and prev[f].y < rest + 0.02:
					dist += prev[f].z - pos[f].z
					time += step
		prev = pos
	model.free()
	return {"speed": dist / time if time > 0.0 else 0.0, "phase": phase}
