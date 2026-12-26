extends Node
## Wspólna część kroku 0 Szczytów (docs/Szczyty_nowy_styl_plan.md): stały świat, zatrzymane stwory, stałe kadry.
## Używają jej _peaks_look_shots.gd i _peaks_look_bench.gd. Nie dotyka zapisu gracza: własny plik w user://.
## Szczyty mają trzy poziomy, a każdy to osobny świat z tego samego ziarna. Przebieg otwiera je po kolei.
##
## Kadry wybiera kod przy pierwszym uruchomieniu i zapisuje w VIEWS_FILE. Potem zawsze czyta je z pliku,
## więc zrzuty przed i po zmianie są z tego samego miejsca. "fresh" po "--" wybiera je od nowa.
##
## Okno zamyka się samo z kodem 1 po błędzie skryptu, po przerwanym przebiegu i po limicie czasu ("limit=sekundy").
## Zawieszenie całej gry i błąd kompilacji łapie dopiero _peaks_look_run.ps1, dlatego uruchamiaj przez niego.

const PEAKS := preload("res://scenes/levels/expedition_peaks.tscn")
const SAVE := "user://test_peaks_look.json"
const VIEWS_FILE := "res://tests/_peaks_look_views.json"
## To samo ziarno mają starsze zrzuty peaks_ingame_*.png.
const SEED := 4242
## Pory doby jak na farmie i w lesie.
const TIMES := {"day": 0.42, "night": 0.93}
## Poziom -> kadry w kolejności przebiegu.
const ORDER := {
	1: ["ref", "start", "robot", "springs", "glacier", "cauldron", "creatures"],
	2: ["whiteout", "hollow", "hall"],
	3: ["valley3", "glacier3", "tunnel", "ark_corridor", "ark_reactor", "arena1", "arena3", "arena4"],
}
## Kamera gracza stoi 4,5 m za farmerem.
const CAMERA_BACK := 5.0
## Tyle czasu i klatek bez znaku życia od przebiegu oznacza, że przerwał go błąd.
const SILENT_SECONDS := 15.0
const SILENT_FRAMES := 60
const FOREVER := 1e9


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
var terrain: PeaksTerrain
var player: Player
var hud: ExpeditionHud
var dn: DayNight
var env: Environment
var weather: PeaksWeather
var landmarks: PeaksLandmarks
## Null na poziomie I. Na poziomie III to PeaksStage3.
var stage2: PeaksStage2
var cam: Camera3D
var args := {}
## id -> {"at": [x, y, z], "to": [x, y, z], "pitch", "times", opcjonalnie "cam", "aim", "fov", "hud"}
var views := {}
## Stwory i bossowie poziomu (zatrzymane) oraz rzeczy dostawione tylko do bieżącego kadru.
var beasts: Array[Node3D] = []
var made: Array[Node3D] = []

var _errors := ErrorLog.new()
var _limit := 600.0
var _started := 0
var _beat_ms := 0
var _beat_frames := 0
var _done := false
var _warmth: Warmth
## Seraki na płycie lodu: rozpad płyty zdejmuje kotwice, a kolejny kadr potrzebuje ich z powrotem.
var _anchored: Array[bool] = []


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
	if _warmth:
		_warmth.value = Warmth.MAX  # długi pomiar: bez szronu na ekranie i bez odmrożeń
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


# --- Szczyty --------------------------------------------------------------------------

