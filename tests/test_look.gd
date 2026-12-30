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
	_farm_new()
	_forest_new()
	_meadow_new()
	await _marsh()
	_wave()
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


## Bagno w całości: ma tylko nowy wygląd, a po wyjściu wszystko wspólne wraca do dawnych wartości.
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
	_check(dn.is_look_new() and dn.land == &"marsh" and dn.look != null, "DayNight rozpoznaje bagno, które ma tylko nowy wygląd")
	dn.apply(0.45)
	var before := _state(env, sun)
	dn.set_look_new(false)
	dn.apply(0.45)
	_check(dn.is_look_new() and dn.look.is_new and _diff(before, _state(env, sun)) == "", "przełącznik wyglądu (F5) nic na bagnie nie zmienia")
	dn.set_weather(0.035, 0.45, Color(1.0, 0.5, 0.45), Color(0.5, 0.15, 0.2))
	dn.set("_weather_t", 1.0)
	# Wspólne materiały: nowy profil w bagnie, po wyjściu dawne wartości (farma używa części tych samych materiałów).
	var bell_mat: ShaderMaterial = null  # dowolna roślina z rozsiewu, która stoi w poziomie
	for mmi: MultiMeshInstance3D in marsh.get_node("Level/Details").find_children("*", "MultiMeshInstance3D", true, false):
		for i in mmi.multimesh.mesh.get_surface_count():
			var sm := mmi.multimesh.mesh.surface_get_material(i) as ShaderMaterial
			if sm and Stylize.base_shader(sm) == MarshProps.SHADER:
				bell_mat = sm
	var plain: BaseMaterial3D = Stylize._done.keys()[0]
	_check(bell_mat != null and bell_mat.shader == load("res://art/materials/marsh_prop_look.gdshader"), "nowy shader także w roślinach MultiMesh")
	_check(plain.diffuse_mode == BaseMaterial3D.DIFFUSE_LAMBERT, "zwykłe materiały mają miękkie światło")
	_check(marsh.find_child("FarmerFill", true, false) != null, "farmer ma własne ciepłe światło")
	var air := marsh.find_child("LookAir", true, false) as LookAir
	_check(is_equal_approx(get_viewport().scaling_3d_scale, 0.95), "nowe bagno: obraz świata 95%")
	_check(HitFx.flash_material().get_shader_parameter(&"strike_color") == HitFx.STRIKE_NEW, "nowy wygląd: szkarłatna zapowiedź ciosu, biel tylko dla trafienia")
	_check(air != null and not env.volumetric_fog_enabled, "nowy wygląd: płaty mgły zamiast mgły przestrzennej")
	_check(air != null and air.shafts.multimesh.instance_count <= 4, "najwyżej 4 smugi światła")
	dn.apply(0.45)
	_check(air != null and not air.shafts.visible, "w burzy nie ma smug światła")
	marsh.queue_free()
	await get_tree().process_frame
	_check(get_viewport().scaling_3d_scale == 1.0, "po wyjściu z bagna wraca pełny obraz")
	_check(HitFx.flash_material().get_shader_parameter(&"strike_color") == HitFx.STRIKE_OLD, "po wyjściu z bagna dawny błysk przed ciosem")
	_check(Stylize._albedo.is_empty(), "po wyjściu z bagna farmer bez nowych kolorów")
	_check(MountainGen._fog_sun == Vector3.ZERO, "po wyjściu z bagna góry innych krain mają zwykłą mgłę")
	_check(bell_mat.shader == MarshProps.SHADER and plain.diffuse_mode == BaseMaterial3D.DIFFUSE_TOON and not Stylize.film,
		"po wyjściu z bagna materiały mają stary wygląd")


