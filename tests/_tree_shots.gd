extends Node
## Zrzuty z gry z nowymi drzewami (AlienTree) i pomiar klatek na sekundę.
## Uruchom (z oknem):
##   Godot_v4.7.2-stable_win64.exe --path . --windowed --resolution 1600x900 res://tests/_tree_shots.tscn
## Wynik: art/source/sketches/trees_ingame_*.png, w konsoli kl./s dla każdego kadru
## (z kadrami na horyzont gór: trees_ingame_20_base_horizon*.png, 21_meadow_horizon*.png, 22_forest_horizon*.png
## z areny lasu, 23_marsh_horizon*.png ze szczytu Kościanego Kurhanu; stworzenia na czas tych kadrów usunięte).
## Argument po "--": levels=base,meadow,forest,marsh (domyślnie baza i łąka); mountains=off: bez gór (pomiar wczytywania);
## out=FOLDER: zrzuty do innego folderu (np. porównanie przed i po zmianie, bez nadpisywania szkiców).

const MAIN := preload("res://scenes/main.tscn")
const MEADOW := preload("res://scenes/levels/expedition_meadow.tscn")
const FOREST := preload("res://scenes/levels/expedition_mushroom.tscn")
const MARSH := preload("res://scenes/levels/expedition_marsh.tscn")
const OUT := "res://art/source/sketches/trees_ingame_%s.png"

var _player: Node3D
var _dn: DayNight
var _no_mountains := false
var _out := ProjectSettings.globalize_path(OUT)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_path = "user://test_tree_shots.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	var levels := "base,meadow"
	for arg in OS.get_cmdline_user_args():
		if arg == "mountains=off":
			_no_mountains = true
		if arg.begins_with("out="):
			_out = arg.substr(4).path_join(OUT.get_file())
			DirAccess.make_dir_recursive_absolute(arg.substr(4))
		if arg.begins_with("levels="):
			levels = arg.get_slice("=", 1)
	if "base" in levels:
		await _base()
	if "meadow" in levels:
		await _meadow()
	if "forest" in levels:
		await _forest()
	if "marsh" in levels:
		await _marsh()
	get_tree().quit()


func _attach(root: Node, player: Node3D, dn: DayNight) -> void:
	_player = player
	_dn = dn
	_dn.drive_clock = false
	var hud := root.get_node_or_null("HUD") as CanvasLayer
	if hud:
		hud.visible = false
	if "input_enabled" in player:
		player.set("input_enabled", false)