## Stawia Szczyty na poziomie 1, 2 albo 3 (poprzedni świat znika). Zwraca false, gdy czegoś w nim brakuje.
func open_peaks(number: int) -> bool:
	await _close_level()
	GameState.save_path = SAVE
	GameState.new_game(SEED)
	GameState.cycle = 1  # bez podpowiedzi pierwszego dnia
	GameState.time_of_day = TIMES["day"]
	GameState.flashlight_on = true
	GameState.start_run({}, {"biome": &"peaks", "level": number, "any_level": true, "seed": SEED})
	# Zapis przed startem sceny: cokolwiek wczyta grę po drodze, dostanie ten sam świat.
	var error := GameState.save_game()
	if error != OK:
		fail("Nie zapisano %s: %s" % [SAVE, error_string(error)])
		return false
	seed(SEED)
	level = PEAKS.instantiate() as Node3D
	level.set("return_scene", "")
	terrain = level.get_node("Level/Terrain") as PeaksTerrain
	terrain.terrain_seed = SEED
	add_child(level)
	_beat()  # budowa świata trwa kilka sekund w jednej klatce
	var director := level.get("director") as SpawnDirector
	director.enabled = false
	director.packs = []  # etap 3 sam włącza reżysera co klatkę
	level.set("_awakening_rate", 0.0)  # inaczej w długim pomiarze przychodzi burza
	_warmth = level.get("warmth") as Warmth
	var pride := level.get("pride") as Node
	if pride:  # stado w kotle budzi się na widok gracza
		pride.process_mode = Node.PROCESS_MODE_DISABLED
	stage2 = level.get("stage2") as PeaksStage2
	if stage2:
		_calm()
	if stage2 is PeaksStage3:
		var s3 := stage2 as PeaksStage3
		s3.shift.enabled = false
		s3.wyrm.enabled = false
		if s3.crew:
			s3.crew.process_mode = Node.PROCESS_MODE_DISABLED
	_fix_particles(level)
	await frames(10)

	player = level.get_node("Player") as Player
	hud = level.get_node("HUD") as ExpeditionHud
	env = (level.get_node("WorldEnvironment") as WorldEnvironment).environment
	dn = level.get("day_night") as DayNight
	weather = level.get("weather") as PeaksWeather
	landmarks = level.get("landmarks") as PeaksLandmarks
	player.input_enabled = false
	player.fall_damage = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for n: Node in [level, player, dn] + player.find_children("*", "", true, false):
		n.set_process_input(false)
		n.set_process_unhandled_input(false)
		n.set_process_unhandled_key_input(false)
	hud.set_process(false)  # inaczej prosi o kliknięcie, bo myszka nie jest złapana
	dn.drive_clock = false
	dn.set_look_new(args.get("look", "old") == "new")
	if not _world_complete(number):
		return false
	# Powiadomienia startowe znikają, stwory osiadają na ziemi. Potem stoją, żeby kadry były takie same.
	await seconds(6.0)
	for n in get_tree().get_nodes_in_group("forest_creature"):
		if n is Hjaltar:
			n.set_physics_process(false)  # sam węzeł działa dalej: ma cząsteczki oddechu
		else:
			n.process_mode = Node.PROCESS_MODE_DISABLED
		beasts.append(n as Node3D)
	if stage2 is PeaksStage3:
		for f in (stage2 as PeaksStage3).plate.floes:
			_anchored.append(f.anchored)
	return _load_views(number)


func _close_level() -> void:
	made.clear()
	beasts.clear()
	_anchored.clear()
	_warmth = null
	stage2 = null
	if level:
		cam.current = true
		level.queue_free()
		level = null
		await frames(5)


func _world_complete(number: int) -> bool:
	var missing := ""
	if terrain.pools.size() < 2 or terrain.glacier.size() < 2 or landmarks == null or landmarks.robot == null:
		missing = "źródeł, lodowca albo robota"
	elif number == 2 and (stage2 == null or stage2.hollow == null or stage2.hall == null):
		missing = "Doliny albo hali"
	elif number == 3:
		var s3 := stage2 as PeaksStage3
		if s3 == null or s3.tunnels.is_empty() or s3.ark == null or s3.plate == null or s3.hjaltar == null:
			missing = "tunelu, Arki albo Serca Lodowca"
	if missing != "":
		fail("Świat %d na poziomie %d nie ma %s: zmień SEED" % [SEED, number, missing])
		return false
	return true


## Te same cząsteczki przy każdym uruchomieniu.
func _fix_particles(root: Node) -> void:
	var i := 0
	for p: GPUParticles3D in root.find_children("*", "GPUParticles3D", true, false):
		i += 1
		p.use_fixed_seed = true
		p.seed = SEED + i


