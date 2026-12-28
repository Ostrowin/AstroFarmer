extends "res://tests/_peaks_look_stage.gd"
## Mapy Szczytów prosto z góry, po jednej na poziom: bez mgły i zamieci, z podpisami miejsc i szlakiem.
## Podpisy i linie istnieją tylko w tej scenie, gra ich nie ma.
## Uruchom: ./tests/_peaks_look_run.ps1 map
## Wynik: art/source/sketches/peaks_map_<poziom>.jpg. Po "--": level=2 (jeden poziom), out=FOLDER, look=old|new, limit=sekundy.

const TITLES := {1: "FROST PEAKS I", 2: "FROST PEAKS II", 3: "FROST PEAKS III"}
## Wysokość kadru w metrach: cała mapa z wąskim pasem gór dookoła.
const SPAN := 436.0
const TRAIL := Color("ffd23c")
const TUNNEL := Color("ff5a3c")

var _ink: Node3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await prepare(420.0)
	var out := ProjectSettings.globalize_path(args.get("out", "res://art/source/sketches"))
	DirAccess.make_dir_recursive_absolute(out)
	var title := Label.new()
	title.position = Vector2(28, 18)
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_constant_override("outline_size", 14)
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	var layer := CanvasLayer.new()
	layer.layer = 50
	layer.add_child(title)
	add_child(layer)
	for number: int in TITLES:
		if args.has("level") and int(args["level"]) != number:
			continue
		if not await open_peaks(number):
			return
		title.text = TITLES[number]
		_prepare_map(number)
		await seconds(3.0)
		var image := get_viewport().get_texture().get_image()
		var path := out.path_join("peaks_map_%d.jpg" % number)
		var error := image.save_jpg(path, 0.93)
		if error != OK:
			fail("Nie zapisano %s: %s" % [path, error_string(error)])
			return
		print("mapa ", path)
	finish()


func _prepare_map(number: int) -> void:
	level.set_process(false)  # inaczej co klatkę włącza z powrotem mgłę przestrzenną
	env.fog_enabled = false
	env.volumetric_fog_enabled = false
	hud.visible = false
	weather.visible = false
	for mi: GeometryInstance3D in level.find_children("*", "GeometryInstance3D", true, false):
		mi.visibility_range_begin = 0.0
		mi.visibility_range_end = 0.0
	# Długie cienie pokazują kształt gór; w grze sięgają tylko 60 m.
	(level.get_node("Sun") as DirectionalLight3D).directional_shadow_max_distance = 1200.0
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = SPAN
	cam.near = 1.0
	cam.look_at_from_position(Vector3(0, 700, 0), Vector3.ZERO, Vector3.FORWARD)
	cam.current = true
	_ink = Node3D.new()
	level.add_child(_ink)
	_line(terrain.trail, TRAIL, 2.4)
	var t := terrain
	_sign("LĄDOWISKO", t.pad_center + Vector2(0, -10))
	_sign("ROBOT", t.robot)
	_sign("PARUJĄCE ŹRÓDŁA", t.springs_center)
	_sign("SZKLANY ZAGAJNIK", t.grove)
	_sign("LODOWIEC", _glacier_point(t.glacier_s[t.glacier_s.size() - 1] * (0.2 if number == 3 else 0.62), 0.0))
	var a := t.stream[t.stream.size() / 4]
	var b := t.stream[t.stream.size() * 3 / 4]
	var far_from := t.springs_center  # z dala od podpisu źródeł
	_sign("STRUMIEŃ", a if a.distance_to(far_from) > b.distance_to(far_from) else b)
	match number:
		1:
			_sign("KOCIOŁ NA SZCZYCIE", t.summit)
		2:
			_sign("LODOWA HALA", t.summit)
			_sign("DOLINA GOLEMÓW", Vector2(t.hollow.x, t.hollow.y))
			for s in stage2.slopes:
				_sign("lawina", Vector2(s.top().x, s.top().z), 0.7)
			for f in stage2.icefalls:
				_sign("lodospad", Vector2(f.base.x, f.base.z + 5.0), 0.7)
		3:
			_sign("SERCE LODOWCA", t.summit)
			_sign("ARKA", Vector2(t.ice3.ark.x, t.ice3.ark.y))
			for k in t.ice3.tunnels.size():
				var tn := t.ice3.tunnels[k]
				_line(tn.pts, TUNNEL, 2.4)
				_sign("tunel %d" % (k + 1), tn.pts[tn.pts.size() / 2], 0.7)


func _sign(text: String, at: Vector2, scale_by := 1.0) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 96
	label.outline_size = 30
	label.pixel_size = 0.1 * scale_by
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 10
	label.outline_render_priority = 9
	_ink.add_child(label)
	label.global_position = Vector3(at.x, 400.0, at.y)


## Płaska wstęga nad wszystkim wzdłuż łamanej (szlak, tunele).
func _line(points: PackedVector2Array, color: Color, width: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in points.size():
		var d := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var side := Vector2(-d.y, d.x) * width * 0.5
		for p: Vector2 in [points[i] - side, points[i] + side]:
			st.add_vertex(Vector3(p.x, 380.0, p.y))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ink.add_child(mi)
