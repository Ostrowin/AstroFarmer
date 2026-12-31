class_name LandLook
extends RefCounted
## Wygląd jednej krainy: niebo z wielką tarczą, światło od tarczy, mgła i ekran (docs/Wspolny_wyglad_plan.md).
## Kolory (palette) daje kraina, np. MarshMood.MOODS; wartości liczbowe są tutaj.
## DayNight woła apply() na końcu swojego apply(), więc wygląd krainy nadpisuje niebo, mgłę, światło i gradację;
## burza i mgła poziomu II nadal działają.
##
## Przełącznik: krainy przechodzą na nowy wygląd po jednej. Kraina trafia do ACCEPTED dopiero po akceptacji autora,
## a do tego czasu nowy wygląd widać tylko z argumentem "-- look=new" albo po F5 w wersji debug. Stary: "-- look=old".
## Po sprzątaniu starego wyglądu kraina trafia do NEW_ONLY i przełączniki jej nie dotyczą.

## Krainy z nowym wyglądem w grze.
const ACCEPTED: Array[StringName] = [&"marsh"]
## Krainy, których stary wygląd już usunięto: F5 i "look=old" nic tam nie zmieniają.
const NEW_ONLY: Array[StringName] = [&"marsh"]
## Krainę rozpoznaje scena, w której stoi DayNight.
const SCENES := {
	"res://scenes/levels/expedition_marsh.tscn": &"marsh",
	"res://scenes/main.tscn": &"farm",
	"res://scenes/menu.tscn": &"farm",
	"res://scenes/levels/expedition_meadow.tscn": &"meadow",
	"res://scenes/levels/expedition_mushroom.tscn": &"mushroom",
	"res://scenes/levels/expedition_peaks.tscn": &"peaks",
}