## Ustawia kadr i porę doby, czeka `settle` sekund, aż śnieg, mgła i kamera się ułożą.
func show_view(id: String, time: String, settle: float) -> void:
	_clear_view()
	seed(SEED)
	var v: Dictionary = views[id]
	var at := _v3(v["at"])
	var to := _v3(v["to"])
	GameState.time_of_day = TIMES[time]
	dn.apply(TIMES[time])
	player.global_position = at + Vector3(0, 0.1, 0)
	_stage_view(id, at, to)
	player.velocity = Vector3.ZERO
	player.push_velocity = Vector3.ZERO
	player.reset_fall()
	player.heal(1000.0)
	var dir := _flat2(to - player.global_position)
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
	hud.visible = v.get("hud", false)
	hud._process(0.0)
	(hud.get("_click_hint") as CanvasItem).visible = false
	await seconds(settle)


# --- Co dzieje się w kadrze -----------------------------------------------------------

## Sprząta po poprzednim kadrze: dostawione stwory, zamieć, pobyt w Arce, walki.
func _clear_view() -> void:
	for n in made:
		n.queue_free()
	made.clear()
	if stage2 == null:
		return
	_calm()
	if stage2.matron:
		stage2.matron.state = AvalancheMatron.State.SLEEP
	if stage2.warden:
		stage2.warden.state = PrismWarden.State.SLEEP
	if stage2 is PeaksStage3:
		var s3 := stage2 as PeaksStage3
		if s3.ark.inside:
			s3.ark.leave()
		_reset_arena(s3)


func _calm() -> void:
	stage2.whiteout.state = Whiteout.State.CALM
	stage2.whiteout.left = FOREVER
	stage2.whiteout.amount = 0.0
	stage2.whiteout.cue = 0.0


func _stage_view(id: String, at: Vector3, to: Vector3) -> void:
	match id:
		"creatures":
			_place_creatures(at, _flat2(to - at))
		"whiteout":
			stage2.whiteout.force(FOREVER)
			stage2.whiteout.amount = 1.0
		"ark_corridor", "ark_reactor":
			var s3 := stage2 as PeaksStage3
			s3.ark.enter()
			s3.in_ark = true  # inaczej zabezpieczenie w PeaksStage3 od razu odsyła farmera na powierzchnię
			if id == "ark_corridor":
				_place_shells(s3)
			else:
				_place_mimic(s3)
		"arena1", "arena3", "arena4":
			_place_wyrm(stage2 as PeaksStage3, int(id.right(1)), at, to)


## Stwory etapów 1-3 w dwóch rzędach, przodem do farmera.
func _place_creatures(at: Vector3, dir: Vector2) -> void:
	var side := Vector2(-dir.y, dir.x)
	var rows := [["shardskipper", "driftroller", "", "frostskater", "shardskipper"],
		["gale_piper", "rimecat", "thawborer", "rimeweaver", "gale_piper"]]
	for r in rows.size():
		for i in 5:
			var kind: String = rows[r][i]
			if kind == "":
				continue  # przed samym farmerem
			var q := Vector2(at.x, at.z) + dir * (5.0 + r * 4.0) + side * (i - 2.0) * 2.7
			var c: ForestCreature
			if kind == "rimecat":
				c = Rimecat.new()
			else:
				c = SpawnDirector.make_creature(kind)
			c.ground_height = terrain.mesh_height_at
			level.get_node("Level").add_child(c)
			c.global_position = terrain.surface_point(q.x, q.y) + Vector3(0, 2.0 if kind == "rimeweaver" else 0.0, 0)
			c.rotation.y = atan2(-dir.x, -dir.y)
			if c is Thawborer:
				c.call("_show_body", true)  # wynurzony, a nie sam kopczyk
			c.process_mode = Node.PROCESS_MODE_DISABLED
			made.append(c)


## Trzy skorupy Mimika w głębi korytarza Arki.
func _place_shells(s3: PeaksStage3) -> void:
	var spots: Array[Vector3] = [FrozenArk.ring_point(66.0, 12.8), FrozenArk.ring_point(54.0, 11.2), FrozenArk.ring_point(42.0, 12.6)]
	for k in mini(spots.size(), s3.crew.shells.size()):
		s3.crew.shells[k].position = spots[k] + Vector3(0, 0.05, 0)
		s3.crew.shells[k].rotation.y = deg_to_rad(156.0 - 12.0 * k)


