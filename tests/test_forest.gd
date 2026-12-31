extends Node
## @slow (pomijany przez tests/run_tests.ps1 -Quick)
## Grzybowy Las (wersja testowa): losowy teren z kolizją, lądowisko, kanion, doły,
## grzyby z brył, znajdźki i Hammer Capy (fala trafia na ziemi, w skoku nie).
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_forest.tscn

const CLIMB := preload("res://tests/stair_climb.gd")
const FOREST := preload("res://scenes/levels/expedition_mushroom.tscn")
const FOREST_SCRIPT := preload("res://scripts/expedition/mushroom_expedition.gd")
const TEST_SAVE := "user://test_forest_save.json"

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


## Nowe jaskinie (look=new): budowa w tle, droga do każdej komory dla gracza i stworów, znajdźki, strefa zarodników.
## Rośliny, głazy i półki nowego wyglądu (ForestFlora).
func _test_new_details(details: ForestDetails, terrain: ForestTerrain, level: Node) -> void:
	var flora := ForestDetails.FLORA
	var least := {"midcap": 100, "curl": 40, "leaves": 150, "bulbs": 20, "boulder": 60, "trunk": 8, "grass": 1000, "glowcap": 150, "stump": 8, "shelf": 60}
	var few := []
	for kind: String in least:
		if int(details.placed.get(kind, 0)) < int(least[kind]):
			few.append("%s %d" % [kind, int(details.placed.get(kind, 0))])
	_check(few.is_empty(), "nowe detale: jest każdy rodzaj %s%s" % [details.placed, "" if few.is_empty() else ", za mało: %s" % ", ".join(few)])
	var shelves := level.get_node("Shelves") as ForestShelves
	var steps := 0
	for stair: Array in shelves.stairs:
		steps += stair.size()
	_check(int(details.placed.get("stair", 0)) == steps, "każdy stopień schodów jest narysowany (%d z %d)" % [int(details.placed.get("stair", 0)), steps])
	_check(details.has_node("Flora") and not level.get_node("Mushrooms").has_node("Glowcaps"), "stare detale i Glowcapy nie są stawiane")
	# Te same miejsca co w grze: rozsiew zależy tylko od ziarna poziomu.
	var at := flora.places(terrain, (level.get_node("Mushrooms") as ForestMushrooms).giants, shelves)
	var bad := []
	var floating := 0
	for kind: String in at:
		if kind in flora.WALL:
			continue
		for t: Transform3D in at[kind]:
			var p := t.origin
			if terrain.cave_at(p.x, p.z, 1.0) >= 0 or terrain.in_village(p.x, p.z, 0.0) or terrain.in_arena(p.x, p.z, 0.0) or Vector2(p.x, p.z).distance_to(terrain.pad_center) < terrain.pad_radius + 2.0:
				bad.append(kind)
			if absf(p.y - terrain.mesh_height_at(p.x, p.z)) > 0.6:
				floating += 1
	_check(bad.is_empty(), "rośliny nie stoją w jaskiniach, w wiosce, na arenie ani na lądowisku %s" % [bad.slice(0, 5)])
	_check(floating == 0, "rośliny stoją na ziemi (%d wisi)" % floating)
	var close := 0
	for t: Transform3D in at["shelf"]:
		for stair: Array in shelves.stairs:
			for step: Transform3D in stair:
				if step.origin.distance_to(t.origin) < 9.0:
					close += 1
	_check(close == 0, "przy schodach nie ma ozdobnych półek (%d)" % close)
	await _test_webs(details, terrain, at)
	# Przez duże rzeczy nie da się przejść: promień na wysokości pasa w poprzek każdej z nich.
	var space := terrain.get_world_3d().direct_space_state
	for kind: String in ["boulder", "trunk", "stump", "midcap"]:
		var solid := 0
		var tried := 0
		for t: Transform3D in at[kind]:
			var s := t.basis.get_scale().x
			if (s < 1.3 and kind in ["boulder", "midcap"]) or tried >= 12:  # małe głazy i grzyby mogą nie sięgać do pasa
				continue
			tried += 1
			var middle := t.origin + Vector3(0, 0.55 * s, 0)
			var across := t.basis.z.normalized() * 3.0 * s
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(middle + across, middle, 1))
			solid += 1 if hit else 0
		_check(tried > 0 and solid == tried, "%s zatrzymuje gracza (%d z %d)" % [kind, solid, tried])


## Pajęczy obszar: miejsce, wysokość nici, kolizje i to, że zwykłe rzeczy go omijają.
func _test_webs(details: ForestDetails, terrain: ForestTerrain, plants: Dictionary) -> void:
	var w := terrain.webs
	_check(w.z > 0.0 and details.has_node("Webs"), "pajęczy obszar jest na mapie (promień %.0f m, ziarno poziomu %d)" % [w.z, terrain.level_seed])
	if w.z <= 0.0:
		return
	await _test_basin(terrain, details.get_node("../Shelves") as ForestShelves)
	var silk := details.get_node("Webs/Silk") as MeshInstance3D
	_check(float(silk.get_meta("lowest")) >= 3.0, "nici, zasłony i kokony wiszą nad głową gracza (najniżej %.1f m)" % float(silk.get_meta("lowest")))
	_check(int(silk.get_meta("cocoons")) >= 5, "w obszarze są kokony (%d)" % int(silk.get_meta("cocoons")))
	var inside := 0
	for kind: String in plants:
		if kind in ForestDetails.FLORA.WALL:
			continue
		for t: Transform3D in plants[kind]:
			inside += 1 if terrain.in_webs(t.origin.x, t.origin.z) else 0
	for n in terrain.get_parent().get_children():
		if n is Pickup and Vector2(n.position.x, n.position.z).distance_to(terrain.basin) < 1.0:
			continue  # ulepszenie pod Królową
		if n is Pickup or n is WildBush:
			inside += 1 if terrain.in_webs((n as Node3D).global_position.x, (n as Node3D).global_position.z) else 0
	_check(inside == 0, "rośliny, krzaki i znajdźki omijają obszar (%d w środku)" % inside)
	_check(terrain.blocked_spot(w.x, w.y), "zwykłe stwory nie pojawiają się w obszarze")
	# Gracz przechodzi na wylot w wielu kierunkach; zatrzymać mogą go tylko widoczne rzeczy: kolce, kokony, trzony.
	var space := terrain.get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = 0.4
	body.height = 1.8
	var strange := {}
	var crossed := 0
	for k in 24:
		var dir := Vector2.from_angle(k * TAU / 24.0)
		var side := dir.orthogonal() * (3.0 * sin(k * 1.7) + 2.0)
		var free := true
		for step in 56:
			var q := Vector2(w.x, w.y) + side + dir * lerpf(-w.z, w.z, step / 55.0)
			var ask := PhysicsShapeQueryParameters3D.new()
			ask.shape = body
			ask.transform.origin = Vector3(q.x, terrain.mesh_height_at(q.x, q.y) + 1.45, q.y)
			ask.collision_mask = 1
			for hit in space.intersect_shape(ask, 4):
				var who := hit["collider"] as Node
				if terrain.is_ancestor_of(who):
					continue
				free = false
				if who.get_parent() is ForestShelves:
					continue  # schody z kotliny
				if who.name != &"Solid" and not (who.name as String).begins_with("Giant_") and not who.get_parent() is ForestMushrooms:
					strange[who.get_path()] = true
		crossed += 1 if free else 0
	_check(strange.is_empty(), "w obszarze zatrzymują tylko kolce, kokony, trzony i schody %s" % [strange.keys().slice(0, 3)])
	_check(crossed >= 8, "przez obszar da się przejść prosto na wylot (%d z 24 kierunków)" % crossed)
	_test_spiders(terrain, space)


