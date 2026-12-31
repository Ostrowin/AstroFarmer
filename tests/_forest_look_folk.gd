extends "res://tests/_forest_look_stage.gd"
## Leśne Sporekiny i dziadek krzak (scripts/fx/forest_folk.gd) w pozach, jak na arkuszu 11.
##   ./tests/_forest_look_run.ps1 folk -Options look=new
## Po "--": out=FOLDER, only=..., check. Ruch jest tu pokazany jako pozy.

const Folk := preload("res://scripts/fx/forest_folk.gd")
const SHOTS := ["calm", "sing", "fear", "elder", "black", "plants", "village", "night"]
const INK_LAYER := 1 << 18

var _out := "user://forest_look"
var _row: Node3D
var _farmer_meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await prepare(420.0)
	_out = ProjectSettings.globalize_path(args.get("out", _out))
	DirAccess.make_dir_recursive_absolute(_out)
	if args.has("check"):
		for who: String in Folk.FOLK:
			for pose: String in Folk.POSES:
				var m := Folk.folk(who, pose)
				var bad := 0
				for s in m.get_surface_count():
					for n: Vector3 in m.surface_get_arrays(s)[Mesh.ARRAY_NORMAL]:
						bad += 0 if n.is_finite() and absf(n.length() - 1.0) < 0.05 else 1
				print("  %s %s: %d trójkątów, złych normalnych %d, %s, spód %.2f" % [who, pose, m.get_faces().size() / 3, bad, m.get_aabb().size, m.get_aabb().position.y])
		finish()
		return
	if not await open_forest():
		return
	for n in (player.get_node("Visual") as Node3D).find_children("*", "MeshInstance3D", true, false):
		if (n as MeshInstance3D).is_visible_in_tree():
			_farmer_meshes.append(n)
	for id: String in String(args.get("only", ",".join(SHOTS))).split(","):
		await _view_of(id)
	print("Zrzuty: ", _out)
	finish()


func _view_of(id: String) -> void:
	cam.cull_mask = 0xFFFFF
	cam.environment = null
	match id:
		"calm", "sing", "fear":
			await _studio(Folk.FOLK.map(func(who: String) -> Array: return [who, id]), false, 1.32)
		"elder":
			await _studio([["elder", "calm"], ["elder", "sing"], ["elder", "fear"]], false, 1.36)
		"black":
			await _studio([["moss", "calm"], ["twig", "calm"], ["leafy", "calm"], ["sprout", "calm"], ["elder", "calm"], ["enemy", "rotling"], ["enemy", "spore_tick"], ["enemy", "rot_thornback"]], true, 1.35)
		"plants":  # obok krzaków, które można zebrać, i zwykłych roślin lasu
			await _studio([["bush", ""], ["moss", "calm"], ["flora", "leaves"], ["leafy", "fear"], ["flora", "bulbs"], ["elder", "fear"]], false, 1.4)
		_:
			await _village("", "night" if id == "night" else "day")
	hud.visible = false
	await seconds(1.2)
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.save_png(_out.path_join("folk_%s.png" % id))
	if is_instance_valid(_row):
		_row.queue_free()
		_row = null
	for m in _farmer_meshes:
		m.layers = 1
		m.material_override = null
	player.process_mode = Node.PROCESS_MODE_INHERIT