func _place_mimic(s3: PeaksStage3) -> void:
	var m := MimicTrue.new()
	m.ark = s3.ark
	m.position = Vector3(29.0, 0.05, 0)
	m.rotation.y = -PI * 0.5
	s3.ark.interior.add_child(m)
	m.process_mode = Node.PROCESS_MODE_DISABLED
	made.append(m)


## Hjaltar w stałej pozie: 1 = wyskok spod lodu, 3 = przelot z oddechem, 4 = między krami. Głowa jedzie po krzywej stałym
## krokiem, więc poza nie zależy od liczby klatek.
func _place_wyrm(s3: PeaksStage3, phase: int, at: Vector3, to: Vector3) -> void:
	var hj := s3.hjaltar
	var plate := s3.plate
	var c := plate.global_position
	var d2 := _flat2(to - at)
	var ahead := Vector3(d2.x, 0, d2.y)
	var side := Vector3(-d2.y, 0, d2.x)  # w prawo
	hj.wake()
	hj.phase = phase
	hj.rig.visible = true
	var path := PackedVector3Array()
	match phase:
		1:
			hj.health = hj.max_health * 0.9
			var from := c - side * 8.0
			plate.break_hole(from, Hjaltar.HOLE_RADIUS)
			hj.rig.reset(from + Vector3(0, -4.0, 0), Vector3.UP)
			for i in 61:
				var u := i / 60.0 * 0.72
				path.append(from + side * 16.0 * u + Vector3(0, -4.0 + 13.5 * sin(u * PI), 0))
		3:
			hj.health = hj.max_health * 0.4
			hj.rig.reset(c + side * 24.0 + Vector3(0, 6.5, 0), -side)
			for i in 61:
				path.append(c + side * lerpf(24.0, -4.0, i / 60.0) + Vector3(0, 6.5, 0))
		4:
			hj.health = hj.max_health * 0.2
			plate.shatter()
			for s in hj.seracs:
				s.visible = false
			# Od lewej strony, łukiem przez dalszą część jeziora, na końcu głowa nad wodę.
			var a0 := atan2(-side.z, -side.x)
			hj.rig.reset(c - side * 12.0 + Vector3(0, -0.5, 0), ahead)
			for i in 121:
				var u := i / 120.0
				var a := a0 + u * PI
				path.append(c + Vector3(cos(a), 0, sin(a)) * 12.0 + Vector3(0, lerpf(-0.5, 3.0, smoothstep(0.85, 1.0, u)), 0))
	hj.rig.spread = 1.0 if phase == 3 else 0.0
	hj.rig.mouth_open = phase != 1
	for p in path:
		hj.rig.move_head(p, 1.0 / 60.0)
	var glow := hj.get("_glow") as OmniLight3D
	glow.visible = true
	glow.light_energy = 5.0
	glow.global_position = path[path.size() - 1] + hj.rig.forward() * 1.5
	if phase == 3:
		(hj.get("_breath") as GPUParticles3D).emitting = true
		hj.call("_aim_breath", -side * 0.55 + Vector3(0, -0.85, 0))
	for f in plate.floes:
		f.back = FOREVER  # przeręble nie zamarzają w czasie pomiaru
	if phase == 4:
		_stand_on_floe(plate, at)


## Farmer na środku najbliższej kry (między krami jest woda).
func _stand_on_floe(plate: IcePlate, at: Vector3) -> void:
	var q := plate.to_local(at)
	var best := plate.floes[0]
	for f in plate.floes:
		if f.c.distance_to(Vector2(q.x, q.z)) < best.c.distance_to(Vector2(q.x, q.z)):
			best = f
	best.gone = false
	best.full.disabled = true
	best.small.disabled = false
	player.global_position = plate.to_global(Vector3(best.c.x, 0.2, best.c.y))


