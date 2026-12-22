extends Node
## Wspólna część kroku 0 farmy (docs/Farma_nowy_styl_plan.md): stały świat, pusta i pełna farma, kadry.
## Używają jej _farm_look_shots.gd i _farm_look_bench.gd. Nie dotyka zapisu gracza: własny plik w user://.

const SAVE := "user://test_farm_look.json"
const MAIN := preload("res://scenes/main.tscn")
const SEED := 4242
const POSTS := 30
const PLANTS := 60
## Pory doby: dzień, zmierzch, noc.
const TIMES := {"day": 0.42, "dusk": 0.75, "night": 0.93}
## Traktor w pełnej farmie stoi obok pola, bo domyślne miejsce zajmuje płot.
const TRACTOR := Vector2(12.0, -4.0)

## Kadry: kamera, punkt patrzenia, farmer (XZ), pole widzenia, interfejs. Bez "cam": kamera gracza patrzy na "to".
## ref = ustawienie jak FA_M.jpg: rakieta po lewej, dalej chatka, brama trochę w prawo od środka, farmer przed kamerą.
const VIEWS := {
	"ref": {"cam": Vector3(2.5, 2.75, 16.5), "to": Vector3(-0.91, 2.75, 0.45), "farmer": Vector2(-0.1, 10.4), "fov": 54.0, "hud": false},
	"play": {"to": Vector3(4.0, 0.0, -6.0), "farmer": Vector2(2.5, 5.0), "hud": true},
	"home": {"to": Vector3(-8.0, 0.0, -3.0), "farmer": Vector2(0.0, 5.0), "hud": true},
}

var level: Node
var farm: Farm
var player: Player
var hud: Hud
var dn: DayNight
var env: Environment
var sun: DirectionalLight3D
var cam: Camera3D
var args := {}


## Okno 1920 x 1080 bez synchronizacji, cisza, argumenty po "--".
func prepare() -> void:
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	AudioServer.set_bus_mute(0, true)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	get_viewport().gui_disable_input = true
	cam = Camera3D.new()
	cam.far = 2000.0
	add_child(cam)
	await frames(5)
	var size := DisplayServer.window_get_size()
	print("okno %s, obraz %s, karta %s" % [size, get_viewport().get_visible_rect().size, RenderingServer.get_video_adapter_name()])
	if size != Vector2i(1920, 1080):
		push_warning("Okno nie ma 1920 x 1080: wyniku nie porównuj z innymi")


## Stawia bazę: `full` = 60 dojrzałych upraw, 30 słupków, dwa drony, kłoda i pole ryżu.
func open_farm(full: bool) -> void:
	await close()
	_write_save(full)
	seed(SEED)
	level = MAIN.instantiate()
	add_child(level)
	await frames(10)
	farm = level.get_node("Farm") as Farm
	player = level.get_node("Player") as Player
	hud = level.get_node("HUD") as Hud
	env = (level.get_node("WorldEnvironment") as WorldEnvironment).environment
	sun = level.get_node("Sun") as DirectionalLight3D
	dn = level.get("day_night") as DayNight
	player.input_enabled = false
	for n: Node in [player] + player.find_children("*", "", true, false):
		n.set_process_input(false)
		n.set_process_unhandled_input(false)
	level.set_process_unhandled_input(false)
	hud.set_process(false)  # inaczej prosi o kliknięcie, bo myszka nie jest złapana
	dn.drive_clock = false
	if dn.clouds:
		dn.clouds.set_process(false)
	dn.set_look_new(args.get("look", "old") == "new")
	if full:
		var structures := [farm.post_count(), farm.dock_count(), farm.logs().size(), farm.paddies().size()]
		print("pełna farma: %d upraw, słupki, doki, kłody, pola ryżu: %s" % [farm.plant_count(), structures])
		if farm.plant_count() != PLANTS or structures != [POSTS, 2, 1, 1]:
			push_error("Pełna farma ma złą zawartość")
	else:
		_check_cells()
	# Powiadomienia startowe znikają, rośliny i drony się układają.
	await get_tree().create_timer(6.0).timeout


func close() -> void:
	cam.current = false
	if level:
		level.queue_free()
		level = null
		await frames(5)


