extends "res://tests/_forest_look_stage.gd"
## SZKIC (krok 5 lasu): nowe jaskinie z scripts/fx/forest_cave_gen.gd na osobnej scenie. Gra bez zmian.
##   ./tests/_forest_look_run.ps1 caves
## Kamera we wnętrzach to prawdziwa kamera gracza z kolizją, więc widać, czy mieści się w korytarzu.
## Światło jest tymczasowe, z kadru FO_M. Latarka zgaszona: świecą tylko pleśnie (i słabo powietrze Groty).
## Po "--": out=FOLDER, only=plan,entrance,room,hall,hollow,hollow_hall, seed=N, tag=nazwa, limit=sekundy.
## check: bez zrzutów (działa headless): przejścia, wysokości, kamera i liczby.

const Caves := preload("res://scripts/fx/forest_cave_gen.gd")
const Giants := preload("res://scripts/fx/forest_giants.gd")
const SHOTS := ["plan", "entrance", "room", "hall", "hollow", "hollow_hall"]
const PLAYER := preload("res://scenes/player/player.tscn")
const HAZE := Color("4c3486")
const GLOW := Color("9a7ae8")
const UP := Color("5a4a98")
const DOWN := Color("120a26")
const TINT := Color("8a70d8")
## Światło pada ukośnie na ścianę z wejściem.
const TOWARD := Vector3(-0.35, 0.8, -0.75)
## Tyle świateł pleśni naraz, bez cieni.
const MOLD_LIGHTS := 4

var _out := "user://forest_look"
var _caves := {}   # hollow -> {"rock", "node", "plan"}
var _sun: DirectionalLight3D
var _env: Environment


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await prepare(420.0)
	GameState.save_path = SAVE
	GameState.new_game(SEED)
	GameState.start_run({}, {"biome": &"mushroom", "seed": SEED})
	_out = ProjectSettings.globalize_path(args.get("out", _out))
	DirAccess.make_dir_recursive_absolute(_out)
	var base_seed := int(args.get("seed", "3"))
	for hollow: bool in [false, true]:
		_add_cave(base_seed, hollow)
		await frames(1)
	player = PLAYER.instantiate() as Player
	add_child(player)
	player.input_enabled = false
	player.set_physics_process(false)
	(player.get_node("Interaction") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if args.has("check"):
		await _check()
		await _check_job(base_seed)
		await _check_paths()
		finish()
		return
	_light()
	if args.has("measure"):
		await _measure()
	for id: String in String(args.get("only", ",".join(SHOTS))).split(","):
		if not SHOTS.has(id):
			fail("Nie ma ujęcia \"%s\". Są: %s" % [id, ", ".join(SHOTS)])
			return
		if id == "plan":
			for hollow: bool in _caves:
				_plan_image(hollow).save_png(_out.path_join("caves_plan_%s%s.png" % ["hollow" if hollow else "small", _tag()]))
			continue
		await _view_of(id)
		var image := get_viewport().get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		image.save_png(_out.path_join("caves_%s%s.png" % [id, _tag()]))
		image.convert(Image.FORMAT_L8)
		image.save_png(_out.path_join("caves_%s%s_grey.png" % [id, _tag()]))
		print("zrzut ", id)
	print("Zrzuty: ", _out)
	finish()


func _tag() -> String:
	return ("_" + args["tag"]) if args.has("tag") else ""


# --- Scena ------------------------------------------------------------------------------------

## Obie jaskinie stoją obok siebie, 400 m od siebie.
func _add_cave(base_seed: int, hollow: bool) -> void:
	var started := Time.get_ticks_msec()
	var plan := Caves.plan(base_seed + (100 if hollow else 0), hollow)
	var hills := FastNoiseLite.new()
	hills.seed = base_seed
	hills.frequency = 0.012
	Caves.set_floors(plan, func(q: Vector2) -> float: return hills.get_noise_2d(q.x, q.y) * 5.0)
	var rock := Caves.Rock.new(plan, base_seed + 7)
	var middle := Time.get_ticks_msec()
	var node := Caves.build(rock)
	node.position = Vector3(0, 0, 400.0 if hollow else 0.0)
	add_child(node)
	node.add_child(_ground(rock))
	_caves[hollow] = {"rock": rock, "node": node, "plan": plan}
	print("%s: pole %d ms, siatki %d ms, %d komór" % ["Grota" if hollow else "zwykła", middle - started, Time.get_ticks_msec() - middle, plan["rooms"].size()])


## Podłoga jaskini i ziemia wokół. W grze zrobi to teren.
func _ground(rock: Caves.Rock) -> StaticBody3D:
	var step := 1.0
	var x0 := -45.0
	var z0 := rock.lo.y - 20.0
	var nx := int(rock.lo.x + rock.nx * Caves.CELL + 20.0 - x0)
	var nz := int(rock.nz * Caves.CELL + 40.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tone := FastNoiseLite.new()
	tone.frequency = 0.06
	for z in nz + 1:
		for x in nx + 1:
			var q := Vector2(x0 + x * step, z0 + z * step)
			var k := smoothstep(-0.2, 0.25, tone.get_noise_2d(q.x, q.y))
			st.set_color(Color("1a1238").lerp(Color("352a60"), k))
			st.add_vertex(Vector3(q.x, rock.floor_at(q) + tone.get_noise_2d(q.x * 3.0, q.y * 3.0) * 0.12, q.y))
	for z in nz:
		for x in nx:
			var a := z * (nx + 1) + x
			for i: int in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]:
				st.add_index(i)
	st.generate_normals()
	var mesh := st.commit()
	var m := ShaderMaterial.new()
	m.shader = Caves.PAINT
	m.set_shader_parameter("paint_size", 6.0)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	body.add_child(mi)
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)
	return body


