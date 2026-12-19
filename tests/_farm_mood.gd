extends Node
## Szkice sielankowej farmy w kosmosie: ta sama baza z gry z miętowym dywanem czułków i obcą florą w wielu kolorach
## (tests/_farm_flora.gd: gatunki, shader, reakcje na dotyk). Nic w grze nie zmienia.
## Odrzucone przez autora: trawa i kwiaty ziemskie, wiatrak, girlandy, planeta z pierścieniem, duży księżyc, drzewo z kulkami.
## Uruchom (z oknem):
##   Godot_v4.7.2-stable_win64.exe --path . --windowed --resolution 1920x1080 res://tests/_farm_mood.tscn
## Argumenty po "--": variants=0,B (0 = gra dziś), shots=1,2,3, night (dopisek _night), top (plan z góry),
##   gallery (zbliżenia gatunków: spokój i dotyk), walk=<katalog> (klatki spaceru wśród roślin; z --fixed-fps 24).
## Wynik: art/source/sketches/farm_mood_<kadr>_<wariant>.png (zestawienia i GIF składa ffmpeg).

const Flora := preload("res://tests/_farm_flora.gd")
const MAIN := preload("res://scenes/main.tscn")
const OUT := "res://art/source/sketches/farm_mood_%s.png"
const NOISE := preload("res://art/materials/ground_noise.tres")

## top/mid/low: niebo od góry do horyzontu; cloud/cloud_dark: chmury; fog: kolor dali; sun/amb: światło i cień;
## g_dark/g_light/g_tip: dywan; path: ścieżka; flowers: rośliny; stem: łodygi; core: świecące rdzenie; leaf: [nasada, czubek] koron drzew;
## p1/p2: łaty dywanu w innych kolorach; moon: mały księżyc.
const MOODS := {
	"B": {"top": Color(0.36, 0.42, 0.88), "mid": Color(0.74, 0.70, 0.98), "low": Color(1.0, 0.84, 0.80), "cloud": Color(1.0, 0.96, 0.96), "cloud_dark": Color(0.78, 0.68, 0.92),
		"fog": Color(0.86, 0.78, 0.94), "sun": Color(1.0, 0.92, 0.78), "sun_e": 1.6, "sun_dir": Vector3(0.6, 0.8, 0.4), "amb": Color(0.66, 0.70, 0.98), "amb_e": 0.8,
		"g_dark": Color(0.12, 0.68, 0.62), "g_light": Color(0.40, 0.95, 0.79), "g_tip": Color(0.72, 1.0, 0.80), "path": Color(0.96, 0.82, 0.86),
		"p1": Color(0.76, 0.66, 1.0), "p2": Color(1.0, 0.76, 0.62),
		"flowers": [Color(1.0, 0.40, 0.34), Color(1.0, 0.82, 0.20), Color(0.95, 0.30, 0.72), Color(0.52, 0.36, 1.0), Color(1.0, 0.95, 0.90),
			Color(0.10, 0.60, 1.0), Color(1.0, 0.54, 0.10), Color(1.0, 0.64, 0.80), Color(0.68, 0.94, 0.22)],
		"stem": Color(0.10, 0.22, 0.46), "core": Color(1.0, 0.92, 0.45), "moon": Color(1.0, 0.92, 0.90),
		"leaf": [[Color(0.40, 0.14, 0.62), Color(1.0, 0.50, 0.66)], [Color(0.06, 0.36, 0.62), Color(0.36, 0.94, 0.86)], [Color(0.98, 0.34, 0.40), Color(0.62, 1.0, 0.95)], [Color(0.26, 0.20, 0.72), Color(0.80, 0.70, 1.0)],
			[Color(0.90, 0.30, 0.10), Color(1.0, 0.80, 0.90)], [Color(0.10, 0.50, 0.40), Color(0.85, 1.0, 0.45)], [Color(0.80, 0.16, 0.56), Color(1.0, 0.82, 0.40)]]},
}

## Wspólny przepis na łąkę: ziemia i źdźbła liczą ten sam kolor w tym samym miejscu, więc trawa nie odcina się od podłoża.
const MEADOW := """
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 g_dark : source_color; uniform vec3 g_light : source_color; uniform vec3 g_tip : source_color;
uniform vec3 path_col : source_color; uniform vec3 p1 : source_color; uniform vec3 p2 : source_color;
uniform vec4 segs[10]; uniform vec4 bed;
float nt(vec2 p, float m) { return textureLod(noise_tex, p / m, 0.0).r; }
float path_d(vec2 p) {
	float d = 1e5;
	for (int i = 0; i < 10; i++) { vec2 a = segs[i].xy, b = segs[i].zw; vec2 ab = b - a;
		float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-4), 0.0, 1.0); d = min(d, length(p - a - ab * t)); }
	return d + (nt(p, 9.0) - 0.5) * 1.3;
}
float bed_d(vec2 p) { vec2 q = abs(p - bed.xy) - bed.zw; return max(q.x, q.y); }
vec3 meadow(vec2 p) {
	float big = smoothstep(0.32, 0.68, nt(p + 7.0, 46.0));
	float mid = smoothstep(0.3, 0.7, nt(p.yx, 13.0));
	vec3 c = mix(g_dark, g_light, 0.22 + 0.55 * big + 0.2 * mid);
	c = mix(c, g_tip, 0.28 * smoothstep(0.55, 0.8, nt(p + 31.0, 23.0)));
	float edge = (nt(p, 1.9) - 0.5) * 0.10;
	c = mix(c, p1 * (0.82 + 0.3 * mid), smoothstep(0.63, 0.67, nt(p + 11.0, 14.0) + edge));
	return mix(c, p2 * (0.90 + 0.25 * big), smoothstep(0.65, 0.69, nt(p.yx + 47.0, 12.0) + edge));
}
"""

