class_name LandLook
extends RefCounted
## Wygląd jednej krainy: niebo z wielką tarczą, światło od tarczy, mgła i ekran (docs/Wspolny_wyglad_plan.md).
## Kolory (palette) daje kraina, np. MarshMood.MOODS; wartości liczbowe są tutaj, osobno dla starego i nowego wyglądu.
## DayNight woła apply() na końcu swojego apply(), więc wygląd krainy nadpisuje niebo, mgłę, światło i gradację;
## burza i mgła poziomu II nadal działają.
##
## Przełącznik: krainy przechodzą na nowy wygląd po jednej. Kraina trafia do ACCEPTED dopiero po akceptacji autora,
## a do tego czasu nowy wygląd widać tylko z argumentem "-- look=new" albo po F5 w wersji debug.

## Krainy z nowym wyglądem w grze.
const ACCEPTED: Array[StringName] = []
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
##   disc_radius: promień tarczy w stopniach; aura: blask tuż za jej brzegiem; sheen: im mniej, tym szerszy blask nieba
##   own_light: światło w kolorach krainy up/dn/sun; clear_disc: góry w tle robią miejsce na tarczę
##   rim: jasna krawędź od strony tarczy; tint: ile koloru krainy w materiałach (look.gdshaderinc)
##   fill: ciepłe światło tylko na farmera, od strony kamery (w kadrze wzorcowym robi to latarnia)
##   mist: koc mgły przy ziemi (gęstość); mist_emission: jego świecenie
##   night_glow: ile świecenia roślin (globalne `night`) widać już w dzień
##   lut: siła LUT-u stylu na całym ekranie
const TUNE := {
	&"marsh": {
		"old": {
			"disc_height": 13.0, "light_height": 0.38, "sun_energy": [1.2, 0.5], "sun_white": 0.25, "sun_specular": 0.15,
			"ambient": [1.0, 0.85], "fog": [10.0, 170.0, 65.0, 0.92, 0.75], "fog_scatter": 0.25, "mountain_fog": 0.0042,
			"mist": [0.05, 0.07], "mist_emission": 0.25, "mist_ambient": 0.2, "night_glow": 0.75,
			"saturation": 1.15, "contrast": 1.08, "lut": 0.34, "glow": [1.0, 1.25], "bloom": 0.05, "threshold": 0.9, "vignette": [0.5, 0.35],
			"tonemap": 2, "disc_radius": 8.11, "aura": 0.0, "sheen": 5.0, "own_light": false, "clear_disc": false,
		},
		"new": {
			"disc_height": 15.0, "light_height": 0.38, "sun_energy": [1.15, 0.5], "sun_white": 0.0, "sun_specular": 0.15,
			"ambient": [1.2, 1.0], "fog": [11.0, 145.0, 65.0, 0.85, 0.75], "fog_scatter": 0.07, "mountain_fog": 0.0042,
			"mist": [0.05, 0.07], "mist_emission": 0.25, "mist_ambient": 0.2, "night_glow": 0.75,
			"saturation": 1.15, "contrast": 1.08, "lut": 0.0, "glow": [1.0, 1.25], "bloom": 0.05, "threshold": 0.9, "vignette": [0.36, 0.3],
			"tonemap": 2, "disc_radius": 8.6, "aura": 0.45, "sheen": 2.6, "rim": 0.4, "tint": 0.22, "fill": [0.95, 0.45], "own_light": true, "clear_disc": true,
		},
	},
}
## Jasność nocy względem dnia (te same odcienie).
## Warstwa, na której świeci tylko światło farmera.
const FARMER_LAYER := 1 << 19
const FILL_COLOR := Color(1.0, 0.86, 0.74)
const NIGHT_MUL := {"top": 0.3, "mid": 0.4, "glow": 0.5, "disc": 0.85, "haze": 0.38}
const LUMA := Vector3(0.2126, 0.7152, 0.0722)
const LUT_SIZE := 17

static var _luts := {}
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
var _toward := Vector2(0, -1)
var _disc_dir := Vector3.FORWARD
var _sky: ShaderMaterial
var _fill: OmniLight3D


## Kraina węzła, którego rodzicem jest scena poziomu; &"" = nieznana (np. scena testowa).
static func land_of(node: Node) -> StringName:
	return SCENES.get(node.scene_file_path, &"") if node else &""


## Czy kraina ma od razu startować w nowym wyglądzie. Pytają o to też skrypty krain, zanim coś zbudują, np.
## `if LandLook.wants_new(&"marsh")` wybiera nowe modele i rozsiew. Działa, zanim powstanie DayNight.
## F5 przełącza tylko światło i materiały: modele zostają takie, jak przy starcie poziomu.
static func wants_new(id: StringName) -> bool:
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
	_toward = toward.normalized()
	_mountains = mountains
	viewpoint = from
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
	set_new(dn.is_look_new())


