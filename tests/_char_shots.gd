extends Node
## Etap 0 planu postaci (docs/Postacie_plan.md): arkusze do oceny wyglądu postaci.
##   lineup:   wszystkie postacie z gry obok farmera, w jednym neutralnym świetle, rzut prostokątny
##             z liniami co 0,5 m (art/source/sketches/chars_0_lineup_<arkusz>.png) i te same jako czarne
##             sylwetki (chars_1_silhouette_<arkusz>.png). Postacie budują się klasami z gry (te same skale
##             i doczepiane części co w grze), z wyłączonym przetwarzaniem. W konsoli spis (CENSUS):
##             wysokość, długość, szerokość, trójkąty, powierzchnie (wywołania rysowania), materiały, kości.
##   distance: stwory na Bagnach Mgieł i w Grzybowym Lesie w 5, 15 i 30 m od farmera, kamera gry,
##             dzień i noc (chars_2_<biom>_<pora>_<odległość>m.png).
## Uruchom (z oknem, nie headless):
##   Godot_v4.7.2-stable_win64.exe --path . --windowed --resolution 1920x1080 res://tests/_char_shots.tscn
## Argumenty po "--": lineup albo distance (domyślnie oba), sheets=meadow,forest,marsh,bosses.

const OUT := "res://art/source/sketches/chars_%s.png"
const MARSH := "res://scenes/levels/expedition_marsh.tscn"
const FOREST := "res://scenes/levels/expedition_mushroom.tscn"
const SHEETS := ["meadow", "forest", "marsh", "bosses"]
## Obrót postaci na arkuszu: 3/4, widać przód i bok.
const YAW := 0.75
const GAP := 0.7
## Wysokość jednego rzędu w pikselach i największa proporcja rzędu (szerokość / wysokość).
const ROW_PX := 1000
const ROW_ASPECT := 3.2
const MAX_WIDTH_PX := 6000
## Odległości od farmera w zrzutach z kamery gry.
const DISTANCES := [5.0, 15.0, 30.0]
## Części pomocnicze stworów (fale, pierścienie, cienie, dymki), których nie pokazujemy.
const HELPERS := ["_wake", "_ring", "_marker", "_gust_ring", "_orb", "_bubble", "_stars", "_zzz", "_health_label", "_shadow"]

var _black := StandardMaterial3D.new()


func _ready() -> void:
	_black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_black.albedo_color = Color(0.02, 0.02, 0.03)
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var sheets: Array = SHEETS
	for a in args:
		if a.begins_with("sheets="):
			sheets = Array(a.trim_prefix("sheets=").split(","))
	var both := not args.has("lineup") and not args.has("distance")
	GameState.save_path = "user://test_char_shots.json"
	GameState.new_game(4242)
	if both or args.has("lineup"):
		print("CENSUS | arkusz | postać | wys. m | dł. m | szer. m | trójkąty | powierzchnie | materiały | kości")
		for s: String in sheets:
			await _lineup(s)
	if both or args.has("distance"):
		await _distance("marsh")
		await _distance("forest")
	get_tree().quit()


# ------------------------------------------------------------------ postacie

func _specs(sheet: String) -> Array:
	var farmer := ["Farmer", _farmer]
	match sheet:
		"meadow":
			return [farmer,
				["Thornback", func() -> Node3D: return Creature.new()],
				["Muncher", _critter.bind(Critter.Kind.CHRUPIK)],
				["Pollenbug", _critter.bind(Critter.Kind.POLLENBUG)],
				["Lumimoth", _critter.bind(Critter.Kind.LUMIMOTH)],
				["Drifter", _critter.bind(Critter.Kind.DRIFTER)]]
		"forest":
			return [farmer,
				["Sporekin (trader)", _sporekin.bind(0, true)],
				["Sporekin", _sporekin.bind(0, false)],
				["Rot Thornback", func() -> Node3D: return RotThornback.new()],
				["Rotling", func() -> Node3D: return Rotling.new()],
				["Spore Tick", func() -> Node3D: return SporeTick.new()],
				["Sporebat", func() -> Node3D: return Sporebat.new()],
				["Lantern Moth", func() -> Node3D: return LanternMoth.new()],
				["Puffling", func() -> Node3D: return MiniPuff.new()]]
		"marsh":
			return [farmer,
				["Stilt Shoebill", func() -> Node3D: return StiltShoebill.new()],
				["Bog Basilisk", func() -> Node3D: return BogBasilisk.new()],
				["Puffer Frog", func() -> Node3D: return PufferFrog.new()],
				["Puffer Frog (inflated)", func() -> Node3D: return PufferFrog.new(), _show_puffed],
				["Razorwing", func() -> Node3D: return Razorwing.new()],
				["Leech", func() -> Node3D: return Leech.new()]]
		"bosses":
			return [farmer,
				["Rot Shepherd", func() -> Node3D: return RotShepherd.new()],
				["Bonepicker", func() -> Node3D: return Bonepicker.new()],
				["Bonepicker (flight)", func() -> Node3D: return Bonepicker.new(), _show_flight],
				["Hammer Cap", func() -> Node3D: return HammerCap.new()],
				["The Puffking", func() -> Node3D: return Puffking.new()],
				["Bogmaw Elder", func() -> Node3D: return BogmawElder.new()]]
	return [farmer]


