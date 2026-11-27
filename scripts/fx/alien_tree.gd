class_name AlienTree
extends RefCounted
## Generator obcych drzew: to samo ziarno = to samo drzewo.
## Szkielet: pień z losowym zgięciem, gałęzie rosną ku obrysowi korony (kopuła, wstęgi, rozeta, piętra, koral,
## stożek z okółków, parasol),
## grubość gałęzi maleje ku końcom. Liście to karty (setki na drzewo), kształt i żyłki liczy shader
## art/materials/flora_leaf.gdshader, korę art/materials/flora_bark.gdshader. Wiatr i nocne świecenie są w shaderach.
## Szkielet i rozmieszczenie liści liczone są raz, a z nich powstają 3 poziomy szczegółów (LOD):
## pełny, średni (mniej, ale większych liści, chudsze gałęzie) i najlżejszy (kępy liści, sam pień i konary).
## W grze drzewa sadzi TreeScatter przez ProcGen (siatki zapisane w user://gen_cache);
## podgląd i szkice: tests/tree_lab.tscn. Noc ustawia DayNight przez set_night().

const LEAF_SHADER := preload("res://art/materials/flora_leaf.gdshader")
const BARK_SHADER := preload("res://art/materials/flora_bark.gdshader")
const POD_SHADER := preload("res://art/materials/flora_pod.gdshader")

enum { BROAD, FROND, RIBBON, FAN, TENDRIL, SHARD }
## Proporcje karty liścia (szerokość / długość), zgodne z kształtami w shaderze.
const ASPECT := [0.7, 0.45, 0.14, 1.5, 0.9, 0.35]
const GOLDEN := 2.39996
## Poziomy szczegółów: jaka część liści zostaje, ile razy większe są pozostałe,
## mnożnik odcinków liścia, najgłębszy poziom gałęzi z korą, najwięcej boków rurki.
const LOD_KEEP := [1.0, 0.38, 0.13]
const LOD_SIZE := [1.0, 1.45, 2.3]
const LOD_SEGS := [1.0, 0.5, 0.25]
const LOD_DEPTH := [9, 2, 1]
const LOD_SIDES := [10, 5, 4]
## Zmiana kształtu drzew = podbić, żeby stara pamięć podręczna nie wróciła (ProcGen).
const VERSION := 4

