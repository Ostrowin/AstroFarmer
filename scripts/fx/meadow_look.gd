class_name MeadowLook
extends Node3D
## Nowy wygląd łąki (docs/Laka_nowy_styl_plan.md, kroki 4-8): miodowa ziemia z jasnymi polanami, szeroka trawa,
## trzy drzewa łąki, skały i flora oraz wielkie ozdoby w nazwanych miejscach.
## Działa tylko z nowym wyglądem krainy (LandLook, F5 albo "-- look=new"); w starym niczego nie buduje.
## W grze są tylko części przyjęte przez autora (ACCEPTED). Resztę pokazują tests/_meadow_shots.tscn i _meadow_map.tscn
## z "meadow=new". Układ wynika z ziarna wyprawy, tak jak stary rozsiew.

## Nowy wygląd się włączył albo wyłączył (wyprawa podmienia wtedy drapieżnika).
signal switched(on: bool)

## Części: ziemia z trawą, drzewa i skały, ozdoby nazwanych miejsc, góry z łukiem, krater.
const ALL: Array[StringName] = [&"ground", &"plants", &"places", &"horizon", &"crater"]
## Krater przyjęty 2026-12-28, ziemia i trawa 2026-12-30, trzy drzewa ze skałami i florą 2026-12-31. Kolejne części dopisuj dopiero po zgodzie autora.
const ACCEPTED: Array[StringName] = [&"ground", &"plants", &"crater"]

const GROUND := preload("res://art/materials/meadow_ground.gdshader")
const RIBBON := preload("res://art/materials/land_ribbon.gdshader")
const HALO := preload("res://art/materials/night_halo.gdshader")
const MOUNTAIN := preload("res://art/materials/land_mountain.gdshader")
const TREES := "res://art/models/nature/meadow_trees.scn"
const OLD_GROUND := "ground_meadow.tres"
## Stary rozsiew: znika razem z kolizją.
const OLD_NATURE := ["Trees", "Rocks", "TreeScatter", "GroveScatter", "RockScatter", "HillTrees", "ShrubScatter"]
## Bez nowych drzew znikają tylko te stare, które stałyby w kraterze (metry od środka).
const CRATER_ROOM := 21.0
## Tak samo przy norze: śpiący Weepstalker ma koronę szeroką na 7 m.
const DEN_ROOM := 6.5

## Wszystkie części naraz: tylko do prób i testów, ustawiane przed wczytaniem łąki.
static var preview := false

const HALF := 190.0
const MAP_HALF := 200.0      # metry: połowa boku mapy ziemi i trawy
const MAP_PX := 800
const CHUNK := 8.0
const NEAR := 13.0
const FAR := 58.0
const PATCHES := 5           # ile gotowych łat trawy na kolor

## Trawa: miodowa, różowa, morska.
const TIP: Array[Color] = [Color("dca03a"), Color("d8627a"), Color("44a498")]
const ROOT: Array[Color] = [Color("a45c28"), Color("8c3058"), Color("1c6474")]

## Nocą cała trawa ciemnieje w granat i fiolet; bez tego miodowa robi się oliwkowa. Własny kolor zostaje na czubkach.
const NIGHT_GRASS := Color("5a4cc0")
## To samo dla górnej, nieświecącej części wstęg.
const NIGHT_RIBBON := Color("6a3c9c", 0.8)
## O ile nocą kolory drzew, skał i korala oddalają się od szarości (noc nr 5, wybrana przez autora 2026-12-31). W dzień 0.
const NIGHT_COLOR := 0.4
## Nocna poświata na krawędziach (land_ribbon.gdshader). Śpiący Weepstalker ma taką samą jak drzewa, żeby się nie zdradzał.
const EDGE := 2.6
## Wstęgi bliżej niż tyle metrów od linii kamera - farmer unoszą się jak kurtyna.
const CURTAIN := 1.5

