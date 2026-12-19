class_name MarshMood
extends Node
## Nastrój Bagien Mgieł: trzy style (A kwaśny świt, B neonowa mgła, C żar; szkice marsh_mood_sheet_*.png).
## Zasada: ciemny pierwszy plan, świecąca dal, jedna dominanta i jeden akcent. Każdy styl ma swój dzień i swoją noc
## (pora doby nie zmienia stylu, tylko jego jasność). Wielka tarcza stoi na niebie nieruchomo, nad Kościanym Kurhanem,
## i stamtąd pada światło, więc kurhan i drzewa w tamtą stronę są sylwetkami.
## DayNight woła apply() na końcu swojego apply(): nastrój nadpisuje niebo, mgłę, światło i gradację; burza
## (Przebudzenie) i mgła poziomu II nadal działają. Styl etapu: STAGE_STYLES; F6 w wersji debug przełącza w locie.
## Materiały roślin (MarshProps) są wspólne z farmą, więc po wyjściu z bagna wracają ich dawne kolory.

const STYLES: Array[StringName] = [&"A", &"B", &"C"]
const STYLE_NAMES := {&"A": "Acid Dawn", &"B": "Neon Mist", &"C": "Ember"}
## Styl na etap bagna (1, 2, 3).
const STAGE_STYLES: Array[StringName] = [&"A", &"A", &"A"]

## top/mid/glow: niebo od góry do blasku przy tarczy; haze: kolor dali; dark: ląd i cienie; accent: kłujący kolor
## (brzeg wody, kwiaty, blizny); scum: rzęsa i mchy; fly: świetliki; ramp: kolory LUT od cieni do świateł.
const MOODS := {
	&"A": {"top": Color(0.05, 0.17, 0.17), "mid": Color(0.24, 0.45, 0.2), "glow": Color(0.72, 0.95, 0.22), "disc": Color(1.0, 0.95, 0.45),
		"haze": Color(0.2, 0.47, 0.33), "dark": Color(0.045, 0.09, 0.085), "accent": Color(1.0, 0.12, 0.62), "scum": Color(0.45, 0.8, 0.12),
		"fly": Color(0.85, 1.0, 0.4),
		"ramp": [Color(0.01, 0.03, 0.05), Color(0.04, 0.2, 0.2), Color(0.3, 0.6, 0.25), Color(0.95, 1.0, 0.6)]},
	&"B": {"top": Color(0.05, 0.06, 0.2), "mid": Color(0.18, 0.22, 0.55), "glow": Color(0.5, 0.6, 1.0), "disc": Color(0.85, 0.92, 1.0),
		"haze": Color(0.3, 0.28, 0.66), "dark": Color(0.055, 0.055, 0.13), "accent": Color(1.0, 0.15, 0.7), "scum": Color(0.15, 0.6, 0.95),
		"fly": Color(0.45, 0.9, 1.0),
		"ramp": [Color(0.015, 0.015, 0.06), Color(0.1, 0.1, 0.32), Color(0.35, 0.4, 0.85), Color(0.9, 0.95, 1.0)]},
	&"C": {"top": Color(0.1, 0.06, 0.14), "mid": Color(0.42, 0.13, 0.2), "glow": Color(1.0, 0.45, 0.14), "disc": Color(1.0, 0.8, 0.4),
		"haze": Color(0.5, 0.19, 0.22), "dark": Color(0.085, 0.05, 0.08), "accent": Color(1.0, 0.32, 0.05), "scum": Color(0.8, 0.16, 0.1),
		"fly": Color(1.0, 0.6, 0.2),
		"ramp": [Color(0.03, 0.01, 0.04), Color(0.2, 0.07, 0.17), Color(0.75, 0.28, 0.2), Color(1.0, 0.9, 0.6)]},
}
## Jasność nocy względem dnia (te same odcienie, akcent i rzęsa zostają pełne).
const NIGHT_MUL := {"top": 0.3, "mid": 0.4, "glow": 0.5, "disc": 0.85, "haze": 0.38}
## Ile świecenia roślin (globalne `night`) widać już w dzień.
const DAY_GLOW := 0.75
const DISC_HEIGHT := 13.0
const LUMA := Vector3(0.2126, 0.7152, 0.0722)
const LUT_SIZE := 17
const LUT_STRENGTH := 0.34