## Kotlina w kanionie: wolna od innych miejsc, wysokie ściany, schody po obu bokach, ulepszenie w środku, Hammer Capy tylko na dojściach.
func _test_basin(terrain: ForestTerrain, shelves: ForestShelves) -> void:
	var b := terrain.basin
	var clash := []
	var low := INF
	var base := terrain.height_at(b.x, b.y)
	for k in 48:
		var dir := Vector2.from_angle(k * TAU / 48.0)
		for r: float in [10.0, 20.0, 27.0]:
			var q := b + dir * r
			if terrain.in_arena(q.x, q.y) or terrain.in_village(q.x, q.y) or terrain.in_glade(q.x, q.y) or terrain.in_pit(q.x, q.y) or terrain.cave_at(q.x, q.y) >= 0 or q.distance_to(terrain.pad_center) < terrain.pad_radius:
				clash.append(q)
		var rim := b + dir * 30.0
		if terrain.canyon_info(rim.x, rim.y).x > terrain.canyon_floor_half + terrain.canyon_wall + 1.0:
			low = minf(low, terrain.height_at(rim.x, rim.y) - base)
	_check(clash.is_empty(), "kotlina nie wchodzi na wioskę, arenę, Polanę, jaskinie, doły ani lądowisko")
	_check(low > 7.0, "ściany kotliny są wysokie (najniżej %.1f m)" % low)
	var doors := terrain.basin_doors()
	var climbs := [0, 0]
	var stuck := []
	for stair: Array in shelves.stairs:
		var o: Vector3 = (stair[-1] as Transform3D).origin
		var q := Vector2(o.x, o.z)
		if q.distance_to(b) > 32.0:
			continue
		climbs[0 if fposmod((q - b).angle() - doors[0], TAU) < fposmod(doors[1] - doors[0], TAU) else 1] += 1
		stuck.append_array(await CLIMB.stuck(stair, terrain, terrain.get_parent()))
	_check(climbs[0] >= 1 and climbs[1] >= 1 and stuck.is_empty(), "z kotliny są schody po obu bokach (%s) i gracz wskakuje po nich na krawędź %s" % [climbs, stuck])
	var prize := 0
	var wrong := 0
	for n in terrain.get_parent().get_children():
		if n is Pickup and Vector2(n.position.x, n.position.z).distance_to(b) < 1.0:
			prize += 1
		if n is HammerCap and terrain.in_webs((n as HammerCap).impact_point.x, (n as HammerCap).impact_point.z, 3.0):
			wrong += 1
	_check(prize == 1 and wrong == 0, "pod Królową leży ulepszenie, a w kotlinie nie ma Hammer Capów (%d, %d)" % [prize, wrong])


## Królowa i trzy Spindlery na swoich miejscach, tabliczka w wiosce. Samą walkę sprawdza test_spiders.
func _test_spiders(terrain: ForestTerrain, space: PhysicsDirectSpaceState3D) -> void:
	var forest := terrain.get_parent().get_parent()
	var queen := forest.get("queen") as SpiderQueen
	var small: Array = forest.get("spindlers")
	_check(queen != null and not queen.awake() and small.size() == 3, "w obszarze wisi Królowa i stoją trzy Spindlery")
	for s: GiantSpider in [queen] + small:
		var at := s.global_position
		_check(terrain.in_webs(at.x, at.z) and absf(at.y - terrain.mesh_height_at(at.x, at.z)) < 1.6, "%s stoi w obszarze" % s.scan_name())
		var room := PhysicsShapeQueryParameters3D.new()
		var ball := CapsuleShape3D.new()
		ball.radius = 1.6 if s == queen else 0.6
		ball.height = 8.0 if s == queen else 3.0
		room.shape = ball
		room.transform.origin = Vector3(at.x, terrain.mesh_height_at(at.x, at.z) + (7.0 if s == queen else 3.0), at.z)
		room.collision_mask = 1
		var hit := space.intersect_shape(room, 2)
		_check(hit.is_empty(), "%s nie tkwi w trzonie %s" % [s.scan_name(), hit.map(func(h: Dictionary) -> String: return String((h["collider"] as Node).name))])
	for a: Spindler in small:
		_check(a.global_position.distance_to(queen.global_position) > 10.0, "Spindler nie stoi pod Królową (%.0f m)" % a.global_position.distance_to(queen.global_position))
	var sign := terrain.get_parent().get_node_or_null("Village/QuestSign")
	var text := sign.find_children("*", "Label3D", true, false)[0] as Label3D if sign else null
	_check(text != null and text.text.replace("\n", " ") == "Kill the Spider Queen", "w wiosce stoi tabliczka z zadaniem")
	_check(sign != null and terrain.in_village((sign as Node3D).global_position.x, (sign as Node3D).global_position.z), "tabliczka stoi na placu wioski")


func _test_new_caves(forest: Node, terrain: ForestTerrain, player: Player, level: Node, caves: ForestCaves) -> void:
	var system := caves.system
	var director: SpawnDirector = forest.get("director")
	director.enabled = false  # bez prawdziwych stworów w przyspieszonym czasie
	var danger_rate: float = forest.get("_danger_rate")
	forest.set("_danger_rate", 0.0)
	var waited := Time.get_ticks_msec()
	while not system.is_built() and Time.get_ticks_msec() - waited < 60000:
		await get_tree().process_frame
	var worst_ms := 0.0
	for job in system._jobs:
		worst_ms = maxf(worst_ms, job.worst_ms)
	_check(system.is_built(), "nowe jaskinie zbudowane w tle (po starcie sceny jeszcze %.1f s)" % ((Time.get_ticks_msec() - waited) / 1000.0))
	_check(worst_ms < 8.0, "wstawianie jaskini nie zacina gry (najdłuższy krok %.1f ms)" % worst_ms)
	var clash := 0
	for c in terrain.cave_plans:
		for circle: Array in c["circles"]:
			var q: Vector2 = circle[0]
			if terrain.canyon_info(q.x, q.y).x < terrain.canyon_floor_half + terrain.canyon_wall or terrain.in_arena(q.x, q.y) or terrain.in_village(q.x, q.y) or terrain.in_glade(q.x, q.y) or terrain.in_pit(q.x, q.y):
				clash += 1
	_check(clash == 0, "nowe jaskinie nie wchodzą na kanion, doły, arenę, wioskę ani Polanę")
	# Szybciej niż w grze, ale z tym samym krokiem fizyki.
	Engine.physics_ticks_per_second = 360
	Engine.max_physics_steps_per_frame = 60
	Engine.time_scale = 6.0
	var walkers := []
	for i in terrain.cave_plans.size():
		for room in terrain.cave_plans[i]["plan"]["rooms"].size():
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
				level.add_child(body)
				body.global_position = system.entrance_point(i) + Vector3(0, 0.3, 0)
				var at: Vector2 = terrain.cave_plans[i]["x"] * (terrain.cave_plans[i]["plan"]["rooms"][room]["at"] as Vector2)
				walkers.append([body, terrain.surface_point(at.x, at.y), "%s w jaskini %d, komora %d" % [size[2], i, room]])
	var total := walkers.size()
	for tick in 60 * 40:
		await get_tree().physics_frame
		for w: Array in walkers.duplicate():
			var body: CharacterBody3D = w[0]
			if Vector2(body.global_position.x - w[1].x, body.global_position.z - w[1].z).length() < 2.0:
				walkers.erase(w)
				body.queue_free()
				continue
			var dir := system.next_point(body.global_position, w[1]) - body.global_position
			dir = Vector3(dir.x, 0, dir.z).normalized() * 5.0
			body.velocity = Vector3(dir.x, body.velocity.y - 0.33, dir.z)
			body.move_and_slide()
		if walkers.is_empty():
			break
	_check(walkers.is_empty(), "gracz i stwory dochodzą od wejścia do każdej komory (%d z %d, ziarno poziomu %d)%s" % [total - walkers.size(), total, terrain.level_seed, "" if walkers.is_empty() else ": nie %s, stanął %s" % [walkers[0][2], (terrain.cave_plans[int((walkers[0][2] as String).get_slice(" ", 3))]["back"] as Transform2D) * Vector2(walkers[0][0].global_position.x, walkers[0][0].global_position.z)]])
	for w: Array in walkers:
		w[0].queue_free()

	# Prawdziwy Rotling i Spore Tick: gracz stoi w najdalszej komorze Groty, stwory przed wejściem.
	var plan: Dictionary = terrain.cave_plans[0]["plan"]
	var far: Vector2 = terrain.cave_plans[0]["x"] * (plan["rooms"][-1]["at"] as Vector2)
	player.global_position = terrain.surface_point(far.x, far.y) + Vector3(0, 0.2, 0)
	player.velocity = Vector3.ZERO
	player.reset_fall()
	var hunters: Array[ForestCreature] = [Rotling.new(), SporeTick.new()]
	for c in hunters:
		c.guide = system
		c.ground_height = terrain.mesh_height_at
		level.add_child(c)
		c.global_position = system.entrance_point(0) + Vector3(0, 1.0, 0)
	var came := [false, false]
	for tick in 60 * 35:
		await get_tree().physics_frame
		player.heal(1000.0)
		player.global_position = terrain.surface_point(far.x, far.y) + Vector3(0, 0.1, 0)
		for k in 2:
			if not is_instance_valid(hunters[k]):
				continue
			var p := hunters[k].global_position
			came[k] = came[k] or Vector2(p.x - far.x, p.z - far.y).length() < 4.0
	_check(came[0], "Rotling dochodzi do gracza w najdalszej komorze Groty")
	_check(came[1], "wielki Spore Tick mieści się w korytarzach i dochodzi do gracza w Grocie")
	_check((hunters[1] as SporeTick).leaps > 0, "Spore Tick skacze także w jaskini")
	for c in hunters:
		if is_instance_valid(c):
			c.queue_free()
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 8

	# Strefa zarodników: każda komora Groty, ale nie zwykła jaskinia.
	var fog := caves.cave_nodes[0].get_node("SporeFog") as Area3D
	var foggy := 0
	for room: Dictionary in plan["rooms"]:
		var at: Vector2 = terrain.cave_plans[0]["x"] * (room["at"] as Vector2)
		player.global_position = terrain.surface_point(at.x, at.y) + Vector3(0, 0.3, 0)
		player.velocity = Vector3.ZERO
		await _frames(4)
		foggy += 1 if fog.overlaps_body(player) else 0
	_check(foggy == plan["rooms"].size(), "halucynacje działają w każdej komorze Groty (%d z %d)" % [foggy, plan["rooms"].size()])
	# Znajdźki leżą na wolnej podłodze.
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var stuck := 0
	for i in terrain.cave_plans.size():
		for k in 15:
			var p := system.settled_point(i, system.inside_point(i, rng))
			stuck += 0 if system.inside(p) == i and system.can_stand(p) else 1
	_check(stuck == 0, "znajdźki w jaskiniach leżą na wolnej podłodze (%d z 45 źle)" % stuck)
	var loot := 0
	var lost := 0
	for n in level.get_children():
		if n is Pickup and n.has_meta("cave"):
			loot += 1
			lost += 0 if system.can_stand((n as Pickup).global_position) else 1
	_check(loot >= 5 and lost == 0, "prawdziwe znajdźki w jaskiniach da się zebrać (%d, w skale %d)" % [loot, lost])
	# Reżyser nie stawia stworów w skale.
	var bad := 0
	for c in terrain.cave_plans:
		for circle: Array in c["circles"]:
			for k in 8:
				var q: Vector2 = circle[0] + Vector2.from_angle(k) * float(circle[1]) * 0.8
				if not terrain.blocked_spot(q.x, q.y) and terrain.cave_at(q.x, q.y, 1.0) >= 0 and not system.open_floor(q.x, q.y):
					bad += 1
	_check(bad == 0, "stwory nie wyrastają w skale jaskini")
	forest.set("_danger_rate", danger_rate)
	director.enabled = true
	director.elapsed = 0.0


