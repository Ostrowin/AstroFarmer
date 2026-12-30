extends "res://tests/_forest_look_giants2.gd"
## Pajęczy obszar z gry (look=new) i szkice wielkiego pająka oraz Królowej z tools/forest_models/spiders.gd.
##   ./tests/_forest_look_run.ps1 spiders -Options look=new
## Po "--": out=FOLDER, only=..., measure (czas karty w obszarze: bez sieci i z nimi, z wielkimi pająkami tylko po "cast"), flicker, check.

const Spiders := preload("res://tools/forest_models/spiders.gd")
const WEB_SHOTS := ["figures", "ink", "far", "edge", "web", "web_night", "inside_veil", "open", "night_veil", "night_open", "inside_spindle", "leg", "top"]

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
	if terrain.webs.z <= 0.0:
		fail("Na tej mapie nie ma pajęczego obszaru")
		return
	_spot = Vector2(terrain.webs.x, terrain.webs.y)
	_web = level.get_node("Level/Details/Webs") as Node3D
	var silk := _web.get_node("Silk") as MeshInstance3D
	print("obszar %s: %d trójkątów, kokonów %d, najniżej wisi %.1f m" % [_spot, silk.mesh.get_faces().size() / 3, silk.get_meta("cocoons"), silk.get_meta("lowest")])
	if args.has("check"):
		finish()
		return
	for id: String in String(args.get("only", ",".join(WEB_SHOTS))).split(","):
		if id == "none":
			break
		await _view_of(id)
	if args.has("measure"):
		await _measure()
	if args.has("flicker"):
		await _flicker()
	print("Zrzuty: ", _out)
	finish()


func _view_of(id: String) -> void:
	cam.cull_mask = 0xFFFFF
	cam.environment = null
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	var night := id.begins_with("night")
	_clear()
	_web.visible = not id.ends_with("_old")
	match id.trim_suffix("_old"):
		"figures", "ink":
			await _line(id == "ink")
		"top":
			await _map(false)
			cam.size = 95.0
			cam.look_at_from_position(Vector3(_spot.x, 400, _spot.y), Vector3(_spot.x, 0, _spot.y), Vector3(0, 0, -1))
			_beast("veil", Vector2.ZERO, 0.6)
			for k in 3:
				_beast("weaver", Vector2.from_angle(k * TAU / 3.0 + 0.5) * 14.0, k * 2.0)
		"far":
			_cast("veil")
			await _look(41.0, 36.0, 7.0, 60.0, night, -4.0, 3.2)
		"web", "web_night":  # sam obszar, tak jak jest w grze, bez Królowej i pająków
			await _look(30.0, 23.5, 5.6, 66.0, id == "web_night", 0.0, 4.6)
		"edge":
			_cast("veil")
			await _look(31.0, 25.5, 6.5, 66.0, night, 3.5)
		"leg":  # zbliżenie nogi: dwa stawy i kolec
			_beast("veil", Vector2.ZERO, -99.0, "attack")
			await _look(11.5, 60.0, 2.8, 48.0, night, -5.5)
		"inside_spindle":
			_cast("spindle")
			await _look(16.5, 10.5, 4.2, 70.0, night, 7.0)
		"inside_veil", "night_veil":
			_cast("veil")
			await _look(18.0, 11.5, 5.2, 74.0, night, 6.0)
		"open", "night_open":  # farmer tuż przy otwartej Królowej, z boku wielki pająk w ataku
			_beast("veil", Vector2.ZERO, -99.0, "attack")
			_beast("weaver", _toward().rotated(1.0) * 10.0, atan2(_toward().x, _toward().y) + 0.7, "attack")
			await _look(17.0, 9.0, 4.8, 72.0, night, 4.0)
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


## Kierunek, z którego widać środek obszaru: promienie z miejsca kamery nie trafiają w trzony, skały ani pagórki.
var _dirs := {}