## Części: [ciemny, jasny].
const PALETTES := {
	"ribbon_red": [["1e2050", "44488c"], ["8c2c58", "f0607a"], ["c4504c", "ff9a6c"]],
	"ribbon_gold": [["1e2050", "44488c"], ["c87430", "ffc84c"], ["dc9a48", "ffe69a"]],
	"parasol": [["1e2050", "44488c"], ["442c84", "9a68e0"], ["5a48a0", "d8c4e8"], ["3040d8", "6a7cff"]],
	"lantern": [["1e2050", "44488c"], ["1c4870", "48a4b0"], ["3040d8", "6a7cff"]],
	"coral": [["1a4668", "2a86a4"], ["22789c", "58c8c0"], ["e0a040", "ffe08a"]],
	"curl": [["1c4870", "3c8ca0"], ["30b8b0", "70f0e0"]],
	"boulder": [["38325c", "746c9c"], [], [], [], [], ["c87c34", "f0b848"]],
	"pillar": [["322c56", "6c6496"], [], [], [], [], ["c87c34", "f0b848"]],
	"crystal": [["3040d8", "7c8cff"], ["38325c", "746c9c"]],
}
const OWN := ["ribbon", "parasol", "lantern"]
const OWN_VARIANTS := {"ribbon": 3, "parasol": 3, "lantern": 2}
const OWN_RANGES := [24.0, 54.0, 124.0]
## Pień [promień, wysokość] w skali 1. Trzy drzewa łąki mają krzywe pnie, więc środek i promień kolizji bierze z siatki _trunk().
const TRUNK := {"ribbon": [0.75, 3.0], "parasol": [0.6, 3.0], "lantern": [0.8, 3.0], "curl": [0.2, 2.0]}

## Wielkie ozdoby: gatunek, paleta, wariant, miejsce względem znacznika, obrót, skala, przechył (radiany, w stronę osi X po obrocie).
const DECOR := {
	"Pillars": [
		["pillar", "pillar", 0, Vector2(0, -3), 0.4, 3.1, 0.13], ["pillar", "pillar", 1, Vector2(9.5, 1.5), 2.0, 3.3, -0.2], ["pillar", "pillar", 0, Vector2(-9.0, 3.0), 4.2, 2.2, 0.24],
		["pillar", "pillar", 1, Vector2(-5.0, -13.0), 1.0, 2.4, 0.1], ["pillar", "pillar", 0, Vector2(12.0, -11.0), 5.4, 1.8, -0.28], ["boulder", "boulder", 0, Vector2(4.0, 9.0), 0.5, 2.4, 0.0], ["boulder", "boulder", 1, Vector2(-13.5, -5.0), 2.2, 1.9, 0.0],
	],
	"Coral": [
		["coral", "coral", 2, Vector2(0, 0), 0.0, 4.4, 0.05], ["coral", "coral", 0, Vector2(9.0, -4.0), 1.0, 2.8, -0.08], ["coral", "coral", 1, Vector2(-8.5, 4.5), 2.4, 3.2, 0.1], ["coral", "coral", 1, Vector2(5.5, 9.5), 4.0, 2.1, 0.0],
		["coral", "coral", 0, Vector2(-7.0, -8.5), 5.0, 2.3, 0.06], ["coral", "coral", 2, Vector2(13.5, 5.0), 3.0, 1.7, 0.0], ["boulder", "boulder", 2, Vector2(-1.5, 12.0), 1.2, 2.2, 0.0],
	],
	"Crystals": [
		["boulder", "boulder", 0, Vector2(0, 0), 0.2, 2.6, 0.0], ["crystal", "crystal", 0, Vector2(-1.0, -5.5), 1.6, 5.2, 0.12], ["crystal", "crystal", 1, Vector2(6.0, -1.5), 0.0, 4.2, -0.3], ["crystal", "crystal", 0, Vector2(-6.5, 1.0), 3.1, 3.8, -0.28],
		["crystal", "crystal", 1, Vector2(2.0, 6.5), 4.7, 2.8, -0.2], ["crystal", "crystal", 0, Vector2(-10.5, -7.5), 2.2, 2.0, 0.1], ["crystal", "crystal", 1, Vector2(11.5, 6.0), 5.3, 1.8, -0.15],
	],
	"Fronds": [
		["curl", "curl", 0, Vector2(0, 0), 0.6, 5.4, 0.08], ["curl", "curl", 1, Vector2(6.0, -4.0), 2.6, 6.2, -0.12], ["curl", "curl", 0, Vector2(-6.5, 3.0), 4.0, 4.2, 0.18], ["curl", "curl", 0, Vector2(4.0, 8.0), 5.2, 3.2, 0.0],
		["curl", "curl", 1, Vector2(-4.5, -8.0), 1.4, 4.4, 0.1], ["curl", "curl", 0, Vector2(11.5, 4.5), 3.4, 2.4, -0.2], ["curl", "curl", 1, Vector2(-12.0, -3.5), 0.0, 2.8, 0.0], ["boulder", "boulder", 1, Vector2(9.5, -10.0), 0.8, 1.7, 0.0],
	],
	"Parasols": [
		["parasol", "parasol", 2, Vector2(0, 0), 0.5, 2.3, 0.0], ["parasol", "parasol", 0, Vector2(12.0, -3.0), 3.4, 1.8, 0.06], ["parasol", "parasol", 1, Vector2(-11.0, 3.5), 1.6, 2.0, 0.0], ["parasol", "parasol", 1, Vector2(5.5, 11.5), 4.6, 1.2, 0.0],
		["parasol", "parasol", 0, Vector2(-6.0, -11.0), 0.2, 1.35, -0.08],
	],
	"ArchView": [
		["pillar", "pillar", 0, Vector2(-9.0, -15.0), 2.8, 2.6, 0.12], ["boulder", "boulder", 1, Vector2(-6.5, 13.5), 0.9, 2.6, 0.0], ["boulder", "boulder", 2, Vector2(5.0, -7.0), 0.0, 1.9, 0.0], ["curl", "curl", 0, Vector2(-11.0, 17.0), 3.6, 3.4, 0.0], ["crystal", "crystal", 0, Vector2(-12.5, -11.0), 1.0, 1.7, 0.0],
	],
	"Ribbons": [
		["ribbon", "ribbon_red", 2, Vector2(0, 0), 0.4, 1.95, 0.0], ["ribbon", "ribbon_gold", 1, Vector2(13.0, 5.0), 2.0, 1.35, 0.0], ["ribbon", "ribbon_red", 0, Vector2(-12.5, 6.0), 3.6, 1.4, 0.0], ["ribbon", "ribbon_red", 1, Vector2(4.0, -14.0), 5.0, 1.15, 0.0],
		["ribbon", "ribbon_gold", 0, Vector2(-9.0, -11.0), 1.2, 1.2, 0.0], ["ribbon", "ribbon_gold", 2, Vector2(6.0, 15.5), 4.2, 1.1, 0.0],
	],
}
## Jasna polana w każdym miejscu (promień); krater ma własne dno.
const PLACE_GLADE := {"Pillars": 8.5, "Coral": 7.0, "Crystals": 9.5, "Fronds": 7.5, "Parasols": 10.0, "ArchView": 15.0, "Ribbons": 6.0}
## Góry z biblioteki farmy w kolorach łąki, bez muszli: [stopnie od północy, metry, siatka, skala, obrót].
const HORIZON := [[22.0, 330.0, "tower0", 1.0, 0.4], [40.0, 410.0, "tower2", 1.2, 1.0], [75.0, 380.0, "dome0", 1.0, 0.0], [112.0, 340.0, "tower1", 0.9, 2.0], [150.0, 400.0, "tower0", 1.2, 2.2],
	[196.0, 345.0, "tower2", 0.8, 0.3], [222.0, 420.0, "dome0", 0.9, 1.0], [312.0, 400.0, "tower1", 1.15, 0.7], [338.0, 420.0, "tower2", 1.0, 1.6]]
