extends "res://tests/_farm_sketch_hut.gd"
## Kadry i pomiar maszyn farmy (krok 9, już w grze: MachineLook): dron, dok, kłoda z grzybami i pole ryżu.
##   Godot ... --fixed-fps 60 res://tests/_farm_sketch_machines.tscn -- look=new out=FOLDER
## Po "--": only=drone,fly,logs,rice,yard,... (z końcówką _old dzisiejsze, night noc), black, measure.

const MachineLook := preload("res://scripts/farm/machine_look.gd")
const ROW := -4.5

var _sets := {}      # nazwa zestawu -> [nowe, stare]
var _now := ""
var _spin: Array[Node3D] = []


func _build() -> void:
	super()
	GameState.structures = []
	GameState.farm = []
	for e: Array in [[Vector2i(1, -7), &"voidberry"], [Vector2i(2, -8), &"honeybell"], [Vector2i(4, -7), &"moonpetal"], [Vector2i(6, -9), &"voidberry"], [Vector2i(7, -7), &"thermal_pepper"]]:
		(GameState.farm as Array).append(_entry(String(e[1]), e[0]).merged({"stage": 2, "watered": true, "mutation": ""}))
	farm.load_from_state()
	farm.changed.emit()
	var tools := player.find_children("*", "PlayerInteraction", true, false)[0]
	(tools.get("_grid") as Node3D).visible = false
	(tools.get("_ghost") as Node3D).visible = false
	SHOT_LIST["drone"] = [Vector3(4.6, 1.5, -1.9), Vector3(4.25, 0.6, ROW), Vector2(6.0, -4.9), 42.0, "day"]
	SHOT_LIST["fly"] = [Vector3(3.9, 1.5, -0.4), Vector3(4.1, 1.35, ROW), Vector2(6.3, -5.0), 46.0, "day"]
	SHOT_LIST["logs"] = [Vector3(4.6, 2.2, 0.9), Vector3(4.6, 0.6, ROW), Vector2(9.2, -5.0), 48.0, "day"]
	SHOT_LIST["rice"] = [Vector3(4.6, 2.3, -0.2), Vector3(4.6, 0.35, ROW), Vector2(7.6, -5.2), 48.0, "day"]
	SHOT_LIST["yard"] = [Vector3(1.6, 2.7, 2.2), Vector3(5.0, 0.75, -4.4), Vector2(2.1, -2.0), 56.0, "day"]
	for id: String in ["drone", "fly", "logs", "rice", "yard"]:
		SHOT_LIST[id + "_old"] = SHOT_LIST[id]
		SHOT_LIST[id + "night"] = SHOT_LIST[id].slice(0, 4) + ["night"]
	_arrange("drone", [["dock", Vector3(3.6, 0, ROW), 0.35], ["drone", Vector3(3.6, 0.6, ROW), 0.35], ["dock", Vector3(4.95, 0, ROW - 0.5), -0.3]])
	_arrange("fly", [["dock", Vector3(3.0, 0, ROW - 0.8), 0.35], ["flying", Vector3(4.6, 1.95, ROW + 1.0), 2.7]])
	_arrange("logs", [["log0", Vector3(1.9, 0, ROW), 0.1], ["log1", Vector3(4.6, 0, ROW), -0.08], ["log3", Vector3(7.3, 0, ROW), 0.12]])
	_arrange("rice", [["rice0", Vector3(2.5, 0, ROW), 0.0], ["rice1", Vector3(4.6, 0, ROW), 0.0], ["rice2", Vector3(6.7, 0, ROW), 0.0]])
	_arrange("yard", [["dock", Vector3(3.5, 0, -2.5), 0.4], ["drone", Vector3(3.5, 0.6, -2.5), 0.4], ["flying", Vector3(4.5, 2.1, -4.6), 2.5], ["log3", Vector3(8.0, 0, -4.4), -0.35], ["rice2", Vector3(5.6, 0, -1.9), 0.0]])
	for id: String in ["drone", "dock", "log", "paddy"]:
		var one := MachineLook.build(id)
		print("Mesh %s: %d trójkątów, %d części" % [id, _triangles(one), one.get_child_count()])
		one.free()


