extends "res://tests/_farm_look_stage.gd"
## SZKIC (krok 2 i 3 farmy): miętowa ziemia z dużymi łatami, jasna ścieżka i trawa w zwartych grupach przy krawędziach.
## Podmienia ziemię i trawę tylko w pamięci, na prawdziwej farmie w nowym świetle. Gra bez zmian.
## Uruchom (krótko, z limitem czasu):
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1920x1080 --fixed-fps 60 res://tests/_farm_sketch_ground.tscn -- look=new out=FOLDER
## Po "--": only=ref,play,home,top (kadry), measure (czas karty zamiast zrzutów),
## walk (chodzenie po szkicu, bez --fixed-fps; F2 gęstość trawy; osobny zapis, nie zapis gracza).

const MAP_SIZE := 72.0          # metry: mapa ścieżek wokół domu
const MAP_CENTER := Vector2(0, -2)
const FAR_SIZE := 440.0         # metry: mapa łat całej doliny
const GRASS_RADIUS := 46.0
## Łaty koloru ustawione ręcznie wokół domu (środek, promień, kolor); dalej decyduje szum.
const SPOTS := [
	[Vector2(-3.4, 5.6), 4.2, 1], [Vector2(5.2, 10.0), 5.6, 2], [Vector2(-12.5, -5.0), 5.0, 2],
	[Vector2(-2.6, -8.0), 4.0, 1], [Vector2(-3.0, 15.5), 4.5, 2], [Vector2(12.0, 0.0), 4.5, 1], [Vector2(-10.0, 7.0), 3.6, 0],
]
## Ścieżki: punkty i połowa szerokości.
const PATHS := [
	[[Vector2(5.0, 30.0), Vector2(2.4, 21.0), Vector2(1.2, 14.0), Vector2(0.5, 9.0), Vector2(-0.9, 4.0), Vector2(-1.3, -2.0), Vector2(-0.5, -7.0), Vector2(0.0, -12.0)], 1.2],
	[[Vector2(0.4, 8.6), Vector2(-0.9, 9.0), Vector2(-2.2, 9.3)], 0.9],
	[[Vector2(-1.1, 1.0), Vector2(-3.6, 2.6), Vector2(-6.4, 2.7), Vector2(-8.0, 1.0)], 0.95],
	[[Vector2(-6.4, 2.7), Vector2(-9.0, 3.4), Vector2(-11.2, 2.6)], 0.8],
]
## Miejsce na uprawy i lądowisko: bez trawy.
const FIELD := Rect2(0.2, -13.0, 7.4, 16.6)
const PAD := Vector2(-4, 9.5)
const PAD_R := 2.7
## Gęstość: nazwa -> [jaka część grup zostaje, kęp na metr kwadratowy, wielkość kępy]
const DENSITY := {"A": [0.45, 3.5, 0.95], "B": [0.8, 5.0, 1.0], "C": [1.0, 8.0, 1.05]}
const TIP := [Color("40cc98"), Color("9a68e6"), Color("f87c5e")]
const ROOT := [Color("178a80"), Color("5038a8"), Color("b04468")]

