extends Node
## Nowy wygląd łąki (MeadowLook): nic nie stoi na znajdźkach, przy norze i lądowisku, do krateru da się wejść,
## a w starym wyglądzie nic się nie zmienia.
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_meadow_look.tscn

const TEST_SAVE := "user://test_meadow_look_save.json"

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_path = TEST_SAVE
	for world in [4242, 77]:
		for preview: bool in [false, true]:
			await _meadow(world, preview)
	for world in [11, 905, 31337, 60606]:  # sam układ
		await _meadow(world, false, false)
	MeadowLook.preview = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	print("TESTY OK" if _failures == 0 else "BŁĘDY: %d" % _failures)
	get_tree().quit(1 if _failures else 0)


## `preview`: wszystkie części naraz; bez tego tylko przyjęte przez autora, jak w grze.
func _meadow(world: int, preview: bool, hunt := true) -> void:
	print("świat %d, %s" % [world, "cała próba" if preview else "tylko przyjęte części"])
	MeadowLook.preview = preview
	GameState.new_game(world)
	GameState.start_run({}, {"biome": &"meadow", "level": 1})
	var md := (load("res://scenes/levels/expedition_meadow.tscn") as PackedScene).instantiate()
	md.set("return_scene", "")
	add_child(md)
	var level := md.get_node("Level") as Node3D
	var look := md.get_node("MeadowLook") as MeadowLook
	var dn := md.get("day_night") as DayNight
	_check(not look.active and look.get_child_count() == 0 and _predators(level) == [false], "stary wygląd: nic nowego, w norze Thornback")
	var air := (level.get_node("Bioluminescence") as Bioluminescence).get("_particles") as Array
	var old_motes := air.map(func(p: GPUParticles3D) -> Mesh: return p.draw_pass_1)
	dn.set_look_new(true)
	await _steps(5)
	_check(look.active and look.has_node("Crater") and _predators(level) == [true], "nowy wygląd: krater i Weepstalker zamiast Thornbacka")
	_check(look.has_node("Grass") and int(look.counts.get("grass", 0)) > 400000, "gęsta trawa i nowa ziemia (%s kęp)" % look.counts.get("grass", 0))
	_check(air.size() == 2 and air.all(func(p: GPUParticles3D) -> bool: return _round_mote(p.draw_pass_1)), "świetliki są okrągłe i znikają tuż przed kamerą")
	_places(world, md, level, look)
	await _night(level, look)
	if hunt:
		await _hunt(md, level)
	dn.set_look_new(false)
	await _steps(5)
	_check(not look.active and not (look.get_node("Crater") as Node3D).visible, "powrót do starego wyglądu chowa krater")
	_check(air.map(func(p: GPUParticles3D) -> Mesh: return p.draw_pass_1) == old_motes, "powrót do starego wyglądu przywraca stare świetliki")
	_check(level.find_children("NightHalo", "MeshInstance3D", true, false).all(func(n: Node) -> bool: return not (n as Node3D).visible), "powrót do starego wyglądu chowa poświaty znajdziek")
	_check(look.get_children().all(func(n: Node) -> bool: return not n is Node3D or not (n as Node3D).visible), "powrót do starego wyglądu chowa nowe drzewa i skały")
	_check(((level.get_node("TreeScatter").get_child(0)) as Node3D).is_visible_in_tree(), "stare drzewa wracają")
	md.queue_free()
	await _steps(3)
	GameState.finish_run(false)


## Nocą kolory drzew i skał są mocniejsze, a w dzień dokładnie takie jak w palecie; każda znajdźka i krzew ma poświatę.
func _night(level: Node3D, look: MeadowLook) -> void:
	var clock := GameState.time_of_day
	var m := look.get("_mats")["ribbon_red"] as ShaderMaterial
	var day := Color(MeadowLook.PALETTES["ribbon_red"][1][1])
	GameState.time_of_day = 0.42
	await _steps(2)
	var noon := (m.get_shader_parameter("high") as PackedColorArray)[1]
	GameState.time_of_day = 0.93
	await _steps(2)
	var dark := (m.get_shader_parameter("high") as PackedColorArray)[1]
	_check(noon.is_equal_approx(day) and dark.s > day.s + 0.1 and is_equal_approx(dark.v, day.v), "nocą mocniejsze kolory drzew, w dzień bez zmian")
	GameState.time_of_day = clock
	await _steps(2)
	var things := level.get_children().filter(func(n: Node) -> bool: return n is Pickup or n is WildBush)
	_check(things.size() > 20 and things.all(func(n: Node) -> bool: return n.has_node("NightHalo")), "każda znajdźka i krzew ma nocną poświatę (%d)" % things.size())


func _round_mote(mesh: Mesh) -> bool:
	var m := (mesh as QuadMesh).material as StandardMaterial3D
	return m.albedo_texture != null and m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and m.distance_fade_mode == BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA


## Czy kolejne drapieżniki to Weepstalkery.
func _predators(level: Node) -> Array:
	return level.get_children().filter(func(n: Node) -> bool: return n is Creature and not n.is_queued_for_deletion()).map(func(n: Node) -> bool: return n is Weepstalker)


## Wielki drapieżnik ma dojść do farmera między drzewami, a nie utknąć na pierwszym pniu.
func _hunt(md: Node, level: Node3D) -> void:
	var beast := level.get_children().filter(func(n: Node) -> bool: return n is Weepstalker)[0] as Weepstalker
	var player := md.get_node("Player") as Player
	player.set_physics_process(false)
	GameState.run.add_danger_time(RunState.DANGER_LEVEL_SECONDS * 2.0)
	for goal: Vector3 in [Vector3(40, 0.1, -20), Vector3(-45, 0.1, -40)]:
		player.global_position = goal
		player.health = player.max_health
		var start := Time.get_ticks_msec()
		var way := beast.global_position.distance_to(goal)
		while Time.get_ticks_msec() - start < 30000 and beast.state != Creature.State.WINDUP:
			await get_tree().physics_frame
		_check(beast.state == Creature.State.WINDUP, "Weepstalker dochodzi do farmera (%d m w %.0f s)" % [int(way), (Time.get_ticks_msec() - start) / 1000.0])
		while beast.state == Creature.State.WINDUP:
			await get_tree().physics_frame


func _steps(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame


func _places(world: int, md: Node, level: Node3D, look: MeadowLook) -> void:
	var space := (md as Node3D).get_world_3d().direct_space_state
	_check(int(look.counts.get("ribbon", 0)) > 40 and int(look.counts.get("parasol", 0)) > 15, "świat %d: drzewa łąki stoją (%s)" % [world, look.counts])
	var blocked := []
	for group: String in ["PickupSpots", "BushSpots", "ArtifactSpots"]:
		for spot: Node3D in level.get_node(group).get_children():
			var above := spot.global_position + Vector3(0, 12, 0)
			var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(above, spot.global_position - Vector3(0, 1, 0), 1))
			if not _open(space, spot.global_position, 0.8) or (down and (down["position"] as Vector3).y > 0.4):
				blocked.append("%s/%s" % [group, spot.name])
	_check(blocked.is_empty(), "świat %d: żadna znajdźka nie leży w drzewie, skale ani wale krateru %s" % [world, blocked])
	var ring := true
	for i in 12:
		ring = ring and _open(space, Vector3(0, 0, -62) + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 12.0) * 9.0, 1.0)
		ring = ring and _open(space, Vector3(0, 0, 68) + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 12.0) * 6.0, 1.0)
	_check(ring, "świat %d: przy norze i lądowisku jest wolne miejsce" % world)
	var pad := true
	for r: float in [4.0, 6.0, 8.0]:
		for i in 16:
			pad = pad and _open(space, Vector3(0, 0, 68) + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 16.0) * r, 1.0)
	_check(pad, "świat %d: na lądowisku i wokół niego nic nie stoi" % world)
	# Wejście do krateru: od strony lądowiska do ręki bez stromego progu.
	var center := (level.get_node("Places/Crater") as Node3D).global_position
	var crater := look.get_node("Crater") as Node3D
	var top := 0.0
	for i in 40:
		var p := crater.global_transform * Vector3(-0.16 * (19.0 - i * 0.38), 0, 19.0 - i * 0.38)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, 20, p.z), Vector3(p.x, -2, p.z), 1))
		top = maxf(top, (hit["position"] as Vector3).y if hit else 99.0)
	_check(top < 0.7, "świat %d: do krateru da się wejść (najwyższy próg %.2f m)" % [world, top])
	var entry := true
	for i in 9:  # przed wejściem, od progu na zewnątrz
		entry = entry and _open(space, crater.global_transform * Vector3(-0.16 * (19.0 + i * 0.7), 0, 19.0 + i * 0.7), 1.5)
	_check(entry, "świat %d: przed wejściem do krateru jest wolne przejście" % world)
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(crater.global_transform * Vector3(0, 1.2, -4), crater.global_transform * Vector3(0, 1.2, -20), 1))
	_check(not wall.is_empty(), "świat %d: wał krateru jest twardy" % world)
	_check(center.distance_to(crater.global_position) < 0.1, "świat %d: krater stoi w swoim miejscu" % world)


## Czy w tym miejscu, na wysokości farmera, nie ma nic twardego.
func _open(space: PhysicsDirectSpaceState3D, at: Vector3, radius: float) -> bool:
	var ball := SphereShape3D.new()
	ball.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = Vector3(at.x, at.y + radius + 0.35, at.z)
	query.collision_mask = 1
	return space.intersect_shape(query, 4).filter(func(h: Dictionary) -> bool: return (h["collider"] as Node).is_in_group("obstacle")).is_empty()


func _check(ok: bool, label: String) -> void:
	print("  ok   ", label) if ok else printerr("  FAIL ", label)
	if not ok:
		_failures += 1
