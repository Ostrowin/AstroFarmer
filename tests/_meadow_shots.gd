extends Node
## Łąka: zrzuty i czas karty z tych samych miejsc, dzień i noc (kroki planu docs/Laka_nowy_styl_plan.md).
## Uruchom (z oknem, przy wolnej karcie, ok. 1 min):
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1920x1080 res://tests/_meadow_shots.tscn -- out=<folder>
## Po "--": out=FOLDER (zrzuty PNG), only=start,nora (kadry; bez tego wszystkie oprócz "drzewa"; "wstegi" = tuż pod największym drzewem, "skaly" = koral i skały, "znajdzki" = miejsce z wieloma znajdźkami), time=day|night, look=new|old (LandLook), level=1|2|all,
## tune=klucz:dzień:noc;... (próba wartości LandLook, np. tune=ambient:1.0:1.6;sun_energy:1.8:0.5), pal=klucz:kolor,... (nocna paleta),
## meadow=new (próba nowej ziemi, trawy i roślin z MeadowLook; razem z look=new), bare=1 (sama nowa ziemia i trawa, bez roślin i skał), hide=1 (bez farmera i stworzeń),
## walk=1 (z only=wstegi: farmer przechodzi pod drzewem, 8 kolejnych zrzutów kurtyny ze wstęg).

const MEADOW := preload("res://scenes/levels/expedition_meadow.tscn")
const SEED := 4242
const TIMES := {"day": 0.42, "night": 0.93}
## Kadr -> [kamera, cel, farmer (x, z), poziom łąki]. Środek mapy jest taki sam przed zmniejszeniem i po nim.
const VIEWS := {
	"start": [Vector3(2.5, 3.0, 76), Vector3(0, 2.6, 30), Vector2(0, 66), 1],
	"nora": [Vector3(9, 3.0, -36), Vector3(0, 1.8, -62), Vector2(6, -43), 1],
	"zachod": [Vector3(20, 3.2, 14), Vector3(-90, 7.0, 6), Vector2(13, 13), 1],
	"brzeg": [Vector3(112, 3.2, 20), Vector3(230, 9.0, 0), Vector2(119, 18), 1],
	"gaj": [Vector3(-100, 3.4, -78), Vector3(-128, 9.0, -108), Vector2(-104, -83), 1],
	"filary": [Vector3(38, 3.2, -118), Vector3(48, 6.5, -148), Vector2(40, -124), 1],
	"koral": [Vector3(120, 3.2, -68), Vector3(146, 5.0, -84), Vector2(125, -71), 1],
	"krysztaly": [Vector3(126, 3.2, 30), Vector3(150, 4.5, 14), Vector2(131, 26), 1],
	"pedy": [Vector3(104, 3.2, 100), Vector3(126, 6.0, 118), Vector2(108, 104), 1],
	"parasole": [Vector3(-14, 3.2, 122), Vector3(8, 8.0, 150), Vector2(-10, 127), 1],
	"krater": [Vector3(-97.5, 3.6, 112), Vector3(-124, 4.2, 124), Vector2(-102.5, 114.5), 1],
	"krater_b": [Vector3(-115.5, 2.2, 123.5), Vector3(-126, 4.0, 124), Vector2(-117.8, 122.8), 1],
	"ziemia_a": [Vector3(6, 4.6, 58), Vector3(-6, 0.4, 36), Vector2(2.0, 49), 1],
	"ziemia_b": [Vector3(10, 5.0, -34), Vector3(0, 0.0, -54), Vector2(6.0, -43), 1],
	"ziemia_c": [Vector3(-8, 4.6, 122), Vector3(4, 0.0, 142), Vector2(-4, 130), 1],
	"ziemia_d": [Vector3(92, 1.9, 22), Vector3(100, 1.2, -4), Vector2(94, 15), 1],
	"drzewa": [Vector3(93, 4.5, 17), Vector3(93, 7.0, -20), Vector2(89.5, -15), 1],
	"luk": [Vector3(-118, 3.4, 14), Vector3(-200, 22.0, 6), Vector2(-125, 13), 1],
	"wstegi": [Vector3.ZERO, Vector3.ZERO, Vector2.ZERO, 1],  # kadry szukane w rozsiewie: _find_view
	"skaly": [Vector3.ZERO, Vector3.ZERO, Vector2.ZERO, 1],
	"znajdzki": [Vector3.ZERO, Vector3.ZERO, Vector2.ZERO, 1],
	"zrodlo": [Vector3(-42, 3.0, 9), Vector3(-54, 0.8, 0), Vector2(-49, 4), 2],
}