## Cała płyta, wszystkie seraki, Hjaltar śpi pod lodem.
func _reset_arena(s3: PeaksStage3) -> void:
	var plate := s3.plate
	(plate.get("_rng") as RandomNumberGenerator).seed = SEED  # rozpad zatapia za każdym razem te same kry
	plate.broken = false
	for i in plate.floes.size():
		var f := plate.floes[i]
		f.anchored = _anchored[i]
		f.gone = false
		f.back = 0.0
		f.tell = -1.0
		f.stand = 0.0
		f.limit = FOREVER  # kra pod farmerem nie tonie w czasie pomiaru
		f.full.disabled = false
		f.small.disabled = true
		f.mesh.visible = true
		f.mesh.position.y = 0.0
	var hj := s3.hjaltar
	hj.state = Hjaltar.State.SLEEP
	hj.rig.visible = false
	(hj.get("_glow") as OmniLight3D).visible = false
	(hj.get("_breath") as GPUParticles3D).emitting = false
	for s in hj.seracs:
		s.visible = true


# --- Kadry ------------------------------------------------------------------------------

## Kadry poziomu z argumentu "only=ref,robot"; bez niego wszystkie.
func wanted(number: int) -> Array:
	var all: Array = ORDER[number]
	if not args.has("only"):
		return all
	var only := (args["only"] as String).split(",")
	return all.filter(func(id: String) -> bool: return only.has(id))


## Poziomy, które trzeba otworzyć. Pusta lista = błąd w "only".
func wanted_levels() -> Array[int]:
	var out: Array[int] = []
	var known: Array = []
	for number: int in ORDER:
		known.append_array(ORDER[number])
		if not wanted(number).is_empty():
			out.append(number)
	if args.has("only"):
		for id in (args["only"] as String).split(","):
			if not known.has(id):
				fail("Nie ma kadru \"%s\". Są: %s" % [id, ", ".join(known)])
				out.clear()
				break
	return out


func _load_views(number: int) -> bool:
	if views.is_empty() and FileAccess.file_exists(VIEWS_FILE) and not args.has("fresh"):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(VIEWS_FILE))
		if not data is Dictionary or int(data.get("seed", 0)) != SEED:
			fail("%s jest z innego świata albo uszkodzony: uruchom z \"fresh\"" % VIEWS_FILE)
			return false
		views = data["views"]
		print("kadry z pliku ", VIEWS_FILE)
	if views.has_all(ORDER[number]):
		return true
	match number:
		1:
			views.merge(_find_views_1(), true)
		2:
			views.merge(_find_views_2(), true)
		3:
			views.merge(_find_views_3(), true)
	_beat()
	var file := FileAccess.open(VIEWS_FILE, FileAccess.WRITE)
	if file == null:
		fail("Nie zapisano %s: %s" % [VIEWS_FILE, error_string(FileAccess.get_open_error())])
		return false
	file.store_string(JSON.stringify({"seed": SEED, "views": views}, "\t") + "\n")
	file.close()
	print("kadry poziomu %d wybrane i zapisane w %s" % [number, VIEWS_FILE])
	return true


func _find_views_1() -> Dictionary:
	var t := terrain
	var both := ["day", "night"]
	var ref := _find_ref()
	var out := {"ref": ref, "start": _start_view(both)}
	# Robot z tego samego miejsca co starszy zrzut peaks_ingame_5_robot.
	var rp := t.robot_point()
	var f3 := Vector3(t.robot_facing.x, 0, t.robot_facing.y)
	var side := Vector3(-f3.z, 0, f3.x)
	var eye := rp + f3 * 52.0 + side * 14.0
	eye.y = maxf(t.mesh_height_at(eye.x, eye.z), rp.y - 4.0) + 4.0
	var stand := rp + f3 * 28.0 + side * 5.0
	out["robot"] = _view(t.surface_point(stand.x, stand.z), rp, -4.0, both,
		{"cam": _a3(eye), "aim": _a3(rp + f3 * 6.0 + Vector3(0, 16.0, 0)), "fov": 62.0})
	# Źródła od najniższego basenu w górę: przez całą parę.
	var low := t.pools[t.pools.size() - 1]
	var top := t.pools[1] if t.pools.size() > 2 else t.pools[0]
	var down := (Vector2(low.x, low.y) - Vector2(top.x, top.y)).normalized()
	var from := Vector2(low.x, low.y) + down * (low.z + 4.0)
	out["springs"] = _view(t.surface_point(from.x, from.y), Vector3(top.x, top.w, top.y), -2.0, both)
	out["glacier"] = _find_glacier("glacier", both)
	out["cauldron"] = _find_ring("cauldron", t.arena_point(), 14.0, _flat2(t.pad_point() - t.arena_point()), both)
	# Stwory w miejscu kadru "ref", ale z kamery gracza: mają się odróżniać od tła.
	out["creatures"] = _view(_v3(ref["at"]), _v3(ref["to"]), -10.0, both)
	return out