const SPECIES := {
	# Kopuła szerokich, żyłkowanych liści; pod koroną zwisają świecące lampiony.
	&"lanternwood": {
		"form": "crown", "height": [5.5, 7.0], "radius": [0.26, 0.34], "bend": 0.25,
		"crown_r": [2.8, 3.6], "crown_h": [1.8, 2.4], "crown_at": 0.8,
		"branches": [9, 12], "branch_from": 0.42, "children": [3, 4], "depth": 3, "child_len": 0.55, "spread": 0.8, "droop": 0.2, "steer": 0.65,
		"leaf": BROAD, "leaf_size": [0.3, 0.46], "leaf_density": 15.0, "leaf_from": 2,
		"leaf_a": Color(0.03, 0.26, 0.34), "leaf_b": Color(0.2, 0.8, 0.72), "vein": Color(0.95, 0.4, 0.85), "glow": Color(0.35, 1.0, 0.9),
		"translucency": 0.6, "bark": Color(0.26, 0.17, 0.3), "bark_vein": Color(0.3, 0.95, 1.0),
		"pods": [7, 12], "pod": Color(1.0, 0.42, 0.55), "bark_glow": Color(1.0, 0.45, 0.6),
	},
	# Płacząca korona: gałęzie łukiem w górę i w dół, z nich zwisają półprzezroczyste wstęgi.
	&"ribbon_weeper": {
		"form": "weeping", "height": [4.8, 6.2], "radius": [0.22, 0.3], "bend": 0.45,
		"crown_r": [2.4, 3.2], "crown_h": [1.0, 1.6], "crown_at": 0.88,
		"branches": [7, 10], "branch_from": 0.6, "children": [2, 3], "depth": 2, "child_len": 0.6, "spread": 0.7, "droop": 1.2, "steer": 0.55,
		"leaf": RIBBON, "leaf_size": [1.4, 2.8], "leaf_density": 8.0, "leaf_from": 1, "leaf_width": 1.0,
		"leaf_a": Color(0.42, 0.22, 0.68), "leaf_b": Color(1.0, 0.55, 0.85), "vein": Color(1.0, 0.85, 0.95), "glow": Color(1.0, 0.4, 0.8),
		"translucency": 0.95, "bark": Color(0.36, 0.28, 0.42), "bark_vein": Color(1.0, 0.45, 0.85),
	},
	# Wysoki, skręcony pień z pierścieniami; na szczycie rozeta pierzastych liści i zwiniętych pastorałów.
	&"spiral_frond": {
		"form": "rosette", "height": [6.5, 8.5], "radius": [0.17, 0.23], "bend": 0.15,
		"fronds": [18, 26], "leaf": FROND, "leaf_size": [2.6, 3.8],
		"leaf_a": Color(0.04, 0.32, 0.3), "leaf_b": Color(1.0, 0.5, 0.3), "vein": Color(0.75, 1.0, 0.45), "glow": Color(0.7, 1.0, 0.35),
		"translucency": 0.7, "bark": Color(0.42, 0.31, 0.24), "bark_vein": Color(0.8, 1.0, 0.4), "rings": 1.0, "bark_veins": 0.35,
	},
	# Piętrowa, płaska korona (jak pagoda); liście-wachlarze opalizują, na końcach gałęzi kryształy.
	&"prism_fan": {
		"form": "tiers", "height": [4.8, 6.2], "radius": [0.2, 0.27], "bend": 0.3,
		"tiers": [3, 4], "branches": [5, 7], "branch_len": [1.8, 2.8], "children": [2, 3], "child_len": 0.55,
		"leaf": FAN, "leaf_size": [0.36, 0.55], "leaf_density": 9.0, "iridescence": 0.7,
		"leaf_a": Color(0.5, 0.6, 0.95), "leaf_b": Color(0.92, 0.95, 1.0), "vein": Color(0.6, 0.85, 1.0), "glow": Color(0.5, 0.8, 1.0),
		"translucency": 0.5, "bark": Color(0.72, 0.7, 0.8), "bark_vein": Color(0.5, 0.8, 1.0), "shards": [6, 10],
	},
	# Spiralna sosna: skręcony pień, okółki konarów coraz krótszych i bardziej stromych ku górze (stożek),
	# konar opada i podnosi koniec, na nim płaskie pierzaste gałązki; na szczycie kryształowy grot,
	# pod konarami wiszą świecące koraliki.
	&"spiral_pine": {
		"form": "cone", "height": [5.0, 6.5], "radius": [0.2, 0.26], "bend": 0.12,
		"whorls": [11, 14], "whorl": [5, 8], "branch_from": 0.12, "branch_len": [1.6, 2.2], "droop": 0.6, "children": [2, 3],
		"leaf": FROND, "leaf_size": [0.75, 1.1], "leaf_density": 8.0, "leaf_width": 1.5, "many_leaves": true,
		"leaf_a": Color(0.02, 0.2, 0.27), "leaf_b": Color(0.22, 0.78, 0.74), "vein": Color(0.55, 1.0, 0.92), "glow": Color(0.35, 0.95, 1.0),
		"translucency": 0.55, "bark": Color(0.34, 0.2, 0.42), "bark_vein": Color(0.85, 0.5, 1.0), "bark_veins": 0.6,
		"pods": [10, 18], "pod": Color(0.55, 0.92, 1.0), "pod_size": [0.035, 0.06], "pod_len": [0.06, 0.22], "pod_from": 0.5,
	},
	# Drzewo-latarnia: pień wygięty łukiem, w pierścienie; płaski parasol z żeber opadających na brzegu,
	# pod nim duże jajowate lampiony (bursztynowe i ciepło białe), kołyszą się jak wahadła.
	&"lantern_parasol": {
		"form": "parasol", "height": [4.0, 5.0], "radius": [0.14, 0.19], "bend": 0.2,
		"crown_r": [1.7, 2.3], "crown_h": [0.5, 0.75], "branches": [9, 12], "children": [2, 3], "child_len": 0.45,
		"leaf": BROAD, "leaf_size": [0.26, 0.4], "leaf_density": 14.0,
		"leaf_a": Color(0.03, 0.28, 0.32), "leaf_b": Color(0.28, 0.9, 0.78), "vein": Color(1.0, 0.72, 0.4), "glow": Color(1.0, 0.7, 0.35),
		"translucency": 0.65, "bark": Color(0.5, 0.33, 0.5), "bark_vein": Color(1.0, 0.65, 0.35), "rings": 1.0, "ring_width": 0.16, "bark_veins": 0.3,
		"bark_glow": Color(1.0, 0.6, 0.25), "pods": [8, 13], "pod": Color(1.0, 0.58, 0.2), "pod_b": Color(1.0, 0.92, 0.72), "pod_size": [0.16, 0.26],
		"pod_len": [0.3, 1.0], "pod_from": 0.3, "pod_long": 2.0, "pod_shape": 1.0,
	},
	# --- krzewy (niskie, bez kolizji) ---
	# Poduszka z opalizujących wachlarzy na kilku cienkich łodyżkach.
	&"puffbush": {
		"form": "crown", "height": [0.35, 0.55], "radius": [0.04, 0.06], "bend": 0.4,
		"crown_r": [0.7, 1.1], "crown_h": [0.45, 0.7], "crown_at": 1.0,
		"branches": [6, 9], "branch_from": 0.1, "children": [2, 3], "depth": 2, "child_len": 0.6, "spread": 0.9, "droop": 0.1, "steer": 0.7,
		"leaf": FAN, "leaf_size": [0.16, 0.26], "leaf_density": 26.0, "leaf_from": 1, "iridescence": 0.5,
		"leaf_a": Color(0.35, 0.2, 0.55), "leaf_b": Color(0.95, 0.6, 0.9), "vein": Color(1.0, 0.85, 1.0), "glow": Color(1.0, 0.55, 0.95),
		"translucency": 0.7, "bark": Color(0.3, 0.22, 0.32), "bark_vein": Color(1.0, 0.5, 0.9),
	},
	# Kępa pierzastych liści wprost z ziemi (obca paproć), czasem z pastorałami.
	&"fernclump": {
		"form": "rosette", "height": [0.06, 0.14], "radius": [0.05, 0.08], "bend": 0.1,
		"fronds": [12, 18], "leaf": FROND, "leaf_size": [1.3, 2.1],
		"leaf_a": Color(0.03, 0.3, 0.32), "leaf_b": Color(0.55, 0.4, 0.95), "vein": Color(0.5, 1.0, 0.85), "glow": Color(0.4, 1.0, 0.8),
		"translucency": 0.7, "bark": Color(0.2, 0.18, 0.22), "bark_vein": Color(0.4, 1.0, 0.8),
	},
	# Mały koral z kępami macek (jak młode Anemone), świeci końcówkami.
	&"tendrilbush": {
		"form": "coral", "height": [0.2, 0.35], "radius": [0.1, 0.15], "bend": 0.2,
		"branches": [4, 6], "children": [0, 1], "depth": 2, "branch_len": [0.45, 0.75], "child_len": 0.6, "spread": 0.9,
		"leaf": TENDRIL, "leaf_size": [0.28, 0.45], "tuft": [5, 7],
		"leaf_a": Color(0.1, 0.45, 0.5), "leaf_b": Color(0.55, 1.0, 0.7), "vein": Color(0.9, 1.0, 0.7), "glow": Color(0.6, 1.0, 0.5),
		"translucency": 0.8, "bark": Color(0.25, 0.2, 0.3), "bark_vein": Color(0.6, 1.0, 0.5),
	},
	# Krępe drzewo-koral: grube, wygięte w górę ramiona, na końcach kępy macek ze świecącymi końcówkami.
	&"anemone": {
		"form": "coral", "height": [1.4, 1.9], "radius": [0.42, 0.55], "bend": 0.2,
		"branches": [5, 8], "children": [1, 2], "depth": 2, "branch_len": [1.6, 2.4], "child_len": 0.6, "spread": 0.9,
		"leaf": TENDRIL, "leaf_size": [0.7, 1.1], "tuft": [6, 9],
		"leaf_a": Color(0.8, 0.2, 0.42), "leaf_b": Color(1.0, 0.68, 0.3), "vein": Color(1.0, 0.95, 0.6), "glow": Color(1.0, 0.75, 0.3),
		"translucency": 0.8, "bark": Color(0.3, 0.2, 0.33), "bark_vein": Color(1.0, 0.5, 0.4),
	},
}

static var _materials := {}
static var _night := 0.0


## Geometria w tablicach (szybsza niż SurfaceTool).
class Buffer:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()


var _rng := RandomNumberGenerator.new()
var _cfg: Dictionary
## Liście i lampiony zapisane przy budowie szkieletu, zamieniane na siatki osobno dla każdego LOD.
var _leaf_recs: Array = []
var _pod_recs: Array = []
var _species: StringName
var _crown_c := Vector3.ZERO
var _crown_r := 3.0
var _crown_h := 2.0
var _branches: Array[Dictionary] = []
var _height := 6.0
var _trunk_r := 0.3


## Buduje drzewo gatunku `species` z ziarna `seed` (jeden poziom szczegółów, bez pamięci podręcznej).
static func build(species: StringName, seed: int, lod := 0) -> Node3D:
	var gen := AlienTree.new()
	gen._generate(species, seed)
	return gen._result([lod]).instantiate()


## Wszystkie 3 poziomy szczegółów (dla ProcGen i pamięci podręcznej).
static func generate(species: StringName, seed: int) -> GenMeshes:
	var gen := AlienTree.new()
	gen._generate(species, seed)
	return gen._result([0, 1, 2])