const GROUND := """
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"
uniform sampler2D path_map : repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D patch_map : repeat_disable, filter_linear_mipmap;
uniform vec4 path_rect;
uniform float patch_size;
uniform vec3 c_mint : source_color = vec3(0.31, 0.75, 0.57);
uniform vec3 c_light : source_color = vec3(0.42, 0.84, 0.66);
uniform vec3 c_path_light : source_color = vec3(0.77, 0.66, 0.71);
uniform vec3 c_deep : source_color = vec3(0.2, 0.62, 0.5);
uniform vec3 c_violet : source_color = vec3(0.56, 0.5, 0.78);
uniform vec3 c_path : source_color = vec3(0.74, 0.6, 0.67);
uniform vec3 c_path_edge : source_color = vec3(0.58, 0.45, 0.58);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 m = texture(patch_map, wp.xz / patch_size + 0.5).rgb;
	// Farba: duże plamy w trzech odcieniach z wyraźnym brzegiem, mniejsze pociągnięcia na ich krawędziach.
	vec3 a = texture(look_paint_tex, wp.xz / 15.0).rgb;
	vec3 b = texture(look_paint_tex, wp.zx / 4.3 + 0.37).rgb;
	float k = a.r * 0.6 + b.r * 0.28 + b.b * 0.12 + (m.g - 0.5) * 0.35;
	vec3 col = mix(c_mint, c_deep, 1.0 - smoothstep(0.42, 0.455, k));
	col = mix(col, c_light, smoothstep(0.55, 0.585, k));
	col = mix(col, c_violet, m.r * 0.22);
	vec2 uv = (wp.xz - path_rect.xy) / path_rect.zw;
	float path = 0.0;
	if (max(abs(uv.x - 0.5), abs(uv.y - 0.5)) < 0.5) {
		// Brzeg ścieżki ostry i postrzępiony jak pociągnięcie suchym pędzlem.
		float d = texture(path_map, uv).r + (a.r - 0.5) * 0.09 + (b.r - 0.5) * 0.11 + (texture(look_paint_tex, wp.xz / 1.7).b - 0.5) * 0.05;
		path = smoothstep(0.494, 0.503, d);
		vec3 pc = mix(c_path, c_path_edge, 1.0 - smoothstep(0.40, 0.44, k - (d - 0.55) * 0.25));
		pc = mix(pc, c_path_light, smoothstep(0.54, 0.57, k));
		pc = mix(c_path_edge, pc, smoothstep(0.512, 0.525, d));
		col = mix(col, pc, path);
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	LOOK_FRAGMENT_LITE(9.0, 0.3, 1.0, 0.0)
}
void light() { LOOK_LIGHT(0.0) }
"""

const GRASS := """
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"
varying float h;
varying vec3 tip;
varying vec3 root;
void vertex() {
	h = UV.y;
	tip = COLOR.rgb;
	root = INSTANCE_CUSTOM.rgb;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 off = vec3(sin(TIME * 1.3 + world.x * 0.5 + world.z * 0.4), 0.0, cos(TIME * 1.1 + world.z * 0.5)) * 0.05 * h * h * wind_strength;
	off += (player_push(MODEL_MATRIX[3].xyz, 0.9) * 0.4 - vec3(0.0, 0.2, 0.0) * length(player_push(MODEL_MATRIX[3].xyz, 0.9))) * h;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * off;
}
void fragment() {
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	NORMAL = normalize(mix(NORMAL, up, 0.65));
	ALBEDO = mix(root, tip, smoothstep(0.0, 0.85, h));
	AO = mix(0.55, 1.0, h);
	LOOK_FRAGMENT(3.0, 0.45, 1.0, 0.3)
}
void light() { LOOK_LIGHT(0.6) }
"""

