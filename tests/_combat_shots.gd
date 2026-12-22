extends Node
## Zrzuty areny walki: błysk trafienia i rozpad klatka po klatce (Rotling z lasu, Shardskipper ze Szczytów), widok areny,
## panel strojenia i bronie. Wypisuje też najdłuższą klatkę przy pierwszym i drugim rozpadzie (zacięcie od kompilacji shadera).
## Uruchom (z oknem):
##   Godot_v4.7.2-stable_win64.exe --path . --windowed --resolution 1600x900 res://tests/_combat_shots.tscn -- out=FOLDER
## Wynik domyślnie: art/source/sketches/combat_*.png. only=fx,arena,slash,scope

const LAB := preload("res://scenes/levels/combat_lab.tscn")

var _out := ProjectSettings.globalize_path("res://art/source/sketches")
var _only := PackedStringArray(["fx", "arena"])
var _cam: Camera3D
var _grabbed := {}
var lab: Node3D
var player: CombatPlayer
var weapons: CombatWeapons


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.substr(4)
			DirAccess.make_dir_recursive_absolute(_out)
		elif arg.begins_with("only="):
			_only = arg.substr(5).split(",")
	var saved := FileAccess.get_file_as_string(CombatTuning.SAVE) if FileAccess.file_exists(CombatTuning.SAVE) else ""
	lab = LAB.instantiate()
	add_child(lab)
	player = lab.get("player")
	weapons = lab.get("weapons")
	player.tuning.from_dict({})
	player.tuning.set_value("feel", &"feel", "hitstop", 0.0)
	lab.call("refresh")
	await _frames(40)
	if "fx" in _only:
		await _fx(&"rotling", "rotling", 2.6)
		await _fx(&"shardskipper", "shardskipper", 2.4)
	if "slash" in _only:
		await _slash()
	if "scope" in _only:
		await _scope()
	if "tells" in _only:
		await _tells()
	if "arena" in _only:
		await _arena()
	lab.queue_free()
	await _frames(3)
	if saved != "":
		var f := FileAccess.open(CombatTuning.SAVE, FileAccess.WRITE)
		f.store_string(saved)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CombatTuning.SAVE))
	get_tree().quit()


## Sekwencja 8 klatek: przed, błysk, gasnący błysk, rozpad.
func _fx(kind: StringName, title: String, distance: float) -> void:
	(lab.get_node("HUD") as CanvasLayer).visible = false
	player.global_position = Vector3(0, 0.05, 25)
	var at := Vector3(12, 0, -20)
	var hit_at := at + Vector3(0.2, 0.8, 0.4)
	_look(at + Vector3(0.6, 0.9, 1.0).normalized() * distance, at + Vector3(0, 0.6, 0))
	var e: ForestCreature
	# Najdłuższa klatka przy pierwszym rozpadzie (kompilacja shadera) i kolejnym.
	for n in 2:
		e = await _still(kind, at)
		weapons.hit(e, 500.0, hit_at, player.global_position)
		var worst := 0
		var last := Time.get_ticks_usec()
		for k in 40:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			worst = maxi(worst, now - last)
			last = now
		print("rozpad %s nr %d: najdłuższa klatka %.1f ms" % [title, n + 1, worst / 1000.0])
		await _wait(2.5)
	lab.call("clear")
	e = await _still(kind, at)
	await _frames(60)
	await _grab("%s_1" % title)
	HitFx.flash(e.get("_model"), 1.0)
	await get_tree().process_frame
	await _grab("%s_2" % title)
	await _wait(0.04)
	await _grab("%s_3" % title)
	await _wait(0.3)
	weapons.hit(e, 500.0, hit_at, player.global_position)
	for n in lab.get_node("Level").get_children():
		if n is Pickup:
			n.visible = false
	var start := Time.get_ticks_msec()
	var i := 4
	for t: int in [160, 380, 620, 880, 1250]:
		while Time.get_ticks_msec() - start < t:
			await get_tree().process_frame
		for n in lab.get_node("Level").get_children():
			if n is Pickup:
				n.visible = false
		await _grab("%s_%d" % [title, i])
		i += 1
	_save_grabbed()
	lab.call("clear")
	await _frames(3)


func _still(kind: StringName, at: Vector3) -> ForestCreature:
	var e: ForestCreature = lab.call("spawn", kind, at)
	e.set_physics_process(false)
	e.rotation.y = 0.5
	e.max_health = 100.0
	e.health = 100.0
	await _frames(10)
	return e


## Snajperka: widok bez lunety, luneta na ciele i na czułym punkcie, trafienie krytyczne.
func _scope() -> void:
	(lab.get_node("HUD") as CanvasLayer).visible = true
	if _cam:
		_cam.current = false
	player.camera.current = true
	lab.call("set_frozen", true)
	weapons.select(&"longshot")
	player.global_position = Vector3(0, 0.05, 12)
	var foes := {}
	for n in lab.get_node("Level").get_children():
		if n is TrainingDummy:
			n.queue_free()
	for spot: Array in [[&"rotling", Vector3(0.6, 0, -12)], [&"shardskipper", Vector3(-1.4, 0, -11)], [&"rimecat", Vector3(2.6, 0, -13)], [&"sporebat", Vector3(1.6, -2.2, -12)]]:
		foes[spot[0]] = lab.call("spawn", spot[0], spot[1])
		foes[spot[0]].max_health = 300.0
		foes[spot[0]].health = 300.0
	await _wait(1.0)
	for i in 3:
		_aim(Vector3(0.6, 0.8, -12))
		await _frames(3)
	await _grab("scope_1")
	weapons.hold_scope = true
	await _wait(0.5)
	for i in 4:
		_aim(Vector3(0.6, 1.5, -12))
		await _frames(3)
	await _grab("scope_2")
	for i in 4:
		_aim(HeadSpot.of(foes[&"rotling"]).global_position)
		await _frames(3)
	await _grab("scope_3")
	weapons.fire()
	await _wait(0.12)
	await _grab("scope_4")
	_save_grabbed()
	weapons.hold_scope = false