static var _luts := {}

var style: StringName = &"A"
var _m: Dictionary
var _dn: DayNight
var _env: Environment
var _sun: DirectionalLight3D
var _level: Node3D
var _terrain: MarshTerrain
var _lights: MarshLights
var _sky: ShaderMaterial
var _rim: ShaderMaterial
var _enemy_rim: ShaderMaterial
var _disc_dir := Vector3.FORWARD
var _touched := {}  # ShaderMaterial -> {parametr: wartość sprzed nastroju}


func setup(dn: DayNight, env: Environment, sun: DirectionalLight3D, level: Node3D, player: Node3D, stage: int) -> void:
	name = "Mood"
	_dn = dn
	_env = env
	_sun = sun
	_level = level
	_terrain = level.get_node("Terrain") as MarshTerrain
	_lights = level.get_node_or_null("Lights") as MarshLights
	# tarcza nad kurhanem (widziana z lądowiska), trochę z boku, żeby wystawała zza szczytu
	var to := (Vector2(_terrain.barrow.x, _terrain.barrow.y) - _terrain.pad_center).normalized().rotated(deg_to_rad(9.0))
	_disc_dir = Vector3(to.x, tan(deg_to_rad(DISC_HEIGHT)), to.y).normalized()
	_sky = ShaderMaterial.new()
	_sky.shader = preload("res://art/materials/marsh_sky.gdshader")
	_sky.set_shader_parameter("dir", _disc_dir)
	_sky.set_shader_parameter("noise_tex", preload("res://art/materials/ground_noise.tres"))
	var sky := Sky.new()
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.sky_material = _sky
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_depth_begin = 10.0
	_env.fog_depth_curve = 0.75
	_env.fog_sun_scatter = 0.25
	_env.volumetric_fog_ambient_inject = 0.2
	# Odbicia są najdroższym efektem bagna (3-4 ms na GTX 1050): połowa kroków, resztę lustra daje niebo.
	_env.ssr_max_steps = 16
	var mountains := level.get_node_or_null("Mountains")
	if mountains:
		mountains.set("day_fog", 0.0042)
		mountains.set("night_fog", 0.0042)
	_rim = _rim_material(3.0)
	_enemy_rim = _rim_material(2.2)
	_overlay(player.get_node("Visual"), _rim)
	for child in level.get_children():
		_on_spawn(child)
	level.child_entered_tree.connect(_on_spawn)
	set_style(STAGE_STYLES[clampi(stage, 1, STAGE_STYLES.size()) - 1])


func _exit_tree() -> void:
	restore_materials()


## Dawne kolory materiałów wspólnych z farmą.
func restore_materials() -> void:
	for mat: ShaderMaterial in _touched:
		for k: String in _touched[mat]:
			mat.set_shader_parameter(k, _touched[mat][k])
	_touched.clear()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if OS.is_debug_build() and key and key.pressed and not key.echo and key.physical_keycode == KEY_F6:
		next_style()


func next_style() -> void:
	set_style(STYLES[(STYLES.find(style) + 1) % STYLES.size()])


func set_style(id: StringName) -> void:
	style = id
	_m = MOODS[id]
	_rim.set_shader_parameter("color", _c("glow") * 0.45)
	_enemy_rim.set_shader_parameter("color", _c("glow").lerp(Color.WHITE, 0.5) * 1.5)
	_ground()
	_water()
	_plants()
	if _lights:
		_lights.set_colors(_c("accent"), _c("fly"))
	_dn.apply(GameState.time_of_day)


func _c(key: String) -> Color:
	return _m[key]


