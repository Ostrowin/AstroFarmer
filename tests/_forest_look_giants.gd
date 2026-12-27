extends "res://tests/_forest_look_stage.gd"
## SZKIC (krok 2 lasu): nowe olbrzymy z tools/forest_models/giants.gd w miejscach starych. Gra bez zmian.
##   ./tests/_forest_look_run.ps1 giants
## Światło, mgła i kolor krainy są tu tymczasowe, z kadru FO_M: prawdziwe da krok 1 („Wspólny wygląd”).
## Reszta lasu (ziemia, detale) jest stara, więc oceniamy tylko olbrzymy.
## Po "--": out=FOLDER, only=ref,old,under,bell,sheet,black, tag=nazwa, mycelium=baked, limit=sekundy.
## check: bez zrzutów, sprawdza tylko miejsca i liczby (działa headless).

const Giants := preload("res://tools/forest_models/giants.gd")
const PATTERN := "res://art/source/look_frames/img/FO_M.jpg"
const SHOTS := ["ref", "old", "under", "bell", "sheet", "black"]
const INK_LAYER := 1 << 18
## Paleta kadru FO_M (main4.gd).
const HAZE := Color("4c3486")
const GLOW := Color("9a7ae8")
const UP := Color("5a4a98")
const DOWN := Color("120a26")
const SUN := Color("b8a0ff")
const TINT := Color("8a70d8")

var _out := "user://forest_look"
var _places: Array[Dictionary] = []
var _new: Node3D
var _row: Node3D
var _film: Environment
var _toward := Vector3(0.12, 0.62, -1.0)  # światło zza grzybów, jak w kadrze wzorcowym


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await prepare(420.0)
	_out = ProjectSettings.globalize_path(args.get("out", _out))
	DirAccess.make_dir_recursive_absolute(_out)
	if not await open_forest():
		return
	var old := level.get_node("Level/Mushrooms") as ForestMushrooms
	_places = Giants.places(old)
	_new = Giants.build(_places)
	level.add_child(_new)
	if args.has("check"):
		_check()
		return
	_film = _film_environment()
	RenderingServer.global_shader_parameter_set(&"look_paint_tex", ImageTexture.create_from_image(LandLook.paint_image()))
	for id: String in String(args.get("only", ",".join(SHOTS))).split(","):
		if not SHOTS.has(id):
			fail("Nie ma ujęcia \"%s\". Są: %s" % [id, ", ".join(SHOTS)])
			return
		if not await _view_of(id):
			return
	print("Zrzuty: ", _out)
	finish()


func _view_of(id: String) -> bool:
	await show_view("ref", "day", 0.5)
	_show_new(id != "old")
	hud.visible = false
	(level.get_node("Level/Details") as Node3D).visible = id != "bell"  # stare krzaki zasłaniały grzyb
	match id:
		"under":
			_look_at_mushroom(_nearest(false), 9.0, 22.0, 62.0)
		"bell":
			_look_at_mushroom(_nearest(true), 6.5, 2.0, 60.0)
		"sheet", "black":
			_line_up(id == "black")
	if id != "old":
		var dir := -cam.global_basis.z
		dir.y = 0.0
		dir = dir.normalized()
		_toward = Vector3(dir.x, 0.62, dir.z) + dir.cross(Vector3.UP) * 0.25
		_light_like_film()
	await seconds(3.0)
	var image := _shot("giants_" + id)
	if is_instance_valid(_row):
		_row.queue_free()
		_row = null
	cam.cull_mask = 0xFFFFF
	cam.environment = null
	return image != null


func _show_new(on: bool) -> void:
	_new.visible = on
	for n in Giants.old_nodes(level.get_node("Level/Mushrooms")):
		n.visible = not on


# --- Światło z kadru FO_M -------------------------------------------------------------------