const ARCH_AT := Vector2(-300, 0)

## Arkusz sylwetek: zamiast rozsiewu i ozdób rząd wszystkich drzew łąki.
static var lineup := false
var active := false
var counts := {}
var _parts: Array[StringName] = []
var _day_night: DayNight
var _old: Array[Node3D] = []      # stare rzeczy schowane w nowym wyglądzie
var _level: Node3D
var _terrain: TerrainRing
var _env: Environment
var _rng := RandomNumberGenerator.new()
var _grid := ScatterGrid.new(8.0)
var _glades: Array[Vector3] = []  # x, z, promień
var _spots: Array[Vector2] = []   # znajdźki, krzewy i artefakty
var _own := {}
var _trunks := {}
var _mats := {}
var _halo_mesh: PlaneMesh
var _halos: Array[MeshInstance3D] = []  # nocna poświata pod znajdźkami i krzewami
var _colors := {}                 # materiał -> [low, high] w dzień
var _colors_night := 0.0          # pora, dla której kolory są ustawione
var _ground: ShaderMaterial
var _old_ground: Material
var _hills_meshes: Array[MeshInstance3D] = []
var _rocks: Array[ShaderMaterial] = []
var _big := _noise(11, 0.013)
var _tone := _noise(23, 0.016)
var _small := _noise(37, 0.09)


## `level`: węzeł Level łąki, `env`: środowisko sceny (kolor mgły dla gór).
func setup(level: Node3D, env: Environment, day_night: DayNight) -> void:
	_level = level
	_env = env
	_day_night = day_night
	_follow()


func _follow() -> void:
	var on := _day_night.is_look_new()
	if on == active:
		return
	active = on
	if on and _parts.is_empty():
		_parts = ALL if preview else ACCEPTED
		_build()
	for node in get_children():
		if node is Node3D:
			(node as Node3D).visible = on
			node.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	for node in _old:
		node.visible = not on
		node.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	_halos = _halos.filter(func(n: Variant) -> bool: return is_instance_valid(n))
	for halo in _halos:
		halo.visible = on
	(_level.get_node("Bioluminescence") as Bioluminescence).set_air_round(on)
	if _ground:
		for mi: MeshInstance3D in _hills_meshes:
			mi.material_override = _ground if on else _old_ground
		(_level.get_node("Bioluminescence") as Bioluminescence).set_ground_hidden(on)
	switched.emit(on)