var _big := FastNoiseLite.new()
var _tone := FastNoiseLite.new()
var _groups := FastNoiseLite.new()
var _segments: Array = []
var _out := ""
var _grass := {}
var _walking := false
var _density := "B"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await prepare()
	_out = args.get("out", ProjectSettings.globalize_path("user://farm_sketch"))
	DirAccess.make_dir_recursive_absolute(_out)
	await open_farm(true)
	# Gra ma już tę ziemię i trawę (FarmLook); szkic porównuje własne gęstości, więc wyłącza wersję z gry.
	level.get_node("FarmLook").free()
	for mi: MeshInstance3D in level.find_children("*", "MeshInstance3D", true, false):
		if mi.material_override is ShaderMaterial and (mi.material_override as ShaderMaterial).shader == FarmLook.GROUND:
			mi.material_override = load("res://art/materials/ground_valley.tres")
	var tractor := level.get("tractor") as Node3D
	tractor.process_mode = Node.PROCESS_MODE_DISABLED
	tractor.visible = false
	tractor.global_position = Vector3(0, -60, 0)
	(level.get_node("Valley/Bioluminescence") as Node3D).visible = false
	# Rzeczy postawione próbnie na przyszłej ścieżce odsuwamy na bok.
	farm.logs()[0].global_position = Vector3(-4.6, 0, 5.2)
	farm.paddies()[0].global_position = Vector3(-6.6, 0, 6.6)
	for i in 2:
		farm.docks()[i].global_position = Vector3(-4.2, 0, -5.2 - i * 2.2)
		farm.docks()[i].drone.global_position = farm.docks()[i].landing_point()
	await frames(3)
	_setup_noise()
	var t0 := Time.get_ticks_msec()
	_paint_ground()
	var rng := RandomNumberGenerator.new()
	for key: String in DENSITY:
		rng.seed = SEED
		_grass[key] = _plant_grass(key, rng)
	print("budowa szkicu: %d ms" % (Time.get_ticks_msec() - t0))
	if args.has("walk"):
		_start_walk()
		return
	if args.has("measure"):
		await _measure()
		await close()
		get_tree().quit()
		return
	var only: PackedStringArray = String(args.get("only", "ref,play,home,top")).split(",")
	if only.has("ref"):
		_use("B")
		await show_view("ref", "day")
		_shot("ref_B")
	if only.has("play"):
		_use("B")
		await show_view("play", "day")
		_shot("play_B")
	if only.has("home"):
		for key: String in DENSITY:
			_use(key)
			await show_view("home", "day")
			_shot("home_" + key)
	if only.has("top"):
		_use("B")
		await show_view("ref", "day")
		cam.fov = 50.0
		cam.look_at_from_position(Vector3(-1.5, 38.0, -1.0), Vector3(-1.5, 0.0, -1.001), Vector3(0, 0, -1))
		env.fog_enabled = false
		await frames(20)
		_shot("top_B")
	await close()
	get_tree().quit()


## Chodzenie po szkicu: zwykła gra na osobnym zapisie. F2 zmienia gęstość trawy.
func _start_walk() -> void:
	_use("B")
	AudioServer.set_bus_mute(0, false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	if not args.has("peek"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	get_viewport().gui_disable_input = false
	for n: Node in [level, player] + player.find_children("*", "", true, false):
		n.set_process_input(true)
		n.set_process_unhandled_input(true)
	hud.set_process(true)
	dn.drive_clock = true
	if dn.clouds:
		dn.clouds.set_process(true)
	GameState.time_of_day = TIMES["day"]
	player.camera.current = true
	player.input_enabled = true
	player.capture_mouse()
	_walking = true
	hud.notify("F2: grass density (B)")
	if args.has("peek"):  # sprawdzenie trybu: farmer idzie 2 s, potem zrzut i koniec
		var from := player.global_position
		Input.action_press("move_forward")
		await get_tree().create_timer(2.0).timeout
		Input.action_release("move_forward")
		print("farmer przeszedł %.1f m, zapis %s" % [player.global_position.distance_to(from), GameState.save_path])
		_shot("walk")
		get_tree().quit()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if _walking and key and key.pressed and not key.echo and key.physical_keycode == KEY_F2:
		_density = {"A": "B", "B": "C", "C": "A"}[_density]
		_use(_density)
		hud.notify("Grass %s" % _density)


## Czas karty: bez trawy i z każdą gęstością, na tych samych kadrach.
func _measure() -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for id: String in ["ref", "play", "home"]:
		for time: String in ["day", "night"]:
			await show_view(id, time)
			hud.visible = true
			var row := []
			for key: String in ["", "A", "B", "C"]:
				_use(key)
				await frames(25)
				var times: Array[float] = []
				for i in 70:
					await get_tree().process_frame
					times.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
				times.sort()
				row.append("%s %.2f" % [key if key else "bez trawy", times[35]])
			print("%s %s: %s ms" % [id, time, ", ".join(row)])


func _use(key: String) -> void:
	for k: String in _grass:
		(_grass[k] as Node3D).visible = k == key


func _shot(shot_name: String) -> void:
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.save_png(_out.path_join(shot_name + ".png"))
	print("zrzut ", shot_name)


# --- Mapy ----------------------------------------------------------------------

func _setup_noise() -> void:
	for pair: Array in [[_big, 11, 0.017], [_tone, 23, 0.02], [_groups, 37, 0.09]]:
		var n: FastNoiseLite = pair[0]
		n.seed = pair[1]
		n.frequency = pair[2]
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_octaves = 2
	for path: Array in PATHS:
		var curve := Curve2D.new()
		var pts: Array = path[0]
		for i in pts.size():
			var dir: Vector2 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) * 0.18
			curve.add_point(pts[i], -dir, dir)
		var baked := curve.tessellate(3, 6.0)
		for i in baked.size() - 1:
			_segments.append([baked[i], baked[i + 1], path[1]])


## Odległość od brzegu ścieżki w metrach, ujemna = na ścieżce.
func _path_edge(p: Vector2) -> float:
	var best := 1e9
	for s: Array in _segments:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, s[0], s[1])) - s[2])
	return best