## Nowe olbrzymy (look=new) stoją w miejscach starych, mają grubsze trzony i nie przebijają się kapeluszami.
func _test_giants(mush: ForestMushrooms, terrain: ForestTerrain) -> void:
	var giants := ForestMushrooms.NEW_GIANTS
	var is_new := mush.giants[0].has("variant")
	_check(is_new == LandLook.wants_new(&"mushroom"), "olbrzymy pasują do wybranego wyglądu lasu")
	var none: Array[Dictionary] = []
	var places: Array[Dictionary] = mush.giants if is_new else giants.places(mush.giants, none)
	var moved := 0
	var crossed := 0
	for i in places.size():
		var g := places[i]
		if g["base"] != mush.giants[i]["base"] or g["height"] != mush.giants[i]["height"]:
			moved += 1
		var b: Vector3 = g["base"]
		if Vector2(b.x, b.z).distance_to(terrain.pad_center) < terrain.pad_radius + float(g["stem"]) or terrain.in_canyon(b.x, b.z):
			moved += 1
		for j in i:
			crossed += 1 if (ForestMushrooms.SHAPES.overlap(g, places[j]) if is_new else giants.overlap(g, places[j])) > 0 else 0
	_check(moved == 0, "nowe olbrzymy w starych miejscach, poza lądowiskiem i kanionem (%d złych)" % moved)
	_check(crossed <= 5, "kapelusze nowych olbrzymów się rozmijają (%d par)" % crossed)
	_check(mush.get_child_count() > mush.giants.size(), "trzony mają kolizję")
	if is_new:
		_test_bent_giants(mush, terrain)


## Krzywe olbrzymy: gatunki, kolizja wzdłuż trzonu, półki i zwisy (ForestGiantShapes).
func _test_bent_giants(mush: ForestMushrooms, terrain: ForestTerrain) -> void:
	var shapes := ForestMushrooms.SHAPES
	var count := {}
	for g in mush.giants:
		count[g["kind"]] = int(count.get(g["kind"], 0)) + 1
	_check(int(count.get("stilts", 0)) in [1, 2], "Stiltcap jest rzadki (%d na mapie)" % int(count.get("stilts", 0)))
	_check(absf(float(count.get("tiers", 0)) / mush.giants.size() - 1.0 / 6.0) < 0.05, "Tiercap to co szósty olbrzym (%d z %d)" % [int(count.get("tiers", 0)), mush.giants.size()])
	var even := true
	for form: String in shapes.FORMS:
		even = even and int(count.get(form, 0)) >= 8
	_check(even, "wszystkie kształty Towercapa są na mapie %s" % [count])
	# Trzon ma kolizję na całej wysokości: oś leży w jej środku.
	var space := terrain.get_world_3d().direct_space_state
	var holes := []
	for g in mush.giants:
		for axis: Array in g["axes"]:
			for k: int in [1, 2, 3, 4, 5, 6, 7]:
				var spot := PhysicsPointQueryParameters3D.new()
				spot.position = axis[k][0]
				spot.collision_mask = 1
				if space.intersect_point(spot, 1).is_empty():
					holes.append(g["kind"])
	_check(holes.is_empty(), "trzony mają kolizję wzdłuż całej osi (dziury: %s)" % [holes.slice(0, 5)])
	# Nic nie zwisa na wysokości kamery i żaden kapelusz nie zasłania lądowiska.
	var low := INF
	var over := 0
	for g in mush.giants:
		var parts := []
		if g["kind"] in shapes.SPECIES:
			parts.append([shapes.frame(g), shapes.shape(g["kind"])])
		elif g["kind"] != "old":
			for t in shapes.caps(g):
				parts.append([t * Transform3D(Basis.from_scale(Vector3.ONE / shapes.CAP), Vector3.ZERO), shapes.cap_hang(g["variant"])])
		for part: Array in parts:
			var m: ArrayMesh = part[1]
			var points: PackedVector3Array = m.surface_get_arrays(m.get_surface_count() - 1)[Mesh.ARRAY_VERTEX]
			for i in range(0, points.size(), 7):
				var p: Vector3 = part[0] * points[i]
				low = minf(low, p.y - terrain.mesh_height_at(p.x, p.z))
		for solid: Array in shapes.solids(g):
			var c: Vector3 = (solid[0] as Transform3D).origin
			if Vector2(c.x, c.z).distance_to(terrain.pad_center) < (solid[0] as Transform3D).basis.x.length():
				over += 1
	_check(low > 3.5, "zwisy nie wchodzą w kamerę (najniższy %.1f m nad ziemią)" % low)
	_check(over == 0, "kapelusze nie zasłaniają środka lądowiska (%d)" % over)
	# Boczniaki trzymają się krzywych trzonów.
	var loose := 0
	for g in mush.giants:
		for a in 4:
			var out := Vector3(cos(a * PI * 0.5), 0, sin(a * PI * 0.5))
			var p := ForestMushrooms.NEW_GIANTS.on_stem(g, 6.0, out)
			var gap := INF
			for axis: Array in g["axes"]:
				for k in range(1, axis.size()):
					var q := Geometry3D.get_closest_point_to_segment(p, axis[k - 1][0], axis[k][0])
					gap = minf(gap, q.distance_to(p) - maxf(axis[k - 1][1], axis[k][1]))
			loose += 1 if gap > 0.4 else 0
	_check(loose == 0, "półki trzymają się trzonów (%d w powietrzu)" % loose)


## Głębokość kanionu w ułamku drogi t: od niższej krawędzi do dna w tym samym przekroju.
func _canyon_depth(terrain: ForestTerrain, t: float) -> float:
	var floor_p := _canyon_axis(terrain, t)
	var dir := (_canyon_axis(terrain, t + 0.005) - _canyon_axis(terrain, t - 0.005)).normalized()
	var side := Vector2(-dir.y, dir.x) * (terrain.canyon_floor_half + terrain.canyon_wall + 4.0)
	var rim_a := terrain.height_at(floor_p.x + side.x, floor_p.y + side.y)
	var rim_b := terrain.height_at(floor_p.x - side.x, floor_p.y - side.y)
	return minf(rim_a, rim_b) - terrain.height_at(floor_p.x, floor_p.y)


## Punkt na osi kanionu (działa też bez terenu w drzewie sceny).
func _canyon_axis(terrain: ForestTerrain, t: float) -> Vector2:
	var points := terrain.canyon_points
	var left := t * terrain.canyon_length()
	for i in points.size() - 1:
		var step := points[i].distance_to(points[i + 1])
		if left <= step:
			return points[i].lerp(points[i + 1], left / maxf(step, 0.0001))
		left -= step
	return points[-1]