## Farma za przełącznikiem: słońce wędruje nisko, noc ma księżyc, a po wyłączeniu wszystko wraca.
func _farm_new() -> void:
	var path := "res://scenes/main.tscn"
	var scene := (load(path) as PackedScene).instantiate()
	var env := (scene.get_node("WorldEnvironment") as WorldEnvironment).environment.duplicate(true) as Environment
	var sun := (scene.get_node("Sun") as DirectionalLight3D).duplicate() as DirectionalLight3D
	scene.free()
	var host := Node3D.new()
	host.scene_file_path = path
	add_child(host)
	host.add_child(sun)
	# Zastępczy gracz: bez niego nie powstają płaty mgły, fala i światło farmera.
	var player := Node3D.new()
	player.name = "Player"
	for part: String in ["Visual", "CameraPivot"]:
		var n := Node3D.new()
		n.name = part
		player.add_child(n)
	host.add_child(player)
	var dn := DayNight.new()
	dn.drive_clock = false
	host.add_child(dn)
	dn.setup(env, sun)
	dn.apply(0.6)
	var before := _state(env, sun)
	dn.set_look_new(true)
	_check(dn.look != null and host.has_node("LookAir") and host.has_node("NightWave"), "farma: nowy wygląd działa po włączeniu")
	_check(get_viewport().scaling_3d_scale == 1.0, "farma: pełny obraz")
	var top := 0.0
	var jump := 0.0
	var last := Vector3.ZERO
	var energy := 0.0
	for i in 2001:
		var t := i / 2000.0
		dn.apply(t)
		var night := GameState.night_amount(t)
		if night < LandLook.SWAP:
			top = maxf(top, rad_to_deg(asin(clampf(sun.basis.z.y, -1.0, 1.0))))
		if last != Vector3.ZERO and minf(energy, sun.light_energy) > 0.05:
			jump = maxf(jump, rad_to_deg(last.angle_to(sun.basis.z)))
		last = sun.basis.z
		energy = sun.light_energy
	_check(top > 30.0 and top < 36.0, "farma: słońce najwyżej ok. 35 stopni (%.0f)" % top)
	_check(jump < 8.0, "farma: światło nie przeskakuje, gdy świeci (%.1f stopnia)" % jump)
	dn.apply(0.5)
	var noon := env.fog_light_color
	var mat := dn.clouds.material_override as ShaderMaterial
	var shade: Variant = mat.get_shader_parameter(&"shade")
	_check(dn.clouds.visible and shade is Vector3 and shade.x < shade.z and shade.z < 0.8, "farma: w dzień cienie chmur, chłodne i nie czarne %s" % [shade])
	dn.apply(0.0)
	_check(not dn.clouds.visible, "farma: nocą cieni chmur nie ma (zerowy koszt)")
	_check(env.fog_light_color.get_luminance() < noon.get_luminance() * 0.35, "farma: noc jest dużo ciemniejsza od dnia")
	dn.set_look_new(false)
	dn.apply(0.6)
	var back := _diff(before, _state(env, sun))
	_check(mat.get_shader_parameter(&"shade") == null and mat.get_shader_parameter(&"cloud_stretch") == Clouds.STYLES[dn.clouds.style]["stretch"], "farma: po wyłączeniu dawne cienie chmur")
	_check(dn.look == null and back == "", "farma: po wyłączeniu te same wartości co wcześniej %s" % back)
	host.free()


## Las za przełącznikiem: stała jasna plama z boku drogi do areny, ciemniejsza noc, a po wyłączeniu wszystko wraca.
func _forest_new() -> void:
	var path := "res://scenes/levels/expedition_mushroom.tscn"
	var scene := (load(path) as PackedScene).instantiate()
	var env := (scene.get_node("WorldEnvironment") as WorldEnvironment).environment.duplicate(true) as Environment
	var sun := (scene.get_node("Sun") as DirectionalLight3D).duplicate() as DirectionalLight3D
	scene.free()
	var host := Node3D.new()
	host.scene_file_path = path
	add_child(host)
	host.add_child(sun)
	var dn := DayNight.new()
	dn.drive_clock = false
	host.add_child(dn)
	dn.setup(env, sun)
	dn.canopy = 1.0
	dn.apply(0.42)
	var before := _state(env, sun)
	dn.set_look_new(true)
	dn.apply(0.42)
	_check(dn.look != null and env.fog_mode == Environment.FOG_MODE_DEPTH, "las: nowy wygląd działa po włączeniu")
	var way := Vector2(sun.basis.z.x, sun.basis.z.z).normalized()
	_check(absf(rad_to_deg(way.angle_to(Vector2(0, -1)))) > 20.0, "las: światło nie stoi nad areną bossa")
	_check(float((env.sky.sky_material as ShaderMaterial).get_shader_parameter("disc_cos")) > 1.0, "las: jasna plama bez tarczy")
	var fog := env.fog_light_color.get_luminance() * env.fog_light_energy
	var light := sun.light_energy
	dn.canopy = 0.0
	dn.apply(0.42)
	_check(is_equal_approx(sun.light_energy, light), "las: dawny półmrok (canopy) nie przyciemnia nowego światła")
	dn.canopy = 1.0
	dn.apply(0.93)
	_check(env.fog_light_color.get_luminance() * env.fog_light_energy < fog * 0.5 and sun.light_energy < light * 0.2, "las: noc jest dużo ciemniejsza od dnia")
	dn.set_look_new(false)
	dn.apply(0.42)
	var back := _diff(before, _state(env, sun))
	_check(dn.look == null and back == "", "las: po wyłączeniu te same wartości co wcześniej %s" % back)
	host.free()