## 0 = mięta, 1 = fiolet, 2 = koral.
func _kind(p: Vector2) -> int:
	for spot: Array in SPOTS:
		if p.distance_to(spot[0]) < float(spot[1]) + _groups.get_noise_2dv(p) * 1.2:
			return spot[2]
	var v := _big.get_noise_2dv(p) * 0.5 + 0.5
	return 1 if v > 0.62 else (2 if v < 0.38 else 0)


## Udział fioletu z miękkim brzegiem.
func _violet(p: Vector2) -> float:
	var sum := 0.0
	for k in 6:
		sum += 1.0 if _kind(p + Vector2.from_angle(k * TAU / 6.0) * 1.3) == 1 else 0.0
	return sum / 6.0


func _paint_ground() -> void:
	var paths := Image.create_empty(384, 384, false, Image.FORMAT_L8)
	var from := MAP_CENTER - Vector2.ONE * MAP_SIZE * 0.5
	for y in 384:
		for x in 384:
			var d := _path_edge(from + Vector2(x + 0.5, y + 0.5) * MAP_SIZE / 384.0)
			paths.set_pixel(x, y, Color.from_hsv(0, 0, clampf(0.5 - d * 0.12, 0.0, 1.0)))
	paths.generate_mipmaps()
	var patches := Image.create_empty(512, 512, false, Image.FORMAT_RGB8)
	for y in 512:
		for x in 512:
			var p := (Vector2(x + 0.5, y + 0.5) / 512.0 - Vector2(0.5, 0.5)) * FAR_SIZE
			patches.set_pixel(x, y, Color(_violet(p), _tone.get_noise_2dv(p) * 0.5 + 0.5, 0))
	patches.generate_mipmaps()
	var shader := Shader.new()
	shader.code = GROUND
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("path_map", ImageTexture.create_from_image(paths))
	mat.set_shader_parameter("patch_map", ImageTexture.create_from_image(patches))
	mat.set_shader_parameter("path_rect", Vector4(from.x, from.y, MAP_SIZE, MAP_SIZE))
	mat.set_shader_parameter("patch_size", FAR_SIZE)
	var count := 0
	for mi: MeshInstance3D in level.find_children("*", "MeshInstance3D", true, false):
		if mi.material_override and mi.material_override.resource_path.ends_with("ground_valley.tres"):
			mi.material_override = mat
			count += 1
	print("ziemia podmieniona na %d siatkach" % count)


# --- Trawa ---------------------------------------------------------------------

func _soil(p: Vector2) -> Vector3:
	var space := (level as Node3D).get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, 40, p.y), Vector3(p.x, -4, p.y), 1))
	if hit.is_empty() or not (hit["collider"] as Node).is_in_group("soil"):
		return Vector3.INF
	return hit["position"]


func _free(p: Vector2) -> bool:
	return not FIELD.has_point(p) and p.distance_to(PAD) > PAD_R and _path_edge(p) > 0.12