func _run() -> void:
	GameState.save_path = TEST_SAVE
	GameState.new_game()
	GameState.start_run({}, {"biome": &"mushroom"})
	var started := Time.get_ticks_msec()
	var forest := FOREST.instantiate()
	forest.set("return_scene", "")
	add_child(forest)
	print("  (ładowanie lasu: %d ms)" % (Time.get_ticks_msec() - started))
	await _frames(3)

	var level := forest.get_node("Level")
	var terrain := level.get_node("Terrain") as ForestTerrain
	var player := forest.get_node("Player") as Player
	var beacon := level.get_node("EvacBeacon") as Node3D

	# --- Teren ---
	var pad := terrain.pad_point()
	var pad_flat := true
	for offset in [Vector2(5, 0), Vector2(-5, 3), Vector2(0, -6), Vector2(4, 4)]:
		if absf(terrain.height_at(terrain.pad_center.x + offset.x, terrain.pad_center.y + offset.y) - pad.y) > 0.3:
			pad_flat = false
	_check(pad_flat, "lądowisko płaskie")
	var lo := INF
	var hi := -INF
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 400:
		var h := terrain.height_at(rng.randf_range(-130, 130), rng.randf_range(-130, 130))
		lo = minf(lo, h)
		hi = maxf(hi, h)
	_check(hi - lo > 12.0, "teren nierówny: różnica wysokości %.1f m" % (hi - lo))

	# W nowym lesie pośrodku jest kotlina (sprawdza ją _test_basin), więc mierzymy tuż przed nią.
	var deep := 0.5 if terrain.basin == Vector2.INF else terrain.basin_t - 42.0 / terrain.canyon_length()
	_check(_canyon_depth(terrain, deep) > 7.0, "kanion głęboki w środku (%.1f m)" % _canyon_depth(terrain, deep))
	# Mapy, na których kanion biegnie po zboczu i wychodził za płytki (najmniej 5,7 m).
	for bad_seed: int in [462, 789, 1121, 1589, 1714]:
		var probe := ForestTerrain.new()
		probe.terrain_seed = Seeds.derive(Seeds.derive(bad_seed, "run", 1), "mushroom")
		probe._layout()
		var worst_depth := INF
		for k in 13:
			worst_depth = minf(worst_depth, _canyon_depth(probe, 0.2 + k * 0.05))
		_check(worst_depth > 7.0, "kanion na zboczu głęboki, mapa %d (najmniej %.1f m)" % [bad_seed, worst_depth])
		probe.free()
	var start := terrain.canyon_point(0.01)
	var cut := terrain._raw(start.x, start.z) - start.y
	_check(cut < 4.0, "wejście do kanionu płytkie (wcięcie %.1f m)" % cut)
	var ramp_ok := true
	for k in 20:  # rampa na początku kanionu nie jest stroma (da się wejść i wyjść)
		var a := terrain.canyon_point(k * 0.0065)
		var b := terrain.canyon_point((k + 1) * 0.0065)
		var run_len := Vector2(b.x - a.x, b.z - a.z).length()
		if run_len > 0.01 and absf(b.y - a.y) / run_len > 0.9:
			ramp_ok = false
	_check(ramp_ok, "rampa kanionu łagodniejsza niż 42 stopnie")

	_check(terrain.pits.size() >= 4, "doły w terenie (%d)" % terrain.pits.size())
	if not terrain.pits.is_empty():
		var pit: Vector4 = terrain.pits[0]
		var bottom := terrain.height_at(pit.x, pit.y)
		var around := -INF
		for k in 12:  # najwyższy punkt na pierścieniu wokół dołu (rampa tylko w jednym kierunku)
			var a := TAU * k / 12.0
			around = maxf(around, terrain.height_at(pit.x + pit.z * 1.6 * cos(a), pit.y + pit.z * 1.6 * sin(a)))
		_check(around - bottom > (2.0 if LandLook.wants_new(&"mushroom") else 3.5), "dół ma głębokość (%.1f m)" % (around - bottom))

	# Kolizja zgadza się z siatką.
	var space := (forest as Node3D).get_world_3d().direct_space_state
	var worst := 0.0
	for i in 30:
		# W węzłach siatki (między nimi siatka i kolizja to płaskie trójkąty, a height_at krzywa).
		var x := roundf(rng.randf_range(-120, 120) / terrain.cell) * terrain.cell
		var z := roundf(rng.randf_range(-120, 120) / terrain.cell) * terrain.cell
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 200, z), Vector3(x, -100, z), 1))
		if hit.is_empty():
			worst = INF
			break
		if (hit["collider"] as Node).is_in_group("terrain"):
			worst = maxf(worst, absf(hit["position"].y - terrain.height_at(x, z)))
	_check(worst < 0.6, "kolizja terenu zgadza się z wysokością (max %.2f m)" % worst)

	# --- Zawartość ---
	var mushrooms := level.get_node("Mushrooms") as ForestMushrooms
	_check(mushrooms.giants.size() >= 80, "olbrzymie grzyby (%d)" % mushrooms.giants.size())
	var in_canyon := 0
	for g in mushrooms.giants:
		var b: Vector3 = g["base"]
		if terrain.in_canyon(b.x, b.z):
			in_canyon += 1
	_check(in_canyon == 0, "w kanionie nie rosną olbrzymy")
	var pickups := level.get_children().filter(func(n: Node) -> bool: return n is Pickup)
	var cave_loot: int = FOREST_SCRIPT.SPORE_HOLLOW_LOOT + FOREST_SCRIPT.CAVE_LOOT * (terrain.caves.size() - 1)
	_check(pickups.size() == FOREST_SCRIPT.FOREST_PICKUPS + FOREST_SCRIPT.FOREST_NIGHT_PICKUPS + 1 + cave_loot, "znajdźki (%d)" % pickups.size())
	var floating := 0
	for p: Pickup in pickups:
		if absf(p.global_position.y - terrain.mesh_height_at(p.global_position.x, p.global_position.z)) > 0.05:
			floating += 1
	_check(floating == 0, "znajdźki leżą na terenie")
	var hammers := level.get_children().filter(func(n: Node) -> bool: return n is HammerCap)
	_check(hammers.size() == terrain.hammer_spots().size(), "Hammer Capy w kanionie (%d)" % hammers.size())
	var all_in := true
	var on_wall := true
	var hits_floor := true
	for h: HammerCap in hammers:
		if not terrain.in_canyon(h.impact_point.x, h.impact_point.z):
			all_in = false
		# Wyrasta ze ściany: punkt montażu wyżej niż dno pod nim, uderza w dno kanionu.
		if h.global_position.y - h.impact_point.y < 1.5:
			on_wall = false
		if absf(h.impact_point.y - terrain.mesh_height_at(h.impact_point.x, h.impact_point.z)) > 0.1 or h.slam_angle > 2.0:
			hits_floor = false
	_check(all_in, "wszystkie Hammer Capy biją w kanion")
	_check(on_wall, "Hammer Capy wyrastają ze ścian (nad dnem)")
	_check(hits_floor, "kapelusz sięga dna kanionu")

	# Detale lasu.
	var details := level.get_node("Details") as ForestDetails
	var kinds := details.placed.keys().size()
	var total := 0
	for k in details.placed:
		total += int(details.placed[k])
	if LandLook.wants_new(&"mushroom"):
		await _test_new_details(details, terrain, level)
	else:
		_check(kinds >= 14 and total > 1500, "detale lasu: %d rodzajów, %d sztuk" % [kinds, total])
		_check(int(details.placed.get("oyster", 0)) > 50 and int(details.placed.get("ghost_wall_a", 0)) > 20, "grzyby na ścianach i trzonach")

	# Gracz startuje przy latarni i stoi na ziemi.
	await _frames(30)
	var flat := Vector2(player.global_position.x - beacon.global_position.x, player.global_position.z - beacon.global_position.z)
	_check(flat.length() < 3.0, "gracz startuje przy latarni")
	_check(player.is_on_floor() and absf(player.global_position.y - pad.y) < 0.6, "gracz stoi na lądowisku")

	# --- Hammer Cap ---
	var hammer := hammers[0] as HammerCap
	for other: HammerCap in hammers:
		if other != hammer:
			other.process_mode = Node.PROCESS_MODE_DISABLED
	var ground := hammer.impact_point
	var along := (hammer.impact_point - hammer.global_position)
	along.y = 0.0
	player.global_position = ground + along.normalized().rotated(Vector3.UP, PI / 2) * 4.0 + Vector3(0, 0.5, 0)
	await _frames(20)
	var hp := player.health
	var sent := hammer.waves_sent
	await _wait_wave(hammer, sent)
	await _frames(25)
	_check(player.health < hp, "fala trafia gracza stojącego na ziemi (%.0f -> %.0f)" % [hp, player.health])

	# W powietrzu fala przechodzi pod graczem.
	player.heal(100)
	hp = player.health
	sent = hammer.waves_sent
	while hammer.state != HammerCap.State.SLAM:
		await _frames(1)
		if hammer.state == HammerCap.State.RAISE and player.is_on_floor():
			player.velocity.y = 9.0
	await _wait_wave(hammer, sent)
	await _frames(10)
	_check(player.health >= hp, "skok nad falą chroni (%.0f -> %.0f)" % [hp, player.health])

	# Strzał przerywa zamach.
	hammer.take_hit(10.0)
	_check(hammer.state == HammerCap.State.STUNNED, "trafienie ogłusza Hammer Capa")

	hammer.process_mode = Node.PROCESS_MODE_DISABLED
	await _test_world(forest, terrain, player, level)
	await _test_director(forest, terrain, player, level)
	await _test_step3(forest, terrain, player, level)
	await _test_village(forest, terrain, player, level)
	await _test_glade(forest, terrain, player, level)
	await _test_puffking(forest, terrain, player, level)
	_test_codex()

	forest.queue_free()
	GameState.run = null
	if _failures == 0:
		print("TESTY OK")
	else:
		printerr("TESTY: %d błędów" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


## Krok 2: jaskinie, Grota Zarodników, arena, serca grzybni, Shelfcapy, zarodniki pod kapeluszami.
func _test_world(forest: Node, terrain: ForestTerrain, player: Player, level: Node) -> void:
	_check(terrain.caves.size() == 3, "3 jaskinie (jest %d)" % terrain.caves.size())
	var pad := terrain.pad_center
	_check(terrain.arena.z > 0.0 and Vector2(terrain.arena.x, terrain.arena.y).distance_to(pad) > 100.0, "arena bossa daleko od lądowiska")
	_check(terrain.hearts.size() >= 10, "serca grzybni (%d)" % terrain.hearts.size())
	var mush := level.get_node("Mushrooms") as ForestMushrooms
	var bad := 0
	for g in mush.giants:
		var b: Vector3 = g["base"]
		if terrain.cave_at(b.x, b.z) >= 0 or terrain.in_arena(b.x, b.z):
			bad += 1
	_check(bad == 0, "olbrzymy nie rosną w jaskiniach ani na arenie")
	_test_giants(mush, terrain)
	var caves := level.get_node("Caves") as ForestCaves
	var space := (forest as Node3D).get_world_3d().direct_space_state
	var roofs := true
	var open := true
	var blocker := ""
	for i in terrain.caves.size():
		var c := terrain.caves[i]
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(c.x, c.w + 60.0, c.y), Vector3(c.x, c.w - 5.0, c.y), 1))
		if hit.is_empty() or (hit["position"] as Vector3).y < c.w + 3.0:
			roofs = false
		var a := terrain.cave_facing[i]
		var from := Vector3(c.x + cos(a) * (c.z + 4.0), c.w + 1.6, c.y + sin(a) * (c.z + 4.0))
		var to := Vector3(c.x, c.w + 1.6, c.y)
		var h2 := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
		if not h2.is_empty():
			open = false
			blocker = "%s/%s w %.1f m" % [(h2["collider"] as Node).get_parent().name, (h2["collider"] as Node).name, from.distance_to(h2["position"])]
	if caves.system:
		roofs = true
		open = true
		await _test_new_caves(forest, terrain, player, level, caves)
	_check(roofs, "jaskinie mają dach (promień z góry trafia w sklepienie)")
	_check(open, "wejścia do jaskiń są otwarte (do środka bez przeszkód) %s" % blocker)
	var fog := caves.cave_nodes[0].get_node_or_null("SporeFog") as Area3D
	_check(fog != null and fog.is_in_group("spore_fog"), "Grota Zarodników ma strefę zarodników")
	if fog:
		var c0 := terrain.caves[0]
		player.global_position = Vector3(c0.x, c0.w + 1.0, c0.y)
		player.velocity = Vector3.ZERO
		await _frames(8)
		_check(fog.overlaps_body(player), "strefa zarodników wykrywa gracza w grocie")
	# Schody z półek.
	var shelves := level.get_node("Shelves") as ForestShelves
	var climbable := true
	var worst := ""
	var count := 0
	for stair: Array in shelves.stairs:
		count += stair.size()
		for k in range(1, stair.size()):
			var a0: Transform3D = stair[k - 1]
			var a1: Transform3D = stair[k]
			var dy := a1.origin.y - a0.origin.y
			var dxz := Vector2(a1.origin.x - a0.origin.x, a1.origin.z - a0.origin.z).length()
			if dy > 1.3 or dxz > 3.2:
				climbable = false
				worst = "dy %.2f dxz %.2f (krok %d z %d)" % [dy, dxz, k, stair.size()]
	_check(shelves.stairs.size() >= 5 and count >= 12, "schody z Shelfcapów (%d schodów, %d półek)" % [shelves.stairs.size(), count])
	_check(climbable, "kolejne półki w zasięgu skoku (do 1,3 m w górę, do 3,2 m w bok) %s" % worst)
	var first: Transform3D = (shelves.stairs[0] as Array)[0]
	var top := first.origin + first.basis.z * 1.0
	# Krótki promień tuż nad półką (wyższa półka schodów może wisieć nad nią, jak u prawdziwych hub).
	var hit3 := space.intersect_ray(PhysicsRayQueryParameters3D.create(top + Vector3(0, 0.7, 0), top - Vector3(0, 3, 0), 1))
	_check(not hit3.is_empty() and absf((hit3["position"] as Vector3).y - first.origin.y) < 0.4, "na półce da się stanąć (kolizja na wysokości półki)")
	# Zarodniki pod kapeluszami najbliższych olbrzymów.
	var g0: Dictionary = mush.giants[0]
	player.global_position = (g0["base"] as Vector3) + Vector3(4, 1, 0)
	await _frames(80)
	var spores := level.get_node("Spores") as ForestSpores
	var on := spores.emitters.filter(func(e: GPUParticles3D) -> bool: return e.emitting)
	_check(on.size() >= 5, "zarodniki sypią się spod najbliższych kapeluszy (%d emiterów)" % on.size())


