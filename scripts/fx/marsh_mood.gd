class_name MarshMood
extends Node
## Nastrój Bagien Mgieł: trzy style (A kwaśny świt, B neonowa mgła, C żar; szkice marsh_mood_sheet_*.png).
## Zasada: ciemny pierwszy plan, świecąca dal, jedna dominanta i jeden akcent. Każdy styl ma swój dzień i swoją noc
## (pora doby nie zmienia stylu, tylko jego jasność). Wielka tarcza stoi na niebie nieruchomo, nad Kościanym Kurhanem,
## i stamtąd pada światło, więc kurhan i drzewa w tamtą stronę są sylwetkami.
## Tu są kolory stylów i materiały bagna. Niebo, mgłę, światło i ekran w tych kolorach ustawia LandLook (kraina "marsh"),
## którego woła DayNight. Styl etapu: STAGE_STYLES; F6 w wersji debug przełącza w locie.
## Materiały roślin (MarshProps) są wspólne z farmą, więc po wyjściu z bagna wracają ich dawne kolory.

const STYLES: Array[StringName] = [&"A", &"B", &"C"]
const STYLE_NAMES := {&"A": "Acid Dawn", &"B": "Neon Mist", &"C": "Ember"}
## Styl na etap bagna (1, 2, 3).
const STAGE_STYLES: Array[StringName] = [&"A", &"A", &"A"]

## top/mid/glow: niebo od góry do blasku przy tarczy; haze: kolor dali; dark: ląd i cienie; accent: kłujący kolor
## (brzeg wody, kwiaty, blizny); up/dn/sun: światło z góry, z dołu i od tarczy (nowy wygląd); scum: rzęsa i mchy; fly: świetliki; ramp: kolory LUT od cieni do świateł.
const MOODS := {
	&"A": {"up": Color("4a9a7c"), "dn": Color("0c2a2c"), "sun": Color("e6ff8a"),
		"top": Color(0.05, 0.17, 0.17), "mid": Color(0.24, 0.45, 0.2), "glow": Color(0.72, 0.95, 0.22), "disc": Color(1.0, 0.95, 0.45),
		"haze": Color(0.2, 0.47, 0.33), "dark": Color(0.045, 0.09, 0.085), "accent": Color(1.0, 0.12, 0.62), "scum": Color(0.45, 0.8, 0.12),
		"fly": Color(0.85, 1.0, 0.4),
		"ramp": [Color(0.01, 0.03, 0.05), Color(0.04, 0.2, 0.2), Color(0.3, 0.6, 0.25), Color(0.95, 1.0, 0.6)]},
	&"B": {"up": Color("4a5cc0"), "dn": Color("0e1038"), "sun": Color("b8ccff"),
		"top": Color(0.05, 0.06, 0.2), "mid": Color(0.18, 0.22, 0.55), "glow": Color(0.5, 0.6, 1.0), "disc": Color(0.85, 0.92, 1.0),
		"haze": Color(0.3, 0.28, 0.66), "dark": Color(0.055, 0.055, 0.13), "accent": Color(1.0, 0.15, 0.7), "scum": Color(0.15, 0.6, 0.95),
		"fly": Color(0.45, 0.9, 1.0),
		"ramp": [Color(0.015, 0.015, 0.06), Color(0.1, 0.1, 0.32), Color(0.35, 0.4, 0.85), Color(0.9, 0.95, 1.0)]},
	&"C": {"up": Color("a8485a"), "dn": Color("2c0c28"), "sun": Color("ffb45a"),
		"top": Color(0.1, 0.06, 0.14), "mid": Color(0.42, 0.13, 0.2), "glow": Color(1.0, 0.45, 0.14), "disc": Color(1.0, 0.8, 0.4),
		"haze": Color(0.5, 0.19, 0.22), "dark": Color(0.085, 0.05, 0.08), "accent": Color(1.0, 0.32, 0.05), "scum": Color(0.8, 0.16, 0.1),
		"fly": Color(1.0, 0.6, 0.2),
		"ramp": [Color(0.03, 0.01, 0.04), Color(0.2, 0.07, 0.17), Color(0.75, 0.28, 0.2), Color(1.0, 0.9, 0.6)]},
}
## Nowy wygląd (LandLook): ziemia i błoto areny w jaśniejszych, mocnych kolorach krainy; cienie robi światło z dołu.
const PAINT := {
	&"A": {"c_mud": Color("22402c"), "c_wet": Color("2a4c34"), "c_moss": Color("3a6a34"), "c_sedge": Color("5c8a3c"), "c_earth": Color("34523a"),
		"c_dry": Color("6a8f40"), "c_heather": Color("4a5c40"), "c_sphagnum": Color("6a5a4a"), "water": Color("1d6468"), "mud": [Color("46401f"), Color("7c6c34")]},
	&"B": {"c_mud": Color("292a3b"), "c_wet": Color("33364a"), "c_moss": Color("464b69"), "c_sedge": Color("676e8e"), "c_earth": Color("3a3e50"),
		"c_dry": Color("7f85a2"), "c_heather": Color("514f67"), "c_sphagnum": Color("564e62"), "water": Color("2a4a96"), "mud": [Color("3c3058"), Color("64528a")]},
	&"C": {"c_mud": Color("40222a"), "c_wet": Color("4c2a2e"), "c_moss": Color("6a3438"), "c_sedge": Color("94503c"), "c_earth": Color("523434"),
		"c_dry": Color("9c6440"), "c_heather": Color("6a3c48"), "c_sphagnum": Color("7a3a3a"), "water": Color("6a2438"), "mud": [Color("4a3020"), Color("85582c")]},
}
## Woda nowego wyglądu (decyzja autora z 2026-12-23, krok 3a): głębia w ciemniejszym tonie krainy (na zielonym bagnie ciemny turkus), płycizna jaśniejsza. [płycizna, głębia] na styl.
const BLUE_DEEP := {&"A": [Color("2b8c86"), Color("0a4560")], &"B": [Color("3f74c4"), Color("161f66")], &"C": [Color("94404e"), Color("4c1428")]}
## Kolor ostrzeżeń w nowym wyglądzie: obrys cienia Bonepickera, pałki przy łęgach, grzbiety pijawek. Na czerwonym bagnie akcent jest
## pomarańczowy jak ziemia, więc ostrzega cytrynowy.
const WARN := {&"A": Color(1.0, 0.12, 0.62), &"B": Color(1.0, 0.15, 0.7), &"C": Color(1.0, 0.92, 0.25)}
## Nalot na kościach przy ziemi.
const BONE_MOSS := {&"A": Color("4c8042"), &"B": Color("3a5a96"), &"C": Color("7a2a30")}
## Stwory i znajdźki, które w danej odmianie zlewają się z tłem: "materiał|model" -> [ciało, znak].
const COATS := {
	&"A": {},
	&"B": {"Feather|shoebill": [Color("b03c78"), Color("f0a8c8")]},
	&"C": {"Scale|basilisk": [Color("1c6a80"), Color("ffd45c")], "Feather|bonepicker": [Color("33408c"), Color("f0dcb8")],
		"BogSkin|bogmaw": [Color("3c3f98"), Color("ffc850")], "ItemIron|m_item_iron": [Color("2a3a66"), Color("a8c8ec")]},
}
## Tylko w nowym wyglądzie. Argument `water=old` pokazuje dawną, oliwkową głębię (do porównań).
var blue_deep := not OS.get_cmdline_user_args().has("water=old")
var style: StringName = &"A"
var _painted_new := false  # wygląd, dla którego ustawione są kolory materiałów
var _m: Dictionary
var _dn: DayNight
var _look: LandLook
var _level: Node3D
var _terrain: MarshTerrain
var _lights: MarshLights
var _rim: ShaderMaterial
var _enemy_rim: ShaderMaterial
var _touched := {}  # ShaderMaterial -> {parametr: wartość sprzed nastroju}


