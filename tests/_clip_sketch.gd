extends Node
## Szkic klipów farmera (etap 4c planu postaci): własne klipy z Blendera (art/models/anims/farmer_clips.glb) na modelu
## farmera w cel-shadingu gry, obok dzisiejszych z UAL. Podłoga w kratkę co 0,5 m jedzie pod farmerem z prędkością
## ruchu, więc ślizganie stóp widać od razu. Klipy nie są jeszcze wpięte w grę.
## Ujęcia: run (bieg 5 m/s: dziś i nowy), walk (chód 1,5 m/s: dziś i nowy), dirs (bieg w ośmiu kierunkach, farmer cały
## czas patrzy w przód; strzałka = kierunek ruchu), shoot (to samo ze strzałami), startstop (ruszenie i zatrzymanie
## z prędkością z gry: dziś i nowe).
## Wynik: art/source/sketches/farmer_clips_<ujęcie>.gif, 30 kl./s. Uruchom (z oknem, czas gry stały):
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --fixed-fps 60 res://tests/_clip_sketch.tscn -- out=<katalog>
## Po "--": only=run,dirs (wybrane ujęcia).

const FARMER := "res://art/models/chars/farmer/farmer_b.glb"
const CLIPS := "res://art/models/anims/farmer_clips.glb"
const GIF := "res://art/source/sketches/farmer_clips_%s.gif"
const SIZE := Vector2i(960, 540)
const DIRS := {"Run": Vector2(0, 1), "Run_FL": Vector2(1, 1), "Run_L": Vector2(1, 0), "Run_BL": Vector2(1, -1),
	"Run_B": Vector2(0, -1), "Run_BR": Vector2(-1, -1), "Run_R": Vector2(-1, 0), "Run_FR": Vector2(-1, 1)}
const FLOOR := "shader_type spatial;
render_mode world_vertex_coords;
uniform vec2 offset;
varying vec3 w;
void vertex() { w = VERTEX; }
void fragment() {
	vec2 p = (w.xz + offset) / 0.5;
	vec2 c = mod(floor(p), 2.0);
	float k = mod(c.x + c.y, 2.0);
	ALBEDO = mix(vec3(0.36, 0.43, 0.40), vec3(0.42, 0.49, 0.45), k);
	ROUGHNESS = 1.0; SPECULAR = 0.0;
}"

