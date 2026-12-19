extends Node
## Szkice nastroju Bagien Mgieł: ten sam kadr z gry w nowej hierarchii jasności (ciemny pierwszy plan, świecąca dal)
## i z paletą "jedna dominanta + jeden akcent". Nic w grze nie zmienia: wszystko podmieniane w locie po starcie poziomu.
## Uruchom (z oknem):
##   Godot_v4.7.2-stable_win64.exe --path . --windowed --resolution 1920x1080 res://tests/_marsh_mood.tscn
## Argumenty po "--": variants=0,A,B,C, shots=1,2, night (noc: styl przygaszony, gwiazdy, świecące rośliny; pliki z dopiskiem _night).
## Wynik: art/source/sketches/marsh_mood_<kadr>_<wariant>.png, zestawienia marsh_mood_sheet_<kadr>.png i *_grey.png.

const MARSH := preload("res://scenes/levels/expedition_marsh.tscn")
const OUT := "res://art/source/sketches/marsh_mood_%s.png"
const LUMA := Vector3(0.2126, 0.7152, 0.0722)
const LABELS := {"0": "teraz", "A": "A: kwaśny świt", "B": "B: neonowa mgła", "C": "C: żar"}

## top/mid/glow: niebo od góry do blasku przy horyzoncie; haze: kolor dali; dark: cienie i ląd; accent: kłujący kolor;
## scum: rzęsa na wodzie; ramp: kolory LUT od cieni do świateł.
const MOODS := {
	"A": {"top": Color(0.05, 0.17, 0.17), "mid": Color(0.24, 0.45, 0.2), "glow": Color(0.72, 0.95, 0.22), "disc": Color(1.0, 0.95, 0.45),
		"haze": Color(0.2, 0.47, 0.33), "dark": Color(0.035, 0.075, 0.07), "accent": Color(1.0, 0.12, 0.62), "scum": Color(0.45, 0.8, 0.12),
		"ramp": [Color(0.01, 0.03, 0.05), Color(0.04, 0.2, 0.2), Color(0.3, 0.6, 0.25), Color(0.95, 1.0, 0.6)]},
	"B": {"top": Color(0.05, 0.06, 0.2), "mid": Color(0.18, 0.22, 0.55), "glow": Color(0.5, 0.6, 1.0), "disc": Color(0.85, 0.92, 1.0),
		"haze": Color(0.3, 0.28, 0.66), "dark": Color(0.04, 0.04, 0.1), "accent": Color(1.0, 0.15, 0.7), "scum": Color(0.15, 0.6, 0.95),
		"ramp": [Color(0.015, 0.015, 0.06), Color(0.1, 0.1, 0.32), Color(0.35, 0.4, 0.85), Color(0.9, 0.95, 1.0)]},
	"C": {"top": Color(0.1, 0.06, 0.14), "mid": Color(0.42, 0.13, 0.2), "glow": Color(1.0, 0.45, 0.14), "disc": Color(1.0, 0.8, 0.4),
		"haze": Color(0.5, 0.19, 0.22), "dark": Color(0.065, 0.035, 0.06), "accent": Color(1.0, 0.32, 0.05), "scum": Color(0.8, 0.16, 0.1),
		"ramp": [Color(0.03, 0.01, 0.04), Color(0.2, 0.07, 0.17), Color(0.75, 0.28, 0.2), Color(1.0, 0.9, 0.6)]},
}