func setup(dn: DayNight, env: Environment, sun: DirectionalLight3D, level: Node3D, player: Node3D, stage: int) -> void:
	name = "Mood"
	_dn = dn
	_level = level
	_terrain = level.get_node("Terrain") as MarshTerrain
	_lights = level.get_node_or_null("Lights") as MarshLights
	# tarcza nad kurhanem (widziana z lądowiska), trochę z boku, żeby wystawała zza szczytu
	var to := (Vector2(_terrain.barrow.x, _terrain.barrow.y) - _terrain.pad_center).normalized().rotated(deg_to_rad(9.0))
	_look = LandLook.new()
	_look.setup(&"marsh", dn, env, sun, to, level.get_node_or_null("Mountains") as MountainRange, _terrain.pad_center)
	dn.look = _look
	# Odbicia są najdroższym efektem bagna (3-4 ms na GTX 1050): połowa kroków, resztę lustra daje niebo.
	env.ssr_max_steps = 16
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
	restore_materials()
	style = id
	_m = MOODS[id]
	_painted_new = _look.is_new
	_look.set_palette(id, _m)
	# W nowym wyglądzie krawędź jest słabsza, żeby nie zalewała farmera zielenią; stwory muszą się nadal odcinać.
	_rim.set_shader_parameter("color", _c("glow") * (0.11 if _painted_new else 0.45))
	_enemy_rim.set_shader_parameter("color", _c("glow").lerp(Color.WHITE, 0.5) * (0.4 if _painted_new else 1.5))
	_enemy_rim.set_shader_parameter("power", 3.5 if _painted_new else 2.2)  # cienka krawędź: szeroka zalewała kolor stworów
	_ground()
	_water()
	_plants()
	if _lights:
		_lights.set_colors(_c("accent"), _c("fly"))
	_dn.apply(GameState.time_of_day)