var _out := ""
var _only: PackedStringArray = []
var _view: SubViewport
var _cam: Camera3D
var _floors: Array[ShaderMaterial] = []
var _own: AnimationLibrary
var _ual: AnimationLibrary


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.trim_prefix("out=")
		elif a.begins_with("only="):
			_only = a.trim_prefix("only=").split(",")
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(480, 270)
	_ual = PlayerAnimator.ual_library()
	var scene := (load(CLIPS) as PackedScene).instantiate()
	_own = (scene.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation_library(&"")
	scene.free()
	for n in _own.get_animation_list():
		if n == &"Walk" or DIRS.has(String(n)):
			_own.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_print_slides()
	for shot: Array in [["run", _shot_run], ["walk", _shot_walk], ["dirs", _shot_dirs.bind(false)], ["shoot", _shot_dirs.bind(true)], ["startstop", _shot_start_stop]]:
		if _only.is_empty() or _only.has(shot[0]):
			_stage()
			await (shot[1] as Callable).call(shot[0])
			_view.queue_free()
			await get_tree().process_frame
	get_tree().quit()


## Ślizganie samych klipów (bez IK gry): prędkość nasady palców opartej o ziemię względem ziemi i jaką część cyklu
## stoi choć jedna stopa.
func _print_slides() -> void:
	for row: Array in [["bieg dziś (UAL Jog_Fwd)", _ual, &"Jog_Fwd", 5.0 / PlayerAnimator.STRIDE_SPEED[&"Run"], Vector3(0, 0, 5.0)],
			["bieg nowy", _own, &"Run", 1.0, Vector3(0, 0, 5.0)],
			["w lewo dziś (UAL Jog_Fwd, bok)", _ual, &"Jog_Fwd", 5.0 / PlayerAnimator.STRIDE_SPEED[&"Run"], Vector3(5.0, 0, 0)],
			["w lewo nowy", _own, &"Run_L", 1.0, Vector3(5.0, 0, 0)],
			["w lewo w przód nowy", _own, &"Run_FL", 1.0, Vector3(1, 0, 1).normalized() * 5.0],
			["w lewo w tył nowy", _own, &"Run_BL", 1.0, Vector3(1, 0, -1).normalized() * 5.0],
			["tyłem nowy", _own, &"Run_B", 1.0, Vector3(0, 0, -5.0)],
			["chód dziś (UAL Walk)", _ual, &"Walk", 1.5 / PlayerAnimator.STRIDE_SPEED[&"Walk"], Vector3(0, 0, 1.5)],
			["chód nowy", _own, &"Walk", 1.0, Vector3(0, 0, 1.5)]]:
		var model := (load(FARMER) as PackedScene).instantiate() as Node3D
		add_child(model)
		var player := AnimationPlayer.new()
		model.add_child(player)
		player.add_animation_library(&"", row[1])
		player.play(row[2])
		var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var toes := [skel.find_bone("LeftToes"), skel.find_bone("RightToes")]
		var rest := skel.get_bone_global_rest(toes[0]).origin.y
		var length := (row[1] as AnimationLibrary).get_animation(row[2]).length
		var n := 240
		var dt: float = length / n / float(row[3])
		var prev := []
		var total := 0.0
		var count := 0
		var support := 0
		for k in n + 1:
			player.seek(minf(k * length / n, length - 0.0001), true)
			var pos := [skel.get_bone_global_pose(toes[0]).origin, skel.get_bone_global_pose(toes[1]).origin]
			var any := false
			if k > 0:
				for f in 2:
					if pos[f].y < rest + 0.02 and prev[f].y < rest + 0.02:
						any = true
						var v: Vector3 = (pos[f] - prev[f]) / dt + row[4]
						total += Vector2(v.x, v.z).length()
						count += 1
			support += 1 if any else 0
			prev = pos
		print("ŚLIZGANIE %-32s %.2f m/s, stopa na ziemi przez %d%% cyklu" % [row[0], total / maxf(count, 1), 100 * support / n])
		model.free()


# --- ujęcia ---

func _shot_run(shot: String) -> void:
	var a := _farmer(Vector3(0, 0, -1.1), {&"Go": &"ual/Jog_Fwd"})
	var b := _farmer(Vector3(0, 0, 1.1), {&"Go": &"own/Run"})
	a.set_state(&"Go", 5.0 / PlayerAnimator.STRIDE_SPEED[&"Run"])
	b.set_state(&"Go", 1.0)
	_label("dziś (UAL, 5 m/s)", Vector2(0.29, 0.04))
	_label("nowy (5 m/s)", Vector2(0.71, 0.04))
	(a.model as Node3D).get_parent().position = Vector3(-1.35, 0, 0)
	(b.model as Node3D).get_parent().position = Vector3(1.35, 0, 0)
	for v: CharacterVisual in [a, b]:  # profil: bieg w prawą stronę kadru
		((v.model as Node3D).get_parent() as Node3D).rotation.y = PI * 0.5
	_camera(Vector3(0, 1.75, 6.0), Vector3(0, 0.88, 0), -2.45)
	await _record(shot, 2.667, func(_t: float) -> Vector3: return Vector3(5.0, 0, 0), 0.8)


func _shot_walk(shot: String) -> void:
	var a := _farmer(Vector3.ZERO, {&"Go": &"ual/Walk"})
	var b := _farmer(Vector3.ZERO, {&"Go": &"own/Walk"})
	var ratio: float = 1.5 / PlayerAnimator.STRIDE_SPEED[&"Walk"]
	a.set_state(&"Go", ratio)
	b.set_state(&"Go", 1.0)
	_label("dziś (UAL, 1,5 m/s)", Vector2(0.29, 0.04))
	_label("nowy (1,5 m/s)", Vector2(0.71, 0.04))
	(a.model.get_parent() as Node3D).position = Vector3(-1.35, 0, 0)
	(b.model.get_parent() as Node3D).position = Vector3(1.35, 0, 0)
	for v: CharacterVisual in [a, b]:
		(v.model.get_parent() as Node3D).rotation.y = PI * 0.5
	_camera(Vector3(0, 1.75, 6.0), Vector3(0, 0.88, 0), -2.45)
	await _record(shot, 2.7, func(_t: float) -> Vector3: return Vector3(1.5, 0, 0), 0.8)


## Kierunek ruchu obraca się co 45° (przejście 0,3 s), farmer cały czas patrzy w przód (w kamerę z ukosa).
func _shot_dirs(shot: String, shooting: bool) -> void:
	var visual := _farmer(Vector3.ZERO, {&"Go": &"own/Run"}, {"layers": {}})
	var space := AnimationNodeBlendSpace2D.new()
	space.sync = true
	for n: String in DIRS:
		var node := AnimationNodeAnimation.new()
		node.animation = StringName("own/" + n)
		space.add_blend_point(node, (DIRS[n] as Vector2).normalized(), -1, StringName(n))
	space.min_space = Vector2(-1.1, -1.1)
	space.max_space = Vector2(1.1, 1.1)
	var blend := visual.tree.tree_root as AnimationNodeBlendTree
	blend.disconnect_node(&"loco", 0)
	blend.add_node(&"Dirs", space)
	blend.connect_node(&"loco", 0, &"Dirs")
	var arrow := _arrow()
	_camera(Vector3(1.5, 2.1, 4.6), Vector3(0, 0.8, 0), 36.0)
	var last_shot: Array[float] = [-1.0]
	await _record(shot, 8.0, func(t: float) -> Vector3:
		var k := t
		var step := floorf(k)
		var angle := deg_to_rad(45.0 * (step + smoothstep(0.7, 1.0, k - step)))
		var d := Vector2(sin(angle), cos(angle))  # x = w lewo, y = w przód
		visual.tree.set("parameters/Dirs/blend_position", d)
		arrow.rotation.y = angle
		visual.set_hold(&"shoot", shooting)
		visual.set_aim(shooting)
		if shooting and t - last_shot[0] > 0.4:
			last_shot[0] = t
			visual.fire(&"shoot")
		return Vector3(d.x, 0, d.y) * 5.0, 0.6)


## Ruszenie i zatrzymanie z prędkością z gry (5 m/s, przyspieszenie 12 /s); kamera jedzie za farmerem.
func _shot_start_stop(shot: String) -> void:
	var a := _farmer(Vector3(-1.35, 0, 0), {&"Idle": &"ual/Idle", &"Go": &"ual/Jog_Fwd"}, {"xfade_to": {&"Idle": 0.25}, "xfade": 0.2})
	var b := _farmer(Vector3(1.35, 0, 0), {&"Idle": &"ual/Idle", &"Start": &"own/Run_Start", &"Go": &"own/Run", &"Stop": &"own/Run_Stop_L"},
		{"sync": {&"Start": 0.0, &"Go": 0.3}, "xfade_to": {&"Start": 0.06, &"Go": 0.1, &"Stop": 0.07, &"Idle": 0.2}})
	for v: CharacterVisual in [a, b]:
		(v.model.get_parent() as Node3D).rotation.y = PI * 0.5
	_label("dziś", Vector2(0.29, 0.04))
	_label("nowe klipy", Vector2(0.71, 0.04))
	_camera(Vector3(0, 1.75, 6.0), Vector3(0, 0.88, 0), -2.45)
	var go: Array[float] = [0.6, 3.0]
	var halt: Array[float] = [1.9, 4.45]
	var speed: Array[float] = [0.0]
	await _record(shot, 5.4, func(t: float) -> Vector3:
		var moving: bool = (t >= go[0] and t < halt[0]) or (t >= go[1] and t < halt[1])
		var since_go: float = t - (go[1] if t >= go[1] else go[0])
		var since_halt: float = t - (halt[1] if t >= halt[1] else halt[0])
		speed[0] = lerpf(speed[0], 5.0 if moving else 0.0, clampf(12.0 / 60.0, 0.0, 1.0))
		var v: float = speed[0]
		a.set_state(&"Go" if v > 0.5 else &"Idle", clampf(v / 5.27, 0.6, 1.4) if v > 0.5 else 1.0)
		if moving:
			b.set_state(&"Start" if since_go < 0.4 else &"Go")
		elif t >= halt[0]:
			b.set_state(&"Stop" if since_halt < 0.62 else &"Idle")
		return Vector3(v, 0, 0), 0.5)


# --- scena ---

func _stage() -> void:
	_view = SubViewport.new()
	_view.size = SIZE
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.66, 0.74, 0.8)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.76, 0.85)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = env
	_view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 0.75
	sun.shadow_enabled = true
	_view.add_child(sun)
	var plane := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(40, 40)
	plane.mesh = mesh
	var shader := Shader.new()
	shader.code = FLOOR
	var mat := ShaderMaterial.new()
	mat.shader = shader
	plane.material_override = mat
	_view.add_child(plane)
	_floors = [mat]
	_cam = Camera3D.new()
	_view.add_child(_cam)
	_cam.make_current()