const SKY := """
shader_type sky;
uniform vec3 top; uniform vec3 mid; uniform vec3 glow; uniform vec3 disc; uniform vec3 dir; uniform float stars = 0.0;
float h(vec2 p) { p = mod(floor(p + 0.5), 289.0); vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 5; i++) { s += a * n(p); p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + 3.7; a *= 0.5; } return s; }
void sky() {
	float y = max(EYEDIR.y, 0.0);
	float s = max(dot(EYEDIR, dir), 0.0);
	float halo = pow(s, 5.0);
	vec3 col = mix(mid, top, smoothstep(0.0, 0.75, y));
	col = mix(col, glow, clamp(halo * 0.85 + pow(1.0 - y, 9.0) * 0.35 * (0.3 + s), 0.0, 1.0));
	float d = smoothstep(0.9895, 0.9902, s);
	vec2 st = EYEDIR.xz / (y + 0.35) * 60.0;
	float star = step(0.985, h(floor(st))) * smoothstep(0.35, 0.05, length(fract(st) - 0.5)) * smoothstep(0.05, 0.3, y);
	col += mix(vec3(1.0), glow * 4.0, 0.4) * star * stars * 0.9;
	float crater = fbm(EYEDIR.xy * 22.0);
	col = mix(col, disc * (1.15 + 0.35 * crater), d);
	// chmury: postrzępione, ciemne od strony widza, z jasnym brzegiem przy tarczy
	vec2 uv = EYEDIR.xz / (y + 0.22);
	uv += (vec2(fbm(uv * 1.7 + 9.0), fbm(uv * 1.7 + 31.0)) - 0.5) * 1.3;
	float c = fbm(uv * vec2(1.2, 2.0) + vec2(TIME * 0.006, 4.0));
	float m = smoothstep(0.47, 0.66, c) * smoothstep(0.03, 0.2, y);
	float rim = m * (1.0 - smoothstep(0.56, 0.68, c));
	col = mix(col, mix(top, mid, 0.45), m * 0.8);
	col += glow * rim * halo * 0.6;
	COLOR = col;
}
"""

var _night := false
var _marsh: Node3D
var _terrain: MarshTerrain
var _player: Node3D
var _env: Environment
var _extra: Node3D
var _bark: StandardMaterial3D
var _water0: ShaderMaterial
var _rim: ShaderMaterial


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_path = "user://test_marsh_mood.json"
	var variants: PackedStringArray = ["0", "A", "B", "C"]
	var only: PackedStringArray = ["1", "2"]
	for arg in OS.get_cmdline_user_args():
		if arg == "night":
			_night = true
		if arg.begins_with("variants="):
			variants = arg.get_slice("=", 1).split(",")
		if arg.begins_with("shots="):
			only = arg.get_slice("=", 1).split(",")
	GameState.new_game(4242)
	GameState.start_run({}, {"biome": &"marsh"})
	GameState.time_of_day = 0.93 if _night else 0.42
	_marsh = MARSH.instantiate()
	_marsh.set("return_scene", "")
	add_child(_marsh)
	await _frames(5)
	(_marsh.get("director") as Object).set("enabled", false)
	(_marsh.get_node("HUD") as CanvasLayer).visible = false
	_terrain = _marsh.get_node("Level/Terrain") as MarshTerrain
	_player = _marsh.get_node("Player") as Node3D
	_player.set("input_enabled", false)
	var dn := _marsh.get("day_night") as DayNight
	dn.drive_clock = false
	_env = dn._env

	var main: PackedVector2Array = _terrain.channels[0]["points"]
	var pad := _terrain.pad_center
	var near := main[0]
	for q in main:
		if q.distance_to(pad) < near.distance_to(pad):
			near = q
	var dir := (near - pad).normalized()
	var side := Vector2(-dir.y, dir.x)
	# 1: brodzenie przy kanale (ten sam kadr co szkice palety), 2: wzdłuż brzegu w drugą stronę
	var views := {"1": [near - dir * 5.0, near + side * 25.0], "2": [near - dir * 8.0, near - side * 30.0]}
	var paths := {}
	for k: String in views:
		paths[k] = []
	for v in variants:
		if v != "0":
			_mood(v)
		for k: String in views:
			if not only.has(k):
				continue
			_place(views[k][0], views[k][1])
			if v != "0":
				_aim(v, views[k][0], views[k][1])
				_frame_trees(views[k][0], views[k][1])
			await _frames(200)
			_place(views[k][0], views[k][1])
			await _frames(12)
			var path := ProjectSettings.globalize_path(OUT % (k + "_" + v + ("_night" if _night else "")))
			get_viewport().get_texture().get_image().save_png(path)
			paths[k].append([v, path])
			print("shot %s_%s %d kl./s" % [k, v, Engine.get_frames_per_second()])
	for k: String in views:
		if not (paths[k] as Array).is_empty():
			await _sheet(k + ("_night" if _night else ""), paths[k])
	get_tree().quit()


