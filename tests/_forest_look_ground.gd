extends "res://tests/_forest_look_stage.gd"
## SZKIC (krok 3 lasu): nowa ziemia, skała i grzybnia (forest_ground.gdshader) na prawdziwym lesie z look=new. Gra bez zmian.
##   ./tests/_forest_look_run.ps1 ground
## Po "--": out=FOLDER, only=heart,heart_night,ref,canyon,arena,arena_old,top,top_old,today, measure, tag=nazwa.
## measure: czas karty starej i nowej ziemi na przemian w najdroższych miejscach.

const Heart := preload("res://scripts/fx/forest_hearts.gd")
const GROUND := preload("res://art/materials/forest_ground.gdshader")
const SHOTS := ["heart", "heart_night", "heart_old", "ref", "canyon", "arena", "arena_old", "way", "way_old", "way_near", "way_near_old", "top", "top_old", "gills_night"]

var _out := "user://forest_look"
var _floor: MeshInstance3D
var _old: ShaderMaterial
var _new: ShaderMaterial
var _hearts: Node3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	args["look"] = "new"
	await prepare(420.0)
	if not LandLook.wants_new(&"mushroom"):
		fail("Uruchom z look=new")
		return
	_out = ProjectSettings.globalize_path(args.get("out", _out))
	DirAccess.make_dir_recursive_absolute(_out)
	if not await open_forest():
		return
	_floor = terrain.get_node("Mesh") as MeshInstance3D
	_old = _floor.material_override as ShaderMaterial
	_new = ShaderMaterial.new()
	_new.shader = GROUND
	for key: String in ["hearts", "heart_count", "arena", "glade", "glade_rot", "caves", "cave_count"]:
		var value: Variant = _old.get_shader_parameter(key)
		if value != null:
			_new.set_shader_parameter(key, value)
	_new.set_shader_parameter("heart_tex", load("res://art/materials/mycelium_heart.res"))
	_hearts = Heart.build(terrain)
	level.add_child(_hearts)
	if args.has("measure"):
		await _measure()
	for id: String in String(args.get("only", ",".join(SHOTS))).split(","):
		if id == "none":
			break
		if not SHOTS.has(id):
			fail("Nie ma ujęcia \"%s\". Są: %s" % [id, ", ".join(SHOTS)])
			return
		await _view_of(id)
	print("Zrzuty: ", _out)
	finish()


func _use(new: bool) -> void:
	_floor.material_override = _new if new else _old
	_hearts.visible = new


func _view_of(id: String) -> void:
	_use(not id.ends_with("_old"))
	var time := "night" if id.ends_with("_night") else "day"
	var mushrooms := level.get_node("Level/Mushrooms") as Node3D
	var details := level.get_node("Level/Details") as Node3D
	mushrooms.visible = true
	details.visible = true
	if id in ["ref", "canyon"]:
		await show_view(id, time, 4.0)
	elif id == "gills_night":
		await show_view("ref", "night", 4.0)
	elif id.begins_with("way"):
		await _on_the_way(40.0 if id.begins_with("way_near") else 62.0, time)
	elif id.begins_with("arena"):
		await show_view("arena", time, 4.0)
	else:
		var h := _best_heart()
		var dir := (terrain.pad_center - Vector2(h.x, h.y)).normalized()
		await show_view("ref", time, 0.5)
		var at := Vector2(h.x, h.y) + dir * 5.5
		player.global_position = terrain.surface_point(at.x, at.y) + Vector3(0, 0.05, 0)
		player.reset_fall()
		var yaw := atan2(dir.x, dir.y)
		(player.get_node("Visual") as Node3D).rotation.y = yaw
		var heart := terrain.surface_point(h.x, h.y)
		if id.begins_with("top"):
			mushrooms.visible = false
			details.visible = false
			cam.fov = 60.0
			cam.look_at_from_position(heart + Vector3(0, 34, 6), heart)
		else:
			var from := at + dir * 6.0 + Vector2(-dir.y, dir.x) * 1.2
			cam.fov = 60.0
			cam.look_at_from_position(terrain.surface_point(from.x, from.y) + Vector3(0, 3.4, 0), heart + Vector3(0, 0.6, 0))
		cam.current = true
		await seconds(2.0)
		if time == "night":
			await _step_wave()
	hud.visible = false
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	var tag: String = ("_" + args["tag"]) if args.has("tag") else ""
	image.save_png(_out.path_join("ground_%s%s.png" % [id, tag]))
	image.convert(Image.FORMAT_L8)
	image.save_png(_out.path_join("ground_%s%s_grey.png" % [id, tag]))
	print("zrzut ", id)