## Wartości krain. Pary [dzień, noc] przechodzą płynnie z porą doby.
##   disc_height: wysokość tarczy w stopniach; light_height: wysokość, z której pada światło (1 = 45 stopni)
##   fog: początek mgły, koniec, koniec w pełnej burzy, siła, krzywa; fog_scatter: blask mgły w stronę tarczy
##   toward: stały kierunek tarczy (XZ), gdy nie podaje go skrypt krainy
##   disc_radius: promień tarczy w stopniach, 0 = sama jasna plama (aura) bez tarczy; aura: blask tuż za jej brzegiem; sheen: im mniej, tym szerszy blask nieba
##   own_light: światło w kolorach krainy up/dn/sun; clear_disc: góry w tle robią miejsce na tarczę
##   rim: jasna krawędź od strony tarczy; tint: ile koloru krainy w materiałach (look.gdshaderinc)
##   fill: ciepłe światło tylko na farmera, od strony kamery (w kadrze wzorcowym robi to latarnia); fill_night: jego kolor nocą
##   fog_light: jasność dali; sky_light: jasność nieba, halo_light: blasku przy tarczy (nocą blask bierze kolor dali); disc_power: siła tarczy, z niej bierze się jej poświata
##   mist_volume: false = bez mgły przestrzennej, zastępują ją płaty (LookAir)
##   patches: liczba płatów mgły wokół gracza, patch_width: szerokość w metrach, patch_alpha: siła, patch_glow: ile koloru blasku (jaśniejsze od dali)
##   shafts: najwięcej smug światła naraz, shaft_alpha: siła
##   wave: siła nocnej fali światła od kroków (NightWave); night_hue: ile chłodnego koloru "up" ma nocne niebo i dal
##   disc_night: wielkość tarczy nocą względem dnia
##   star_cut: im bliżej 1, tym mniej gwiazd (bez tego 0,985)
##   horizon: siła jasnego pasa nad horyzontem (kolor "horizon" z palety); dusk_sun: ile razy mocniejsze jest niskie słońce
##   mountain_glow: siła świecenia gór w tle; mountain_haze: ile razy jaśniejszą mgłę niż świat mają nocą (bez tego: taką samą)
##   night_glow: ile świecenia roślin (globalne `night`) widać już w dzień; night_glow_top: ile w środku nocy (góry i
##   rośliny farmy świecą słabiej niż dom, brama i uprawy)
##   saturation: nasycenie obrazu; saturation_night: nocą, jeśli ma być inne (bez tego: takie samo)
##   glow: siła poświaty; glow_levels: jej warstwy od wąskiej do szerokiej (bez tego: jak w scenie); threshold: od jakiej
##   jasności świeci (biały śnieg i kadłuby: wyżej); bloom: miękkość całego obrazu
##   tonemap: 0 liniowy (zieleń nieba nie ucieka w żółć), 2 Filmic (stary wygląd)
##   image_scale: wielkość liczonego obrazu świata (1 = pełny); napisy i paski zawsze w pełnej ostrości
const TUNE := {
	&"marsh": {
		"new": {
			"disc_height": 15.0, "light_height": 0.38, "sun_energy": [2.0, 0.12], "sun_white": 0.0, "sun_specular": 0.15,
			"ambient": [2.9, 0.3], "fog_light": [1.7, 1.15], "sky_light": [2.1, 1.6], "halo_light": [1.35, 0.3], "disc_power": [1.0, 0.32], "fog": [9.0, 105.0, 60.0, 0.9, 0.7], "fog_scatter": 0.07, "mountain_fog": 0.0042,
			"mist_ambient": 0.2, "night_glow": 0.75,
			"saturation": 1.11, "contrast": 1.1, "glow": [1.15, 0.55], "glow_levels": [0.0, 0.3, 0.8, 0.4, 1.0, 0.0, 0.0], "bloom": 0.04,
			"threshold": 0.8, "vignette": [0.28, 0.3],
			"tonemap": 0, "disc_radius": 8.6, "aura": 0.35, "sheen": 2.6, "rim": 0.4, "tint": 0.22, "fill": [0.95, 0.0], "own_light": true, "clear_disc": true,
			"mist_volume": false, "patches": 44, "patch_width": 24.0, "patch_alpha": [1.0, 0.45], "patch_glow": 0.3, "shafts": 4, "shaft_alpha": [0.6, 0.07],
			"wave": 0.7, "night_hue": 0.8, "disc_night": 0.55,
			"image_scale": 0.95,  # decyzja autora z 2026-12-26: ok. 1 ms mniej na karcie w nocnej walce
		},
	},
	# Farma i menu: tylko nowy wygląd, stary robi dalej DayNight. Wartości z kadru FA_M i próby z kroku 2, przed oceną autora.
	&"farm": {
		"new": {
			"moving": true, "sun_top": 35.0, "moon_top": 24.0, "light_min": 14.0,
			"disc_height": 27.0, "light_height": 0.66, "sun_energy": [1.9, 0.55], "sun_white": 0.0, "sun_specular": 0.15,
			"ambient": [1.15, 1.7], "fog_light": [1.05, 1.0], "sky_light": [1.0, 1.0], "halo_light": [1.0, 1.0], "disc_power": [1.6, 0.7],
			"fog": [24.0, 262.0, 65.0, 0.6, 1.0], "fog_scatter": 0.04, "mountain_fog": 0.0028,
			"mist_ambient": 0.0, "night_glow": 0.0, "night_glow_top": 0.5,
			"saturation": 1.25, "contrast": 1.12, "glow": [1.0, 0.8], "bloom": 0.04, "threshold": 1.0, "vignette": [0.2, 0.3],
			"tonemap": 0, "disc_radius": 4.0, "disc_night": 0.8, "aura": 0.45, "sheen": 14.0, "rim": 0.4, "tint": 0.05, "fill": [0.0, 0.0],
			"own_light": true, "clear_disc": false, "clouds": 1.0, "cloud_shadow": 0.6, "cloud_finer": 4.0, "horizon": [1.35, 0.4], "dusk_sun": 2.2, "mountain_glow": 0.45,
			"patches": 8, "patch_width": 26.0, "patch_alpha": [0.25, 0.3], "patch_glow": 0.3, "shafts": 0, "shaft_alpha": [0.0, 0.0],
			"wave": 0.7,
		},
	},
	# Las: tylko nowy wygląd, stary robi dalej DayNight. Wartości z kadru FO_M i szkicu olbrzymów, przed oceną autora.
	# Zamiast tarczy jasna plama między kapeluszami, z boku drogi od lądowiska do areny, żeby nie wskazywała bossa.
	&"mushroom": {
		"new": {
			"toward": Vector2(0.479, -0.878),
			"disc_height": 24.0, "light_height": 0.62, "sun_energy": [1.6, 0.14], "sun_white": 0.0, "sun_specular": 0.15,
			"ambient": [1.35, 0.3], "fog_light": [1.5, 1.0], "sky_light": [1.1, 0.8], "halo_light": [1.0, 0.4], "disc_power": [0.0, 0.0],
			"fog": [16.0, 115.0, 60.0, 0.9, 0.8], "fog_scatter": 0.05, "mountain_fog": 0.005,
			"mist_ambient": 0.0, "night_glow": 0.6,
			"saturation": 1.05, "contrast": 1.05, "glow": [0.8, 0.6], "bloom": 0.02, "threshold": 0.9, "vignette": [0.25, 0.3],
			"tonemap": 0, "disc_radius": 0.0, "aura": 0.45, "sheen": 3.0, "rim": 0.6, "tint": 0.2, "fill": [0.6, 0.0],
			"own_light": true, "clear_disc": false, "horizon": [0.8, 0.8], "mountain_glow": 0.45,
			"patches": 0, "patch_width": 24.0, "patch_alpha": [0.0, 0.0], "patch_glow": 0.3, "shafts": 4, "shaft_alpha": [0.4, 0.05],
			"wave": 0.7, "night_hue": 0.3,
		},
	},
	# Łąka: tylko nowy wygląd, stary robi dalej DayNight. Wartości z kadru ME_M i nocy B2, przed oceną autora.
	# Tarcza stoi stale na zachodzie, w prześwicie kamiennego łuku; nora leży na północy.
	&"meadow": {
		"new": {
			"toward": Vector2(-1, 0),
			"disc_height": 12.0, "light_height": 0.55, "sun_energy": [1.8, 0.098], "sun_white": 0.0, "sun_specular": 0.15,
			"ambient": [1.0, 0.294], "fog_light": [1.0, 0.16], "sky_light": [1.0, 0.134], "halo_light": [1.0, 0.134], "disc_power": [1.6, 0.7],
			"fog": [20.0, 116.0, 65.0, 0.94, 0.9], "fog_scatter": 0.04, "mountain_fog": 0.0038,
			"mist_ambient": 0.0, "night_glow": 0.0, "night_glow_top": 0.75,
			"saturation": 1.15, "saturation_night": 1.95, "contrast": 1.1, "glow": [0.9, 0.7], "bloom": 0.03, "threshold": 1.0, "vignette": [0.22, 0.35],
			"tonemap": 0, "disc_radius": 5.0, "disc_night": 0.55, "aura": 0.45, "sheen": 5.0, "rim": 0.5, "tint": 0.08, "fill": [0.3, 0.35], "fill_night": Color("9cb8e8"),
			"own_light": true, "clear_disc": true, "clouds": 1.0, "cloud_shadow": 0.5, "cloud_finer": 4.0, "horizon": [0.8, 0.071], "mountain_glow": 0.45, "mountain_haze": 5.6,
			"patches": 0, "patch_width": 24.0, "patch_alpha": [0.0, 0.0], "patch_glow": 0.3, "shafts": 3, "shaft_alpha": [0.3, 0.0],
			"wave": 0.7, "star_cut": 0.993,
		},
	},
}
## Kolory krain, które nie mają własnego skryptu nastroju. "dusk": świt i zmierzch, "night": noc (oba razem albo żadne);
## brakujący klucz bierze się z dnia. "cloud": chmury, "wave": nocna fala od kroków.
const PALETTES := {
	&"farm": {
		"top": Color("4a86dc"), "mid": Color("78aaf8"), "glow": Color("ffe2c0"), "disc": Color("fffaf0"), "haze": Color("94bcea"),
		"up": Color("9cc0dc"), "dn": Color("4a5078"), "sun": Color("fff0cc"), "tint": Color("a8e8d8"), "dark": Color("4a5078"),
		"accent": Color("ff6aa8"), "cloud": Color("fffaff"), "horizon": Color(1.12, 1.06, 0.95), "wave": Color("5cf0c8"),
		"dusk": {
			"top": Color("4658b8"), "mid": Color("d89cc0"), "glow": Color("ffb060"), "disc": Color("ffe090"), "haze": Color("dca4b0"),
			"up": Color("c4a0b4"), "dn": Color("5a4068"), "sun": Color("ffb054"), "cloud": Color("ffc8a0"), "horizon": Color("ffc45c"),
		},
		"night": {
			"top": Color("050a20"), "mid": Color("0c1c44"), "glow": Color("245a78"), "disc": Color("e6dcc0"), "haze": Color("10284a"),
			"up": Color("1c3058"), "dn": Color("06081a"), "sun": Color("6c8cc8"), "dark": Color("04060f"), "cloud": Color("12224a"), "horizon": Color("1c4a68"),
		},
	},
	&"mushroom": {
		"top": Color("140c30"), "mid": Color("3c2470"), "glow": Color("9a7ae8"), "disc": Color("c8b0ff"), "haze": Color("4c3486"),
		"up": Color("5a4a98"), "dn": Color("120a26"), "sun": Color("b8a0ff"), "tint": Color("8a70d8"), "dark": Color("120a30"),
		"accent": Color("2cc4cc"), "horizon": Color("5c429a"), "wave": Color("8af0ea"),
	},
	&"meadow": {
		"top": Color("2f9ab8"), "mid": Color("9ad8d4"), "glow": Color("ffeaa8"), "disc": Color("fffbe8"), "haze": Color("e8cfa8"),
		"up": Color("c0b4b0"), "dn": Color("40305a"), "sun": Color("ffeab8"), "tint": Color("f0c878"), "dark": Color("40305a"),
		"accent": Color("4a5cff"), "cloud": Color("fff6e4"), "horizon": Color("fff0c0"), "wave": Color("38e6e0"),
		"dusk": {
			"top": Color("3c5698"), "mid": Color("eca48c"), "glow": Color("ffb45c"), "disc": Color("ffe49c"), "haze": Color("dc9874"),
			"up": Color("b08c94"), "dn": Color("40284c"), "sun": Color("ffa454"), "cloud": Color("ffc49c"), "horizon": Color("ffb868"),
		},
		"night": {
			"top": Color("03060f"), "mid": Color("0b273d"), "glow": Color("1a5068"), "disc": Color("f0e0b0"), "haze": Color("0e2b40"),
			"up": Color("1e3a53"), "dn": Color("060818"), "sun": Color("5c94b0"), "dark": Color("03050c"), "cloud": Color("0c2232"), "horizon": Color("143c50"),
		},
	},
}
## Kolor burzy [mgła i niebo, światło] dla palet, do których nie pasuje zwykła, czerwona burza wyprawy. Tylko nowy wygląd.
const STORMS := {
	&"B": [Color(0.24, 0.17, 0.5), Color(0.62, 0.55, 1.0)],
}
const MOON_AZIMUTH := 24.0
## Przy tylu nocy (0..1) słońce jest już pod horyzontem i jego miejsce zajmuje księżyc.
const SWAP := 0.9
## Warstwa, na której świeci tylko światło farmera.
const FARMER_LAYER := 1 << 19
const FILL_COLOR := Color(1.0, 0.86, 0.74)
## Jasność nocy względem dnia (te same odcienie).
const NIGHT_MUL := {"top": 0.3, "mid": 0.4, "glow": 0.5, "disc": 0.85, "haze": 0.38, "horizon": 0.38}

