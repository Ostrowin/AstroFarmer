extends Node
## Zrzuty do oceny śladów i odginania roślin: farmer przechodzi kawałek drogi (stałe ziarna światów), kamera patrzy
## na niego w trakcie i na ścieżkę za nim. Łąka wyprawy: trawa w dzień i nocą. Las: grzybnia nocą. Szczyty: śnieg w dzień.
## Uruchom (z oknem):
##   Godot_v4.7.2-stable_win64.exe --path . --windowed --resolution 1600x900 --fixed-fps 60 res://tests/_trail_shots.tscn
## Wynik: art/source/sketches/trail_*.png. Po "--": out=FOLDER, only=base,forest,peaks,
## trails=off (bez mapy śladów i odginania: kadry „przed” na tym samym kodzie).

const MEADOW := preload("res://scenes/levels/expedition_meadow.tscn")
const FOREST := preload("res://scenes/levels/expedition_mushroom.tscn")
const PEAKS := preload("res://scenes/levels/expedition_peaks.tscn")
const OUT := "res://art/source/sketches/trail_%s.png"
const WALK_SPEED := 4.0

var _out := ProjectSettings.globalize_path(OUT)
var _cam: Camera3D
var _only := PackedStringArray(["base", "forest", "peaks"])
var _trails := true


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.substr(4).path_join(OUT.get_file())
			DirAccess.make_dir_recursive_absolute(arg.substr(4))
		elif arg.begins_with("only="):
			_only = arg.substr(5).split(",")
		elif arg == "trails=off":
			_trails = false
	GameState.save_path = "user://test_trail_shots.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	if "base" in _only:
		await _base()
	if "forest" in _only:
		await _forest()
	if "peaks" in _only:
		await _peaks()
	get_tree().quit()


## Łąka wyprawy (gęsta trawa świecąca nocą; w bazie kępy są rzadkie).
func _base() -> void:
	GameState.new_game(4242)
	GameState.start_run({}, {"biome": &"meadow"})
	var m := MEADOW.instantiate()
	m.set("return_scene", "")
	add_child(m)
	await _frames(5)
	if m.get("director"):
		(m.get("director") as Object).set("enabled", false)
	_hide_hud(m)
	var player := m.get_node("Player") as Node3D
	(m.get("day_night") as DayNight).drive_clock = false
	var ground := func(x: float, z: float) -> Vector3: return Vector3(x, 0.0, z)
	# Przez środek kępy trawy (źdźbła rosną kępami) najbliżej wybranego miejsca łąki.
	var spot := _grass_spot(m, player.global_position + Vector3(-18.0, 0, 17.0))
	var dir := Vector3(-0.8, 0, 0.6).normalized()
	var a := spot - dir * 4.0
	var b := spot + dir * 5.0
	GameState.time_of_day = 0.42
	await _walk(player, a, b, ground, 4.0 / 9.0)
	_look(spot + Vector3(-dir.z, 0, dir.x) * 2.6 + Vector3(0, 1.3, 0) - dir * 0.5, spot + Vector3(0, 0.35, 0))
	await _shot("1_base_grass_day", 0.42, 2)
	await _shot("1b_base_grass_night", 0.93, 60)
	GameState.time_of_day = 0.42
	await _walk(player, player.global_position, b, ground, 1.0)
	player.global_position = b + dir * 14.0
	_look(b + dir * 1.5 + Vector3(0, 1.6, 0) + Vector3(-dir.z, 0, dir.x) * 0.6, spot)
	await _shot("2_base_path_day", 0.42, 2)
	await _shot("3_base_path_night", 0.93, 60)
	m.queue_free()
	await _frames(5)