func _build() -> void:
	_rng.seed = Seeds.derive(Seeds.level(), "MeadowLook")
	for n: FastNoiseLite in [_big, _tone, _small]:
		n.seed += Seeds.level() % 100000
	var library := (load(TREES) as PackedScene).instantiate()
	for mi: MeshInstance3D in library.get_children():
		_own[String(mi.name)] = mi.mesh
	library.free()
	_terrain = _level.get_node("Hills") as TerrainRing
	var center := _flat(_level.get_node("Places/Crater"))
	var den := _flat(_level.get_node("DenSpot"))
	for part: String in OLD_NATURE:
		var node := _level.get_node(part) as Node3D
		if _parts.has(&"plants"):
			_old.append(node)
		elif _parts.has(&"crater"):
			for child in node.get_children():
				if child is Node3D and (_flat(child).distance_to(center) < CRATER_ROOM or _flat(child).distance_to(den) < DEN_ROOM):
					_old.append(child as Node3D)
	if _parts.has(&"horizon"):
		_old.append(_level.get_node("Mountains") as Node3D)
	_find_glades()
	if _parts.has(&"ground"):
		_paint_ground()
	if lineup:
		var i := 0
		for kind: String in OWN:
			for variant in int(OWN_VARIANTS[kind]):
				_put(kind, kind if kind != "ribbon" else ["ribbon_red", "ribbon_gold", "ribbon_red"][variant], variant, Vector2(56.0 + [0.0, 13.5, 27.0, 38.0, 47.0, 56.0, 65.0, 73.5][i], -20.0), 0.0, 1.35 if kind == "ribbon" else 1.25, 0.0)
				i += 1
	else:
		if _parts.has(&"places"):
			_decorate()
		if _parts.has(&"crater"):
			_add_crater()
		if _parts.has(&"plants"):
			_scatter()
			_hills()
	if _parts.has(&"horizon"):
		_horizon()
	for node in _level.get_children():
		_halo(node)
	_level.child_entered_tree.connect(_halo, CONNECT_DEFERRED)  # poziom II i łupy pojawiają się później


## W ciemną noc każda znajdźka i krzew mają pod sobą miękką plamę światła w swoim kolorze.
func _halo(node: Variant) -> void:
	if not is_instance_valid(node) or not (node is Pickup or node is WildBush) or node.has_node("NightHalo"):
		return
	if _halo_mesh == null:
		_halo_mesh = PlaneMesh.new()
		_halo_mesh.size = Vector2.ONE * 2.8
		_halo_mesh.material = ShaderMaterial.new()
		(_halo_mesh.material as ShaderMaterial).shader = HALO
	var mi := MeshInstance3D.new()
	mi.name = "NightHalo"
	mi.mesh = _halo_mesh
	mi.position.y = 0.07
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 45.0
	mi.visible = active
	mi.set_meta(&"no_outline", true)
	node.add_child(mi)
	var tint: Color = (node as Pickup).color if node is Pickup else Color("8fa8ff")
	mi.set_instance_shader_parameter(&"color", tint.lerp(Color.WHITE, 0.15))
	_halos.append(mi)


func _exit_tree() -> void:
	LandFlora.close()
	LandGrass.close()


func _process(_delta: float) -> void:
	_follow()
	if not active:
		return
	_night_colors()
	var c := _env.fog_light_color.srgb_to_linear() * _env.fog_light_energy
	for m in _rocks:
		m.set_shader_parameter("fog_color", Vector3(c.r, c.g, c.b))
	if _ground == null:
		return
	_ground.set_shader_parameter("fog_color", Vector3(c.r, c.g, c.b))
	_ground.set_shader_parameter("fog_range", Vector4(_env.fog_depth_begin, _env.fog_depth_end, _env.fog_density if _env.fog_enabled else 0.0, _env.fog_depth_curve))


## Nocą mocniejsze kolory drzew, skał i korala; ta sama krzywa zmierzchu co w LandLook.
func _night_colors() -> void:
	var night := smoothstep(0.45, 1.0, GameState.night_amount(GameState.time_of_day))
	if absf(night - _colors_night) < 0.02 and (night == _colors_night or (night > 0.0 and night < 1.0)):
		return
	_colors_night = night
	for m: ShaderMaterial in _colors:
		for i in 2:
			m.set_shader_parameter(["low", "high"][i], strong(_colors[m][i], NIGHT_COLOR * night))