static var _paint: Image
static var _paint_tex: ImageTexture

var land: StringName
var is_new := false
## Skąd gracz pierwszy raz patrzy na tarczę (XZ), np. lądowisko.
var viewpoint := Vector2.ZERO
## Podmiana pojedynczych wartości TUNE (strojenie w tests/_look_bench.gd).
var overrides := {}
var palette: Dictionary
var palette_id: StringName

var _t: Dictionary
var _dn: DayNight
var _env: Environment
var _sun: DirectionalLight3D
var _mountains: MountainRange
var _mountain_fog: Array[float] = []
var _low := 0.0    # 1 = słońce przy horyzoncie (kolory "dusk")
var _night := 0.0
var _toward := Vector2(0, -1)
var _disc_dir := Vector3.FORWARD
var _sky: ShaderMaterial
var _fill: OmniLight3D
var _air: LookAir
var _wave: NightWave
var _scene_volume := false
var _scene_levels: Array[float] = []


## Kraina węzła, którego rodzicem jest scena poziomu; &"" = nieznana (np. scena testowa).
static func land_of(node: Node) -> StringName:
	return SCENES.get(node.scene_file_path, &"") if node else &""


## Czy kraina ma od razu startować w nowym wyglądzie. Pytają o to też skrypty krain, zanim coś zbudują, np.
## `if LandLook.wants_new(&"marsh")` wybiera nowe modele i rozsiew. Działa, zanim powstanie DayNight.
## F5 przełącza tylko światło i materiały: modele zostają takie, jak przy starcie poziomu.
static func wants_new(id: StringName) -> bool:
	if NEW_ONLY.has(id):
		return true
	if OS.is_debug_build():
		var args := OS.get_cmdline_user_args()
		if args.has("look=new"):
			return true
		if args.has("look=old"):
			return false
	return ACCEPTED.has(id)