## `fov` > 0: perspektywa (stopnie); < 0: rzut prostopadły o takiej wysokości kadru (m), oba modele widać pod tym samym kątem.
func _camera(at: Vector3, look: Vector3, fov: float) -> void:
	if fov < 0.0:
		_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		_cam.size = -fov
	else:
		_cam.fov = fov
	_cam.look_at_from_position(at, look)


## Farmer ze sprężynami, bez stóp na terenie i warstw (sam klip); `states`: stan -> klip.
func _farmer(at: Vector3, states: Dictionary, config: Dictionary = {}) -> CharacterVisual:
	var holder := Node3D.new()
	_view.add_child(holder)
	holder.position = at
	var model := (load(FARMER) as PackedScene).instantiate() as Node3D
	holder.add_child(model)
	var visual := CharacterVisual.new()
	var names: Array[StringName] = []
	for n: StringName in states:
		names.append(n)
	visual.states = names
	visual.clips = states
	var loops: Array[StringName] = []
	for n in names:
		if not String(n) in ["Start", "Stop"]:
			loops.append(n)
	visual.looped = loops
	visual.libraries = {&"ual": _ual, &"own": _own}
	visual.springs = PlayerAnimator.SPRINGS
	visual.actions = {&"shoot": {"clip": &"ual/Pistol_Shoot", "bones": CharacterVisual.UPPER_BODY, "fadein": 0.05, "fadeout": 0.2, "hold": &"ual/Pistol_Idle"}}
	for key: String in config:
		visual.set(key, config[key])
	holder.add_child(visual)
	visual.setup(model)
	return visual


