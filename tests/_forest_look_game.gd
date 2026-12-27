extends "res://tests/_forest_look_stage.gd"
## Nowy las w prawdziwej grze (look=new): zrzuty jaskiń i drogi do bossa oraz pomiar, także ze stworami, w walce i w burzy.
##   ./tests/_forest_look_run.ps1 game -Options look=new
## Po "--": out=FOLDER, only=way,cave_out,cave_room,cave_hall,hollow,hollow_end,none, measure, tag=nazwa, limit=sekundy.

const SHOTS := ["way", "cave_out", "cave_hall", "cave_room", "hollow", "hollow_end"]

var _out := "user://forest_look"
var _system: ForestCaveSystem


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await prepare(420.0)
	_out = ProjectSettings.globalize_path(args.get("out", _out))
	DirAccess.make_dir_recursive_absolute(_out)
	if not await open_forest():
		return
	_system = (level.get_node("Level/Caves") as ForestCaves).system
	if _system == null:
		fail("Uruchom z look=new")
		return
	while not _system.is_built():
		await frames(1)
	for id: String in String(args.get("only", ",".join(SHOTS))).split(","):
		if id == "none":
			break
		await _go(id, "day")
		await seconds(3.0)
		var image := get_viewport().get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		image.save_png(_out.path_join("game_%s%s.png" % [id, ("_" + args["tag"]) if args.has("tag") else ""]))
		print("zrzut ", id)
	print("Zrzuty: ", _out)
	if args.has("measure"):
		await _measure()
	finish()


## Farmer na miejscu, prawdziwa kamera gracza.
func _go(id: String, time: String) -> void:
	var a := Vector2(terrain.arena.x, terrain.arena.y)
	match id:
		"way":
			var best := Vector2.ZERO
			var least := INF
			for k in 48:
				var dir := Vector2.from_angle(TAU * k / 48.0)
				var at := a + dir * 40.0
				if maxf(absf(at.x), absf(at.y)) > terrain.half_size - 20.0 or not _open_ground(at):
					continue
				var here := terrain.surface_point(at.x, at.y)
				var score := 0.0 if _ray_clear(here + Vector3(dir.x * 5.0, 2.6, dir.y * 5.0), terrain.surface_point(a.x + dir.x * 20.0, a.y + dir.y * 20.0) + Vector3(0, 1, 0)) else 5.0
				score += absf(here.y - terrain.arena.w) * 0.2
				if score < least:
					least = score
					best = dir
			await _stand(a + best * 40.0, a, -14.0, time)
		"cave_out":
			await _in_cave(1, Vector2(-11.0, 0.0), Vector2(3.0, 0.0), 0.0, time)
		"cave_hall":
			var pts: Array = _plan(1)["halls"][1]["pts"]
			await _in_cave(1, pts[3], pts[5], -4.0, time)
		"cave_room":
			await _room(1, 1, time)
		"hollow":
			await _room(0, 1, time)
		"hollow_end":
			await _room(0, 3, time)
		_:
			await show_view(id, time, 1.0)


func _plan(i: int) -> Dictionary:
	return terrain.cave_plans[i]["plan"]


## U wylotu korytarza, twarzą w głąb komory.
func _room(i: int, room: int, time: String) -> void:
	var hall: Dictionary = {}
	for h: Dictionary in _plan(i)["halls"]:
		if h["to"] == room:
			hall = h
	var at: Vector2 = _plan(i)["rooms"][room]["at"]
	await _in_cave(i, (hall["pts"][-1] as Vector2).lerp(at, 0.2), at, -4.0, time)


func _in_cave(i: int, at: Vector2, to: Vector2, pitch: float, time: String) -> void:
	var x: Transform2D = terrain.cave_plans[i]["x"]
	await _stand(x * at, x * to, pitch, time)


func _stand(at: Vector2, to: Vector2, pitch: float, time: String) -> void:
	views["_here"] = _view(at, to, pitch, [time])
	await show_view("_here", time, 1.0)


# --- Pomiar -------------------------------------------------------------------------------------------

func _measure() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	for view: Array in [["start", "day"], ["glade", "day"], ["canyon", "day"], ["cave_room", "day"], ["hollow", "day"]]:
		await _go(view[0], view[1])
		await _time("%s, dzień" % view[0])
	await _go("cave_room", "day")
	_fight(8)
	await _time("komora zwykłej jaskini, 8 stworów w walce")
	await _go("hollow", "day")
	_fight(10)
	await _time("wielka sala Groty, 10 stworów w walce")
	await _go("start", "night")
	_fight(12)
	await _time("noc, 12 stworów w walce przy lądowisku")
	GameState.run.awakening = 100.0
	await seconds(4.0)
	_fight(12)
	await _time("burza nocą, 12 stworów w walce")
	GameState.run.awakening = 0.0


## Żywe stwory gonią farmera i atakują.
func _fight(count: int) -> void:
	for n in made:
		if is_instance_valid(n):
			n.queue_free()
	made.clear()
	for i in count:
		var c := SpawnDirector.make_creature(["rotling", "spore_tick", "sporebat", "rotling"][i % 4])
		c.guide = _system
		c.ground_height = terrain.mesh_height_at
		level.get_node("Level").add_child(c)
		var p := _system.free_point_near(player.global_position, 3.0, 9.0) if _system.inside(player.global_position) >= 0 else Vector3.INF
		if p == Vector3.INF:
			var off := Vector2.from_angle(TAU * i / count) * 7.0
			p = terrain.surface_point(player.global_position.x + off.x, player.global_position.z + off.y)
		c.global_position = p + Vector3(0, 0.6, 0)
		made.append(c)


func _time(label: String) -> void:
	var rid := get_viewport().get_viewport_rid()
	var gpu: Array[float] = []
	var whole: Array[float] = []
	await seconds(2.0)
	for i in 240:
		var from := Time.get_ticks_usec()
		await get_tree().process_frame
		_beat()
		player.heal(1000.0)
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		whole.append((Time.get_ticks_usec() - from) / 1000.0)
	gpu.sort()
	whole.sort()
	print("czas karty %s: %.2f ms (95%% do %.2f), cała klatka %.2f (95%% do %.2f)" % [label, gpu[120], gpu[228], whole[120], whole[228]])
