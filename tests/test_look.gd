extends Node
## @slow
## Przełącznik wyglądu krain (LandLook). Pilnuje, żeby krainy ze starym wyglądem nie zmieniły się ani trochę:
## niebo, mgła, światło i ekran o ośmiu porach doby mają te same wartości co przed przeróbką
## (tests/look_baseline.json, zapisane z kodu z commitu 214b386).
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_look.tscn
## Zapis nowego wzorca (tylko po świadomej zmianie starego wyglądu): dopisz na końcu "-- dump".

const BASELINE := "res://tests/look_baseline.json"
const SEED := 4242
const TIMES := [0.0, 0.21, 0.25, 0.3, 0.45, 0.6, 0.75, 0.93]
const LANDS := {
	"farm": ["res://scenes/main.tscn", {}],
	"meadow": ["res://scenes/levels/expedition_meadow.tscn", {}],
	"meadow_2": ["res://scenes/levels/expedition_meadow.tscn", {"mist": 1.0}],
	"mushroom": ["res://scenes/levels/expedition_mushroom.tscn", {"canopy": 1.0}],
	"peaks": ["res://scenes/levels/expedition_peaks.tscn", {"frost": 1.0}],
	"peaks_whiteout": ["res://scenes/levels/expedition_peaks.tscn", {"frost": 1.0, "whiteout": 1.0}],
	"peaks_indoor": ["res://scenes/levels/expedition_peaks.tscn", {"frost": 1.0, "indoor": 1.0}],
}
const MARSH := "res://scenes/levels/expedition_marsh.tscn"
const SKY_KEYS := ["top_color", "horizon_color", "ground_color", "stars", "sky_shape", "sun_disc", "aurora", "aurora_dir",
	"clouds", "cloud_lit", "cloud_shade", "cloud_cut", "cloud_stretch", "cloud_opal", "cloud_wisp",
	"top", "mid", "glow", "disc", "dir"]

var _failures := 0
var _out := {}
var _plain := Environment.new()  # wartości domyślne pomijamy, żeby wzorzec był krótki


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_path = "user://test_look.json"
	GameState.new_game(SEED)
	for path: String in LandLook.SCENES:
		_check(ResourceLoader.exists(path), "LandLook zna istniejącą scenę: %s" % path.get_file())
	for land: StringName in LandLook.ACCEPTED:
		_check(LandLook.TUNE.has(land), "zaakceptowana kraina %s ma swoje wartości" % land)
	for id: String in LANDS:
		_land(id)
	await _marsh()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	if OS.get_cmdline_user_args().has("dump"):
		var f := FileAccess.open(BASELINE, FileAccess.WRITE)
		f.store_string(JSON.stringify(_out, "", true).replace("},", "},\n"))
		f.close()
		print("zapisano ", BASELINE)
	else:
		_compare()
	_finish()


## Kraina bez uruchamiania poziomu: światło i środowisko ze sceny + sam DayNight.
func _land(id: String) -> void:
	var path: String = LANDS[id][0]
	var scene := (load(path) as PackedScene).instantiate()
	var env := (scene.get_node("WorldEnvironment") as WorldEnvironment).environment.duplicate(true) as Environment
	var sun := (scene.get_node("Sun") as DirectionalLight3D).duplicate() as DirectionalLight3D
	scene.free()
	var host := Node3D.new()
	host.scene_file_path = path  # po tym DayNight rozpoznaje krainę
	add_child(host)
	host.add_child(sun)
	var dn := DayNight.new()
	dn.drive_clock = false
	host.add_child(dn)
	dn.setup(env, sun)
	_check(dn.look == null and dn.land == LandLook.SCENES[path], "%s: rozpoznana, bez nowego wyglądu" % id)
	for key: String in LANDS[id][1]:
		dn.set(key, LANDS[id][1][key])
	for storm: bool in [false, true]:
		if storm:
			dn.set_weather(0.035, 0.45, Color(1.0, 0.5, 0.45), Color(0.5, 0.15, 0.2))
			dn.set("_weather_t", 1.0)
		for t: float in TIMES:
			dn.apply(t)
			_out["%s %s %.2f" % [id, "burza" if storm else "pogoda", t]] = _state(env, sun)
	host.free()


