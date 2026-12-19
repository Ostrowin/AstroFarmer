extends Node
## Zrzuty farmy do oceny wyglądu roślin i gleby: stały świat (ziarno 4242), rząd roślin w różnych stanach
## (spragniony Voidberry, podlany Crystal Bloom, dojrzałe: Snapper, Crystal Bloom, Voidberry; spragniony grzyb),
## kamera z góry pod kątem, dzień i noc, klatki podlewania (woda wsiąka), wzrostu (podskok przy nowym etapie)
## i chwytu Snappera (korona pazurów zamyka się w klatkę); drugi rząd dojrzałych upraw (7_row2_*, 8_row2_*).
## Uruchom (z oknem):
##   Godot_v4.7.2-stable_win64.exe --path . --windowed --resolution 1600x900 --fixed-fps 60 res://tests/_farm_shots.tscn
## Wynik: art/source/sketches/farm_*.png. Po "--": out=FOLDER (zrzuty do innego folderu, np. porównanie przed i po).

const MAIN := preload("res://scenes/main.tscn")
const OUT := "res://art/source/sketches/farm_%s.png"
## [gatunek, etap (-1 = dojrzała), podlana, mutacja]
const ROW := [
	[&"voidberry", 1, false, &""],
	[&"crystal_bloom", 1, true, &""],
	[&"snapper", -1, false, &""],
	[&"crystal_bloom", -1, false, &""],
	[&"voidberry", -1, false, &""],
	[&"boomshroom", 0, false, &""],
]
## Drugi rząd (dojrzałe, za pierwszym): uprawy z drugiej partii szkiców i Honeybell / Cluster Shroom dla porównania.
const ROW2 := [&"boomshroom", &"mistbloom", &"moonpetal", &"glade_bloom", &"honeybell", &"cluster_shroom"]

var _out := ProjectSettings.globalize_path(OUT)
var _cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.substr(4).path_join(OUT.get_file())
			DirAccess.make_dir_recursive_absolute(arg.substr(4))
	GameState.save_path = "user://test_farm_shots.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	GameState.new_game(4242)
	var m := MAIN.instantiate()
	add_child(m)
	await _frames(5)
	var hud := m.get_node_or_null("HUD") as CanvasLayer
	if hud:
		hud.visible = false
	var player := m.get_node("Player") as Node3D
	if "input_enabled" in player:
		player.set("input_enabled", false)
	player.global_position = Vector3(0, 0, 12)
	player.visible = false
	(m.get("day_night") as DayNight).drive_clock = false
	var farm := m.get_node("Farm") as Farm
	var plants: Array[Plant] = []
	for i in ROW.size():
		var e: Array = ROW[i]
		var data := PlantCatalog.get_plant(e[0])
		var stage := data.last_stage() if int(e[1]) < 0 else int(e[1])
		plants.append(farm._spawn(data, Vector3(-2.5 + i, 0, -1.0), stage, 0, bool(e[2]), e[3]))
	for i in ROW2.size():
		var data2 := PlantCatalog.get_plant(ROW2[i])
		farm._spawn(data2, Vector3(-3.0 + i * 1.2, 0, -4.5), data2.last_stage(), 0, true)
	_cam = Camera3D.new()
	_cam.fov = 50.0
	add_child(_cam)
	_cam.current = true

	_cam.look_at_from_position(Vector3(0, 2.4, 2.6), Vector3(0, 0.3, -1.0))
	await _shot("1_row_day", 0.42, 90)
	await _shot("2_row_night", 0.93, 90)
	_cam.look_at_from_position(Vector3(0, 2.6, 0.6), Vector3(0, 0.45, -4.5))
	await _shot("7_row2_day", 0.42, 90)
	await _shot("8_row2_night", 0.93, 90)

	# Podlewanie pierwszej rośliny: klatki tuż po podlaniu.
	var first := plants[0]
	_cam.look_at_from_position(first.global_position + Vector3(0.4, 1.3, 1.5), first.global_position + Vector3(0, 0.25, 0))
	await _shot("3_water_0", 0.42, 30)
	first.water()
	var prev := 0
	for f: int in [6, 12, 18, 36]:
		await _shot("3_water_%d" % f, 0.42, f - prev)
		prev = f

	# Wzrost: podlany Crystal Bloom przechodzi do ostatniego etapu (podskok).
	var grower := plants[1]
	_cam.look_at_from_position(grower.global_position + Vector3(0.4, 1.4, 1.7), grower.global_position + Vector3(0, 0.4, 0))
	await _shot("4_grow_0", 0.42, 30)
	grower.advance_cycle()
	prev = 0
	for f: int in [3, 8, 16, 40]:
		await _shot("4_grow_%d" % f, 0.42, f - prev)
		prev = f

	# Snapper z bliska i chwyt: korona zamyka się w klatkę i szarpie w dół, potem wraca.
	var snapper := plants[2]
	_cam.look_at_from_position(snapper.global_position + Vector3(1.3, 1.5, 1.9), snapper.global_position + Vector3(0, 0.85, 0))
	await _shot("5_snapper_day", 0.42, 30)
	await _shot("5_snapper_night", 0.93, 60)
	GameState.time_of_day = 0.42
	await _frames(30)
	snapper.call("_snap")
	prev = 0
	for f: int in [3, 6, 15, 40]:
		await _shot("6_snap_%d" % f, 0.42, f - prev)
		prev = f
	get_tree().quit()


## Ustawia porę doby, czeka `frames` klatek i zapisuje zrzut.
func _shot(name: String, t: float, frames: int) -> void:
	GameState.time_of_day = t
	await _frames(frames)
	get_viewport().get_texture().get_image().save_png(_out % name)
	print("shot %s" % name)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
