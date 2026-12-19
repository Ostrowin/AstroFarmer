extends Node
## Postać z kontraktu (docs/Postacie_kontrakt.md) w grze, na prawdziwym terenie Bagien Mgieł: manekin (etap 3b)
## albo farmer v2 (etap 4b). Animacje Quaternius UAL przez CharacterVisual, stopy na terenie, patrzenie, kości sprężyste.
## Ujęcia (kamera z boku idzie za postacią):
##   slope_ik / slope_noik: chód pod górę na zbocze Kościanego Kurhanu ze stopami na terenie i bez (porównanie),
##   look: stoi na zboczu, głowa wodzi za celem (lewo, prawo, góra),
##   springs: trucht i nagłe zatrzymanie (plecak, kapelusz, rurka na sprężystych kościach),
##   orbit: stoi, kamera krąży wokół z bliska (model w świetle i cel-shadingu gry).
## Prędkość chodu i truchtu z animacji mierzona na starcie (średnia prędkość nasady palców opartej o ziemię;
## kostka przetacza się nad stopą i zawyża wynik), a manekin idzie właśnie z tą prędkością. W konsoli: ślizganie stóp na ujęcie (jak w nagraniu farmera).
## Wynik: art/source/sketches/<model>_<ujęcie>.gif (15 kl./s), <model>_slope_compare.png (klatka z i bez IK).
## Uruchom (z oknem, czas gry stały):
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 960x540 --fixed-fps 30 res://tests/_char_walk.tscn -- out=<katalog>
## Po "--": model=farmer_b (domyślnie mannequin), only=slope_ik,look (wybrane ujęcia), gif=0 (same klatki).

const MARSH := "res://scenes/levels/expedition_marsh.tscn"
const UAL := "res://art/third_party/quaternius_ual1/UAL1_Standard.glb"
const GIF := "res://art/source/sketches/%s_%s.gif"
const COMPARE := "res://art/source/sketches/%s_slope_compare.png"
## Modele: plik i łańcuchy sprężyste (łańcuch z jednej kości: root = end, koniec przedłużony; farmer B: z PlayerAnimator).
const MODELS := {
	"mannequin": {"path": "res://art/models/chars/farmer/mannequin_a.glb", "springs": [
		{"root": &"Spring_Backpack_01", "end": &"Spring_Backpack_02", "stiffness": 3.0, "drag": 0.5, "gravity": 0.3},
		{"root": &"Spring_Hat_01", "end": &"Spring_Hat_02", "stiffness": 2.2, "drag": 0.35},
		{"root": &"Spring_Hose_01", "end": &"Spring_Hose_04", "stiffness": 0.7, "drag": 0.3, "gravity": 1.5, "radius": 0.02},
	]},
	"farmer_b": {"path": "res://art/models/chars/farmer/farmer_b.glb", "springs": PlayerAnimator.SPRINGS},
}
const GRAVITY := 9.8

var _out := ""
var _model := "mannequin"
var _only: PackedStringArray = []
var _gif := true
var _level: Node3D
var _body: CharacterBody3D
var _holder: Node3D
var _visual: CharacterVisual
var _cam: Camera3D
var _ual: AnimationLibrary
var _clip_speed := {}
var _dir := Vector3.FORWARD
var _speed := 0.0
var _drive := Callable()
var _t := 0.0
var _feet: Array[Array] = []
var _final := {}
var _orbit := false