## Drzewo z pamięci podręcznej (ProcGen); `near` > 0 włącza poziomy szczegółów.
static func build_cached(species: StringName, seed: int, near := 0.0, far := 0.0, mid := 0.0) -> Node3D:
	return ProcGen.cached(species, seed, near, far, mid)


## Materiał po kluczu "tree/<gatunek>/<bark|leaf|pod>".
static func material(key: String) -> Material:
	var parts := key.split("/")
	return materials(StringName(parts[1]))[parts[2]]


func _result(lods: Array) -> GenMeshes:
	var m := GenMeshes.new()
	for lod: int in lods:
		var suffix: String = "" if lods.size() == 1 else ["", "_mid", "_far"][lod]
		m.meshes.merge(_lod_meshes(lod, suffix))
	for part: String in ["Bark", "Leaves", "Pods"]:
		m.materials[part] = "tree/%s/%s" % [_species, {"Bark": "bark", "Leaves": "leaf", "Pods": "pod"}[part]]
	var shrub := _height < 1.5 and String(_cfg["form"]) != "coral"
	m.collider = Vector2.ZERO if shrub or _height < 1.0 else Vector2(maxf(_trunk_r * 1.3, 0.3), 2.5)
	# walec w połowie swojej wysokości tam, gdzie jest pień (pochylone pnie parasoli)
	var trunk: PackedVector3Array = _branches[0]["pts"]
	var at := trunk[0]
	for p in trunk:
		if absf(p.y - m.collider.y * 0.5) < absf(at.y - m.collider.y * 0.5):
			at = p
	m.collider_offset = Vector3(at.x, 0, at.z)
	m.size = Vector3(_crown_r * 2.0, _height + _crown_h, _crown_r * 2.0)
	return m


static func has_species(species: StringName) -> bool:
	return SPECIES.has(species)


static func species_list() -> Array:
	return SPECIES.keys()


## Noc 0..1: świecenie liści, żyłek kory i lampionów.
static func set_night(value: float) -> void:
	# DayNight woła to co klatkę: aktualizuj materiały tylko przy widocznej zmianie.
	if absf(value - _night) < 0.002 and not (value == 0.0 or value == 1.0) and not _materials.is_empty():
		return
	_night = value
	for m: Dictionary in _materials.values():
		(m["leaf"] as ShaderMaterial).set_shader_parameter("night", value)
		(m["bark"] as ShaderMaterial).set_shader_parameter("night", value)
		(m["pod"] as ShaderMaterial).set_shader_parameter("night", value)


static func materials(species: StringName) -> Dictionary:
	if _materials.has(species):
		return _materials[species]
	var cfg: Dictionary = SPECIES[species]
	var leaf := ShaderMaterial.new()
	leaf.shader = LEAF_SHADER
	leaf.set_shader_parameter("color_a", cfg["leaf_a"])
	leaf.set_shader_parameter("color_b", cfg["leaf_b"])
	leaf.set_shader_parameter("vein", cfg["vein"])
	leaf.set_shader_parameter("glow", cfg["glow"])
	leaf.set_shader_parameter("translucency", cfg.get("translucency", 0.5))
	leaf.set_shader_parameter("iridescence", cfg.get("iridescence", 0.0))
	leaf.set_shader_parameter("night", _night)
	var top: float = float(cfg["height"][1]) + (float(cfg["crown_h"][1]) if cfg.has("crown_h") else 1.0)
	leaf.set_shader_parameter("tree_height", top)
	var bark := ShaderMaterial.new()
	bark.shader = BARK_SHADER
	bark.set_shader_parameter("vein_color", cfg["bark_vein"])
	bark.set_shader_parameter("rings", cfg.get("rings", 0.0))
	bark.set_shader_parameter("ring_width", cfg.get("ring_width", 0.06))
	bark.set_shader_parameter("canopy_glow", cfg.get("bark_glow", Color.BLACK))
	bark.set_shader_parameter("vein_amount", cfg.get("bark_veins", 1.0))
	bark.set_shader_parameter("night", _night)
	bark.set_shader_parameter("tree_height", top)
	# kolor lampionu jest w wierzchołkach (różne kolory na jednym drzewie)
	var pod := ShaderMaterial.new()
	pod.shader = POD_SHADER
	pod.set_shader_parameter("night", _night)
	pod.set_shader_parameter("tree_height", top)
	_materials[species] = {"leaf": leaf, "bark": bark, "pod": pod}
	return _materials[species]


func _generate(species: StringName, seed: int) -> void:
	_rng.seed = seed
	_species = species
	_cfg = SPECIES[species]
	_height = _range("height")
	var r := _range("radius")
	_trunk_r = r
	match String(_cfg["form"]):
		"crown", "weeping":
			_crown_tree(r)
		"rosette":
			_rosette_tree(r)
		"tiers":
			_tier_tree(r)
		"coral":
			_coral_tree(r)
		"cone":
			_cone_tree(r)
		"parasol":
			_parasol_tree(r)


## Siatki jednego poziomu szczegółów: nazwa ("Bark", "Leaves", "Pods" + przyrostek) -> ArrayMesh.
func _lod_meshes(lod: int, suffix: String) -> Dictionary:
	var bark := Buffer.new()
	var leaves := Buffer.new()
	var pods := Buffer.new()
	for b in _branches:
		if int(b["depth"]) <= int(LOD_DEPTH[lod]) or b.get("keep", false):
			_tube(bark, b["pts"], b["r0"], b["r1"], b["depth"], lod)
	var many := _many_leaves()
	for i in _leaf_recs.size():
		var rec: Array = _leaf_recs[i]
		if lod > 0 and many and int(rec[4]) != SHARD and _hash01(i) > float(LOD_KEEP[lod]):
			continue
		_emit_leaf(leaves, rec, lod)
	for pr: Array in _pod_recs:
		_emit_pod(pods, pr, lod)
	var out := {}
	for pair: Array in [[bark, "Bark"], [leaves, "Leaves"], [pods, "Pods"]]:
		var buf: Buffer = pair[0]
		if not buf.verts.is_empty():
			out[pair[1] + suffix] = _mesh(buf)
	return out


## Czy liści jest dużo (dalsze LOD zostawiają część, za to większych). Pierzaste rozety mają ich mało,
## więc zostają wszystkie, chyba że gatunek ma "many_leaves" (gałązki sosny).
func _many_leaves() -> bool:
	return bool(_cfg.get("many_leaves", int(_cfg["leaf"]) != FROND))


static func _hash01(i: int) -> float:
	var h := sin(float(i) * 12.9898 + 78.233) * 43758.5453
	return h - floorf(h)


# ---------------------------------------------------------------- formy drzew