## Te same barwy i jasność, nasycenie bliżej pełnego o `amount` (0..1).
static func strong(colors: PackedColorArray, amount: float) -> PackedColorArray:
	var out := colors.duplicate()
	for i in out.size():
		out[i] = Color.from_hsv(out[i].h, lerpf(out[i].s, 1.0, amount), out[i].v, out[i].a)
	return out


# --- Ziemia -----------------------------------------------------------------------

func _find_glades() -> void:
	for spot: Array in [["EvacBeacon", 8.5], ["Den", 11.0]]:
		_glade(_flat(_level.get_node(spot[0])), spot[1])
		_grid.add(_glades[-1].x, _glades[-1].y, float(spot[1]) + 5.0)
	_glade(Vector2(-54, 0), 6.5)
	_grid.add(-54, 0, 12.0)
	for spot in _level.get_node("Places").get_children():
		if PLACE_GLADE.has(String(spot.name)):
			_glade(_flat(spot), PLACE_GLADE[String(spot.name)])
	# Każda znajdźka leży na jasnym kawałku ziemi, żeby nie ginęła w trawie.
	for group: String in ["PickupSpots", "BushSpots", "ArtifactSpots"]:
		var root := _level.get_node_or_null(group)
		if root:
			for spot in root.get_children():
				_spots.append(_flat(spot))
				_glade(_flat(spot), _rng.randf_range(1.7, 2.8))
				_grid.add(_glades[-1].x, _glades[-1].y, 2.4)
	# Wielkie polany złożone z dwóch, trzech kół, żeby żadna nie była okrągła.
	for i in 26:
		var c := Vector2(_rng.randf_range(-175, 175), _rng.randf_range(-175, 175))
		var r := _rng.randf_range(3.0, 5.5)
		for k in 3:
			_glade(c, r)
			_grid.add(c.x, c.y, r * 0.8)
			c += Vector2.from_angle(_rng.randf() * TAU) * r * 0.95
			r *= _rng.randf_range(0.6, 0.9)


func _glade(at: Vector2, r: float) -> void:
	_glades.append(Vector3(at.x, at.y, r))


func _paint_ground() -> void:
	var step := MAP_HALF * 2.0 / MAP_PX
	var best := PackedFloat32Array()
	best.resize(MAP_PX * MAP_PX)
	best.fill(4.2)
	for g in _glades:
		var reach := g.z + 4.2
		var from := Vector2i(((Vector2(g.x - reach, g.y - reach) + Vector2.ONE * MAP_HALF) / step).floor()).clampi(0, MAP_PX - 1)
		var to := Vector2i(((Vector2(g.x + reach, g.y + reach) + Vector2.ONE * MAP_HALF) / step).ceil()).clampi(0, MAP_PX - 1)
		for y in range(from.y, to.y + 1):
			for x in range(from.x, to.x + 1):
				var p := Vector2(x + 0.5, y + 0.5) * step - Vector2.ONE * MAP_HALF
				var d := Vector2(p.x - g.x, p.y - g.y).length() - g.z * (1.0 + 0.22 * _small.get_noise_2dv(p * 1.6))
				var i := y * MAP_PX + x
				best[i] = minf(best[i], d)
	var image := Image.create_empty(MAP_PX, MAP_PX, false, Image.FORMAT_RGBA8)
	var kinds := Image.create_empty(MAP_PX / 4, MAP_PX / 4, false, Image.FORMAT_RGBA8)
	for y in MAP_PX / 4:
		for x in MAP_PX / 4:
			var p := Vector2(x + 0.5, y + 0.5) * step * 4.0 - Vector2.ONE * MAP_HALF
			var v := _big.get_noise_2dv(p)
			kinds.set_pixel(x, y, Color(0, _tone.get_noise_2dv(p) * 0.5 + 0.5, clampf(0.5 + (v - 0.26) * 3.0, 0.0, 1.0), clampf(0.5 + (-0.34 - v) * 3.0, 0.0, 1.0)))
	kinds.resize(MAP_PX, MAP_PX, Image.INTERPOLATE_BILINEAR)
	var crater := _flat(_level.get_node("Places/Crater"))
	var cells := Image.create_empty(int(MAP_HALF) * 2, int(MAP_HALF) * 2, false, Image.FORMAT_R8)
	for y in MAP_PX:
		for x in MAP_PX:
			var c := kinds.get_pixel(x, y)
			var d := best[y * MAP_PX + x]
			image.set_pixel(x, y, Color(clampf(0.5 - d * 0.12, 0.0, 1.0), c.g, c.b, c.a))
			if x % 2 == 0 and y % 2 == 0 and (d < -0.1 or (Vector2(x + 0.5, y + 0.5) * step - Vector2.ONE * MAP_HALF).distance_to(crater) < MeadowCrater.RADIUS):
				cells.set_pixel(x / 2, y / 2, Color.WHITE)
	image.generate_mipmaps()
	_ground = ShaderMaterial.new()
	_ground.shader = GROUND
	_ground.set_shader_parameter("land_map", ImageTexture.create_from_image(image))
	_ground.set_shader_parameter("land_size", MAP_HALF * 2.0)
	for mi: MeshInstance3D in _level.find_children("*", "MeshInstance3D", true, false):
		if mi.material_override and mi.material_override.resource_path.ends_with(OLD_GROUND):
			_old_ground = mi.material_override
			_hills_meshes.append(mi)
	_grass(ImageTexture.create_from_image(cells))


