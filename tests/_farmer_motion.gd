extends Node
## Etap 2 planu postaci (docs/Postacie_plan.md): nagranie obecnego ruchu farmera, stan wyjściowy do porównań.
## Czas gry stały (--fixed-fps 30): nagranie nie zależy od szybkości komputera. Sterowanie udawane (Input.action_press,
## jak klawisze), kamera gry albo kamera z boku / z przodu, która idzie za farmerem.
## Ujęcia na łące (równy teren): bieg i sprint z boku (start, bieg, hamowanie), bieg z przodu, zawrócenie i łuk z kamery
## gry, bieg w bok, skok, dash, Idle z bliska, obrót w miejscu (z góry), strzały w biegu, bieg w bok i tyłem
## z celowaniem; na bagnie: podejście
## na zbocze Kościanego Kurhanu i brodzenie. Model jak w grze (farmer v2; `farmer=v1` po "--": stary).
## Wynik: art/source/sketches/farmer_motion_<ujęcie>.gif (15 kl./s, składa ffmpeg), klatki w katalogu `out=`.
## W konsoli dla każdego ujęcia: ślizganie stóp (średnia prędkość stopy względem ziemi, gdy stoi na ziemi; 0 = idealnie).
## Sam pomiar, bez klatek (ok. 2 min zamiast 10): `shots=0`.
## Uruchom (z oknem; mysz jest przechwytywana na czas nagrania):
##   Godot_v4.7.2-stable_win64.exe --path . --windowed --resolution 960x540 --fixed-fps 30 res://tests/_farmer_motion.tscn -- out=<katalog>
## Po "--": only=run_side,jump_side (tylko te ujęcia), time=0.93 (noc), tag=night (dopisek do nazw GIF-ów),
##   gif=0 (same klatki, bez GIF-ów; do porównań klatka po klatce).

const MEADOW := "res://scenes/levels/expedition_meadow.tscn"
const MARSH := "res://scenes/levels/expedition_marsh.tscn"
const GIF := "res://art/source/sketches/farmer_motion_%s.gif"
const ACTIONS := [&"move_forward", &"move_back", &"move_left", &"move_right", &"sprint", &"jump", &"dash"]
## Stopa stoi, gdy mierzony punkt (podeszwa albo kostka) jest najwyżej tyle nad swoją wysokością spoczynkową (m),
## licząc od ziemi pod tą stopą (promień w dół, więc też na zboczu).
const STANCE_LIFT := 0.03
## Stojąca stopa w pionie rusza się najwyżej tyle na klatkę (m).
const STILL_Y := 0.01

var _out := ""
var _only: PackedStringArray = []
## Pora doby (0..1, 0,42 = przedpołudnie, 0,93 = noc) i dopisek do nazw GIF-ów (`tag=night`).
var _time := 0.42
var _tag := ""
var _gif := true
var _level: Node3D
var _player: Player
var _skeleton: Skeleton3D
var _side_cam: Camera3D
var _cam_mode := "game"
var _drive := Callable()
var _t := 0.0
var _taps: Array[StringName] = []
var _dir := Vector3.FORWARD
## Próbka na każdą narysowaną klatkę: [na ziemi, lewa kostka, prawa kostka, lewa stoi, prawa stoi].
var _feet: Array[Array] = []
var _final_feet: Array = []
var _ankle_rest := 0.15
## Mierzony punkt: podeszwa (model z palcami) albo kostka.
var _sole := false
## Który punkt podeszwy dotyka ziemi: 0 kostka, 1 nasada palców, 2 pięta (porównujemy tylko ten sam punkt).
var _contact := [0, 0]
var _shots := true
## `trace=1`: każda próbka stojącej stopy w konsoli (czas, stan animacji, stopa, prędkość).
var _trace := false