func _film_environment() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = HAZE.lerp(GLOW, 0.35)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = UP
	e.ambient_light_energy = 1.35
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = HAZE.lerp(GLOW, 0.2)
	e.fog_depth_begin = 16.0
	e.fog_depth_end = 115.0
	e.fog_density = 0.9
	e.fog_depth_curve = 0.8
	e.fog_sky_affect = 0.0
	e.glow_enabled = true
	e.glow_intensity = 0.8
	e.glow_hdr_threshold = 0.9
	return e


func _light_like_film() -> void:
	if not is_instance_valid(_row):
		cam.environment = _film
	dn.set_process(false)  # inaczej co klatkę wraca stare światło
	var sun := level.get_node("Sun") as DirectionalLight3D
	sun.light_color = SUN
	sun.light_energy = 1.6
	sun.look_at_from_position(sun.global_position, sun.global_position - _toward)
	var tint := Color.from_hsv(TINT.h, TINT.s, 0.82).srgb_to_linear()
	ShaderGlobals.set_look(UP.srgb_to_linear() * 1.35, DOWN.srgb_to_linear() * 1.35, GLOW.srgb_to_linear() * 0.6, tint, 0.2, _toward.normalized())


# --- Ujęcia ----------------------------------------------------------------------------------

func _nearest(bell: bool) -> Dictionary:
	var best := {}
	var best_d := INF
	for g in _places:
		var base: Vector3 = g["base"]
		var d := base.distance_to(player.global_position)
		if bell:  # wolno stojący: nic nie zasłania kamery
			var away := player.global_position - base
			away = Vector3(away.x, 0.0, away.z).normalized()
			var eye := base + away * 11.0
			eye.y = terrain.mesh_height_at(eye.x, eye.z) + 2.2
			if absf(eye.y - base.y) > 3.5 or not _ray_clear(eye, base + Vector3.UP * 3.0 + away * 1.5):
				continue
		if g["bell"] == bell and d > 6.0 and d < best_d:
			best = g
			best_d = d
	return best


## Farmer stoi przy grzybie, kamera za nim: widać grubość trzonu obok człowieka i blaszki od dołu.
func _look_at_mushroom(g: Dictionary, distance: float, aim_up: float, fov: float) -> void:
	var base: Vector3 = g["base"]
	var away := player.global_position - base
	away = Vector3(away.x, 0.0, away.z).normalized()
	var at := base + away * distance * 0.55 + Vector3(-away.z, 0, away.x) * 2.0
	player.global_position = terrain.surface_point(at.x, at.z) + Vector3(0, 0.05, 0)
	var from := base + away * (distance + 4.0)
	var eye := terrain.surface_point(from.x, from.z) + Vector3(0, 2.2, 0)
	cam.fov = fov
	cam.look_at_from_position(eye, base + Vector3.UP * aim_up * 0.5)
	cam.current = true


## Wszystkie odmiany w rzędzie na pustym tle, z farmerem dla skali. `ink`: czarne plamy.
func _line_up(ink: bool) -> void:
	_row = Node3D.new()
	level.add_child(_row)
	var row_places: Array[Dictionary] = []
	var x := -52.0
	for i in Giants.TOWER_VARIANTS:
		row_places.append({"base": Vector3(x, 0, 0), "up": Vector3.UP, "height": 28.0, "radius": 12.0, "stem": (0.6 + 12.0 * 0.075) * Giants.THICKER, "spin": i * 2.1, "bell": false})
		x += 28.0
	x += -6.0
	for i in Giants.BELL_VARIANTS:
		row_places.append({"base": Vector3(x, 0, 0), "up": Vector3.UP, "height": 9.0, "radius": 2.6, "stem": 0.1 + 2.6 * 0.2, "spin": i * 2.1, "bell": true})
		x += 8.0
	for i in row_places.size():
		var g := row_places[i]
		var variant := i if not g["bell"] else i - Giants.TOWER_VARIANTS
		var pair := Giants.transforms(g)
		Giants._add_group(_row, Giants.stem_mesh(g["bell"], variant), [pair[0]] as Array[Transform3D])
		Giants._add_group(_row, Giants.cap_mesh(g["bell"], variant), [pair[1]] as Array[Transform3D])
	for mi: MultiMeshInstance3D in _row.get_children():
		mi.layers = INK_LAYER
		if ink:
			mi.material_override = _ink()
	_row.global_position = Vector3(0, 300, 0)  # nad mapą, gdzie nic nie zasłania
	var man := MeshInstance3D.new()  # farmer jako słupek 1,8 m
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	man.mesh = capsule
	man.material_override = _ink()
	man.layers = INK_LAYER
	man.position = Vector3(-38.0, 0.9, 6.0)
	_row.add_child(man)
	var plain := _film.duplicate() as Environment
	plain.fog_enabled = false
	if ink:
		plain.background_color = Color(0.9, 0.9, 0.9)
		plain.glow_enabled = false
	cam.environment = plain
	cam.cull_mask = INK_LAYER
	cam.fov = 40.0
	cam.look_at_from_position(Vector3(2, 306, 122), Vector3(2, 316, 0))
	cam.current = true