func _ready() -> void:
	process_physics_priority = -100
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.trim_prefix("out=")
		elif a.begins_with("only="):
			_only = a.trim_prefix("only=").split(",")
		elif a == "gif=0":
			_gif = false
		elif a.begins_with("model="):
			_model = a.trim_prefix("model=")
	if _out == "":
		_out = OS.get_user_data_dir().path_join("char_walk_" + _model)
	DirAccess.make_dir_recursive_absolute(_out)
	GameState.save_path = "user://test_char_walk.json"
	var ual_scene := (load(UAL) as PackedScene).instantiate()
	_ual = (ual_scene.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation_library(&"")
	ual_scene.free()
	for clip in [&"Walk", &"Jog_Fwd"]:
		_clip_speed[clip] = _stride_speed(clip)
		print("PRĘDKOŚĆ %s z animacji: %.2f m/s" % [clip, _clip_speed[clip]])

	await _load()
	var terrain := _level.get_node("Level/Terrain") as MarshTerrain
	var b := Vector2(terrain.barrow.x, terrain.barrow.y)
	var pad := terrain.pad_center
	var from := b + (pad - b).normalized() * 24.0
	var up_dir := Vector3(b.x - from.x, 0, b.y - from.y).normalized()
	var start := Vector3(from.x, 0, from.y)

	await _seg("slope_ik", start, up_dir, 6.0, true, _d_walk)
	await _seg("slope_noik", start, up_dir, 6.0, false, _d_walk)
	var mid := start + up_dir * 6.0
	await _seg("look", mid, up_dir.rotated(Vector3.UP, PI * 0.5), 5.0, true, _d_look)
	var flat := Vector3(pad.x, 0, pad.y) + (Vector3(pad.x, 0, pad.y) - start).normalized() * 6.0
	await _seg("springs", flat, (Vector3(pad.x, 0, pad.y) - start).normalized().rotated(Vector3.UP, 0.6), 4.0, true, _d_jog_stop)
	await _seg("orbit", flat, (Vector3(pad.x, 0, pad.y) - start).normalized(), 6.0, true, _d_orbit)
	if _gif and (_only.is_empty() or (_only.has("slope_ik") and _only.has("slope_noik"))):
		_compare()
	get_tree().quit()


# --- sterowanie (t = czas ujęcia w s) ---

func _d_walk(t: float) -> void:
	_go(&"Walk", t > 0.4)


func _d_look(t: float) -> void:
	_go(&"Idle", false)
	var head := _body.global_position + Vector3(0, 1.5, 0)
	var forward := _holder.global_basis.z
	var side := forward.cross(Vector3.UP)
	if t < 0.5:
		_visual.set_look_target(null)
	elif t < 4.4:
		var a := (t - 0.5) * 1.6
		_visual.set_look_target(head + forward * 2.5 + side * sin(a) * 2.2 + Vector3(0, 0.9 * maxf(0.0, sin(a * 0.5 + 2.0)), 0))
	else:
		_visual.set_look_target(null)


func _d_orbit(t: float) -> void:
	_go(&"Idle", false)
	# Patrzy w kamerę, gdy jest przed nim (za plecami głowa nie odwraca się do tyłu).
	var to_cam := (_cam.global_position - _body.global_position).normalized()
	var in_front := to_cam.dot(_holder.global_basis.z) > 0.2
	_visual.set_look_target(_body.global_position + Vector3(0, 1.5, 0) + to_cam * 2.0 if in_front and t > 0.8 else null)


func _d_jog_stop(t: float) -> void:
	_go(&"Jog_Fwd", t > 0.3 and t < 1.6)


## Klip `clip` z prędkością zmierzoną w animacji (bez ślizgania) albo Idle w miejscu.
func _go(clip: StringName, moving: bool) -> void:
	_speed = float(_clip_speed[clip]) if moving else 0.0
	_visual.set_state(clip if moving else &"Idle")


func _physics_process(delta: float) -> void:
	if _body == null or not _drive.is_valid():
		return
	_t += delta
	_drive.call(_t)
	var v := _dir * _speed
	v.y = _body.velocity.y - GRAVITY * delta
	if _body.is_on_floor():
		v.y = minf(v.y, 0.0)
	_body.velocity = v
	_body.move_and_slide()
	_visual.set_grounded(_body.is_on_floor())


func _process(_delta: float) -> void:
	if _body and _drive.is_valid():
		_record_feet()  # raz na klatkę (poza jest liczona co klatkę, takty fizyki są częstsze)
		_update_cam(false)


# --- ujęcie ---

func _seg(seg_name: String, at: Vector3, dir: Vector3, duration: float, ik: bool, drive: Callable) -> void:
	if not _only.is_empty() and not _only.has(seg_name):
		return
	_spawn(at, dir)
	_visual.set_foot_ik(ik)
	_drive = Callable()
	for i in 40:  # ląduje i uspokaja sprężyny
		_body.velocity.y -= GRAVITY / 30.0
		_body.move_and_slide()
		await get_tree().physics_frame
	_orbit = drive == Callable(self, "_d_orbit")
	_update_cam(true)
	_cam.make_current()
	_feet.clear()
	_t = 0.0
	_drive = drive
	var frame := 0
	while _t < duration:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if img.get_width() > 1280:
			img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_BILINEAR)
		img.save_png(_out.path_join("%s_%03d.png" % [seg_name, frame]))
		frame += 1
	_drive = Callable()
	_orbit = false
	_report(seg_name)
	if _gif:
		_encode(seg_name)