func _ready() -> void:
	process_physics_priority = -100  # sterowanie przed graczem w tej samej klatce fizyki
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.trim_prefix("out=")
		elif a.begins_with("only="):
			_only = a.trim_prefix("only=").split(",")
		elif a.begins_with("time="):
			_time = float(a.trim_prefix("time="))
		elif a.begins_with("tag="):
			_tag = "_" + a.trim_prefix("tag=")
		elif a == "gif=0":
			_gif = false
		elif a == "trace=1":
			_trace = true
		elif a == "shots=0":
			_shots = false
			_gif = false
	if _out == "":
		_out = OS.get_user_data_dir().path_join("farmer_motion")
	DirAccess.make_dir_recursive_absolute(_out)
	GameState.save_path = "user://test_farmer_motion.json"
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	await _load(MEADOW, &"meadow")
	await _start_at(_player.global_position, _open_dir(_player.global_position, 40.0))
	await _seg("run_side", "side", 3.6, _d_run)
	await _seg("sprint_side", "side", 3.6, _d_sprint)
	await _seg("run_front", "front", 2.6, _d_forward)
	await _seg("turn_back", "game", 3.2, _d_turn_back)
	await _seg("turn_curve", "game", 3.2, _d_turn_curve)
	await _seg("strafe", "game", 3.2, _d_strafe)
	await _seg("jump_side", "side", 3.0, _d_jump)
	await _seg("dash_side", "side", 2.8, _d_dash)
	await _seg("idle_front", "close", 4.0, _d_idle)
	await _seg("turn_place", "high", 3.4, _d_turn_place)
	await _seg("shoot_run", "game", 3.0, _d_shoot_run)
	await _seg("strafe_aim", "game", 3.2, _d_strafe_aim)
	_level.queue_free()
	await _frames(3)

	if _only.is_empty() or _only.has("slope_side") or _only.has("wade_side"):
		await _load(MARSH, &"marsh")
		var terrain := _level.get_node("Level/Terrain") as MarshTerrain
		var b := Vector2(terrain.barrow.x, terrain.barrow.y)
		var pad := terrain.pad_center
		var from := b + (pad - b).normalized() * 28.0
		await _start_at(Vector3(from.x, 0, from.y), Vector3(b.x - from.x, 0, b.y - from.y).normalized())
		await _seg("slope_side", "side", 3.6, _d_forward)
		var main: PackedVector2Array = terrain.channels[0]["points"]
		var near := main[0]
		for q in main:
			if q.distance_to(pad) < near.distance_to(pad):
				near = q
		var start := near + (pad - near).normalized() * 9.0
		await _start_at(Vector3(start.x, 0, start.y), Vector3(near.x - start.x, 0, near.y - start.y).normalized())
		await _seg("wade_side", "side", 4.0, _d_forward)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().quit()


# --- sterowanie w ujęciach (t = czas ujęcia w s) ---

func _d_run(t: float) -> void:
	_hold(&"move_forward", t > 0.5 and t < 2.6)


func _d_sprint(t: float) -> void:
	_hold(&"move_forward", t > 0.4 and t < 2.7)
	if _once(t, 0.45):
		_tap(&"sprint")


func _d_forward(t: float) -> void:
	_hold(&"move_forward", t > 0.25)


func _d_turn_back(t: float) -> void:
	_hold(&"move_forward", t > 0.2 and t < 1.5)
	_hold(&"move_back", t >= 1.5)


func _d_turn_curve(t: float) -> void:
	_hold(&"move_forward", t > 0.2)
	if t > 1.0 and t < 2.4:
		(_player.get_node("CameraPivot") as Node3D).rotation.y += deg_to_rad(110.0) / 1.4 / Engine.physics_ticks_per_second


func _d_strafe(t: float) -> void:
	_hold(&"move_left", t > 0.3 and t < 1.6)
	_hold(&"move_right", t >= 1.6 and t < 2.9)


func _d_jump(t: float) -> void:
	_hold(&"move_forward", t > 0.2 and t < 2.7)
	if _once(t, 1.1):
		_tap(&"jump")


func _d_dash(t: float) -> void:
	_hold(&"move_forward", t > 0.2 and t < 2.5)
	if _once(t, 1.0):
		_tap(&"dash")


func _d_idle(_t2: float) -> void:
	pass


## Obrót w miejscu: kamera skręca o 100°, strzał obraca farmera do kamery (stopy robią kroki), potem z powrotem.
func _d_turn_place(t: float) -> void:
	var pivot := _player.get_node("CameraPivot") as Node3D
	if _once(t, 0.5):
		pivot.rotation.y += deg_to_rad(100.0)
		_player.play_shoot()
	if _once(t, 2.0):
		pivot.rotation.y -= deg_to_rad(100.0)
		_player.play_shoot()


