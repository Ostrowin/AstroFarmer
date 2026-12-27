extends "res://tests/_farm_sketch_hut.gd"
## SZKIC (krok 6 farmy, partia 2): Mistbloom, Moonpetal, Glade Bloom, Cluster Shroom i szczeliny Boomshrooma. Partia 1 jest już w grze (CropLook).
##   Godot ... --fixed-fps 60 res://tests/_farm_sketch_crops.tscn -- look=new out=FOLDER
## Po "--": only=voidberry,line,loose_new,... (kadry), measure (czas karty: 60 upraw drugiej partii, starych i nowych).

const Crops := preload("res://tools/farm_models/crops.gd")
const IDS: Array[StringName] = [&"mistbloom", &"moonpetal", &"glade_bloom", &"cluster_shroom"]

## Kadry na dawnym polu: kamera patrzy na północ, rośliny w rzędzie z = -4,5, farmer dla skali.
const ROW := -5
const LINE := [Vector3(5.3, 1.8, 2.3), Vector3(5.3, 0.85, -4.5), Vector2(9.3, -4.7), 48.0]
const CLOSE := [Vector3(4.6, 1.5, -0.6), Vector3(4.75, 0.72, -4.5), Vector2(7.2, -5.2), 47.0]
const BOOM_CAM := [Vector3(4.3, 1.25, -1.9), Vector3(4.6, 0.6, -4.5), Vector2(6.4, -5.6), 45.0]
## Suche i podlane młode rośliny ok. 10 m od kamery.
const FAR_CAM := [Vector3(4.6, 2.9, 4.6), Vector3(4.6, 0.6, -5.5), Vector2(0.9, -4.6), 40.0]
const ALL: Array[StringName] = [&"mistbloom", &"moonpetal", &"glade_bloom", &"cluster_shroom", &"voidberry", &"crystal_bloom", &"snapper", &"boomshroom"]
const LOOSE_CAM := [Vector3(-0.9, 2.7, 4.9), Vector3(4.3, 0.55, -4.0), Vector2(0.7, 0.6), 58.0]
## Luzem w trawie: różne odległości i brak równych rzędów, tak jak sadzi gracz.
const LOOSE := [[2, 1, 0], [4, 0, 3], [6, 1, 1], [3, -2, 2], [5, -3, 0], [1, -4, 1], [7, -3, 3], [3, -6, 3], [6, -6, 2], [1, -8, 0], [4, -9, 1],
	[7, -10, 0], [2, -12, 2], [10, -1, 0], [9, -8, 1], [11, -5, 2]]

var _new := true
var _heat := -1.0  # Boomshroom ze szczelinami: 0 spokój, 1 tuż przed wybuchem
var _dressed: Array[Dictionary] = []


func _build() -> void:
	super()
	GameState.structures = []
	var tools := player.find_children("*", "PlayerInteraction", true, false)[0]
	(tools.get("_grid") as Node3D).visible = false
	(tools.get("_ghost") as Node3D).visible = false
	for id in IDS:
		print("%s: %s trójkątów" % [id, range(3).map(func(s: int) -> int: return Crops.triangles(id, s))])


func _run() -> void:
	SHOT_LIST = {}
	for id in IDS:
		SHOT_LIST[String(id)] = CLOSE + ["day"]
	for id: String in ["line", "golden", "giant", "glowing"]:
		SHOT_LIST[id] = LINE + ["day"]
	SHOT_LIST.merge({"line_night": LINE + ["night"], "glowing_night": LINE + ["night"], "line_old": LINE + ["day"]})
	for heat in 3:
		SHOT_LIST["boom_%d" % heat] = BOOM_CAM + ["day"]
		SHOT_LIST["boom_%d_night" % heat] = BOOM_CAM + ["night"]
	SHOT_LIST["moon_side"] = [Vector3(6.6, 1.2, -4.4), Vector3(4.5, 0.75, -4.5), Vector2(9.0, 0.0), 45.0, "day"]
	SHOT_LIST["first"] = FAR_CAM + ["day"]
	SHOT_LIST["first_night"] = FAR_CAM + ["night"]
	SHOT_LIST["far"] = FAR_CAM + ["day"]
	SHOT_LIST["far_night"] = FAR_CAM + ["night"]
	for id: String in ["loose_new", "loose_old"]:
		SHOT_LIST[id] = LOOSE_CAM + ["day"]
	SHOT_LIST["loose_night"] = LOOSE_CAM + ["night"]
	await super()


func _swap(new: bool) -> void:
	super(true)
	_new = new
	for d in _dressed:
		for n: Node3D in d["new"]:
			n.visible = new
		for n: Node3D in d["old"]:
			n.visible = not new