func _forest() -> void:
	GameState.new_game(777)
	GameState.start_run({}, {"biome": &"mushroom"})
	var f := FOREST.instantiate()
	f.set("return_scene", "")
	add_child(f)
	await _frames(5)
	if f.get("director"):
		(f.get("director") as Object).set("enabled", false)
	_hide_hud(f)
	(f.get("day_night") as DayNight).drive_clock = false
	var terr := f.get_node("Level/Terrain") as ForestTerrain
	var player := f.get_node("Player") as Node3D
	var d := Vector2(terr.pad_center).normalized() if Vector2(terr.pad_center).length() > 1.0 else Vector2(1, 0)
	var c := Vector2(terr.pad_center) - d * 40.0
	var side := Vector2(-d.y, d.x)
	var a2 := c - side * 6.0
	var b2 := c + side * 6.0
	var ground := func(x: float, z: float) -> Vector3: return terr.surface_point(x, z)
	GameState.time_of_day = 0.93
	await _walk(player, ground.call(a2.x, a2.y), ground.call(b2.x, b2.y), ground, 1.0)
	var mid := ground.call(c.x, c.y) as Vector3
	player.global_position = ground.call(b2.x, b2.y) + Vector3(side.x, 0, side.y) * 14.0
	_look(ground.call(c.x + side.x * 3.0, c.y + side.y * 3.0) + Vector3(0, 2.4, 0), ground.call(c.x - side.x, c.y - side.y))
	await _shot("4_forest_trail_night", 0.93, 2)
	await _shot("4a_forest_trail_day", 0.42, 2)
	GameState.time_of_day = 0.93
	_look(mid + Vector3(side.x, 0, side.y) * 0.9 + Vector3(0, 1.7, 0), mid)
	await _shot("4b_forest_close", 0.93, 2)
	await _shot("4c_forest_close_later", 0.93, 40)
	_look(ground.call(c.x + side.x * 3.0, c.y + side.y * 3.0) + Vector3(0, 2.4, 0), ground.call(c.x - side.x, c.y - side.y))
	await _frames(200)
	await _shot("5_forest_trail_night_4s", 0.93, 2)
	await _frames(420)
	await _shot("5b_forest_trail_gone", 0.93, 2)
	f.queue_free()
	await _frames(5)


func _peaks() -> void:
	GameState.new_game(4242)
	GameState.start_run({}, {"biome": &"peaks"})
	var pk := PEAKS.instantiate()
	pk.set("return_scene", "")
	(pk.get_node("Level/Terrain") as PeaksTerrain).terrain_seed = 4242
	add_child(pk)
	await _frames(5)
	_hide_hud(pk)
	pk.get("day_night").set("drive_clock", false)
	var t := pk.get_node("Level/Terrain") as PeaksTerrain
	var player := pk.get_node("Player") as Node3D
	if "fall_damage" in player:
		player.set("fall_damage", false)
	# Śnieg: płaski, zaśnieżony kawałek (12 m) najbliżej lądowiska.
	var found := _snow_line(t)
	var a3: Vector2 = found[0]
	var along: Vector2 = found[1]
	var b3 := a3 + along * 12.0
	var ground := func(x: float, z: float) -> Vector3: return Vector3(x, t.height_at(x, z), z)
	GameState.time_of_day = 0.42
	await _walk(player, ground.call(a3.x, a3.y), ground.call(b3.x, b3.y), ground, 1.0)
	var end := ground.call(b3.x, b3.y) as Vector3
	var start := ground.call(a3.x, a3.y) as Vector3
	_look(end + Vector3(along.x, 0, along.y) * 2.5 + Vector3(-along.y, 0, along.x) * 1.2 + Vector3(0, 1.6, 0), start.lerp(end, 0.4))
	await _shot("6_peaks_snow_trail", 0.42, 2)
	player.global_position = end + Vector3(along.x, 0, along.y) * 14.0 + Vector3(0, 2, 0)
	var mid := start.lerp(end, 0.5)
	_look(mid + Vector3(-along.y, 0, along.x) * 1.4 + Vector3(0, 2.2, 0), mid)
	await _shot("7_peaks_snow_close", 0.42, 2)
	pk.queue_free()
	await _frames(5)