## Ustawia kadr i porę doby, czeka, aż obraz się ustali.
func show_view(id: String, time: String) -> void:
	var v: Dictionary = VIEWS[id]
	var at: Vector2 = v["farmer"]
	var to: Vector3 = v["to"]
	GameState.time_of_day = TIMES[time]
	dn.apply(TIMES[time])
	player.global_position = Vector3(at.x, 0.05, at.y)
	player.velocity = Vector3.ZERO
	var from: Vector3 = v.get("cam", player.global_position)
	var yaw := atan2(from.x - to.x, from.z - to.z)
	(player.get_node("CameraPivot") as Node3D).rotation.y = yaw
	(player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(-10.0)
	(player.get_node("Visual") as Node3D).rotation.y = yaw
	if v.has("cam"):
		cam.fov = v["fov"]
		cam.look_at_from_position(from, to)
		cam.current = true
	else:
		player.camera.current = true
	hud.visible = v["hud"]
	hud._process(0.0)
	(hud.get("_click_hint") as CanvasItem).visible = false
	await frames(90)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


# --- Zapis testowy ------------------------------------------------------------

func _write_save(full: bool) -> void:
	GameState.save_path = SAVE
	GameState.new_game(SEED)
	GameState.cycle = 1  # bez podpowiedzi pierwszego dnia
	if full:
		GameState.farm = _plants()
		GameState.structures = _structures()
		GameState.machines = {"tractor": {"x": TRACTOR.x, "z": TRACTOR.y, "yaw": 0.0}}
	# Scena bazy sama wczytuje zapis. Bez pliku zaczęłaby nową grę z losowym światem.
	var error := GameState.save_game()
	if error != OK:
		push_error("Nie zapisano %s: %s" % [SAVE, error_string(error)])


## 12 rzędów po 5 dojrzałych roślin, każdy rząd to inny gatunek; co dziesiąta roślina ma mutację.
static func _plants() -> Array:
	var out := []
	var ids := PlantCatalog.all_ids()
	var mutations := PlantVisuals.MUTATIONS.keys()
	for i in PLANTS:
		var id: StringName = ids[(i / 5) % ids.size()]
		var e := _entry(String(id), Vector2i(1 + i % 5, -11 + i / 5))
		e["stage"] = PlantCatalog.get_plant(id).last_stage()
		e["watered"] = true
		e["mutation"] = String(mutations[(i / 10) % mutations.size()]) if i % 10 == 4 else ""
		out.append(e)
	return out


static func _structures() -> Array:
	var out := []
	# Płot dookoła pola (20 słupków) i prosty odcinek obok (10), co drugie pole, więc wszędzie są poprzeczki.
	for x in range(0, 7, 2):
		for z in range(-12, 3, 2):
			if x == 0 or x == 6 or z == -12 or z == 2:
				out.append(_entry("fence", Vector2i(x, z)))
	for z in range(-17, 2, 2):
		out.append(_entry("fence", Vector2i(9, z)))
	out.append(_entry("drone_dock", Vector2i(-2, -6)))
	out.append(_entry("drone_dock", Vector2i(-2, -9)))
	out.append(_entry("mushroom_log", Vector2i(-3, 0)).merged({"mushrooms": MushroomLog.MAX}))
	out.append(_entry("rice_paddy", Vector2i(-3, 3)).merged({"stage": RicePaddy.RIPE}))
	return out


static func _entry(id: String, cell: Vector2i) -> Dictionary:
	var p := Farm.cell_center(cell)
	return {"id": id, "x": p.x, "y": p.y, "z": p.z}


## Na pustej farmie: czy każde pole pełnej farmy leży na glebie, tak jak wymaga tego gra.
func _check_cells() -> void:
	var tractor := level.get("tractor") as CollisionObject3D
	var bad := []
	for e: Dictionary in _plants() + _structures():
		var cell := Farm.cell_of(Vector3(e["x"], 0, e["z"]))
		if not farm.soil_at(cell, [tractor.get_rid(), player.get_rid()]):
			bad.append(cell)
	if not bad.is_empty():
		push_warning("Pola pełnej farmy poza glebą: %s" % [bad])
