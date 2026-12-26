extends SceneTree
## Kontrakt shaderów (bez renderowania, więc działa headless):
## - parametry globalne są w Ustawieniach projektu (Shader Globals) i w art/materials/common.gdshaderinc,
## - żaden shader nie ma własnej kopii parametru globalnego (materiał trzymałby swoją wartość i np. noc
##   przestałaby w nim działać) ani kopii wspólnego szumu,
## - żaden skrypt nie ustawia parametru globalnego w materiale (set_shader_parameter na nim nic nie robi),
## - shader, który czyta noc albo wiatr, dołącza common.gdshaderinc.
## Kompilację shaderów sprawdzają dopiero zrzuty z oknem (tests/_tree_shots.tscn, _peaks_shots.tscn).
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_shaders.gd

const GLOBALS := {"night": "float", "wind_dir": "vec2", "wind_strength": "float", "player_pos": "vec3", "trail_tex": "sampler2D",
	"trail_rect": "vec4"}
## Parametry nowego wyglądu: zadeklarowane w look.gdshaderinc, ustawia je LandLook.
const LOOK_GLOBALS := {"look_up": "vec3", "look_down": "vec3", "look_rim": "vec3", "look_tint": "vec4", "look_dir": "vec3",
	"look_paint_tex": "sampler2D", "wave_color": "vec4", "wave_rings": "mat4"}
const LOOK_INCLUDE := "res://art/materials/look.gdshaderinc"
const INCLUDE := "res://art/materials/common.gdshaderinc"
## Funkcje ze wspólnego pliku, których nie wolno kopiować (inne warianty, np. hash_cell w peaks_floor, są w porządku).
const SHARED_FUNCS := ["float hash1(float", "float hash(vec2", "float hash3(vec3", "float noise(vec2", "float noise3(vec3"]

var _failures := 0


