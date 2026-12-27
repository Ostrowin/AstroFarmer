extends "res://tests/_forest_look_stage.gd"
## SZKIC (krok 4 lasu): nowe detale z tools/forest_models/flora.gd na prawdziwym lesie z look=new. Gra bez zmian.
##   ./tests/_forest_look_run.ps1 flora -Options look=new
## Po "--": out=FOLDER, only=..., measure, tag=nazwa. "_old" w nazwie ujęcia = dzisiejsze detale.

const Flora := preload("res://tools/forest_models/flora.gd")
const SHOTS := ["sheet_walls", "sheet_ground", "black", "canyon", "canyon_old", "stem", "stairs", "ref", "ref_old", "ref_night", "ground", "ground_old", "curl", "trunk", "boulder", "bulbs"]
const INK_LAYER := 1 << 18

var _out := "user://forest_look"
var _new: Node3D
var _row: Node3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await prepare(420.0)
	_out = ProjectSettings.globalize_path(args.get("out", _out))
	DirAccess.make_dir_recursive_absolute(_out)
	if not await open_forest():
		return
	var giants := (level.get_node("Level/Mushrooms") as ForestMushrooms).giants
	if not giants[0].has("variant"):
		fail("Uruchom z look=new")
		return
	var from := Time.get_ticks_msec()
	var at := Flora.places(terrain, giants, level.get_node("Level/Shelves") as ForestShelves)
	_new = Flora.build(at)
	level.add_child(_new)
	var line := ""
	for kind: String in at:
		line += "%s %d, " % [kind, at[kind].size()]
	print("detale: %sgrup %d, budowa %d ms" % [line, _new.get_child_count(), Time.get_ticks_msec() - from])
	if args.has("check"):
		_check()
		await show_view("ref", "day", 0.3)
		for spot: Vector2 in [Vector2(0.87, 0.43), Vector2(0.95, 0.4), Vector2(0.8, 0.5)]:
			var px := spot * Vector2(get_viewport().get_visible_rect().size)
			var from_eye := cam.project_ray_origin(px)
			var ray := PhysicsRayQueryParameters3D.create(from_eye, from_eye + cam.project_ray_normal(px) * 200.0)
			var hit := level.get_world_3d().direct_space_state.intersect_ray(ray)
			print("  w kadrze ", spot, ": ", hit["collider"].get_path() if hit else "nic", " ", hit.get("position", ""))
			for g: Node in level.find_children("*", "MeshInstance3D", true, false):
				var mesh := (g as MeshInstance3D).mesh
				if mesh == null or not (g as MeshInstance3D).is_visible_in_tree():
					continue
				var inv := (g as MeshInstance3D).global_transform.affine_inverse()
				var tri := mesh.generate_triangle_mesh() if mesh.get_aabb().intersects_segment(inv * from_eye, inv * (from_eye + cam.project_ray_normal(px) * 150.0)) else null
				var got: Dictionary = tri.intersect_ray(inv * from_eye, inv.basis * cam.project_ray_normal(px)) if tri else {}
				if got:
					print("    siatka ", g.get_path(), " ", (g as MeshInstance3D).global_transform * (got["position"] as Vector3), " kamera ", from_eye)
		finish()
		return
	for id: String in String(args.get("only", ",".join(SHOTS))).split(","):
		if id == "none":
			break
		await _view_of(id)
	if args.has("measure"):
		await _measure()
	print("Zrzuty: ", _out)
	finish()


func _check() -> void:
	for kind: String in Flora.KINDS:
		for v in Flora.VARIANTS:
			var m := Flora.mesh(kind, v)
			var tris := m.get_faces().size() / 3
			var bad := 0
			for s in m.get_surface_count():
				var a: Array = m.surface_get_arrays(s)
				for n: Vector3 in a[Mesh.ARRAY_NORMAL]:
					bad += 0 if n.is_finite() and absf(n.length() - 1.0) < 0.05 else 1
			# Bryły patrzą na zewnątrz: objętość z trójkątów (kolejność zgodna z zegarem) jest ujemna.
			var volume := 0.0
			var paint: Array = m.surface_get_arrays(0)
			var ix: PackedInt32Array = paint[Mesh.ARRAY_INDEX]
			var pts: PackedVector3Array = paint[Mesh.ARRAY_VERTEX]
			for i in range(0, ix.size(), 3):
				volume += pts[ix[i]].dot(pts[ix[i + 1]].cross(pts[ix[i + 2]])) / 6.0
			if volume > 0.0:
				print("  %s %d WYWINIĘTE" % [kind, v])
			var box := m.get_aabb()
			print("  %s %d: %d trójkątów, złych normalnych %d, %.1f x %.1f x %.1f m" % [kind, v, tris, bad, box.size.x, box.size.y, box.size.z])


