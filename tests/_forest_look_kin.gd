extends "res://tests/_forest_look_stage.gd"
## SZKIC (arkusz 9 lasu): trzy propozycje Sporekina z tools/forest_models/sporekins.gd. Gra bez zmian.
##   ./tests/_forest_look_run.ps1 kin -Options look=new
## Po "--": out=FOLDER, only=..., check. Ruch jest tu pokazany jako cztery pozy.

const Kin := preload("res://tools/forest_models/sporekins.gd")
const SHOTS := ["hum", "peek", "pipes", "black", "old", "village_hum", "village_peek", "village_pipes", "night_hum", "night_peek", "night_pipes"]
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
		for who: String in Kin.WHO:
			for pose: String in Kin.POSES:
				var m := Kin.figure(who, pose)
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
	if id in Kin.WHO:
		await _studio(Kin.POSES.keys().map(func(pose: String) -> Array: return [id, pose]), false)
	elif id == "black":
		await _studio([["hum", "calm"], ["peek", "calm"], ["pipes", "calm"], ["hum", "sing"], ["peek", "sing"], ["pipes", "sing"], ["enemy", "rotling"], ["enemy", "spore_tick"], ["enemy", "rot_thornback"]], true)
	elif id == "old":
		await _studio([["old", "0"], ["hum", "calm"], ["peek", "calm"], ["pipes", "calm"]], false)
	else:
		await _village(id.get_slice("_", 1), "night" if id.begins_with("night") else "day")
	hud.visible = false
	await seconds(1.2)
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.save_png(_out.path_join("kin_%s.png" % id))
	if is_instance_valid(_row):
		_row.queue_free()
		_row = null
	for m in _farmer_meshes:
		m.layers = 1
		m.material_override = null
	player.process_mode = Node.PROCESS_MODE_INHERIT


func _studio(list: Array, ink: bool) -> void:
	await show_view("ref", "day", 0.2)
	_row = Node3D.new()
	add_child(_row)
	# Kamera stoi od strony słońca, inaczej widać same cienie.
	var sun := (level.get_node("Sun") as DirectionalLight3D).global_basis.z
	_row.transform = Transform3D(Basis(Vector3.UP, atan2(sun.x, sun.z) - 0.6), Vector3(0, 400, 0))
	var gap := 1.4
	var width := (list.size() + 1) * gap
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.global_position = _row.transform * Vector3(-width * 0.5 + gap * 0.5, 0, 0)
	(player.get_node("Visual") as Node3D).global_rotation.y = _row.rotation.y + 0.35
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color.BLACK
	black.cull_mode = BaseMaterial3D.CULL_DISABLED
	var meshes: Array[MeshInstance3D] = _farmer_meshes.duplicate()
	for i in list.size():
		var at := Vector3(-width * 0.5 + gap * (i + 1.5), 0, 0)
		var node: Node3D
		if list[i][0] == "enemy":
			node = SpawnDirector.make_creature(list[i][1])
			node.process_mode = Node.PROCESS_MODE_DISABLED
		elif list[i][0] == "old":
			node = (load("res://art/models/forest/sporekin_1.glb") as PackedScene).instantiate()
			ForestProps.apply(node, "sporekin")
		else:
			node = MeshInstance3D.new()
			(node as MeshInstance3D).mesh = Kin.figure(list[i][0], list[i][1])
		_row.add_child(node)
		node.position = at + (Vector3(0, 0.9, 0) if list[i][1] == "rot_thornback" else Vector3.ZERO)
		node.rotation.y = 0.32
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
	var far := maxf(width * 0.5 / (tan(deg_to_rad(15.0)) * 16.0 / 9.0), 6.0) + 0.5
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
	for spot: Array in [[-0.5, -0.7, "calm"], [0.4, 0.5, "sing"], [1.6, -1.6, "walk"], [-0.3, 1.9, "fear"], [2.6, 1.6, "sing"], [3.6, -0.3, "calm"]]:
		var p: Vector3 = middle + dir * float(spot[0]) + side * float(spot[1])
		var mi := MeshInstance3D.new()
		mi.mesh = Kin.figure(who, spot[2])
		_row.add_child(mi)
		mi.global_position = terrain.surface_point(p.x, p.z)
		var to := eye - p
		mi.rotation.y = atan2(to.x, to.z) + [0.3, -0.35, 1.2, 0.1, -0.5, -0.6, 0.2][k]
		k += 1