## Reżyser przeciwników, kokony i Rotling.
func _test_director(forest: Node, terrain: ForestTerrain, player: Player, level: Node) -> void:
	var director := forest.get("director") as SpawnDirector
	_check(director != null, "reżyser przeciwników działa w lesie")
	if director == null:
		return
	director.enabled = false
	# Plac wioski: płasko i bez przeszkód (kłody, głazy, pnie psują losowe miejsca).
	# Sporekini na placu na chwilę bez kolizji, żeby nie zatrzymywali szarż i biegu.
	for kin in get_tree().get_nodes_in_group("sporekin"):
		(kin as CollisionObject3D).collision_layer = 0
	var spot := terrain.village_point() + Vector3(-4.0, 0, 0)
	player.global_position = spot + Vector3(0, 0.5, 0)
	player.velocity = Vector3.ZERO
	await _frames(10)
	# Punkty spawnu: 25-45 m, poza kamerą.
	var ok := true
	var found := 0
	for i in 20:
		var p := director.find_spawn_point()
		if p == Vector3.INF:
			continue
		found += 1
		var d := Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()
		if director.is_visible(p) or d < 24.5 or d > 45.5:
			ok = false
	_check(found > 10 and ok, "kokony tylko poza kamerą, 25-45 m od gracza (%d/20)" % found)
	var seen := false
	for dist: float in [6.0, 9.0, 12.0, 15.0]:  # przed kamerą (pierwszy niezasłonięty pniem czy półką)
		var ahead: Vector3 = player.camera.global_position - player.camera.global_basis.z * dist - Vector3(0, 1.0, 0)
		if director.is_visible(ahead):
			seen = true
	_check(seen, "punkt przed kamerą liczy się jako widoczny")

	# Kokon pęka i wychodzą Rotlingi; dobiegają i gryzą.
	player.heal(100)
	var hp := player.health
	var near := terrain.surface_point(spot.x + 6.0, spot.z)
	director.spawn_pack("rotling", 2, near)
	await _frames(int(1.6 * 60) + 10)
	_check(director.alive.size() == 2 and director.alive[0] is Rotling, "z kokonu wychodzą 2 Rotlingi")
	var rot := director.alive[0] as Node3D
	var snout := (rot.get("_model") as Node3D).global_basis * Vector3.FORWARD  # pysk modelu Munchera: -Z
	_check(snout.dot(rot.global_basis.z) > 0.9, "Rotling biegnie pyskiem do przodu")
	for k in 360:
		await _frames(1)
		if player.health < hp:
			break
	_check(player.health < hp, "Rotling dobiega i gryzie (%.0f -> %.0f)" % [hp, player.health])
	# Zabicie: Mycelium Fiber, a Danger rośnie tylko z czasem.
	var run := GameState.run
	var danger := run.danger_time
	var victim := director.alive[0]
	victim.take_hit(100.0)
	await _frames(3)
	var fibers := level.get_children().filter(func(n: Node) -> bool: return n is Pickup and (n as Pickup).item_id == &"mycelium_fiber")
	_check(fibers.size() >= 1, "zabity Rotling zostawia Mycelium Fiber")
	_check(run.danger_time - danger < 2.0, "zabicie nie podnosi Danger (+%.1f s)" % (run.danger_time - danger))
	_check(not director.alive.has(victim), "zabity znika z listy reżysera")
	# Daleko zostawiony wraca do grzybni.
	var last := director.alive[0]
	var credits := director.credits
	last.global_position = player.global_position + Vector3(95, 0, 0)
	director.enabled = true
	director.elapsed = 0.0  # bez nowych grup (czas ochronny)
	await _frames(80)
	director.enabled = false
	_check(director.alive.is_empty() and director.credits > credits, "daleki Rotling wraca do grzybni, punkty wracają")

	# Skład lasu: mało stworów, żadnych Sporebatów, najwyżej dwa Spore Ticki naraz. Dziesięć minut samych zakupów.
	_check(not SpawnDirector.PACKS.any(func(p: Dictionary) -> bool: return p["kind"] == "sporebat"), "Sporebatów nie ma w lesie")
	var plan := SpawnDirector.new()
	plan.plan_ahead = true
	plan.rate_mult = SpawnDirector.FOREST_RATE
	var bought := {}
	for second in 600:
		plan.credits += plan.rate()
		var pack := plan._pick_pack()
		if not pack.is_empty():
			bought[pack["kind"]] = int(bought.get(pack["kind"], 0)) + int(pack["min"])
			plan.credits -= float(pack["cost"]) * int(pack["min"])
			plan._planned = {}
	var sum := 0
	for kind: String in bought:
		sum += bought[kind]
	_check(bought.has("rotling") and bought.has("spore_tick") and sum <= 40, "reżyser wypuszcza różne stwory, ale mało (%s na 10 min)" % bought)
	var tick_pack: Dictionary = SpawnDirector.PACKS.filter(func(p: Dictionary) -> bool: return p["kind"] == "spore_tick")[0]
	for k in 2:
		plan.alive.append(SporeTick.new())
	_check(not plan._has_room(tick_pack), "trzeci Spore Tick naraz się nie pojawi")
	for c in plan.alive:
		c.free()
	plan.free()

	# Reżyser sam kupuje grupę, gdy ma punkty.
	director.alive.clear()
	director.enabled = true
	director.elapsed = SpawnDirector.START_GRACE + 1.0
	director.credits = 40.0
	await _frames(90)
	var cocoons := level.get_children().filter(func(n: Node) -> bool: return n is SporeCocoon)
	_check(cocoons.size() >= 1 and director.credits < 40.0, "reżyser sam wypuszcza kokon za punkty")
	director.enabled = false


