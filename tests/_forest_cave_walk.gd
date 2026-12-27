extends Node3D
## Czy gracz i stwór dochodzą od wejścia do każdej komory na wielu mapach. Sam teren i jaskinie, bez reszty poziomu.
##   Godot --headless res://tests/_forest_cave_walk.tscn -- look=new from=1 count=8 limit=60

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var limit := int(args.get("limit", "60")) * 1000
	var maps := 0
	var bad := 0
	for k in range(int(args.get("from", "1")), int(args.get("from", "1")) + int(args.get("count", "8"))):
		if Time.get_ticks_msec() > limit:
			break
		maps += 1
		bad += await _map(k)
	print("MAP %d, ZŁYCH PRZEJŚĆ %d, %.0f s" % [maps, bad, Time.get_ticks_msec() / 1000.0])
	get_tree().quit(1 if bad else 0)


func _map(k: int) -> int:
	var world := Node3D.new()
	add_child(world)
	var terrain := ForestTerrain.new()
	# Duża liczba to ziarno poziomu, które wypisuje test_forest; mała to numer mapy próbnej.
	terrain.terrain_seed = k if k > 100000 else Seeds.derive(Seeds.derive(k, "run", 1), "mushroom")
	world.add_child(terrain)
	var system := ForestCaveSystem.new()
	world.add_child(system)
	system.set_process(false)
	var from := Time.get_ticks_msec()
	system.setup(terrain, func(_r: float, _h: float, _hollow: bool) -> GPUParticles3D: return GPUParticles3D.new(),
		func(_caps: Array, _c: Color) -> Node3D: return Node3D.new())
	system.finish_now()
	while not system.is_built():
		await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	var built := Time.get_ticks_msec() - from
	from = Time.get_ticks_msec()
	var walkers := []
	for i in terrain.cave_plans.size():
		var plan: Dictionary = terrain.cave_plans[i]["plan"]
		for room in plan["rooms"].size():
			for size: Array in [[0.4, 1.8, "gracz"], [0.6, 1.3, "stwór"]]:
				var body := CharacterBody3D.new()
				body.collision_layer = 0
				body.collision_mask = 1
				body.floor_snap_length = 0.4
				var shape := CapsuleShape3D.new()
				shape.radius = size[0]
				shape.height = size[1]
				var cs := CollisionShape3D.new()
				cs.shape = shape
				cs.position.y = float(size[1]) * 0.5
				body.add_child(cs)
				world.add_child(body)
				body.global_position = system.entrance_point(i) + Vector3(0, 0.3, 0)
				var at: Vector2 = terrain.cave_plans[i]["x"] * (plan["rooms"][room]["at"] as Vector2)
				walkers.append([body, terrain.surface_point(at.x, at.y), "%s, jaskinia %d, komora %d" % [size[2], i, room], i])
	# Ten sam krok co w grze (1/60 s), ale wiele kroków w jednej klatce: fizyka ta sama, bez czekania na zegar.
	await get_tree().physics_frame
	var step := get_physics_process_delta_time()
	var lost := []
	for w: Array in walkers:
		var body: CharacterBody3D = w[0]
		var there := false
		var best := INF
		var since := 0
		for tick in 60 * 40:
			var gap := Vector2(body.global_position.x - w[1].x, body.global_position.z - w[1].z).length()
			if gap < 2.0:
				there = true
				break
			if tick % 60 == 0:
				var spot := body.global_position
				if tick > 0 and spot.distance_to(w[1]) > best - 0.05:
					since += 1
				else:
					since = 0
				best = minf(best, spot.distance_to(w[1]))
				if since > 12:
					break
			var dir := system.next_point(body.global_position, w[1]) - body.global_position
			dir = Vector3(dir.x, 0, dir.z).normalized() * 5.0
			body.velocity = Vector3(dir.x, body.velocity.y - 0.33, dir.z)
			body.move_and_slide()
		if not there:
			lost.append(w)
		body.collision_layer = 0
	walkers = lost
	print("  budowa %d ms, chodzenie %d ms, krok %.4f" % [built, Time.get_ticks_msec() - from, step])
	for w: Array in walkers:
		var body: CharacterBody3D = w[0]
		var c := terrain.cave_plans[w[3]]
		var back: Transform2D = c["back"]
		var q := back * Vector2(body.global_position.x, body.global_position.z)
		var goal := system.next_point(body.global_position, w[1])
		var line := "mapa %d: %s stoi %s, idzie do %s, nad ziemią %.2f" % [k, w[2], q, back * Vector2(goal.x, goal.z), body.global_position.y - terrain.mesh_height_at(body.global_position.x, body.global_position.z)]
		for n in body.get_slide_collision_count():
			var hit := body.get_slide_collision(n)
			var side := back.basis_xform(Vector2(hit.get_normal().x, hit.get_normal().z))
			line += "\n     dotyka %s, normalna (%.2f, %.2f, %.2f), %.2f m nad stopą" % [(hit.get_collider() as Node).get_parent().name, side.x, hit.get_normal().y, side.y, hit.get_position().y - body.global_position.y]
		print(line)
	if walkers.is_empty():
		print("mapa %d ok" % k)
	world.queue_free()
	await get_tree().process_frame
	return walkers.size()