## `toward`: kierunek (XZ), w którym na niebie stoi tarcza. `mountains`: góry w tle (mają własną mgłę) albo null.
func setup(id: StringName, dn: DayNight, env: Environment, sun: DirectionalLight3D, toward: Vector2, mountains: MountainRange, from := Vector2.ZERO) -> void:
	land = id
	_dn = dn
	_env = env
	_sun = sun
	_toward = (TUNE[id]["new"].get("toward", toward) as Vector2).normalized()
	_mountains = mountains
	viewpoint = from
	if _mountains:
		_mountain_fog = [_mountains.get("day_fog"), _mountains.get("night_fog")]
	if PALETTES.has(id):
		set_palette(id, PALETTES[id])
	_sky = ShaderMaterial.new()
	_sky.shader = preload("res://art/materials/marsh_sky.gdshader")
	_sky.set_shader_parameter("noise_tex", preload("res://art/materials/ground_noise.tres"))
	var sky := Sky.new()
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.sky_material = _sky
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	for i in 7:
		_scene_levels.append(_env.get_glow_level(i))
	_scene_volume = _env.volumetric_fog_enabled
	set_new(dn.is_look_new())


## Stary albo nowy zestaw wartości. Widać go po następnym apply().
func set_new(on: bool) -> void:
	is_new = on
	_t = (TUNE[land]["new" if on else "old"] as Dictionary).duplicate()
	for key: String in overrides:
		_t[key] = overrides[key]
	_disc_dir = Vector3(_toward.x, tan(deg_to_rad(_t["disc_height"])), _toward.y).normalized()
	_sky.set_shader_parameter("dir", _disc_dir)
	_sky.set_shader_parameter("disc_cos", _disc_cos(_t["disc_radius"]))
	_sky.set_shader_parameter("aura", _t["aura"])
	_sky.set_shader_parameter("sheen", _t["sheen"])
	_sky.set_shader_parameter("puffy", _t.get("clouds", 0.0))
	_sky.set_shader_parameter("star_cut", _t.get("star_cut", 0.985))
	_env.tonemap_mode = int(_t["tonemap"]) as Environment.ToneMapper
	var fog: Array = _t["fog"]
	_env.fog_depth_begin = fog[0]
	_env.fog_density = fog[3]
	_env.fog_depth_curve = fog[4]
	_env.fog_sun_scatter = _t["fog_scatter"]
	var levels: Array = _t.get("glow_levels", _scene_levels)
	for i in 7:
		_env.set_glow_level(i, levels[i])
	_env.volumetric_fog_ambient_inject = _t["mist_ambient"]
	if on:
		if _paint_tex == null:
			_paint_tex = ImageTexture.create_from_image(paint_image())
		ShaderGlobals.set_look_paint(_paint_tex)
	Stylize.set_film(on, _dn.get_parent())
	HitFx.set_new_look(on)
	MountainGen.set_glow(_t.get("mountain_glow", 1.0) if on else 1.0)
	_set_fill(on)
	if _mountains:
		_mountains.set("day_fog", _t["mountain_fog"])
		_mountains.set("night_fog", _t["mountain_fog"])
		# Miejsce na tarczę: góry w tle odsuwają się na boki.
		if _t["clear_disc"]:
			_mountains.open_view(viewpoint, _toward, float(_t["disc_radius"]) + 4.0)
		else:
			_mountains.close_view()
	_set_air()
	_set_wave()
	_dn.get_viewport().scaling_3d_scale = _t.get("image_scale", 1.0)


