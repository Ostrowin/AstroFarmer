extends Node
## Mapa bagna prosto z góry, bez mgły, z podpisami (prośba autora z 2026-12-27; wzór: kadr 5 na farm_look_11b_lake.jpg).
## Układ losuje się co wyprawę, więc to przykład dla jednego ziarna. Robić po większej zmianie układu.
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1920x1080 --fixed-fps 60 res://tests/_marsh_map.tscn -- out=PLIK.jpg [seed=4242]

const HEIGHT := 2000.0
const SPAN := 412.0  # metry na wysokość kadru
const PANEL := 360
const CELL := 4.0

var _terrain: MarshTerrain
var _cam: Camera3D
var _routes: Array = []  # [punkty w metrach]
var _seed := 4242


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	_seed = int(args.get("seed", "4242"))
	GameState.save_path = "user://test_marsh_map.json"
	GameState.new_game(_seed)
	GameState.time_of_day = 0.45
	GameState.start_run({}, {"biome": &"marsh"})
	seed(_seed)
	var marsh := (load("res://scenes/levels/expedition_marsh.tscn") as PackedScene).instantiate()
	marsh.set("return_scene", "")
	_terrain = marsh.get_node("Level/Terrain") as MarshTerrain
	_terrain.terrain_seed = _seed
	add_child(marsh)
	await _frames(10)
	(marsh.get_node("HUD") as CanvasLayer).visible = false
	(marsh.get("director") as SpawnDirector).enabled = false
	var player := marsh.get_node("Player") as Player
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.visible = false
	var dn := marsh.get("day_night") as DayNight
	dn.drive_clock = false
	if dn.clouds:
		dn.clouds.enabled = false
	(marsh.get_node("Level/Mountains") as Node3D).visible = false
	for g: GeometryInstance3D in marsh.find_children("*", "GeometryInstance3D", true, false):
		g.visibility_range_begin = 0.0
		g.visibility_range_end = 0.0
	get_viewport().mesh_lod_threshold = 0.0
	get_viewport().scaling_3d_scale = 1.0
	await _frames(30)
	dn.process_mode = Node.PROCESS_MODE_DISABLED
	var env := (marsh.get_node("WorldEnvironment") as WorldEnvironment).environment
	env.fog_enabled = false
	env.volumetric_fog_enabled = false
	env.ssr_enabled = false
	_cam = Camera3D.new()
	_cam.near = 500.0
	_cam.far = 3000.0
	_cam.fov = rad_to_deg(2.0 * atan(SPAN * 0.5 / HEIGHT))
	add_child(_cam)
	# Mapa ma leżeć po lewej, po prawej zostaje miejsce na legendę.
	var shift := (get_viewport().get_visible_rect().size.x - get_viewport().get_visible_rect().size.y) * 0.5
	_cam.position = Vector3(shift * SPAN / get_viewport().get_visible_rect().size.y, HEIGHT, 0)
	_cam.rotation.x = -PI / 2.0
	_cam.current = true
	_find_routes()
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var ink := Control.new()
	ink.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(ink)
	ink.draw.connect(_draw_ink.bind(ink))
	await _frames(40)
	var shot := get_viewport().get_texture().get_image()
	shot = shot.get_region(Rect2i(0, 0, shot.get_height() + PANEL * shot.get_height() / 1080, shot.get_height()))
	shot.save_jpg(args["out"], 0.92)
	print("zapisane: ", args["out"], " olbrzymy ", _terrain.titans.size(), " łęgi ", _terrain.leech_beds.size(), " sucho ", snappedf(_terrain.dry_fraction(), 0.01))
	get_tree().quit()


## Najsuchsze drogi z lądowiska do kurhanu i areny; odcinki przez wodę rysują się na niebiesko.
func _find_routes() -> void:
	var n := int(384.0 / CELL)
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, n, n)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in n:
		for y in n:
			var p := _spot(Vector2i(x, y))
			var depth := _terrain.water_depth(p.x, p.y)
			grid.set_point_weight_scale(Vector2i(x, y), 1.0 if depth <= 0.0 else 8.0 + depth * 25.0)
			grid.set_point_solid(Vector2i(x, y), _terrain.titans.any(func(t: Dictionary) -> bool: return p.distance_to(t["pos"]) < float(t["r0"]) + 4.0))
	for goal: Vector2 in [Vector2(_terrain.barrow.x, _terrain.barrow.y), Vector2(_terrain.arena.x, _terrain.arena.y)]:
		var pts := PackedVector2Array()
		for id in grid.get_id_path(_cell(_terrain.pad_center), _cell(goal)):
			var p := _spot(id)
			if p.distance_to(_terrain.pad_center) > 11.0 and p.distance_to(goal) > 19.0:
				pts.append(p)
		_routes.append(pts)