## Bagno w całości: kierunek tarczy zależy od terenu, a nastrój ustawia MarshMood.
func _marsh() -> void:
	GameState.start_run({}, {"biome": &"marsh"})
	var marsh := (load(MARSH) as PackedScene).instantiate()
	marsh.set("return_scene", "")
	(marsh.get_node("Level/Terrain") as MarshTerrain).terrain_seed = SEED
	add_child(marsh)
	await get_tree().process_frame
	var dn := marsh.get("day_night") as DayNight
	dn.drive_clock = false
	dn.set_process(false)
	var env := (marsh.get_node("WorldEnvironment") as WorldEnvironment).environment
	var sun := marsh.get_node("Sun") as DirectionalLight3D
	var mood := marsh.get("mood") as MarshMood
	for style in MarshMood.STYLES:
		mood.set_style(style)
		for mist: float in [0.0, 1.0]:
			dn.mist = mist
			for t: float in TIMES:
				dn.apply(t)
				_out["marsh %s mgła %d %.2f" % [style, int(mist), t]] = _state(env, sun)
	dn.mist = 0.0
	dn.set_weather(0.035, 0.45, Color(1.0, 0.5, 0.45), Color(0.5, 0.15, 0.2))
	dn.set("_weather_t", 1.0)
	mood.set_style(&"A")
	for t: float in TIMES:
		dn.apply(t)
		_out["marsh A burza %.2f" % t] = _state(env, sun)
	if not OS.get_cmdline_user_args().has("dump"):
		_check_switch(dn, env, sun)
	# Wspólne materiały: nowy profil w bagnie, po wyjściu dawne wartości (farma używa części tych samych materiałów).
	var fake := Shader.new()
	fake.code = "shader_type spatial;"
	Stylize.twins[MarshProps.SHADER] = fake
	var bell := (MarshProps.mesh("honeybell")[0] as Mesh)
	var bell_mat: ShaderMaterial = null
	for i in bell.get_surface_count():
		var sm := bell.surface_get_material(i) as ShaderMaterial
		if sm and sm.shader == MarshProps.SHADER:
			bell_mat = sm
	var plain: BaseMaterial3D = Stylize._done.keys()[0]
	dn.set_look_new(true)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(bell_mat != null and bell_mat.shader == fake and Stylize.base_shader(bell_mat) == MarshProps.SHADER, "nowy shader także w roślinach MultiMesh")
	_check(plain.diffuse_mode == BaseMaterial3D.DIFFUSE_LAMBERT, "zwykłe materiały mają miękkie światło")
	_check(marsh.find_child("FarmerFill", true, false) != null, "farmer ma własne ciepłe światło")
	dn.set_look_new(false)
	await get_tree().process_frame
	_check(marsh.find_child("FarmerFill", true, false) == null and Stylize._albedo.is_empty(), "stary wygląd: farmer bez światła i nowych kolorów")
	dn.set_look_new(true)
	marsh.queue_free()
	await get_tree().process_frame
	_check(MountainGen._fog_sun == Vector3.ZERO, "po wyjściu z bagna góry innych krain mają zwykłą mgłę")
	_check(bell_mat.shader == MarshProps.SHADER and plain.diffuse_mode == BaseMaterial3D.DIFFUSE_TOON and not Stylize.film,
		"po wyjściu z bagna materiały mają stary wygląd")
	Stylize.twins.clear()