const GROUND := """
shader_type spatial;
#include "res://art/materials/common.gdshaderinc"
""" + MEADOW + """
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	vec3 c = meadow(p) * (0.86 + 0.28 * nt(p, 2.1));
	float far = smoothstep(25.0, 60.0, length(wp - CAMERA_POSITION_WORLD));
	c = mix(c * 0.82, mix(c, g_tip, 0.18), far);
	float pd = path_d(p);
	vec3 sand = path_col * (0.82 + 0.3 * nt(p, 1.3)) * (0.9 + 0.2 * nt(p, 5.0));
	vec2 cell = floor(p * 3.2), f = fract(p * 3.2) - 0.5;
	float peb = smoothstep(0.34, 0.26, length(f - (vec2(hash(cell), hash(cell + 4.0)) - 0.5) * 0.35)) * step(0.72, hash(cell + 9.0));
	sand = mix(sand, path_col * 1.12, peb * 0.6);
	c = mix(sand, c, smoothstep(0.72, 0.98, pd));
	float bd = bed_d(p);
	float rows = 0.5 + 0.5 * cos(p.x * 6.2832);
	vec3 soil = mix(vec3(0.10, 0.045, 0.035), vec3(0.22, 0.10, 0.065), rows) * (0.8 + 0.4 * nt(p, 0.9));
	c = mix(soil, c, smoothstep(-0.05, 0.1, bd + (nt(p, 1.7) - 0.5) * 0.3));
	if (bd < 0.0) { NORMAL = normalize((VIEW_MATRIX * vec4(sin(p.x * 6.2832) * 0.55, 1.0, 0.0, 0.0)).xyz); }
	ALBEDO = c; ROUGHNESS = 0.95; SPECULAR = 0.1;
}
"""

const GRASS := """
shader_type spatial;
render_mode cull_disabled;
#include "res://art/materials/common.gdshaderinc"
""" + MEADOW + """
varying vec3 base; varying float h; varying float sheen; varying float step_glow;
void vertex() {
	h = UV.y;
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// przez dywan przechodzi powolna fala: czułki wyciągają się i bledną, potem znowu zwijają
	float gust = nt(root.xz - vec2(TIME * 1.4, TIME * 0.6), 22.0);
	// ślad farmera: czułki zostają rozwinięte i jasne, przez ok. 10 s gasną
	step_glow = trail_soft(root.xz);
	sheen = max(smoothstep(0.5, 0.72, gust), step_glow);
	w.y += 0.05 * sheen * h;
	w.xz += vec2(sin(TIME * 1.3 + root.x * 2.0), cos(TIME * 1.1 + root.z * 2.0)) * 0.014 * h;
	vec3 push = player_push(root, 0.9);
	w += (push * 0.3 - vec3(0.0, 0.14, 0.0) * length(push)) * h;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	base = meadow(root.xz) * (0.88 + 0.24 * hash(root.xz));
}
void fragment() {
	float bead = UV.x;
	NORMAL = normalize(mix(normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), normalize(NORMAL), bead * 0.5));
	vec3 tip = mix(base * 1.1, mix(g_tip, base * 1.7, 0.45), 0.4 + 0.35 * sheen);
	tip = mix(tip, vec3(0.95, 1.0, 0.85), step_glow * 0.7);
	ALBEDO = mix(base * 0.72, tip, smoothstep(0.35, 0.8, h));
	BACKLIGHT = ALBEDO * 0.3;
	ROUGHNESS = 0.75; SPECULAR = 0.25;
	EMISSION = mix(g_light, g_tip, 0.5) * night * (0.01 + 0.10 * sheen) * smoothstep(0.6, 1.0, h) + g_tip * step_glow * (0.10 + 0.5 * night) * h;
}
"""