## 0 = miód, 1 = róż, 2 = morski; te same progi co na mapie ziemi.
func _kind(p: Vector2) -> int:
	var v := _big.get_noise_2dv(p)
	return 1 if v > 0.26 else (2 if v < -0.34 else 0)


# --- Trawa ------------------------------------------------------------------------

## Kilka gotowych łat powtarzanych po całej łące: wspólne siatki, więc tanio w pamięci i przy starcie.
func _grass(cells: Texture2D) -> void:
	var root := Node3D.new()
	root.name = "Grass"
	add_child(root)
	var mats: Array[ShaderMaterial] = [LandGrass.material(cells, MAP_HALF, 0.45), LandGrass.material(cells, MAP_HALF, 0.0)]
	for m in mats:
		m.set_shader_parameter("night_tint", Color(NIGHT_GRASS, 0.95))
	# Własny generator: zmiana gęstości trawy nie przestawia drzew ani skał.
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(Seeds.level(), "MeadowGrass")
	var patches := []
	for kind in 3:
		for variant in PATCHES:
			var list := []
			# Zwarty dywan z małymi przerwami; goła ziemia zostaje na polanach.
			for blob in 15:
				var c := Vector2.from_angle(blob * 2.4 + variant) * sqrt((blob + 0.5) / 15.0) * 4.7
				var r := rng.randf_range(1.2, 1.8)
				var second := rng.randf() < 0.22
				for j in int(PI * r * r * 2.7):
					var q := sqrt(rng.randf())
					var p := c + Vector2.from_angle(rng.randf() * TAU) * r * q
					var s := rng.randf_range(1.0, 1.45) * lerpf(1.25, 0.62, q * q)
					var tone := (kind if kind else (1 if blob % 3 else 2)) if not second else (0 if kind else 1)
					if kind == 0 and not second:
						tone = 0
					list.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(p.x, -0.03, p.y)), tone, rng.randf_range(0.88, 1.1)])
			patches.append(LandGrass.multimeshes(list, TIP, ROOT))
	var half := int(MAP_HALF / CHUNK)
	var tufts := 0
	for x in range(-half, half):
		for y in range(-half, half):
			var c := (Vector2(x, y) + Vector2(0.5, 0.5)) * CHUNK + Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-1.5, 1.5))
			if _small.get_noise_2dv(c * 0.3) < -0.5 or maxf(absf(c.x), absf(c.y)) > HALF + 2.0:
				continue
			var meshes: Array[MultiMesh] = patches[_kind(c) * PATCHES + rng.randi() % PATCHES]
			tufts += meshes[0].instance_count
			LandGrass.place(root, Vector3(c.x, _terrain.height_at(c.x, c.y), c.y), rng.randf() * TAU, meshes, mats, NEAR, FAR)
	counts["grass"] = tufts


# --- Drzewa, skały i ozdoby ---------------------------------------------------------

func _decorate() -> void:
	for place: String in DECOR:
		var at := _flat(_level.get_node("Places/" + place))
		for e: Array in DECOR[place]:
			var wide: float = (TRUNK[e[0]][0] if TRUNK.has(e[0]) else LandFlora.FOOTPRINT[e[0]]) * float(e[5])
			_put(e[0], e[1], e[2], _beside_spots(at + (e[3] as Vector2), wide + 1.3), e[4], e[5], e[6])
		_grid.add(at.x, at.y, 24.0)
	# Wolny widok z lądowiska na zachód, na łuk i tarczę.
	for i in 5:
		_grid.add(-14.0 - i * 11.0, 66.0 - i * 2.0, 5.0)


func _add_crater() -> void:
	var crater := _flat(_level.get_node("Places/Crater"))
	_grid.add(crater.x, crater.y, 26.0)
	var hole := MeadowCrater.new()
	add_child(hole)
	hole.build(Vector3(crater.x, 0, crater.y), (_flat(_level.get_node("EvacBeacon")) - crater).normalized())


## Najbliższe miejsce, z którego ozdoba nie przykrywa żadnej znajdźki.
func _beside_spots(at: Vector2, gap: float) -> Vector2:
	for i in 80:
		var p := at + Vector2.from_angle(i * 2.4) * 0.35 * sqrt(i) * 1.6
		if _spots.all(func(s: Vector2) -> bool: return s.distance_to(p) > gap):
			return p
	return at


