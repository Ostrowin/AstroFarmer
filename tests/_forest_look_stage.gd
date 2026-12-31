extends Node
## Wspólna część kroku 0 lasu (docs/Las_nowy_styl_plan.md): stały świat, zatrzymane stwory, stałe kadry.
## Używają jej _forest_look_shots.gd i _forest_look_bench.gd. Nie dotyka zapisu gracza: własny plik w user://.
##
## Kadry wybiera kod przy pierwszym uruchomieniu i zapisuje w VIEWS_FILE. Potem zawsze czyta je z pliku,
## więc zrzuty przed i po zmianie roślin są z tego samego miejsca. "fresh" po "--" wybiera je od nowa.
##
## Okno zamyka się samo z kodem 1 po błędzie skryptu, po przerwanym przebiegu i po limicie czasu ("limit=sekundy").
## Zawieszenie całej gry i błąd kompilacji łapie dopiero _forest_look_run.ps1, dlatego uruchamiaj przez niego.

const FOREST := preload("res://scenes/levels/expedition_mushroom.tscn")
const SAVE := "user://test_forest_look.json"
const VIEWS_FILE := "user://forest_look/views.json"
const SEED := 4242
## Pory doby jak na farmie.
const TIMES := {"day": 0.42, "night": 0.93}
const ORDER := ["ref", "start", "canyon", "cave_out", "cave_in", "hollow", "village", "glade", "arena", "creatures"]
## Kamera gracza stoi ok. 4,5 m za farmerem.
const CAMERA_BACK := 5.0
## Tyle czasu i klatek bez znaku życia od przebiegu oznacza, że przerwał go błąd.
const SILENT_SECONDS := 15.0
const SILENT_FRAMES := 60


## Zbiera błędy silnika. Może być wołany z innych wątków, więc tylko zapisuje.
class ErrorLog extends Logger:
	var _lock := Mutex.new()
	var _script_error := ""
	var _count := 0

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_lock.lock()
		_count += 1
		if error_type == ERROR_TYPE_SCRIPT and _script_error == "":
			_script_error = "%s:%d %s" % [file, line, rationale if rationale != "" else code]
		_lock.unlock()

	func script_error() -> String:
		_lock.lock()
		var out := _script_error
		_lock.unlock()
		return out

	func count() -> int:
		_lock.lock()
		var out := _count
		_lock.unlock()
		return out


var level: Node3D
var terrain: ForestTerrain
var player: Player
var hud: Hud
var dn: DayNight
var env: Environment
var cam: Camera3D
var args := {}
## id -> {"at": [x, z], "to": [x, z], "pitch", "times", opcjonalnie "cam", "aim", "fov", "hud", "creatures"}
var views := {}
## Stwory i bossowie poziomu (zatrzymane) oraz grupa dostawiona do kadru "creatures".
var beasts: Array[Node3D] = []
var made: Array[Node3D] = []

var _errors := ErrorLog.new()
var _limit := 600.0
var _started := 0
var _beat_ms := 0
var _beat_frames := 0
var _done := false


# --- Początek, koniec i pilnowanie czasu ----------------------------------------------

## Okno 1920 x 1080 bez synchronizacji, cisza, argumenty po "--".
func prepare(limit_seconds: float) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	OS.add_logger(_errors)
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	_limit = float(args.get("limit", limit_seconds))
	_started = Time.get_ticks_msec()
	_beat()
	AudioServer.set_bus_mute(0, true)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	get_viewport().gui_disable_input = true
	Display.set_shadows(true, false)  # niezależnie od ustawień gracza i bez ich zapisu
	cam = Camera3D.new()
	cam.far = 2000.0
	add_child(cam)
	await frames(5)
	var size := DisplayServer.window_get_size()
	print("okno %s, obraz %s, karta %s" % [size, get_viewport().get_visible_rect().size, RenderingServer.get_video_adapter_name()])
	if size != Vector2i(1920, 1080):
		push_warning("Okno nie ma 1920 x 1080: wyniku nie porównuj z innymi")


func _process(_delta: float) -> void:
	if _done or _started == 0:
		return
	_beat_frames += 1
	var now := Time.get_ticks_msec()
	if _errors.script_error() != "":
		fail("Błąd skryptu: " + _errors.script_error())
	elif now - _started > _limit * 1000.0:
		fail("Minął limit czasu %.0f s" % _limit)
	elif now - _beat_ms > SILENT_SECONDS * 1000.0 and _beat_frames > SILENT_FRAMES:
		fail("Przebieg przerwany")