const SKY := """
shader_type sky;
uniform vec3 top; uniform vec3 mid; uniform vec3 low; uniform vec3 cloud; uniform vec3 cloud_dark; uniform vec3 sun_dir; uniform vec3 sun_col;
uniform float stars = 0.0;
uniform vec3 moon_col;
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 5; i++) { s += a * n(p); p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + 3.7; a *= 0.5; } return s; }
// kłębiasta chmura: zbiór kul z płaską podstawą, brzeg poszarpany szumem
vec2 puff(vec2 uv, vec2 id) {
	float best = 0.0, light = 0.0;
	vec2 e = (vec2(fbm(uv * 5.0 + 40.0), fbm(uv * 5.0 + 57.0)) - 0.5) * 0.34;
	for (int i = 0; i < 9; i++) {
		float fi = float(i);
		float x = (fi / 8.0 - 0.5) * 1.5;
		float r = (0.40 - 0.42 * x * x) * (0.65 + 0.6 * h(id + fi));
		vec2 c = vec2(x + (h(id + fi + 5.0) - 0.5) * 0.15, r * 0.72);
		vec2 d = uv + e - c;
		float m = smoothstep(r, r * 0.86, length(d));
		if (m > 0.0) { float l = clamp(0.55 + 0.75 * dot(d / r, normalize(vec2(0.45, 0.9))), 0.0, 1.0); light = mix(light, l, m); best = max(best, m); }
	}
	best *= smoothstep(-0.02, 0.05, uv.y + e.y * 0.35);
	return vec2(best, light * smoothstep(-0.05, 0.5, uv.y + 0.12));
}
// mały księżyc z kraterami, blady za dnia
vec3 moon(vec3 ed, vec3 col, vec3 dir, float r) {
	if (dot(ed, dir) < 0.9) { return col; }
	vec3 u = normalize(cross(vec3(0.0, 1.0, 0.0), dir)), v = cross(dir, u);
	vec2 q = vec2(dot(ed, u), dot(ed, v)) / r;
	float d = length(q), edge = 0.0016 / r;
	float z = sqrt(max(1.0 - d * d, 0.0));
	float lit = clamp(0.35 + 0.9 * dot(vec3(q, z), normalize(vec3(-0.5, 0.6, 0.55))), 0.0, 1.0);
	vec3 c = moon_col * mix(0.35, 1.05, lit) * (0.75 + 0.35 * n(q * 3.5 + 60.0));
	return mix(col, mix(c, col, mix(0.35, 0.04, stars) + 0.35 * (1.0 - lit) * (1.0 - stars)), smoothstep(1.0 + edge, 1.0 - edge, d));
}
void sky() {
	float y = EYEDIR.y;
	vec3 col = mix(low, mid, smoothstep(-0.02, 0.22, y));
	col = mix(col, top, smoothstep(0.12, 0.8, y));
	float s = max(dot(EYEDIR, normalize(sun_dir)), 0.0);
	col += sun_col * (pow(s, 8.0) * 0.16 + pow(s, 60.0) * 0.25) * (1.0 - stars);
	col = mix(col, sun_col * 1.6, smoothstep(0.9975, 0.998, s) * (1.0 - stars));
	vec2 st = EYEDIR.xz / (max(y, 0.0) + 0.35) * 60.0;
	col += vec3(1.0, 0.96, 0.86) * step(0.982, h(floor(st) + 500.0)) * smoothstep(0.3, 0.05, length(fract(st) - 0.5)) * smoothstep(0.02, 0.2, y) * stars;
	if (!AT_CUBEMAP_PASS) {
		col = moon(EYEDIR, col, normalize(vec3(-0.58, 0.40, -0.72)), 0.028);
		float az = atan(EYEDIR.x, EYEDIR.z) / 6.2832 + 0.5 + TIME * 0.0006;
		for (int l = 0; l < 2; l++) {
			float cnt = l == 0 ? 11.0 : 6.0;
			float u = az * cnt + float(l) * 0.37;
			vec2 id = vec2(mod(floor(u), cnt), float(l) * 7.0 + 2.0);
			float scale = l == 0 ? 4.4 : 2.7;
			float yy = (l == 0 ? 0.16 : 0.33) + (h(id + 2.0) - 0.5) * 0.13;
			if (h(id + 11.0) < 0.8) {
				vec2 uv = vec2((fract(u) - 0.5) / cnt * 6.2832 * scale, (y - yy) * scale) * (0.85 + 0.5 * h(id + 3.0));
				vec2 c = puff(uv, id);
				vec3 cc = mix(cloud_dark, cloud, c.y);
				col = mix(col, mix(cc, col, l == 0 ? 0.22 : 0.05), c.x);
			}
		}
	}
	COLOR = col;
}
"""

## Ścieżki (odcinki x0, z0, x1, z1) i grządka (środek, połowy boków); współrzędne świata.
const SEGS: Array[Vector4] = [Vector4(-4, 8, -1.5, 5), Vector4(-1.5, 5, -1.2, 1), Vector4(-1.2, 1, -0.6, -5), Vector4(-0.6, -5, 0, -12),
	Vector4(-1.4, 2, -5, 1.2), Vector4(-5, 1.2, -8.3, 1.4), Vector4(-8.3, 1.4, -11.2, 2.6), Vector4(-1.5, 5, 3, 5.6), Vector4(3, 5.6, 5, 5.2), Vector4(3, 5.6, 5, 5.2)]
const BED := Vector4(3.0, -1.0, 2.5, 3.0)
## Miejsca bez trawy i kwiatów: x, z, promień.
const CLEAR: Array[Vector3] = [Vector3(-4, 9.5, 2.6), Vector3(-8, -3.2, 3.0), Vector3(-6.4, -3.2, 2.6), Vector3(-9, -1.4, 2.2), Vector3(0, -14, 2.7), Vector3(8, 5, 3.2), Vector3(-12, 1.2, 1.3)]
## Uprawne pasy: prostokąt i kolejne [gatunek, wymieszane kolory].
const BANDS := [[Rect2(3.2, -13.5, 17.0, 8.6), [["shy", [0, 7, 6]], ["gyro", [1, 8, 5]], ["jelly", [2, 3, 0]], ["coil", [5, 1, 4]], ["plates", [3, 2, 7]]]],
	[Rect2(-26.0, -20.0, 10.0, 8.0), [["pipes", [6, 4, 2]], ["jelly", [5, 1, 7]], ["shy", [3, 8, 0]]]]]
