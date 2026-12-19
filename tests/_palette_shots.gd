extends Node
## Szkice palety dnia: te same kadry z gry w kilku wariantach kolorów (bardziej nasycone, bajkowe).
## Warianty: 0 = wygląd sprzed gradacji (DayNight.storybook = false), G = gra (gradacja ColorGrade),
## A/B/C = szkice (C wybrany i wstawiony do gry jako ColorGrade), P1..P9 = próby pojedynczych dźwigni.
## Szkic podmienia w locie dzień DayNight (niebo, mgła, słońce, światło otoczenia), a po DayNight.apply()
## gradację Environment (nasycenie, kontrast, LUT 3D, bloom), kształt nieba i winietę; DayNight na czas
## kadrów nie odświeża się sam, więc nastawy zostają.
## Uruchom (z oknem):
##   Godot_v4.7.2-stable_win64.exe --path . --windowed --resolution 1920x1080 res://tests/_palette_shots.tscn
## Argumenty po "--": locs=base,meadow,forest,marsh (domyślnie wszystkie), variants=0,C,G (2..4 warianty),
## wait=60 (klatki po zmianie wariantu), t=0.93 (wszystkie kadry o tej porze; pliki z dopiskiem _t93).
## Wynik: art/source/sketches/palette_<kadr>_<wariant>.png i zestawienia palette_sheet_<kadr>.png (2x2).

const MAIN := preload("res://scenes/main.tscn")
const MEADOW := preload("res://scenes/levels/expedition_meadow.tscn")
const FOREST := preload("res://scenes/levels/expedition_mushroom.tscn")
const MARSH := preload("res://scenes/levels/expedition_marsh.tscn")
const OUT := "res://art/source/sketches/palette_%s_%s.png"
const SHEET := "res://art/source/sketches/palette_sheet_%s.png"
const LUMA := Vector3(0.2126, 0.7152, 0.0722)
const WARM_SUN := Color(1.0, 0.84, 0.6)