var _args := {}
var _cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		_args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var out: String = _args.get("out", "")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	GameState.save_path = "user://test_meadow_shots.json"
	GameState.new_game(SEED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_cam = Camera3D.new()
	_cam.far = 2000.0
	_cam.fov = 65.0
	add_child(_cam)
	var only: PackedStringArray = String(_args.get("only", "")).split(",", false)
	for level in [1, 2]:
		if String(_args.get("level", "all")) not in ["all", str(level)]:
			continue
		var names := VIEWS.keys().filter(func(v: String) -> bool: return VIEWS[v][3] == level and (v in only or (only.is_empty() and v != "drzewa")))
		if not names.is_empty():
			await _level(level, names, out)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	get_tree().quit()


func _level(level: int, names: Array, out: String) -> void:
	seed(SEED)
	GameState.runs_started = 0
	GameState.start_run({}, {"biome": &"meadow", "level": level})
	var t0 := Time.get_ticks_msec()
	MeadowLook.preview = _args.get("meadow", "") == "new"
	MeadowLook.lineup = "drzewa" in String(_args.get("only", ""))
	var md := MEADOW.instantiate()
	md.set("return_scene", "")
	add_child(md)
	if _args.get("meadow", "") == "new":
		var t1 := Time.get_ticks_msec()
		var look := md.get_node("MeadowLook") as MeadowLook
		print("wczytanie próby: %d ms, %s" % [Time.get_ticks_msec() - t1, look.counts])
		if _args.has("bare"):
			for node in look.get_children():
				if node is StaticBody3D and not node is MeadowCrater:
					(node as Node3D).visible = false
	await _frames(10)
	print("wczytanie poziomu %d: %d ms" % [level, Time.get_ticks_msec() - t0])
	(md.get_node("HUD") as CanvasLayer).visible = false
	var player := md.get_node("Player") as Player
	player.input_enabled = false
	player.set_physics_process(false)
	if _args.has("hide"):
		player.visible = false
	var dn := md.get("day_night") as DayNight
	dn.drive_clock = false
	_tune(dn.look)
	_cam.current = true
	for time: String in TIMES:
		if String(_args.get("time", time)) != time:
			continue
		GameState.time_of_day = TIMES[time]
		for view: String in names:
			var v: Array = VIEWS[view]
			if v[0] == v[1]:
				v = _find_view(md.get_node("MeadowLook"), view)
			_cam.look_at_from_position(v[0], v[1])
			player.global_position = Vector3(v[2].x, 0.05, v[2].y)
			(player.get_node("Visual") as Node3D).rotation.y = atan2(v[0].x - v[1].x, v[0].z - v[1].z)
			await _frames(70)
			if _args.has("walk"):
				var on := Vector2(v[1].x - v[0].x, v[1].z - v[0].z).normalized()
				for i in 241:
					var at: Vector2 = v[2] - on * 6.0 + on * i * 0.075
					player.global_position = Vector3(at.x, 0.05, at.y)
					_cam.position = Vector3(at.x - on.x * 4.4, 2.6, at.y - on.y * 4.4) + Vector3(-on.y, 0, on.x) * 0.5
					await _frames(1)
					if i % 30 == 15:
						get_viewport().get_texture().get_image().save_png(out.path_join("walk_%d_%s.png" % [i / 30, time]))
				continue
			if out != "":
				get_viewport().get_texture().get_image().save_png(out.path_join("%s_%s.png" % [view, time]))
				await _frames(8)
			var gpu: Array[float] = []
			var frame: Array[float] = []
			for i in 90:
				var t := Time.get_ticks_usec()
				await get_tree().process_frame
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
				frame.append((Time.get_ticks_usec() - t) / 1000.0)
			gpu.sort()
			frame.sort()
			print("%s %s: karta %.1f ms, klatka %.1f (95%% do %.1f), wywołania %d" % [view, time, gpu[45], frame[45], frame[85],
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	md.queue_free()
	await _frames(4)
	GameState.finish_run(false)


## Kadr z rozsiewu tej wyprawy. "wstegi": pod największym drzewem ze wstęgami, "skaly": koral, przy którym stoi najwięcej skał i drzew.
func _find_view(look: Node, view: String) -> Array:
	var bodies := look.get_children().filter(func(n: Node) -> bool: return n is StaticBody3D and not n is MeadowCrater)
	if view == "znajdzki":
		var things := look.get_parent().get_node("Level").get_children().filter(func(n: Node) -> bool: return n is Pickup or n is WildBush)
		var near := func(n: Node3D) -> int: return things.filter(func(m: Node3D) -> bool: return m.position.distance_to(n.position) < 14.0).size()
		things.sort_custom(func(a: Node3D, b: Node3D) -> bool: return near.call(a) > near.call(b))
		var p: Vector3 = things[0].position
		print("znajdzki: %d obok siebie przy %s" % [near.call(things[0]), p.round()])
		return [p + Vector3(9.0, 3.2, 2.0), p + Vector3(-3.0, 0.6, 0), Vector2(p.x + 5.0, p.z + 0.4)]
	var best: Node3D
	var most := -1.0
	for n: Node3D in bodies:
		var size: float = (n.get_children().filter(func(c: Node) -> bool: return c is MeshInstance3D)[0] as Node3D).scale.x
		var value := -1.0
		if view == "wstegi" and String(n.name).begins_with("Ribbon"):
			value = size
		elif view == "skaly" and String(n.name).begins_with("Coral"):
			value = 0.0
			for other: Node3D in bodies:
				var d := other.position.distance_to(n.position)
				if d < 14.0:
					value += 2.0 if String(other.name).begins_with("Boulder") or String(other.name).begins_with("Pillar") else 0.6
		if value > most:
			most = value
			best = n
	if best == null:
		return [Vector3(0, 3, 40), Vector3(0, 2, 20), Vector2(0, 35)]
	var at := Vector2(best.position.x, best.position.z)
	if view == "skaly":  # środek kadru między koralem a najbliższą skałą
		var rocks := bodies.filter(func(n: Node) -> bool: return String(n.name).begins_with("Boulder") or String(n.name).begins_with("Pillar"))
		rocks.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.position.distance_to(best.position) < b.position.distance_to(best.position))
		at = at.lerp(Vector2(rocks[0].position.x, rocks[0].position.z), 0.5)
	var away := Vector2(1, 0.12).normalized()  # z tyłu tarcza słońca
	var side := Vector2(-away.y, away.x)
	var eye := at + away * (9.5 if view == "wstegi" else 15.0) + side * 2.6
	var to := at - away * 6.0 + side * (2.6 if view == "wstegi" else 0.0)
	print("%s: %s przy %s" % [view, best.name, at.round()])
	return [Vector3(eye.x, 2.7, eye.y), Vector3(to.x, 1.8 if view == "wstegi" else 3.2, to.y), eye - away * 4.6 + side * 0.5]


## Próba innych wartości wyglądu bez zmiany LandLook.
func _tune(look: LandLook) -> void:
	if look == null or not look.is_new:
		return
	for e in String(_args.get("tune", "")).split(";", false):
		var p := e.split(":")
		look.overrides[p[0]] = [float(p[1]), float(p[2])] if p.size() > 2 else float(p[1])
	look.set_new(true)
	if _args.has("pal"):
		var colors: Dictionary = look.palette.duplicate(true)
		for e in String(_args["pal"]).split(",", false):
			colors["night"][e.get_slice(":", 0)] = Color(e.get_slice(":", 1))
		look.set_palette(look.land, colors)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