## Gaje: każdy ma jeden główny gatunek i kolor, na skraju skała i zwinięte pędy.
func _scatter() -> void:
	var groves: Array[Vector2] = []
	var tries := 0
	while groves.size() < 62 and tries < 6000:
		tries += 1
		var c := Vector2(_rng.randf_range(-176, 176), _rng.randf_range(-176, 176))
		if not _grid.is_free(c.x, c.y, 3.0) or groves.any(func(g: Vector2) -> bool: return g.distance_to(c) < 30.0):
			continue
		var i := groves.size()
		groves.append(c)
		var kind: String = ["ribbon", "ribbon", "parasol", "ribbon", "coral", "ribbon", "parasol", "lantern", "ribbon", "lantern"][i % 10]
		var palette: String = kind if kind != "ribbon" else ["ribbon_red", "ribbon_gold"][(i / 2) % 2]
		var number: int = {"ribbon": _rng.randi_range(3, 5), "parasol": _rng.randi_range(3, 5), "coral": _rng.randi_range(4, 6), "lantern": _rng.randi_range(2, 3)}[kind]
		var gap: float = {"ribbon": 4.4, "parasol": 3.2, "coral": 2.0, "lantern": 3.8}[kind]
		for k in number:
			# Jedno drzewo gaju jest wyraźnie większe.
			var size := _rng.randf_range(1.6, 1.95) if k == 0 else _rng.randf_range(0.8, 1.3)
			if kind == "coral":
				size *= 1.4
			_try(kind, palette, c, 5.0 + number * 2.6, gap * size, size)
		_try(["boulder", "boulder", "pillar", "boulder", "crystal"][i % 5], ["boulder", "boulder", "pillar", "boulder", "crystal"][i % 5], c, 15.0, 2.2, _rng.randf_range(1.1, 1.9))
		for k in 2:
			_try("curl", "curl", c, 14.0, 1.2, _rng.randf_range(0.9, 1.7))


func _try(kind: String, palette: String, c: Vector2, spread: float, gap: float, size: float) -> void:
	for attempt in 14:
		var p := c + Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * spread
		if maxf(absf(p.x), absf(p.y)) < 180.0 and _grid.is_free(p.x, p.y, gap):
			_grid.add(p.x, p.y, gap)
			var variants: int = OWN_VARIANTS[kind] if kind in OWN else LandFlora.VARIANTS[kind]
			_put(kind, palette, _rng.randi() % variants, p, _rng.randf() * TAU, size, _rng.randf_range(-0.07, 0.07))
			return


func _put(kind: String, palette: String, variant: int, at: Vector2, yaw: float, size: float, tilt: float) -> void:
	var body := StaticBody3D.new()
	body.name = "%s%d" % [kind.capitalize(), get_child_count()]
	body.collision_mask = 0
	body.add_to_group("obstacle")
	body.position = Vector3(at.x, _terrain.height_at(at.x, at.y) - 0.1 * size * absf(tilt) * 8.0, at.y)
	body.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt)
	if TRUNK.has(kind):
		if kind != "curl" or size > 1.8:
			var tube := CylinderShape3D.new()
			var foot := _trunk(kind, variant) if kind in OWN else Vector3(0, 0, TRUNK[kind][0])
			tube.radius = foot.z * size
			tube.height = float(TRUNK[kind][1]) * size
			var shape := CollisionShape3D.new()
			shape.shape = tube
			shape.position = Vector3(foot.x * size, tube.height * 0.5 - 0.1, foot.y * size)
			body.add_child(shape)
	else:
		LandFlora.add_shapes(body, kind, variant, size)
	# Wielkie ozdoby widać z daleka, więc granice szczegółów rosną z rozmiarem.
	var ranges: Array = OWN_RANGES if kind in OWN else LandFlora.RANGES[kind]
	var grow := clampf(size, 1.0, 2.2)
	for lod in 3:
		var mi := MeshInstance3D.new()
		mi.mesh = _own["%s%d_%d" % [kind, variant, lod]] if kind in OWN else LandFlora.mesh(kind, variant, lod)
		mi.material_override = _material(kind, palette, lod == 2)
		mi.scale = Vector3.ONE * size
		mi.visibility_range_begin = 0.0 if lod == 0 else float(ranges[lod - 1]) * grow
		mi.visibility_range_end = float(ranges[lod]) * grow if lod < 2 else minf(maxf(float(ranges[2]), 60.0 * size), 126.0)
		if lod == 2:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(mi)
	add_child(body)
	counts[kind] = int(counts.get(kind, 0)) + 1


