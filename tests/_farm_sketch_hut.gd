extends "res://tests/_farm_sketch_ground.gd"
## SZKIC (krok 4a farmy): nowa chatka na farmie z nową ziemią i trawą B, dzień i noc. Gra bez zmian.
##   Godot ... --fixed-fps 60 res://tests/_farm_sketch_hut.tscn -- look=new out=FOLDER
## Po "--": only=ref,front,night,side,black,old (kadry), measure (czas karty: stara i nowa chatka).

## Kadr: kamera, cel, farmer, pole widzenia, pora.
var SHOT_LIST := {
	"ref": [Vector3(2.5, 2.75, 16.5), Vector3(-0.91, 2.75, 0.45), Vector2(-0.1, 10.4), 54.0, "day"],
	"front": [Vector3(-3.6, 2.3, 7.6), Vector3(-8.0, 2.5, -2.0), Vector2(-4.0, 1.2), 54.0, "day"],
	"side": [Vector3(0.6, 2.2, -1.2), Vector3(-7.6, 2.4, -2.6), Vector2(-3.6, -1.6), 54.0, "day"],
	"night": [Vector3(-3.6, 2.3, 7.6), Vector3(-8.0, 2.5, -2.0), Vector2(-4.0, 1.2), 54.0, "night"],
	"nightref": [Vector3(2.5, 2.75, 16.5), Vector3(-0.91, 2.75, 0.45), Vector2(-0.1, 10.4), 54.0, "night"],
	"nightside": [Vector3(0.6, 2.2, -1.2), Vector3(-7.6, 2.4, -2.6), Vector2(-3.6, -1.6), 54.0, "night"],
}

var _hut: Node3D
var _old_hut: Node3D


func _run() -> void:
	await prepare()
	_out = args.get("out", ProjectSettings.globalize_path("user://farm_sketch"))
	DirAccess.make_dir_recursive_absolute(_out)
	await open_farm(true)
	var tractor := level.get("tractor") as Node3D
	tractor.process_mode = Node.PROCESS_MODE_DISABLED
	tractor.visible = false
	tractor.global_position = Vector3(0, -60, 0)
	farm.logs()[0].global_position = Vector3(-13.0, 0, 4.5)
	farm.paddies()[0].global_position = Vector3(-6.6, 0, 6.6)
	for i in 2:
		farm.docks()[i].global_position = Vector3(-4.2, 0, -5.2 - i * 2.2)
		farm.docks()[i].drone.global_position = farm.docks()[i].landing_point()
	(player.find_children("*", "PlayerInteraction", true, false)[0] as Node).process_mode = Node.PROCESS_MODE_DISABLED  # bez żółtej obwódki
	await frames(3)
	_build()
	if args.has("measure"):
		await _measure()
	if args.get("only", "") != "none":
		for id: String in String(args.get("only", "ref,front,side,night,nightref,nightside,old,black")).split(","):
			if id == "black":
				await _black()
			elif id == "old":
				_swap(false)
				await _view("front")
				_shot("old")
				_swap(true)
			else:
				await _view(id)
				_shot(id)
	await close()
	get_tree().quit()


func _build() -> void:
	_old_hut = level.get_node("Valley/Hut") as Node3D
	_hut = _old_hut.get_node("FarmModel") as Node3D  # chatka jest już w grze (FarmLook) i sama zapala światła
	_swap(true)


func _set_night(_night: float) -> void:
	pass


## Co widać na czarnej sylwetce.
func _models() -> Array[Node]:
	return [_hut, player]


func _swap(new: bool) -> void:
	(_old_hut.get_node("Model") as Node3D).visible = not new
	(_old_hut.get_node("LampLight") as Node3D).visible = not new
	_hut.visible = new


func _view(id: String) -> void:
	var s: Array = SHOT_LIST[id]
	await show_view("ref", s[4])
	_set_night(GameState.night_amount(TIMES[s[4]]))
	var at: Vector2 = s[2]
	player.global_position = Vector3(at.x, 0.05, at.y)
	cam.fov = s[3]
	cam.look_at_from_position(s[0], s[1])
	await frames(150 if s[4] == "night" else 40)  # nocą czekamy, aż zgaśnie fala od przestawienia farmera


## Czarna plama: tylko chatka i farmer na jasnym tle.
func _black() -> void:
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color.BLACK
	for node: Node in _models():
		for g: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false):
			g.layers = 1 << 18
			g.material_override = ink
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color(0.9, 0.9, 0.9)
	for id: String in ["front", "back" if SHOT_LIST.has("back") else "side"]:
		await _view(id)
		cam.cull_mask = 1 << 18
		cam.environment = plain
		await frames(5)
		_shot("black_" + id)


func _measure() -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for id: String in ["front", "night"]:
		await _view(id)
		var row := []
		# Na przemian, żeby nagrzewanie karty nie zmieniło porównania.
		for new: bool in [false, true, false, true]:
			_swap(new)
			await frames(25)
			var times: Array[float] = []
			for i in 80:
				await get_tree().process_frame
				times.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			times.sort()
			row.append("%s %.2f" % ["nowa" if new else "stara", times[40]])
		print("%s: %s ms" % [id, ", ".join(row)])