func _place(at: Vector2, look: Vector2) -> void:
	_player.global_position = _terrain.floor_point(at.x, at.y) + Vector3(0, 0.3, 0)
	_player.set("velocity", Vector3.ZERO)
	var d := (look - at).normalized()
	var yaw := atan2(-d.x, -d.y)
	(_player.get_node("CameraPivot") as Node3D).rotation.y = yaw
	(_player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(-5.0)
	(_player.get_node("Visual") as Node3D).rotation.y = yaw


## Światło i tarcza za sceną: lekko w prawo od środka kadru.
func _aim(_v: String, at: Vector2, look: Vector2) -> void:
	var d := (look - at).normalized().rotated(deg_to_rad(13.0))
	var sun := Vector3(d.x, tan(deg_to_rad(13.0)), d.y).normalized()
	(_env.sky.sky_material as ShaderMaterial).set_shader_parameter("dir", sun)
	var light := _marsh.get_node("Sun") as DirectionalLight3D
	light.basis = Basis.looking_at(-Vector3(d.x, 0.38, d.y).normalized())


func _mood(v: String) -> void:
	var m: Dictionary = (MOODS[v] as Dictionary).duplicate()
	if _night:
		# noc: te same odcienie, ok. 1/5 jasności; akcent i rzęsa zostają pełne, więc to one prowadzą wzrok
		m["top"] = (m["top"] as Color) * 0.3
		m["mid"] = (m["mid"] as Color) * 0.4
		m["glow"] = (m["glow"] as Color) * 0.5
		m["disc"] = (m["disc"] as Color) * 0.85
		m["haze"] = (m["haze"] as Color) * 0.38
		m["dark"] = (m["dark"] as Color) * 1.5
	var dn := _marsh.get("day_night") as DayNight
	dn.set_process(false)
	_marsh.set_process(false)
	dn._vignette.visible = true
	(dn._vignette.material as ShaderMaterial).set_shader_parameter("tint", (m["dark"] as Color) * 0.5)
	(dn._vignette.material as ShaderMaterial).set_shader_parameter("amount", 0.55)
	# część świecących roślin zapala się jak nocą
	ShaderGlobals.set_night(1.0 if _night else 0.75)
	var sky_mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SKY
	sky_mat.shader = sh
	for k: String in ["top", "mid", "glow", "disc"]:
		var c := (m[k] as Color).srgb_to_linear()
		sky_mat.set_shader_parameter(k, Vector3(c.r, c.g, c.b))
	sky_mat.set_shader_parameter("stars", 1.0 if _night else 0.0)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = (m["haze"] as Color)
	_env.ambient_light_energy = 0.5
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# mgła planami: pierwsze metry czyste, dal w kolorze blasku
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_depth_begin = 10.0
	_env.fog_depth_end = 170.0
	_env.fog_depth_curve = 0.75
	_env.fog_density = 0.92
	_env.fog_light_color = m["haze"]
	_env.fog_light_energy = 1.0
	_env.fog_sun_scatter = 0.25
	_env.fog_sky_affect = 0.0
	_env.volumetric_fog_ambient_inject = 0.2
	_env.volumetric_fog_albedo = m["haze"]
	var mist := _marsh.get("_mist_mat") as ShaderMaterial
	mist.set_shader_parameter("density", 0.05)
	mist.set_shader_parameter("albedo", m["haze"])
	mist.set_shader_parameter("emission", (m["haze"] as Color) * 0.25)
	_mountain_fog(m["haze"])
	var sun := _marsh.get_node("Sun") as DirectionalLight3D
	sun.light_color = (m["glow"] as Color).lerp(Color.WHITE, 0.25)
	sun.light_energy = 1.2
	sun.light_specular = 0.15
	# ekran: LUT z rampą, bloom
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 1.15
	_env.adjustment_contrast = 1.08
	_env.adjustment_color_correction = _lut(m)
	_env.glow_intensity = 1.0
	_env.glow_bloom = 0.05
	_env.glow_hdr_threshold = 0.9
	if _night:
		sun.light_energy = 0.8
		_env.ambient_light_energy = 2.0
		_env.glow_intensity = 1.3
		_night_lights(m)
	_ground(m)
	_water(m)
	_glows(m)
	_player_rim(m)


## Ogniki i świetliki w kolorach stylu.
func _night_lights(m: Dictionary) -> void:
	var lights := _marsh.get_node("Level/Lights") as MarshLights
	var c: Color = m["accent"]
	lights._wisp_mat.albedo_color = c.lerp(Color.WHITE, 0.35)
	lights._wisp_mat.emission = c
	for l in lights._lights:
		l.light_color = c


func _mountain_fog(c: Color) -> void:
	for n in _marsh.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s) as ShaderMaterial
			if mat and mat.shader and mat.shader.resource_path.ends_with("mountain.gdshader"):
				mat.set_shader_parameter("fog_color", c)
				mat.set_shader_parameter("fog_density", 0.0042)
				mat.set_shader_parameter("night_fog", 0.0042)