func _beat() -> void:
	_beat_ms = Time.get_ticks_msec()
	_beat_frames = 0


## Kończy z kodem 1 i zamyka okno.
func fail(message: String) -> void:
	if _done:
		return
	_done = true
	printerr("PRZERWANO: ", message)
	get_tree().quit(1)


func finish() -> void:
	if _done:
		return
	_done = true
	if _errors.count() > 0:
		print("Błędy silnika w logu: %d" % _errors.count())
	print("GOTOWE")
	get_tree().quit(0)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		_beat()


## Czeka w czasie gry: przy --fixed-fps to zawsze ta sama liczba klatek.
func seconds(time: float) -> void:
	while time > 0.0:
		await get_tree().process_frame
		_beat()
		time -= get_process_delta_time()


# --- Las ------------------------------------------------------------------------------

## Stawia las. Zwraca false, gdy świat nie ma wszystkich miejsc.
func open_forest() -> bool:
	GameState.save_path = SAVE
	GameState.new_game(SEED)
	GameState.cycle = 1  # bez podpowiedzi pierwszego dnia
	GameState.time_of_day = TIMES["day"]
	GameState.flashlight_on = true
	GameState.start_run({}, {"biome": &"mushroom", "seed": SEED})
	# Zapis przed startem sceny: cokolwiek wczyta grę po drodze, dostanie ten sam świat.
	var error := GameState.save_game()
	if error != OK:
		fail("Nie zapisano %s: %s" % [SAVE, error_string(error)])
		return false
	seed(SEED)
	level = FOREST.instantiate() as Node3D
	level.set("return_scene", "")
	add_child(level)
	(level.get("director") as SpawnDirector).enabled = false
	level.set("_danger_rate", 0.0)  # stały poziom Danger w każdym zrzucie i pomiarze
	_fix_particles(level)
	_beat()
	await frames(10)

	terrain = level.get_node("Level/Terrain") as ForestTerrain
	player = level.get_node("Player") as Player
	hud = level.get_node("HUD") as Hud
	env = (level.get_node("WorldEnvironment") as WorldEnvironment).environment
	dn = level.get("day_night") as DayNight
	player.input_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for n: Node in [level, player, dn] + player.find_children("*", "", true, false):
		n.set_process_input(false)
		n.set_process_unhandled_input(false)
		n.set_process_unhandled_key_input(false)
	hud.set_process(false)  # inaczej prosi o kliknięcie, bo myszka nie jest złapana
	dn.drive_clock = false
	dn.set_look_new(args.get("look", "old") == "new")
	(level.get("hallucination") as Node).process_mode = Node.PROCESS_MODE_DISABLED

	if terrain.village.z <= 0.0 or terrain.glade.z <= 0.0 or terrain.caves.size() < 3 or terrain.canyon_points.is_empty():
		fail("Świat %d nie ma wioski, Polany, kanionu albo trzech jaskiń: zmień SEED" % SEED)
		return false
	# Powiadomienia startowe znikają, stwory osiadają na ziemi. Potem stoją, żeby kadry były takie same.
	await seconds(6.0)
	for n in level.get_node("Level").get_children():
		if n is ForestCreature or n is HammerCap:
			n.process_mode = Node.PROCESS_MODE_DISABLED
			beasts.append(n)
	return _load_views()


## Te same cząsteczki przy każdym uruchomieniu.
func _fix_particles(root: Node) -> void:
	var i := 0
	for p: GPUParticles3D in root.find_children("*", "GPUParticles3D", true, false):
		i += 1
		p.use_fixed_seed = true
		p.seed = SEED + i


