extends Node
## Weepstalker w grze: zrzuty snu, wstawania, chodu, zamachu, ciosu, ogłuszenia i śmierci, z czasem karty.
## Uruchom (z oknem, przy wolnej karcie, ok. 40 s):
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1920x1080 res://tests/_weepstalker_shots.tscn -- out=<folder> look=new
## Po "--": keep=1 (nowe drzewa zostają, uczciwy pomiar walki), grove=1 (walka tuż przy malinowych wstęgach, razem z keep=1),
## tell=1 (do porównania: czerwone koło i żar z areny testowej, których na łące w grze nie ma), time=day|night, look=new|old, meadow=new (także części łąki, których autor jeszcze nie przyjął).

var _args := {}
var _cam: Camera3D
var _out := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		_args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	_out = _args.get("out", "user://")
	DirAccess.make_dir_recursive_absolute(_out)
	GameState.save_path = "user://test_weepstalker_shots.json"
	GameState.new_game(4242)
	seed(4242)
	GameState.start_run({}, {"biome": &"meadow", "level": 1})
	GameState.time_of_day = 0.93 if _args.get("time", "day") == "night" else 0.42
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var md := (load("res://scenes/levels/expedition_meadow.tscn") as PackedScene).instantiate()
	MeadowLook.preview = _args.get("meadow", "") == "new"
	md.set("return_scene", "")
	add_child(md)
	var level := md.get_node("Level") as Node3D
	if _args.get("look", "old") == "new" and not _args.has("keep"):
		var look := md.get_node("MeadowLook") as MeadowLook
		for n in look.get_children():  # nic nie zasłania kadru
			if n is StaticBody3D and Vector2(n.position.x, n.position.z).distance_to(Vector2(2, -40)) < 27.0:
				n.free()
	for n in level.get_children():
		if n is Creature:
			n.free()
	(md.get_node("HUD") as CanvasLayer).visible = false
	(md.get("day_night") as DayNight).drive_clock = false
	var player := md.get_node("Player") as Player
	player.input_enabled = false
	player.set_physics_process(false)
	var beast := Weepstalker.new()
	var grove := _args.has("grove")
	beast.position = Vector3(-41.0, 0.1, -47.5) if grove else Vector3(0, 0.1, -50)
	beast.den_position = beast.position
	level.add_child(beast)
	_cam = Camera3D.new()
	_cam.far = 2000.0
	_cam.fov = 65.0
	add_child(_cam)
	_cam.current = true
	player.global_position = Vector3(-29.4, 0.05, -37.4) if grove else Vector3(-3.2, 0.05, -39.5)
	if grove:
		_look(Vector3(-24.0, 3.0, -33.0), beast.position + Vector3(0, 3.6, 0))
	else:
		_look(Vector3(1.5, 3.0, -35.0), Vector3(0, 3.6, -50))
	await _wait(1.5)
	await _shot("1_sen")
	beast.take_hit(10.0)
	await _wait(0.65)
	await _shot("2_wstaje")
	await _wait(0.7)
	await _shot("3_idzie")
	var fight: Array[float] = []
	for i in 900:
		player.health = player.max_health
		_look(player.global_position + (player.global_position - beast.global_position).normalized() * 6.5 + Vector3(1.6, 2.4, 0), beast.global_position + Vector3(0, 3.6, 0))
		await get_tree().process_frame
		fight.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
		if beast.state == Creature.State.WINDUP and beast.get("_timer") < 0.3:
			break
	fight.sort()
	print("walka: karta %.1f ms (95%% do %.1f), %d klatek" % [fight[fight.size() / 2], fight[int(fight.size() * 0.95)], fight.size()])
	if _args.has("tell"):
		_arena_tell(level, beast, player.global_position)
	await _shot("4_zamach")
	await _player_view(player, beast, "4_zamach_gracz")
	for i in 60:
		await get_tree().process_frame
		if beast.get("_timer") < 0.05:
			break
	await _shot("5_cios")
	await _player_view(player, beast, "5_cios_gracz")
	await _wait(0.25)
	await _shot("5_po_ciosie")
	print("zdrowie farmera po ciosie: ", player.health)
	beast.stun(1.6)
	await _wait(0.8)
	await _shot("6_ogluszony")
	await _wait(1.6)
	_look(beast.global_position + Vector3(6.5, 2.6, 12.0), beast.global_position + Vector3(0, 3.4, 0))
	await _shot("7_ucieka")
	beast.take_hit(500.0)
	await _wait(1.3)
	await _shot("8_martwy")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	get_tree().quit()


func _arena_tell(level: Node3D, beast: Weepstalker, at: Vector3) -> void:
	HitFx.set_tell(beast.get("_model"), 0.8)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = AttackTells.RING_CODE
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 5.0
	var ring := MeshInstance3D.new()
	ring.mesh = plane
	ring.material_override = mat
	level.add_child(ring)
	ring.global_position = at + Vector3(0, 0.05, 0)
	ring.set_instance_shader_parameter(&"fill", 0.7)


## Ta sama, zatrzymana chwila z prawdziwej kamery gracza.
func _player_view(player: Player, beast: Weepstalker, label: String) -> void:
	var to := beast.global_position - player.global_position
	(player.get_node("CameraPivot") as Node3D).rotation.y = atan2(-to.x, -to.z)
	(player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = 0.0
	beast.process_mode = Node.PROCESS_MODE_DISABLED
	player.camera.current = true
	for i in 3:
		await get_tree().physics_frame
	await get_tree().process_frame
	await _shot(label)
	_cam.current = true
	beast.process_mode = Node.PROCESS_MODE_INHERIT


func _look(from: Vector3, to: Vector3) -> void:
	_cam.look_at_from_position(from, to)


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(label + ".png"))
	print("%s: karta %.1f ms" % [label, RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