func _ground(m: Dictionary) -> void:
	var d: Color = m["dark"]
	var haze: Color = m["haze"]
	for n in _terrain.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var mat := mi.material_override as ShaderMaterial
		if mat == null and mi.mesh and mi.mesh.get_surface_count() > 0:
			mat = mi.get_active_material(0) as ShaderMaterial
		if mat == null or mat.shader == null or not mat.shader.resource_path.ends_with("marsh_floor.gdshader"):
			continue
		for k: String in ["c_mud", "c_wet", "c_earth"]:
			mat.set_shader_parameter(k, d)
		mat.set_shader_parameter("c_moss", d.lerp(haze, 0.2))
		mat.set_shader_parameter("c_sedge", d.lerp(haze, 0.45))
		mat.set_shader_parameter("c_dry", d.lerp(haze, 0.5))
		mat.set_shader_parameter("c_heather", d.lerp(m["accent"], 0.2))
		mat.set_shader_parameter("c_sphagnum", d.lerp(m["accent"], 0.3))


## Woda: lustro nieba, plamy rzęsy w dominancie i przerywana świecąca linia brzegu w akcencie.
func _water(m: Dictionary) -> void:
	var mat := _terrain.water_material
	if _water0 == null:
		_water0 = mat
		var sh := Shader.new()
		sh.code = mat.shader.code.replace("uniform vec3 c_algae", "uniform vec3 c_line : source_color = vec3(1.0);\nuniform vec3 c_mirror : source_color = vec3(0.5);\nuniform vec3 c_algae") \
			.replace("	EMISSION = c_algae * glow * night * 0.35;", """	float broken = smoothstep(0.5, 0.62, n(p + 21.0, 13.0)) * smoothstep(0.35, 0.5, n(p * 3.0 + 2.0, 7.0));
	float ln = (1.0 - smoothstep(0.0, 0.018, abs(depth - edge - 0.015))) * broken;
	METALLIC = 0.75 * (1.0 - s);
	ALBEDO = mix(ALBEDO, c_mirror, 0.6 * (1.0 - s) * smoothstep(edge, edge + 0.3, depth));
	ROUGHNESS = mix(ROUGHNESS, 0.06, 0.7 * (1.0 - s));
	EMISSION = c_algae * s * (0.08 + glow * 0.5) + c_line * ln * 2.2;""")
		mat.shader = sh
	mat.set_shader_parameter("c_shallow", (m["dark"] as Color) * 0.8)
	mat.set_shader_parameter("c_deep", (m["dark"] as Color) * 0.4)
	mat.set_shader_parameter("c_scum", (m["scum"] as Color) * 0.6)
	mat.set_shader_parameter("c_algae", m["scum"])
	mat.set_shader_parameter("c_line", m["accent"])
	mat.set_shader_parameter("c_mirror", (m["glow"] as Color).lerp(Color.WHITE, 0.4) * 0.8)