## Zielone albo czerwone światło krainy odbiera farmerowi własne kolory, więc dostaje małe ciepłe światło,
## którego nie widzi nic innego. Wisi przy kamerze, bo stamtąd patrzy gracz.
func _set_fill(on: bool) -> void:
	if not on:
		if is_instance_valid(_fill):
			_fill.free()
		_fill = null
		return
	var player := _dn.get_parent().get_node_or_null("Player")
	if player == null or is_instance_valid(_fill):
		return
	for mi in player.get_node("Visual").find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).layers |= FARMER_LAYER
	_fill = OmniLight3D.new()
	_fill.name = "FarmerFill"
	_fill.light_cull_mask = FARMER_LAYER
	_fill.light_color = FILL_COLOR
	_fill.light_specular = 0.0
	_fill.light_volumetric_fog_energy = 0.0
	_fill.omni_range = 5.0
	_fill.omni_attenuation = 0.4
	_fill.position = Vector3(0.6, 1.4, 2.4)
	player.get_node("CameraPivot").add_child(_fill)


## Płaty mgły i smugi światła zamiast mgły przestrzennej (tylko krainy z kluczem "patches" albo "shafts").
func _set_air() -> void:
	_env.volumetric_fog_enabled = _scene_volume and bool(_t.get("mist_volume", true))
	if is_instance_valid(_air):
		_air.free()
	_air = null
	var player := _dn.get_parent().get_node_or_null("Player") as Node3D
	if player == null or int(_t.get("patches", 0)) + int(_t.get("shafts", 0)) <= 0:
		return
	var terrain := _dn.get_parent().get_node_or_null("Level/Terrain") as BiomeTerrain
	var ground := Callable()
	if terrain:
		ground = func(x: float, z: float) -> float: return maxf(terrain.mesh_height_at(x, z), 0.0)
	_air = LookAir.new()
	_dn.get_parent().add_child(_air)
	# Smugi omijają kurhan i góry orientacyjne (muszla, pierścień).
	if terrain and terrain.get("barrow") is Vector4:
		var b: Vector4 = terrain.get("barrow")
		_air.avoid.append(Vector4(b.x, b.y, b.z, 120.0))  # dalej ginie we mgle
	if _mountains:
		for spot in _mountains.landmark_spots(viewpoint):
			_air.avoid.append(Vector4(spot.x, spot.y, spot.z, INF))
	_air.setup(player, _toward, ground, _t["patches"], _t["patch_width"], _t["shafts"])