func _crown_tree(trunk_r: float) -> void:
	var weeping := String(_cfg["form"]) == "weeping"
	var trunk := _curve(Vector3.ZERO, Vector3.UP, _height, 14, _cfg["bend"], 1.0)
	_add(trunk, trunk_r, trunk_r * 0.4, 0)
	_crown_r = _range("crown_r")
	_crown_h = _range("crown_h")
	var top := trunk[trunk.size() - 1]
	_crown_c = Vector3(top.x, _height * float(_cfg["crown_at"]), top.z)
	var n := _irange("branches")
	var from: float = _cfg["branch_from"]
	var az0 := _rng.randf() * TAU
	for i in n:
		var f := lerpf(from, 0.97, (i + _rng.randf() * 0.6) / n)
		var origin := _along(trunk, f)
		var az := az0 + i * GOLDEN + _rng.randf_range(-0.3, 0.3)
		var v := lerpf(0.2, 0.95, float(i) / n)
		if weeping:
			v = lerpf(0.55, 1.0, _rng.randf())
		var target := _env_point(az, v)
		var dir := Vector3(cos(az), 0.5 + f, sin(az)).normalized()
		var length := origin.distance_to(target) * _rng.randf_range(0.9, 1.05)
		var pts := _grow(origin, dir, target, length, _cfg["steer"], 0.05, 0.12, 9)
		var r0 := trunk_r * lerpf(0.7, 0.35, f) * 0.75
		_add(pts, r0, maxf(r0 * 0.3, 0.02), 1)
		_children(pts, r0, 2)
	if _cfg.has("pods"):
		_lanterns()
	_place_leaves()


func _children(parent: PackedVector3Array, parent_r: float, depth: int) -> void:
	if depth > int(_cfg["depth"]):
		return
	var k := _irange("children")
	var plen := _length(parent)
	var weeping := String(_cfg["form"]) == "weeping"
	for j in k:
		var f := _rng.randf_range(0.35, 0.92)
		var origin := _along(parent, f)
		var pdir := _dir_at(parent, f)
		var side := _perp(pdir).rotated(pdir, _rng.randf() * TAU)
		var dir := (pdir + side * float(_cfg["spread"])).normalized()
		var length := plen * float(_cfg["child_len"]) * _rng.randf_range(0.7, 1.1) * (1.15 - f * 0.4)
		var target := _project_env(origin + dir * length)
		var droop: float = _cfg["droop"] if weeping else float(_cfg["droop"]) * 0.3
		var pts := _grow(origin, dir, target, length, float(_cfg["steer"]) * 0.6, droop, 0.18, 7 if depth == 2 else 5)
		var r0 := parent_r * lerpf(0.7, 0.4, f) * 0.72
		_add(pts, r0, maxf(r0 * 0.25, 0.008), depth)
		_children(pts, r0, depth + 1)


func _rosette_tree(trunk_r: float) -> void:
	var trunk := _curve(Vector3.ZERO, Vector3.UP, _height, 18, _cfg["bend"], 1.0)
	# spiralnie skręcony pień
	var turns := _rng.randf_range(0.8, 1.6)
	var amp := _rng.randf_range(0.12, 0.28)
	for i in trunk.size():
		var t := float(i) / (trunk.size() - 1)
		trunk[i] += Vector3(cos(t * turns * TAU), 0, sin(t * turns * TAU)) * amp * sin(t * PI)
	_add(trunk, trunk_r, trunk_r * 0.75, 0)
	var top := trunk[trunk.size() - 1]
	_crown_c = top + Vector3(0, 0.3, 0)
	_crown_r = 3.0
	_crown_h = 1.0
	_rosette(top, _irange("fronds"), _range("leaf_size"), trunk_r * 1.3)
	# czasem druga, mniejsza rozeta w połowie pnia (dzikie okazy)
	if _rng.randf() < 0.4:
		var f := _rng.randf_range(0.45, 0.65)
		var at := _along(trunk, f)
		_rosette(at, int(_irange("fronds") * 0.5), _range("leaf_size") * 0.5, trunk_r)


func _rosette(at: Vector3, n: int, length: float, collar_r: float) -> void:
	# kołnierz z łusek pod rozetą
	var collar := PackedVector3Array([at + Vector3(0, -0.35, 0), at + Vector3(0, 0.15, 0)])
	_add(collar, collar_r * 1.25, collar_r * 0.9, 1)
	var az0 := _rng.randf() * TAU
	for i in n:
		var age := 1.0 - float(i) / maxf(n - 1, 1)  # 1 = najstarszy (najniżej)
		var az := az0 + i * GOLDEN
		var el := lerpf(1.25, -0.3, age) + _rng.randf_range(-0.1, 0.1)
		var dir := Vector3(cos(az) * cos(el), sin(el), sin(az) * cos(el))
		var len := length * lerpf(0.55, 1.0, age) * _rng.randf_range(0.85, 1.05)
		var curl := lerpf(0.5, 2.0, age)
		if i >= n - 2:
			len *= 0.35
			curl = -5.5  # młody liść zwinięty jak pastorał
		_leaf(at + dir * 0.15, dir, Vector3.UP, len, FROND, curl, 0.15, 12, 1.0, at)


func _tier_tree(trunk_r: float) -> void:
	var trunk := _curve(Vector3.ZERO, Vector3.UP, _height, 14, _cfg["bend"], 1.0)
	_add(trunk, trunk_r, trunk_r * 0.4, 0)
	var top := trunk[trunk.size() - 1]
	_crown_c = top
	_crown_r = 3.0
	_crown_h = 0.6
	var tiers := _irange("tiers")
	for ti in tiers:
		var f := lerpf(0.48, 0.97, float(ti) / maxf(tiers - 1, 1))
		var origin := _along(trunk, f)
		var m := _irange("branches") - ti
		var az0 := _rng.randf() * TAU
		var blen := _range("branch_len") * lerpf(1.0, 0.45, float(ti) / tiers)
		for j in maxi(m, 3):
			var az := az0 + j * TAU / maxi(m, 3) + _rng.randf_range(-0.3, 0.3)
			var dir := Vector3(cos(az), _rng.randf_range(0.05, 0.22), sin(az)).normalized()
			var end := origin + dir * blen + Vector3(0, blen * 0.18, 0)
			var pts := _grow(origin, dir, end, blen, 0.5, 0.0, 0.1, 7)
			var r0 := trunk_r * lerpf(0.6, 0.3, f) * 0.7
			_add(pts, r0, 0.02, 1)
			for c in _irange("children"):
				var cf := _rng.randf_range(0.35, 0.9)
				var co := _along(pts, cf)
				var cd := _dir_at(pts, cf).rotated(Vector3.UP, _rng.randf_range(-1.0, 1.0) * 0.9)
				cd.y = _rng.randf_range(0.0, 0.15)
				var clen := blen * float(_cfg["child_len"]) * _rng.randf_range(0.6, 1.0)
				var cp := _grow(co, cd.normalized(), co + cd.normalized() * clen + Vector3(0, 0.15, 0), clen, 0.5, 0.0, 0.1, 5)
				_add(cp, r0 * 0.5, 0.01, 2)
	# liście-wachlarze skierowane w górę: płaskie piętra
	for b in _branches:
		if int(b["depth"]) < 1:
			continue
		var pts: PackedVector3Array = b["pts"]
		var count := int(_length(pts) * float(_cfg["leaf_density"]))
		for i in count:
			var f := _rng.randf_range(0.15, 1.0)
			var p := _along(pts, f)
			var dir := (_dir_at(pts, f) * 0.5 + _rand_vec() * 0.7 + Vector3.UP * 0.35).normalized()
			_leaf(p, dir, Vector3.UP, _range("leaf_size"), FAN, 0.3, 0.05, 1, 1.0, p - Vector3(0, 1.0, 0))
	# kryształy na końcach
	var shards := _irange("shards")
	for i in shards:
		var b: Dictionary = _branches[_rng.randi_range(1, _branches.size() - 1)]
		var pts: PackedVector3Array = b["pts"]
		var tip := pts[pts.size() - 1]
		var d := (Vector3.UP * 1.2 + _rand_vec() * 0.5).normalized()
		var len := _rng.randf_range(0.35, 0.7)
		_leaf(tip, d, _perp(d), len, SHARD, 0.0, 0.0, 1, 1.0, tip - d)
		_leaf(tip, d, _perp(d).rotated(d, PI * 0.5), len, SHARD, 0.0, 0.0, 1, 1.0, tip - d)