## Farmer w drodze do areny, `distance` m od jej środka, twarzą do niej, z najbardziej otwartej strony.
func _on_the_way(distance: float, time: String) -> void:
	await show_view("ref", time, 0.5)
	var a := Vector2(terrain.arena.x, terrain.arena.y)
	var best := Vector2.ZERO
	var best_score := INF
	for k in 48:
		var dir := Vector2.from_angle(TAU * k / 48.0)
		var at := a + dir * distance
		if maxf(absf(at.x), absf(at.y)) > terrain.half_size - 20.0 or not _open_ground(at):
			continue
		var here := terrain.surface_point(at.x, at.y)
		var score := here.distance_to(terrain.pad_point()) * 0.02
		var eye := here + Vector3(dir.x * 5.0, 2.6, dir.y * 5.0)
		for step in range(1, 7):
			var q := at - dir * step * 5.0
			var g := terrain.surface_point(q.x, q.y)
			score += 0.0 if _ray_clear(eye, g + Vector3(0, 0.4, 0)) else 2.0
		if score < best_score:
			best_score = score
			best = dir
	var at := a + best * distance
	player.global_position = terrain.surface_point(at.x, at.y) + Vector3(0, 0.05, 0)
	player.reset_fall()
	(player.get_node("Visual") as Node3D).rotation.y = atan2(best.x, best.y)
	var from := at + best * 5.5 + Vector2(-best.y, best.x) * 1.0
	var ahead := at - best * 14.0
	cam.fov = 65.0
	cam.look_at_from_position(terrain.surface_point(from.x, from.y) + Vector3(0, 3.2, 0), terrain.surface_point(ahead.x, ahead.y) + Vector3(0, 0.3, 0))
	cam.current = true
	await seconds(2.0)


## Farmer zrobił krok: pierścień światła jest ok. 5 m od niego.
func _step_wave() -> void:
	for wave: NightWave in level.find_children("*", "NightWave", true, false):
		wave._since = NightWave.EVERY
		wave.emit(player.global_position, 1.0)
	await seconds(0.55)


## Serce na równym, otwartym miejscu, najbliżej lądowiska.
func _best_heart() -> Vector4:
	var best := terrain.hearts[2]
	var best_score := INF
	for i in range(2, terrain.hearts.size()):
		var h := terrain.hearts[i]
		var q := Vector2(h.x, h.y)
		var score := q.distance_to(terrain.pad_center) * 0.02 + terrain.slope_at(h.x, h.y) * 20.0
		for k in 12:
			var e := q + Vector2.from_angle(TAU * k / 12.0) * 7.0
			score += absf(terrain.mesh_height_at(e.x, e.y) - terrain.mesh_height_at(q.x, q.y)) * 0.4
		if terrain.in_canyon(h.x, h.y) or terrain.in_pit(h.x, h.y, 6.0) or terrain.cave_at(h.x, h.y, 8.0) >= 0 or terrain.in_glade(h.x, h.y, 6.0) or terrain.in_village(h.x, h.y, 4.0):
			score += 100.0
		if score < best_score:
			best_score = score
			best = h
	return best


func _measure() -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for view: Array in [["start", "day"], ["glade", "day"], ["creatures", "day"], ["canyon", "day"], ["arena", "day"], ["ref", "night"]]:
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
		print("czas karty %s %s: stara ziemia %.2f, nowa %.2f, różnica %.2f ms" % [view[0], view[1], sum[false][1], sum[true][1], sum[true][1] - sum[false][1]])