## Bieg w bok i do tyłu ze strzałami: farmer patrzy w cel (w przód kamery), nogi biegną w stronę ruchu.
func _d_strafe_aim(t: float) -> void:
	_hold(&"move_left", t > 0.3 and t < 1.4)
	_hold(&"move_back", t >= 1.4 and t < 2.2)
	_hold(&"move_right", t >= 2.2 and t < 3.0)
	for at in [0.2, 0.6, 1.0, 1.4, 1.8, 2.2, 2.6]:
		if _once(t, at):
			_player.play_shoot()


## Bieg i strzały w biegu (strzał na górze ciała, głowa za celem).
func _d_shoot_run(t: float) -> void:
	_hold(&"move_forward", t > 0.2 and t < 2.7)
	for at in [0.9, 1.5, 2.1]:
		if _once(t, at):
			_player.play_shoot()


## Miejsce startu ujęć: farmer spada na teren w `at`, czeka, aż wyląduje; każde ujęcie zaczyna stąd.
var _start := Vector3.ZERO
var _start_dir := Vector3.FORWARD


func _start_at(at: Vector3, dir: Vector3) -> void:
	_place(at + Vector3(0, 3.0, 0), dir)
	await _frames(45)
	_start = _player.global_position
	_start_dir = dir


func _load(path: String, biome: StringName) -> void:
	GameState.new_game(4242)
	GameState.time_of_day = _time
	GameState.start_run({}, {"biome": biome})
	_level = (load(path) as PackedScene).instantiate()
	_level.set("return_scene", "")
	if biome == &"marsh":
		(_level.get_node("Level/Terrain") as MarshTerrain).terrain_seed = 4242
	add_child(_level)
	await _frames(5)
	(_level.get("day_night") as DayNight).drive_clock = false
	(_level.get("day_night") as DayNight).apply(_time)
	if _level.get("director"):
		(_level.get("director") as Object).set("enabled", false)
	(_level.get_node("HUD") as CanvasLayer).visible = false
	for group: String in ["forest_creature", "creature", "critter", "shoebill", "leech"]:
		for node in get_tree().get_nodes_in_group(group):
			if node is Node3D:
				(node as Node3D).global_position += Vector3(0, -800, 0)
			node.process_mode = Node.PROCESS_MODE_DISABLED
	_player = _level.get_node("Player") as Player
	var skeletons := _player.get_node("Visual/Model").find_children("*", "Skeleton3D", true, false)
	_skeleton = skeletons[0] as Skeleton3D if not skeletons.is_empty() else null
	_final_feet.clear()
	if _skeleton:
		# Poza po modyfikatorach (stopy na terenie, kroki w miejscu) jest tylko w skeleton_updated.
		var feet := [_skeleton.find_bone(_player.bone_name(&"LeftFoot")), _skeleton.find_bone(_player.bone_name(&"RightFoot"))]
		var skel := _skeleton
		var model := _player.get_node("Visual/Model") as Node3D
		_ankle_rest = (model.global_transform.affine_inverse() * skel.global_transform * skel.get_bone_global_rest(feet[0])).origin.y
		# Model z palcami (kontrakt): mierzony punkt podeszwy, który dotyka ziemi (niższy z pięty i nasady palców),
		# bo kostka jedzie, gdy stopa przetacza się z pięty na palce. Bez palców (farmer v1): kostka.
		var toes := [skel.find_bone(_player.bone_name(&"LeftToes")), skel.find_bone(_player.bone_name(&"RightToes"))]
		_sole = toes[0] >= 0
		var heel := []
		for f in 2:
			var rest := skel.get_bone_global_rest(feet[f])
			heel.append(rest.affine_inverse() * Vector3(rest.origin.x, 0.0, rest.origin.z - 0.07))
		if _sole:
			_ankle_rest = 0.035
		skel.skeleton_updated.connect(func() -> void:
			var out := []
			for f in 2:
				var foot := skel.global_transform * skel.get_bone_global_pose(feet[f])
				if not _sole:
					out.append(foot.origin)
					continue
				var ball := skel.global_transform * skel.get_bone_global_pose(toes[f]).origin
				var back := foot * (heel[f] as Vector3)
				out.append(ball if ball.y < back.y else back)
				_contact[f] = 1 if ball.y < back.y else 2
			_final_feet = out)
	_side_cam = Camera3D.new()
	_side_cam.fov = 50.0
	_level.add_child(_side_cam)