func _coral_tree(trunk_r: float) -> void:
	var trunk := _curve(Vector3.ZERO, Vector3.UP, _height, 8, _cfg["bend"], 1.0)
	_add(trunk, trunk_r, trunk_r * 0.85, 0)
	var top := trunk[trunk.size() - 1]
	_crown_c = top + Vector3(0, 1.2, 0)
	_crown_r = 2.5
	_crown_h = 2.0
	var n := _irange("branches")
	var az0 := _rng.randf() * TAU
	var tips: Array[Dictionary] = []
	for i in n:
		var az := az0 + i * GOLDEN
		var origin := top + Vector3(cos(az), 0, sin(az)) * trunk_r * 0.4 + Vector3(0, _rng.randf_range(-0.2, 0.1), 0)
		var dir := Vector3(cos(az) * 0.9, 0.55, sin(az) * 0.9).normalized()
		var blen := _range("branch_len")
		var target := origin + Vector3(cos(az) * blen * 0.6, blen * 0.85, sin(az) * blen * 0.6)
		var pts := _grow(origin, dir, target, blen, 0.5, 0.0, 0.12, 8)
		var r0 := trunk_r * _rng.randf_range(0.42, 0.55)
		_add(pts, r0, r0 * 0.45, 1)
		tips.append({"pts": pts, "r": r0 * 0.45})
		for c in _irange("children"):
			var cf := _rng.randf_range(0.4, 0.75)
			var co := _along(pts, cf)
			var cd := (_dir_at(pts, cf) + _perp(_dir_at(pts, cf)).rotated(_dir_at(pts, cf), _rng.randf() * TAU) * 0.9).normalized()
			cd.y = absf(cd.y) + 0.3
			var clen := blen * float(_cfg["child_len"])
			var cp := _grow(co, cd.normalized(), co + cd.normalized() * clen + Vector3(0, clen * 0.5, 0), clen, 0.5, 0.0, 0.12, 6)
			_add(cp, r0 * 0.55, r0 * 0.25, 2)
			tips.append({"pts": cp, "r": r0 * 0.25})
	for tp in tips:
		var pts: PackedVector3Array = tp["pts"]
		var tip := pts[pts.size() - 1]
		var td := _dir_at(pts, 1.0)
		# zgrubienie na końcu ramienia, z którego wyrastają macki
		_add(PackedVector3Array([tip - td * 0.05, tip + td * 0.12]), float(tp["r"]) * 1.5, float(tp["r"]) * 1.1, 2)
		var m := _irange("tuft")
		for k in m:
			var a := TAU * k / m + _rng.randf() * 0.3
			var out := _perp(td).rotated(td, a)
			var d := (td * 0.55 + out * 0.85).normalized()
			_leaf(tip + td * 0.1, d, td, _range("leaf_size"), TENDRIL, -0.8, 0.1, 4, 1.0, tip)


## Stożek z okółków (spiralna sosna): co okółek kilka konarów, okółki obracają się spiralnie,
## konary ku górze krótsze i bardziej strome; na konarach płaskie pierzaste gałązki.
func _cone_tree(trunk_r: float) -> void:
	var trunk := _curve(Vector3.ZERO, Vector3.UP, _height, 18, _cfg["bend"], 1.0)
	var turns := _rng.randf_range(1.0, 2.0)
	var amp := _rng.randf_range(0.05, 0.12)
	for i in trunk.size():
		var t := float(i) / (trunk.size() - 1)
		trunk[i] += Vector3(cos(t * turns * TAU), 0, sin(t * turns * TAU)) * amp * sin(t * PI)
	_add(trunk, trunk_r, trunk_r * 0.12, 0)
	var top := trunk[trunk.size() - 1]
	var blen0 := _range("branch_len")
	_crown_r = blen0
	_crown_h = 0.8
	_crown_c = _along(trunk, 0.5)
	var whorls := _irange("whorls")
	var from: float = _cfg["branch_from"]
	var az0 := _rng.randf() * TAU
	var wr: Array = _cfg["whorl"]
	for w in whorls:
		var u := float(w) / maxf(whorls - 1, 1)
		var f := lerpf(from, 0.94, u) + _rng.randf_range(-0.015, 0.015)
		var origin := _along(trunk, f)
		var blen := blen0 * lerpf(1.0, 0.16, pow(u, 0.85)) * _rng.randf_range(0.9, 1.08)
		var m := int(round(lerpf(float(wr[1]), float(wr[0]), u)))
		var waz := az0 + w * GOLDEN * 0.5
		for j in m:
			var az := waz + j * TAU / m + _rng.randf_range(-0.25, 0.25)
			var h := Vector3(cos(az), 0, sin(az))
			var pts := _bough(origin + h * trunk_r * 0.4, h, blen, lerpf(0.1, 0.55, u), float(_cfg["droop"]) * lerpf(1.2, 0.5, u))
			# głębokość 2: najdalszy LOD pomija konary (z daleka zasłaniają je igły)
			_add(pts, trunk_r * lerpf(0.32, 0.15, u), 0.01, 2)
			_sprays(pts, blen)
			# boczne gałązki konaru (cienkie, tylko pełny LOD), też z gałązkami igieł
			if blen > 0.6:
				for c in _irange("children"):
					var cf := _rng.randf_range(0.3, 0.8)
					var co := _along(pts, cf)
					var cd := _dir_at(pts, cf).rotated(Vector3.UP, (1.0 if c % 2 == 0 else -1.0) * _rng.randf_range(0.6, 1.0))
					var clen := blen * _rng.randf_range(0.3, 0.45)
					var tw := _bough(co, Vector3(cd.x, 0, cd.z).normalized(), clen, 0.05, 0.3, 4)
					_add(tw, 0.012, 0.005, 3)
					_sprays(tw, clen)
	# kryształowy grot na szczycie
	var d := _dir_at(trunk, 1.0)
	var spire := _rng.randf_range(0.5, 0.9)
	for k in 3:
		_leaf(top - d * 0.1, d, _perp(d).rotated(d, k * PI / 3.0), spire, SHARD, 0.0, 0.0, 1, 1.0, top - d)
	if _cfg.has("pods"):
		_lanterns()