func _shot(name: String, at: Vector3, look: Vector3, t: float, pitch := -6.0) -> void:
	_player.global_position = at
	if "velocity" in _player:
		_player.set("velocity", Vector3.ZERO)
	var dir := Vector2(look.x - at.x, look.z - at.z).normalized()
	var yaw := atan2(-dir.x, -dir.y)
	(_player.get_node("CameraPivot") as Node3D).rotation.y = yaw
	(_player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(pitch)
	var vis := _player.get_node_or_null("Visual") as Node3D
	if vis:
		vis.rotation.y = yaw
	GameState.time_of_day = t
	_dn.apply(t)
	await _frames(120)
	get_viewport().get_texture().get_image().save_png(_out % name)
	print("shot %s · %d kl./s" % [name, Engine.get_frames_per_second()])


func _base() -> void:
	GameState.new_game()
	var t0 := Time.get_ticks_msec()
	var m := MAIN.instantiate()
	if _no_mountains:
		m.get_node("Valley/Mountains").free()
	add_child(m)
	await _frames(5)
	print("base loaded in %d ms" % (Time.get_ticks_msec() - t0))
	_attach(m, m.get_node("Player") as Node3D, m.get("day_night") as DayNight)
	var hut := (m.get_node("Valley/Hut") as Node3D).global_position
	var p := _player.global_position
	var out := Vector3(p.x - hut.x, 0, p.z - hut.z).normalized()
	await _shot("1_base_day", hut + out * 14.0, hut, 0.38)
	await _shot("2_base_outward_day", p + out * 10.0, p + out * 60.0, 0.4)
	await _shot("3_base_outward_night", p + out * 10.0, p + out * 60.0, 0.93)
	await _shot("4_base_night", hut + out * 14.0, hut, 0.92)
	# drzewo-latarnia postawione ręcznie (GenProp "lantern_parasol"), nocą
	var lt := m.get_node_or_null("Valley/Trees/Cone3") as Node3D
	if lt:
		var lp := lt.global_position
		var from := lp + (p - lp).normalized() * 8.0
		await _shot("4b_base_lantern_night", from, lp + Vector3(0, 2.5, 0), 0.92, 14.0)
	await _horizon("20_base", m.get_node_or_null("Valley/Mountains") as MountainRange, p)
	m.queue_free()
	await _frames(5)


func _meadow() -> void:
	GameState.new_game()
	GameState.start_run({}, {"biome": &"meadow"})
	var t0 := Time.get_ticks_msec()
	var md := MEADOW.instantiate()
	if _no_mountains:
		md.get_node("Level/Mountains").free()
	md.set("return_scene", "")
	add_child(md)
	await _frames(5)
	print("meadow loaded in %d ms" % (Time.get_ticks_msec() - t0))
	if md.get("director"):
		(md.get("director") as Object).set("enabled", false)
	_attach(md, md.get_node("Player") as Node3D, md.get("day_night") as DayNight)
	var p := _player.global_position + Vector3(0, 0.3, 0)
	await _shot("5_meadow_day", p, p + Vector3(30, 0, -60), 0.42)
	await _shot("6_meadow_day_b", p, p + Vector3(-60, 0, 20), 0.45)
	await _shot("7_meadow_night", p, p + Vector3(30, 0, -60), 0.93)
	await _shot("8_meadow_night_b", p, p + Vector3(-60, 0, 20), 0.95)
	await _horizon("21_meadow", md.get_node_or_null("Level/Mountains") as MountainRange, p)
	md.queue_free()
	await _frames(5)


func _forest() -> void:
	GameState.new_game(777)
	GameState.start_run({}, {"biome": &"mushroom"})
	var t0 := Time.get_ticks_msec()
	var f := FOREST.instantiate()
	if _no_mountains:
		f.get_node("Level/Mountains").free()
	f.set("return_scene", "")
	add_child(f)
	await _frames(5)
	print("forest loaded in %d ms" % (Time.get_ticks_msec() - t0))
	if f.get("director"):
		(f.get("director") as Object).set("enabled", false)
	_attach(f, f.get_node("Player") as Node3D, f.get("day_night") as DayNight)
	# w głąb lasu, między detale (z dala od lądowiska)
	var terr := f.get_node("Level/Terrain") as ForestTerrain
	var d := Vector2(terr.pad_center).normalized() if Vector2(terr.pad_center).length() > 1.0 else Vector2(1, 0)
	var c := Vector2(terr.pad_center) - d * 40.0
	var p := terr.surface_point(c.x, c.y) + Vector3(0, 0.3, 0)
	await _shot("9_forest_day", p, p + Vector3(-d.x, 0, -d.y) * 30.0, 0.45, -6.0)
	await _shot("10_forest_night", p, p + Vector3(-d.x, 0, -d.y) * 30.0, 0.93, -6.0)
	await _shot("11_forest_night_b", p, p + Vector3(d.y, 0, -d.x) * 30.0, 0.93, -6.0)
	# Shelfcapy (schody na ścianie kanionu) z dna kanionu
	var shelves := f.get_node_or_null("Level/Shelves") as ForestShelves
	if shelves and not shelves.stairs.is_empty():
		var st: Array = shelves.stairs[0]
		var m: Transform3D = st[mini(1, st.size() - 1)]
		var out := Vector3(m.basis.z.x, 0, m.basis.z.z).normalized()
		var sp := m.origin + out * 7.0
		var fp := terr.surface_point(sp.x, sp.z) + Vector3(0, 0.3, 0)
		await _shot("16_forest_shelves_day", fp, m.origin, 0.45, 14.0)
		await _shot("17_forest_shelves_night", fp, m.origin, 0.93, 14.0)
	# wnętrze jaskini: ściana z kępami grzybów (warianty z generatora)
	if terr.caves.size() > 1:
		var cv: Vector4 = terr.caves[1]
		var at := terr.surface_point(cv.x, cv.y) + Vector3(0, 0.3, 0)
		var back: float = terr.cave_facing[1] + PI
		await _shot("18_forest_cave_night", at, Vector3(cv.x + cos(back) * cv.z, at.y, cv.y + sin(back) * cv.z), 0.93, 10.0)
	_hide_creatures()
	await _horizon("22_forest", f.get_node_or_null("Level/Mountains") as MountainRange, terr.arena_point() + Vector3(0, 0.3, 0))
	f.queue_free()
	await _frames(5)


func _marsh() -> void:
	GameState.new_game(4242)
	GameState.start_run({}, {"biome": &"marsh"})
	var t0 := Time.get_ticks_msec()
	var mm := MARSH.instantiate()
	if _no_mountains:
		mm.get_node("Level/Mountains").free()
	mm.set("return_scene", "")
	add_child(mm)
	await _frames(5)
	print("marsh loaded in %d ms" % (Time.get_ticks_msec() - t0))
	if mm.get("director"):
		(mm.get("director") as Object).set("enabled", false)
	_attach(mm, mm.get_node("Player") as Node3D, mm.get("day_night") as DayNight)
	var terrain := mm.get_node("Level/Terrain") as MarshTerrain
	var main: PackedVector2Array = terrain.channels[0]["points"]
	var pad := terrain.pad_center
	var near := main[0]
	for q in main:
		if q.distance_to(pad) < near.distance_to(pad):
			near = q
	# brzeg kanału, gdzie rosną trzciny, lilie i kępy
	var dir := (near - pad).normalized()
	var at2 := near - dir * 5.0
	var at := terrain.floor_point(at2.x, at2.y) + Vector3(0, 0.3, 0)
	var look := near + Vector2(-dir.y, dir.x) * 25.0
	await _shot("12_marsh_day", at, Vector3(look.x, 0, look.y), 0.42)
	await _shot("13_marsh_night", at, Vector3(look.x, 0, look.y), 0.93)
	# przy drzewach: najbliższa wierzba i najbliższy Blackroot (z rozsiewu MarshDetails)
	var details := mm.get_node_or_null("Level/Details") as MarshDetails
	if details and not details.trunks.is_empty():
		var best := details.trunks[0]
		for tr: Vector4 in details.trunks:
			if Vector2(tr.x, tr.z).distance_to(pad) > 25.0 and Vector2(tr.x, tr.z).distance_to(pad) < Vector2(best.x, best.z).distance_to(pad) or Vector2(best.x, best.z).distance_to(pad) <= 25.0:
				best = tr
		var tp := Vector2(best.x, best.z)
		var from := tp + (pad - tp).normalized() * 14.0
		var fp := terrain.floor_point(from.x, from.y) + Vector3(0, 0.3, 0)
		await _shot("14_marsh_trees_day", fp, Vector3(tp.x, 0, tp.y), 0.45, 6.0)
		await _shot("15_marsh_trees_night", fp, Vector3(tp.x, 0, tp.y), 0.93, 6.0)
	_hide_creatures()
	await _horizon("23_marsh", mm.get_node_or_null("Level/Mountains") as MountainRange, terrain.barrow_point() + Vector3(0, 0.3, 0))
	mm.queue_free()
	await _frames(5)


## Kadry na horyzont z gór MountainRange: w stronę punktów orientacyjnych (łuk / pierścień, muszla)
## i grani, dzień i noc.
func _horizon(tag: String, mr: MountainRange, p: Vector3) -> void:
	if mr == null:
		return
	var k := 0
	for kind: StringName in [&"mount_arch", &"mount_shell", &"mount_ridge"]:
		for pl: Array in mr.placed:
			if pl[0] != kind:
				continue
			var q := mr.to_global(pl[2])
			var dir := Vector3(q.x - p.x, 0, q.z - p.z).normalized()
			k += 1
			print("  %s: %.0f m" % [kind, Vector2(q.x - p.x, q.z - p.z).length()])
			await _shot("%s_horizon%d_day" % [tag, k], p, p + dir * 60.0, 0.4, 4.0)
			await _shot("%s_horizon%d_night" % [tag, k], p, p + dir * 60.0, 0.93, 4.0)
			break


## Stworzenia (boss, Pasterz, Bonepicker, czaple...) zasłaniają horyzont: daleko pod ziemię, bez przetwarzania.
func _hide_creatures() -> void:
	for group: String in ["forest_creature", "creature", "critter", "sporekin", "shoebill", "hammer_cap", "lantern_moth"]:
		for node in get_tree().get_nodes_in_group(group):
			if node is Node3D:
				(node as Node3D).global_position += Vector3(0, -800, 0)
			node.process_mode = Node.PROCESS_MODE_DISABLED


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