func _toward(far := 28.0, shift := 0.0, up := 2.3) -> Vector2:
	var key := [far, shift, up]
	if _dirs.has(key):
		return _dirs[key]
	var space := terrain.get_world_3d().direct_space_state
	var middle := terrain.surface_point(_spot.x, _spot.y)
	var best := Vector2.RIGHT
	var top := -INF
	for k in 48:
		var d := Vector2.from_angle(k * TAU / 48.0)
		var q := _spot + d * far + d.orthogonal() * shift
		if maxf(absf(q.x), absf(q.y)) > 138.0:
			continue
		var eye := terrain.surface_point(q.x, q.y) + Vector3(0, up, 0)
		var score := 0.0
		for spread: float in [-14.0, -8.0, -3.0, 0.0, 3.0, 8.0, 14.0]:
			for high: float in [1.5, 6.0, 10.0]:
				var goal := middle + Vector3(d.orthogonal().x * spread, high, d.orthogonal().y * spread)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, goal, 1))
				score += 1.0 if hit.is_empty() else clampf((eye.distance_to(hit["position"]) - 4.0) / eye.distance_to(goal), 0.0, 1.0) * 0.7
		if score > top:
			top = score
			best = d
	_dirs[key] = best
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
	var d := _toward(eye_far, shift, up)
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
	for e: Array in [["weaver", "calm", 7.0], ["weaver", "attack", 8.5], ["spindle", "calm", 14.0], ["spindle", "attack", 14.0], ["veil", "calm", 10.0], ["veil", "attack", 15.0]]:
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
	cam.look_at_from_position(_row.transform * Vector3(x * 0.5, 6.5, far), _row.transform * Vector3(x * 0.5, 5.8, 0))
	cam.current = true


func _measure() -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	_clear()
	if args.has("cast"):
		_cast("veil")
	for night: bool in [false, true]:
		await _look(27.0, 21.5, 4.6, 66.0, night)
		var sum := {false: [], true: []}
		for turn in 3:
			for on: bool in [false, true]:
				_web.visible = on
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
		print("czas karty, pajęczy obszar %s: bez sieci %.2f, z sieciami %.2f ms" % ["noc" if night else "dzień", sum[false][1], sum[true][1]])


## Migotanie w ruchu: kamera jedzie wolno w bok, a my liczymy, jak bardzo piksele skaczą z klatki na klatkę tam i z powrotem.
## Porównanie: ta sama jazda bez pilnowania grubości nici, z pilnowaniem i bez samych sieci (tło).
func _flicker() -> void:
	for far: float in [30.0, 75.0]:
		await _flicker_from(far)


func _flicker_from(far: float) -> void:
	await _look(far, far + 8.0, 7.0, 60.0 if far < 50.0 else 40.0, false, 0.0, 6.0 if far < 50.0 else 14.0)
	var silk := _web.get_node("Silk") as MeshInstance3D
	var start := cam.global_transform
	var mats: Array[ShaderMaterial] = []
	for i in silk.mesh.get_surface_count():
		mats.append(silk.mesh.surface_get_material(i))
	RenderingServer.global_shader_parameter_set(&"wind_strength", 0.0)
	for mode: Array in [["bez pilnowania", 0.0, true], ["jak w grze", ForestDetails.WEBS.THREAD_ON_SCREEN, true], ["dwa razy grubsze minimum", ForestDetails.WEBS.THREAD_ON_SCREEN * 2.0, true], ["bez sieci", 0.0, false]]:
		silk.visible = mode[2]
		for m in mats:
			m.set_shader_parameter("hair", mode[1])
		var last: Array[Image] = []
		var jump := 0.0
		var count := 0
		var spots := 0
		for f in 22:
			cam.global_transform = start.translated_local(Vector3(0.02 * f, 0, 0))
			await RenderingServer.frame_post_draw
			_beat()
			var img := get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_L8)
			last.append(img.get_region(Rect2i(360, 200, 1200, 520)))
			if last.size() < 3:
				continue
			var a := last[0].get_data()
			var b := last[1].get_data()
			var c := last[2].get_data()
			for i in range(0, a.size(), 7):
				# piksel, który skoczył i wrócił: to właśnie migotanie, a nie zwykły ruch
				var up := b[i] - a[i]
				var back := c[i] - b[i]
				if signi(up) != signi(back) and mini(absi(up), absi(back)) > 6:
					jump += mini(absi(up), absi(back))
					spots += 1
				count += 1
			last.pop_front()
		print("migotanie z %.0f m, %s: skacze %.3f%% pikseli, średnio o %.1f z 255" % [far, mode[0], 100.0 * spots / count, jump / maxi(spots, 1)])
		if mode[0] == "jak w grze":
			get_viewport().get_texture().get_image().save_png(_out.path_join("web_flicker_%.0f.png" % far))
	silk.visible = true