## Konar sosny w pionowej płaszczyźnie kierunku `h`: wznosi się (rise), opada (droop), koniec podnosi.
func _bough(origin: Vector3, h: Vector3, length: float, rise: float, droop: float, steps := 8) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var sideways := Vector3(-h.z, 0, h.x) * _rng.randf_range(-0.12, 0.12)
	for i in steps + 1:
		var t := float(i) / steps
		var y := length * (rise * t - droop * t * t + droop * 0.75 * t * t * t)
		pts.append(origin + h * length * t * (1.0 - 0.1 * t) + sideways * length * t * t + Vector3.UP * y)
	return pts


## Płaskie gałązki na przemian po obu stronach konaru (jak u jodły) i jedna na końcu;
## część niżej i skośnie w dół, żeby piętro miało grubość.
func _sprays(pts: PackedVector3Array, blen: float) -> void:
	var n := int(blen * float(_cfg["leaf_density"])) + 2
	var size := _range("leaf_size")
	var wk := float(_cfg.get("leaf_width", 1.0))
	for i in n:
		var f := lerpf(0.1, 0.97, float(i) / maxf(n - 1, 1))
		var p := _along(pts, f)
		var bd := _dir_at(pts, f)
		var side := Vector3.UP.cross(bd).normalized() * (1.0 if i % 2 == 0 else -1.0)
		var d := (bd * 0.75 + side * 0.65 + Vector3.UP * _rng.randf_range(-0.15, 0.3)).normalized()
		var len := minf(size * lerpf(1.0, 0.55, f) * _rng.randf_range(0.8, 1.1), blen * 0.8)
		var hint := (Vector3.UP + _rand_vec() * 0.35).normalized()
		_leaf(p, d, hint, len, FROND, 0.35, 0.2, 3, wk, p - Vector3(0, 1.0, 0))
		if _rng.randf() < 0.45:
			var dd := (bd * 0.6 + side * 0.5 + Vector3.DOWN * 0.45).normalized()
			_leaf(p, dd, hint, len * 0.8, FROND, 0.2, 0.2, 3, wk, p - Vector3(0, 1.0, 0))
	var tip := pts[pts.size() - 1]
	var td := _dir_at(pts, 1.0)
	_leaf(tip - td * 0.05, td, Vector3.UP, minf(size * 0.6, blen * 0.6), FROND, 0.3, 0.1, 3, wk, tip - Vector3(0, 1.0, 0))


## Parasol (drzewo-latarnia): pień wygięty łukiem, na szczycie zgrubienie, z niego żebra parasola
## z bocznymi gałązkami; liście patrzą w górę, na brzegu w bok i w dół; lampiony wiszą pod żebrami.
func _parasol_tree(trunk_r: float) -> void:
	var az := _rng.randf() * TAU
	var lean := Vector3(cos(az), 0, sin(az))
	var side := Vector3(-lean.z, 0, lean.x)
	var amp := _height * _rng.randf_range(0.16, 0.26)
	var sk := _rng.randf_range(-0.3, 0.3)
	var trunk := PackedVector3Array()
	var steps := 16
	for i in steps + 1:
		var t := float(i) / steps
		# dół prawie pionowy, łuk wyżej (kolizja u podstawy zgadza się z pniem)
		var off := lean * amp * (1.6 * t * t - 0.9 * t * t * t) + side * amp * sk * sin(t * TAU) * t
		trunk.append(Vector3(0, t * _height, 0) + off + _rand_vec() * 0.015 * t)
	_add(trunk, trunk_r, trunk_r * 0.62, 0)
	var top := trunk[steps]
	_crown_r = _range("crown_r")
	_crown_h = _range("crown_h")
	_crown_c = top + Vector3(0, _crown_h * 0.3, 0)
	_add(PackedVector3Array([top - Vector3(0, 0.3, 0), top + Vector3(0, 0.12, 0)]), trunk_r * 1.35, trunk_r * 0.8, 1)
	_branches[_branches.size() - 1]["collar"] = true
	var n := _irange("branches")
	var az0 := _rng.randf() * TAU
	for i in n:
		var a := az0 + TAU * i / n + _rng.randf_range(-0.2, 0.2)
		var h := Vector3(cos(a), 0, sin(a))
		var len := _crown_r * _rng.randf_range(0.85, 1.05)
		var rib := _rib(top + Vector3(0, 0.05, 0), h, len, _crown_h)
		var r0 := trunk_r * 0.42
		_add(rib, r0, 0.02, 1)
		for c in _irange("children"):
			var f := _rng.randf_range(0.35, 0.8)
			var sgn := 1.0 if c % 2 == 0 else -1.0
			var hd := h.rotated(Vector3.UP, sgn * _rng.randf_range(0.5, 0.9))
			var clen := len * float(_cfg["child_len"]) * (1.1 - f * 0.5)
			_add(_rib(_along(rib, f), hd, clen, _crown_h * 0.5 * (1.0 - f)), r0 * 0.45, 0.01, 2)
	var type: int = _cfg["leaf"]
	for b in _branches:
		if int(b["depth"]) < 1 or b.get("collar", false):
			continue
		var pts: PackedVector3Array = b["pts"]
		var count := int(_length(pts) * float(_cfg["leaf_density"])) + 2
		for i in count:
			var f := _rng.randf_range(0.15, 1.0) if i > 1 else 1.0
			var p := _along(pts, f)
			var out := Vector3(p.x - top.x, 0, p.z - top.z)
			var r := out.length()
			out = out / r if r > 0.01 else Vector3.RIGHT
			var rim := clampf(r / _crown_r, 0.0, 1.0)
			var d := (out * lerpf(0.4, 0.9, rim) + Vector3.UP * lerpf(0.85, -0.25, rim * rim) + _rand_vec() * 0.35).normalized()
			_leaf(p, d, out, _range("leaf_size"), type, 0.5, 0.25, 2, 1.0, top - Vector3(0, 1.5, 0))
	if _cfg.has("pods"):
		_lanterns()