func _find_views_2() -> Dictionary:
	var t := terrain
	var both := ["day", "night"]
	# Zamieć: farmer patrzy na najbliższe lądowisku źródło ciepła, które ma być widać przez biel.
	var warm := t.heaters[0]
	for h in t.heaters:
		if Vector2(h.x, h.y).distance_to(t.pad_center) < Vector2(warm.x, warm.y).distance_to(t.pad_center):
			warm = h
	var toward := (Vector2(warm.x, warm.y) - t.pad_center).normalized()
	var at := Vector2(warm.x, warm.y) - toward * 9.0
	var out := {"whiteout": _view(t.surface_point(at.x, at.y), t.surface_point(warm.x, warm.y), -4.0, both)}
	var hc := stage2.hollow.global_position
	out["hollow"] = _find_ring("hollow", hc, 10.0, _flat2(t.pad_point() - hc), both)
	var hall := stage2.hall
	out["hall"] = _find_ring("hall", hall.global_position, hall.radius * 0.6, _flat2(hall.mouth), ["day"])
	return out


func _find_views_3() -> Dictionary:
	var t := terrain
	var s3 := stage2 as PeaksStage3
	var both := ["day", "night"]
	var out := {"valley3": _start_view(both), "glacier3": _find_glacier("glacier3", both)}
	var tn := t.ice3.tunnels[mini(1, t.ice3.tunnels.size() - 1)]
	out["tunnel"] = _view(tn.point(10.0) + Vector3(0, 0.1, 0), tn.point(20.0), -4.0, ["day"])
	out["ark_corridor"] = _view(s3.ark.from_inside(FrozenArk.ring_point(84.0, 11.6)),
		s3.ark.from_inside(FrozenArk.ring_point(70.0, 11.8)), -4.0, ["day"])
	out["ark_reactor"] = _view(s3.ark.from_inside(Vector3(21.0, 0.05, 0)), s3.ark.from_inside(Vector3(29.0, 0, 0)), 0.0, ["day"])
	var c := s3.plate.global_position
	var arena := _find_ring("arena1", c, 14.0, (t.ramp[0] - t.summit).normalized(), both, c.y)
	for id: String in ["arena1", "arena3", "arena4"]:
		out[id] = arena.duplicate(true)
	return out


static func _view(at: Vector3, to: Vector3, pitch: float, times: Array, more := {}) -> Dictionary:
	return {"at": _a3(at), "to": _a3(to), "pitch": pitch, "times": times}.merged(more)


## To, co gracz widzi zaraz po wylądowaniu, z interfejsem.
func _start_view(times: Array) -> Dictionary:
	var toward := (terrain.summit - terrain.pad_center).normalized()
	var at := terrain.pad_center - toward * 2.0
	return _view(terrain.surface_point(at.x, at.y), terrain.arena_point(), -2.0, times, {"hud": true})