func _at(key: String, night: float) -> Color:
	var c := _c(key) * lerpf(1.0, NIGHT_MUL[key], night)
	c.a = 1.0
	return c


## Wołane przez DayNight.apply() co klatkę. `w`: pogoda wyprawy (mix, fog_density, scale, fog, light).
func apply(night: float, w: Dictionary, mist: float) -> void:
	var storm: float = w["mix"]
	var dense := clampf(float(w["fog_density"]) / 0.035, 0.0, 1.0) * storm
	var storm_fog: Color = (w["fog"] as Color) * lerpf(0.75, 0.3, night)
	ShaderGlobals.set_night(lerpf(DAY_GLOW, 1.0, night))
	for k: String in ["top", "mid", "glow", "disc"]:
		var c := _at(k, night).lerp(storm_fog, dense * (0.3 if k == "disc" else 0.7)).srgb_to_linear()
		_sky.set_shader_parameter(k, Vector3(c.r, c.g, c.b))
	_sky.set_shader_parameter("stars", night * (1.0 - storm * 0.8))
	_env.ambient_light_color = _c("haze")
	_env.ambient_light_energy = lerpf(1.0, 0.85, night) * lerpf(1.0, 0.8, dense)
	_env.fog_light_color = _at("haze", night).lerp(storm_fog, dense * 0.7)
	_env.fog_light_energy = 1.0
	_env.fog_density = 0.92
	_env.fog_depth_end = lerpf(170.0, 65.0, dense) * lerpf(1.0, 0.65, mist)
	_env.fog_sky_affect = 0.0
	_env.volumetric_fog_albedo = _env.fog_light_color
	_sun.light_color = _c("glow").lerp(Color.WHITE, 0.25).lerp(w["light"], storm * 0.6)
	_sun.light_energy = lerpf(1.2, 0.5, night) * lerpf(1.0, w["scale"], storm)
	_sun.light_specular = 0.15
	_sun.basis = Basis.looking_at(-Vector3(_disc_dir.x, 0.38, _disc_dir.z).normalized())
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 1.15
	_env.adjustment_contrast = 1.08
	_env.adjustment_color_correction = lut(style)
	_env.glow_intensity = lerpf(1.0, 1.25, night)
	_env.glow_bloom = 0.05
	_env.glow_hdr_threshold = 0.9
	var vig := _dn._vignette.material as ShaderMaterial
	_dn._vignette.visible = true
	vig.set_shader_parameter("tint", _c("dark") * 0.5)
	vig.set_shader_parameter("amount", lerpf(0.5, 0.35, night))


## Koc mgły na wodzie w kolorze dali (rzadszy niż mleczna mgła sprzed nastroju, żeby plany się nie zlewały).
func apply_mist(mat: ShaderMaterial, night: float) -> void:
	var haze := _at("haze", night)
	mat.set_shader_parameter("density", lerpf(0.05, 0.07, night))
	mat.set_shader_parameter("albedo", haze)
	mat.set_shader_parameter("emission", haze * 0.25)


# --- Materiały ----------------------------------------------------------------

func _put(mat: ShaderMaterial, key: String, value: Variant) -> void:
	if not _touched.has(mat):
		_touched[mat] = {}
	if not (_touched[mat] as Dictionary).has(key):
		_touched[mat][key] = mat.get_shader_parameter(key)
	mat.set_shader_parameter(key, value)


func _ground() -> void:
	var mat := _terrain.floor_material
	var dark := _c("dark")
	var haze := _c("haze")
	for k: String in ["c_mud", "c_earth"]:
		_put(mat, k, dark)
	_put(mat, "c_wet", dark.lerp(haze, 0.14))
	_put(mat, "c_moss", dark.lerp(haze, 0.25))
	_put(mat, "c_sedge", dark.lerp(haze, 0.5))
	_put(mat, "c_dry", dark.lerp(haze, 0.55))
	_put(mat, "c_heather", dark.lerp(_c("accent"), 0.2))
	_put(mat, "c_sphagnum", dark.lerp(_c("accent"), 0.25))
	_put(mat, "c_glow", _c("scum"))
	_put(mat, "c_spark", _c("accent"))