## Fala światła od kroków w nocy.
func _set_wave() -> void:
	if is_instance_valid(_wave):
		_wave.free()
	_wave = null
	var player := _dn.get_parent().get_node_or_null("Player") as Node3D
	if player == null or float(_t.get("wave", 0.0)) <= 0.0:
		return
	_wave = NightWave.new()
	_wave.setup(player)
	_dn.get_parent().add_child(_wave)


## Po wyjściu z krainy: góry i okno są wspólne, więc mgła gór i pełny obraz wracają.
func leave() -> void:
	_dn.get_viewport().scaling_3d_scale = 1.0
	_set_fill(false)
	if _t.has("cloud_shadow") and _dn.clouds:
		_dn.clouds.end_look()
	Stylize.set_film(false)
	HitFx.set_new_look(false)
	_calm_mountains()
	for node: Node in [_air, _wave]:
		if is_instance_valid(node):
			node.queue_free()
	if is_instance_valid(_mountains) and not _mountain_fog.is_empty():
		_mountains.set("day_fog", _mountain_fog[0])
		_mountains.set("night_fog", _mountain_fog[1])


func _calm_mountains() -> void:
	MountainGen.set_glow(1.0)
	MountainGen.haze = 1.0
	MountainGen.set_fog_sun(Color.BLACK, Vector3.FORWARD)


## Kolory krainy: top/mid/glow (niebo), disc, haze (dal), dark (cienie), accent.
func set_palette(id: StringName, colors: Dictionary) -> void:
	palette_id = id
	palette = colors


func color(key: String, night := 0.0) -> Color:
	var c: Color = palette[key]
	if palette.has("night"):
		# Kraina z własnymi kolorami wschodu i nocy: pora z ostatniego apply().
		c = c.lerp((palette["dusk"] as Dictionary).get(key, c), _low)
		return c.lerp((palette["night"] as Dictionary).get(key, c), _night)
	if night <= 0.0:
		return c
	var hue := float(_t.get("night_hue", 0.0)) * night
	if hue > 0.0 and key == "disc":
		c = c.lerp(Color.WHITE, hue * 0.45)  # blady księżyc
	elif hue > 0.0:
		# Ta sama jasność, chłodniejszy odcień krainy.
		var up: Color = palette["up"]
		up = Color.from_hsv(up.h, minf(up.s * 1.5, 0.85), up.v)
		c = c.lerp(up * (c.get_luminance() / maxf(up.get_luminance(), 0.01)), hue)
	c *= lerpf(1.0, NIGHT_MUL[key], night)
	c.a = 1.0
	return c


## Kierunek tarczy: słońce wschodzi o t = 0,225 i zachodzi o 0,775, w południe stoi `sun_top` stopni nad bramą;
## potem ta sama tarcza wschodzi jako księżyc.
static func disc_at(t: float, night: float, sun_top: float, moon_top: float, radius: float) -> Vector3:
	var elevation: float
	var azimuth: float
	if night < SWAP:
		var arc := (fposmod(t, 1.0) - 0.225) / 0.55
		elevation = sin(arc * PI) * (sun_top + radius) - radius
		azimuth = lerpf(100.0, -100.0, clampf(arc, 0.0, 1.0))
	else:
		elevation = lerpf(-radius, moon_top, smoothstep(SWAP, 1.0, night))
		azimuth = MOON_AZIMUTH
	var e := deg_to_rad(elevation)
	var a := deg_to_rad(azimuth)
	return Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e))


## Kolor nocnej fali: jasny odcień między świecącą zielenią krainy a jej światłem z góry (albo "wave" z palety).
func wave_color() -> Color:
	if palette.has("wave"):
		return palette["wave"]
	var c := color("scum").lerp(color("up"), 0.92)
	return Color.from_hsv(c.h, 0.68, 1.0)


