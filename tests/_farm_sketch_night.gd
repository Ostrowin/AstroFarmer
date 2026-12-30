extends "res://tests/_farm_sketch_hut.gd"
## Kadry i pomiar pór doby na farmie (krok 10, już w grze: FarmNight). Menu główne ma własne: _farm_menu.
##   Godot ... --fixed-fps 60 res://tests/_farm_sketch_night.tscn -- look=new out=FOLDER
## Po "--": only=MIEJSCE_PORA (home, lake, gate + morning, day, dusk, night), MIEJSCE_old (noc bez FarmNight),
## home_wave (kroki farmera), measure (karta nocą: bez FarmNight i z nią).

const CROPS := [[Vector2i(1, -5), &"voidberry"], [Vector2i(3, -7), &"honeybell"], [Vector2i(2, -9), &"moonpetal"], [Vector2i(5, -6), &"crystal_bloom"], [Vector2i(6, -9), &"voidberry"],
	[Vector2i(4, -10), &"mistbloom"], [Vector2i(7, -4), &"thermal_pepper"], [Vector2i(4, -3), &"glade_bloom"], [Vector2i(2, -2), &"snowglass_lily"], [Vector2i(6, -1), &"moonpetal"], [Vector2i(1, -11), &"heater_bloom"]]
const PLACE := {
	"home": [Vector3(2.5, 2.75, 16.5), Vector3(-0.91, 2.75, 0.45), Vector2(-0.1, 10.4), 54.0],
	"lake": [Vector3(11.0, 3.6, 49.0), Vector3(-6.0, 5.4, 110.0), Vector2(8.4, 56.0), 62.0],
	"gate": [Vector3(3.4, 2.3, -1.2), Vector3(0.6, 3.4, -14.0), Vector2(1.7, -5.2), 58.0],
}
const HOURS := {"morning": 0.268, "day": 0.42, "dusk": 0.752, "night": 0.93}

var _flora_mats: Array[ShaderMaterial] = []
var _grass_mats: Array[ShaderMaterial] = []


func _build() -> void:
	super()
	GameState.structures = []
	GameState.farm = CROPS.map(func(e: Array) -> Dictionary: return _entry(String(e[1]), e[0]).merged({"stage": 2, "watered": true, "mutation": ""}))
	farm.load_from_state()
	farm.changed.emit()
	var tools := player.find_children("*", "PlayerInteraction", true, false)[0]
	(tools.get("_grid") as Node3D).visible = false
	(tools.get("_ghost") as Node3D).visible = false
	for place: String in PLACE:
		for hour: String in HOURS:
			SHOT_LIST["%s_%s" % [place, hour]] = PLACE[place] + [hour]
		SHOT_LIST[place + "_old"] = PLACE[place] + ["night"]
	SHOT_LIST["home_wave"] = PLACE["home"] + ["night"]
	for mi: MeshInstance3D in level.get_node("Valley").find_children("Lod*", "MeshInstance3D", true, false) + level.get_node("Valley/FarmFlora/Hills").get_children():
		var m := mi.material_override as ShaderMaterial
		if m and not _flora_mats.has(m):
			_flora_mats.append(m)
	var look := level.get_node("FarmLook") as FarmLook
	_grass_mats = [look.get("_near_mat"), look.get("_far_mat")]


func _sketch_on(on: bool) -> void:
	for m in _flora_mats:
		m.set_shader_parameter("night_tips", 0.55 if on and not m.get_shader_parameter("lite") else 0.0)
		if (m.get_shader_parameter("breathe") as Vector2 if m.get_shader_parameter("breathe") != null else Vector2.ZERO).y > 0.0:
			m.set_shader_parameter("night_boost", 2.6 if on else 1.0)
	for m in _grass_mats:
		m.set_shader_parameter("night_tips", 1.25 if on else 0.0)
	(level.get_node("FarmLook").get("_ground_mat") as ShaderMaterial).set_shader_parameter("night_tips", 0.1 if on else 0.0)
	(level.get_node("Valley/FarmLake").get("_water") as ShaderMaterial).set_shader_parameter("night_shore", 0.32 if on else 0.0)
	level.get_node("FarmLook/FarmNight").visible = on
	(level.get_node("Valley/Bioluminescence") as Bioluminescence).set_air_hidden(on)


func _view(id: String) -> void:
	var s: Array = SHOT_LIST[id]
	await show_view("ref", "day")
	GameState.time_of_day = HOURS[s[4]]
	dn.apply(HOURS[s[4]])
	player.global_position = Vector3((s[2] as Vector2).x, 0.05, (s[2] as Vector2).y)
	cam.fov = s[3]
	cam.look_at_from_position(s[0], s[1])
	hud.visible = false
	_sketch_on(not id.ends_with("_old"))
	await frames(150 if s[4] == "night" else 40)
	if id.ends_with("wave"):  # kilka kroków farmera: pierścień i świecące ślady, tak jak w grze
		for i in 46:
			player.global_position += Vector3(0.0, 0.0, -0.07)
			await get_tree().process_frame
	_sketch_on(not id.ends_with("_old"))
	await frames(4)


func _measure() -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for id: String in ["home_night", "lake_night", "gate_night"]:
		await _view(id)
		var sums := {}
		for lap in 3:
			for on: bool in [false, true]:
				_sketch_on(on)
				await frames(10)
				var times: Array[float] = []
				for i in 45:
					await get_tree().process_frame
					times.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
				times.sort()
				(sums.get_or_add("nowa" if on else "stara", []) as Array).append(snappedf(times[22], 0.01))
		print("%s: %s ms" % [id, sums])