## Warianty. sky_sat/fog_sat: mnożnik nasycenia nieba i mgły; fog_to_sky: odcień mgły w stronę nieba
## (dal przejmuje kolor nieba, jak w malowanych tłach); fog_mul: gęstość mgły; ambient_mul/energy_mul:
## mniej światła z nieba, więcej słońca = wyraźniejszy podział światło/cień; sun_warm: cieplejsze słońce;
## sat/contrast: korekta Environment; lut: vib (vibrance: słabo nasycone kolory dostają więcej),
## split (chłodne indygo w cieniach, ciepłe złoto w światłach), curve (łagodna krzywa S);
## bloom/thr: poświata jasnych miejsc; vignette: siła winiety.
const VARIANTS := {
	"0": {},
	"G": {},
	"A": {"sky_sat": 1.2, "fog_sat": 1.2, "fog_to_sky": 0.15, "fog_mul": 0.65, "energy_mul": 1.1,
		"sun_warm": 0.15, "sat": 1.22, "contrast": 1.07, "lut": {"vib": 0.35, "greens": 0.5, "curve": 0.12, "lift": 0.03}},
	"B": {"sky_lin": true, "top_hue": [0.6, 0.7], "sky_sat": 1.3, "sky_v": 0.95, "hor_hue": [0.09, 0.75], "hor_sat": 0.5, "hor_v": 1.06,
		"sky_curve": 5.0, "sky_mid": 0.55,
		"fog_sat": 1.3, "fog_to_sky": 0.45, "fog_mul": 0.55, "ambient_mul": 0.88, "energy_mul": 1.2, "sun_warm": 0.35,
		"sat": 1.25, "contrast": 1.1, "lut": {"vib": 0.45, "split": 1.0, "greens": 0.7, "curve": 0.16, "lift": 0.06},
		"bloom": 0.04, "thr": 0.9, "glow": 0.9, "vignette": 0.25},
	"C": {"sky_lin": true, "top_hue": [0.6, 0.9], "sky_sat": 1.5, "sky_v": 0.9, "hor_hue": [0.09, 0.85], "hor_sat": 0.55, "hor_v": 1.08,
		"sky_curve": 6.0, "sky_mid": 0.45,
		"fog_sat": 1.5, "fog_to_sky": 0.6, "fog_mul": 0.45, "ambient_mul": 0.8, "energy_mul": 1.3, "sun_warm": 0.5,
		"sat": 1.35, "contrast": 1.13, "lut": {"vib": 0.6, "split": 1.6, "greens": 0.9, "curve": 0.22, "lift": 0.08},
		"bloom": 0.07, "thr": 0.85, "glow": 1.0, "vignette": 0.35},
}
const LABELS := {"0": "przed", "G": "gra", "A": "A: soczysty", "B": "B: bajka", "C": "C: mocna bajka (szkic)"}
## Próby pojedynczych dźwigni (variants=0,P1,P2,P3 itd.).
const PROBES := {
	"P1": {"sky_lin": true},
	"P2": {"sky_lin": true, "fog_mul": 0.6, "fog_sat": 1.3},
	"P3": {"sky_lin": true, "fog_mul": 0.6, "fog_sat": 1.3, "ambient_mul": 1.25},
	"P4": {"tonemap": Environment.TONE_MAPPER_AGX, "exposure": 1.1},
	"P5": {"tonemap": Environment.TONE_MAPPER_ACES, "exposure": 0.9},
	"P6": {"ambient_mul": 0.7, "energy_mul": 1.25},
	"P7": {"tonemap": Environment.TONE_MAPPER_LINEAR},
	"P8": {"sky_lin": true, "fog_off": true},
	"P9": {"sky_lin": true, "top_hue": [0.6, 0.7], "sky_sat": 1.3, "hor_hue": [0.09, 0.75], "hor_sat": 0.5, "fog_off": true},
}
const SHADOW_TINT := Vector3(-0.035, -0.012, 0.07)
const LIGHT_TINT := Vector3(0.05, 0.022, -0.045)
const LIFT_COLOR := Vector3(0.45, 0.4, 1.0)
const ENV_KEYS := ["fog_enabled", "fog_sky_affect", "tonemap_mode", "tonemap_exposure", "adjustment_enabled", "adjustment_saturation", "adjustment_contrast",
	"adjustment_brightness", "adjustment_color_correction", "glow_bloom", "glow_hdr_threshold"]

var _variants: PackedStringArray = ["0", "C", "G"]
var _player: Node3D
var _dn: DayNight
var _env: Environment
var _day0: Dictionary
var _env0 := {}
var _vignette: ColorRect
var _luts := {}
## Klatki po zmianie wariantu (więcej = pewniejszy pomiar kl./s).
var _wait := 30
## Pora doby dla wszystkich kadrów (< 0: pora z kadru).
var _t := -1.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_path = "user://test_palette_shots.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	var locs := "base,meadow,forest,marsh"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("locs="):
			locs = arg.get_slice("=", 1)
		if arg.begins_with("t="):
			_t = float(arg.get_slice("=", 1))
		if arg.begins_with("wait="):
			_wait = int(arg.get_slice("=", 1))
		if arg.begins_with("variants="):
			_variants = arg.get_slice("=", 1).split(",")
	_build_vignette()
	for v in _variants:
		var lut: Dictionary = _def(v).get("lut", {})
		if not lut.is_empty():
			_luts[v] = _make_lut(lut)
	if "base" in locs:
		await _base()
	if "meadow" in locs:
		await _meadow()
	if "forest" in locs:
		await _forest()
	if "marsh" in locs:
		await _marsh()
	get_tree().quit()


