extends "res://tests/_farm_sketch_hut.gd"
## Kadry i pomiar jeziora oraz źródła przy domu (krok 8, już w grze: FarmLake). "map" to prosta mapa całej farmy z góry z podpisami.
##   Godot ... --fixed-fps 60 res://tests/_farm_sketch_lake.tscn -- look=new out=FOLDER
## Po "--": only=wide,shore,home,spring,yard,north,... (z końcówką night albo dusk inne pory), map zawsze jako ostatni,
## measure (czas karty: pole, dom i brzeg).

func _build() -> void:
	super()
	GameState.structures = []
	var tools := player.find_children("*", "PlayerInteraction", true, false)[0]
	(tools.get("_grid") as Node3D).visible = false
	(tools.get("_ghost") as Node3D).visible = false
	SHOT_LIST["home"] = [Vector3(3.6, 4.2, 9.0), Vector3(0.0, 4.4, 60.0), Vector2(3.2, 15.5), 60.0, "day"]
	SHOT_LIST["shore"] = [Vector3(11.0, 3.6, 49.0), Vector3(-6.0, 5.4, 110.0), Vector2(8.4, 56.0), 62.0, "day"]
	SHOT_LIST["shoredusk"] = SHOT_LIST["shore"].slice(0, 4) + ["dusk"]
	SHOT_LIST["shorenight"] = SHOT_LIST["shore"].slice(0, 4) + ["night"]
	SHOT_LIST["wide"] = [Vector3(-75.0, 4.4, 67.0), Vector3(16.0, 6.0, 122.0), Vector2(-68.6, 71.8), 62.0, "day"]
	SHOT_LIST["widenight"] = SHOT_LIST["wide"].slice(0, 4) + ["night"]
	SHOT_LIST["high"] = [Vector3(0.0, 62.0, -28.0), Vector3(0.0, 0.0, 86.0), Vector2(0.0, 5.0), 62.0, "day"]
	SHOT_LIST["north"] = [Vector3(30.0, 4.2, 189.0), Vector3(4.0, 7.0, 60.0), Vector2(26.4, 179.5), 60.0, "day"]
	SHOT_LIST["spring"] = [Vector3(5.2, 2.0, 8.6), Vector3(8.1, 0.95, 4.8), Vector2(6.2, 5.6), 46.0, "day"]
	SHOT_LIST["springnight"] = SHOT_LIST["spring"].slice(0, 4) + ["night"]
	SHOT_LIST["yard"] = [Vector3(1.5, 2.9, 12.5), Vector3(8.5, 0.8, -4.0), Vector2(3.0, 7.6), 56.0, "day"]
	SHOT_LIST["map"] = [Vector3(0.0, 372.0, 0.1), Vector3(0.0, 0.0, 0.0), Vector2(0.0, 5.0), 58.0, "day"]


## Widok mapy: z tak wysoka wszystko byłoby za mgłą i poza zasięgiem widoczności, więc na ten jeden kadr oba znikają.
func _map(on: bool) -> void:
	env.fog_enabled = not on
	if not on:
		return
	for mi: GeometryInstance3D in level.find_children("*", "GeometryInstance3D", true, false):
		if mi.name == "Lod2":
			mi.visibility_range_begin = 0.0
			mi.visibility_range_end = 0.0
	for g: Array in FarmFlora.GLADES:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = float(g[1]) - 2.2
		torus.outer_radius = float(g[1])
		ring.mesh = torus
		var ink := StandardMaterial3D.new()
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.albedo_color = Color("ffe23c")
		ring.material_override = ink
		ring.position = Vector3(g[0].x, 1.0, g[0].y)
		level.add_child(ring)
	var signs := {"DOM": Vector2(-16, 8), "BRAMA": Vector2(0, -22), "JEZIORO": LakeShape.CENTER + Vector2(22, 0), "ŹRÓDŁO": FarmLake.SPRING + Vector2(20, 3)}
	for i in FarmFlora.GLADES.size():
		signs["POLANA %d" % (i + 1)] = FarmFlora.GLADES[i][0]
	for text: String in signs:
		var label := Label3D.new()
		label.text = text
		label.font_size = 96
		label.outline_size = 30
		label.pixel_size = 0.1
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.position = Vector3(signs[text].x, 30.0, signs[text].y)
		level.add_child(label)


func _view(id: String) -> void:
	if id == "map":
		_map(true)
	await super(id)


func _measure() -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for view: Array in [["play", "day"], ["play", "night"], ["home", "day"], ["home", "night"], ["wide", "day"], ["wide", "night"]]:
		if view[0] == "wide":
			await _view("wide" if view[1] == "day" else "widenight")
		else:
			await show_view(view[0], view[1])
		var times: Array[float] = []
		for i in 120:
			await get_tree().process_frame
			times.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		times.sort()
		print("%s %s: %.2f ms" % [view[0], view[1], times[60]])