func _use(new: bool) -> void:
	_new.visible = new
	(level.get_node("Level/Details") as Node3D).visible = not new
	(level.get_node("Level/Mushrooms/Glowcaps") as Node3D).visible = not new
	for n in level.get_node("Level/Shelves").get_children():
		if n is MultiMeshInstance3D:
			n.visible = not new


func _view_of(id: String) -> void:
	_use(not id.ends_with("_old"))
	var night := id.ends_with("_night")
	cam.cull_mask = 0xFFFFF
	cam.environment = null
	match id.trim_suffix("_old").trim_suffix("_night"):
		"sheet_walls":
			await _line_up(["shelf", "stair", "stump"], false)
		"sheet_ground":
			await _line_up(["midcap", "curl", "leaves", "bulbs", "boulder", "trunk", "grass", "glowcap"], false)
		"black":
			await _line_up(["shelf", "stump", "midcap", "curl", "leaves", "bulbs", "boulder", "trunk"], true)
		"stem":
			await _stem()
		"stairs":
			await _stairs()
		"ground":
			await _spot()
		"curl", "trunk", "boulder", "bulbs":
			await _close(id)
		var other:
			await show_view(other, "night" if night else "day", 3.0)
	hud.visible = false
	await seconds(1.5)
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.save_png(_out.path_join("flora_%s%s.png" % [id, ("_" + args["tag"]) if args.has("tag") else ""]))
	image.convert(Image.FORMAT_L8)
	image.save_png(_out.path_join("flora_%s_grey.png" % id))
	print("zrzut ", id)
	if is_instance_valid(_row):
		_row.queue_free()
		_row = null


## Wszystkie odmiany w rzędach nad mapą. Farmer to słupek 1,8 m po lewej.
func _line_up(kinds: Array, ink: bool) -> void:
	await show_view("ref", "day", 0.3)
	_row = Node3D.new()
	level.add_child(_row)
	_row.global_position = Vector3(0, 300, 0)
	var gap := {"trunk": 6.2, "stump": 3.6, "shelf": 3.2, "stair": 2.7, "boulder": 3.6, "midcap": 3.2, "leaves": 2.8}
	var line_y := 0.0
	var wide := 0.0
	var line: Array = []
	var lines: Array = []
	for i in kinds.size():
		line.append(kinds[i])
		if line.size() == ceili(kinds.size() / 3.0) or i == kinds.size() - 1:
			lines.append(line)
			line = []
	for row: Array in lines:
		var x := 0.0
		for kind: String in row:
			var shown := 2 if kind == "trunk" else 3
			for v in shown:
				var mi := MeshInstance3D.new()
				mi.mesh = Flora.mesh(kind, v)
				mi.layers = INK_LAYER
				var step: float = gap.get(kind, 2.2)
				mi.position = Vector3(x + step * 0.5, line_y + (1.8 if kind in Flora.WALL else 0.0), 0)
				mi.scale = Vector3.ONE * (0.75 if kind == "trunk" else 1.0)
				if ink:
					var m := StandardMaterial3D.new()
					m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					m.albedo_color = Color.BLACK
					mi.material_override = m
				_row.add_child(mi)
				x += step
			x += 0.8
		wide = maxf(wide, x)
		line_y -= 5.6 if row.has("stump") else 3.7
	var man := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.3
	capsule.height = 1.8
	man.mesh = capsule
	man.layers = INK_LAYER
	man.position = Vector3(-0.8, 0.9, 0)
	_row.add_child(man)
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color(0.9, 0.9, 0.9) if ink else Color("6a56a8")
	cam.environment = plain
	cam.cull_mask = INK_LAYER
	cam.fov = 30.0
	var tall := -line_y + 1.5
	var middle := Vector3(wide * 0.5 - 0.4, 300.0 + (line_y + 3.7) * 0.5 + 1.4, 0)
	cam.look_at_from_position(middle + Vector3(0, 2.0, maxf(wide / 1.78, tall) * 2.05 + 1.0), middle)
	cam.current = true
	await seconds(0.3)