## Kolor główny, a w nim małe skupiska drugiego koloru.
func _mixed(kind: int, p: Vector2) -> int:
	if _groups.get_noise_2dv(p * 5.0 + Vector2(300, 90)) < 0.2:
		return kind
	return [1, 0, 1][kind] if _groups.get_noise_2dv(p * 0.7 - Vector2(200, 0)) > 0.0 else [2, 2, 0][kind]


## Grupa trawy stoi przy brzegu ścieżki, budynku, skały albo pola; dalej od domu tworzy wielkie plamy z polanami.
func _plant_grass(key: String, rng: RandomNumberGenerator) -> Node3D:
	var set_up: Array = DENSITY[key]
	var points: Array[Transform3D] = []
	var kinds: PackedInt32Array = []
	var shades: PackedFloat32Array = []
	for i in 3400:
		var c := Vector2.from_angle(rng.randf() * TAU) * GRASS_RADIUS * sqrt(rng.randf())
		var keep := rng.randf()
		var size := rng.randf()
		var home := c.length()
		var edge := _path_edge(c)
		var r := 0.0
		if edge > 0.45 and edge < 1.5 and home < 30.0 and _groups.get_noise_2dv(c) > -0.12:
			r = lerpf(0.7, 1.3, size)
		elif absf(c.distance_to(PAD) - PAD_R - 0.7) < 0.5 and _groups.get_noise_2dv(c) > -0.1:
			r = lerpf(0.6, 1.0, size)
		elif not FIELD.has_point(c) and FIELD.grow(1.3).has_point(c) and _groups.get_noise_2dv(c) > -0.15:
			r = lerpf(0.6, 1.0, size)
		elif home < 24.0:
			for k in 8:
				if _soil(c + Vector2.from_angle(k * TAU / 8.0) * 1.3) == Vector3.INF:
					r = lerpf(0.8, 1.4, size)
					break
		if r == 0.0 and home > 13.0 and _groups.get_noise_2dv(c * 0.45) > 0.12 and edge > 2.5:
			r = lerpf(1.6, 2.6, size)
		if r == 0.0 or keep > set_up[0]:
			continue
		var kind := _kind(c)
		var far := clampf((home - 26.0) / 26.0, 0.0, 1.0)
		# Każda grupa ma własne losowanie, więc gęstości A, B i C mają ten sam układ.
		var own := RandomNumberGenerator.new()
		own.seed = SEED + i
		var n := int(PI * r * r * float(set_up[1]) * lerpf(1.0, 0.18, far))
		for j in n:
			var q := sqrt(own.randf())
			var p := c + Vector2.from_angle(own.randf() * TAU) * r * q
			var yaw := own.randf() * TAU
			var grow := own.randf_range(0.8, 1.15)
			var shade := own.randf_range(0.88, 1.1)
			if not _free(p):
				continue
			var at := _soil(p)
			if at == Vector3.INF:
				continue
			# Środek grupy wyższy niż brzeg: zwarta kępa, a nie pojedyncze źdźbła.
			var s := grow * lerpf(1.2, 0.62, q * q) * float(set_up[2]) * lerpf(1.0, 1.9, far)
			points.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), at - Vector3(0, 0.03, 0)))
			kinds.append(_mixed(kind, p))
			shades.append(shade)
	# Wąski, nierówny pas po obu stronach ścieżek: prowadzi wzrok, ale zostawia krótkie przerwy.
	for i in _segments.size():
		var a: Vector2 = _segments[i][0]
		var b: Vector2 = _segments[i][1]
		var side := (b - a).normalized().orthogonal()
		var own := RandomNumberGenerator.new()
		own.seed = SEED + 90000 + i
		for j in int(a.distance_to(b) * float(set_up[1]) * 2.4):
			var along := a.lerp(b, own.randf())
			var sign := 1.0 if own.randf() < 0.5 else -1.0
			var strength := _groups.get_noise_2dv(along * 2.6 + Vector2(sign * 40.0, 0))
			var width := lerpf(0.25, 1.0, clampf(strength + 0.5, 0.0, 1.0))
			var spread := own.randf()
			var p: Vector2 = along + side * sign * (float(_segments[i][2]) + 0.16 + spread * spread * width)
			var yaw := own.randf() * TAU
			var s := own.randf_range(0.5, 0.95) * float(set_up[2])
			var shade := own.randf_range(0.88, 1.1)
			var kind := _mixed(_kind(p), p)
			if strength < -0.24 or p.length() > 34.0 or not _free(p):
				continue
			var at := _soil(p)
			if at == Vector3.INF:
				continue
			points.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), at - Vector3(0, 0.03, 0)))
			kinds.append(kind)
			shades.append(shade)
	return _chunks(key, points, kinds, shades)