func _farmer() -> Node3D:
	var root := Node3D.new()
	# Bez obrotu z player.tscn (tam model odwrócony do przodu postaci, -Z): na arkuszu przodem do kamery jak stwory.
	root.add_child((load("res://art/models/player.glb") as PackedScene).instantiate() as Node3D)
	return root


func _critter(kind: Critter.Kind) -> Node3D:
	var c := Critter.new()
	c.kind = kind
	return c


func _sporekin(variant: int, trader: bool) -> Node3D:
	var s := Sporekin.new()
	s.variant = variant
	s.trader = trader
	return s


## Nadęta żaba jak w grze tuż przed pęknięciem (model z materiałami bagna, skala z końca nadymania).
func _show_puffed(node: Node3D) -> void:
	(node.get("_calm") as Node3D).visible = false
	(node.get("_puffed") as Node3D).visible = true
	(node.get("_model") as Node3D).scale = Vector3.ONE * 1.1


func _show_flight(node: Node3D) -> void:
	(node.get("_fly") as Node3D).visible = true
	(node.get("_perch_model") as Node3D).visible = false


## Bez części pomocniczych, napisów, cząsteczek i świateł (neutralne światło arkusza); zawsze widoczne.
func _clean(node: Node3D) -> void:
	node.visible = true
	for prop: String in HELPERS:
		var v = node.get(prop)
		if v is Node3D:
			(v as Node3D).visible = false
	for n in node.find_children("*", "Label3D", true, false) + node.find_children("*", "GPUParticles3D", true, false) \
			+ node.find_children("*", "CPUParticles3D", true, false) + node.find_children("*", "Light3D", true, false):
		(n as Node3D).visible = false


## Szkielet w pozie spoczynkowej z animacji (Idle, a bez niej pierwsza z listy), bez przetwarzania.
func _pose(node: Node) -> void:
	for n in node.find_children("*", "AnimationPlayer", true, false):
		var ap := n as AnimationPlayer
		var list := ap.get_animation_list()
		if list.is_empty():
			continue
		var anim: StringName = &"Idle" if ap.has_animation(&"Idle") else StringName(list[0])
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		ap.play(anim)
		ap.advance(0.7)