## Olbrzym z boczniakami, farmer obok.
func _stem() -> void:
	await show_view("ref", "day", 0.3)
	var best := {}
	var most := 0
	for g: Dictionary in (level.get_node("Level/Mushrooms") as ForestMushrooms).giants:
		var count := 0
		var b: Vector3 = g["base"]
		for mmi in _new.get_children():
			if (mmi.name as String).begins_with("shelf"):
				for i in mmi.multimesh.instance_count:
					var p: Vector3 = mmi.multimesh.get_instance_transform(i).origin
					if Vector2(p.x - b.x, p.z - b.z).length() < 6.0 and p.y - b.y > 1.5:
						count += 1
		if count > most and _open_ground(Vector2(b.x, b.z)):
			most = count
			best = g
	var base: Vector3 = best["base"]
	# Strona, z której widać najwięcej półek, a najmniej grzybów stoi na drodze.
	var dir := Vector3(0.6, 0, 0.8)
	var top := -INF
	for k in 16:
		var d := Vector3(cos(k * TAU / 16.0), 0, sin(k * TAU / 16.0))
		var score := 0.0
		for mmi in _new.get_children():
			var kind := (mmi.name as String).get_slice("_", 0)
			if kind in ["grass", "stair", "leaves", "glowcap"]:
				continue
			for i in mmi.multimesh.instance_count:
				var p: Vector3 = mmi.multimesh.get_instance_transform(i).origin - base
				if kind == "shelf":
					score += 2.0 if Vector2(p.x, p.z).length() < 6.0 and p.y > 1.5 and p.y < 12.0 and Vector2(p.x, p.z).normalized().dot(Vector2(d.x, d.z)) > 0.2 else 0.0
				elif p.distance_to(d * clampf(p.dot(d), 3.0, 13.0)) < 3.0:
					score -= 3.0
		for g: Dictionary in (level.get_node("Level/Mushrooms") as ForestMushrooms).giants:
			var q: Vector3 = g["base"] - base
			if g != best and q.distance_to(d * clampf(q.dot(d), 3.0, 14.0)) < 6.0:
				score -= 20.0
		if score > top:
			top = score
			dir = d
	player.global_position = terrain.surface_point(base.x + dir.x * 6.0 + 1.5, base.z + dir.z * 6.0) + Vector3(0, 0.05, 0)
	cam.fov = 62.0
	var eye := terrain.surface_point(base.x + dir.x * 13.0, base.z + dir.z * 13.0) + Vector3(0, 2.4, 0)
	cam.look_at_from_position(eye, base + Vector3(0, 5.5, 0))
	cam.current = true


func _stairs() -> void:
	await show_view("canyon", "day", 0.3)
	var stairs: Array = (level.get_node("Level/Shelves") as ForestShelves).stairs
	var stair: Array = stairs[0]
	for s: Array in stairs:
		if s.size() > stair.size():
			stair = s
	var foot: Transform3D = stair[0]
	var out := foot.basis.z.normalized()
	var at := foot.origin + out * 5.0 + foot.basis.x.normalized() * 1.5
	player.global_position = terrain.surface_point(at.x, at.z) + Vector3(0, 0.05, 0)
	cam.fov = 65.0
	var eye := foot.origin + out * 10.5
	cam.look_at_from_position(terrain.surface_point(eye.x, eye.z) + Vector3(0, 2.4, 0), foot.origin + Vector3(0, 3.6, 0))
	cam.current = true


