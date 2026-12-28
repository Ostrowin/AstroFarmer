extends "res://tests/_forest_look_giants2.gd"
## SZKIC (arkusz 10 lasu): pajęczy obszar, wielki pająk i dwie propozycje Królowej z tools/forest_models/spiders.gd. Gra bez zmian.
##   ./tests/_forest_look_run.ps1 spiders -Options look=new
## Po "--": out=FOLDER, only=..., measure (czas karty w obszarze: dziś i z sieciami), check.

const Spiders := preload("res://tools/forest_models/spiders.gd")
const WEB_SHOTS := ["figures", "ink", "far", "edge", "edge_old", "inside_spindle", "inside_veil", "night_spindle", "fight", "top"]

var _web: Node3D
var _spot := Vector2.INF
var _seen: Array[Node3D] = []


func _run() -> void:
	await prepare(420.0)
	_out = ProjectSettings.globalize_path(args.get("out", _out))
	DirAccess.make_dir_recursive_absolute(_out)
	if args.has("check") and not args.has("field"):
		for who: String in Spiders.WHO:
			for pose: String in ["calm", "attack"]:
				var m := Spiders.figure(who, pose)
				var bad := 0
				for s in m.get_surface_count():
					for n: Vector3 in m.surface_get_arrays(s)[Mesh.ARRAY_NORMAL]:
						bad += 0 if n.is_finite() and absf(n.length() - 1.0) < 0.05 else 1
				print("  %s %s: %d trójkątów, złych normalnych %d, %s" % [who, pose, m.get_faces().size() / 3, bad, m.get_aabb().size])
		finish()
		return
	if not await open_forest():
		return
	_places = (level.get_node("Level/Mushrooms") as ForestMushrooms).giants
	_new = Node3D.new()
	_old = Node3D.new()
	level.add_child(_new)
	level.add_child(_old)
	_spot = _spider_spot(22.0)
	if _spot == Vector2.INF:
		fail("Na tej mapie nie ma miejsca")
		return
	var made := Spiders.field(terrain, _places, _spot, 22.0)
	_web = Node3D.new()
	level.add_child(_web)
	var mi := MeshInstance3D.new()
	mi.mesh = made[0]
	_web.add_child(mi)
	var steep := 0
	for i in 60:
		var q := _spot + Vector2.from_angle(i * 2.4) * sqrt(i / 60.0) * 22.0
		steep += 1 if terrain.slope_at(q.x, q.y) > 0.45 else 0
	print("obszar %s: %d trójkątów, %d kokonów, stromych miejsc %d z 60" % [_spot, (made[0] as ArrayMesh).get_faces().size() / 3, made[1], steep])
	if args.has("check"):
		finish()
		return
	for id: String in String(args.get("only", ",".join(WEB_SHOTS))).split(","):
		if id == "none":
			break
		await _view_of(id)
	if args.has("measure"):
		await _measure()
	print("Zrzuty: ", _out)
	finish()


func _view_of(id: String) -> void:
	cam.cull_mask = 0xFFFFF
	cam.environment = null
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	var night := id.begins_with("night")
	_clear()
	_web.visible = not id.ends_with("_old")
	_plants(not _web.visible)
	match id.trim_suffix("_old"):
		"figures", "ink":
			await _line(id == "ink")
		"top":
			await _map(false)
			cam.size = 95.0
			cam.look_at_from_position(Vector3(_spot.x, 400, _spot.y), Vector3(_spot.x, 0, _spot.y), Vector3(0, 0, -1))
			_beast("spindle", Vector2.ZERO, 0.6)
			for k in 3:
				_beast("weaver", Vector2.from_angle(k * TAU / 3.0 + 0.5) * 14.0, k * 2.0)
		"far":
			_cast("spindle")
			await _look(41.0, 36.0, 6.0, 56.0, night, -4.0, 3.2)
		"edge":
			if _web.visible:
				_cast("spindle")
			await _look(31.0, 25.5, 5.0, 62.0, night, 3.5)
		"inside_spindle", "night_spindle":
			_cast("spindle")
			await _look(16.5, 10.5, 4.2, 70.0, night, 7.0)
		"inside_veil":
			_cast("veil")
			await _look(16.5, 10.5, 4.2, 70.0, night, 7.0)
		"fight":
			_beast("weaver", _toward() * 7.0, -99.0, "attack")
			_beast("spindle", _toward() * -7.0, -99.0, "attack")
			await _look(15.5, 10.0, 3.4, 66.0, night, 7.0)
	hud.visible = false
	await seconds(1.2)
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.save_png(_out.path_join("web_%s.png" % id))
	if is_instance_valid(_row):
		_row.queue_free()
		_row = null


func _clear() -> void:
	for n in _seen:
		n.queue_free()
	_seen.clear()


## Zwykłe rośliny znikają z obszaru, tak jak zniknęłyby w grze (tylko na czas kadru).
func _plants(on: bool) -> void:
	for mmi: MultiMeshInstance3D in level.get_node("Level/Details").find_children("*", "MultiMeshInstance3D", true, false):
		var mm := mmi.multimesh
		if not mmi.has_meta("kept"):
			var all: Array[Transform3D] = []
			for i in mm.instance_count:
				all.append(mm.get_instance_transform(i))
			mmi.set_meta("kept", all)
		var kept: Array = mmi.get_meta("kept")
		for i in kept.size():
			var t: Transform3D = kept[i]
			var near := Vector2(t.origin.x, t.origin.z).distance_to(_spot) < 23.0
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), t.origin) if near and not on else t)