## Krok 3: Spore Tick, Rot Thornback, halucynacje (mgła groty, fałszywe znajdźki, fantomy, maska).
func _test_step3(forest: Node, terrain: ForestTerrain, player: Player, level: Node) -> void:
	var director := forest.get("director") as SpawnDirector
	var hall := forest.get("hallucination") as Hallucination
	_check(hall != null, "licznik halucynacji działa w lesie")
	director.enabled = false
	await _frames(int(1.7 * 60))  # niech pękną kokony z poprzedniego testu
	for c in director.alive.duplicate():
		if is_instance_valid(c):
			c.queue_free()
	director.alive.clear()
	var spot := terrain.village_point() + Vector3(-4.0, 0, 0)
	player.global_position = spot + Vector3(0, 0.5, 0)
	player.velocity = Vector3.ZERO
	player.heal(100)
	hall.value = 0.0
	await _frames(10)
	# Spore Tick skacze i dodaje halucynacji.
	var hp := player.health
	director.spawn_pack("spore_tick", 1, terrain.surface_point(spot.x + 5.0, spot.z))
	await _frames(int(1.6 * 60) + 5)
	var ticks := director.alive.filter(func(c: ForestCreature) -> bool: return c is SporeTick)
	var tick := (ticks[0] if not ticks.is_empty() else null) as SporeTick
	_check(tick != null, "z kokonu wychodzi Spore Tick")
	if tick == null:
		return
	var told := 0.0
	for k in 600:
		await _frames(1)
		if tick.state == SporeTick.State.CROUCH and (tick.get("_mark") as GroundMark).visible:
			told += 1.0 / 60.0
		if tick.hits > 0:
			break
	_check(told >= 0.7, "przed skokiem jest przysiad i czerwony krąg (%.2f s)" % told)
	_check(tick.leaps > 0 and player.health < hp and hall.value > 0.1, "Spore Tick skacze, rani i dodaje halucynacji (%.2f)" % hall.value)
	# Unik: kto wybiegnie z kręgu, gdy Tick już skacze, nie obrywa.
	player.heal(100)
	hp = player.health
	for k in 600:
		await _frames(1)
		if tick.state == SporeTick.State.LEAP:
			break
	player.global_position += (player.global_position - tick.global_position).slide(Vector3.UP).normalized().rotated(Vector3.UP, PI / 2) * 3.5
	for k in 120:
		await _frames(1)
		if tick.state != SporeTick.State.LEAP:
			break
	_check(tick.state == SporeTick.State.REST and player.health >= hp, "wyjście z kręgu chroni przed skokiem")
	var spot_sac := HeadSpot.of(tick)
	var eye := player.camera.global_position
	var before := tick.health
	tick.last_hit_point = eye.lerp(spot_sac.global_position, 0.8)
	tick.take_hit(10.0)
	_check(is_equal_approx(before - tick.health, 20.0), "trafienie w worek liczy się podwójnie")
	tick.take_hit(20.0)
	_check(not tick.dead, "Spore Tick wytrzymuje więcej niż dwa strzały")
	tick.take_hit(100.0)
	_check(tick.dead, "Spore Tick ginie")
	await _frames(30)
	# Rot Thornback szarżuje.
	player.heal(100)
	hp = player.health
	director.alive.clear()
	director.spawn_pack("rot_thornback", 1, terrain.surface_point(spot.x + 8.0, spot.z + 1.0))
	await _frames(int(1.6 * 60) + 5)
	var rts := director.alive.filter(func(c: ForestCreature) -> bool: return c is RotThornback)
	var rt := (rts[0] if not rts.is_empty() else null) as RotThornback
	_check(rt != null, "z kokonu wychodzi Rot Thornback")
	if rt == null:
		return
	for k in 1800:  # szarża po prostej może trafić w pień albo kłodę: czekamy na kolejną
		await _frames(1)
		player.velocity = Vector3.ZERO
		if player.health < hp:
			break
	_check(rt.charges > 0 and player.health <= hp - RotThornback.DAMAGE + 0.1, "Rot Thornback szarżuje i trafia (%.0f -> %.0f, szarże %d, stan %s, odległość %.1f)" % [hp, player.health, rt.charges, RotThornback.State.keys()[rt.state], rt.global_position.distance_to(player.global_position)])
	for k in 7:
		rt.take_hit(10.0)
	_check(rt.dead, "Rot Thornback pada po 7 strzałach")
	await _frames(30)
	director.alive.clear()
	# Grota Zarodników: licznik rośnie, potem fałszywe znajdźki i fantomy.
	var c0 := terrain.caves[0]
	player.heal(100)
	hp = player.health
	hall.value = 0.0
	player.global_position = Vector3(c0.x, c0.w + 1.0, c0.y)
	player.velocity = Vector3.ZERO
	await _frames(int(4.0 * 60))
	_check(hall.in_fog() and hall.value > 0.3, "w grocie halucynacje rosną (%.2f po 4 s)" % hall.value)
	hall.value = 0.99
	await _frames(int(2.0 * 60))
	_check(hall.fakes.size() >= 3, "fałszywe znajdźki (%d)" % hall.fakes.size())
	_check(hall.phantoms.size() >= 1, "fantomowi przeciwnicy (%d)" % hall.phantoms.size())
	var fake := hall.fakes[0] as Pickup
	_check(fake.phantom, "fałszywa znajdźka jest oznaczona jako fantom")
	var bag := GameState.run.used_space()
	# Podniesienie fałszywki nic nie daje (wywołanie przez interakcję gracza).
	var inter := player.interaction as ExpeditionInteraction
	player.global_position = fake.global_position + Vector3(0.6, 0.3, 0)
	inter.set("_target", {"collider": fake, "position": fake.global_position})
	inter.call("_interact")
	await _frames(3)
	_check(not is_instance_valid(fake) or fake.is_queued_for_deletion(), "fałszywa znajdźka znika przy podniesieniu")
	_check(GameState.run.used_space() == bag, "fałszywa znajdźka nic nie dodaje do plecaka")
	# Po podniesieniu jednej pozostałe dalej są śledzone (wcześniej lista się zerowała i fałszywki mnożyły).
	# Halucynacja odświeża listę co 1,5 s.
	await _frames(int(1.8 * 60))
	_check(_fake_pickups(hall).size() == hall.fakes.size() and hall.fakes.size() <= Hallucination.FAKE_MAX,
		"pozostałe fałszywki śledzone (%d w świecie, %d na liście)" % [_fake_pickups(hall).size(), hall.fakes.size()])
	# Fantom nie rani i rozwiewa się po strzale.
	var ph := hall.phantoms[0] as ForestCreature
	ph.global_position = player.global_position + Vector3(1.0, 0.2, 0)
	await _frames(120)
	_check(player.health >= hp, "fantomy nie zadają obrażeń")
	ph.take_hit(10.0)
	await _frames(2)
	_check(not is_instance_valid(ph) or ph.is_queued_for_deletion(), "fantom rozwiewa się po strzale")
	# Spore Mask: licznik nie rośnie.
	hall.value = 0.0
	GameState.upgrades[&"spore_mask"] = true
	await _frames(int(2.0 * 60))
	_check(hall.value == 0.0, "Spore Mask chroni przed halucynacjami")
	GameState.upgrades.erase(&"spore_mask")
	# Poza mgłą licznik opada.
	hall.value = 0.5
	player.global_position = spot + Vector3(0, 0.5, 0)
	await _frames(int(2.0 * 60))
	_check(hall.value < 0.45, "poza mgłą halucynacje opadają (%.2f)" % hall.value)
	await _frames(int(1.0 * 60))
	_check(_fake_pickups(hall).is_empty(), "po halucynacjach w świecie nie zostaje żadna fałszywka (%d)" % _fake_pickups(hall).size())