## Gdzie pień przechodzi na wysokości farmera: x i z środka oraz promień (skala 1).
func _trunk(kind: String, variant: int) -> Vector3:
	var key := "%s%d" % [kind, variant]
	if not _trunks.has(key):
		var arr := (_own[key + "_0"] as Mesh).surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var box := AABB()
		for k in v.size():
			if uv[k].x < 0.5 and v[k].y > 0.3 and v[k].y < 1.5:
				var p := Vector3(v[k].x, 0, v[k].z)
				box = box.expand(p) if box.size != Vector3.ZERO or box.position != Vector3.ZERO else AABB(p, Vector3.ZERO)
		var c := box.get_center()
		_trunks[key] = Vector3(c.x, c.z, (box.size.x + box.size.z) * 0.25 * 0.92)
	return _trunks[key]


## Wzgórza za ścianą: same proste wersje, bez cienia i kolizji.
func _hills() -> void:
	var n := 0
	for attempt in 5000:
		if n >= 150:
			break
		var p := Vector2(_rng.randf_range(-262, 262), _rng.randf_range(-262, 262))
		if maxf(absf(p.x), absf(p.y)) < 194.0 or _small.get_noise_2dv(p * 0.25) < 0.0 or not _grid.is_free(p.x, p.y, 5.0):
			continue
		if _parts.has(&"horizon") and p.x < -180.0 and absf(p.y) < 85.0:
			continue  # przed łukiem pusto
		_grid.add(p.x, p.y, 5.0)
		var kind: String = ["ribbon", "ribbon", "parasol"][n % 3]
		var mi := MeshInstance3D.new()
		mi.mesh = _own["%s%d_2" % [kind, _rng.randi() % 3]]
		mi.material_override = _material(kind, kind if kind == "parasol" else ["ribbon_red", "ribbon_gold"][int(absf(p.x) / 50.0) % 2], true)
		mi.position = Vector3(p.x, _terrain.height_at(p.x, p.y) - 0.4, p.y)
		mi.rotation.y = _rng.randf() * TAU
		mi.scale = Vector3.ONE * _rng.randf_range(1.1, 1.8)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 126.0
		add_child(mi)
		n += 1
	counts["hills"] = n


func _horizon() -> void:
	var rows := [["6c6c9c", "a4a0c8"], ["806488", "c89cb0"], ["6c6c9c", "b0a8d0"], [], [], ["d8b888", "f4dcae"]]
	var library := (load(FarmHorizon.LIBRARY) as PackedScene).instantiate()
	var rock := _rock(rows, {"lift": 0.3, "fog_far": 560.0})
	for e: Array in HORIZON:
		var at := Vector2(sin(deg_to_rad(e[0])), -cos(deg_to_rad(e[0]))) * (float(e[1]) + 55.0)
		_mountain((library.get_node(String(e[2])) as MeshInstance3D).mesh, rock, at, -16.0, atan2(-at.x, -at.y) + float(e[4]), e[3])
	library.free()
	_mountain(_own["arch0_0"], _rock([rows[1], rows[1], rows[1], [], [], rows[5]], {"lift": 0.25, "fog_far": 620.0, "foot": 58.0, "spots": 46.0}), ARCH_AT, 0.0, PI * 0.5, 1.0)


func _mountain(mesh: Mesh, mat: Material, at: Vector2, sink: float, yaw: float, size: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(at.x, _terrain.height_at(at.x, at.y) * 0.4 + sink, at.y)
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * size
	add_child(mi)


func _rock(rows: Array, values: Dictionary) -> ShaderMaterial:
	var m := LandFlora.material("mountain", rows)
	m.shader = MOUNTAIN
	for key: String in values:
		m.set_shader_parameter(key, values[key])
	_rocks.append(m)
	return m


func _material(kind: String, palette: String, far: bool) -> ShaderMaterial:
	var key := palette + ("_far" if far else "")
	if not _mats.has(key):
		var m := LandFlora.material(kind, PALETTES[palette], far)
		m.shader = RIBBON
		m.set_shader_parameter("edge_night", EDGE)
		if kind == "ribbon":
			m.set_shader_parameter("night_shade", NIGHT_RIBBON)
			m.set_shader_parameter("curtain", 0.0 if far else CURTAIN)
		_mats[key] = m
		_colors[m] = [m.get_shader_parameter("low"), m.get_shader_parameter("high")]
		_colors_night = -1.0
	return _mats[key]


func _flat(node: Node) -> Vector2:
	var p := (node as Node3D).global_position
	return Vector2(p.x, p.z)


static func _noise(noise_seed: int, frequency: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = noise_seed
	n.frequency = frequency
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.fractal_octaves = 2
	return n
