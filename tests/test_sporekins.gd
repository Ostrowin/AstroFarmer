extends Node
## Leśne Sporekiny na sztucznym placu: siatki z kształtami mieszanymi, chód, śpiew, strach, mruganie, dziadek handlarz.
## Wioskę w grze sprawdza test_forest z "-- look=new".
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_sporekins.tscn

var _failures := 0
var _player: Player
var _kins: Array[Sporekin] = []
var _steps := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_path = "user://test_sporekins_save.json"
	GameState.new_game(7)
	GameState.start_run({}, {"biome": &"mushroom"})
	_player = (load("res://scenes/player/player_expedition.tscn") as PackedScene).instantiate() as Player
	add_child(_player)
	_player.input_enabled = false
	_player.set_physics_process(false)
	_player.global_position = Vector3(0, 0, 40)
	for who: String in Sporekin.FOLK.FOLK:
		var m: ArrayMesh = Sporekin.FOLK.moving(who)
		var bad := 0
		for s in m.get_surface_count():
			for list: Array in [m.surface_get_arrays(s)] + m.surface_get_blend_shape_arrays(s):
				for n: Vector3 in list[Mesh.ARRAY_NORMAL]:
					bad += 0 if n.is_finite() and absf(n.length() - 1.0) < 0.1 else 1
		var faces := m.get_faces().size() / 3
		_check(m.get_blend_shape_count() == 5 and m.get_surface_count() == 2 and bad == 0, "%s: siatka z pięcioma ruchami (złych normalnych %d)" % [who, bad])
		_check(faces < (17000 if who == "elder" else 9000), "%s: uproszczona siatka (%d trójkątów)" % [who, faces])
	var kins: Array[Sporekin] = []
	for i in 5:
		var k := Sporekin.new()
		k.kind = Sporekin.FOLK.FOLK[i]
		k.trader = k.kind == "elder"
		k.plaza_radius = 8.0
		add_child(k)
		k.global_position = Vector3(cos(i * TAU / 5.0), 0, sin(i * TAU / 5.0)) * (6.0 if i < 4 else 2.6)
		k.set_process(false)  # czas liczy _step(), żeby wynik nie zależał od szybkości komputera
		kins.append(k)
	_kins = kins
	var elder := kins[4]
	var start := kins.map(func(k: Sporekin) -> Vector3: return k.global_position)
	var walked := {}
	var sang := {}
	var blinked := {}
	var stride := [0.0, 0.0]
	var outside := 0
	for f in 60 * 45:
		await _step()
		for i in 5:
			var k := kins[i]
			if k.walking():
				walked[i] = true
			if float(k._weights.get("blink", 0.0)) > 0.5:
				blinked[i] = true
			stride = [maxf(stride[0], k._weights.get("right", 0.0)), maxf(stride[1], k._weights.get("left", 0.0))]
			if Vector2(k.global_position.x, k.global_position.z).length() > 8.8:
				outside += 1
	_check(walked.size() == 4 and not walked.has(4), "cztery odmiany chodzą, dziadek zostaje przy ognisku %s" % [walked.keys()])
	_check(stride[0] > 0.8 and stride[1] > 0.8, "krok lewą i prawą nogą")
	_check(outside == 0, "nikt nie schodzi z placu")
	# Dymek z nutką wypada losowo, więc test daje go każdemu sam.
	for k in kins:
		k.say("♪")
	for f in 60:
		await _step()
		for i in 5:
			if float(kins[i]._weights.get("sing", 0.0)) > 0.7:
				sang[i] = true
	_check(sang.size() == 5, "dymek z nutką: śpiewają wszyscy (%d z 5)" % sang.size())
	_check(blinked.size() == 5, "wszyscy mrugają (%d z 5)" % blinked.size())
	_check(elder.global_position.distance_to(start[4]) < 0.01, "dziadek stoi na swoim miejscu")
	# Strach.
	kins[0].hear_shot(Vector3(0, 1, 5), Vector3(0, 1, -5))
	await _wait(0.6)
	_check(kins[0].hiding() and float(kins[0]._weights.get("fear", 0.0)) > 0.95, "strzał: zamyka płaszcz i udaje krzaczek")
	_check(not kins[0].walking(), "krzaczek nie chodzi")
	_check(await _until(func() -> bool: return not kins[0].hiding() and float(kins[0]._weights["fear"]) < 0.05, 8.0), "po chwili wychodzi z przebrania")
	kins[1].hear_shot(Vector3(200, 1, 0), Vector3(180, 1, 0))
	_check(not kins[1].hiding(), "daleki strzał nie straszy")
	var k := kins[2]
	k._calm = 0.0
	k.set("_goal", Vector3.INF)
	_player.global_position = k.global_position + Vector3(3, 0, 0)
	_player.velocity = Vector3(-6, 0, 0)
	await _wait(0.3)
	_check(not k.hiding(), "spokojne podejście nie straszy")
	_player.sprinting = true
	await _wait(0.3)
	_check(k.hiding(), "gracz biegnący prosto na niego straszy")
	_player.sprinting = false
	_player.velocity = Vector3.ZERO
	# Dziadek handluje jak dotąd.
	_check(elder.is_in_group("sporekin") and elder.trader and elder.get_scan_info()["name"] == "Sporekin Trader", "dziadek jest handlarzem")
	elder.say("?")
	_check(elder._bubble.visible and elder._bubble.position.y > 2.4, "dymek z emocją nad koroną dziadka")
	# Stary wygląd bez zmian.
	var old := Sporekin.new()
	add_child(old)
	await _wait(0.2)
	_check(old.kind == "" and old._model != null and old._folk == null, "bez nowego wyglądu zostaje stary Sporekin")
	GameState.run = null
	if _failures == 0:
		print("TESTY OK")
	else:
		printerr("TESTY: %d błędów" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


## Jedna sześćdziesiąta sekundy życia wioski.
func _step() -> void:
	for k in _kins:
		k._process(1.0 / 60.0)
	_steps += 1
	if _steps % 5 == 0:
		await get_tree().physics_frame


func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await _step()


func _until(done: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if done.call():
			return true
		await _step()
	return bool(done.call())


func _check(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	if not ok:
		_failures += 1