## `list`: [pole, gatunek, etap, podlana, mutacja].
func _plant(list: Array) -> void:
	GameState.farm = list.map(func(e: Array) -> Dictionary: return _entry(String(e[1]), e[0]).merged({"stage": e[2], "watered": e[3], "mutation": e[4]}))
	farm.load_from_state()
	_dressed.clear()
	farm.changed.emit()  # mapa zajętych pól: trawa
	var night := GameState.time_of_day > 0.8
	for plant in farm.plants():
		await get_tree().process_frame  # stan ziemi i opadanie z gry
		plant.set_process(false)  # Boomshroom odrzucałby farmera
		var hot := plant.data.id == &"boomshroom" and _heat >= 0.0
		if not plant.data.id in IDS and not hot:
			continue
		var phase := fposmod(plant.global_position.x * 0.37 + plant.global_position.z * 0.61, 1.0)
		var model := Crops.make(&"boomshroom_hot" if hot else plant.data.id, plant.stage, plant.mutation == &"giant")
		plant.add_child(model)
		if plant.mutation == &"giant":
			model.scale = Vector3.ONE * 1.2
		if plant.is_thirsty():
			for mi: MeshInstance3D in model.get_children():
				mi.set_instance_shader_parameter("dry", 1.0)
		for mi: MeshInstance3D in model.get_children():
			mi.set_instance_shader_parameter("phase", phase)
			mi.set_instance_shader_parameter("heat", maxf(_heat, 0.0))
			mi.set_instance_shader_parameter("ripe", 1.0 if plant.is_ripe() else 0.0)
			mi.set_instance_shader_parameter("golden", 1.0 if plant.mutation == &"golden" else 0.0)
			mi.set_instance_shader_parameter("glowing", 1.0 if plant.mutation == &"glowing" else 0.0)
			mi.set_instance_shader_parameter("claw_open", PlantVisuals.CLAW_OPEN if plant.is_ripe() else 0.0)
		if plant.mutation == &"glowing":
			model.add_child(Crops.motes(plant.data.accent_color))
		if plant.mutation == &"glowing" and night:
			var light := OmniLight3D.new()
			light.light_color = plant.data.accent_color.lightened(0.3)
			light.light_energy = 0.9
			light.omni_range = 2.4
			light.position.y = 0.8
			model.add_child(light)
		var soil := Crops.soil()
		plant.add_child(soil)
		soil.set_instance_shader_parameter("phase", phase)
		soil.set_instance_shader_parameter("wet", 1.0 if plant.watered or not plant.data.needs_water else 0.0)
		soil.set_instance_shader_parameter("cracks", 1.0 if plant.is_thirsty() else 0.0)
		soil.set_instance_shader_parameter("ripe", 1.0 if plant.is_ripe() else 0.0)
		_dressed.append({"new": [model, soil], "old": [plant.get("_model"), plant.get("_soil")]})
	_swap(_new)


func _view(id: String) -> void:
	_swap(not id.ends_with("old"))
	GameState.time_of_day = TIMES["night" if id.contains("night") else "day"]
	if id.begins_with("loose"):
		_heat = 0.45  # Boomshroom ze szczelinami także z daleka
		# loose_new, loose_old, loose_night: obie partie razem
		await _plant(LOOSE.map(func(e: Array) -> Array: return [Vector2i(e[0], e[1]), ALL[int(e[2]) + (4 if (int(e[0]) * 3 + int(e[1])) % 4 == 0 else 0)], 2 if (int(e[0]) + int(e[1])) % 3 else 1, int(e[0]) % 2 == 0, ""]))
		await super(id)
		return
	_heat = -1.0
	if id.begins_with("boom"):
		# Trzy razy ten sam grzyb: osobne kadry spokój, blisko, tuż przed wybuchem.
		_heat = {"0": 0.0, "1": 0.5, "2": 1.0}[id.get_slice("_", 1)]
		await _plant([[Vector2i(4, ROW), &"boomshroom", 2, false, ""]])
	elif id == "moon_side":
		await _plant([[Vector2i(4, ROW), &"moonpetal", 2, false, ""]])
	elif id.begins_with("first"):
		await _plant(range(8).map(func(i: int) -> Array: return [Vector2i(1 + i, -6 if i % 2 else -5), CropLook.IDS[i / 2], 1, i % 2 == 1, ""]))
	elif id.begins_with("far"):
		await _plant(range(8).map(func(i: int) -> Array: return [Vector2i(1 + i, -6 if i % 2 else -5), IDS[i / 2], 1, i % 2 == 1, ""]))
	elif StringName(id) in IDS:
		await _plant([[Vector2i(2, ROW), id, 0, false, ""], [Vector2i(3, ROW), id, 1, true, ""], [Vector2i(5, ROW), id, 2, false, ""]])
	else:
		var mutation := id.get_slice("_", 0) if not id.begins_with("line") else ""
		await _plant(range(4).map(func(i: int) -> Array: return [Vector2i([1, 3, 5, 7][i], ROW), IDS[i], 2, false, mutation]))
	await super(id)


func _models() -> Array[Node]:
	var out: Array[Node] = [player]
	for d in _dressed:
		out.append(d["new"][0])
	return out


func _black() -> void:
	SHOT_LIST["front"] = SHOT_LIST["line"]
	await _view("line")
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
	cam.cull_mask = 1 << 18
	cam.environment = plain
	await frames(5)
	_shot("black")


## 60 dojrzałych upraw tych czterech gatunków w tych samych polach, co w pomiarze farmy. Warianty na przemian.
func _measure() -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for time: String in ["day", "night"]:
		GameState.time_of_day = TIMES[time]
		await _plant(range(PLANTS).map(func(i: int) -> Array: return [Vector2i(1 + i % 5, -11 + i / 5), IDS[(i / 5) % 4], 2, true, ""]))
		await show_view("play", time)
		var sums := {}
		for lap in 4:
			for v: Array in [["stare", false], ["nowe", true]]:
				_swap(v[1])
				await frames(20)
				var times: Array[float] = []
				for i in 70:
					await get_tree().process_frame
					times.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
				times.sort()
				(sums.get_or_add(v[0], []) as Array).append(snappedf(times[35], 0.01))
		for key: String in sums:
			print("%s, %s: %s ms" % [time, key, sums[key]])