func _meshes(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for n in node.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh and mi.is_visible_in_tree():
			out.append(mi)
	return out


func _bounds(node: Node) -> AABB:
	var box := AABB()
	var first := true
	for mi in _meshes(node):
		var b := mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _census(sheet: String, title: String, node: Node3D, box: AABB) -> void:
	var tris := 0
	var surfaces := 0
	var mats := {}
	for mi in _meshes(node):
		tris += mi.mesh.get_faces().size() / 3
		surfaces += mi.mesh.get_surface_count()
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if m:
				mats[m] = true
	var bones := 0
	for sk in node.find_children("*", "Skeleton3D", true, false):
		bones += (sk as Skeleton3D).get_bone_count()
	print("CENSUS | %s | %s | %.2f | %.2f | %.2f | %d | %d | %d | %d" % [sheet, title, box.size.y, box.size.z, box.size.x, tris, surfaces, mats.size(), bones])


# ------------------------------------------------------------------ arkusz line-up

func _lineup(sheet: String) -> void:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	vp.size = Vector2i(1600, ROW_PX)
	add_child(vp)
	var stage := Node3D.new()
	vp.add_child(stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.58, 0.62, 0.68)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.8, 0.88)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	stage.add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-40.0), deg_to_rad(-35.0), 0.0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	stage.add_child(sun)
	var back := DirectionalLight3D.new()  # słabe światło zza postaci: czytelny brzeg sylwetki
	back.rotation = Vector3(deg_to_rad(-20.0), deg_to_rad(160.0), 0.0)
	back.light_energy = 0.35
	stage.add_child(back)

	# Postacie obrócone do 3/4; potem podział na rzędy (proporcje arkusza do ok. 3:1 na rząd),
	# każdy kolejny rząd zaczyna się od farmera (skala obok).
	var items: Array[Array] = []
	var top := 0.0
	var total := 0.0
	for spec: Array in _specs(sheet):
		var node := _spawn(stage, spec, sheet)
		var box := _bounds(node)
		items.append([spec[0], node, box])
		top = maxf(top, box.size.y)
		total += box.size.x + GAP
	var label_h := clampf((top + 1.0) * 0.035, 0.07, 0.5)
	var row_pitch := top + label_h * 6.5
	var rows := clampi(ceili(total / (ROW_ASPECT * row_pitch)), 1, 3)
	var target := total / rows
	var layout: Array[Array] = [[]]
	var run := 0.0
	for it: Array in items:
		var w: float = (it[2] as AABB).size.x + GAP
		if run + w * 0.5 > target and not layout[-1].is_empty() and layout.size() < rows:
			var farmer := _spawn(stage, ["Farmer", _farmer], "")
			layout.append([["Farmer", farmer, _bounds(farmer)]])
			run = (layout[-1][0][2] as AABB).size.x + GAP
		layout[-1].append(it)
		run += w
	var width := 0.0
	var placed: Array[Array] = []
	for r in layout.size():
		var y0 := -r * row_pitch
		var x := 0.0
		for it: Array in layout[r]:
			var node := it[1] as Node3D
			var box := it[2] as AABB
			node.global_position += Vector3(x - box.position.x, y0 - box.position.y, -(box.position.z + box.size.z * 0.5))
			placed.append([it[0], x + box.size.x * 0.5, y0, box.size.y])
			x += box.size.x + GAP
		width = maxf(width, x - GAP)

	# Miarka: linie co 0,5 m (pełne metry ciemniejsze), podpisy po lewej, nazwy i wysokości pod postaciami.
	var bottom := -(layout.size() - 1) * row_pitch - label_h * 3.4
	var up := top + label_h * 2.0
	var cam_size := up - bottom
	var px_per_m := ROW_PX / row_pitch
	var minor := _line_material(Color(0.47, 0.5, 0.56))
	var major := _line_material(Color(0.36, 0.38, 0.44))
	var left := -label_h * 6.0
	var right := width + 0.3
	for r in layout.size():
		var y0 := -r * row_pitch
		var h := 0.0
		while h <= top + 0.01:
			var whole := is_equal_approx(fmod(h, 1.0), 0.0)
			_line(stage, Vector3(left, y0 + h, -14.0), right - left, (3.0 if h == 0.0 else (2.0 if whole else 1.0)) / px_per_m,
					major if whole else minor)
			if whole and (h > 0.0 or top < 1.0):
				_label(stage, "%d m" % int(h), Vector3(left + label_h * 1.8, y0 + h + label_h * 0.6, -13.0), label_h)
			h += 0.5
	for p: Array in placed:
		_label(stage, "%s\n%.1f m" % [p[0], p[3]], Vector3(p[1], p[2] - label_h * 1.6, 2.0), label_h)

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = cam_size
	var view_w := right - left
	cam.position = Vector3((left + right) * 0.5, (up + bottom) * 0.5, 30.0)
	cam.far = 200.0
	stage.add_child(cam)
	cam.make_current()
	var h_px := int(px_per_m * cam_size)
	var w_px := int(px_per_m * view_w)
	if w_px > MAX_WIDTH_PX:
		h_px = int(h_px * float(MAX_WIDTH_PX) / w_px)
		w_px = MAX_WIDTH_PX
	vp.size = Vector2i(w_px, h_px)

	await _frames(12)
	vp.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT % ("0_lineup_" + sheet)))
	# Sylwetki: te same postacie czarne na jasnym tle.
	env.background_color = Color(0.94, 0.94, 0.92)
	env.glow_enabled = false
	minor.albedo_color = Color(0.82, 0.83, 0.85)
	major.albedo_color = Color(0.7, 0.71, 0.74)
	for p in stage.get_children():
		if p is Node3D and not (p is Camera3D or p is Light3D or p is Label3D):
			for mi in _meshes(p):
				if mi.get_parent() != stage:
					mi.material_override = _black
	await _frames(8)
	vp.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT % ("1_silhouette_" + sheet)))
	print("arkusz %s: %d x %d px, %.0f px/m" % [sheet, w_px, h_px, h_px / cam_size])
	vp.queue_free()
	await _frames(2)