const KINDS := ["jelly", "coil", "gyro", "plates", "pipes", "shy"]

var _night := false
var _main: Node3D
var _player: Node3D
var _env: Environment
var _dn: DayNight
var _cam: Camera3D
var _extra: Node3D
var _noise: Image
var _flora_sim: RefCounted
## Miejsca roślin: x, z, promień bez dywanu.
var _spots: Array[Vector3] = []
var _mode := ""
var _out := ""
var _walking := false
var _leaf0 := {}
var _ground0: Material


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_path = "user://test_farm_mood.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	var variants: PackedStringArray = ["B"]
	var only: PackedStringArray = ["1", "2", "3"]
	var top := false
	for arg in OS.get_cmdline_user_args():
		_night = _night or arg == "night"
		top = top or arg == "top"
		if arg == "gallery":
			_mode = "gallery"
		if arg.begins_with("walk="):
			_mode = "walk"
			_out = arg.get_slice("=", 1)
		if arg.begins_with("variants="):
			variants = arg.get_slice("=", 1).split(",")
		if arg.begins_with("shots="):
			only = arg.get_slice("=", 1).split(",")
	GameState.new_game(4242)
	GameState.time_of_day = 0.93 if _night else 0.4
	_main = MAIN.instantiate()
	# farmer do zdjęć: słucha sterowania bez przejmowania myszy (można w tym czasie pracować w innym oknie)
	var scr := GDScript.new()
	scr.source_code = "extends \"res://scripts/player/player.gd\"\nfunc is_mouse_captured() -> bool:\n\treturn true\nfunc capture_mouse() -> void:\n\tpass\n"
	scr.reload()
	_main.get_node("Player").set_script(scr)
	add_child(_main)
	await _frames(5)
	(_main.get_node("HUD") as CanvasLayer).visible = false
	_player = _main.get_node("Player") as Node3D
	_player.set("input_enabled", false)
	_dn = _main.get("day_night") as DayNight
	_dn.drive_clock = false
	_env = _dn._env
	# siatka budowania i podgląd celu nie należą do kadru
	for c in _player.find_children("*", "MeshInstance3D", true, false):
		if (c as Node3D).top_level:
			(c as MeshInstance3D).layers = 0
	_crops()
	_noise = (NOISE as Texture2D).get_image()
	_cam = Camera3D.new()
	_cam.fov = 60.0
	_cam.far = 1200.0
	add_child(_cam)
	# wariant 0 (obecna gra) musi iść pierwszy: szkice nie przywracają starych ustawień
	if _mode != "":
		_mood("B")
		if _mode == "gallery":
			await _gallery()
		else:
			await _walk()
		get_tree().quit()
		return
	for v in variants:
		_mood(v)
		if top:
			_cam.look_at_from_position(Vector3(0, 42, 0.1), Vector3.ZERO)
			await _shot("top", v)
			continue
		for s in only:
			_frame(s)
			await _shot(s, v)
	get_tree().quit()


func _shot(s: String, v: String) -> void:
	_cam.current = true
	await _frames(70)
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT % (s + "_" + v + ("_night" if _night else ""))))
	print("shot ", s, " ", v, " ", Engine.get_frames_per_second(), " kl/s")


func _frame(s: String) -> void:
	match s:
		"1":  # jak w grze: farmer wraca do domu
			_place(Vector3(-0.6, 0, 8.0), Vector3(-6.0, 0, -4.0))
			_cam.look_at_from_position(Vector3(2.0, 2.3, 11.8), Vector3(-4.4, 1.9, -3.0))
		"2":  # przez łany kwiatów na dom i wiatrak
			_place(Vector3(0.6, 0, -6.6), Vector3(-8, 0, -4))
			_cam.look_at_from_position(Vector3(11.5, 2.1, -11.2), Vector3(-7.5, 1.5, -5.6))
		"3":  # z góry: cała farma
			_place(Vector3(-1.3, 0, 2.5), Vector3(-1, 0, -10))
			_cam.look_at_from_position(Vector3(5.0, 7.5, 17.0), Vector3(-3.0, 0.5, -5.0))


func _place(at: Vector3, look: Vector3) -> void:
	_player.global_position = at
	_player.set("velocity", Vector3.ZERO)
	var d := Vector2(look.x - at.x, look.z - at.z).normalized()
	(_player.get_node("Visual") as Node3D).rotation.y = atan2(-d.x, -d.y)


func _crops() -> void:
	var farm := _main.get_node("Farm") as Farm
	var kinds := [&"voidberry", &"crystal_bloom", &"honeybell", &"moonpetal", &"mistbloom"]
	for i in 5:
		for j in 6:
			var data := PlantCatalog.get_plant(kinds[i])
			farm._spawn(data, Vector3(1 + i, 0, -3.5 + j), data.last_stage() - (1 if j == 2 else 0), 0, true)


# --- Wariant ------------------------------------------------------------------