## Rośliny: wszystko co świeci dostaje akcent (albo kolor rzęsy), reszta idzie w ciemną sylwetkę.
func _glows(m: Dictionary) -> void:
	var seen := {}
	for n in _marsh.get_node("Level").find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = null
		if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh:
			mesh = (n as MultiMeshInstance3D).multimesh.mesh
		elif n is MeshInstance3D:
			mesh = (n as MeshInstance3D).mesh
		if mesh == null:
			continue
		for s in mesh.get_surface_count():
			var mat := mesh.surface_get_material(s) as ShaderMaterial
			if mat == null or seen.has(mat) or mat.shader == null or not mat.shader.resource_path.ends_with("marsh_prop.gdshader"):
				continue
			seen[mat] = true
			if not mat.has_meta("albedo0"):
				var a = mat.get_shader_parameter("albedo")
				mat.set_meta("albedo0", a if a is Color else Color.WHITE)
			var a0: Color = mat.get_meta("albedo0")
			mat.set_shader_parameter("albedo", a0 * Color(0.4, 0.4, 0.4).lerp(m["haze"], 0.5))
			if mat.get_shader_parameter("glows"):
				var moss: bool = float(mat.get_shader_parameter("dangle") if mat.get_shader_parameter("dangle") != null else 0.0) > 0.0
				mat.set_shader_parameter("glow_color", m["scum"] if moss else m["accent"])


## Jasna krawędź farmera, żeby odcinał się od ciemnego planu.
func _player_rim(m: Dictionary) -> void:
	if _rim == null:
		_rim = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;