## Wołane przez DayNight.apply() co klatkę. `w`: pogoda wyprawy (mix, fog_density, scale, fog, light).
## `t`: pora doby 0..1, potrzebna krainom z wędrującym słońcem.
func apply(night: float, w: Dictionary, mist: float, t := 0.5) -> void:
	if palette.is_empty():
		return
	var swap := 1.0
	if _t.get("moving", false):
		_disc_dir = disc_at(t, night, _t["sun_top"], _t["moon_top"], _t["disc_radius"])
		_low = 1.0 - smoothstep(4.0, 16.0, rad_to_deg(asin(_disc_dir.y)))
		swap = clampf(absf(night - SWAP) * 12.0, 0.0, 1.0)  # słońce i księżyc zmieniają się, gdy oba są pod horyzontem
		# Złoty zmierzch: kolory i jasność nocy przychodzą dopiero, gdy słońce zajdzie.
		night = smoothstep(0.45, 1.0, night)
		_sky.set_shader_parameter("dir", _disc_dir)
	elif palette.has("dusk"):
		# Tarcza stoi w miejscu, więc o świcie i zmierzchu zmieniają się same kolory: najpierw złote, potem nocne.
		_low = smoothstep(0.0, 0.45, night)
		night = smoothstep(0.45, 1.0, night)
	_night = night
	var storm: float = w["mix"]
	var dense := clampf(float(w["fog_density"]) / 0.035, 0.0, 1.0) * storm
	var own_storm: Array = STORMS.get(palette_id, []) if is_new else []
	var storm_light: Color = own_storm[1] if own_storm else w["light"]
	var storm_fog: Color = (own_storm[0] if own_storm else w["fog"] as Color) * lerpf(0.75, 0.3, night)
	ShaderGlobals.set_night(lerpf(_t["night_glow"], _t.get("night_glow_top", 1.0), night))
	for k: String in ["top", "mid", "glow", "disc"]:
		var c := color(k, night).lerp(storm_fog, dense * (0.3 if k == "disc" else 0.7)).srgb_to_linear()
		if _t.has("sky_light"):
			if k == "glow" and not palette.has("night"):
				c = c.lerp(color("haze", night).srgb_to_linear(), night * 0.7)
			c *= _at({"disc": "disc_power", "glow": "halo_light"}.get(k, "sky_light"), night)
		_sky.set_shader_parameter(k, Vector3(c.r, c.g, c.b))
	if _t.has("disc_night"):
		_sky.set_shader_parameter("disc_cos", _disc_cos(float(_t["disc_radius"]) * lerpf(1.0, _t["disc_night"], night)))
	if _t.has("horizon"):
		var band := color("horizon", night).lerp(storm_fog, dense * 0.7).srgb_to_linear()
		_sky.set_shader_parameter("horizon", Vector3(band.r, band.g, band.b))
		_sky.set_shader_parameter("horizon_power", _at("horizon", night) * lerpf(1.0, 0.4, _low * (1.0 - night)))
	if _t.has("clouds"):
		var cloud := color("cloud", night).lerp(storm_fog, dense * 0.7).srgb_to_linear()
		_sky.set_shader_parameter("cloud", Vector3(cloud.r, cloud.g, cloud.b))
	_sky.set_shader_parameter("stars", night * (1.0 - storm * 0.8))
	_env.ambient_light_color = color("up").lerp(color("dn"), 0.35) if _t["own_light"] else color("haze")
	_env.ambient_light_energy = _at("ambient", night) * lerpf(1.0, 0.8, dense)
	var fog: Array = _t["fog"]
	_env.fog_light_color = color("haze", night).lerp(storm_fog, dense * 0.7)
	_env.fog_light_energy = _at("fog_light", night) if _t.has("fog_light") else 1.0
	_env.fog_density = fog[3]
	_env.fog_depth_end = lerpf(fog[1], fog[2], dense) * lerpf(1.0, 0.65, mist)
	_env.fog_sky_affect = 0.0
	_env.volumetric_fog_albedo = _env.fog_light_color
	_sun.light_color = (color("sun") if _t["own_light"] else color("glow").lerp(Color.WHITE, _t["sun_white"])).lerp(storm_light, storm * 0.6)
	if float(_t.get("night_hue", 0.0)) > 0.0:
		_sun.light_color = _sun.light_color.lerp(color("up").lightened(0.3), night * float(_t["night_hue"]))  # blask księżyca
	_sun.light_energy = _at("sun_energy", night) * lerpf(1.0, w["scale"], storm) * swap * lerpf(1.0, _t.get("dusk_sun", 1.0), _low * (1.0 - night))
	_sun.light_specular = _t["sun_specular"]
	var from := Vector3(_disc_dir.x, _t["light_height"], _disc_dir.z)
	if _t.get("moving", false):
		# Światło pada z tarczy, ale nie niżej niż light_min: płaskie cienie ciągnęłyby się przez całą farmę.
		from = Vector3(_disc_dir.x, maxf(_disc_dir.y, tan(deg_to_rad(_t["light_min"])) * Vector2(_disc_dir.x, _disc_dir.z).length()), _disc_dir.z)
	_sun.basis = Basis.looking_at(-from.normalized())
	if is_new and _t.has("cloud_shadow") and _dn.clouds:
		# W cieniu chmury zostaje samo światło z góry, więc mnożnik to jego część w całym świetle na ziemi.
		var sky_part := color("up").srgb_to_linear() * _env.ambient_light_energy
		var sun_part := _sun.light_color.srgb_to_linear() * _sun.light_energy * smoothstep(-0.08, 0.75, _sun.basis.z.y)
		var shade := Color(sky_part.r / (sky_part.r + sun_part.r), sky_part.g / (sky_part.g + sun_part.g), sky_part.b / (sky_part.b + sun_part.b))
		_dn.clouds.cast_look(float(_t["cloud_shadow"]) * (1.0 - night) * (1.0 - storm), _disc_dir, shade, 1.2 / _env.fog_depth_end, _t["cloud_finer"])
	if is_new:
		MountainGen.set_fog_sun(_sun.light_color.srgb_to_linear() * _sun.light_energy * float(_t["fog_scatter"]), _sun.basis.z)
		_apply_materials(night)
		MountainGen.haze = lerpf(1.0, _t.get("mountain_haze", 1.0), night)
		if is_instance_valid(_fill):
			_fill.light_energy = _at("fill", night)
			_fill.light_color = FILL_COLOR.lerp(_t.get("fill_night", FILL_COLOR), night)
		if is_instance_valid(_wave):
			_wave.paint(wave_color().srgb_to_linear(), smoothstep(0.3, 0.9, night) * float(_t["wave"]))
		if is_instance_valid(_air):
			# Mgła między kolorem dali a blaskiem, smugi w kolorze blasku. W burzy tarczy nie widać, więc smugi gasną.
			var haze := _env.fog_light_color.lerp(color("glow", night), float(_t["patch_glow"]) * (1.0 - dense)).srgb_to_linear() * _env.fog_light_energy
			var beam := color("glow", night).srgb_to_linear() * _at("sky_light", night)
			_air.paint(haze, _at("patch_alpha", night) * lerpf(1.0, 1.4, maxf(dense, mist)), beam, _at("shaft_alpha", night) * (1.0 - dense) * (1.0 - mist))
	else:
		_calm_mountains()
	_env.adjustment_enabled = true
	_env.adjustment_saturation = lerpf(_t["saturation"], _t.get("saturation_night", _t["saturation"]), night)
	_env.adjustment_contrast = _t["contrast"]
	_env.adjustment_color_correction = null
	_env.glow_intensity = _at("glow", night)
	_env.glow_bloom = _t["bloom"]
	_env.glow_hdr_threshold = _t["threshold"]
	_dn.set_vignette(color("dark") * 0.5, _at("vignette", night))