## Fałszywe znajdźki stojące w świecie (bez tych, które właśnie znikają).
func _fake_pickups(hall: Hallucination) -> Array:
	var level := hall.get("_level") as Node
	if level == null:
		return []
	return level.get_children().filter(func(c) -> bool:
		return c is Pickup and (c as Pickup).phantom and not c.is_queued_for_deletion())


## Krok 4: wioska Sporekinów, handel, plany, Mushroom Log, Spore Mask.
func _test_village(forest: Node, terrain: ForestTerrain, player: Player, level: Node) -> void:
	var village := level.get_node("Village") as SporekinVillage
	_check(terrain.village.z > 0.0 and village.trader != null, "wioska Sporekinów z handlarzem")
	_check(village.huts.size() >= 4 and village.folk.size() >= 3, "chatki (%d) i Sporekini (%d)" % [village.huts.size(), village.folk.size()])
	if LandLook.wants_new(&"mushroom"):
		_check(village.trader.kind == "elder" and village.folk.map(func(k: Sporekin) -> String: return k.kind) == ["moss", "twig", "leafy", "sprout"], "dziadek krzak handluje, a po placu chodzą cztery odmiany")
		forest.call("shot_fired", village.center() + Vector3(0, 1, 5), village.center() + Vector3(0, 1, -5), null)
		_check(village.folk.all(func(k: Sporekin) -> bool: return k.hiding()), "strzał w wiosce: wszyscy udają krzaczki")
	else:
		_check(village.trader.kind == "" and village.folk.all(func(k: Sporekin) -> bool: return k.kind == ""), "stary wygląd: starzy Sporekini")
	var vp := Vector2(terrain.village.x, terrain.village.y)
	_check(vp.distance_to(Vector2(terrain.arena.x, terrain.arena.y)) > terrain.arena.z + 40.0, "wioska daleko od areny bossa")
	var director := forest.get("director") as SpawnDirector
	_check(director.in_safe_zone(village.center()), "wioska to bezpieczna strefa (bez kokonów)")
	var mush := level.get_node("Mushrooms") as ForestMushrooms
	var inside := 0
	for g in mush.giants:
		var b: Vector3 = g["base"]
		if terrain.in_village(b.x, b.z):
			inside += 1
	_check(inside == 0, "olbrzymy nie rosną na placu wioski")
	# Handel.
	var run := GameState.run
	run.backpack.clear()
	run.add_item(&"crystal", 2)
	run.add_item(&"mycelium_fiber", 3)
	run.add_item(&"glow_spores", 1)
	GameState.upgrades.erase(&"plan_spore_mask")
	var mask_offer := Trades.get_offer(&"plan_spore_mask")
	_check(Trades.problem(mask_offer, run) == "", "stać nas na plan Spore Mask")
	_check(Recipes.problem(Recipes.get_recipe(&"spore_mask")).begins_with("Plan"), "bez planu receptura maski zablokowana")
	_check(Trades.buy(&"plan_spore_mask", run) and GameState.has_upgrade(&"plan_spore_mask") and run.count(&"crystal") == 0, "plan kupiony za 2 kryształy")
	_check(Trades.problem(mask_offer, run) == "Known", "plan drugi raz: Known")
	_check(Trades.buy(&"mushroom_log", run) and run.count(&"mushroom_log") == 1 and run.count(&"mycelium_fiber") == 0, "Mushroom Log do plecaka za 3 włókna + 1 zarodniki")
	_check(not Trades.buy(&"glowmoss", run), "bez włókien nie da się kupić Glowmossa")
	# Okno handlu przez interakcję z handlarzem.
	var inter := player.interaction as ExpeditionInteraction
	player.global_position = village.trader.global_position + Vector3(1.2, 0.3, 0)
	inter.set("_target", {"collider": village.trader, "position": village.trader.global_position + Vector3(0, 1, 0)})
	inter.call("_interact")
	await _frames(3)
	var panel := forest.get("trade_panel") as TradePanel
	_check(panel.visible and not player.input_enabled, "E przy handlarzu otwiera handel")
	panel.close()
	await _frames(2)
	_check(not panel.visible and player.input_enabled, "zamknięcie handlu oddaje sterowanie")
	# Receptura maski po planie.
	GameState.add_resource(&"mycelium_fiber", 3)
	GameState.add_resource(&"glow_spores", 2)
	_check(Recipes.problem(Recipes.get_recipe(&"spore_mask")) == "" and Recipes.craft(&"spore_mask") and GameState.has_upgrade(&"spore_mask"), "warsztat robi Spore Mask po planie")
	GameState.upgrades.erase(&"spore_mask")


## Krok 5: Słoneczna Polana, Rot Shepherd, nagrody (Glade Bloom, Lantern Moth).
func _test_glade(forest: Node, terrain: ForestTerrain, player: Player, level: Node) -> void:
	var glade := level.get_node("Glade") as ForestGlade
	_check(terrain.glade.z > 0.0, "Słoneczna Polana na mapie")
	var shepherd := forest.get("shepherd") as RotShepherd
	_check(shepherd != null and glade.herd.size() == 3, "Rot Shepherd z uśpionym stadem")
	if shepherd == null:
		return
	var mush := level.get_node("Mushrooms") as ForestMushrooms
	var over := 0
	for g in mush.giants:
		var b: Vector3 = g["base"]
		if terrain.in_glade(b.x, b.z, 6.0):
			over += 1
	_check(over == 0, "nad Polaną nie ma olbrzymów (wpada słońce)")
	var director := forest.get("director") as SpawnDirector
	director.enabled = false
	GameState.upgrades.erase(&"lantern_moth")
	for m in get_tree().get_nodes_in_group("lantern_moth"):
		m.queue_free()
	# Gracz daleko: pasterz śpi, stado się pasie.
	var hud := forest.get_node("HUD") as ExpeditionHud
	_check(not shepherd.awake() and glade.herd[0].dormant, "pasterz śpi, dopóki gracz nie wejdzie na Polanę")
	# Wejście na Polanę budzi pasterza i stado, pokazuje pasek zdrowia.
	var c := glade.center()
	player.global_position = c + Vector3(0, 0.5, glade.radius() * 0.6)
	player.velocity = Vector3.ZERO
	player.heal(100)
	await _frames(10)
	_check(shepherd.awake() and not glade.herd[0].dormant, "wejście na Polanę budzi pasterza i stado")
	_check(hud.boss_visible(), "pasek zdrowia Rot Shepherda na HUD")
	# Przywołuje kokony z Rotlingami.
	for k in 600:
		await _frames(1)
		if shepherd.summons > 0:
			break
	_check(shepherd.summons > 0, "pasterz przywołuje kokony z Rotlingami")
	_check(not shepherd.trap(4.0), "Snapper nie trzyma pasterza")
	# Faza 2: pierścień zgnilizny, trafienie w czasie zamachu przerywa.
	shepherd.take_hit(shepherd.max_health * 0.52)
	_check(shepherd.phase == 2, "poniżej połowy zdrowia: faza 2")
	for k in 400:
		await _frames(1)
		if shepherd.state == RotShepherd.State.CAST:
			break
	_check(shepherd.state == RotShepherd.State.CAST, "pasterz unosi kostur (ostrzeżenie)")
	var hp_before := shepherd.health
	shepherd.take_hit(10.0)
	_check(shepherd.state == RotShepherd.State.STUNNED and hp_before - shepherd.health >= 29.0, "trafienie w świecący kostur: ogłusza, 3x obrażenia")
	# Pierścień trafia gracza na ziemi.
	for r in glade.herd:
		if is_instance_valid(r):
			r.queue_free()
	for cr in director.alive.duplicate():
		if is_instance_valid(cr):
			cr.queue_free()
	director.alive.clear()
	player.heal(100)
	var hp := player.health
	player.global_position = shepherd.global_position + Vector3(6.0, 0.5, 0)
	var rings := shepherd.rings
	for k in 900:
		await _frames(1)
		player.velocity = Vector3.ZERO
		if shepherd.rings > rings and player.health < hp:
			break
	_check(shepherd.rings > rings and player.health < hp, "pierścień zgnilizny rani gracza na ziemi (%.0f -> %.0f)" % [hp, player.health])
	# Śmierć: Polana oczyszczona, nagrody, towarzysz.
	shepherd.take_hit(10000.0)
	await _frames(5)
	_check(glade.cleared, "po pokonaniu pasterza Polana się oczyszcza")
	var seeds := level.get_children().filter(func(n: Node) -> bool: return n is Pickup and (n as Pickup).item_id == &"seed_glade_bloom")
	_check(seeds.size() == 1 and (seeds[0] as Pickup).amount == 3, "nagroda: 3 nasiona Glade Bloom")
	_check(GameState.has_upgrade(&"lantern_moth") and get_tree().get_first_node_in_group("lantern_moth") != null, "nagroda: towarzysz Lantern Moth")
	_check(director.in_safe_zone(c), "oczyszczona Polana jest bezpieczna")
	await _frames(5)
	_check(not hud.boss_visible(), "pasek zdrowia znika po walce")
	_check(PlantCatalog.get_plant(&"glade_bloom") != null, "Glade Bloom da się posadzić w bazie (gatunek w katalogu)")