## Kadr ustawiony jak PE_M.jpg: farmer na dole, przed nim strumień, robot 13 stopni w lewo od osi, szczyt 12 w prawo.
## Kamera jak w PE() z main4.gd: 6,5 m za farmerem i 1,25 m w prawo od niego, 2,5 m nad ziemią, pole widzenia 56 stopni.
## Gdy ziarno odbiło mapę, robot stoi po prawej, więc cały kadr jest lustrzany.
func _find_ref() -> Dictionary:
	var t := terrain
	var trunks := (level.get("details") as PeaksDetails).trunks
	var best := {}
	var best_score := -FOREVER
	for distance in range(55, 216, 5):
		for turn in range(-40, 41, 4):
			var at := t.robot + t.robot_facing.rotated(deg_to_rad(turn)) * float(distance)
			if not _open_ground(at):
				continue
			var to_robot := (t.robot - at).normalized()
			var apart := rad_to_deg(to_robot.angle_to((t.summit - at).normalized()))  # dodatni = szczyt na prawo od robota
			var mirror := -1.0 if apart < 0.0 else 1.0
			var look := to_robot.rotated(deg_to_rad(13.0 * mirror))
			var right := Vector2(-look.y, look.x) * mirror
			var from := at - look * 6.5 + right * 1.25
			# Czubek głowy robota 20 stopni nad okiem kamery, jak w PE_M: wyżej ucina go brzeg kadru.
			var top := rad_to_deg(atan((t.robot_point().y + 36.0 - _eye(at, from).y) / from.distance_to(t.robot)))
			if top > 27.0:
				continue
			var blocked := false
			for tree in trunks:  # gałęzie nie mają kolizji, więc promień ich nie widzi
				var v := Vector2(tree.x, tree.z) - from
				if v.length() < 7.0 or (v.length() < 45.0 and absf(v.cross(to_robot)) < 4.5 and v.dot(to_robot) > 0.0):
					blocked = true
					break
			if blocked:
				continue
			var score := -absf(absf(apart) - 25.0) * 0.25 - absf(top - 20.0) * 0.4
			for ahead: float in [4.0, 6.0, 8.0]:
				if t.line_distance("stream", at.x + look.x * ahead, at.y + look.y * ahead) < 2.0:
					score += 3.0
					break
			for tree in trunks:
				var v := Vector2(tree.x, tree.z) - from
				var angle := absf(rad_to_deg(look.angle_to(v)))
				if v.length() > 9.0 and v.length() < 35.0 and angle > 16.0 and angle < 42.0:
					score += 0.3  # ciemne sosny po bokach
			if score > best_score and _ref_clear(at, from, look):
				best_score = score
				best = {"at": at, "from": from, "look": look, "mirror": mirror}
	if best.is_empty():
		push_warning("Kadr ref: nie ma dobrego miejsca, biorę lądowisko")
		var toward := (t.robot - t.pad_center).normalized()
		best = {"at": t.pad_center, "from": t.pad_center - toward * 6.5, "look": toward, "mirror": 1.0}
	var a: Vector2 = best["at"]
	var from2: Vector2 = best["from"]
	var look2: Vector2 = best["look"]
	var eye := _eye(a, from2)
	var aim := from2 + look2 * 18.8
	var to := a + look2 * 20.0
	print("kadr ref: ocena %.1f%s" % [best_score, ", odbicie lustrzane PE_M" if float(best["mirror"]) < 0.0 else ""])
	return _view(t.surface_point(a.x, a.y), t.surface_point(to.x, to.y), -8.0, ["day", "night"],
		{"cam": _a3(eye), "aim": [aim.x, eye.y + 2.2, aim.y], "fov": 56.0})


func _eye(at: Vector2, from: Vector2) -> Vector3:
	var y := maxf(terrain.surface_point(at.x, at.y).y + 2.5, terrain.surface_point(from.x, from.y).y + 1.6)
	return Vector3(from.x, y, from.y)


func _open_ground(p: Vector2) -> bool:
	var t := terrain
	var lim := t.half_size - 20.0
	return absf(p.x) < lim and absf(p.y) < lim and not t.near_pad(p.x, p.y, 4.0) and not t.in_springs(p.x, p.y, 8.0) \
		and not t.in_robot(p.x, p.y, 10.0) and t.ice_at(p.x, p.y) < 0.3 and t.slope_at(p.x, p.y) < 0.15


## Z kamery widać robota (pierś i głowę) i farmera, a przed farmerem jest miejsce na grupę stworów.
func _ref_clear(at: Vector2, from: Vector2, look: Vector2) -> bool:
	var eye := _eye(at, from)
	var front := terrain.robot_point() + Vector3(terrain.robot_facing.x, 0, terrain.robot_facing.y) * 16.0
	for height: float in [18.0, 31.0]:
		if not _ray_clear(eye, front + Vector3(0, height, 0)):
			return false
	var here := terrain.surface_point(at.x, at.y) + Vector3(0, 1.4, 0)
	var ahead := at + look * 9.0
	return _ray_clear(eye, here) and _ray_clear(here, terrain.surface_point(ahead.x, ahead.y) + Vector3(0, 1.4, 0))