## Ustawia kadr i porę doby, czeka `settle` sekund, aż zarodniki i kamera się ułożą.
func show_view(id: String, time: String, settle: float) -> void:
	for n in made:
		n.queue_free()
	made.clear()
	var v: Dictionary = views[id]
	var at := _v2(v["at"])
	var dir := (_v2(v["to"]) - at).normalized()
	GameState.time_of_day = TIMES[time]
	dn.apply(TIMES[time])
	player.global_position = terrain.surface_point(at.x, at.y) + Vector3(0, 0.1, 0)
	player.velocity = Vector3.ZERO
	player.reset_fall()
	player.heal(1000.0)
	var yaw := atan2(-dir.x, -dir.y)
	(player.get_node("CameraPivot") as Node3D).rotation.y = yaw
	(player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(v["pitch"])
	(player.get_node("Visual") as Node3D).rotation.y = yaw
	if v.has("cam"):
		cam.fov = v["fov"]
		cam.look_at_from_position(_v3(v["cam"]), _v3(v["aim"]))
		cam.current = true
	else:
		player.camera.current = true
	if v.get("creatures", false):
		_place_creatures(at, dir)
	hud.visible = v.get("hud", false)
	hud._process(0.0)
	(hud.get("_click_hint") as CanvasItem).visible = false
	await seconds(settle)


## Małe stwory lasu w dwóch rzędach, kokon i towarzysz, przodem do farmera.
func _place_creatures(at: Vector2, dir: Vector2) -> void:
	var side := Vector2(-dir.y, dir.x)
	var rows := [["spore_tick", "rotling", "", "spore_tick", "rot_thornback"], ["rot_thornback", "rot_thornback", "cocoon", "rotling", "moth"]]
	for r in rows.size():
		for i in 5:
			var kind: String = rows[r][i]
			if kind == "":
				continue  # przed samym farmerem
			var q := at + dir * (4.5 + r * 3.5) + side * (i - 2.0) * 2.4
			var n: Node3D
			match kind:
				"cocoon":
					var cocoon := SporeCocoon.new()
					cocoon.hatch_time = 1e9  # nie pęka
					n = cocoon
				"moth":
					n = LanternMoth.new()
				_:
					var c := SpawnDirector.make_creature(kind)
					c.ground_height = terrain.mesh_height_at
					n = c
			level.get_node("Level").add_child(n)
			var lift := 1.8 if kind in ["rot_thornback", "moth"] else 0.0
			n.global_position = terrain.surface_point(q.x, q.y) + Vector3(0, lift, 0)
			n.rotation.y = atan2(-dir.x, -dir.y)
			for anim: AnimationPlayer in n.find_children("*", "AnimationPlayer", true, false):
				anim.advance(0.3)  # poza z ruchu, a nie z siatki
			if kind != "cocoon":  # kokon musi najpierw urosnąć
				n.process_mode = Node.PROCESS_MODE_DISABLED
			made.append(n)


# --- Kadry ------------------------------------------------------------------------------

## Kadry z argumentu "only=ref,canyon"; bez niego wszystkie.
func wanted() -> Array:
	if not args.has("only"):
		return ORDER
	var list := Array((args["only"] as String).split(","))
	for id: String in list:
		if not views.has(id):
			fail("Nie ma kadru \"%s\". Są: %s" % [id, ", ".join(ORDER)])
			return []
	return list


func _load_views() -> bool:
	if FileAccess.file_exists(VIEWS_FILE) and not args.has("fresh"):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(VIEWS_FILE))
		if not data is Dictionary or int(data.get("seed", 0)) != SEED or not (data["views"] as Dictionary).has_all(ORDER):
			fail("%s jest z innego świata albo niepełny: uruchom z \"fresh\"" % VIEWS_FILE)
			return false
		views = data["views"]
		print("kadry z pliku ", VIEWS_FILE)
		return true
	views = _find_views()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(VIEWS_FILE.get_base_dir()))
	var file := FileAccess.open(VIEWS_FILE, FileAccess.WRITE)
	if file == null:
		fail("Nie zapisano %s: %s" % [VIEWS_FILE, error_string(FileAccess.get_open_error())])
		return false
	file.store_string(JSON.stringify({"seed": SEED, "views": views}, "\t") + "\n")
	file.close()
	print("kadry wybrane od nowa i zapisane w ", VIEWS_FILE)
	_beat()
	return true


func _find_views() -> Dictionary:
	var both := ["day", "night"]
	var pad := terrain.pad_center
	var ref := _find_ref()
	var out := {"ref": ref}
	# To, co gracz widzi zaraz po wylądowaniu, z interfejsem.
	out["start"] = _view(pad + Vector2(0, -4), pad + Vector2(0, -24), -8.0, both, {"hud": true})
	out["canyon"] = _find_canyon()
	var cave := terrain.caves[1]
	var c := Vector2(cave.x, cave.y)
	var f := Vector2.from_angle(terrain.cave_facing[1])
	out["cave_out"] = _view(c + f * (cave.z + 9.0), c, -4.0, ["day"])
	out["cave_in"] = _view(c + f * cave.z * 0.3, c - f * cave.z, -4.0, ["day"])
	var hollow := terrain.caves[0]
	c = Vector2(hollow.x, hollow.y)
	f = Vector2.from_angle(terrain.cave_facing[0])
	out["hollow"] = _view(c + f * hollow.z * 0.3, c - f * hollow.z, -4.0, ["day"])
	out["village"] = _find_ring("village", terrain.village, 0.8, both, 3.0)
	out["glade"] = _find_ring("glade", terrain.glade, 0.95, both)
	out["arena"] = _find_ring("arena", terrain.arena, 0.8, both)
	# Stwory na równym brzegu lądowiska (bez roślin), poza światłem latarni, na tle lasu.
	out["creatures"] = _view(pad + Vector2(0, -11), pad + Vector2(0, -31), -10.0, both, {"creatures": true})
	return out


