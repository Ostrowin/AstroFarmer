extends Node
## Mapa łąki prosto z góry, z gry, bez mgły, z podpisami (prośba autora z 2026-12-27; wzór: kadr 5 na farm_look_11b_lake.jpg).
## Podpisy, okręgi i ramka istnieją tylko w tej scenie. Drzewa i skały losują się co wyprawę, więc to przykład dla jednego ziarna.
## Robić po każdej większej zmianie układu (z oknem, przy wolnej karcie, ok. 20 s):
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1920x1080 res://tests/_meadow_map.tscn -- out=PLIK.jpg
## Po "--": title=TEKST, look=new|old, meadow=new (próba MeadowLook), scene=res://... (inna wersja sceny do porównania).

const SEED := 4242
const NAMES := {"Pillars": "KRZYWE FILARY", "Coral": "KORALOWY OGRÓD", "Crystals": "KRYSZTAŁOWE GNIAZDO", "Fronds": "ZWINIĘTE PĘDY",
	"Parasols": "WIELKIE PARASOLE", "Crater": "KRATER", "ArchView": "POLANA ŁUKU", "Ribbons": "GAJ WSTĘG"}

var _ink: Node3D
var _size := 1.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	GameState.save_path = "user://test_meadow_map.json"
	GameState.new_game(SEED)
	seed(SEED)
	GameState.start_run({}, {"biome": &"meadow", "level": 2})
	GameState.time_of_day = 0.42
	var md := (load(args.get("scene", "res://scenes/levels/expedition_meadow.tscn")) as PackedScene).instantiate()
	MeadowLook.preview = args.get("meadow", "") == "new"
	md.set("return_scene", "")
	add_child(md)
	for i in 20:
		await get_tree().process_frame
	(md.get("day_night") as DayNight).set_process(false)
	md.set_process(false)
	(md.get_node("HUD") as CanvasLayer).visible = false
	var env := (md.get_node("WorldEnvironment") as WorldEnvironment).environment
	env.fog_enabled = false
	env.volumetric_fog_enabled = false
	(md.get_node("Sun") as DirectionalLight3D).directional_shadow_max_distance = 1200.0
	var level := md.get_node("Level") as Node3D
	_show_all(md)
	var wall := absf((level.get_node("Bounds/East") as Node3D).position.x)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = wall * 2.0 * 1.14
	cam.near = 1.0
	cam.far = 1500.0
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 700, 0), Vector3.ZERO, Vector3.FORWARD)
	cam.current = true
	_size = cam.size / 430.0
	_ink = Node3D.new()
	add_child(_ink)
	for q in [[Vector2(-wall, -wall), Vector2(wall, -wall)], [Vector2(wall, -wall), Vector2(wall, wall)], [Vector2(wall, wall), Vector2(-wall, wall)], [Vector2(-wall, wall), Vector2(-wall, -wall)]]:
		_line(q[0], q[1], Color.WHITE)
	_sign("LĄDOWISKO", _flat(level.get_node("EvacBeacon")) + Vector2(0, 13) * _size)
	_sign("NORA", _flat(level.get_node("Den")) + Vector2(0, -12) * _size)
	_sign("ŹRÓDŁO (II)", Vector2(-54, 0) + Vector2(0, 12) * _size)
	var places := level.get_node_or_null("Places")
	if places:
		for spot: Node3D in places.get_children():
			_ring(_flat(spot), 24.0)
			_sign(NAMES[String(spot.name)], _flat(spot))
	var bar := Vector2(-wall - 100.0 * _size, wall)
	_line(bar, bar + Vector2(100, 0), Color.WHITE, 3.0)
	_sign("100 m", bar + Vector2(50, -9.0 * _size))
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var title := Label.new()
	title.text = args.get("title", "ŁĄKA %d × %d m" % [int(wall * 2.0), int(wall * 2.0)])
	title.position = Vector2(28, 18)
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_constant_override("outline_size", 14)
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	layer.add_child(title)
	for i in 90:
		await get_tree().process_frame
	var out: String = args.get("out", "user://meadow_map.jpg")
	print("mapa ", out, " ", error_string(get_viewport().get_texture().get_image().save_jpg(out, 0.93)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	get_tree().quit()


## Z góry widać całą mapę: z poziomów szczegółów zostaje najlżejszy, bez znikania z odległością.
func _show_all(level: Node3D) -> void:
	var far := {}
	var list := level.find_children("*", "GeometryInstance3D", true, false)
	for g: GeometryInstance3D in list:
		far[g.get_parent()] = maxf(far.get(g.get_parent(), 0.0), g.visibility_range_begin)
	for g: GeometryInstance3D in list:
		if g.visibility_range_begin < far[g.get_parent()] and g.visibility_range_end > 0.0:
			g.visible = false
		g.visibility_range_begin = 0.0
		g.visibility_range_end = 0.0


func _flat(node: Node) -> Vector2:
	var p := (node as Node3D).global_position
	return Vector2(p.x, p.z)


func _sign(text: String, at: Vector2) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 96
	label.outline_size = 30
	label.pixel_size = 0.085 * _size
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 10
	label.outline_render_priority = 9
	_ink.add_child(label)
	label.global_position = Vector3(at.x, 400.0, at.y)


func _ring(at: Vector2, radius: float) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 1.6
	torus.outer_radius = radius
	_add(torus, Color("ffe23c"), Vector3(at.x, 380.0, at.y))


func _line(a: Vector2, b: Vector2, color: Color, width := 1.6) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(absf(b.x - a.x) + width * _size, 0.5, absf(b.y - a.y) + width * _size)
	_add(box, color, Vector3((a.x + b.x) * 0.5, 380.0, (a.y + b.y) * 0.5))


func _add(mesh: Mesh, color: Color, at: Vector3) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ink.add_child(mi)
	mi.global_position = at