func _initialize() -> void:
	for name: String in GLOBALS:
		var key := "shader_globals/" + name
		_check(ProjectSettings.has_setting(key), "parametr globalny %s w Ustawieniach projektu" % name)
		if ProjectSettings.has_setting(key):
			_check(str((ProjectSettings.get_setting(key) as Dictionary).get("type")) == GLOBALS[name], "%s ma typ %s" % [name, GLOBALS[name]])
	var inc := FileAccess.get_file_as_string(INCLUDE)
	for name: String in GLOBALS:
		_check(inc.contains("global uniform %s %s;" % [GLOBALS[name], name]), "common.gdshaderinc deklaruje %s" % name)

	var look := FileAccess.get_file_as_string(LOOK_INCLUDE)
	for name: String in LOOK_GLOBALS:
		var setting: Dictionary = ProjectSettings.get_setting("shader_globals/" + name, {})
		_check(setting.get("type") == LOOK_GLOBALS[name] and look.contains("global uniform %s %s" % [LOOK_GLOBALS[name], name]),
			"parametr nowego wyglądu %s w projekcie i w look.gdshaderinc" % name)

	var names := "|".join(GLOBALS.keys() + LOOK_GLOBALS.keys())
	var local_param := RegEx.create_from_string("(?m)^\\s*(global\\s+)?uniform\\s+\\w+\\s+(%s)\\b" % names)
	var uses := RegEx.create_from_string("\\b(%s|trail|trail_soft|trail_map|player_push)\\b" % "|".join(GLOBALS.keys()))
	var shaders := _files("res://art/materials", ["gdshader"])
	_check(shaders.size() > 20, "znaleziono shadery (%d)" % shaders.size())
	var bad_param := []
	var bad_copy := []
	var no_include := []
	for path in shaders:
		var raw := FileAccess.get_file_as_string(path)
		var code := _strip_comments(raw)
		if local_param.search(code):
			bad_param.append(path.get_file())
		for f: String in SHARED_FUNCS:
			if code.contains(f):
				bad_copy.append("%s (%s)" % [path.get_file(), f])
		if uses.search(code) and not raw.contains("#include \"%s\"" % INCLUDE):
			no_include.append(path.get_file())
	_check(bad_param.is_empty(), "shadery bez własnej kopii parametrów globalnych %s" % [bad_param])
	_check(bad_copy.is_empty(), "shadery bez kopii wspólnego szumu %s" % [bad_copy])
	_check(no_include.is_empty(), "shadery z nocą / wiatrem dołączają common.gdshaderinc %s" % [no_include])

	# Shadery w kodzie (Shader.new() + code) i ustawianie parametrów globalnych w materiałach.
	var set_global := RegEx.create_from_string("set_shader_parameter\\(\\s*&?\"(%s)\"" % names)
	var bad_script := []
	for path in _files("res://scripts", ["gd"]) + _files("res://tests", ["gd"]):
		if path.ends_with("test_shaders.gd"):
			continue
		var text := FileAccess.get_file_as_string(path)
		if set_global.search(text):
			bad_script.append("%s (set_shader_parameter)" % path.get_file())
		if text.contains("shader_type") and local_param.search(text):
			bad_script.append("%s (uniform)" % path.get_file())
		for f: String in SHARED_FUNCS:
			if text.contains(f):
				bad_script.append("%s (%s)" % [path.get_file(), f])
	_check(bad_script.is_empty(), "skrypty bez własnych kopii i bez ustawiania parametrów globalnych w materiałach %s" % [bad_script])

	ShaderGlobals.set_night(0.75)
	_check(is_equal_approx(ShaderGlobals.night, 0.75), "ShaderGlobals pamięta noc")
	ShaderGlobals.set_wind_dir(Vector2(3.0, 4.0))
	_check(ShaderGlobals.wind_dir.is_equal_approx(Vector2(0.6, 0.8)), "kierunek wiatru znormalizowany")
	ShaderGlobals.set_wind_dir(Vector2.ZERO)
	_check(ShaderGlobals.wind_dir == Vector2.RIGHT, "zerowy wiatr = domyślny +X")
	ShaderGlobals.set_night(0.0)

	# Odciski stóp: krzywe owale, każdy inny, lewa i prawa stopa, gasną w ok. 10 s; okno wyrównane do pikseli.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var left := TrailMap.make_print(rng, Vector2.ZERO, Vector2(0, -1), -1.0)
	var right := TrailMap.make_print(rng, Vector2.ZERO, Vector2(0, -1), 1.0)
	_check(left.center.x * right.center.x < 0.0, "TrailMap: lewa i prawa stopa po dwóch stronach drogi")
	_check(left.rim != right.rim, "TrailMap: każdy odcisk ma inny kształt")
	var uneven := 0.0
	for i in TrailMap.RIM / 2:
		uneven = maxf(uneven, absf(left.rim[i].length() - left.rim[i + TrailMap.RIM / 2].length()))
	_check(uneven > 0.015, "TrailMap: owal nieregularny (%.3f m)" % uneven)
	_check(is_equal_approx(TrailMap.FADE_SECONDS, 10.0) and TrailMap.freshness(0.0) == 1.0 and TrailMap.freshness(10.0) == 0.0
		and TrailMap.freshness(8.0) < TrailMap.freshness(4.0), "TrailMap: odcisk gaśnie w 10 s")
	var o := TrailMap.window_origin(Vector2(12.34, -56.78))
	var in_window := Rect2(o, Vector2.ONE * TrailMap.SIZE).has_point(Vector2(12.34, -56.78))
	_check(in_window and (o * TrailMap.RES / TrailMap.SIZE).is_equal_approx((o * TrailMap.RES / TrailMap.SIZE).round()),
		"TrailMap: okno wokół gracza, całe piksele")

	if _failures == 0:
		print("TESTY OK")
	else:
		printerr("TESTY: %d błędów" % _failures)
	quit(1 if _failures > 0 else 0)


## Pliki z danymi rozszerzeniami (rekurencyjnie, bez katalogów ukrytych).
func _files(dir: String, exts: Array) -> PackedStringArray:
	var out := PackedStringArray()
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.get_extension() in exts:
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		if not sub.begins_with("."):
			out.append_array(_files(dir.path_join(sub), exts))
	return out


## Bez komentarzy "//" (linie #include zostają w całości, bo ścieżka "res://" też ma "//").
func _strip_comments(code: String) -> String:
	var lines := PackedStringArray()
	for line in code.split("\n"):
		var i := -1 if line.strip_edges().begins_with("#include") else line.find("//")
		lines.append(line.substr(0, i) if i >= 0 else line)
	return "\n".join(lines)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		printerr("  FAIL ", label)