func _light() -> void:
	RenderingServer.global_shader_parameter_set(&"look_paint_tex", ImageTexture.create_from_image(LandLook.paint_image()))
	ShaderGlobals.set_night(0.0)
	_sun = DirectionalLight3D.new()
	_sun.light_color = Color("b8a0ff")
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 90.0
	add_child(_sun)
	_sun.look_at_from_position(Vector3.ZERO, -TOWARD)
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.fog_enabled = true
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_sky_affect = 0.0
	_env.glow_enabled = true
	_env.glow_intensity = 0.8
	_env.glow_hdr_threshold = 0.9
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	# Las wokół wejścia zwykłej jaskini.
	var rock: Caves.Rock = _caves[false]["rock"]
	var places: Array[Dictionary] = []
	for g: Array in [[Vector2(-10, 19), 27.0, 11.0], [Vector2(-14, -21), 31.0, 13.0], [Vector2(12, -32), 36.0, 14.0], [Vector2(6, 34), 30.0, 12.0], [Vector2(62, 8), 38.0, 15.0], [Vector2(52, -30), 34.0, 13.0], [Vector2(50, 46), 40.0, 15.0],
			[Vector2(-9, -9), 7.5, 2.4], [Vector2(-13, 10), 6.0, 2.0]]:
		var bell: bool = g[2] < 5.0
		places.append({"base": Vector3(g[0].x, rock.floor_at(g[0]), g[0].y), "up": Vector3.UP, "height": g[1], "radius": g[2],
			"stem": 0.1 + g[2] * 0.2 if bell else (0.6 + g[2] * 0.075) * Giants.THICKER, "spin": g[1], "bell": bell})
	add_child(Giants.build(places))