func _attach(root: Node, player: Node3D, dn: DayNight) -> void:
	_player = player
	_dn = dn
	_dn.drive_clock = false
	_env = _dn._env
	_day0 = _dn._day.duplicate()
	_dn.set_process(false)
	_env0.clear()
	for k: String in ENV_KEYS:
		_env0[k] = _env.get(k)
	var hud := root.get_node_or_null("HUD") as CanvasLayer
	if hud:
		hud.visible = false
	if "input_enabled" in player:
		player.set("input_enabled", false)


## Jeden kadr we wszystkich wariantach, potem zestawienie 2x2.
func _shots(name: String, at: Vector3, look: Vector3, t: float, pitch := -6.0) -> void:
	if _t >= 0.0:
		t = _t
		name += "_t%02d" % roundi(_t * 100.0)
	GameState.time_of_day = t
	var paths: Array[String] = []
	for v in _variants:
		_place(at, look, pitch)
		_apply_day(v)
		_dn.apply(t)
		_apply_env(v)
		await _frames(maxi(90, _wait) if paths.is_empty() else _wait)
		var path := ProjectSettings.globalize_path(OUT % [name, v])
		get_viewport().get_texture().get_image().save_png(path)
		paths.append(path)
		print("shot %s_%s · %d kl./s" % [name, v, Engine.get_frames_per_second()])
		if OS.get_cmdline_user_args().has("debug"):
			var sm := _dn._sky_mat
			print("  sky top=%s hor=%s shape=%s" % [sm.get_shader_parameter("top_color"), sm.get_shader_parameter("horizon_color"), sm.get_shader_parameter("sky_shape")])
			print("  fog=%s dens=%.4f amb=%.2f sun=%s e=%.2f glow=%.2f" % [_env.fog_light_color, _env.fog_density, _env.ambient_light_energy, _dn._sun.light_color, _dn._sun.light_energy, _env.glow_intensity])
			var lut := _env.adjustment_color_correction as ImageTexture3D
			print("  adj=%s sat=%.2f con=%.2f lut=%s bloom=%.2f thr=%.2f exp=%.2f tm=%d" % [_env.adjustment_enabled, _env.adjustment_saturation, _env.adjustment_contrast, lut.get_width() if lut else 0, _env.glow_bloom, _env.glow_hdr_threshold, _env.tonemap_exposure, _env.tonemap_mode])
	_apply_day("G")
	_dn.apply(t)
	if paths.size() >= 2:
		await _sheet(name, paths)