## Krok 6: arena, The Puffking (toczenie, chmura, rozpad na 3 purchawki), nagrody, latarnia na arenie.
func _test_puffking(forest: Node, terrain: ForestTerrain, player: Player, level: Node) -> void:
	var pk := forest.get("puffking") as Puffking
	_check(pk != null and not pk.awake(), "The Puffking śpi na arenie")
	if pk == null:
		return
	var director := forest.get("director") as SpawnDirector
	director.enabled = false
	for c in director.alive.duplicate():
		if is_instance_valid(c):
			c.queue_free()
	director.alive.clear()
	var hud := forest.get_node("HUD") as ExpeditionHud
	var ac := terrain.arena_point()
	player.heal(100)
	player.global_position = ac + Vector3(0, 0.5, terrain.arena.z * 0.6)
	player.velocity = Vector3.ZERO
	await _frames(10)
	_check(pk.awake() and hud.boss_visible(), "wejście na arenę budzi Puffkinga, pasek zdrowia na HUD")
	_check(director.boss_pause, "w walce z bossem reżyser nie dosyła stworzeń")
	# Toczy się na gracza.
	var hp := player.health
	for k in 600:
		await _frames(1)
		player.velocity = Vector3.ZERO
		if player.health < hp:
			break
	_check(pk.rolls > 0 and player.health < hp, "Puffking toczy się i trafia (%.0f -> %.0f)" % [hp, player.health])
	# Chmura: otwory świecą (2x obrażenia), potem obrażenia i halucynacje w chmurze.
	for k in 900:
		await _frames(1)
		if pk.state == Puffking.State.PUFF_WINDUP:
			break
	_check(pk.state == Puffking.State.PUFF_WINDUP, "przed chmurą otwory rozbłyskują")
	var before := pk.health
	pk.take_hit(10.0)
	_check(is_equal_approx(before - pk.health, 20.0), "trafienie w świecące otwory: 2x obrażenia")
	var hall := forest.get("hallucination") as Hallucination
	hall.value = 0.0
	player.heal(100)
	player.global_position = pk.global_position + Vector3(4.5, 0.5, 0)
	for k in 200:
		await _frames(1)
		player.velocity = Vector3.ZERO
		if pk.state == Puffking.State.PUFF and player.health < 95.0:
			break
	_check(player.health < 100.0 and hall.value > 0.0, "chmura zarodników rani i dodaje halucynacji")
	# Faza 2: pęka na 3 purchawki.
	player.global_position = ac + Vector3(0, 0.5, terrain.arena.z * 0.8)
	pk.take_hit(pk.max_health)
	await _frames(5)
	_check(pk.phase == 2 and pk.minis.size() == 3, "przy połowie zdrowia pęka na 3 purchawki")
	_check(hud.boss_visible() and pk.fight_fraction() <= 0.5, "pasek bossa liczy też purchawki")
	player.heal(100)
	hp = player.health
	for k in 600:
		await _frames(1)
		if player.health < hp:
			break
	_check(player.health < hp, "purchawki gonią gracza i wybuchają (%.0f -> %.0f)" % [hp, player.health])
	# Wybuch rani inne purchawki (zwabianie na siebie).
	var alive := pk.minis.filter(func(m) -> bool: return is_instance_valid(m) and not (m as MiniPuff).dead)
	if alive.size() >= 2:
		var a := alive[0] as MiniPuff
		var b := alive[1] as MiniPuff
		b.global_position = a.global_position + Vector3(1.0, 0, 0)
		var bhp := b.health
		a.take_hit(1000.0)
		await _frames(2)
		_check(not is_instance_valid(b) or b.dead or b.health < bhp, "wybuch purchawki rani sąsiednią")
	for m in pk.minis:
		if is_instance_valid(m) and not m.dead:
			m.take_hit(1000.0)
	await _frames(10)
	_check(pk.dead and forest.get("boss_defeated") == true, "wszystkie purchawki zniszczone: boss pokonany")
	var seeds := level.get_children().filter(func(n: Node) -> bool: return n is Pickup and (n as Pickup).item_id == &"seed_cluster_shroom")
	_check(seeds.size() == 1 and (seeds[0] as Pickup).amount == 3, "nagroda: 3 nasiona Cluster Shroom")
	_check(GameState.has_upgrade(&"forest_stage2"), "etap 2 lasu odblokowany")
	await _frames(int(3.3 * 60))
	var beacon := level.get_node("EvacBeacon") as Node3D
	_check(Vector2(beacon.global_position.x - ac.x, beacon.global_position.z - ac.z).length() < terrain.arena.z, "latarnia ewakuacji przylatuje na arenę")
	_check(not director.boss_pause and not hud.boss_visible(), "po walce reżyser wraca, pasek znika")
	# Cluster Shroom: wybuch + 3 mniejsze bomby.
	var boom := BoomPlant.new()
	boom.cluster = true
	level.add_child(boom)
	boom.global_position = ac + Vector3(-6, 0.1, -6)
	await _frames(int(1.1 * 60))
	var smalls := level.get_children().filter(func(n: Node) -> bool: return n is BoomPlant and (n as BoomPlant).scale_factor < 1.0)
	_check(smalls.size() == 3, "Cluster Shroom rozrzuca 3 mniejsze bomby")
	_check(RunState.THROWABLES.has(&"seed_cluster_shroom"), "Cluster Shroom można rzucać (druga ręka)")


## Krok 7: baza danych lasu (fakty odkrywane w walce i w wiosce).
func _test_codex() -> void:
	var ids := [&"rotling", &"spore_tick", &"rot_thornback", &"hammer_cap", &"sporekin",
		&"rot_shepherd", &"puffking", &"mycelium_fiber", &"glade_bloom", &"cluster_shroom", &"mushroom_log"]
	var all_forest := true
	for id in ids:
		if not Codex.is_forest(id):
			all_forest = false
	_check(all_forest, "11 wpisów lasu w bazie danych")
	# Stary zapis ze Sporebatem: nic się nie psuje, a procenty dalej dochodzą do 100.
	var old_save := {&"sporebat": ["scan", "hit"]}
	for id in Codex.ENTRIES:
		if Codex.is_forest(id) or not Codex.is_biome(id):
			old_save[id] = (Codex.ENTRIES[id]["facts"] as Array).map(func(f: Dictionary) -> String: return f["how"])
	_check(not Codex.has_entry(&"sporebat") and Codex.completion(old_save, 2, true) == 100, "bez Sporebata bazę danych da się zapełnić w całości")
	_check(GameState.knows(&"rotling", "kill") and GameState.knows(&"puffking", "kill") and GameState.knows(&"rot_shepherd", "kill"), "pokonanie stworzeń i bossów odkrywa fakty")
	_check(GameState.knows(&"spore_tick", "bite") and GameState.knows(&"sporekin", "trade"), "ugryzienie Ticka i handel odkrywają fakty")
	_check(GameState.knows(&"hammer_cap", "wave"), "fala Hammer Capa odkrywa fakt")
	_check(GameState.knows(&"sporekin", "visit"), "wizyta w wiosce odkrywa fakt")
	_check(GameState.knows(&"cluster_shroom", "boom"), "rzut Cluster Shroomem odkrywa fakt")
	_check(ExpeditionPrep.forest_open(), "w buildzie testowym las dostępny na ekranie wyprawy")


func _wait_wave(hammer: HammerCap, sent: int) -> void:
	for i in 400:
		if hammer.waves_sent > sent:
			return
		await _frames(1)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		printerr("  FAIL ", label)