## 0 = na zewnątrz, 1 = w głębi zwykłej jaskini, 2 = w Grocie.
func _mood(where: int) -> void:
	var up: Color = UP.srgb_to_linear() * [1.35, 0.42, 0.55][where]
	var down: Color = DOWN.srgb_to_linear() * [1.35, 0.6, 0.9][where]
	var tint := Color.from_hsv(TINT.h, TINT.s, 0.82).srgb_to_linear()
	ShaderGlobals.set_look(up, down, GLOW.srgb_to_linear() * [0.6, 0.18, 0.3][where], tint, 0.2, TOWARD.normalized())
	_env.ambient_light_color = UP
	_env.ambient_light_energy = [1.35, 0.3, 0.5][where]
	_env.background_color = HAZE.lerp(GLOW, 0.35)
	_env.fog_light_color = [HAZE.lerp(GLOW, 0.2), Color("26306e"), Color("3a2a78")][where]
	_env.fog_depth_begin = [10.0, 4.0, 3.0][where]
	_env.fog_depth_end = [95.0, 30.0, 34.0][where]
	_env.fog_density = [0.9, 0.85, 0.8][where]
	_sun.light_energy = 1.1 if where == 0 else 0.5


# --- Ujęcia -------------------------------------------------------------------------------------

func _view_of(id: String) -> void:
	var hollow := id.begins_with("hollow")
	var plan: Dictionary = _caves[hollow]["plan"]
	_mood(0 if id == "entrance" else (2 if hollow else 1))
	match id:
		"entrance":
			_stand(false, Vector2(-9.0, -2.6), Vector2(4, 1.0), 2.0)
		"room", "hollow":  # u wylotu korytarza największej komory, twarzą do najbliższej wnęki z pleśnią
			var room: Dictionary = plan["rooms"][1]
			var hall: Dictionary = plan["halls"][1]
			var mouth: Vector2 = hall["pts"][-1]
			var at := mouth.lerp(room["at"], 0.2)
			var ahead: Vector2 = (room["at"] as Vector2) - mouth
			var to: Vector2 = room["at"]
			var best := 0.95  # najwyżej tyle radianów od osi
			for n: Dictionary in plan["niches"]:
				var off := absf(angle_difference(ahead.angle(), ((n["at"] as Vector2) - at).angle()))
				if n["room"] == 1 and off < best and at.distance_to(n["at"]) > 6.0:
					best = off
					to = (n["at"] as Vector2).lerp(room["at"], 0.12)
			_stand(hollow, at, to, -2.0)
		_:
			var pts: Array = plan["halls"][1]["pts"]
			_stand(hollow, pts[3], pts[5], -4.0)
	_mold_lights(hollow)
	await seconds(2.0)


## Farmer w punkcie rzutu, twarzą do `to`, z prawdziwą kamerą gracza.
func _stand(hollow: bool, at: Vector2, to: Vector2, pitch: float) -> void:
	var node: Node3D = _caves[hollow]["node"]
	var rock: Caves.Rock = _caves[hollow]["rock"]
	player.global_position = node.position + Vector3(at.x, rock.floor_at(at) + 0.05, at.y)
	var dir := (to - at).normalized()
	var yaw := atan2(-dir.x, -dir.y)
	(player.get_node("CameraPivot") as Node3D).rotation.y = yaw
	(player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(pitch)
	(player.get_node("Visual") as Node3D).rotation.y = yaw
	player.camera.current = true


func _mold_lights(hollow: bool) -> void:
	for l in get_tree().get_nodes_in_group("mold_light"):
		l.free()
	var node: Node3D = _caves[hollow]["node"]
	var rock: Caves.Rock = _caves[hollow]["rock"]
	var spots := []
	for n: Dictionary in rock.p["niches"]:
		var at: Vector2 = n["at"] - Vector2.from_angle(n["out"]) * 0.9
		var height: float = n["y"]
		# Światło stoi nisko za najbliższą kolumną albo stalagmitem (od strony wnęki), więc rysuje ich brzegi.
		var near := 9.0
		for d: Dictionary in rock.p["drips"]:
			var far := (d["at"] as Vector2).distance_to(n["at"])
			if d["kind"] != "down" and d["room"] == n["room"] and far < near:
				near = far
				at = d["at"] + ((n["at"] as Vector2) - d["at"]).normalized() * (float(d["r"]) * 1.4 + 0.9)
				height = 1.2
		spots.append(node.position + Vector3(at.x, rock.floor_at(at) + height, at.y))
	spots.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(player.global_position) < b.distance_to(player.global_position))
	for s: Vector3 in spots.slice(0, MOLD_LIGHTS):
		var l := OmniLight3D.new()
		l.light_color = Caves.MOLD_BRIGHT
		l.light_energy = 0.75
		l.omni_range = 9.0
		l.omni_attenuation = 0.5  # bez przepaleń na najbliższej skale
		l.add_to_group("mold_light")
		add_child(l)
		l.global_position = s