func _place(at: Vector3, look: Vector3, pitch: float) -> void:
	_player.global_position = at
	if "velocity" in _player:
		_player.set("velocity", Vector3.ZERO)
	var dir := Vector2(look.x - at.x, look.z - at.z).normalized()
	var yaw := atan2(-dir.x, -dir.y)
	(_player.get_node("CameraPivot") as Node3D).rotation.y = yaw
	(_player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(pitch)
	var vis := _player.get_node_or_null("Visual") as Node3D
	if vis:
		vis.rotation.y = yaw


## Część wariantu przed DayNight.apply(): dzień (niebo, mgła, słońce, światło otoczenia).
func _apply_day(v: String) -> void:
	for k: String in _env0:
		_env.set(k, _env0[k])
	_dn._day = _day0.duplicate()
	_dn.storybook = v == "G"
	_dn._graded = {}
	_vignette.visible = false
	var d := _def(v)
	if d.is_empty():
		return
	var day := _day0.duplicate()
	var sky_sat: float = d.get("sky_sat", 1.0)
	var top := _sat(day["top"], sky_sat, d.get("sky_v", 1.0))
	# las pod kapeluszami zostaje fioletowy: bez przesuwania odcienia nieba
	var hue_ok := _dn.canopy <= 0.0
	if hue_ok and d.has("top_hue"):
		var th: Array = d["top_hue"]
		top = Color.from_hsv(_hue_lerp(top.h, th[0], th[1]), top.s, top.v)
	var horizon := _sat(day["horizon"], sky_sat * float(d.get("hor_sat", 1.0)), d.get("hor_v", 1.0))
	if hue_ok and d.has("hor_hue"):
		var hh: Array = d["hor_hue"]
		horizon = Color.from_hsv(_hue_lerp(horizon.h, hh[0], hh[1]), horizon.s, horizon.v)
	var ground := _sat(day["ground"], sky_sat)
	# dal przejmuje kolor nieba: mgła w stronę jasnego błękitu nad horyzontem (mieszanie RGB, bez wędrówki odcienia)
	var sky_mid := top.lerp(Color(0.8, 0.9, 1.0), d.get("sky_mid", 0.4))
	var fog := _sat((day["fog"] as Color).lerp(sky_mid, d.get("fog_to_sky", 0.0)), d.get("fog_sat", 1.0))
	day["fog"] = fog
	# Shader nieba DayNight bierze kolory jak liniowe; kolory ze sceny są w sRGB (jak w edytorze).
	if d.get("sky_lin", false):
		top = top.srgb_to_linear()
		horizon = horizon.srgb_to_linear()
		ground = ground.srgb_to_linear()
	day["top"] = top
	day["horizon"] = horizon
	day["ground"] = ground
	day["fog_density"] = float(day["fog_density"]) * float(d.get("fog_mul", 1.0))
	# pod kapeluszami lasu (canopy) i tak jest ciemno: nie zabieramy światła z nieba
	if _dn.canopy <= 0.0:
		day["ambient"] = float(day["ambient"]) * float(d.get("ambient_mul", 1.0))
	day["energy"] = float(day["energy"]) * float(d.get("energy_mul", 1.0))
	day["light"] = (day["light"] as Color).lerp(WARM_SUN, d.get("sun_warm", 0.0))
	if d.has("glow"):
		day["glow"] = d["glow"]
	_dn._day = day


## Część wariantu po DayNight.apply(): Environment, kształt nieba, winieta.
func _apply_env(v: String) -> void:
	var d := _def(v)
	if d.is_empty():
		return
	var open_sky := _dn.canopy <= 0.0
	_dn._sky_mat.set_shader_parameter("sky_shape", 1.0 if open_sky and d.get("sky_curve", 0.0) > 0.0 else 0.0)
	if d.get("fog_off", false):
		_env.fog_enabled = false
	if d.has("sky_affect"):
		_env.fog_sky_affect = d["sky_affect"]
	if d.has("tonemap"):
		_env.tonemap_mode = d["tonemap"]
	_env.tonemap_exposure = d.get("exposure", 1.0)
	_env.adjustment_enabled = d.has("sat") or d.has("contrast") or d.has("lut")
	_env.adjustment_saturation = d.get("sat", 1.0)
	_env.adjustment_contrast = d.get("contrast", 1.0)
	if _luts.has(v):
		_env.adjustment_color_correction = _luts[v]
	_env.glow_bloom = d.get("bloom", 0.0)
	_env.glow_hdr_threshold = d.get("thr", 1.0)
	if d.get("vignette", 0.0) > 0.0:
		_vignette.visible = true
		(_vignette.material as ShaderMaterial).set_shader_parameter("amount", d["vignette"])


func _def(v: String) -> Dictionary:
	return VARIANTS[v] if VARIANTS.has(v) else PROBES[v]


func _sat(c: Color, k: float, vk := 1.0) -> Color:
	return Color.from_hsv(c.h, clampf(c.s * k, 0.0, 1.0), clampf(c.v * vk, 0.0, 1.0))


func _hue_lerp(a: float, b: float, k: float) -> float:
	var d := fposmod(b - a + 0.5, 1.0) - 0.5
	return fposmod(a + d * k, 1.0)


## LUT 3D 33^3 do Environment.adjustment_color_correction (r -> x, g -> y, b -> warstwa).
func _make_lut(p: Dictionary) -> ImageTexture3D:
	var n := 33
	var imgs: Array[Image] = []
	for b in n:
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for g in n:
			for r in n:
				var c := _grade(Vector3(r, g, b) / float(n - 1), p)
				img.set_pixel(r, g, Color(c.x, c.y, c.z))
		imgs.append(img)
	var tex := ImageTexture3D.new()
	tex.create(Image.FORMAT_RGBA8, n, n, n, false, imgs)
	return tex


func _grade(c: Vector3, p: Dictionary) -> Vector3:
	var vib: float = p.get("vib", 0.0)
	var split: float = p.get("split", 0.0)
	var curve: float = p.get("curve", 0.0)
	var greens: float = p.get("greens", 0.0)
	# zielenie (trawa, liście): więcej nasycenia i trochę ciemniej, żeby mięta stała się soczystą zielenią
	if greens > 0.0:
		var hc := Color(c.x, c.y, c.z)
		var wg := smoothstep(0.17, 0.25, hc.h) * (1.0 - smoothstep(0.42, 0.5, hc.h)) * smoothstep(0.04, 0.15, hc.s)
		if wg > 0.0:
			# trochę w stronę szmaragdu (od limonki), więcej nasycenia, ciemniej
			hc = Color.from_hsv(hc.h + 0.025 * greens * wg, clampf(hc.s * (1.0 + 0.3 * greens * wg), 0.0, 1.0), hc.v * (1.0 - 0.14 * greens * wg))
			c = Vector3(hc.r, hc.g, hc.b)
	var lum := c.dot(LUMA)
	var s := maxf(c.x, maxf(c.y, c.z)) - minf(c.x, minf(c.y, c.z))
	# vibrance: kolory blade dostają więcej nasycenia niż już mocne (mniej przepaleń)
	var grey := Vector3(lum, lum, lum)
	c = grey + (c - grey) * (1.0 + vib * (1.0 - s))
	# tonowanie: cienie w stronę indygo, światła w stronę ciepłego złota, jasność zostaje
	var ws := 1.0 - smoothstep(0.0, 0.55, lum)
	var wh := smoothstep(0.45, 1.0, lum)
	var tint := (SHADOW_TINT * ws + LIGHT_TINT * wh) * split
	c += tint - Vector3.ONE * tint.dot(LUMA)
	# lift: cienie uniesione w stronę indygo (malowany cień nigdy nie jest czarny)
	var lift: float = p.get("lift", 0.0)
	if lift > 0.0:
		var l0 := c.dot(LUMA)
		c += LIFT_COLOR * lift * pow(1.0 - clampf(l0, 0.0, 1.0), 3.0)
	# łagodna krzywa S na jasności
	if curve > 0.0:
		var l2 := c.dot(LUMA)
		var lc := lerpf(l2, smoothstep(0.0, 1.0, l2), curve)
		c += Vector3.ONE * (lc - l2)
	return c.clamp(Vector3.ZERO, Vector3.ONE)


func _build_vignette() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_vignette = ColorRect.new()
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float amount = 0.3;
uniform vec3 tint : source_color = vec3(0.16, 0.1, 0.32);
void fragment() {
	vec2 d = UV - 0.5;
	d.x *= 1.25;
	COLOR = vec4(tint, smoothstep(0.32, 0.85, length(d)) * amount);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_vignette.material = mat
	_vignette.visible = false
	layer.add_child(_vignette)


## Zestawienie 2x2 z podpisami (zrzut z okna, więc ten sam rozmiar co kadry).
func _sheet(name: String, paths: Array[String]) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var size := get_viewport().get_visible_rect().size
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.07)
	bg.size = size
	layer.add_child(bg)
	var half := size * 0.5
	var ls := LabelSettings.new()
	ls.font_size = int(size.y / 30.0)
	ls.outline_size = 8
	ls.outline_color = Color(0, 0, 0, 0.85)
	for i in paths.size():
		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(Image.load_from_file(paths[i]))
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.position = Vector2(i % 2, i / 2) * half
		tr.size = half - Vector2(2, 2)
		layer.add_child(tr)
		var lb := Label.new()
		lb.text = LABELS.get(_variants[i], _variants[i])
		lb.label_settings = ls
		lb.position = tr.position + Vector2(14, 8)
		layer.add_child(lb)
	await _frames(4)
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(SHEET % name))
	layer.queue_free()
	await _frames(2)


