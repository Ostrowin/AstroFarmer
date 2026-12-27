extends "res://tests/_forest_look_stage.gd"
## SZKIC (arkusz 8 lasu): pokrzywione Towercapy, nowe gatunki, ozdoby trzonu i zwisy z tools/forest_models/giants2.gd. Gra bez zmian.
##   ./tests/_forest_look_run.ps1 giants2 -Options look=new
## Po "--": out=FOLDER, only=..., measure, check. "_old" w nazwie ujęcia = dzisiejsze olbrzymy. Detale to szkic 7a i 7b.

const New := preload("res://tools/forest_models/giants2.gd")
const Flora := preload("res://scripts/fx/forest_flora.gd")
const Giants := preload("res://scripts/fx/forest_giants.gd")
const SHOTS := ["forms1", "forms2", "species", "black", "black_species", "ref", "ref_old", "ref_night", "ref_night_old", "under", "under_old", "arc", "twins", "fork", "trumpet", "tiers", "stilts", "stilts_night", "hang"]
const INK_LAYER := 1 << 18

var _out := "user://forest_look"
var _new: Node3D
var _flora: Node3D
var _places: Array[Dictionary] = []
var _row: Node3D
var _tall: Array[Vector3] = []  # wyższe rośliny, które mogłyby zasłonić kamerę


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await prepare(420.0)
	_out = ProjectSettings.globalize_path(args.get("out", _out))
	DirAccess.make_dir_recursive_absolute(_out)
	if not await open_forest():
		return
	var mushrooms := level.get_node("Level/Mushrooms") as ForestMushrooms
	if not mushrooms.giants[0].has("variant"):
		fail("Uruchom z look=new")
		return
	var kept := mushrooms.giants.duplicate()  # places_of() losuje listę od nowa, a detale i zarodniki korzystają z gotowej
	_places = Giants.places_of(mushrooms)
	mushrooms.giants = kept
	New.choose(_places)
	var from := Time.get_ticks_msec()
	_new = New.forest(_places)
	level.add_child(_new)
	print("olbrzymy: %d węzłów, budowa %d ms" % [_new.get_child_count(), Time.get_ticks_msec() - from])
	var plants := Flora.places(terrain, mushrooms.giants, level.get_node("Level/Shelves") as ForestShelves)
	plants["shelf"] = (plants["shelf"] as Array).filter(func(t: Transform3D) -> bool:  # półki na starych trzonach wisiałyby w powietrzu
		for g in mushrooms.giants:
			if Vector2(t.origin.x - g["base"].x, t.origin.z - g["base"].z).length() < 7.0 and t.origin.y > g["base"].y + 1.5:
				return false
		return true)
	for t: Transform3D in plants["midcap"] + plants["curl"]:
		_tall.append(t.origin)
	_flora = Flora.build(plants)
	level.add_child(_flora)
	(level.get_node("Level/Details") as Node3D).visible = false
	if args.has("check"):
		_check()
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
	for kind: String in New.FORMS + New.SPECIES:
		var m := New.shape(kind)
		var line := "  %s:" % kind
		for s in m.get_surface_count():
			var a: Array = m.surface_get_arrays(s)
			var bad := 0
			for n: Vector3 in a[Mesh.ARRAY_NORMAL]:
				bad += 0 if n.is_finite() and absf(n.length() - 1.0) < 0.05 else 1
			line += " %d trójkątów (złych normalnych %d)" % [(a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3, bad]
		print(line, " ", m.get_aabb().size)
	for v in 4:
		print("  zwis %d: %d trójkątów" % [v, New.cap_hang(v).get_faces().size() / 3])
	# Najniższy koniec zwisu nad ziemią: nie może wejść w kamerę.
	var low := INF
	var who := ""
	for g in _places:
		if g["bell"]:
			continue
		var frames_of: Array = [[New.frame(g), New.shape(g["kind"]), g["kind"] in New.SPECIES]]
		if not g["kind"] in New.SPECIES:
			for t in New.caps(g):
				frames_of.append([t * Transform3D(Basis.from_scale(Vector3.ONE / New.CAP), Vector3.ZERO), New.cap_hang(g["variant"]), true])
		for f: Array in frames_of:
			if not f[2]:
				continue
			var m: ArrayMesh = f[1]
			var pts: PackedVector3Array = m.surface_get_arrays(m.get_surface_count() - 1)[Mesh.ARRAY_VERTEX]
			for i in range(0, pts.size(), 5):
				var p: Vector3 = f[0] * pts[i]
				var gap := p.y - terrain.mesh_height_at(p.x, p.z)
				if gap < low:
					low = gap
					who = g["kind"]
	print("  najniższy zwis %.1f m nad ziemią (%s)" % [low, who])


func _use(new: bool) -> void:
	_new.visible = new
	(level.get_node("Level/Mushrooms/NewGiants") as Node3D).visible = not new


func _view_of(id: String) -> void:
	_use(not id.ends_with("_old"))
	var plain := id.trim_suffix("_old")
	var time := "night" if plain.ends_with("_night") else "day"
	cam.cull_mask = 0xFFFFF
	cam.environment = null
	match plain.trim_suffix("_night"):
		"forms1":
			await _line_up(["old", "arc", "wave"], false)
		"forms2":
			await _line_up(["lean", "twins", "fork"], false)
		"species":
			await _line_up(["old"] + New.SPECIES, false)
		"black":
			await _line_up(["old"] + New.FORMS, true)
		"black_species":
			await _line_up(["old"] + New.SPECIES, true)
		"under":
			await _near("wave", time, 11.0, 17.0, 78.0)
		"hang":
			await _near("arc", time, 17.0, 23.0, 52.0)
		"arc", "twins", "fork", "trumpet", "tiers", "stilts":
			await _near(plain.trim_suffix("_night"), time, 30.0, 10.0, 74.0)
		var other:
			await show_view(other, time, 3.0)
	hud.visible = false
	await seconds(1.5)
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.save_png(_out.path_join("giants2_%s.png" % id))
	if is_instance_valid(_row):
		_row.queue_free()
		_row = null


## Farmer stoi pod olbrzymem danego rodzaju, kamera za nim. Miejsce, z którego nic go nie zasłania.
func _near(kind: String, time: String, far: float, aim: float, fov: float) -> void:
	await show_view("ref", time, 0.3)
	var best := {}
	var best_dir := Vector3.ZERO
	var top := -INF
	for g in _places:
		if g["bell"] or g["kind"] != kind:
			continue
		var base: Vector3 = g["base"]
		if not _open_ground(Vector2(base.x, base.z)):
			continue
		for k in 16:
			var d := Vector3(cos(k * TAU / 16.0), 0, sin(k * TAU / 16.0))
			var eye := base + d * far
			if absf(eye.x) > 130.0 or absf(eye.z) > 130.0 or not _open_ground(Vector2(eye.x, eye.z)):
				continue
			var score := -absf(terrain.mesh_height_at(eye.x, eye.z) - base.y)
			for other in _places:
				if other == g:
					continue
				var q: Vector3 = other["base"] - base
				q.y = 0.0
				if q.distance_to(d * clampf(q.dot(d), 0.0, far + 3.0)) < (8.5 if not other["bell"] else 4.5):
					score -= 12.0
			for p in _tall:
				if Vector2(p.x - eye.x, p.z - eye.z).length() < 4.5:
					score -= 15.0
				elif Vector2(p.x - eye.x + d.x * 5.0, p.z - eye.z + d.z * 5.0).length() < 3.5:
					score -= 5.0
			if score > top:
				top = score
				best = g
				best_dir = d
	if best.is_empty():
		push_warning("Brak miejsca dla %s" % kind)
		return
	var base: Vector3 = best["base"]
	var side := best_dir.cross(Vector3.UP)
	var man := base + best_dir * (far - 6.0) + side * 1.8
	player.global_position = terrain.surface_point(man.x, man.z) + Vector3(0, 0.05, 0)
	(player.get_node("Visual") as Node3D).rotation.y = atan2(best_dir.x, best_dir.z)
	cam.fov = fov
	var eye := base + best_dir * far
	cam.look_at_from_position(terrain.surface_point(eye.x, eye.z) + Vector3(0, 2.2, 0), base + Vector3(0, aim, 0))
	cam.current = true
	await seconds(1.5)


## Rząd olbrzymów wzorcowej wielkości, z wysokości oczu gracza. Pierwszy z lewej jest dzisiejszy.
func _line_up(kinds: Array, ink: bool) -> void:
	await show_view("ref", "day", 0.2)
	_row = Node3D.new()
	add_child(_row)
	_row.position = Vector3(0, 400, 0)
	var gap := 31.0
	for i in kinds.size():
		var g := {"base": Vector3((i - (kinds.size() - 1) * 0.5) * gap, 0, 0), "up": Vector3.UP, "height": New.H, "radius": New.CAP, "stem": New.R, "spin": 0.0, "bell": false,
			"variant": {"arc": 1, "wave": 2, "lean": 3, "twins": 0, "fork": 1}.get(kinds[i], 0), "kind": kinds[i]}
		var parts := []
		if kinds[i] == "old":
			var pair := Giants.transforms(g)
			parts = [[Giants.stem_mesh(false, 0), pair[0]], [Giants.cap_mesh(false, 0), pair[1]]]
		else:
			parts = [[New.shape(kinds[i]), New.frame(g)]]
			if not kinds[i] in New.SPECIES:
				for t in New.caps(g):
					parts.append([Giants.cap_mesh(false, g["variant"]), t])
					parts.append([New.cap_hang(g["variant"]), t * Transform3D(Basis.from_scale(Vector3.ONE / New.CAP), Vector3.ZERO)])
		for p: Array in parts:
			var mi := MeshInstance3D.new()
			mi.mesh = p[0]
			mi.transform = p[1]
			mi.layers = INK_LAYER
			if ink:
				var m := StandardMaterial3D.new()
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.albedo_color = Color.BLACK
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				mi.material_override = m
			_row.add_child(mi)
	var man := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	man.mesh = capsule
	man.layers = INK_LAYER
	man.position = Vector3(-(kinds.size() - 1) * 0.5 * gap + 6.0, 0.9, 6.0)
	_row.add_child(man)
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color(0.9, 0.9, 0.9) if ink else Color("6a56a8")
	cam.environment = plain
	cam.cull_mask = INK_LAYER
	cam.fov = 60.0
	var far := kinds.size() * gap * 0.5 / (tan(deg_to_rad(30.0)) * 16.0 / 9.0) + 4.0
	cam.look_at_from_position(Vector3(0, 401.7, far), Vector3(0, 414.0, 0))
	cam.current = true
	await seconds(0.3)


func _measure() -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for view: Array in [["start", "day"], ["glade", "day"], ["canyon", "day"], ["ref", "day"], ["creatures", "night"]]:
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
		print("czas karty %s %s: dzisiejsze olbrzymy %.2f, nowe %.2f, różnica %.2f ms" % [view[0], view[1], sum[false][1], sum[true][1], sum[true][1] - sum[false][1]])