func _water() -> void:
	var mat := _terrain.water_material
	_put(mat, "c_shallow", _c("dark") * 0.7)
	_put(mat, "c_deep", _c("dark") * 0.35)
	_put(mat, "c_scum", _c("scum") * 0.6)
	_put(mat, "c_algae", _c("scum"))
	_put(mat, "c_line", _c("accent"))
	_put(mat, "c_mirror", _c("glow").lerp(Color.WHITE, 0.4) * 0.8)


## Rośliny, pnie, olbrzymy i kości: ciemniej i w kolorze dali; świecące części w akcencie (mchy w kolorze rzęsy).
## Stworzenia i znajdźki zostają przy swoich kolorach, dzięki temu widać je na tle.
func _plants() -> void:
	var tint := Color(0.6, 0.6, 0.6).lerp(_c("haze"), 0.5)
	var seen := {}
	for group: String in ["Details", "Titans", "Landmarks"]:
		var root := _level.get_node_or_null(group)
		if root == null:
			continue
		for n in root.find_children("*", "GeometryInstance3D", true, false):
			var mesh: Mesh = null
			if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh:
				mesh = (n as MultiMeshInstance3D).multimesh.mesh
			elif n is MeshInstance3D:
				mesh = (n as MeshInstance3D).mesh
			if mesh == null:
				continue
			for s in mesh.get_surface_count():
				var mat: ShaderMaterial = null
				if n is MeshInstance3D:
					mat = (n as MeshInstance3D).get_active_material(s) as ShaderMaterial
				else:
					mat = mesh.surface_get_material(s) as ShaderMaterial
				if mat == null or seen.has(mat) or mat.shader != MarshProps.SHADER:
					continue
				seen[mat] = true
				var base: Variant = _touched[mat]["albedo"] if _touched.has(mat) else mat.get_shader_parameter("albedo")
				_put(mat, "albedo", (base if base is Color else Color.WHITE) * tint)
				if mat.get_shader_parameter("glows"):
					var moss: Variant = mat.get_shader_parameter("dangle")
					_put(mat, "glow_color", _c("scum") if moss != null and float(moss) > 0.0 else _c("accent"))


# --- Jasna krawędź farmera i stworzeń ------------------------------------------

func _rim_material(power: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://art/materials/rim_overlay.gdshader")
	m.set_shader_parameter("power", power)
	return m


func _on_spawn(node: Node) -> void:
	if not node.is_node_ready():
		await node.ready
	if not is_instance_valid(node):
		return
	if node is Creature or node is Critter or node.is_in_group("forest_creature") or node.is_in_group("shoebill"):
		_overlay(node, _enemy_rim)


func _overlay(root: Node, mat: ShaderMaterial) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.has_meta("no_outline") or mi.material_overlay != null:
			continue
		mi.material_overlay = mat
		mi.set_meta(&"overlay", mat)  # Outline przywraca tę nakładkę


# --- LUT ------------------------------------------------------------------------

## Jasność trafia na rampę czterech kolorów stylu; piksele w kolorze akcentu zostają przy swoim.
static func lut(id: StringName) -> ImageTexture3D:
	if _luts.has(id):
		return _luts[id]
	var ramp: Array = MOODS[id]["ramp"]
	var accent: Color = MOODS[id]["accent"]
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
				var o := c.lerp(t, LUT_STRENGTH * (1.0 - keep)).clamp(Vector3.ZERO, Vector3.ONE)
				img.set_pixel(r, g, Color(o.x, o.y, o.z))
		imgs.append(img)
	var tex := ImageTexture3D.new()
	tex.create(Image.FORMAT_RGBA8, n, n, n, false, imgs)
	_luts[id] = tex
	return tex