## Czas karty we wnętrzach: sama jaskinia, bez lasu na zewnątrz, stworów i interfejsu.
func _measure() -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var outside := find_children("NewGiants*", "Node3D", true, false)
	for id: String in ["room", "hall", "hollow", "hollow_hall"]:
		await _view_of(id)
		for n: Node3D in outside:
			n.visible = false
		var times: Array[float] = []
		for i in 160:
			await get_tree().process_frame
			_beat()
			if i >= 40:
				times.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		times.sort()
		print("czas karty %s: %.2f ms (95%% do %.2f)" % [id, times[60], times[114]])
	for n: Node3D in outside:
		n.visible = true


# --- Rzut z góry (rysuje procesor) -------------------------------------------------------------------

const PLAN_SCALE := 10.0  # pikseli na metr

func _plan_image(hollow: bool) -> Image:
	var rock: Caves.Rock = _caves[hollow]["rock"]
	var plan: Dictionary = rock.p
	var size := Vector2i(Vector2(rock.nx - 1, rock.nz - 1) * Caves.CELL * PLAN_SCALE)
	var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
	for y in size.y:
		for x in size.x:
			var q := rock.lo + Vector2(x, y) / PLAN_SCALE
			var at := Vector3(q.x, 1.2, q.y)
			var col := Color("2a2246")
			if rock.sample(rock.solid, at) < 0.0:
				col = Color("5a4a80")
			elif rock.sample(rock.hollow, at) < 0.0:
				col = Color("cfc4ee")
			img.set_pixel(x, y, col)
	for d: Dictionary in plan["drips"]:
		_disc(img, rock, d["at"], d["r"] * 1.35, Color("b0813a") if d["kind"] == "column" else (Color("7a6ab0") if d["kind"] != "down" else Color("a89cd0")))
	for n: Dictionary in plan["niches"]:
		_disc(img, rock, n["at"], 0.8, Color("2cc4cc"))
	for lane: Array in Caves.lanes(plan):
		for i in lane.size() - 1:
			for k in 6:
				_disc(img, rock, (lane[i] as Vector2).lerp(lane[i + 1], k / 6.0), 0.12, Color("e0586a"))
	_disc(img, rock, Vector2(-6, 0), 0.4, Color("ff3030"))  # farmer w skali, przed wejściem
	return img


func _disc(img: Image, rock: Caves.Rock, at: Vector2, r: float, col: Color) -> void:
	var c := (at - rock.lo) * PLAN_SCALE
	var pr := r * PLAN_SCALE
	for y in range(maxi(int(c.y - pr), 0), mini(int(c.y + pr) + 1, img.get_height())):
		for x in range(maxi(int(c.x - pr), 0), mini(int(c.x + pr) + 1, img.get_width())):
			if Vector2(x, y).distance_to(c) <= pr:
				img.set_pixel(x, y, col)


# --- Sprawdzenie bez karty graficznej -------------------------------------------------------------------