func _arrange(id: String, list: Array) -> void:
	var fresh := Node3D.new()
	var old := Node3D.new()
	level.add_child(fresh)
	level.add_child(old)
	for e: Array in list:
		var a := _new_thing(e[0])
		var b := _old_thing(e[0])
		MachineLook.active = false  # kłoda i ryż wybierają model przy wejściu do sceny
		for pair: Array in [[a, fresh], [b, old]]:
			(pair[1] as Node3D).add_child(pair[0])
			(pair[0] as Node3D).position = e[1]
			(pair[0] as Node3D).rotation.y = e[2]
		MachineLook.active = true
	_sets[id] = [fresh, old]
	fresh.visible = false
	old.visible = false


func _new_thing(id: String) -> Node3D:
	if id == "dock":
		return MachineLook.build("dock")
	if id in ["drone", "flying"]:
		var drone := MachineLook.build("drone")
		if id == "flying":
			for i in 4:
				_spin.append(drone.get_node("Rotor%d" % i))
			drone.get_node("TankWater").scale.y = 0.6
			drone.rotation.x = 0.1
			drone.add_child(_spray())
		return drone
	if id.begins_with("log"):
		var log := MachineLook.build("log")
		for i in 3:
			(log.get_node("Mushroom%d" % i) as Node3D).visible = i < int(id.right(1))
		return log
	var paddy := MachineLook.build("paddy")
	for i in 3:
		(paddy.get_node("Rice%d" % i) as Node3D).visible = i == int(id.right(1))
	return paddy


func _triangles(node: Node3D) -> int:
	var sum := 0
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		sum += mi.mesh.surface_get_array_index_len(0) / 3
	return sum


func _old_thing(id: String) -> Node3D:
	if id == "dock":
		return DroneDock.MODEL.instantiate()
	if id in ["drone", "flying"]:
		var drone := WateringDrone.MODEL.instantiate() as Node3D
		if id == "flying":
			drone.add_child(_spray())
		return drone
	if id.begins_with("log"):
		var log := MushroomLog.new()
		log.mushrooms = int(id.right(1))
		return log
	var paddy := RicePaddy.new()
	paddy.stage = int(id.right(1))
	return paddy


## Stożek mgiełki z gry (WateringDrone), bez kropel.
func _spray() -> MeshInstance3D:
	var cone := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.03
	mesh.bottom_radius = 0.42
	mesh.height = 1.25
	mesh.cap_top = false
	mesh.cap_bottom = false
	cone.mesh = mesh
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.55, 0.85, 1.0, 0.22)
	cone.material_override = m
	cone.position.y = -1.25
	return cone


func _process(delta: float) -> void:
	for r in _spin:
		if is_instance_valid(r):
			r.rotate_y(9.0 * delta)


func _view(id: String) -> void:
	_now = "yard" if id in ["front", "side"] else id.trim_suffix("_old").trim_suffix("night")
	for key: String in _sets:
		(_sets[key][0] as Node3D).visible = key == _now and not id.ends_with("_old")
		(_sets[key][1] as Node3D).visible = key == _now and id.ends_with("_old")
	await super(id)


func _models() -> Array[Node]:
	return [_sets["yard"][0], player]


func _black() -> void:
	SHOT_LIST["front"] = SHOT_LIST["yard"]
	SHOT_LIST["side"] = SHOT_LIST["yard"]
	await super()


## Podwórze z maszynami, stare i nowe na przemian.
func _measure() -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for time: String in ["", "night"]:
		await _view("yard" + time)
		var sums := {}
		for lap in 3:
			for old in 2:
				(_sets["yard"][0] as Node3D).visible = old == 0
				(_sets["yard"][1] as Node3D).visible = old == 1
				await frames(12)
				var times: Array[float] = []
				for i in 50:
					await get_tree().process_frame
					times.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
				times.sort()
				(sums.get_or_add("dziś" if old else "nowe", []) as Array).append(snappedf(times[25], 0.01))
		print("yard%s: %s ms" % [time, sums])