static func _view(at: Vector2, to: Vector2, pitch: float, times: Array, more := {}) -> Dictionary:
	return {"at": [at.x, at.y], "to": [to.x, to.y], "pitch": pitch, "times": times}.merged(more)


## Kadr ustawiony jak FO_M.jpg: patrzymy pod światło, olbrzym po lewej i po prawej, środek otwarty.
## Kamera jak w FO() z main4.gd: 6,6 m za farmerem, 0,8 m w prawo, 2,2 m nad ziemią, pole widzenia 60 stopni.
func _find_ref() -> Dictionary:
	var light := DayNight._light_dir(TIMES["day"], 0.0)
	var toward := Vector2(light.x, light.z).normalized()
	var giants: Array[Vector2] = []
	for g in (level.get_node("Level/Mushrooms") as ForestMushrooms).giants:
		var base: Vector3 = g["base"]
		giants.append(Vector2(base.x, base.z))
	var best := {}
	var best_score := -1e9
	var lim := terrain.half_size - 30.0
	for x in range(-int(lim), int(lim) + 1, 4):
		for z in range(-int(lim), int(lim) + 1, 4):
			var at := Vector2(x, z)
			if not _open_ground(at):
				continue
			for turn: float in [-20.0, -10.0, 0.0, 10.0, 20.0]:
				var look := toward.rotated(deg_to_rad(turn))
				var from := at - look * 6.6 + Vector2(-look.y, look.x) * 0.8
				var score := _score_ref(at, from, look, giants) - absf(turn) * 0.03
				if score > best_score and _ref_clear(at, from, look):
					best_score = score
					best = {"at": at, "from": from, "look": look}
	if best.is_empty():
		push_warning("Kadr ref: nie ma dobrego miejsca, biorę lądowisko")
		var at := terrain.pad_center
		best = {"at": at, "from": at - toward * 6.6, "look": toward}
	var a: Vector2 = best["at"]
	var from2: Vector2 = best["from"]
	var look2: Vector2 = best["look"]
	var eye := _eye(a, from2)
	var aim2 := from2 + look2 * 18.6 + Vector2(-look2.y, look2.x) * 1.2
	print("kadr ref: ocena %.1f" % best_score)
	return _view(a, a + look2 * 20.0, -10.0, ["day", "night"], {
		"cam": [eye.x, eye.y, eye.z], "aim": [aim2.x, eye.y + 2.8, aim2.y], "fov": 60.0})


func _eye(at: Vector2, from: Vector2) -> Vector3:
	var y := maxf(terrain.surface_point(at.x, at.y).y + 2.2, terrain.surface_point(from.x, from.y).y + 1.6)
	return Vector3(from.x, y, from.y)


func _open_ground(p: Vector2) -> bool:
	return not (terrain.canyon_info(p.x, p.y).x < terrain.canyon_floor_half + terrain.canyon_wall + 8.0
		or terrain.in_pit(p.x, p.y, 10.0) or terrain.cave_at(p.x, p.y, 12.0) >= 0 or terrain.in_arena(p.x, p.y, 10.0)
		or terrain.in_village(p.x, p.y, 10.0) or terrain.in_glade(p.x, p.y, 10.0)
		or p.distance_to(terrain.pad_center) < 25.0 or terrain.slope_at(p.x, p.y) > 0.12)