## Zamach sierpem z boku, co 0,07 s.
func _slash() -> void:
	(lab.get_node("HUD") as CanvasLayer).visible = false
	lab.call("set_frozen", true)
	weapons.select(&"sickle")
	player.global_position = Vector3(0, 0.05, 10)
	await _wait(0.8)
	for c in 2:
		_look(player.global_position + Vector3(2.6, 1.6, -1.2), player.global_position + Vector3(0, 0.9, -0.6))
		weapons.fire()
		for i in 4:
			await _wait(0.07)
			await _grab("slash_%d%d" % [c + 1, i + 1])
		await _wait(0.12)
	_save_grabbed()


## Zapowiedzi ataków (Clear Tells): początek, środek, tuż przed ciosem i skok; potem wrogowie w kolejce.
func _tells() -> void:
	weapons.select(&"pistol")
	player.tuning.rules = {&"tells": true, &"queue": true}
	player.global_position = Vector3(0, 0.05, 9)
	await _wait(0.3)
	_aim(Vector3(0, 0.6, 3))
	for kind: StringName in [&"rotling", &"shardskipper", &"rimecat", &"sporebat"]:
		lab.call("clear")
		await _frames(3)
		lab.call("spawn", kind, Vector3(0.9, 0.1, 7.8) if kind == &"rotling" else Vector3(1.2, 0.1, 4.6))
		var e := lab.call("spawned")[0] as ForestCreature
		if e is Sporebat:
			e.set("_timer", 0.3)
			e.set("_orbit", -PI * 0.4)
		elif e is Rimecat:
			e.set("_angle", -PI * 0.4)
			e.set("circle_radius", 5.0)
		var next := 0
		var marks := [0.25, 0.6, 0.9, 1.0]
		for i in 900:
			await get_tree().process_frame
			player.global_position = Vector3(0, 0.05, 9)
			if next < 4 and e.attack_tell() >= marks[next]:
				await _grab("tell_%s_%d" % [kind, next + 1])
				next += 1
			elif next >= 3 and e.attack_tell() < 0.0:
				break
	_save_grabbed()
	lab.call("clear")
	for i in 6:
		lab.call("spawn", &"rotling", Vector3(cos(i * 1.05) * 5.0, 0.1, 9.0 + sin(i * 1.05) * 5.0))
	var got := 0
	for i in 900:
		await get_tree().process_frame
		player.global_position = Vector3(0, 0.05, 9)
		if i % 40 == 39 and got < 4:
			got += 1
			await _grab("queue_%d" % got)
	_save_grabbed()
	lab.call("clear")


func _arena() -> void:
	(lab.get_node("HUD") as CanvasLayer).visible = true
	player.global_position = Vector3(0, 0.05, 9)
	if _cam:
		_cam.current = false
	player.camera.current = true
	lab.set("enemy_kind", &"mixed")
	lab.call("set_frozen", true)
	for spot: Array in [[&"rotling", Vector3(-2.5, 0, 2)], [&"shardskipper", Vector3(3, 0, 1)], [&"sporebat", Vector3(1, -2.0, 0)], [&"rimecat", Vector3(-5, 0, -1)]]:
		lab.call("spawn", spot[0], spot[1])
	await _wait(2.0)
	await _shot("arena")
	for id: StringName in [&"scatter", &"lance", &"arc", &"sickle"]:
		weapons.select(id)
		for e in lab.call("spawned"):
			e.health = 500.0
		if id == &"sickle":
			player.global_position = Vector3(-2.2, 0.05, 4.2)
			weapons.combo = 2
			weapons.set("_combo_time", 1.0)
		_aim(Vector3(-2.5, 0.7, 2) if id != &"arc" else Vector3(1, 1.8, 0))
		await _frames(6)
		weapons.charge = 1.0
		weapons.fire()
		await _wait(0.09)
		await _shot("weapon_%s" % id)
		await _wait(0.8)
	weapons.select(&"lobber")
	weapons.blast(Vector3(3, 0.3, 1), 3.0, 5.0, Color(0.65, 1.0, 0.35))
	await _wait(0.15)
	await _shot("weapon_lobber")
	player.tuning.rules = {&"harvest": true, &"stagger": true}
	lab.get_node("HUD").call("toggle_panel")
	await _wait(0.3)
	await _shot("panel")


func _aim(at: Vector3) -> void:
	var pivot := player.get_node("CameraPivot") as Node3D
	var d := at - player.camera.global_position
	pivot.rotation.y = atan2(-d.x, -d.z)
	(pivot.get_node("CameraPitch") as Node3D).rotation.x = atan2(d.y, Vector2(d.x, d.z).length())


func _look(from: Vector3, at: Vector3) -> void:
	if _cam == null:
		_cam = Camera3D.new()
		_cam.fov = 45.0
		add_child(_cam)
	_cam.current = true
	_cam.look_at_from_position(from, at)


## Klatka do pamięci (zapis PNG trwa ok. 0,1 s i zjadłby krótki błysk).
func _grab(title: String) -> void:
	await RenderingServer.frame_post_draw
	_grabbed[title] = get_viewport().get_texture().get_image()


func _save_grabbed() -> void:
	for title: String in _grabbed:
		(_grabbed[title] as Image).save_png(_out.path_join("combat_%s.png" % title))
	_grabbed.clear()


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join("combat_%s.png" % title))
	print("shot ", title)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