## Żebro parasola: łuk w górę (rise) i opadający koniec.
func _rib(origin: Vector3, h: Vector3, length: float, rise: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var steps := 8
	var sideways := Vector3(-h.z, 0, h.x) * _rng.randf_range(-0.12, 0.12)
	for i in steps + 1:
		var t := float(i) / steps
		var y := rise * (1.6 * t - t * t) - length * 0.22 * pow(t, 3.0)
		pts.append(origin + h * length * t + sideways * length * t * t + Vector3.UP * y + _rand_vec() * 0.02 * t)
	return pts


# ---------------------------------------------------------------- liście i dodatki

func _place_leaves() -> void:
	var type: int = _cfg["leaf"]
	var from: int = _cfg["leaf_from"]
	for b in _branches:
		if int(b["depth"]) < from:
			continue
		var pts: PackedVector3Array = b["pts"]
		var count := int(_length(pts) * float(_cfg["leaf_density"])) + 2
		for i in count:
			var f := _rng.randf_range(0.2, 1.0) if i > 1 else 1.0
			var p := _along(pts, f)
			var bd := _dir_at(pts, f)
			var out := (p - _crown_c)
			out = out.normalized() if out.length() > 0.01 else Vector3.UP
			if type == RIBBON:
				var d := (Vector3.DOWN + out * 0.25 + _rand_vec() * 0.12).normalized()
				var hint := Vector3(out.x, 0, out.z).normalized() if Vector2(out.x, out.z).length() > 0.05 else Vector3.RIGHT
				_leaf(p, d, hint, _range("leaf_size") * lerpf(0.6, 1.0, f), RIBBON, 0.0, 0.0, 10, float(_cfg.get("leaf_width", 1.0)), Vector3.INF, _rng.randf_range(-2.5, 2.5))
			else:
				var d := (bd * 0.45 + out * 0.8 + _rand_vec() * 0.6 + Vector3.UP * 0.2).normalized()
				_leaf(p, d, out, _range("leaf_size"), type, 0.5, 0.25, 2)


func _lanterns() -> void:
	var n := _irange("pods")
	var cands: Array[Dictionary] = []
	for b in _branches:
		if int(b["depth"]) >= 1 and not b.get("collar", false):
			cands.append(b)
	if cands.is_empty():
		return
	var size_r: Array = _cfg.get("pod_size", [0.11, 0.2])
	var len_r: Array = _cfg.get("pod_len", [0.3, 1.1])
	var from: float = _cfg.get("pod_from", 0.4)
	var pc: Color = _cfg.get("pod", Color(1, 0.6, 0.3))
	for i in n:
		var b: Dictionary = cands[_rng.randi_range(0, cands.size() - 1)]
		var p := _along(b["pts"], _rng.randf_range(from, 0.95))
		var col := pc
		if _cfg.has("pod_b") and _rng.randf() < 0.4:
			col = _cfg["pod_b"]
		col = col.lerp(Color.WHITE, _rng.randf_range(0.0, 0.12))
		_pod_recs.append([p, _rng.randf_range(len_r[0], len_r[1]), _rng.randf_range(size_r[0], size_r[1]), col, _rng.randf()])


## Lampion: cienka łodyżka i bańka (bryła obrotowa: kropla albo jajo, "pod_shape" 0..1) pod punktem
## zawieszenia. Wahadło liczy shader flora_pod (UV2.x = odległość od punktu zawieszenia, COLOR.a = faza).
func _emit_pod(buf: Buffer, rec: Array, lod: int) -> void:
	var anchor: Vector3 = rec[0]
	var len: float = rec[1]
	var size: float = rec[2]
	var col := (rec[3] as Color).srgb_to_linear()
	var phase: float = rec[4]
	var long := float(_cfg.get("pod_long", 2.4))
	var shape := float(_cfg.get("pod_shape", 0.0))
	var bark: Color = _cfg["bark"]
	var stalk := Color(bark.r * 0.7, bark.g * 0.7, bark.b * 0.7, phase)
	var sides: int = [4, 3, 3][lod]
	var sr := clampf(size * 0.08, 0.005, 0.018)
	var start := buf.verts.size()
	for i in 2:
		for s in sides + 1:
			var a := TAU * s / sides
			var n := Vector3(cos(a), 0, sin(a))
			buf.verts.append(anchor + Vector3(0, -len * i, 0) + n * sr)
			buf.normals.append(n)
			buf.uvs.append(Vector2(float(s) / sides, 0.0))
			buf.uv2s.append(Vector2(len * i, 0.0))
			buf.colors.append(stalk)
	for s in sides:
		var a := start + s
		var b := a + sides + 1
		buf.indices.append_array([a, b, a + 1, a + 1, b, b + 1])
	var top := anchor + Vector3(0, -len, 0)
	var rings: int = [10, 6, 3][lod]
	var bs: int = [12, 7, 4][lod]
	var c := Color(col.r, col.g, col.b, phase)
	start = buf.verts.size()
	for i in rings + 1:
		var t := float(i) / rings
		var r := size * pow(sin(PI * t), lerpf(0.75, 0.6, shape)) * (lerpf(0.55, 0.8, shape) + lerpf(0.45, 0.2, shape) * t)
		var y := -t * size * long
		for s in bs + 1:
			var a := TAU * s / bs
			var n := Vector3(cos(a), (0.5 - t) * 0.8, sin(a)).normalized()
			buf.verts.append(top + Vector3(cos(a) * r, y, sin(a) * r))
			buf.normals.append(n)
			buf.uvs.append(Vector2(float(s) / bs, t))
			buf.uv2s.append(Vector2(len - y, 1.0))
			buf.colors.append(c)
	for i in rings:
		for s in bs:
			var a := start + i * (bs + 1) + s
			var b := a + bs + 1
			buf.indices.append_array([a, b, a + 1, a + 1, b, b + 1])


## Liść jako pasek kart: segs odcinków od nasady wzdłuż along, zgięty o curl (w dół) i grav.
## Tylko zapisuje liść; siatkę robi _emit_leaf() dla każdego poziomu szczegółów.
func _leaf(base: Vector3, along: Vector3, hint: Vector3, length: float, type: int, curl: float, grav: float, segs: int, width_k := 1.0, center := Vector3.INF, twist := 0.0) -> void:
	var c := _crown_c if center == Vector3.INF else center
	var phase := _rng.randf()
	var col := _tint()
	_leaf_recs.append([base, along, hint, length, type, curl, grav, segs, width_k, c, twist, phase, col])


func _emit_leaf(buf: Buffer, rec: Array, lod: int) -> void:
	var base: Vector3 = rec[0]
	var hint: Vector3 = rec[2]
	var type: int = rec[4]
	var curl: float = rec[5]
	var grav: float = rec[6]
	var c: Vector3 = rec[9]
	var twist: float = rec[10]
	var many := _many_leaves() and type != SHARD
	var grow := float(LOD_SIZE[lod]) if many else 1.0
	var length: float = float(rec[3]) * (grow if type != RIBBON else lerpf(1.0, grow, 0.35))
	var width := length * float(ASPECT[type]) * float(rec[8]) * (1.0 if type != RIBBON else grow)
	var segs := maxi(1, int(round(float(rec[7]) * float(LOD_SEGS[lod]))))
	var d: Vector3 = (rec[1] as Vector3).normalized()
	var side := d.cross(hint)
	if side.length() < 0.05:
		side = d.cross(Vector3.RIGHT)
	side = side.normalized()
	var start := buf.verts.size()
	var p := base
	for s in segs + 1:
		var t := float(s) / segs
		var n := side.cross(d).normalized()
		var out := (p - c)
		out = out.normalized() if out.length() > 0.01 else Vector3.UP
		if n.dot(out) < 0.0:
			n = -n
		var nn := (n * 0.45 + out * 0.55).normalized()
		for e in [-0.5, 0.5]:
			buf.verts.append(p + side * width * e)
			buf.normals.append(nn)
			buf.uvs.append(Vector2(e + 0.5, t))
			buf.uv2s.append(Vector2(type, rec[11]))
			buf.colors.append(rec[12])
		if s < segs:
			if twist != 0.0:
				side = side.rotated(d, twist / segs)
			d = d.rotated(side, -curl / segs)
			d = (d + Vector3.DOWN * grav / segs).normalized()
			p += d * length / segs
	for s in segs:
		var a := start + s * 2
		buf.indices.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])