func _spawn(at: Vector3, dir: Vector3) -> void:
	if _body:
		_body.queue_free()
	_dir = dir
	_body = CharacterBody3D.new()
	_body.name = "MannequinBody"
	_body.floor_snap_length = 0.4
	_body.floor_max_angle = deg_to_rad(50.0)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.75
	shape.shape = capsule
	shape.position.y = 0.875
	_body.add_child(shape)
	_level.add_child(_body)
	_body.global_position = _ground(at) + Vector3(0, 0.05, 0)
	_holder = Node3D.new()
	_holder.name = "Visual"
	_body.add_child(_holder)
	_holder.rotation.y = atan2(dir.x, dir.z)  # model patrzy w +Z
	var model := (load(MODELS[_model]["path"]) as PackedScene).instantiate() as Node3D
	_holder.add_child(model)
	_visual = CharacterVisual.new()
	_visual.states = [&"Idle", &"Walk", &"Jog_Fwd"]
	_visual.looped = [&"Idle", &"Walk", &"Jog_Fwd"]
	_visual.libraries = {&"": _ual}
	_visual.foot_ik = {}
	_visual.look = {"bones": [[&"Neck", 0.4], [&"Head", 1.0]], "yaw": 70.0, "pitch": 35.0, "duration": 0.35}
	_visual.springs = MODELS[_model]["springs"]
	_body.add_child(_visual)
	_visual.setup(model)
	if _visual.spring_sim:
		var joints := []
		for i in _visual.spring_sim.setting_count:
			joints.append("%s:%d" % [_visual.spring_sim.get_root_bone_name(i), _visual.spring_sim.get_joint_count(i)])
		print("SPRĘŻYNY ", joints)
	var skel := _visual.skeleton()
	_final.clear()
	skel.skeleton_updated.connect(func() -> void:
		for side in [&"LeftFoot", &"RightFoot"]:
			var i := _visual.bone(side)
			_final[side] = skel.global_transform * skel.get_bone_global_pose(i))


func _ground(p: Vector3) -> Vector3:
	var space := _level.get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 60, 0), p + Vector3(0, -60, 0)))
	return hit["position"] if not hit.is_empty() else p


func _update_cam(snap: bool) -> void:
	var p := _body.global_position
	if _orbit:
		var a := _t * 0.9
		var forward := _holder.global_basis.z
		var around := forward.rotated(Vector3.UP, a)
		_cam.global_position = p + around * 2.4 + Vector3(0, 1.35, 0)
		_cam.look_at(p + Vector3(0, 1.0, 0), Vector3.UP)
		return
	var side := _dir.cross(Vector3.UP).normalized()
	var goal := p - side * 4.6 + Vector3(0, 1.9, 0)  # z góry: trawa nie zasłania stóp
	var look := p + Vector3(0, 0.55, 0)
	_cam.global_position = goal if snap else _cam.global_position.lerp(goal, 0.3)
	_cam.look_at(look, Vector3.UP)