## Strzałka na podłodze: kierunek ruchu (0 = +Z, przód farmera).
func _arrow() -> Node3D:
	var pivot := Node3D.new()
	_view.add_child(pivot)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.95, 0.55, 0.15)
	var shaft := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.07, 0.01, 0.4)
	shaft.mesh = box
	shaft.position = Vector3(0, 0.01, 0.95)
	var tip := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(0.26, 0.24, 0.01)
	tip.mesh = prism
	tip.rotation.x = PI * 0.5
	tip.position = Vector3(0, 0.01, 1.25)
	for m: MeshInstance3D in [shaft, tip]:
		m.material_override = mat
		pivot.add_child(m)
	return pivot


func _label(text: String, at: Vector2) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", Color(0.1, 0.12, 0.15))
	label.size = Vector2(360, 34)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(SIZE.x * at.x - 180, SIZE.y * at.y)
	_view.add_child(label)


## Nagranie: `drive(t)` zwraca prędkość ruchu (świat); podłoga jedzie w przeciwną stronę. `warm`: rozbieg bez zapisu.
func _record(shot: String, duration: float, drive: Callable, warm: float) -> void:
	var t := -warm
	var offset := Vector3.ZERO
	var frame := 0
	var tick := 0
	while t < duration:
		var v: Vector3 = drive.call(maxf(t, 0.0))
		offset += v / 60.0
		for mat in _floors:
			mat.set_shader_parameter(&"offset", Vector2(offset.x, offset.z))
		await RenderingServer.frame_post_draw
		if t >= 0.0 and tick % 2 == 0:
			_view.get_texture().get_image().save_png(_out.path_join("%s_%03d.png" % [shot, frame]))
			frame += 1
		tick += 1
		t += 1.0 / 60.0
	var gif := ProjectSettings.globalize_path(GIF % shot)
	# Długie ujęcia z jednym farmerem: sam środek kadru i 20 kl./s, inaczej GIF ma kilkanaście MB.
	var long := duration > 6.0
	var size := "crop=640:540:160:0,fps=20,scale=460:-1" if long else "scale=720:-1"
	var args := ["-y", "-loglevel", "error", "-framerate", "30", "-i", _out.path_join(shot + "_%03d.png"), "-vf",
		size + ":flags=lanczos,split[s0][s1];[s0]palettegen=max_colors=%d[p];[s1][p]paletteuse=dither=bayer:bayer_scale=5" % (96 if long else 160), gif]
	var output := []
	print("gif %s: %d klatek (%s)" % [gif, frame, "ok" if OS.execute("ffmpeg", args, output, true) == 0 else str(output)])