func _mood(v: String) -> void:
	if _extra:
		_extra.free()
		_extra = null
	var terrain := _main.get_node("Valley/Hills/Terrain") as MeshInstance3D
	if _ground0 == null:
		_ground0 = terrain.material_override
	var sketch := v != "0"
	for c in _main.get_node("Valley").find_children("Cone*", "", true, false):
		if c is Node3D and not String(c.name) in ["Cone3", "Cone6"]:
			(c as Node3D).visible = not sketch
	(_main.get_node("Valley/ShrubScatter") as Node3D).visible = not sketch
	for c in _main.get_node("Valley/Bioluminescence").get_children():
		if c is MultiMeshInstance3D:
			(c as Node3D).visible = not sketch
	_dn.set_process(not sketch)
	if not sketch:
		terrain.material_override = _ground0
		return
	var m := MOODS[v] as Dictionary
	_extra = Node3D.new()
	add_child(_extra)
	ShaderGlobals.set_night(1.0 if _night else 0.0)
	_light(m, _main.get_node("Sun") as DirectionalLight3D)
	terrain.material_override = _meadow_mat(GROUND, m)
	_leaves(m)
	_sow(m)
	_carpet(m)
	_fence(m)
	_motes(m)
	if _night:
		_lamps(m)


func _light(m: Dictionary, sun: DirectionalLight3D) -> void:
	(_dn._vignette as Control).visible = false
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SKY
	sm.shader = sh
	var cols := {"top": m["top"], "mid": m["mid"], "low": m["low"], "cloud": m["cloud"], "cloud_dark": m["cloud_dark"]}
	if _night:
		# noc: ten sam układ barw, ale granat i fiolet; przy horyzoncie zostaje ciepła łuna
		cols = {"top": Color(0.05, 0.07, 0.20), "mid": Color(0.13, 0.15, 0.36), "low": (m["low"] as Color).lerp(Color(0.3, 0.22, 0.45), 0.72),
			"cloud": Color(0.32, 0.33, 0.56), "cloud_dark": Color(0.13, 0.14, 0.32)}
	for key: String in cols:
		sm.set_shader_parameter(key, _v(cols[key]))
	var dir: Vector3 = (m["sun_dir"] as Vector3).normalized() if not _night else Vector3(0.25, 0.42, -0.9).normalized()
	sm.set_shader_parameter("sun_dir", dir)
	sm.set_shader_parameter("sun_col", _v(m["sun"] if not _night else Color(0.95, 0.95, 1.0)))
	sm.set_shader_parameter("moon_col", _v(m["moon"]))
	sm.set_shader_parameter("stars", 1.0 if _night else 0.0)
	var sky := Sky.new()
	sky.sky_material = sm
	# jak w grze: odbicia nieba liczone po kawałku, mała kostka (ok. 1,8 ms mniej na GTX 1050)
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = m["amb"] if not _night else Color(0.24, 0.27, 0.52)
	_env.tonemap_exposure = 1.08 if not _night else 1.0
	_env.ambient_light_energy = float(m["amb_e"]) * 0.6 if not _night else 0.55
	_env.fog_enabled = true
	_env.fog_light_color = m["fog"] if not _night else Color(0.13, 0.14, 0.32)
	_env.fog_density = 0.0042
	_env.fog_sky_affect = 0.0
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 1.12
	_env.adjustment_contrast = 1.04
	_env.adjustment_color_correction = null
	_env.glow_intensity = 0.35 if not _night else 0.9
	_env.glow_bloom = 0.0
	_env.glow_hdr_threshold = 1.0
	_env.ssao_enabled = true
	_env.ssao_radius = 1.2
	_env.ssao_intensity = 1.6
	sun.light_color = m["sun"] if not _night else Color(0.62, 0.70, 1.0)
	sun.light_energy = float(m["sun_e"]) * 0.9 if not _night else 0.35
	sun.basis = Basis.looking_at(-dir)


func _v(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)


func _meadow_mat(code: String, m: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = code
	mat.shader = sh
	mat.set_shader_parameter("noise_tex", NOISE)
	for k: String in ["g_dark", "g_light", "g_tip", "p1", "p2"]:
		mat.set_shader_parameter(k, m[k])
	mat.set_shader_parameter("path_col", m["path"])
	mat.set_shader_parameter("segs", SEGS)
	mat.set_shader_parameter("bed", BED)
	return mat


## Korony drzew: te same gatunki, kolory z palety wariantu.
func _leaves(m: Dictionary) -> void:
	var pal: Array = m["leaf"]
	for n in _main.get_node("Valley").find_children("*", "GeometryInstance3D", true, false):
		var mats: Array = []
		var g := n as GeometryInstance3D
		mats.append(g.material_override)
		var mesh: Mesh = null
		if g is MeshInstance3D:
			mesh = (g as MeshInstance3D).mesh
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			mesh = (g as MultiMeshInstance3D).multimesh.mesh
		if mesh:
			for i in mesh.get_surface_count():
				mats.append(mesh.surface_get_material(i))
		for mat: Variant in mats:
			var sm := mat as ShaderMaterial
			if sm == null or sm.shader == null or not sm.shader.resource_path.ends_with("flora_leaf.gdshader"):
				continue
			if not _leaf0.has(sm):
				_leaf0[sm] = _leaf0.size()
			var pair: Array = pal[int(_leaf0[sm]) % pal.size()]
			sm.set_shader_parameter("color_a", pair[0])
			sm.set_shader_parameter("color_b", pair[1])
			sm.set_shader_parameter("vein", (pair[1] as Color).lightened(0.4))


# --- Kosmiczna flora --------------------------------------------------------------
func _nt(p: Vector2, meters: float) -> float:
	var w := _noise.get_width()
	var hh := _noise.get_height()
	return _noise.get_pixel(posmod(int(floorf(p.x / meters * w)), w), posmod(int(floorf(p.y / meters * hh)), hh)).r


func _path(p: Vector2) -> float:
	var d := 1e5
	for s in SEGS:
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(s.x, s.y), Vector2(s.z, s.w))))
	return d + (_nt(p, 9.0) - 0.5) * 1.3