uniform vec3 color : source_color;
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	ALBEDO = color * f * (0.35 + 0.65 * clamp(dot(NORMAL, up) + 0.4, 0.0, 1.0));
}
"""
		_rim.shader = sh
		for n in _player.get_node("Visual").find_children("*", "MeshInstance3D", true, false):
			(n as MeshInstance3D).material_overlay = _rim
	_rim.set_shader_parameter("color", (m["glow"] as Color) * 0.6)


## LUT: jasność trafia na rampę czterech kolorów, ale nasycone piksele (akcent, świecenie) zostają przy swoim.
func _lut(m: Dictionary) -> ImageTexture3D:
	var n := 17
	var ramp: Array = m["ramp"]
	var accent: Color = m["accent"]
	var imgs: Array[Image] = []
	for b in n:
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for g in n:
			for r in n:
				var c := Vector3(r + 0.5, g + 0.5, b + 0.5) / float(n)
				var l := c.dot(LUMA)
				var x := clampf(l, 0.0, 0.999) * 3.0
				var rc := (ramp[int(x)] as Color).lerp(ramp[int(x) + 1], smoothstep(0.0, 1.0, x - floorf(x)))
				var t := Vector3(rc.r, rc.g, rc.b)
				t *= lerpf(1.0, l / maxf(t.dot(LUMA), 0.001), 0.75)
				var col := Color(c.x, c.y, c.z)
				var dh := absf(fposmod(col.h - accent.h + 0.5, 1.0) - 0.5)
				var keep := (1.0 - smoothstep(0.05, 0.14, dh)) * smoothstep(0.35, 0.7, col.s)
				var o := c.lerp(t, 0.34 * (1.0 - keep)).clamp(Vector3.ZERO, Vector3.ONE)
				img.set_pixel(r, g, Color(o.x, o.y, o.z))
		imgs.append(img)
	var tex := ImageTexture3D.new()
	tex.create(Image.FORMAT_RGBA8, n, n, n, false, imgs)
	return tex


# --- Sylwetki: powykręcane martwe drzewa z pnączami ---------------------------

func _frame_trees(at: Vector2, look: Vector2) -> void:
	if _extra:
		_extra.queue_free()
	_extra = Node3D.new()
	_marsh.add_child(_extra)
	if _bark == null:
		_bark = StandardMaterial3D.new()
		_bark.albedo_color = Color(0.035, 0.035, 0.045)
		_bark.roughness = 0.75
		_bark.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var meshes: Array[Mesh] = []
	for i in 5:
		meshes.append(_dead_tree(rng))
	var f := (look - at).normalized()
	var s := Vector2(-f.y, f.x)
	# rama po bokach, potem rzadkie plany w dal (środek zostaje wolny dla blasku)
	var spots := [Vector3(7, -7.5, 1.0), Vector3(9, 8.5, 1.1)]
	for i in 34:
		var dist := rng.randf_range(16.0, 110.0)
		var lat := rng.randf_range(0.12, 0.85) * dist * (1.0 if rng.randf() < 0.5 else -1.0)
		spots.append(Vector3(dist, lat, rng.randf_range(0.8, 1.7)))
	for i in spots.size():
		var q: Vector3 = spots[i]
		var p := at + f * q.x + s * q.y
		var h := _terrain.mesh_height_at(p.x, p.y)
		if h < -0.9 or _terrain.near_pad(p.x, p.y, 1.0):
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = meshes[i % meshes.size()]
		mi.position = Vector3(p.x, h - 0.2, p.y)
		mi.rotation.y = rng.randf_range(0, TAU)
		mi.scale = Vector3.ONE * q.z
		_extra.add_child(mi)
	_reeds(rng, at, f, s)


## Trzciny i turzyce przy brzegu: postrzępiona krawędź zamiast gołej ziemi.
func _reeds(rng: RandomNumberGenerator, at: Vector2, f: Vector2, s: Vector2) -> void:
	var lists := {"reeds": [], "tussock_a": [], "tussock_b": []}
	var clump := FastNoiseLite.new()
	clump.seed = 5
	clump.frequency = 0.11
	for i in 2600:
		var dist := 3.5 + 50.0 * pow(rng.randf(), 1.4)
		var lat := rng.randf_range(-1.0, 1.0) * (3.0 + dist * 0.85)
		var p := at + f * dist + s * lat
		var h := _terrain.mesh_height_at(p.x, p.y)
		if h < -0.35 or _terrain.near_pad(p.x, p.y, 1.0):
			continue
		var water := h < 0.03
		if clump.get_noise_2d(p.x, p.y) < (0.12 if water else 0.0) + rng.randf_range(-0.12, 0.12):
			continue
		if absf(lat) < 2.5 and dist < 14.0:
			continue
		if not water and h > 0.35 and rng.randf() < 0.55:
			continue
		var kind := "reeds" if water else ("tussock_a" if rng.randf() < 0.6 else "tussock_b")
		var y := 0.0 if water else h - 0.04
		(lists[kind] as Array).append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * rng.randf_range(0.7, 1.5)), Vector3(p.x, y, p.y)))
	for kind: String in lists:
		var info := MarshProps.mesh(kind, 0)
		var list: Array = lists[kind]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = info[0]
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, (list[i] as Transform3D) * (info[1] as Transform3D))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_extra.add_child(mmi)


func _dead_tree(rng: RandomNumberGenerator) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lean := Vector3(rng.randf_range(-0.25, 0.25), 1.0, rng.randf_range(-0.25, 0.25)).normalized()
	_branch(st, rng, Vector3.ZERO, lean, 0.62, 8.5, 0)
	# korzenie
	for i in 6:
		var a := TAU * i / 6.0 + rng.randf_range(-0.3, 0.3)
		_tube(st, rng, Vector3(0, 1.1, 0), Vector3(cos(a), -0.45, sin(a)).normalized(), 0.3, 2.6, 0.25, 5)
	st.generate_normals()
	st.set_material(_bark)
	return st.commit()


func _branch(st: SurfaceTool, rng: RandomNumberGenerator, from: Vector3, dir: Vector3, r: float, length: float, depth: int) -> void:
	var pts := _tube(st, rng, from, dir, r, length, 0.32 if depth > 0 else 0.16, 8 if depth == 0 else 5)
	if depth >= 3:
		return
	var kids := [6, 4, 3][depth] as int
	for i in kids:
		var k := rng.randf_range(0.45 if depth == 0 else 0.3, 1.0)
		var idx := clampi(int(k * (pts.size() - 1)), 1, pts.size() - 1)
		var along := (pts[idx] - pts[idx - 1]).normalized()
		var out := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.15, 0.6), rng.randf_range(-1, 1)).normalized()
		var rr := r * lerpf(0.6, 0.3, k)
		_branch(st, rng, pts[idx], (along * 0.35 + out).normalized(), rr, length * rng.randf_range(0.4, 0.62), depth + 1)
	if depth in [1, 2] and rng.randf() < 0.75:
		for i in 3:
			_tube(st, rng, pts[rng.randi_range(2, pts.size() - 1)], Vector3.DOWN, 0.022, rng.randf_range(1.0, 3.2), 0.05, 3)


## Zwężająca się rurka z załamaniami; zwraca punkty osi.
func _tube(st: SurfaceTool, rng: RandomNumberGenerator, from: Vector3, dir: Vector3, r: float, length: float, bend: float, sides: int) -> PackedVector3Array:
	var n := 7
	var pts := PackedVector3Array([from])
	var d := dir
	for i in n:
		d = (d + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.9), rng.randf_range(-1, 1)) * bend).normalized()
		pts.append(pts[i] + d * length / n)
	var prev: PackedVector3Array = []
	for i in pts.size():
		var axis := (pts[mini(i + 1, n)] - pts[maxi(i - 1, 0)]).normalized()
		var u := axis.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		var w := axis.cross(u)
		var rad := r * (1.0 - 0.88 * float(i) / n)
		var ring: PackedVector3Array = []
		for j in sides:
			var a := TAU * j / sides
			ring.append(pts[i] + (u * cos(a) + w * sin(a)) * rad)
		if i > 0:
			for j in sides:
				var j2 := (j + 1) % sides
				for q: Vector3 in [prev[j], ring[j], prev[j2], prev[j2], ring[j], ring[j2]]:
					st.add_vertex(q)
		prev = ring
	return pts


func _sheet(name: String, shots: Array) -> void:
	var w := 960
	var h := 540
	for grey: bool in [false, true]:
		var out := Image.create(w * 2, h * int(ceil(shots.size() / 2.0)), false, Image.FORMAT_RGB8)
		for i in shots.size():
			var img := Image.load_from_file(shots[i][1])
			img.resize(w, h, Image.INTERPOLATE_LANCZOS)
			if grey:
				img.convert(Image.FORMAT_L8)
			img.convert(Image.FORMAT_RGB8)
			out.blit_rect(img, Rect2i(0, 0, w, h), Vector2i(i % 2, i / 2) * Vector2i(w, h))
		var layer := CanvasLayer.new()
		layer.layer = 100
		add_child(layer)
		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(out)
		layer.add_child(tr)
		for i in shots.size():
			var lb := Label.new()
			lb.text = LABELS[shots[i][0]]
			lb.add_theme_font_size_override("font_size", 34)
			lb.add_theme_constant_override("outline_size", 8)
			lb.add_theme_color_override("font_outline_color", Color.BLACK)
			lb.position = Vector2((i % 2) * w + 14, (i / 2) * h + 8)
			layer.add_child(lb)
		await _frames(4)
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT % ("sheet_" + name + ("_grey" if grey else ""))))
		layer.queue_free()
		await _frames(2)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