## Włączenie i wyłączenie nowego wyglądu w locie wraca dokładnie do starych wartości.
func _check_switch(dn: DayNight, env: Environment, sun: DirectionalLight3D) -> void:
	dn.apply(0.45)
	var before := _state(env, sun)
	_check(dn.land == &"marsh" and dn.look != null, "DayNight rozpoznaje bagno po scenie")
	_check(dn.is_look_new() == LandLook.ACCEPTED.has(&"marsh"), "nowy wygląd bagna tylko po akceptacji")
	var was := dn.is_look_new()
	var range := get_child(get_child_count() - 1).get_node("Level/Mountains") as MountainRange
	var homes := range.get_children().map(func(n: Node) -> Vector3: return (n as Node3D).position)
	dn.set_look_new(not was)
	_check(dn.look.is_new != was, "przełącznik zmienia wygląd bagna")
	if not was:
		_check(range.get_children().map(func(n: Node) -> Vector3: return (n as Node3D).position) != homes, "góry robią miejsce na tarczę")
	dn.set_look_new(was)
	_check(range.get_children().map(func(n: Node) -> Vector3: return (n as Node3D).position) == homes, "powrót przełącznikiem: góry na swoich miejscach")
	dn.apply(0.45)
	_check(_diff(before, _state(env, sun)) == "", "powrót przełącznikiem: te same wartości")


func _state(env: Environment, sun: DirectionalLight3D) -> Dictionary:
	var d := {}
	for p in env.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_STORAGE and p["type"] in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_COLOR, TYPE_VECTOR3]:
			if env.get(p["name"]) != _plain.get(p["name"]):
				d["env." + String(p["name"])] = _num(env.get(p["name"]))
	d["env.lut"] = [float(env.adjustment_color_correction != null)]
	for k: String in ["light_color", "light_energy", "light_specular", "directional_shadow_mode", "directional_shadow_max_distance"]:
		d["sun." + k] = _num(sun.get(k))
	d["sun.dir"] = _num(-sun.basis.z)
	var sky := env.sky.sky_material as ShaderMaterial
	for k: String in SKY_KEYS:
		var v: Variant = sky.get_shader_parameter(k)
		if v != null:
			d["sky." + k] = _num(v)
	d["night"] = [ShaderGlobals.night]
	return d


static func _num(v: Variant) -> Array:
	if v is Color:
		return [v.r, v.g, v.b, v.a].map(func(x: float) -> float: return snappedf(x, 0.00001))
	if v is Vector3:
		return [v.x, v.y, v.z].map(func(x: float) -> float: return snappedf(x, 0.00001))
	if v is Vector2:
		return [v.x, v.y]
	return [snappedf(float(v), 0.00001)]


func _compare() -> void:
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BASELINE))
	_check(base.size() > 0 and base.keys().all(func(k: String) -> bool: return _out.has(k)), "wzorzec ma te same przypadki (%d)" % base.size())
	var groups := {}
	for key: String in base:
		if not _out.has(key):
			continue
		var group := key.get_slice(" ", 0)
		var diff := _diff(base[key], _out[key])
		var bad: Array = groups.get_or_add(group, [])
		if diff != "":
			bad.append("%s: %s" % [key, diff])
	for group: String in groups:
		_check((groups[group] as Array).is_empty(), "%s: wygląd jak przed przeróbką %s" % [group, (groups[group] as Array).slice(0, 3)])


## Pierwsza różnica albo "".
static func _diff(a: Dictionary, b: Dictionary) -> String:
	for key: String in b:
		if not a.has(key):
			return key + " (nowe)"
	for key: String in a:
		if not b.has(key):
			return key + " (brak)"
		for i in (a[key] as Array).size():
			if absf(float(a[key][i]) - float(b[key][i])) > 0.0002 * maxf(1.0, absf(float(a[key][i]))):
				return "%s %s -> %s" % [key, a[key], b[key]]
	return ""


func _finish() -> void:
	if _failures == 0:
		print("TESTY OK")
	else:
		printerr("TESTY: %d błędów" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		printerr("  FAIL ", label)