## F5 (DayNight.set_look_new) zmienia wygląd w locie: kolory materiałów idą za nim.
func _process(_delta: float) -> void:
	if _look and _look.is_new != _painted_new:
		set_style(style)


func _c(key: String) -> Color:
	return _m[key]


## Koc mgły na wodzie w kolorze dali (woła wyprawa).
func apply_mist(mat: ShaderMaterial, night: float) -> void:
	_look.apply_mist(mat, night)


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
	if not _painted_new:
		return
	var paint: Dictionary = PAINT[style]
	for k: String in paint:
		if k.begins_with("c_"):
			_put(mat, k, paint[k])
	var lake := _terrain.get_node_or_null("MudLake") as MeshInstance3D
	if lake:
		_put(lake.material_override as ShaderMaterial, "c_dark", paint["mud"][0])
		_put(lake.material_override as ShaderMaterial, "c_light", paint["mud"][1])


func _water() -> void:
	var mat := _terrain.water_material
	_put(mat, "c_shallow", PAINT[style]["water"] if _painted_new else _c("dark") * 0.7)  # nowa: chłodniejsza od ziemi
	_put(mat, "c_deep", _c("dark") * 0.35)
	_put(mat, "c_scum", _c("scum") * 0.6)
	_put(mat, "c_algae", _c("scum"))
	_put(mat, "c_line", _c("accent"))
	_put(mat, "c_mirror", _c("glow").lerp(Color.WHITE, 0.4) * 0.8)
	if blue_deep and _painted_new:
		_put(mat, "c_shallow", BLUE_DEEP[style][0])
		_put(mat, "c_deep", BLUE_DEEP[style][1])
		_put(mat, "c_deep_own", BLUE_DEEP[style][1])
		_put(mat, "deep_own", 1.0)


## Rośliny, pnie, olbrzymy i kości: ciemniej i w kolorze dali; świecące części w akcencie (mchy w kolorze rzęsy).
## Stworzenia i znajdźki zostają przy swoich kolorach, dzięki temu widać je na tle.
func _plants() -> void:
	var tint := Color(0.6, 0.6, 0.6).lerp(_c("haze"), 0.5) * (1.35 if _painted_new else 1.0)
	var own := _own_bones()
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
				if mat == null or seen.has(mat) or Stylize.base_shader(mat) != MarshProps.SHADER:
					continue
				seen[mat] = true
				if mat in own:
					continue  # kości w nowym wyglądzie mają własny krem i śliwkę, tak samo na kurhanie i w gnieździe
				var base: Variant = _touched[mat]["albedo"] if _touched.has(mat) and (_touched[mat] as Dictionary).has("albedo") else mat.get_shader_parameter("albedo")
				_put(mat, "albedo", (base if base is Color else Color.WHITE) * tint)
				var land: Variant = mat.get_shader_parameter("look_land_k")
				if _painted_new and land != null and float(land) == 0.0:
					_put(mat, "albedo", _c("accent"))  # akcenty (kwiaty, krople, blizny) całe w jednym kolorze
				if mat.get_shader_parameter("glows"):
					var moss: Variant = mat.get_shader_parameter("dangle")
					_put(mat, "glow_color", _c("scum") if moss != null and float(moss) > 0.0 else _c("accent"))
	if _painted_new:
		_claw_tips()
		for bone: ShaderMaterial in own:
			_put(bone, "moss_tint", BONE_MOSS[style])
		_put(MarshProps.material("GiantBone", "m_nest"), "moss_tint", BONE_MOSS[style])
		for key: String in COATS[style]:
			var part := key.split("|")
			var mat := MarshProps.material(part[0], part[1])
			_put(mat, "coat", 1.0)
			_put(mat, "coat_lo", COATS[style][key][0])
			_put(mat, "coat_hi", COATS[style][key][1])


## Pałki-szpony (łęgi pijawek) świecą nocą akcentem krainy, reszta końcówek kolorem fali.
func _claw_tips() -> void:
	for prop: String in ["m_reeds", "m_reeds_giant"]:
		for part: String in ["Cattail", "BellDrop"]:
			_put(MarshProps.material(part, prop), "tip_color", WARN[style])
			_put(MarshProps.material(part, prop), "tip_day", 0.45 if style == &"C" else 0.0)  # tu ginęły na bordowym tle
	_put(MarshProps.material("Leech", "leech"), "tip_color", WARN[style])


## Materiały kości olbrzyma i obgryzionego drewna (MarshFlora): nastrój ich nie barwi.
static func _own_bones() -> Array:
	var out := []
	for prop: String in ["m_rib", "m_rib_broken", "m_vertebra", "m_skull", "m_bone"]:
		out.append(MarshProps.material("GiantBone", prop))
		out.append(MarshProps.material("BoneDark", prop))
	for prop: String in ["m_stump_a", "m_stump_b"]:
		out.append(MarshProps.material("GnawedWood", prop))
		out.append(MarshProps.material("BoneDark", prop))
	return out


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