func _spot(id: Vector2i) -> Vector2:
	return Vector2(id) * CELL - Vector2.ONE * (192.0 - CELL * 0.5)


func _cell(p: Vector2) -> Vector2i:
	return Vector2i(((p + Vector2.ONE * 192.0) / CELL).floor())


func _px(p: Vector2) -> Vector2:
	return _cam.unproject_position(Vector3(p.x, 0.0, p.y))


func _draw_ink(c: Control) -> void:
	var s := c.size.y / 1080.0
	var m := c.size.y / SPAN
	for pts: PackedVector2Array in _routes:
		for i in pts.size() - 1:
			c.draw_line(_px(pts[i]), _px(pts[i + 1]), Color(0.05, 0.08, 0.1, 0.8), 8.0 * s)
		for i in pts.size() - 1:
			var mid := (pts[i] + pts[i + 1]) * 0.5
			c.draw_line(_px(pts[i]), _px(pts[i + 1]), Color("4cc8ff") if _terrain.water_depth(mid.x, mid.y) > 0.0 else Color("ffe23c"), 4.0 * s)
	for bed in _terrain.leech_beds:
		c.draw_arc(_px(Vector2(bed.x, bed.y)), (bed.z + 1.5) * m, 0.0, TAU, 40, Color("ff4f6d"), 3.0 * s, true)
	_ring(c, _terrain.pad_center, _terrain.pad_radius + 1.0, "LĄDOWISKO")
	_ring(c, Vector2(_terrain.barrow.x, _terrain.barrow.y), _terrain.barrow.z, "KURHAN")
	_ring(c, Vector2(_terrain.arena.x, _terrain.arena.y), _terrain.arena.z, "ARENA BOGMAWA")
	for i in _terrain.titans.size():
		_text(c, _px(_terrain.titans[i]["pos"]), "OLBRZYM %d" % (i + 1), 22)
	# Legenda
	var x := c.size.y
	c.draw_rect(Rect2(x, 0, c.size.x - x, c.size.y), Color("1c2030"))
	var font := ThemeDB.fallback_font
	var rows := [["", "BAGNA MGIEŁ"], ["", "przykładowy układ"], ["", ""], ["ffffff", "ważne miejsce"], ["ff4f6d", "łęg pijawek (%d)" % _terrain.leech_beds.size()], ["ffe23c", "droga sucha"], ["4cc8ff", "droga przez wodę"], ["", ""],
		["", "Mapa: 400 x 400 m"], ["", "Suchy ląd: %d%%" % roundi(_terrain.dry_fraction() * 100.0)], ["", "Olbrzymy: %d" % _terrain.titans.size()]]
	for i in rows.size():
		var y := (60.0 + i * 40.0) * s
		var left := x + 24.0 * s
		if rows[i][0] != "":
			c.draw_line(Vector2(left, y - 8.0 * s), Vector2(left + 34.0 * s, y - 8.0 * s), Color(rows[i][0] as String), 5.0 * s)
			left += 48.0 * s
		c.draw_string(font, Vector2(left, y), rows[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, int((32 if i == 0 else 22) * s))
	var bar := 50.0 * m
	var at := Vector2(x + 24.0 * s, c.size.y - 50.0 * s)
	c.draw_line(at, at + Vector2(bar, 0), Color.WHITE, 4.0 * s)
	c.draw_string(font, at + Vector2(0, -12.0 * s), "50 m", HORIZONTAL_ALIGNMENT_LEFT, -1, int(22 * s))


func _ring(c: Control, p: Vector2, r: float, text: String) -> void:
	var m := c.size.y / SPAN
	c.draw_arc(_px(p), r * m, 0.0, TAU, 64, Color.WHITE, 3.0 * c.size.y / 1080.0, true)
	_text(c, _px(p) - Vector2(0, r * m + 16.0 * c.size.y / 1080.0), text, 26)


func _text(c: Control, at: Vector2, text: String, size: int) -> void:
	var font := ThemeDB.fallback_font
	var px := int(size * c.size.y / 1080.0)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var p := Vector2(clampf(at.x - w * 0.5, 8.0, c.size.y - w - 8.0), maxf(at.y + px * 0.35, px + 4.0))
	c.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, int(px * 0.35), Color(0.05, 0.08, 0.1))
	c.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