func _bed(p: Vector2) -> float:
	return maxf(absf(p.x - BED.x) - BED.z, absf(p.y - BED.y) - BED.w)


func _open(p: Vector2, grow := 0.0) -> bool:
	for c in CLEAR:
		if Vector2(c.x, c.y).distance_to(p) < c.z + grow:
			return false
	return _bed(p) > 0.1 + grow and _path(p) > 0.82 + grow


## Dywan: gęste, niskie, mięsiste czułki jak aksamit; pogrubione ku górze, z zaokrąglonym czubkiem (bez kulek).
func _carpet(m: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 8:
		var a := k * 2.4
		var d := Vector3(cos(a), 0, sin(a))
		var o := d * 0.021 * sqrt(float(k)) * 1.35
		var hgt: float = [0.095, 0.07, 0.085, 0.055, 0.10, 0.065, 0.08, 0.05][k]
		var lean := d * 0.030 + Vector3(sin(k * 1.7), 0, cos(k * 2.3)) * 0.012
		# [wysokość, promień]
		var prof := [[0.0, 0.0065], [0.55, 0.0075], [0.90, 0.0095], [1.0, 0.0]]
		for i in 3:
			for j in 4:
				var idx: Array = [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]
				if i == 2:
					idx = [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i, j + 1)]
				for q: Vector2i in idx:
					var b := TAU * q.y / 4.0
					var e := Vector3(cos(b), 0, sin(b))
					var f: float = prof[q.x][0]
					st.set_uv(Vector2(1, f))
					st.set_normal((e + Vector3(0, 0.4 + 2.5 * maxf(f - 0.6, 0.0), 0)).normalized())
					st.add_vertex(o + lean * f * f + Vector3(0, hgt * f, 0) + e * float(prof[q.x][1]))
	st.index()
	var mesh := st.commit()
	mesh.surface_set_material(0, _meadow_mat(GRASS, m))
	# rośliny stoją na gołej ziemi, nie toną w dywanie
	var taken := {}
	for q: Vector3 in _spots:
		var reach := int(ceilf(q.z / 0.5))
		for i in range(-reach, reach + 1):
			for j in range(-reach, reach + 1):
				var key := Vector2i(int(floorf(q.x / 0.5)) + i, int(floorf(q.y / 0.5)) + j)
				if not taken.has(key):
					taken[key] = []
				(taken[key] as Array).append(q)
	var list: Array = []
	for i in 210000:
		var rr := 40.0 * pow(rng.randf(), 0.70)
		var a := rng.randf() * TAU
		var p := Vector2(cos(a) * rr, sin(a) * rr - 1.0)
		if _mode != "":
			p = Vector2(rng.randf_range(-17.0, 8.0), 19.0 - 20.0 * pow(rng.randf(), 1.7))
		if not _open(p):
			continue
		var hit := false
		for q: Vector3 in taken.get(Vector2i(int(floorf(p.x / 0.5)), int(floorf(p.y / 0.5))), []):
			if Vector2(q.x, q.y).distance_to(p) < q.z:
				hit = true
				break
		if hit:
			continue
		var s := rng.randf_range(0.8, 1.3) * (0.85 + 0.6 * smoothstep(0.4, 0.7, _nt(p, 5.0))) * (1.0 + 0.5 * smoothstep(12.0, 30.0, rr))
		s *= lerpf(0.65, 1.0, smoothstep(0.9, 1.8, minf(_path(p), _bed(p) + 0.7)))
		list.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(p.x, 0, p.y)))
	_multi(mesh, list)


