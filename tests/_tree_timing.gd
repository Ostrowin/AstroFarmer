extends SceneTree
## Pomiar generatorów ProcGen: czas (wszystkie LOD) i liczba trójkątów na poziom, dla każdego rodzaju.
## Do tego sprawdzenie, że to samo ziarno daje ten sam obiekt i że Seeds.derive jest stałe.
## "D:/Programy/Godot/Godot_v4.7.2-stable_win64_console.exe" --headless --path . --script res://tests/_tree_timing.gd


func _init() -> void:
	for kind: StringName in ProcGen.kinds():
		var t0 := Time.get_ticks_msec()
		var m: GenMeshes
		for s in 3:
			m = ProcGen.generate(kind, 1000 + s)
		var ms := (Time.get_ticks_msec() - t0) / 3.0
		var tris := {"": 0, "_mid": 0, "_far": 0}
		for k: String in m.meshes:
			var suffix := "_mid" if k.ends_with("_mid") else ("_far" if k.ends_with("_far") else "")
			tris[suffix] += ((m.meshes[k] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		var again := ProcGen.generate(kind, 1002)
		var same := _vcount(again) == _vcount(m) and _first_vertex(again) == _first_vertex(m)
		print("%-16s %6.0f ms  tris full %6d  mid %6d  far %5d  %s" % [kind, ms, tris[""], tris["_mid"], tris["_far"], "ok" if same else "RÓŻNE!"])
	# góry: cała pula wariantów w pamięci podręcznej, potem pasmo (MountainRange) wczytane z dysku jak przy starcie poziomu
	var t_pool := Time.get_ticks_msec()
	for kind: StringName in MountainGen.KINDS:
		for v in 8:
			ProcGen.cached_meshes(kind, Seeds.derive(1, String(kind), v))
	print("pula gór (4 x 8): %d ms (generuje tylko brakujące)" % (Time.get_ticks_msec() - t_pool))
	ProcGen._loaded.clear()
	var t_range := Time.get_ticks_usec()
	var mr := MountainRange.new()
	mr.near_radius = 290.0
	mr.far_radius = 390.0
	root.add_child(mr)
	if mr.placed.is_empty():
		mr.build()  # w _init skryptu _ready jeszcze nie działa
	var range_ms := (Time.get_ticks_usec() - t_range) / 1000.0
	var solid := 0
	var soft := 0
	for mi: MeshInstance3D in mr.find_children("*", "MeshInstance3D", true, false):
		var n := ((mi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		if mi.name == "Mist" or mi.name == "Cloud":
			soft += n
		else:
			solid += n
	print("MountainRange: %d gór, %.0f ms z dysku, trójkąty %d (+ mgła i chmury %d)" % [mr.placed.size(), range_ms, solid, soft])
	mr.free()
	var a := Seeds.derive(12345, "trees", 3)
	print("Seeds.derive(12345, trees, 3) = %d (powtórka %s), sąsiedzi: %d %d" % [a, "ok" if a == Seeds.derive(12345, "trees", 3) else "RÓŻNE!", Seeds.derive(12345, "trees", 4), Seeds.derive(12346, "trees", 3)])
	quit()


func _vcount(m: GenMeshes) -> int:
	var n := 0
	for k: String in m.meshes:
		n += ((m.meshes[k] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	return n


func _first_vertex(m: GenMeshes) -> Vector3:
	var k: String = m.meshes.keys()[0]
	return ((m.meshes[k] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array)[0]