## Miejsce na ziemi, gdzie w zasięgu 12 m stoi najwięcej różnych rodzajów.
## Jeden rodzaj z bliska, od strony, z której widać kształt (spirala i kłoda leżą w swojej osi X), farmer obok.
func _close(kind: String) -> void:
	await show_view("ref", "day", 0.3)
	var solid := {}
	var mine: Array = []
	for mmi in _new.get_children():
		var other := (mmi.name as String).get_slice("_", 0)
		if other in ["grass", "shelf", "stair", "glowcap", "leaves"]:
			continue
		for i in mmi.multimesh.instance_count:
			var t: Transform3D = mmi.multimesh.get_instance_transform(i)
			solid[Vector2(t.origin.x, t.origin.z)] = true
			if other == kind:
				mine.append(t)
	var far := {"trunk": 9.0, "curl": 6.5, "bulbs": 5.0}.get(kind, 6.0) as float
	var best := Transform3D.IDENTITY
	var most := -INF
	for t: Transform3D in mine:
		for face: float in [1.0, -1.0]:
			var out := t.basis.z.normalized() * face
			var q := Vector2(t.origin.x, t.origin.z)
			var eye := q + Vector2(out.x, out.z) * far
			if not _open_ground(q) or not _open_ground(eye):
				continue
			if not _open_ground(q.lerp(eye, 0.33)) or not _open_ground(q.lerp(eye, 0.66)) or not _open_ground(eye + (eye - q).normalized().orthogonal() * 2.0):
				continue
			var up := Vector3(0, 1.4, 0)
			var lens := terrain.surface_point(eye.x, eye.y) + Vector3(0, 2.1, 0)
			var free := true
			for giant: Dictionary in (level.get_node("Level/Mushrooms") as ForestMushrooms).giants:
				var b := Vector2(giant["base"].x, giant["base"].z)
				if Geometry2D.get_closest_point_to_segment(b, q, eye).distance_to(b) < 6.0:
					free = false
			for wide: float in [-3.0, 0.0, 3.0]:
				var ray := PhysicsRayQueryParameters3D.create(lens, t.origin + up + t.basis.x.normalized() * wide)
				if level.get_world_3d().direct_space_state.intersect_ray(ray):
					free = false
			if not free:
				continue
			var score := t.basis.get_scale().x * 3.0 - absf(terrain.surface_point(eye.x, eye.y).y - t.origin.y) * 2.0
			for other: Vector2 in solid:
				if other.distance_to(q) > 0.3 and Geometry2D.get_closest_point_to_segment(other, q, eye).distance_to(other) < 2.2:
					score -= 10.0
			if score > most:
				most = score
				best = Transform3D(Basis(Vector3.UP, 0.0 if face > 0.0 else PI) * t.basis, t.origin)
	var ahead := best.basis.z.normalized()
	var side := best.basis.x.normalized()
	var man := best.origin + ahead * (2.4 if kind != "trunk" else 2.8) + side * (2.4 if kind != "trunk" else 3.6)
	player.global_position = terrain.surface_point(man.x, man.z) + Vector3(0, 0.05, 0)
	cam.fov = 60.0
	var from := best.origin + ahead * far + side * 0.6
	cam.look_at_from_position(terrain.surface_point(from.x, from.z) + Vector3(0, 2.1, 0), best.origin + Vector3(0, 1.3 if kind == "curl" else 0.8, 0) + side * 0.6)
	cam.current = true


func _spot(only := "") -> void:
	await show_view("ref", "day", 0.3)
	var at := {}
	for mmi in _new.get_children():
		var kind := (mmi.name as String).get_slice("_", 0)
		if kind in ["grass", "shelf", "stair"]:
			continue
		for i in mmi.multimesh.instance_count:
			var p: Vector3 = mmi.multimesh.get_instance_transform(i).origin
			at[Vector2(p.x, p.z)] = kind
	var best := Vector2.ZERO
	var most := 0
	for q: Vector2 in at:
		if not _open_ground(q) or (only != "" and at[q] != only):
			continue
		var kinds := {}
		var count := 0
		var ahead := Vector2(0.479, -0.878)
		for other: Vector2 in at:
			var d := q.distance_to(other)
			# Farmer stoi 5 m przed zagajnikiem, kamera 5 m za nim: tam ma być wolno.
			if Geometry2D.get_closest_point_to_segment(other, q - ahead * 11.0, q - ahead * 3.5).distance_to(other) < (1.0 if at[other] == "glowcap" else 2.6):
				count = -99
				break
			if d > 2.0 and d < 12.0:
				kinds[at[other]] = true
				count += 1
		if kinds.size() * 3 + mini(count, 20) > most:
			most = kinds.size() * 3 + mini(count, 20)
			best = q
	var dir := Vector2(0.479, -0.878)
	views["_spot"] = _view(best - dir * (3.4 if only != "" else 5.0) + (Vector2(-dir.y, dir.x) * 1.4 if only != "" else Vector2.ZERO), best + dir * 8.0, -4.0 if only != "" else -9.0, ["day"])
	await show_view("_spot", "day", 1.0)


func _measure() -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for view: Array in [["start", "day"], ["glade", "day"], ["canyon", "day"], ["ref", "day"], ["creatures", "day"]]:
		await show_view(view[0], view[1], 2.0)
		var sum := {false: [], true: []}
		for turn in 3:
			for new: bool in [false, true]:
				_use(new)
				await frames(20)
				var times: Array[float] = []
				for i in 50:
					await get_tree().process_frame
					_beat()
					times.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
				times.sort()
				sum[new].append(times[25])
		for new: bool in sum:
			sum[new].sort()
		print("czas karty %s: stare detale %.2f, nowe %.2f, różnica %.2f ms" % [view[0], sum[false][1], sum[true][1], sum[true][1] - sum[false][1]])