func _check() -> void:
	for hollow: bool in _caves:
		var rock: Caves.Rock = _caves[hollow]["rock"]
		var plan: Dictionary = rock.p
		var node: Node3D = _caves[hollow]["node"]
		await get_tree().physics_frame
		await get_tree().physics_frame
		_beat()
		var space := node.get_world_3d().direct_space_state
		var ball := SphereShape3D.new()
		var low := INF
		var tight := INF
		var arms: Array[float] = []
		var sealed := 0
		var rays := 0
		var area := 0.0
		for lane: Array in Caves.lanes(plan):
			for i in lane.size() - 1:
				for k in 4:
					var q: Vector2 = (lane[i] as Vector2).lerp(lane[i + 1], k / 4.0)
					var foot := node.position + Vector3(q.x, rock.floor_at(q), q.y)
					low = minf(low, rock.ceiling(q)) if q.x > 1.0 else low
					# Największa kula, która tu przechodzi 1,3 m nad podłogą (stwory, gracz).
					for r: float in [1.2, 1.1, 1.0, 0.9, 0.8, 0.7, 0.6]:
						ball.radius = r
						var query := PhysicsShapeQueryParameters3D.new()
						query.shape = ball
						query.transform.origin = foot + Vector3(0, 1.4, 0)
						query.collision_mask = 1
						if space.intersect_shape(query, 1).is_empty():
							tight = minf(tight, r)
							break
						if r == 0.6:
							tight = 0.0
							print("  ciasno w ", q)
					# Kontrola: w bok, w tył i w górę promień musi trafić w skałę (poza samym wejściem).
					if q.x > 6.0:
						for dir: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3.UP, Vector3(1, 1, 1), Vector3(-1, 1, -1)]:
							rays += 1
							var ray := PhysicsRayQueryParameters3D.create(foot + Vector3(0, 1.6, 0), foot + Vector3(0, 1.6, 0) + dir * 60.0, 1)
							sealed += 0 if space.intersect_ray(ray).is_empty() else 1
					# Ramię kamery jak u gracza: 4,5 m za plecami, 0,45 m w prawo, patrzy lekko w dół.
					var ahead: Vector2 = ((lane[i + 1] as Vector2) - lane[i]).normalized()
					var from := foot + Vector3(0, 1.6, 0) + Vector3(-ahead.y, 0, ahead.x) * 0.45
					ball.radius = 0.2
					var cast := PhysicsShapeQueryParameters3D.new()
					cast.shape = ball
					cast.collision_mask = 1
					cast.transform.origin = from
					cast.motion = Vector3(-ahead.x, 0.15, -ahead.y) * 4.5
					arms.append(4.5 * space.cast_motion(cast)[0])
		for z in rock.nz:
			for x in rock.nx:
				var q := rock.lo + Vector2(x, z) * Caves.CELL
				if q.x > 0.0 and rock.sample(rock.solid, Vector3(q.x, 1.0, q.y)) > 0.0 and rock.sample(rock.hollow, Vector3(q.x, 1.0, q.y)) < 0.0:
					area += Caves.CELL * Caves.CELL
		arms.sort()
		var tris := {}
		for part in node.get_children():
			var n := 0
			for mi: MeshInstance3D in part.find_children("*", "MeshInstance3D", true, false):
				n += mi.mesh.get_faces().size() / 3
			tris[part.name] = n
		print("%s: podłoga %.0f m2, obrys %.0f x %.0f m, najniżej %.1f m, przechodzi kula o promieniu %.1f m" % ["Grota" if hollow else "zwykła", area, rock.nx * Caves.CELL, rock.nz * Caves.CELL, low, tight])
		var inner: Vector2 = plan["halls"][0]["pts"][4]
		var door := PhysicsRayQueryParameters3D.create(node.position + Vector3(-12, rock.floor_at(Vector2(-12, 0)) + 1.6, 0), node.position + Vector3(inner.x, rock.floor_at(inner) + 1.6, inner.y), 1)
		var stop := space.intersect_ray(door)
		if not stop.is_empty():
			var where: Vector3 = stop["position"] - node.position
			print("  coś stoi w wejściu: ", where, " podłoga ", rock.floor_at(Vector2(where.x, where.z)), " skała ", rock.sample(rock.solid, where - Vector3(0, rock.floor_at(Vector2(where.x, where.z)), 0)), " ", (stop["collider"] as Node).get_parent().name)
		print("  wałek przy wejściu: ", Caves.door_parts(rock).size() == 1)
		print("  wejście otwarte: %s; promienie z wnętrza trafiające w skałę: %d z %d" % [space.intersect_ray(door).is_empty(), sealed, rays])
		print("  kamera: najbliżej %.1f m, 10%% %.1f m, mediana %.1f m; nacieki %d, wnęki %d" % [arms[0], arms[arms.size() / 10], arms[arms.size() / 2], plan["drips"].size(), plan["niches"].size()])
		print("  trójkąty ", tris)
		var glowing := 0
		for part: String in tris:
			if not part.begins_with("Room"):
				continue
			var arrays: Array = (node.get_node(part).get_child(0) as MeshInstance3D).mesh.surface_get_arrays(0)
			for uv: Vector2 in arrays[Mesh.ARRAY_TEX_UV]:
				glowing += 1 if uv.x > 0.5 else 0
		print("  wierzchołki z pleśnią: %d" % glowing)
		for room: Dictionary in plan["rooms"]:
			print("  komora %.0f x %.0f m, wysoka %.1f m, podłoga %.1f" % [room["r"].x * 2, room["r"].y * 2, rock.ceiling(room["at"]), room["floor"]])
		if args.has("draw"):
			_plan_image(hollow).save_png(_out.path_join("caves_plan_%s.png" % ("hollow" if hollow else "small")))