## Prędkość, przy której klip gra bez ślizgania (ClipMeasure).
func _stride_speed(clip: StringName) -> float:
	var speed: float = ClipMeasure.measure(self, MODELS[_model]["path"], _ual, clip)["speed"]
	return speed if speed > 0.0 else 1.4


func _record_feet() -> void:
	if _final.size() < 2:
		return
	var row := []
	for side in [&"LeftFoot", &"RightFoot"]:
		row.append((_final[side] as Transform3D).origin)
	_feet.append(row)


## Ślizganie: średnia pozioma prędkość stopy, gdy stoi (kostka blisko najniższej w ujęciu).
func _report(seg_name: String) -> void:
	var total := 0.0
	var count := 0
	for f in 2:
		var low := INF
		for row in _feet:
			low = minf(low, (row[f] as Vector3).y)
		for i in range(1, _feet.size()):
			var a: Vector3 = _feet[i - 1][f]
			var c: Vector3 = _feet[i][f]
			if c.y < low + 0.05 and a.y < low + 0.05:
				total += Vector2(c.x - a.x, c.z - a.z).length() * 30.0
				count += 1
	print("STOPY | %s | ślizganie średnio %.2f m/s | klatek z oparciem %d" % [seg_name, total / maxf(count, 1), count])


func _encode(seg_name: String) -> void:
	var gif := ProjectSettings.globalize_path(GIF % [_model, seg_name])
	var args := ["-y", "-loglevel", "error", "-framerate", "30", "-i", _out.path_join(seg_name + "_%03d.png"),
		"-vf", "fps=15,scale=640:-1:flags=lanczos,split[s0][s1];[s0]palettegen=max_colors=192[p];[s1][p]paletteuse=dither=bayer:bayer_scale=4", gif]
	var output := []
	var code := OS.execute("ffmpeg", args, output, true)
	print("gif %s (%s)" % [gif, "ok" if code == 0 else "ffmpeg: %s" % str(output)])


## Ta sama klatka w połowie zbocza: ze stopami na terenie (lewo) i bez (prawo).
func _compare() -> void:
	var frame := "%03d" % 120
	var args := ["-y", "-loglevel", "error", "-i", _out.path_join("slope_ik_%s.png" % frame), "-i", _out.path_join("slope_noik_%s.png" % frame),
		"-filter_complex", "[0][1]hstack", ProjectSettings.globalize_path(COMPARE % _model)]
	var output := []
	print("porównanie %s (%s)" % [COMPARE % _model, "ok" if OS.execute("ffmpeg", args, output, true) == 0 else str(output)])


func _load() -> void:
	GameState.new_game(4242)
	GameState.time_of_day = 0.42
	GameState.start_run({}, {"biome": &"marsh"})
	_level = (load(MARSH) as PackedScene).instantiate()
	_level.set("return_scene", "")
	(_level.get_node("Level/Terrain") as MarshTerrain).terrain_seed = 4242
	add_child(_level)
	for i in 5:
		await get_tree().process_frame
	(_level.get("day_night") as DayNight).drive_clock = false
	(_level.get("day_night") as DayNight).apply(0.42)
	if _level.get("director"):
		(_level.get("director") as Object).set("enabled", false)
	(_level.get_node("HUD") as CanvasLayer).visible = false
	for group: String in ["forest_creature", "creature", "critter", "shoebill", "leech"]:
		for node in get_tree().get_nodes_in_group(group):
			if node is Node3D:
				(node as Node3D).global_position += Vector3(0, -800, 0)
			node.process_mode = Node.PROCESS_MODE_DISABLED
	var player := _level.get_node("Player") as Player
	player.global_position += Vector3(0, -800, 0)
	player.visible = false
	player.process_mode = Node.PROCESS_MODE_DISABLED
	_cam = Camera3D.new()
	_cam.fov = 50.0
	_level.add_child(_cam)