func _studio(list: Array, ink: bool, gap: float) -> void:
	await show_view("ref", "day", 0.2)
	_row = Node3D.new()
	add_child(_row)
	# Kamera stoi od strony słońca, inaczej widać same cienie.
	var sun := (level.get_node("Sun") as DirectionalLight3D).global_basis.z
	_row.transform = Transform3D(Basis(Vector3.UP, atan2(sun.x, sun.z) - 0.6), Vector3(0, 400, 0))
	# Każdy dostaje tyle miejsca, ile zajmuje, żeby postacie były duże w kadrze.
	var room := func(e: Array) -> float:
		return gap * ({"elder": 2.0, "sprout": 0.68, "twig": 0.9, "enemy": 1.15, "flora": 1.25}.get(e[0], 1.0) as float)
	var width := gap * 0.95
	for e: Array in list:
		width += room.call(e)
	var x := -width * 0.5 + gap * 0.95
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.global_position = _row.transform * Vector3(-width * 0.5 + gap * 0.45, 0, 0)
	(player.get_node("Visual") as Node3D).global_rotation.y = _row.rotation.y + 0.35
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color.BLACK
	black.cull_mode = BaseMaterial3D.CULL_DISABLED
	var meshes: Array[MeshInstance3D] = _farmer_meshes.duplicate()
	for i in list.size():
		var at := Vector3(x + (room.call(list[i]) as float) * 0.5, 0, 0)
		x += room.call(list[i])
		var node: Node3D
		if list[i][0] == "enemy":
			node = SpawnDirector.make_creature(list[i][1])
			node.process_mode = Node.PROCESS_MODE_DISABLED
		elif list[i][0] == "old":
			node = (load("res://art/models/forest/sporekin_1.glb") as PackedScene).instantiate()
			ForestProps.apply(node, "sporekin")
		elif list[i][0] == "bush":
			node = WildBush.new()
			node.process_mode = Node.PROCESS_MODE_DISABLED
		elif list[i][0] == "flora":
			node = MeshInstance3D.new()
			(node as MeshInstance3D).mesh = ForestDetails.FLORA.mesh(list[i][1], 0)
		else:
			node = MeshInstance3D.new()
			(node as MeshInstance3D).mesh = Folk.folk(list[i][0], list[i][1])
		_row.add_child(node)
		node.position = at + (Vector3(0, 0.9, 0) if list[i][1] == "rot_thornback" else Vector3.ZERO)
		node.rotation.y = 0.18 if list[i][0] == "elder" else 0.32
		if node is MeshInstance3D:
			meshes.append(node)
		for n in node.find_children("*", "MeshInstance3D", true, false):
			meshes.append(n)
	for m in meshes:
		m.layers = INK_LAYER
		if ink:
			m.material_override = black
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 40)
	floor_mesh.mesh = plane
	floor_mesh.layers = INK_LAYER
	var ground := StandardMaterial3D.new()
	ground.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ground.albedo_color = Color(0.78, 0.78, 0.78) if ink else Color("574590")
	floor_mesh.material_override = ground
	_row.add_child(floor_mesh)
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color(0.9, 0.9, 0.9) if ink else Color("7a66b8")
	cam.environment = plain
	cam.cull_mask = INK_LAYER
	cam.fov = 30.0
	var far := maxf(width * 0.5 / (tan(deg_to_rad(15.0)) * 16.0 / 9.0), 4.6) + 0.3
	cam.look_at_from_position(_row.transform * Vector3(0, 1.5, far), _row.transform * Vector3(0, 0.95, 0))
	cam.current = true


## Prawdziwa wioska: nowi w miejscach dzisiejszych, jeden śpiewa, jeden się chowa.
func _village(who: String, time: String) -> void:
	await show_view("village", time, 1.0)
	_row = Node3D.new()
	add_child(_row)
	for n in get_tree().get_nodes_in_group("sporekin"):
		(n as Node3D).visible = false
	var v: Dictionary = views["village"]
	var dir := Vector3(_v2(v["to"]).x - _v2(v["at"]).x, 0, _v2(v["to"]).y - _v2(v["at"]).y).normalized()
	var side := dir.cross(Vector3.UP)
	# Dalej od chatki, bliżej ogniska: grupa i farmer z bliska.
	var middle := player.global_position + dir * 4.5 + side * 2.2
	var stand := middle - dir * 0.6 - side * 2.3
	player.global_position = terrain.surface_point(stand.x, stand.z) + Vector3(0, 0.05, 0)
	(player.get_node("Visual") as Node3D).global_rotation.y = atan2(-side.x, -side.z) + 2.2
	var eye := middle - dir * 6.2
	cam.fov = 42.0
	cam.look_at_from_position(terrain.surface_point(eye.x, eye.z) + Vector3(0, 1.7, 0), terrain.surface_point(middle.x, middle.z) + Vector3(0, 0.95, 0))
	cam.current = true
	var k := 0
	for spot: Array in [[-0.6, -0.8, "calm", "moss"], [0.5, 0.5, "calm", "elder"], [1.8, -1.5, "walk", "twig"], [-0.7, 1.9, "sing", "leafy"], [-1.0, 0.75, "calm", "sprout"], [2.6, 2.2, "sing", "moss"], [3.4, -0.4, "fear", "leafy"]]:
		var p: Vector3 = middle + dir * float(spot[0]) + side * float(spot[1])
		var mi := MeshInstance3D.new()
		mi.mesh = Folk.folk(spot[3], spot[2])
		_row.add_child(mi)
		mi.global_position = terrain.surface_point(p.x, p.z)
		var to := eye - p
		mi.rotation.y = atan2(to.x, to.z) + [0.3, -0.1, 1.1, -0.35, 0.15, -0.5, 0.2][k]
		k += 1