## Najbliższa `near` kępa trawy (pozycja źdźbła z MultiMeshy Grass_* bioluminescencji).
func _grass_spot(root: Node, near: Vector3) -> Vector3:
	var best := near
	var best_d := INF
	for node in root.find_children("Grass_*", "MultiMeshInstance3D", true, false):
		var mmi := node as MultiMeshInstance3D
		for i in range(0, mmi.multimesh.instance_count, 7):
			var q := mmi.global_transform * mmi.multimesh.get_instance_transform(i).origin
			var dd := Vector2(q.x - near.x, q.z - near.z).length()
			if dd < best_d:
				best_d = dd
				best = Vector3(q.x, 0.0, q.z)
	return best


## Płaski odcinek 12 m w śniegu (snow_at > 0,8, różnica wysokości < 1,5 m) najbliżej lądowiska: [początek, kierunek].
func _snow_line(t: PeaksTerrain) -> Array:
	var pad := t.pad_center
	for r in range(15, 120, 8):
		for k in 24:
			var a := k * TAU / 24.0
			var c := pad + Vector2(cos(a), sin(a)) * r
			for j in 4:
				var dir := Vector2(cos(a + j * PI / 4.0), sin(a + j * PI / 4.0))
				var ok := true
				var h0 := t.height_at(c.x, c.y)
				for s in 7:
					var q := c + dir * (s * 2.0)
					if t.snow_at(q.x, q.y) < 0.8 or absf(t.height_at(q.x, q.y) - h0) > 1.5:
						ok = false
						break
				if ok:
					return [c, dir]
	return [pad + Vector2(20, 0), Vector2(1, 0)]


## Gracz idzie z a do b z prędkością marszu (pozycję ustawia skrypt, wysokość z terenu); `part` = jaka część drogi.
func _walk(player: Node3D, a: Vector3, b: Vector3, ground: Callable, part: float) -> void:
	if "input_enabled" in player:
		player.set("input_enabled", false)
	var flat := Vector2(b.x - a.x, b.z - a.z)
	var steps := int(flat.length() * part / WALK_SPEED * 60.0)
	var vis := player.get_node_or_null("Visual") as Node3D
	for i in steps + 1:
		var k := float(i) / maxf(1.0, flat.length() / WALK_SPEED * 60.0)
		var q := Vector2(a.x, a.z).lerp(Vector2(b.x, b.z), k)
		# Wysokość liczy fizyka gracza (is_on_floor, odciski stóp); skrypt tylko nie pozwala wpaść pod teren.
		var g: Vector3 = ground.call(q.x, q.y)
		player.global_position = Vector3(q.x, g.y + 0.05 if i == 0 else maxf(player.global_position.y, g.y), q.y)
		if "velocity" in player:
			player.set("velocity", Vector3(flat.normalized().x * WALK_SPEED, (player.get("velocity") as Vector3).y, flat.normalized().y * WALK_SPEED))
		if vis:
			vis.rotation.y = atan2(-flat.x, -flat.y)
		await get_tree().physics_frame


func _look(from: Vector3, at: Vector3) -> void:
	if _cam == null or not is_instance_valid(_cam):
		_cam = Camera3D.new()
		_cam.fov = 55.0
		_cam.far = 2000.0
		add_child(_cam)
	_cam.current = true
	_cam.look_at_from_position(from, at)


func _hide_hud(root: Node) -> void:
	var hud := root.get_node_or_null("HUD") as CanvasLayer
	if hud:
		hud.visible = false
	if not _trails:
		for tm in root.find_children("*", "TrailMap", true, false):
			tm.queue_free()


func _shot(name: String, t: float, frames: int) -> void:
	GameState.time_of_day = t
	await _frames(frames)
	get_viewport().get_texture().get_image().save_png(_out % name)
	print("shot %s" % name)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