func _base() -> void:
	GameState.new_game(2024)
	var m := MAIN.instantiate()
	add_child(m)
	await _frames(5)
	_attach(m, m.get_node("Player") as Node3D, m.get("day_night") as DayNight)
	var hut := (m.get_node("Valley/Hut") as Node3D).global_position
	var p := _player.global_position
	var out := Vector3(p.x - hut.x, 0, p.z - hut.z).normalized()
	await _shots("1_base", hut + out * 14.0, hut, 0.38)
	await _shots("2_base_out", p + out * 10.0, p + out * 60.0, 0.4)
	m.queue_free()
	await _frames(5)


func _meadow() -> void:
	GameState.new_game(2024)
	GameState.start_run({}, {"biome": &"meadow"})
	var md := MEADOW.instantiate()
	md.set("return_scene", "")
	add_child(md)
	await _frames(5)
	if md.get("director"):
		(md.get("director") as Object).set("enabled", false)
	_attach(md, md.get_node("Player") as Node3D, md.get("day_night") as DayNight)
	var p := _player.global_position + Vector3(0, 0.3, 0)
	await _shots("3_meadow", p, p + Vector3(30, 0, -60), 0.42)
	md.queue_free()
	await _frames(5)


func _forest() -> void:
	GameState.new_game(777)
	GameState.start_run({}, {"biome": &"mushroom"})
	var f := FOREST.instantiate()
	f.set("return_scene", "")
	add_child(f)
	await _frames(5)
	if f.get("director"):
		(f.get("director") as Object).set("enabled", false)
	_attach(f, f.get_node("Player") as Node3D, f.get("day_night") as DayNight)
	var terr := f.get_node("Level/Terrain") as ForestTerrain
	var d := Vector2(terr.pad_center).normalized() if Vector2(terr.pad_center).length() > 1.0 else Vector2(1, 0)
	# z brzegu lądowiska w głąb lasu, kamera lekko w górę (kapelusze nad głową)
	var c := Vector2(terr.pad_center) - d * 12.0
	var p := terr.surface_point(c.x, c.y) + Vector3(0, 0.3, 0)
	await _shots("4_forest", p, p + Vector3(-d.x, 0, -d.y) * 30.0, 0.45, 6.0)
	f.queue_free()
	await _frames(5)


func _marsh() -> void:
	GameState.new_game(4242)
	GameState.start_run({}, {"biome": &"marsh"})
	var mm := MARSH.instantiate()
	mm.set("return_scene", "")
	add_child(mm)
	await _frames(5)
	if mm.get("director"):
		(mm.get("director") as Object).set("enabled", false)
	_attach(mm, mm.get_node("Player") as Node3D, mm.get("day_night") as DayNight)
	var terrain := mm.get_node("Level/Terrain") as MarshTerrain
	var main: PackedVector2Array = terrain.channels[0]["points"]
	var pad := terrain.pad_center
	var near := main[0]
	for q in main:
		if q.distance_to(pad) < near.distance_to(pad):
			near = q
	var dir := (near - pad).normalized()
	var at2 := near - dir * 5.0
	var at := terrain.floor_point(at2.x, at2.y) + Vector3(0, 0.3, 0)
	var look := near + Vector2(-dir.y, dir.x) * 25.0
	await _shots("5_marsh", at, Vector3(look.x, 0, look.y), 0.42)
	mm.queue_free()
	await _frames(5)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