## Lodowiec pod nogami, widok w górę jęzora. Omija szczeliny, a na poziomie III także otwory i pokrywy.
func _find_glacier(id: String, times: Array) -> Dictionary:
	var t := terrain
	var length := t.glacier_s[t.glacier_s.size() - 1]
	for part: float in [0.62, 0.56, 0.68, 0.5, 0.74, 0.44, 0.8, 0.38]:
		for lat: float in [0.0, 5.0, -5.0, 9.0, -9.0]:
			var at := _glacier_point(length * part, lat)
			var to := _glacier_point(length * part - 20.0, lat * 0.5)
			var ice := t.ice_at(at.x, at.y)
			if ice < 0.45 or ice > 0.9 or t.slope_at(at.x, at.y) > 0.4 or (t.ice3 and t.ice3.blocks(at.x, at.y, 2.0)):
				continue
			var back := at + (at - to).normalized() * CAMERA_BACK
			var here := t.surface_point(at.x, at.y) + Vector3(0, 1.6, 0)
			if _ray_clear(here, t.surface_point(back.x, back.y) + Vector3(0, 2.2, 0)) \
					and _ray_clear(here, t.surface_point(to.x, to.y) + Vector3(0, 2.0, 0)):
				return _view(t.surface_point(at.x, at.y), t.surface_point(to.x, to.y), -6.0, times)
	push_warning("Kadr %s: wszędzie coś zasłania, biorę środek lodowca" % id)
	var a := _glacier_point(length * 0.6, 0.0)
	var b := _glacier_point(length * 0.6 - 20.0, 0.0)
	return _view(t.surface_point(a.x, a.y), t.surface_point(b.x, b.y), -6.0, times)


## Punkt lodowca: droga od kotła w dół i odsunięcie w bok.
func _glacier_point(along: float, lat: float) -> Vector2:
	var g := terrain.glacier
	var s := terrain.glacier_s
	along = clampf(along, 0.0, s[s.size() - 1])
	var i := 0
	while i < s.size() - 2 and s[i + 1] < along:
		i += 1
	var d := (g[i + 1] - g[i]).normalized()
	return g[i].lerp(g[i + 1], (along - s[i]) / maxf(s[i + 1] - s[i], 0.001)) + Vector2(-d.y, d.x) * lat


## Miejsce na okręgu wokół `c`, z widokiem na środek; najpierw od strony `first`. `floor_y`: podłoga, która nie jest terenem.
func _find_ring(id: String, c: Vector3, radius: float, first: Vector2, times: Array, floor_y := INF) -> Dictionary:
	for i in 24:
		var step := ceilf(i / 2.0) * (1.0 if i % 2 == 0 else -1.0)
		var dir := first.rotated(step * TAU / 24.0)
		var here := _ring_point(c, dir * radius, floor_y)
		var chest := here + Vector3(0, 1.6, 0)
		var eye := _ring_point(c, dir * (radius + CAMERA_BACK), floor_y) + Vector3(0, 2.0, 0)
		var near := _ring_point(c, dir * 6.0, floor_y) + Vector3(0, 1.6, 0)
		if _ray_clear(chest, eye) and _ray_clear(chest, near):
			return _view(here, c, -4.0, times)
	push_warning("Kadr %s: z każdej strony coś zasłania" % id)
	return _view(_ring_point(c, first * radius, floor_y), c, -4.0, times)


func _ring_point(c: Vector3, off: Vector2, floor_y: float) -> Vector3:
	if floor_y != INF:
		return Vector3(c.x + off.x, floor_y, c.z + off.y)
	return terrain.surface_point(c.x + off.x, c.z + off.y)


## Czy nic z warstwy świata nie stoi na odcinku (teren, pnie, głazy, robot, filary).
func _ray_clear(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1, [player.get_rid()])
	return player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


static func _flat2(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z).normalized()


static func _a3(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


static func _v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])