## Łąka z "look=new": tarcza stale na zachodzie, złoty zmierzch, ciemna noc, mgła poziomu II w kolorze krainy.
func _meadow_new() -> void:
	var path := "res://scenes/levels/expedition_meadow.tscn"
	var scene := (load(path) as PackedScene).instantiate()
	var env := (scene.get_node("WorldEnvironment") as WorldEnvironment).environment.duplicate(true) as Environment
	var sun := (scene.get_node("Sun") as DirectionalLight3D).duplicate() as DirectionalLight3D
	scene.free()
	var host := Node3D.new()
	host.scene_file_path = path
	add_child(host)
	host.add_child(sun)
	var dn := DayNight.new()
	dn.drive_clock = false
	host.add_child(dn)
	dn.setup(env, sun)
	dn.apply(0.42)
	var before := _state(env, sun)
	dn.set_look_new(true)
	dn.apply(0.42)
	_check(dn.look != null and env.fog_mode == Environment.FOG_MODE_DEPTH, "łąka: nowy wygląd działa po włączeniu")
	var sky := env.sky.sky_material as ShaderMaterial
	var dir: Vector3 = sky.get_shader_parameter("dir")
	_check(dir.x < -0.9 and absf(dir.z) < 0.01, "łąka: tarcza stoi na zachodzie")
	_check(env.fog_depth_end < 120.0, "łąka: mgła zakrywa drzewa, zanim znikną (120 m)")
	var day_fog := env.fog_light_color
	var day_light := sun.light_energy
	var day_end := env.fog_depth_end
	dn.mist = 1.0
	dn.apply(0.42)
	_check(env.fog_depth_end < day_end and env.fog_light_color.is_equal_approx(day_fog), "łąka: mgła poziomu II jest bliżej, w tym samym kolorze")
	dn.mist = 0.0
	dn.apply(0.745)
	_check(sky.get_shader_parameter("dir") == dir and env.fog_light_color.s > day_fog.s, "łąka: o zmierzchu tarcza stoi w miejscu, a kolory są cieplejsze")
	dn.apply(0.93)
	# Księżyc do połowy słońca: autor poprosił 2026-12-30 o jaśniejszą noc łąki.
	_check(env.fog_light_color.get_luminance() < day_fog.get_luminance() * 0.3 and sun.light_energy < day_light * 0.5, "łąka: noc jest dużo ciemniejsza od dnia")
	dn.set_look_new(false)
	dn.apply(0.42)
	var back := _diff(before, _state(env, sun))
	_check(dn.look == null and back == "", "łąka: po wyłączeniu te same wartości co wcześniej %s" % back)
	host.free()


## Fala światła od kroków: rytm, zasięg i gaśnięcie.
func _wave() -> void:
	var wave := NightWave.new()
	_check(wave.emit(Vector3.ZERO, 1.0) and not wave.emit(Vector3.ONE, 1.0), "fala: nie częściej niż co %.0f s" % NightWave.EVERY)
	wave.advance(NightWave.EVERY)
	_check(is_equal_approx(wave.rings[0].z, NightWave.SPEED * NightWave.EVERY), "fala: biegnie %.1f m/s" % NightWave.SPEED)
	for i in 10:
		wave.emit(Vector3.ZERO, 1.0)
		wave.advance(NightWave.EVERY)
	_check(wave.rings.size() <= NightWave.RINGS, "fala: najwyżej %d pierścienie naraz" % NightWave.RINGS)
	_check(NightWave.fade(0.5) == 0.0 and absf(NightWave.fade(12.0) - 0.5) < 0.01 and NightWave.fade(NightWave.REACH) == 0.0,
		"fala: rusza obok farmera, po 12 m ma połowę siły, na końcu gaśnie")
	for i in 20:
		wave.advance(1.0)
	_check(wave.rings.is_empty(), "fala: gdy farmer stoi, wszystkie pierścienie gasną")
	wave.free()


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