## Kępy w kwadratach po 8 m: blisko pełne, dalej co druga, prostsza i większa, od 80 m nic (zostaje kolor ziemi).
func _chunks(key: String, points: Array[Transform3D], kinds: PackedInt32Array, shades: PackedFloat32Array) -> Node3D:
	var shader := Shader.new()
	shader.code = GRASS
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var cells := {}
	for i in points.size():
		(cells.get_or_add(Vector2i((Vector2(points[i].origin.x, points[i].origin.z) / 8.0).floor()), []) as Array).append(i)
	var root := Node3D.new()
	root.name = "Grass" + key
	level.add_child(root)
	var near_mesh := _tuft(6, 3)
	var far_mesh := _tuft(3, 2)
	for cell: Vector2i in cells:
		var all: Array = cells[cell]
		for far: bool in [false, true]:
			var step := 2 if far else 1
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = far_mesh if far else near_mesh
			mm.instance_count = ceili(all.size() / float(step))
			var center := Vector3((cell.x + 0.5) * 8.0, 0, (cell.y + 0.5) * 8.0)
			for n in mm.instance_count:
				var i: int = all[n * step]
				var t := points[i]
				t.origin -= center
				mm.set_instance_transform(n, t.scaled_local(Vector3.ONE * 1.4) if far else t)
				mm.set_instance_color(n, ((TIP[kinds[i]] as Color) * shades[i]).srgb_to_linear())
				mm.set_instance_custom_data(n, (ROOT[kinds[i]] as Color).srgb_to_linear())
			var node := MultiMeshInstance3D.new()
			node.multimesh = mm
			node.position = center
			node.material_override = mat
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.visibility_range_begin = 24.0 if far else 0.0
			node.visibility_range_end = 80.0 if far else 24.0
			root.add_child(node)
	print("trawa %s: %d kęp w %d kwadratach" % [key, points.size(), cells.size()])
	return root


## Kępa szerokich, wygiętych źdźbeł.
func _tuft(blades: int, segments: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for b in blades:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, b * TAU / float(blades) + rng.randf_range(-0.3, 0.3))
		var side := dir.cross(Vector3.UP)
		var height := rng.randf_range(0.42, 0.66)
		var lean := rng.randf_range(0.2, 0.42)
		var start := dir * rng.randf_range(0.02, 0.12)
		var rows := []
		for k in segments + 1:
			var t := k / float(segments)
			var center := start + dir * lean * t * t + Vector3.UP * height * (t - 0.3 * t * t)
			rows.append([center, 0.075 * (1.0 - pow(t, 2.6)) + 0.004, t])
		for k in segments:
			var a: Array = rows[k]
			var c: Array = rows[k + 1]
			var normal := (dir * -1.0 + Vector3.UP * 0.6).normalized()
			for v: Array in [[a, -1], [a, 1], [c, 1], [a, -1], [c, 1], [c, -1]]:
				st.set_normal(normal)
				st.set_uv(Vector2(0.5 + 0.5 * v[1], v[0][2]))
				st.add_vertex((v[0][0] as Vector3) + side * float(v[0][1]) * float(v[1]))
	return st.commit()