func _tint() -> Color:
	var h := _rng.randf_range(-0.035, 0.035)
	var v := _rng.randf_range(0.82, 1.12)
	return Color(clampf(v + h, 0.0, 2.0), clampf(v, 0.0, 2.0), clampf(v - h, 0.0, 2.0))


# ---------------------------------------------------------------- szkielet

func _add(pts: PackedVector3Array, r0: float, r1: float, depth: int) -> void:
	_branches.append({"pts": pts, "r0": r0, "r1": r1, "depth": depth})


func _curve(start: Vector3, dir: Vector3, length: float, steps: int, bend: float, upk: float) -> PackedVector3Array:
	var pts := PackedVector3Array([start])
	var d := dir.normalized()
	var p := start
	var wob := Vector3.ZERO
	for i in steps:
		wob = wob.lerp(_rand_vec() * bend, 0.5)
		d = (d + wob * 0.35 + Vector3.UP * upk * 0.06).normalized()
		p += d * (length / steps)
		pts.append(p)
	return pts


## Gałąź rośnie z `start` w kierunku `dir` i stopniowo skręca ku `target`.
func _grow(start: Vector3, dir: Vector3, target: Vector3, length: float, steer: float, droop: float, wiggle: float, steps: int) -> PackedVector3Array:
	var pts := PackedVector3Array([start])
	var p := start
	var d := dir.normalized()
	var seg := length / steps
	for i in steps:
		var to := target - p
		var k := steer * float(i + 1) / steps
		if to.length() > 0.01:
			d = d.lerp(to.normalized(), k).normalized()
		d = (d + _rand_vec() * wiggle + Vector3.DOWN * droop * float(i) / steps).normalized()
		p += d * seg
		pts.append(p)
	return pts


## Punkt na obrysie korony (kopuła): `az` kąt dookoła, `v` 0 dół .. 1 szczyt.
func _env_point(az: float, v: float) -> Vector3:
	var el := lerpf(-0.35, 1.45, v)
	var k := _rng.randf_range(0.82, 1.05)
	return _crown_c + Vector3(cos(az) * cos(el) * _crown_r, sin(el) * _crown_h, sin(az) * cos(el) * _crown_r) * k


func _project_env(p: Vector3) -> Vector3:
	var q := (p - _crown_c) / Vector3(_crown_r, _crown_h, _crown_r)
	if q.length() < 0.001:
		return p
	return _crown_c + q.normalized() * _rng.randf_range(0.8, 1.02) * Vector3(_crown_r, _crown_h, _crown_r)


func _tube(buf: Buffer, pts: PackedVector3Array, r0: float, r1: float, depth: int, lod: int) -> void:
	var n := pts.size()
	if n < 2:
		return
	var sides := mini(10 if r0 > 0.2 else (7 if r0 > 0.08 else (5 if r0 > 0.03 else 4)), int(LOD_SIDES[lod]))
	# dalsze LOD: co drugi punkt (kształt ten sam, mniej pierścieni)
	if lod > 0 and n > 4:
		var thin := PackedVector3Array()
		for i in n:
			if i % 2 == 0 or i == n - 1:
				thin.append(pts[i])
		pts = thin
		n = pts.size()
	var bark: Color = _cfg["bark"]
	var start := buf.verts.size()
	var t0 := (pts[1] - pts[0]).normalized()
	var normal := t0.cross(Vector3.RIGHT if absf(t0.x) < 0.9 else Vector3.FORWARD).normalized()
	var vlen := 0.0
	for i in n:
		var t: Vector3
		if i == 0:
			t = (pts[1] - pts[0]).normalized()
		elif i == n - 1:
			t = (pts[n - 1] - pts[n - 2]).normalized()
		else:
			t = (pts[i + 1] - pts[i - 1]).normalized()
		normal = (normal - t * normal.dot(t)).normalized()
		var binorm := t.cross(normal)
		if i > 0:
			vlen += pts[i].distance_to(pts[i - 1])
		var u := float(i) / (n - 1)
		var r := lerpf(r0, r1, pow(u, 0.8))
		if depth == 0 and i < 2:
			r *= 1.5 - 0.25 * i  # korzenie: rozszerzenie u podstawy
		var shade := lerpf(0.75, 1.05, clampf(pts[i].y / maxf(_height, 1.0), 0.0, 1.0))
		for s in sides + 1:
			var a := TAU * s / sides
			var dv := normal * cos(a) + binorm * sin(a)
			buf.verts.append(pts[i] + dv * r)
			buf.normals.append(dv)
			buf.uvs.append(Vector2(float(s) / sides, vlen))
			buf.uv2s.append(Vector2.ZERO)
			buf.colors.append(Color(bark.r * shade, bark.g * shade, bark.b * shade))
	for i in n - 1:
		for s in sides:
			var a := start + i * (sides + 1) + s
			var b := a + sides + 1
			buf.indices.append_array([a, b, a + 1, a + 1, b, b + 1])


func _mesh(buf: Buffer) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = buf.verts
	arr[Mesh.ARRAY_NORMAL] = buf.normals
	arr[Mesh.ARRAY_TEX_UV] = buf.uvs
	arr[Mesh.ARRAY_TEX_UV2] = buf.uv2s
	arr[Mesh.ARRAY_COLOR] = buf.colors
	arr[Mesh.ARRAY_INDEX] = buf.indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


# ---------------------------------------------------------------- pomocnicze

func _range(key: String) -> float:
	var r: Array = _cfg[key]
	return _rng.randf_range(r[0], r[1])


func _irange(key: String) -> int:
	var r: Array = _cfg[key]
	return _rng.randi_range(r[0], r[1])


func _rand_vec() -> Vector3:
	return Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1))


func _perp(d: Vector3) -> Vector3:
	var p := d.cross(Vector3.UP)
	if p.length() < 0.05:
		p = d.cross(Vector3.RIGHT)
	return p.normalized()


func _length(pts: PackedVector3Array) -> float:
	var l := 0.0
	for i in range(1, pts.size()):
		l += pts[i].distance_to(pts[i - 1])
	return l


func _along(pts: PackedVector3Array, f: float) -> Vector3:
	var x := clampf(f, 0.0, 1.0) * (pts.size() - 1)
	var i := mini(int(x), pts.size() - 2)
	return pts[i].lerp(pts[i + 1], x - i)


func _dir_at(pts: PackedVector3Array, f: float) -> Vector3:
	var x := clampf(f, 0.0, 1.0) * (pts.size() - 1)
	var i := mini(int(x), pts.size() - 2)
	return (pts[i + 1] - pts[i]).normalized()