static func _ink() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color.BLACK
	return m


func _shot(shot_name: String) -> Image:
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	var path := _out.path_join(shot_name + (("_" + args["tag"]) if args.has("tag") else ""))
	var error := image.save_png(path + ".png")
	if error != OK:
		fail("Nie zapisano %s.png: %s" % [path, error_string(error)])
		return null
	var grey := image.duplicate() as Image
	grey.convert(Image.FORMAT_L8)
	grey.save_png(path + "_grey.png")
	print("zrzut ", shot_name)
	return image


# --- Sprawdzenie bez karty graficznej ------------------------------------------------------------

func _check() -> void:
	var towers := _places.filter(func(g: Dictionary) -> bool: return not g["bell"])
	var bells := _places.filter(func(g: Dictionary) -> bool: return g["bell"])
	var off := 0.0  # stopa Bellcapa ma stać na ziemi, a nie wisieć
	for g: Dictionary in bells:
		var b: Vector3 = g["base"]
		off = maxf(off, absf(b.y - terrain.mesh_height_at(b.x, b.z)))
		if absf(b.y - terrain.mesh_height_at(b.x, b.z)) > 0.1:
			print("Bellcap poza ziemią: ", b, " ziemia ", terrain.mesh_height_at(b.x, b.z), " wysokość ", g["height"], " góra ", g["up"])
	var blocked := 0
	for g: Dictionary in towers:
		var b: Vector3 = g["base"]
		if terrain.cave_at(b.x, b.z, float(g["stem"])) >= 0 or terrain.in_canyon(b.x, b.z) or Vector2(b.x, b.z).distance_to(terrain.pad_center) < terrain.pad_radius + float(g["stem"]):
			blocked += 1
	var pairs := [0, 0]  # zachodzące kapelusze: bez dobierania i po dobraniu
	for i in towers.size():
		for j in i:
			var a: Dictionary = towers[i].duplicate()
			var b: Dictionary = towers[j].duplicate()
			if Giants._top(a).distance_to(Giants._top(b)) > float(a["radius"]) + float(b["radius"]) + 2.0:
				continue
			pairs[1] += 1 if Giants.overlap(a, b) > 0 else 0
			a["variant"] = i % Giants.TOWER_VARIANTS
			b["variant"] = j % Giants.TOWER_VARIANTS
			a["spin"] = (level.get_node("Level/Mushrooms") as ForestMushrooms).giants[i]["spin"]
			b["spin"] = (level.get_node("Level/Mushrooms") as ForestMushrooms).giants[j]["spin"]
			pairs[0] += 1 if Giants.overlap(a, b) > 0 else 0
	print("pary przebijających się kapeluszy: bez dobierania %d, po dobraniu %d" % pairs)
	print("olbrzymy %d, Bellcapy %d, grup %d, najgorsza stopa Bellcapa %.2f m, trzony w jaskini, kanionie albo na lądowisku: %d" % [
		towers.size(), bells.size(), _new.get_child_count(), off, blocked])
	finish()
