extends Node
## Weepstalker, wielki drapieżnik łąki: sen, wstawanie, cios wstęgami i unik, pułapki, czuły punkt, ucieczka, śmierć.
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_weepstalker.tscn

const TEST_SAVE := "user://test_weepstalker_save.json"

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_path = TEST_SAVE
	GameState.new_game(4242)
	GameState.start_run({}, {"biome": &"meadow", "level": 1})
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(200, 1, 200)
	shape.position.y = -0.5
	floor_body.add_child(shape)
	add_child(floor_body)
	var player := (load("res://scenes/player/player_expedition.tscn") as PackedScene).instantiate() as Player
	player.position = Vector3(0, 0.1, 20)
	add_child(player)
	player.input_enabled = false
	player.set_physics_process(false)
	var beast := Weepstalker.new()
	beast.position = Vector3(0, 0.1, 0)
	add_child(beast)
	await _wait(0.5)
	_check(beast is Creature and beast.get_scan_info()["id"] == &"weepstalker", "Weepstalker zachowuje się jak Creature")
	_check(beast.state == Creature.State.SLEEP and not beast.is_up(), "śpi jako drzewo")
	_check(not (beast.get("_zzz") as Label3D).visible, "nad śpiącym nie ma napisu, ma wyglądać jak drzewo")
	_check(beast.get("_tell") == 0.0 and _arm_color(beast).is_equal_approx(Color(Weepstalker.COLORS[1][1])), "śpiący nie świeci zapowiedzią")

	# Pocisk trafia w widoczne ciało i w kroplę.
	var space := beast.get_world_3d().direct_space_state
	for height: float in [1.0, 2.6, 4.5]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0, height, 12), Vector3(0, height, -12), 4))
		_check(hit.get("collider") == beast, "strzał na wysokości %.1f m trafia" % height)
	var spot := HeadSpot.of(beast)
	_check(spot != null and spot.radius <= 0.45, "ma mały czuły punkt")
	_check(spot.ray_hit(spot.global_position + Vector3(0, 0, 10), Vector3.FORWARD) > 0.0 and spot.ray_hit(spot.global_position + Vector3(0, 1.0, 10), Vector3.FORWARD) < 0.0, "w czuły punkt trzeba wycelować")

	# Podejście budzi, ale najpierw wstaje.
	player.global_position = Vector3(0, 0.1, 4.5)
	await _wait(0.2)
	var start := beast.global_position
	_check(beast.state == Creature.State.CHASE, "podejście go budzi")
	_check(beast.pace < 0.5, "najpierw wstaje, potem rusza")
	await _wait(0.6)
	_check(Vector2(beast.global_position.x - start.x, beast.global_position.z - start.z).length() < 1.0 and player.health == player.max_health, "gdy wstaje, nie biegnie i nie bije")
	_check(await _until(func() -> bool: return beast.state == Creature.State.WINDUP, 4.0), "bierze zamach")
	_check(beast.is_up(), "bije dopiero, gdy stoi")
	_check(await _until(func() -> bool: return beast.get("_tell") == 1.0, 0.3) and beast.state == Creature.State.WINDUP and _arm_color(beast).is_equal_approx(Weepstalker.EYES), "w zamachu bijące wstęgi świecą kolorem oczu")
	_check((beast.get("_skin").get_shader_parameter("high") as PackedColorArray)[1].is_equal_approx(Color(Weepstalker.COLORS[1][1])), "pozostałe wstęgi nie świecą")
	var before := player.health
	_check(await _until(func() -> bool: return beast.state != Creature.State.WINDUP, 2.0) and player.health == before - beast.attack_damage, "cios wstęgą zabiera %d zdrowia" % int(beast.attack_damage))
	_check(await _until(func() -> bool: return beast.get("_tell") == 0.0, 0.4), "po ciosie wstęgi szybko gasną")
	_check(await _until(func() -> bool: return beast.state == Creature.State.WINDUP, 5.0), "bije drugi raz")
	before = player.health
	player.global_position = beast.global_position + Vector3(0, 0, 9)
	await _until(func() -> bool: return beast.state != Creature.State.WINDUP, 2.0)
	_check(player.health == before, "zamach zostawia czas na unik")
	_check(await _until(func() -> bool: return spot.global_position.y > 1.2 and spot.global_position.y < 3.6, 1.0), "kropla wisi na wysokości strzału (%.1f m)" % spot.global_position.y)

	# Ogłuszenie, pułapka, ucieczka i śmierć jak u Thornbacka.
	beast.stun(0.4)
	_check(beast.state == Creature.State.STUNNED, "da się ogłuszyć")
	_check(await _until(func() -> bool: return beast.state == Creature.State.FLEE, 1.5), "po ogłuszeniu ucieka")
	_check(beast.trap(0.3) and not beast.trap(0.3), "Snapper łapie go raz")
	beast.take_hit(beast.max_health * 0.8)
	_check(beast.state == Creature.State.FLEE, "ranny ucieka")
	_check(beast.take_hit(500.0) and beast.is_dead() and not beast.is_in_group("creature"), "śmiertelny strzał")
	await _wait(0.3)
	_check(get_children().filter(func(n: Node) -> bool: return n is Pickup).size() == 1, "zostawia kolce")
	_check(not beast.trap(1.0) and not beast.take_hit(1.0), "martwego nie da się złapać ani trafić")

	# Danger budzi go sam z siebie.
	var second := Weepstalker.new()
	second.position = Vector3(60, 0.1, 60)
	add_child(second)
	await _wait(0.2)
	GameState.run.add_danger_time(RunState.DANGER_LEVEL_SECONDS)
	_check(await _until(func() -> bool: return second.state == Creature.State.WANDER, 1.0), "Danger 1: patroluje")
	GameState.run.add_danger_time(RunState.DANGER_LEVEL_SECONDS)
	_check(await _until(func() -> bool: return second.state == Creature.State.CHASE, 1.0), "Danger 2: poluje z daleka")
	await _wait(2.5)
	_check(second.velocity.length() > 3.0 and second.is_on_floor(), "biegnie po ziemi")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	print("TESTY OK" if _failures == 0 else "BŁĘDY: %d" % _failures)
	get_tree().quit(1 if _failures else 0)


func _arm_color(beast: Weepstalker) -> Color:
	return (beast.get("_hit_skin").get_shader_parameter("high") as PackedColorArray)[1]


func _until(done: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if done.call():
			return true
		await get_tree().physics_frame
	return done.call()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _check(ok: bool, label: String) -> void:
	print("  ok   ", label) if ok else printerr("  FAIL ", label)
	if not ok:
		_failures += 1