## Farmer w punkcie `at`, stoi; kamera gry i model patrzą wzdłuż `dir`.
func _place(at: Vector3, dir: Vector3) -> void:
	_dir = dir
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	var yaw := atan2(-dir.x, -dir.z)
	(_player.get_node("CameraPivot") as Node3D).rotation.y = yaw
	(_player.get_node("Visual") as Node3D).rotation.y = yaw


## Kierunek bez przeszkód na `dist` m (promienie na wysokości kolan i piersi).
func _open_dir(p: Vector3, dist: float) -> Vector3:
	var space := get_viewport().world_3d.direct_space_state
	var best := Vector3.FORWARD
	var best_free := -1.0
	for k in 24:
		var d := Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 24.0)
		var free := dist
		for h in [0.4, 1.4]:
			var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, h, 0), p + Vector3(0, h, 0) + d * dist, 1)
			q.exclude = [_player.get_rid()]
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				free = minf(free, p.distance_to(hit["position"]))
		if free > best_free:
			best_free = free
			best = d
	return best


## Jedno ujęcie: sterowanie `drive(t)`, `duration` s czasu gry, klatka po każdym rysowaniu.
func _seg(seg_name: String, cam_mode: String, duration: float, drive: Callable) -> void:
	if not _only.is_empty() and not _only.has(seg_name):
		return
	_release_all()
	# Start z miejsca: farmer stoi w punkcie startu, kamera gry za nim w kierunku nagrania.
	_place(_start, _start_dir)
	await _frames(20)
	_cam_mode = cam_mode
	_update_cam(true)
	if cam_mode == "game":
		_player.camera.make_current()
	else:
		_side_cam.make_current()
	_feet.clear()
	_t = 0.0
	_drive = drive
	var frame := 0
	while _t < duration:
		await RenderingServer.frame_post_draw
		if not _shots:
			continue
		var img := get_viewport().get_texture().get_image()
		if img.get_width() > 1280:  # gra startuje na pełnym ekranie; mniejsze klatki zapisują się dużo szybciej
			img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_BILINEAR)
		img.save_png(_out.path_join("%s_%03d.png" % [seg_name, frame]))
		frame += 1
	_drive = Callable()
	_release_all()
	_report(seg_name)
	if _gif:
		_encode(seg_name)


func _physics_process(delta: float) -> void:
	for a in _taps:
		Input.action_release(a)
	_taps.clear()
	if _drive.is_valid():
		_t += delta
		_drive.call(_t)


func _process(_delta: float) -> void:
	if _drive.is_valid():
		_record_feet()
		_update_cam(false)


func _update_cam(snap: bool) -> void:
	if _player == null or _cam_mode == "game":
		return
	var p := _player.global_position
	var side := _dir.cross(Vector3.UP).normalized()
	var goal: Vector3
	var look := p + Vector3(0, 0.9, 0)
	match _cam_mode:
		"side":
			goal = p - side * 5.5 + Vector3(0, 1.1, 0)
		"front":
			goal = p + _dir * 4.5 + side * 1.2 + Vector3(0, 1.3, 0)
		"close":
			goal = p + (_player.get_node("Visual") as Node3D).global_basis.z * -2.6 + Vector3(0.6, 1.4, 0)
			look = p + Vector3(0, 1.1, 0)
		"high":  # z ukosa z góry: widać stopy przy obrocie w miejscu
			goal = p - side * 2.6 + _dir * 1.6 + Vector3(0, 2.4, 0)
			look = p + Vector3(0, 0.3, 0)
	goal.y = maxf(goal.y, 0.9)  # nad taflą bagna (woda na y = 0), gdy farmer brodzi w głębi
	_side_cam.global_position = goal if snap else _side_cam.global_position.lerp(goal, 0.35)
	_side_cam.look_at(look, Vector3.UP)


func _hold(action: StringName, on: bool) -> void:
	if on and not Input.is_action_pressed(action):
		Input.action_press(action)
	elif not on and Input.is_action_pressed(action):
		Input.action_release(action)