## Światło i kolor krainy dla shaderów z look.gdshaderinc.
func _apply_materials(night: float) -> void:
	var up := color("up").srgb_to_linear() * _env.ambient_light_energy
	var down := color("dn").srgb_to_linear() * _env.ambient_light_energy
	var tint: Color = palette.get("tint", color("haze").lerp(color("glow"), 0.4))
	tint = Color.from_hsv(tint.h, tint.s, 0.82).srgb_to_linear()
	ShaderGlobals.set_look(up, down, color("glow", night).srgb_to_linear() * float(_t["rim"]), tint, _t["tint"], _disc_dir)


## Szum farby wspólny dla shaderów i Stylize: R miękka chmura, G komórki, B drobne plamy. Liczony raz.
static func paint_image() -> Image:
	if _paint:
		return _paint
	var layers: Array[Image] = []
	for i in 3:
		var n := FastNoiseLite.new()
		n.seed = 11 + i * 5
		n.frequency = [0.012, 0.03, 0.05][i]
		n.fractal_octaves = [4, 3, 2][i]
		if i == 1:
			n.noise_type = FastNoiseLite.TYPE_CELLULAR
			n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
		var layer := n.get_seamless_image(256, 256)
		layer.convert(Image.FORMAT_L8)
		layers.append(layer)
	var r := layers[0].get_data()
	var g := layers[1].get_data()
	var b := layers[2].get_data()
	var data := PackedByteArray()
	data.resize(r.size() * 3)
	for i in r.size():
		data[i * 3] = r[i]
		data[i * 3 + 1] = g[i]
		data[i * 3 + 2] = b[i]
	_paint = Image.create_from_data(256, 256, false, Image.FORMAT_RGB8, data)
	_paint.generate_mipmaps()
	return _paint


## Cosinus promienia tarczy dla shadera nieba; ponad 1 = tarczy nie ma.
static func _disc_cos(degrees: float) -> float:
	return cos(deg_to_rad(degrees)) if degrees > 0.0 else 1.001


func _at(key: String, night: float) -> float:
	return lerpf(_t[key][0], _t[key][1], night)