## Postać z opisu [nazwa, konstruktor, (po zbudowaniu)]: bez przetwarzania, w pozie, wpis w spisie, obrót 3/4.
func _spawn(stage: Node3D, spec: Array, sheet: String) -> Node3D:
	var node: Node3D = (spec[1] as Callable).call()
	node.process_mode = Node.PROCESS_MODE_DISABLED
	stage.add_child(node)
	_clean(node)
	if spec.size() > 2:
		(spec[2] as Callable).call(node)
	_pose(node)
	if sheet != "":
		_census(sheet, spec[0], node, _bounds(node))
	node.rotation.y += YAW
	return node


func _line_material(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m


func _line(parent: Node3D, from: Vector3, length: float, thickness: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(length, thickness, 0.01)
	mi.mesh = box
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = from + Vector3(length * 0.5, 0, 0)
	parent.add_child(mi)


func _label(parent: Node3D, text: String, at: Vector3, height: float) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 48
	l.outline_size = 10
	l.pixel_size = height / 48.0
	l.modulate = Color(0.08, 0.08, 0.1)
	l.outline_modulate = Color(1, 1, 1, 0.55)
	l.shaded = false
	l.position = at
	parent.add_child(l)


# ------------------------------------------------------------------ kamera gry z odległości

func _distance(biome: String) -> void:
	var level: Node3D
	var p: Vector3
	var look: Vector3
	var ground: Callable
	if biome == "marsh":
		GameState.new_game(4242)
		GameState.time_of_day = 0.45
		GameState.start_run({}, {"biome": &"marsh"})
		level = (load(MARSH) as PackedScene).instantiate()
		level.set("return_scene", "")
		(level.get_node("Level/Terrain") as MarshTerrain).terrain_seed = 4242
		add_child(level)
		await _frames(5)
		var terrain := level.get_node("Level/Terrain") as MarshTerrain
		var main: PackedVector2Array = terrain.channels[0]["points"]
		var pad := terrain.pad_center
		var near := _nearest(main, pad)
		var at := pad + (near - pad).normalized() * 6.0
		p = terrain.floor_point(at.x, at.y)
		look = Vector3(near.x, p.y, near.y)
		ground = func(gx: float, gz: float) -> float: return float(level.call("marsh_ground", gx, gz))
	else:
		GameState.new_game(777)
		GameState.time_of_day = 0.45
		GameState.start_run({}, {"biome": &"mushroom"})
		level = (load(FOREST) as PackedScene).instantiate()
		level.set("return_scene", "")
		add_child(level)
		await _frames(5)
		var terr := level.get_node("Level/Terrain") as ForestTerrain
		ground = func(gx: float, gz: float) -> float: return terr.surface_point(gx, gz).y
		var spot := _open_spot(Vector2(terr.pad_center), ground, 5)
		p = spot[0]
		look = spot[1]
	var day_night := level.get("day_night") as DayNight
	day_night.drive_clock = false
	if level.get("director"):
		(level.get("director") as Object).set("enabled", false)
	(level.get_node("HUD") as CanvasLayer).visible = false
	var player := level.get_node("Player") as Player
	player.input_enabled = false
	_hide_creatures()

	var specs: Array = [
		["Puffer Frog", func() -> Node3D: return PufferFrog.new(), 0.0],
		["Razorwing", func() -> Node3D: return Razorwing.new(), 1.6],
		["Stilt Shoebill", func() -> Node3D: return StiltShoebill.new(), 0.0],
		["Bog Basilisk", func() -> Node3D: return BogBasilisk.new(), 0.0],
	] if biome == "marsh" else [
		["Spore Tick", func() -> Node3D: return SporeTick.new(), 0.0],
		["Sporebat", func() -> Node3D: return Sporebat.new(), 1.8],
		["Rotling", func() -> Node3D: return Rotling.new(), 0.0],
		["Sporekin", _sporekin.bind(1, false), 0.0],
		["Rot Thornback", func() -> Node3D: return RotThornback.new(), 0.0],
	]
	var made: Array[Array] = []
	var parent := level.get_node("Level") as Node3D
	for spec: Array in specs:
		var n: Node3D = (spec[1] as Callable).call()
		n.process_mode = Node.PROCESS_MODE_DISABLED
		parent.add_child(n)
		_clean(n)
		_pose(n)
		made.append([n, spec[2]])
	var dir := Vector3(look.x - p.x, 0, look.z - p.z).normalized()
	var first := true
	for dist: float in DISTANCES:
		for i in made.size():
			var n := made[i][0] as Node3D
			var q := _slot(p, dir, i, made.size(), dist)
			n.global_position = Vector3(q.x, float(ground.call(q.x, q.z)) + float(made[i][1]), q.z)
			var to_p := p - q
			n.rotation.y = atan2(to_p.x, to_p.z) + 0.6
		for t: Array in [["day", 0.45], ["night", 0.93]]:
			GameState.time_of_day = t[1]
			day_night.apply(t[1])
			player.global_position = p + Vector3(0, 0.3, 0)
			player.velocity = Vector3.ZERO
			var yaw := atan2(-dir.x, -dir.z)
			(player.get_node("CameraPivot") as Node3D).rotation.y = yaw
			(player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(-8.0)
			(player.get_node("Visual") as Node3D).rotation.y = yaw
			await _frames(110 if first else 70)
			first = false
			var shot := "2_%s_%s_%dm" % [biome, t[0], int(dist)]
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT % shot))
			print("shot %s · %d kl./s · %s" % [shot, Engine.get_frames_per_second(), get_viewport().get_visible_rect().size])
	level.queue_free()
	await _frames(5)


## Miejsce i-tego z n stworów w odległości `dist` od farmera: łuk przed nim, ok. 3,4 m między stworami.
func _slot(p: Vector3, dir: Vector3, i: int, n: int, dist: float) -> Vector3:
	return p + dir.rotated(Vector3.UP, (i - (n - 1) * 0.5) * 3.4 / dist) * dist


## Otwarte miejsce do zrzutów: równy teren pod wszystkimi stworami we wszystkich odległościach i nic
## (pnie, skały) między kamerą a nimi. Losuje punkty i kierunki do 140 m od `center`, bierze najrówniejsze.
## Zwraca [miejsce farmera, punkt, w który patrzy].
func _open_spot(center: Vector2, ground: Callable, count: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var space := get_viewport().world_3d.direct_space_state
	var best: Array = []
	var best_score := INF
	for k in 400:
		var c := center + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(10.0, 140.0)
		var p := Vector3(c.x, float(ground.call(c.x, c.y)), c.y)
		var dir := Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)
		var eye := p - dir * 4.5 + Vector3(0, 2.2, 0)
		var score := 0.0
		for dist: float in DISTANCES:
			for i in count:
				var q := _slot(p, dir, i, count, dist)
				var h := float(ground.call(q.x, q.z))
				score += absf(h - p.y)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, Vector3(q.x, h + 0.7, q.z), 1))
				if not hit.is_empty():
					score += 50.0
		if score < best_score:
			best_score = score
			best = [p, p + dir * 30.0]
	print("miejsce zrzutów: %s, nierówność %.1f m" % [best[0], best_score])
	return best


## Stworzenia poziomu (czaple, wioska, boss) odsunięte pod ziemię, bez przetwarzania.
func _hide_creatures() -> void:
	for group: String in ["forest_creature", "creature", "critter", "sporekin", "shoebill", "hammer_cap", "lantern_moth", "leech"]:
		for node in get_tree().get_nodes_in_group(group):
			if node is Node3D:
				(node as Node3D).global_position += Vector3(0, -800, 0)
			node.process_mode = Node.PROCESS_MODE_DISABLED


func _nearest(points: PackedVector2Array, to: Vector2) -> Vector2:
	var best := points[0]
	for q in points:
		if q.distance_to(to) < best.distance_to(to):
			best = q
	return best


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