func _tap(action: StringName) -> void:
	Input.action_press(action)
	_taps.append(action)


## Prawda w pierwszej klatce fizyki, w której czas ujęcia przekroczył `at`.
func _once(t: float, at: float) -> bool:
	return t >= at and t - 1.0 / Engine.physics_ticks_per_second < at


func _release_all() -> void:
	for a in ACTIONS:
		Input.action_release(a)


## Pozycje kostek z ostatniej narysowanej klatki (poza końcowa, po modyfikatorach). Raz na klatkę, nie raz na takt
## fizyki: ciało przesuwa się co takt, a poza liczy się co klatkę, więc próbki z taktów fizyki przypisywałyby
## stojącej stopie ruch ciała (tak zawyżał pomiar z etapu 2).
func _record_feet() -> void:
	if _final_feet.size() < 2:
		return
	var space := _player.get_world_3d().direct_space_state
	var row: Array = [_player.is_on_floor(), _final_feet[0], _final_feet[1]]
	var heights := []
	for f: Vector3 in _final_feet:
		var q := PhysicsRayQueryParameters3D.create(f + Vector3(0, 0.6, 0), f - Vector3(0, 0.8, 0), 1, [_player.get_rid()])
		var hit := space.intersect_ray(q)
		heights.append(f.y - float(hit["position"].y) if not hit.is_empty() else 9.0)
		row.append(not hit.is_empty() and f.y - float(hit["position"].y) < _ankle_rest + STANCE_LIFT)
	row.append(_player.animation_state())
	row.append(_t)
	row.append(_contact.duplicate())
	row.append(heights)
	_feet.append(row)


## Ślizganie stóp: gdy stopa stoi na ziemi w dwóch kolejnych klatkach, powinna być w tym samym miejscu.
## Druga liczba: jaki jest udział klatek, w których stojąca stopa jedzie szybciej niż 1 m/s.
func _report(seg_name: String) -> void:
	var dt := 1.0 / 30.0  # --fixed-fps 30
	var total := 0.0
	var count := 0
	var fast := 0
	for k in range(1, _feet.size()):
		var a: Array = _feet[k - 1]
		var b: Array = _feet[k]
		if not (a[0] and b[0]):
			continue
		for f in 2:
			var pa: Vector3 = a[1 + f]
			var pb: Vector3 = b[1 + f]
			# Stoi: nisko w obu klatkach, ten sam punkt styku (przetoczenie pięta -> palce to nie ślizganie) i bez ruchu
			# w pionie (stopa tuż przed postawieniem albo po oderwaniu jest nisko, ale opada albo się podnosi).
			if a[3 + f] and b[3 + f] and a[7][f] == b[7][f] and absf(float(b[8][f]) - float(a[8][f])) < STILL_Y:
				var v := Vector2(pb.x - pa.x, pb.z - pa.z).length() / dt
				total += v
				fast += 1 if v > 1.0 else 0
				count += 1
				if _trace:
					print("  %.2f s | %-7s | %s | %s | %.3f m | %.2f m/s" % [b[6], b[5], "L" if f == 0 else "P",
						["kostka", "palce", "pięta"][b[7][f]], b[8][f], v])
	if count > 0:
		print("STOPY | %s | %s | średnio %.2f m/s | powyżej 1 m/s: %d%% | próbek %d z %d" % [seg_name, "podeszwa" if _sole else "kostka",
			total / count, 100 * fast / count, count, _feet.size() * 2])
	else:
		print("STOPY | %s | brak oparcia" % seg_name)


func _encode(seg_name: String) -> void:
	var gif := ProjectSettings.globalize_path(GIF % (seg_name + _tag))
	var args := ["-y", "-loglevel", "error", "-framerate", "30", "-i", _out.path_join(seg_name + "_%03d.png"),
		"-vf", "fps=15,scale=640:-1:flags=lanczos,split[s0][s1];[s0]palettegen=max_colors=192[p];[s1][p]paletteuse=dither=bayer:bayer_scale=4", gif]
	var output := []
	var code := OS.execute("ffmpeg", args, output, true)
	print("gif %s (%s)" % [gif, "ok" if code == 0 else "ffmpeg: %s" % str(output)])


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