## Sadzi florę: uprawne pasy, dzikie skupiska, poduszki przy ścieżce i olbrzymy. Kolory wymieszane w każdej grupie.
func _sow(m: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var cols: Array = m["flowers"]
	var lists := {}
	var tints := {}
	for k: String in Flora.KINDS:
		lists[k] = []
		tints[k] = []
	var put := func(kind: String, p: Vector2, s: float, c: int) -> void:
		(lists[kind] as Array).append(Transform3D((Basis(Vector3.RIGHT, rng.randf_range(-0.08, 0.08)) * Basis(Vector3.UP, rng.randf() * TAU)).scaled(Vector3.ONE * s), Vector3(p.x, 0, p.y)))
		(tints[kind] as Array).append(_vary(rng, cols[c % cols.size()]))
	if _mode == "gallery":
		for i in Flora.KINDS.size():
			var x := -10.0 + 1.9 * i
			for q: Array in [[0.0, 0.0, 1.25, 0], [-0.52, -0.42, 0.95, 2], [0.56, -0.36, 0.85, 5]]:
				put.call(Flora.KINDS[i], Vector2(x + q[0], 14.0 + q[1]), q[2], i + int(q[3]))
	elif _mode == "walk":
		for i in Flora.KINDS.size():
			for j in 7:
				var side := -1.0 if j % 2 else 1.0
				put.call(Flora.KINDS[i], Vector2(-10.0 + 1.9 * i + (j - 3) * 0.27, 14.0 + side * rng.randf_range(0.36, 0.5) - (0.5 if j == 3 else 0.0)), rng.randf_range(0.85, 1.2) * (0.7 if Flora.KINDS[i] == "pillow" else 1.0), rng.randi())
	else:
		for band: Array in BANDS:
			var r: Rect2 = band[0]
			var order: Array = band[1]
			var wide := r.size.y / order.size()
			for i in order.size():
				for j in 2:
					var x := r.position.x
					while x < r.end.x:
						x += rng.randf_range(0.45, 0.68)
						var p := Vector2(x, r.position.y + (i + 0.3 + 0.42 * j) * wide + rng.randf_range(-0.1, 0.1) + sin(x * 0.35) * 0.5)
						if _open(p, 0.15):
							var mix: Array = order[i][1]
							put.call(order[i][0], p, rng.randf_range(0.85, 1.2), int(mix[rng.randi() % mix.size()]))
		# dzikie skupiska: dwa gatunki i dwa, trzy kolory w kępie
		for c in 270:
			var center := Vector2.from_angle(rng.randf() * TAU) * (4.5 + 34.0 * sqrt(rng.randf()))
			var pair := [rng.randi(), rng.randi()]
			var tone := [rng.randi(), rng.randi(), rng.randi()]
			for i in rng.randi_range(4, 10):
				var p := center + Vector2.from_angle(rng.randf() * TAU) * 1.7 * pow(rng.randf(), 0.6)
				if _open(p, 0.1):
					put.call(KINDS[int(pair[0 if rng.randf() < 0.7 else 1]) % KINDS.size()], p, rng.randf_range(0.5, 1.2), int(tone[rng.randi() % 3]))
			for i in rng.randi_range(1, 3):
				var p := center + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.6, 2.2)
				if _open(p, 0.25):
					put.call("pillow", p, rng.randf_range(0.5, 1.4), rng.randi())
		for i in 700:
			var s: Vector4 = SEGS[rng.randi() % SEGS.size()]
			var p := Vector2(s.x, s.y).lerp(Vector2(s.z, s.w), rng.randf()) + Vector2(rng.randf_range(-1.6, 1.6), rng.randf_range(-1.6, 1.6))
			var pd := _path(p)
			if pd > 0.84 and pd < 1.05 and _open(p):
				put.call("pillow", p, rng.randf_range(0.25, 0.55), rng.randi())
		# olbrzymy: te same gatunki wielkości drzew
		for g: Array in [["jelly", -15.5, -7.0, 10.5, 0], ["gyro", 14.0, -19.0, 9.0, 1], ["shy", -20.0, 1.5, 7.5, 6], ["plates", 12.5, -24.0, 8.0, 5],
				["jelly", -9.0, -19.0, 7.5, 2], ["pipes", -12.0, -13.0, 4.0, 1], ["coil", -22.0, -10.0, 9.0, 8], ["gyro", -26.0, -3.0, 8.0, 0], ["plates", -19.0, 8.0, 7.0, 7],
				["coil", 22.0, -12.0, 8.0, 6], ["jelly", 24.0, -26.0, 13.0, 5], ["pipes", 15.0, 2.0, 4.0, 2], ["gyro", -32.0, -18.0, 12.0, 3], ["shy", 5.5, -22.0, 7.0, 2]]:
			(lists[g[0]] as Array).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * float(g[3])), Vector3(g[1], 0, g[2])))
			(tints[g[0]] as Array).append(_vary(rng, cols[int(g[4])]))
	_spots.clear()
	for k: String in lists:
		for t: Transform3D in lists[k]:
			var sc := t.basis.y.length()
			_spots.append(Vector3(t.origin.x, t.origin.z, minf(float({"pillow": 0.30, "pipes": 0.27}.get(k, 0.17)) * sc, 1.6)))
	_flora_sim = Flora.new()
	_flora_sim.plant(_extra, lists, tints, cols, m["stem"], m["core"])


## Zbliżenia: każdy gatunek w spokoju i dotknięty.
func _gallery() -> void:
	_player.visible = false
	_player.global_position = Vector3(30, 0, 30)
	_cam.fov = 34.0
	for i in Flora.KINDS.size():
		var k: String = Flora.KINDS[i]
		var x := -10.0 + 1.9 * i
		var low := k == "pillow"
		_cam.look_at_from_position(Vector3(x + 0.15, 0.85 if low else 1.0, 15.75 if low else 16.1), Vector3(x, 0.14 if low else 0.42, 13.85))
		_flora_sim.force(k, 0.0)
		await _shot("gal_%s_0" % k, "B")
		_flora_sim.force(k, 0.9)
		await _shot("gal_%s_1" % k, "B")
		_flora_sim.force(k, 0.0)