## Budowa w tle: ile trwa i jak długo blokuje jedną klatkę.
func _check_job(base_seed: int) -> void:
	var plan := Caves.plan(base_seed + 100, true)
	Caves.set_floors(plan, func(_q: Vector2) -> float: return 0.0)
	var job := Caves.Job.new(plan, base_seed + 7)
	job.position = Vector3(0, -400, 0)
	var started := Time.get_ticks_msec()
	add_child(job)
	var count := [0]
	var worst := 0
	var last := Time.get_ticks_usec()
	var over := [false]
	job.done.connect(func() -> void: over[0] = true)
	while not over[0]:
		await get_tree().process_frame
		_beat()
		count[0] += 1
		worst = maxi(worst, Time.get_ticks_usec() - last)
		last = Time.get_ticks_usec()
	print("Grota w tle: %d ms, klatek w tym czasie %d, najdłuższa klatka %.1f ms, najdłuższe wstawianie kawałka %.1f ms" % [
		Time.get_ticks_msec() - started, count[0], worst / 1000.0, job.worst_ms])
	job.free()


## Rotling idzie od wejścia do każdej komory: prosto na cel i po mapie przejść.
func _check_paths() -> void:
	for hollow: bool in _caves:
		var rock: Caves.Rock = _caves[hollow]["rock"]
		var node: Node3D = _caves[hollow]["node"]
		var started := Time.get_ticks_msec()
		var paths := Caves.Paths.new(rock)
		var built := Time.get_ticks_msec() - started
		var line := ""
		for guided: bool in [false, true]:
			var reached := 0
			var slowest := 0.0
			for room: Dictionary in rock.p["rooms"]:
				var body := CharacterBody3D.new()
				body.collision_layer = 0
				body.collision_mask = 1
				var cs := CollisionShape3D.new()
				var shape := CapsuleShape3D.new()
				shape.radius = 0.6
				shape.height = 1.3
				cs.shape = shape
				cs.position.y = 0.66
				body.add_child(cs)
				add_child(body)
				body.global_position = node.position + Vector3(-4, rock.floor_at(Vector2(-4, 0)) + 0.3, 0)
				var goal: Vector2 = room["at"]
				var time := 0.0
				while time < 40.0:
					await get_tree().physics_frame
					_beat()
					var here := Vector2(body.global_position.x - node.position.x, body.global_position.z - node.position.z)
					if here.distance_to(goal) < 2.5:
						reached += 1
						break
					var to: Vector2 = paths.next(here, goal) if guided else goal
					var dir := (to - here).normalized() * 4.0
					body.velocity = Vector3(dir.x, body.velocity.y - 20.0 / 60.0, dir.y)
					body.move_and_slide()
					time += 1.0 / 60.0
				slowest = maxf(slowest, time)
				body.queue_free()
			line += "; %s: %d z %d komór, najdłużej %.0f s" % ["po mapie" if guided else "prosto", reached, rock.p["rooms"].size(), slowest]
		print("%s, droga stwora (mapa %d ms)%s" % ["Grota" if hollow else "zwykła", built, line])