## Kierunek, z którego patrzymy: najmniej trzonów na drodze.
func _toward() -> Vector2:
	var best := Vector2.RIGHT
	var top := -INF
	for k in 24:
		var d := Vector2.from_angle(k * TAU / 24.0)
		var eye := _spot + d * 46.0
		if maxf(absf(eye.x), absf(eye.y)) > 135.0:
			continue
		var score := -absf(terrain.mesh_height_at(eye.x, eye.y) - terrain.mesh_height_at(_spot.x, _spot.y)) * 0.6
		for g in _places:
			var b := Vector2(g["base"].x, g["base"].z)
			if Geometry2D.get_closest_point_to_segment(b, _spot + d * 8.0, eye).distance_to(b) < 5.5:
				score -= 6.0
		for step in 8:  # pagórek po drodze zasłania obszar
			var q := _spot + d * (8.0 + step * 4.5)
			score -= maxf(terrain.mesh_height_at(q.x, q.y) - terrain.mesh_height_at(eye.x, eye.y) - 1.0, 0.0) * 3.0
		if score > top:
			top = score
			best = d
	return best


func _beast(who: String, off: Vector2, yaw: float, pose := "calm") -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Spiders.figure(who, pose)
	level.add_child(mi)
	var q := _spot + off
	mi.global_position = terrain.surface_point(q.x, q.y)
	var to := _toward()
	mi.rotation.y = yaw if yaw > -50.0 else atan2(to.x, to.y)
	_seen.append(mi)


func _cast(queen: String) -> void:
	_beast(queen, Vector2.ZERO, -99.0)
	var d := _toward()
	_beast("weaver", d.rotated(1.25) * 13.0, atan2(d.x, d.y) + 0.6)
	_beast("weaver", d.rotated(-1.0) * 12.0, atan2(d.x, d.y) - 0.5)
	_beast("weaver", d.rotated(2.7) * 15.0, 0.4)


func _look(eye_far: float, man_far: float, aim: float, fov: float, night: bool, shift := 0.0, up := 2.3) -> void:
	await show_view("ref", "night" if night else "day", 0.3)
	var d := _toward()
	var side := d.orthogonal()
	var man := _spot + d * man_far + side * (1.9 + shift * 0.9)
	player.global_position = terrain.surface_point(man.x, man.y) + Vector3(0, 0.05, 0)
	(player.get_node("Visual") as Node3D).rotation.y = atan2(d.x, d.y)
	var eye := _spot + d * eye_far + side * shift
	cam.fov = fov
	cam.look_at_from_position(terrain.surface_point(eye.x, eye.y) + Vector3(0, up, 0), terrain.surface_point(_spot.x, _spot.y) + Vector3(0, aim, 0))
	cam.current = true
	await seconds(1.0)


## Tablica: farmer, pająk i obie Królowe, spokój i atak.
func _line(ink: bool) -> void:
	await show_view("ref", "day", 0.2)
	_row = Node3D.new()
	add_child(_row)
	var sun := (level.get_node("Sun") as DirectionalLight3D).global_basis.z
	_row.transform = Transform3D(Basis(Vector3.UP, atan2(sun.x, sun.z) - 0.6), Vector3(0, 400, 0))
	var x := 1.5
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color.BLACK
	black.cull_mode = BaseMaterial3D.CULL_DISABLED
	for e: Array in [["weaver", "calm", 6.5], ["weaver", "attack", 7.5], ["spindle", "calm", 14.0], ["spindle", "attack", 14.0], ["veil", "calm", 11.0], ["veil", "attack", 13.0]]:
		var mi := MeshInstance3D.new()
		mi.mesh = Spiders.figure(e[0], e[1])
		mi.layers = INK_LAYER
		_row.add_child(mi)
		mi.position = Vector3(x + float(e[2]) * 0.5, 0, 0)
		mi.rotation.y = 0.35
		mi.material_override = black if ink else null
		x += float(e[2])
	var man := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	man.mesh = capsule
	man.layers = INK_LAYER
	man.position = Vector3(0.5, 0.9, 0)
	_row.add_child(man)
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color(0.9, 0.9, 0.9) if ink else Color("6a56a8")
	cam.environment = plain
	cam.cull_mask = INK_LAYER
	cam.fov = 30.0
	var far := x * 0.5 / (tan(deg_to_rad(15.0)) * 16.0 / 9.0) + 2.0
	cam.look_at_from_position(_row.transform * Vector3(x * 0.5, 5.0, far), _row.transform * Vector3(x * 0.5, 4.2, 0))
	cam.current = true


func _measure() -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	_clear()
	_cast("spindle")
	for night: bool in [false, true]:
		await _look(27.0, 21.5, 4.6, 66.0, night)
		var sum := {false: [], true: []}
		for turn in 3:
			for on: bool in [false, true]:
				_web.visible = on
				_plants(not on)
				for n in _seen:
					n.visible = on
				await frames(20)
				var times: Array[float] = []
				for i in 50:
					await get_tree().process_frame
					_beat()
					times.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
				times.sort()
				sum[on].append(times[25])
		for on: bool in sum:
			sum[on].sort()
		print("czas karty, pajęczy obszar %s: dziś %.2f, z sieciami i pająkami %.2f ms" % ["noc" if night else "dzień", sum[false][1], sum[true][1]])