## Spacer między roślinami: kamera jedzie bokiem, klatki do katalogu _out.
func _walk() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	_place(Vector3(-13.0, 0, 14.0), Vector3(10, 0, 14.0))
	_cam.fov = 42.0
	_cam.current = true
	_player.set("input_enabled", true)
	var frame := 0
	await _frames(20)
	_walking = true
	Input.action_press("move_forward")
	while frame < 264:
		(_player.get_node("CameraPivot") as Node3D).rotation.y = -PI / 2
		_player.set("terrain_multiplier", 0.34)
		_player.global_position.z = lerpf(_player.global_position.z, 14.0, 0.2)
		if _player.global_position.x > 3.2:
			Input.action_release("move_forward")
		var x := clampf(_player.global_position.x, -11.0, 2.2) - 0.25
		_cam.look_at_from_position(Vector3(x - 0.5, 1.45, 17.7), Vector3(x, 0.55, 13.9))
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_jpg(_out.path_join("w_%04d.jpg" % frame), 0.92)
		frame += 1
	Input.action_release("move_forward")
	print("walk ", frame, " x=", _player.global_position.x)


func _process(delta: float) -> void:
	if _flora_sim and _walking:
		_flora_sim.step_touch(Vector2(_player.global_position.x, _player.global_position.z), delta)


func _vary(rng: RandomNumberGenerator, c: Color) -> Color:
	return Color.from_hsv(fposmod(c.h + rng.randf_range(-0.025, 0.025), 1.0), clampf(c.s * rng.randf_range(0.85, 1.05), 0, 1), clampf(c.v * rng.randf_range(0.9, 1.05), 0, 1)).srgb_to_linear()


func _multi(mesh: Mesh, list: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.set_meta("no_outline", true)
	_extra.add_child(mmi)


# --- Reszta kadru -------------------------------------------------------------------

func _mat(c: Color, rough := 0.8) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = rough
	return mat


## Ogrodzenie grządek: słupki z gry i dwie świetlne wiązki między nimi.
func _fence(m: Dictionary) -> void:
	var post := preload("res://art/models/buildings/fence_post_painted.glb")
	var beam := _mat(m["core"])
	beam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.albedo_color = (m["core"] as Color) * 1.3
	for run: Array in [[Vector2(0.1, -4.6), Vector2(5.9, -4.6)], [Vector2(5.9, -4.6), Vector2(5.9, 2.4)], [Vector2(5.9, 2.4), Vector2(0.1, 2.4)]]:
		var a: Vector2 = run[0]
		var b: Vector2 = run[1]
		var n := int(a.distance_to(b) / 2.2)
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			var node := post.instantiate() as Node3D
			node.position = Vector3(p.x, 0, p.y)
			_extra.add_child(node)
		for y: float in [0.45, 0.8]:
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.012
			cyl.bottom_radius = 0.012
			cyl.height = a.distance_to(b)
			cyl.material = beam
			var mi := MeshInstance3D.new()
			mi.mesh = cyl
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var d := Vector3(b.x - a.x, 0, b.y - a.y).normalized()
			mi.transform = Transform3D(Basis(Vector3.UP.cross(d).normalized(), d, Vector3.UP.cross(d).normalized().cross(d)), Vector3((a.x + b.x) * 0.5, y, (a.y + b.y) * 0.5))
			_extra.add_child(mi)


## Zarodniki: małe świetliste kulki unoszą się do góry.
func _motes(m: Dictionary) -> void:
	var cols: Array = m["flowers"]
	for k in 3:
		var p := CPUParticles3D.new()
		p.amount = 60
		p.lifetime = 11.0
		p.preprocess = 11.0
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(17, 0.8, 15)
		p.position = Vector3(-2, 0.8, -2)
		p.direction = Vector3(0.3, 1, 0.1)
		p.spread = 25.0
		p.gravity = Vector3.ZERO
		p.initial_velocity_min = 0.12
		p.initial_velocity_max = 0.4
		p.scale_amount_min = 0.4
		p.scale_amount_max = 1.3
		var q := SphereMesh.new()
		q.radius = 0.016
		q.height = 0.032
		q.radial_segments = 8
		q.rings = 4
		var mat := _mat((cols[k] as Color).lightened(0.6) * (1.0 if not _night else 1.8))
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		q.material = mat
		p.mesh = q
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_extra.add_child(p)


## Noc: światło dają same rośliny (olbrzymy i skupiska) oraz okno chatki.
func _lamps(m: Dictionary) -> void:
	var cols: Array = m["flowers"]
	for q: Array in [[Vector3(-15.5, 3.6, -7.0), m["core"], 12.0], [Vector3(-6.5, 2.2, 1.2), Color(1.0, 0.66, 0.32), 6.5], [Vector3(-2.2, 1.0, -1.5), cols[1], 5.0], [Vector3(3.0, 1.2, -1.0), m["core"], 6.0],
			[Vector3(2.4, 1.0, 8.2), cols[0], 5.0], [Vector3(-12.0, 1.6, -13.0), cols[4], 8.0], [Vector3(14.0, 4.5, -19.0), cols[1], 12.0], [Vector3(9.0, 1.2, -9.0), cols[3], 8.0]]:
		var l := OmniLight3D.new()
		l.light_color = q[1]
		l.light_energy = 1.4
		l.omni_range = q[2]
		l.position = q[0]
		_extra.add_child(l)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