func _score_ref(at: Vector2, from: Vector2, look: Vector2, giants: Array[Vector2]) -> float:
	var score := 0.0
	var left := false
	var right := false
	for g in giants:
		var to := g - from
		var d := to.length()
		if d > 60.0:
			continue
		var a := rad_to_deg(look.angle_to(to))  # dodatni = w prawo
		if d < 11.0:
			score -= 5.0
		elif absf(a) < 9.0 and d < 32.0:
			score -= 4.0  # trzon na środku kadru
		elif a > -27.0 and a < -11.0 and d > 16.0 and d < 34.0:
			left = true
		elif a > 14.0 and a < 30.0 and d > 16.0 and d < 34.0:
			right = true
		elif absf(a) < 30.0 and d > 34.0:
			score += 0.3  # olbrzymy w głębi
	score += (4.0 if left else 0.0) + (4.0 if right else 0.0)
	var h := terrain.mesh_height_at(at.x, at.y)
	for d: float in [5.0, 10.0, 16.0, 24.0]:
		var q := at + look * d
		score -= absf(terrain.mesh_height_at(q.x, q.y) - h) * 0.4
	return score


func _ref_clear(at: Vector2, from: Vector2, look: Vector2) -> bool:
	var eye := _eye(at, from)
	if not _ray_clear(eye, terrain.surface_point(at.x, at.y) + Vector3(0, 0.2, 0)):
		return false  # pagórek zasłania farmera
	for a: float in [-30.0, -15.0, 0.0, 15.0, 30.0]:
		var d := look.rotated(deg_to_rad(a))
		if not _ray_clear(eye, eye + Vector3(d.x, 0.0, d.y) * 9.0):
			return false
	# Miejsce na grupę stworów przed farmerem.
	var ahead := at + look * 9.0
	return _ray_clear(terrain.surface_point(at.x, at.y) + Vector3(0, 1.2, 0), terrain.surface_point(ahead.x, ahead.y) + Vector3(0, 1.2, 0))


## Dno kanionu między Hammer Capami, w miejscu, gdzie widać najdalej wzdłuż osi.
func _find_canyon() -> Dictionary:
	var best := {}
	var best_length := -1.0
	for i in 16:
		var t := 0.26 + i * 0.02
		var here := terrain.canyon_point(t)
		var at := Vector2(here.x, here.z)
		for ahead: float in [0.06, 0.1, 0.14]:
			var there := terrain.canyon_point(t + ahead)
			var to := Vector2(there.x, there.z)
			var back := at - (to - at).normalized() * CAMERA_BACK
			var eye := terrain.surface_point(back.x, back.y) + Vector3(0, 2.0, 0)
			var length := at.distance_to(to)
			if length > best_length and _ray_clear(here + Vector3(0, 1.6, 0), eye) and _ray_clear(eye, there + Vector3(0, 1.5, 0)):
				best_length = length
				best = _view(at, to, -4.0, ["day"])
	if best.is_empty():
		push_warning("Kadr canyon: wszędzie coś zasłania, biorę środek kanionu")
		var a := terrain.canyon_point(0.4)
		var b := terrain.canyon_point(0.5)
		best = _view(Vector2(a.x, a.z), Vector2(b.x, b.z), -4.0, ["day"])
	return best


## Miejsce na obwodzie okrągłego placu (część promienia `part`), z widokiem na środek. Najpierw od strony lądowiska.
## `gap`: tyle metrów wolnego po obu stronach środka (chatki wioski nie mogą zasłaniać placu).
func _find_ring(id: String, place: Vector4, part: float, times: Array, gap := 0.0) -> Dictionary:
	var c := Vector2(place.x, place.y)
	var first := (terrain.pad_center - c).normalized()
	for i in 24:
		var step := ceilf(i / 2.0) * (1.0 if i % 2 == 0 else -1.0)
		var dir := first.rotated(step * TAU / 24.0)
		var at := c + dir * place.z * part
		var back := at + dir * CAMERA_BACK
		var here := terrain.surface_point(at.x, at.y) + Vector3(0, 1.6, 0)
		var eye := terrain.surface_point(back.x, back.y) + Vector3(0, 2.0, 0)
		var near := c + dir * 4.5
		var middle := terrain.surface_point(near.x, near.y) + Vector3(0, 1.6, 0)
		var side := Vector3(-dir.y, 0.0, dir.x) * gap
		if _ray_clear(here, eye) and _ray_clear(here, middle) and (gap == 0.0
				or (_ray_clear(eye, middle + side) and _ray_clear(eye, middle - side))):
			return _view(at, c, -8.0, times)
	push_warning("Kadr %s: z każdej strony coś zasłania" % id)
	return _view(c + first * place.z * part, c, -8.0, times)


## Czy nic z warstwy świata nie stoi na odcinku (teren, trzony, głazy, ściany, chatki).
func _ray_clear(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1, [player.get_rid()])
	return player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


static func _v2(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


static func _v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])