## Stary albo nowy zestaw wartości. Widać go po następnym apply().
func set_new(on: bool) -> void:
	is_new = on
	_t = (TUNE[land]["new" if on else "old"] as Dictionary).duplicate()
	for key: String in overrides:
		_t[key] = overrides[key]
	_disc_dir = Vector3(_toward.x, tan(deg_to_rad(_t["disc_height"])), _toward.y).normalized()
	_sky.set_shader_parameter("dir", _disc_dir)
	_sky.set_shader_parameter("disc_cos", cos(deg_to_rad(_t["disc_radius"])))
	_sky.set_shader_parameter("aura", _t["aura"])
	_sky.set_shader_parameter("sheen", _t["sheen"])
	_env.tonemap_mode = int(_t["tonemap"]) as Environment.ToneMapper
	var fog: Array = _t["fog"]
	_env.fog_depth_begin = fog[0]
	_env.fog_density = fog[3]
	_env.fog_depth_curve = fog[4]
	_env.fog_sun_scatter = _t["fog_scatter"]
	_env.volumetric_fog_ambient_inject = _t["mist_ambient"]
	if on:
		if _paint_tex == null:
			_paint_tex = ImageTexture.create_from_image(paint_image())
		ShaderGlobals.set_look_paint(_paint_tex)
	Stylize.set_film(on, _dn.get_parent())
	_set_fill(on)
	if _mountains:
		_mountains.set("day_fog", _t["mountain_fog"])
		_mountains.set("night_fog", _t["mountain_fog"])
		# Miejsce na tarczę: góry w tle odsuwają się na boki.
		if _t["clear_disc"]:
			_mountains.open_view(viewpoint, _toward, float(_t["disc_radius"]) + 4.0)
		else:
			_mountains.close_view()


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


## Po wyjściu z krainy: góry są wspólne, więc ich mgła wraca do zwykłej.
func leave() -> void:
	_set_fill(false)
	Stylize.set_film(false)
	_calm_mountains()


func _calm_mountains() -> void:
	MountainGen.set_fog_sun(Color.BLACK, Vector3.FORWARD)


## Kolory krainy: top/mid/glow (niebo), disc, haze (dal), dark (cienie), accent, ramp (cztery kolory LUT-u).
func set_palette(id: StringName, colors: Dictionary) -> void:
	palette_id = id
	palette = colors


func color(key: String, night := 0.0) -> Color:
	var c: Color = palette[key]
	if night <= 0.0:
		return c
	c *= lerpf(1.0, NIGHT_MUL[key], night)
	c.a = 1.0
	return c


## Wołane przez DayNight.apply() co klatkę. `w`: pogoda wyprawy (mix, fog_density, scale, fog, light).
func apply(night: float, w: Dictionary, mist: float) -> void:
	if palette.is_empty():
		return
	var storm: float = w["mix"]
	var dense := clampf(float(w["fog_density"]) / 0.035, 0.0, 1.0) * storm
	var storm_fog: Color = (w["fog"] as Color) * lerpf(0.75, 0.3, night)
	ShaderGlobals.set_night(lerpf(_t["night_glow"], 1.0, night))
	for k: String in ["top", "mid", "glow", "disc"]:
		var c := color(k, night).lerp(storm_fog, dense * (0.3 if k == "disc" else 0.7)).srgb_to_linear()
		_sky.set_shader_parameter(k, Vector3(c.r, c.g, c.b))
	_sky.set_shader_parameter("stars", night * (1.0 - storm * 0.8))
	_env.ambient_light_color = color("up").lerp(color("dn"), 0.35) if _t["own_light"] else color("haze")
	_env.ambient_light_energy = _at("ambient", night) * lerpf(1.0, 0.8, dense)
	var fog: Array = _t["fog"]
	_env.fog_light_color = color("haze", night).lerp(storm_fog, dense * 0.7)
	_env.fog_light_energy = 1.0
	_env.fog_density = fog[3]
	_env.fog_depth_end = lerpf(fog[1], fog[2], dense) * lerpf(1.0, 0.65, mist)
	_env.fog_sky_affect = 0.0
	_env.volumetric_fog_albedo = _env.fog_light_color
	_sun.light_color = (color("sun") if _t["own_light"] else color("glow").lerp(Color.WHITE, _t["sun_white"])).lerp(w["light"], storm * 0.6)
	_sun.light_energy = _at("sun_energy", night) * lerpf(1.0, w["scale"], storm)
	_sun.light_specular = _t["sun_specular"]
	_sun.basis = Basis.looking_at(-Vector3(_disc_dir.x, _t["light_height"], _disc_dir.z).normalized())
	if is_new:
		MountainGen.set_fog_sun(_sun.light_color.srgb_to_linear() * _sun.light_energy * float(_t["fog_scatter"]), _sun.basis.z)
		_apply_materials(night)
		if is_instance_valid(_fill):
			_fill.light_energy = _at("fill", night)
	else:
		_calm_mountains()
	_env.adjustment_enabled = true
	_env.adjustment_saturation = _t["saturation"]
	_env.adjustment_contrast = _t["contrast"]
	_env.adjustment_color_correction = _lut(palette_id, palette, _t["lut"])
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


## Koc mgły przy ziemi (FogVolume) w kolorze dali.
func apply_mist(mat: ShaderMaterial, night: float) -> void:
	var haze := color("haze", night)
	mat.set_shader_parameter("density", _at("mist", night))
	mat.set_shader_parameter("albedo", haze)
	mat.set_shader_parameter("emission", haze * float(_t["mist_emission"]))


func _at(key: String, night: float) -> float:
	return lerpf(_t[key][0], _t[key][1], night)


## Jasność trafia na rampę czterech kolorów stylu; piksele w kolorze akcentu zostają przy swoim.
static func _lut(id: StringName, colors: Dictionary, strength: float) -> ImageTexture3D:
	if strength <= 0.0:
		return null
	var key := "%s %.3f" % [id, strength]
	if _luts.has(key):
		return _luts[key]
	var ramp: Array = colors["ramp"]
	var accent: Color = colors["accent"]
	var n := LUT_SIZE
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
				var o := c.lerp(t, strength * (1.0 - keep)).clamp(Vector3.ZERO, Vector3.ONE)
				img.set_pixel(r, g, Color(o.x, o.y, o.z))
		imgs.append(img)
	var tex := ImageTexture3D.new()
	tex.create(Image.FORMAT_RGBA8, n, n, n, false, imgs)
	_luts[key] = tex
	return tex
