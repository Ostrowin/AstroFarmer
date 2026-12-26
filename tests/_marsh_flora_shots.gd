extends Node
## Rośliny i drzewa nowego bagna (MarshFlora) z bliska: po jednym egzemplarzu z mapy, z farmerem obok dla skali.
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1280x720 --fixed-fps 60 res://tests/_marsh_flora_shots.tscn -- look=new shots=FOLDER [only=m_fan,m_mound]

const SEED := 4242
const KINDS := ["m_root_s", "m_root_m", "m_root_l", "m_gnarl", "m_stilt", "m_weep_s", "m_weep_l", "m_fan", "m_mound", "m_log", "m_curl", "m_bell", "m_bell_giant", "m_grass_tall", "m_reeds", "m_reeds_safe", "m_reeds_giant"]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	GameState.save_path = "user://test_marsh_flora.json"
	GameState.new_game(SEED)
	GameState.time_of_day = 0.45
	GameState.start_run({}, {"biome": &"marsh"})
	var marsh := (load("res://scenes/levels/expedition_marsh.tscn") as PackedScene).instantiate()
	marsh.set("return_scene", "")
	var terrain := marsh.get_node("Level/Terrain") as MarshTerrain
	terrain.terrain_seed = SEED
	add_child(marsh)
	await _frames(10)
	(marsh.get_node("HUD") as CanvasLayer).visible = false
	(marsh.get("day_night") as DayNight).drive_clock = false
	(marsh.get("director") as SpawnDirector).enabled = false
	var player := marsh.get_node("Player") as Player
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var cam := Camera3D.new()
	cam.fov = 60.0
	add_child(cam)
	cam.current = true
	var details := marsh.get_node("Level/Details") as MarshDetails
	for kind: String in (args["only"].split(",") if args.has("only") else PackedStringArray(KINDS)):
		var all: Array = []
		for list: Array in (details.get("_chunks")[kind] as Dictionary).values():
			all.append_array(list)
		var box := (MarshProps.mesh(kind)[0] as Mesh).get_aabb().size
		var best := Transform3D.IDENTITY
		var side := Vector3.ZERO
		var score := -INF
		var sun := (marsh.get_node("Sun") as DirectionalLight3D).basis.z
		for t: Transform3D in all.slice(0, 60):
			for turn: float in [0.7, -0.7, 1.4]:
				var d := Vector3(-sun.x, 0, -sun.z).normalized().rotated(Vector3.UP, turn)
				var tall := box.y * t.basis.get_scale().y
				var far := maxf(tall * 1.35, 3.0) + 1.5
				var free := 0.0
				for tr in details.trunks:
					var v := Vector2(tr.x - t.origin.x, tr.z - t.origin.z)
					if v.length() < 0.3:
						continue
					var c := Geometry2D.get_closest_point_to_segment(v, Vector2.ZERO, Vector2(d.x, d.z) * (far + 1.0))
					free -= maxf(0.0, tr.w + 1.5 - v.distance_to(c))
				if free > score:
					score = free
					best = t
					side = d * far
		var height := box.y * best.basis.get_scale().y
		var at := best.origin + side
		var ground := terrain.mesh_height_at(at.x, at.z)
		cam.look_at_from_position(Vector3(at.x, maxf(ground, 0.0) + 1.7, at.z), best.origin + Vector3(0, height * 0.42, 0))
		var by := best.origin + side.normalized().rotated(Vector3.UP, 0.9) * minf(maxf(box.x * 0.35, 1.2), 4.0)
		player.global_position = terrain.floor_point(by.x, by.z)
		await _frames(40)
		get_viewport().get_texture().get_image().save_png((args["shots"] as String).path_join(kind + ".png"))
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
