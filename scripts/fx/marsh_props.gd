class_name MarshProps
extends RefCounted
## Modele otoczenia Bagien Mgieł (art/models/marsh/*.glb, z tools/blender/marsh_props.py).
## Materiały z Blendera to tylko nazwy: tu dostają wspólny shader bagna (marsh_prop.gdshader)
## z kolorem, świeceniem i ruchem (kołysanie, zwisanie pasm, kołysanie lilii na wodzie).

const PATH := "res://art/models/marsh/%s.glb"
const SHADER := preload("res://art/materials/marsh_prop.gdshader")

## Parametry shadera dla każdego materiału z Blendera (po nazwie).
const MATERIALS := {
	"Blackbark": {"albedo": Color(1, 1, 1), "roughness": 0.6, "rim_strength": 0.2},
	"Deadwood": {"albedo": Color(1, 1, 1), "roughness": 0.75, "rim_strength": 0.15, "dangle": 0.16},
	"MossBeard": {"albedo": Color(1, 1, 1), "roughness": 0.85, "glows": true, "glow_color": Color(0.45, 1.0, 0.7),
		"strength_in": 0.0, "strength_out": 0.3, "pulse": 0.5, "pulse_speed": 0.4, "dangle": 0.14},
	"WeeperBark": {"albedo": Color(1, 1, 1), "roughness": 0.8, "rim_strength": 0.2},
	"WeeperFrond": {"albedo": Color(1, 1, 1), "roughness": 0.6, "hang": 0.3},
	"HoneyBead": {"albedo": Color(0.95, 0.62, 0.22), "glows": true, "glow_color": Color(1.0, 0.6, 0.16),
		"strength_in": 1.1, "strength_out": 1.1, "pulse": 0.5, "pulse_speed": 0.7, "hang": 0.3},
	"Sedge": {"albedo": Color(1, 1, 1), "roughness": 0.7},
	"Mound": {"albedo": Color(1, 1, 1), "roughness": 0.9, "rim_strength": 0.1},
	"Reed": {"albedo": Color(1, 1, 1), "roughness": 0.6},
	"Cattail": {"albedo": Color(0.32, 0.19, 0.1), "roughness": 0.85},
	"LilyPad": {"albedo": Color(1, 1, 1), "roughness": 0.35, "bob": 0.015},
	"LilyFlower": {"albedo": Color(1, 1, 1), "roughness": 0.5, "glows": true, "glow_color": Color(1.0, 0.72, 0.3),
		"strength_in": 1.4, "strength_out": 0.0, "pulse": 0.3, "bob": 0.015},
	"Honeybell": {"albedo": Color(0.95, 0.6, 0.2), "roughness": 0.5, "glows": true, "glow_color": Color(1.0, 0.62, 0.2),
		"strength_in": 0.4, "strength_out": 1.4, "pulse": 0.4, "pulse_speed": 0.9},
	"Bracket": {"albedo": Color(0.55, 0.6, 0.55), "roughness": 0.55, "glows": true, "glow_color": Color(0.3, 1.0, 0.8),
		"strength_in": 0.2, "strength_out": 0.5},
	"BracketGill": {"albedo": Color(0.4, 0.55, 0.5), "roughness": 0.6, "glows": true, "glow_color": Color(0.3, 1.0, 0.8),
		"strength_in": 1.2, "strength_out": 0.6, "pulse": 0.4},
	"Bone": {"albedo": Color(1, 1, 1), "roughness": 0.75, "rim_strength": 0.25},
	"Heather": {"albedo": Color(1, 1, 1), "roughness": 0.85},
	"Stump": {"albedo": Color(1, 1, 1), "roughness": 0.7},
	# Stworzenia (art/models/marsh/*.glb z tools/blender/marsh_creatures.py).
	"Chitin": {"albedo": Color(1, 1, 1), "roughness": 0.3, "rim_strength": 0.4},
	"RazorEye": {"albedo": Color(0.2, 0.8, 0.6), "glows": true, "glow_color": Color(0.3, 1.0, 0.7),
		"strength_in": 1.6, "strength_out": 1.6, "pulse": 0.2},
	"FrogSkin": {"albedo": Color(1, 1, 1), "roughness": 0.4, "glows": true, "glow_color": Color(0.75, 1.0, 0.2),
		"strength_in": 1.2, "strength_out": 1.2, "pulse": 0.5, "pulse_speed": 2.0},
	"ToxicSac": {"albedo": Color(0.7, 0.9, 0.2), "roughness": 0.3, "glows": true, "glow_color": Color(0.75, 1.0, 0.2),
		"strength_in": 2.0, "strength_out": 2.0, "pulse": 0.5, "pulse_speed": 2.0},
	"FrogEye": {"albedo": Color(1.0, 0.8, 0.2), "glows": true, "glow_color": Color(1.0, 0.75, 0.15),
		"strength_in": 1.4, "strength_out": 1.4, "pulse": 0.2},
	"Eye": {"albedo": Color(0.03, 0.03, 0.03), "roughness": 0.15},
	"Beak": {"albedo": Color(1, 1, 1), "roughness": 0.45},
	"IronOre": {"albedo": Color(1, 1, 1), "roughness": 0.45, "rim_strength": 0.35},
	# Przedmioty: projekt (zwój), Waders, Honey Tea.
	"Parchment": {"albedo": Color(1, 1, 1), "roughness": 0.8},
	"Rubber": {"albedo": Color(1, 1, 1), "roughness": 0.5, "rim_strength": 0.3},
	"Metal": {"albedo": Color(0.7, 0.68, 0.62), "roughness": 0.3},
	"Ceramic": {"albedo": Color(1, 1, 1), "roughness": 0.3},
	"HoneyLiquid": {"albedo": Color(0.9, 0.55, 0.15), "roughness": 0.2, "glows": true, "glow_color": Color(1.0, 0.6, 0.15),
		"strength_in": 0.6, "strength_out": 0.6, "pulse": 0.2},
	# Stilt Shoebill i Bog Basilisk.
	"Feather": {"albedo": Color(1, 1, 1), "roughness": 0.85, "rim_strength": 0.35},
	"BirdSkin": {"albedo": Color(1, 1, 1), "roughness": 0.55, "rim_strength": 0.25},
	"BogSkin": {"albedo": Color(1, 1, 1), "roughness": 0.25, "rim_strength": 0.45},
	"BogEye": {"albedo": Color(1.0, 0.65, 0.15), "glows": true, "glow_color": Color(1.0, 0.55, 0.08),
		"strength_in": 3.0, "strength_out": 3.0, "pulse": 0.2, "pulse_speed": 0.5},
	"MawGlow": {"albedo": Color(0.22, 0.05, 0.03), "glows": true, "glow_color": Color(0.8, 0.22, 0.07),
		"strength_in": 0.6, "strength_out": 0.6, "pulse": 0.3, "pulse_speed": 0.4},
	"Tongue": {"albedo": Color(1, 1, 1), "roughness": 0.3, "rim_strength": 0.3},
	"BogWeed": {"albedo": Color(1, 1, 1), "roughness": 0.7, "dangle": 0.12},
	"Tooth": {"albedo": Color(1, 1, 1), "roughness": 0.4, "rim_strength": 0.2},
	"MudBlob": {"albedo": Color(0.09, 0.07, 0.04), "roughness": 0.3},
	"PaddyWater": {"albedo": Color(1, 1, 1), "roughness": 0.05, "rim_strength": 0.6, "bob": 0.004},
	"RiceLeaf": {"albedo": Color(1, 1, 1), "roughness": 0.6},
	"RiceGrain": {"albedo": Color(1, 1, 1), "roughness": 0.55},
	"Soil": {"albedo": Color(1, 1, 1), "roughness": 0.9},
	"Twig": {"albedo": Color(1, 1, 1), "roughness": 0.85, "rim_strength": 0.15},
	"Burlap": {"albedo": Color(1, 1, 1), "roughness": 0.95},
	"Powder": {"albedo": Color(1, 1, 1), "roughness": 0.95},
	"BirdLeg": {"albedo": Color(1, 1, 1), "roughness": 0.6},
	"EyeGlow": {"albedo": Color(1.0, 0.9, 0.6), "glows": true, "glow_color": Color(1.0, 0.85, 0.5),
		"strength_in": 1.2, "strength_out": 1.2, "pulse": 0.1},
	"Scale": {"albedo": Color(1, 1, 1), "roughness": 0.35, "rim_strength": 0.4},
	"Frill": {"albedo": Color(0.3, 0.11, 0.4), "roughness": 0.35, "rim_strength": 0.9},
	"GazeEye": {"albedo": Color(0.7, 0.4, 1.0), "glows": true, "glow_color": Color(0.75, 0.4, 1.0),
		"strength_in": 2.0, "strength_out": 2.0, "pulse": 0.5, "pulse_speed": 3.0},
	"GazeGold": {"albedo": Color(1.0, 0.8, 0.3), "glows": true, "glow_color": Color(1.0, 0.75, 0.2),
		"strength_in": 1.4, "strength_out": 1.4, "pulse": 0.3, "pulse_speed": 3.0},
	# Pijawki (art/models/marsh/leech.glb): wicie w shaderze, pomarańczowy pasek na grzbiecie lekko się tli.
	"Leech": {"albedo": Color(1, 1, 1), "roughness": 0.2, "rim_strength": 0.5, "glows": true, "glow_color": Color(1.0, 0.35, 0.1),
		"strength_in": 0.5, "strength_out": 0.5, "pulse": 0.4, "pulse_speed": 2.0, "wriggle": 0.035},
	# Olbrzymy Mire Titan (art/models/marsh/titan_*.glb z tools/blender/marsh_titan_models.py; korzenie: MarshTitans).
	# Świecenie hub i blizn ustawia MarshTitans.set_night (w dzień słabo, nocą mocno).
	"TitanLeaf": {"albedo": Color(1, 1, 1), "roughness": 0.8, "hang": 0.35, "hang_top": 95.0, "hang_len": 70.0},
	"TitanShelf": {"albedo": Color(0.78, 0.6, 0.4), "roughness": 0.6, "glows": true, "glow_color": Color(1.0, 0.6, 0.25),
		"strength_in": 0.0, "strength_out": 0.0, "pulse": 0.3},
	"TitanShelfGill": {"albedo": Color(0.55, 0.4, 0.25), "roughness": 0.7, "glows": true, "glow_color": Color(1.0, 0.55, 0.2),
		"strength_in": 0.0, "strength_out": 0.0, "pulse": 0.3},
	"TitanScar": {"albedo": Color(0.32, 0.18, 0.4), "roughness": 0.35, "glows": true, "glow_color": Color(0.75, 0.3, 1.0),
		"strength_in": 0.35, "strength_out": 0.35, "pulse": 0.6, "pulse_speed": 1.3, "pulse_travel": 7.0},
}

## Nowy wygląd (marsh_prop_look.gdshader): [kolor krainy, prześwit]. Reszta ma wartości z shadera: 1 i 0.5.
## Akcenty zachowują własny kolor (0), stwory i przedmioty w połowie, liście świecą pod światło.
const LOOK := {
	"Honeybell": [0.0, 0.8], "HoneyBead": [0.0, 0.5], "LilyFlower": [0.0, 0.8], "TitanScar": [0.0, 0.0], "HoneyLiquid": [0.0, 0.5],
	"Sedge": [1.0, 0.9], "Reed": [1.0, 0.9], "WeeperFrond": [1.0, 1.0], "TitanLeaf": [1.0, 0.9], "LilyPad": [1.0, 0.6], "Heather": [0.6, 0.8],
	"Blackbark": [1.0, 0.0], "WeeperBark": [1.0, 0.0], "Deadwood": [1.0, 0.0], "Stump": [1.0, 0.0], "Mound": [1.0, 0.0],
	"Bone": [0.5, 0.0], "IronOre": [0.3, 0.0], "Tooth": [0.3, 0.0], "Parchment": [0.3, 0.3], "Ceramic": [0.3, 0.0], "Rubber": [0.3, 0.0],
	"Metal": [0.3, 0.0], "Burlap": [0.3, 0.0], "Powder": [0.3, 0.0],
	"Chitin": [0.5, 0.0], "FrogSkin": [0.5, 0.0], "ToxicSac": [0.0, 0.6], "RazorEye": [0.0, 0.0], "FrogEye": [0.0, 0.0], "Eye": [0.0, 0.0],
	"Beak": [0.4, 0.0], "Feather": [0.5, 0.3], "BirdSkin": [0.5, 0.0], "BirdLeg": [0.5, 0.0], "BogSkin": [0.5, 0.0], "BogEye": [0.0, 0.0],
	"MawGlow": [0.0, 0.0], "Tongue": [0.2, 0.3], "EyeGlow": [0.0, 0.0], "Scale": [0.5, 0.0], "Frill": [0.0, 0.6], "GazeEye": [0.0, 0.0],
	"GazeGold": [0.0, 0.0], "Leech": [0.2, 0.0],
}

## Materiały, które nie idą przez wspólny shader (przezroczyste skrzydła ważki).
const MEMBRANE_COLOR := Color(0.6, 0.85, 0.95, 0.35)

## Ruch całego modelu (dopisywany do każdego materiału tego modelu).
const MOTION := {
	"tussock_a": {"sway": 0.08, "size_ref": 1.0},
	"tussock_b": {"sway": 0.08, "size_ref": 0.9},
	"tussock_dry": {"sway": 0.1, "size_ref": 0.8, "sway_speed": 1.1},
	"reeds": {"sway": 0.16, "size_ref": 2.2},
	"honeybell": {"sway": 0.05, "size_ref": 0.7},
	"rice_paddy": {"sway": 0.06, "size_ref": 0.6, "sway_speed": 1.0},
	"heather_a": {"sway": 0.04, "size_ref": 0.45, "sway_speed": 1.2},
	"heather_b": {"sway": 0.04, "size_ref": 0.4, "sway_speed": 1.2},
	"weeper_a": {"hang_top": 11.0, "hang_len": 8.0},
	"weeper_b": {"hang_top": 14.0, "hang_len": 10.0},
}

static var _meshes: Dictionary = {}
static var _materials: Dictionary = {}  # nazwa|model -> Material


## Siatka modelu z podmienionymi materiałami (z pamięci podręcznej) i transformacja z pliku.
## Rodzaje z DetailGen są generowane z ziarna (`variant`: jeden z DetailGen.VARIANTS kształtów);
## `use_model` = true: zawsze model z Blendera (porównania).
static func mesh(prop: String, variant := 0, use_model := false) -> Array:
	if not use_model and DetailGen.has_kind(prop):
		var gkey := "%s#%d" % [prop, variant]
		if not _meshes.has(gkey):
			_meshes[gkey] = [DetailGen.mesh(prop, variant, func(n: String, p: String) -> Material: return material(n, p)), Transform3D.IDENTITY]
		return _meshes[gkey]
	if _meshes.has(prop):
		return _meshes[prop]
	var scene := load(PATH % prop) as PackedScene
	var root := scene.instantiate()
	var mi := _find_mesh(root)
	var result := [null, Transform3D.IDENTITY]
	if mi:
		var m := mi.mesh.duplicate() as Mesh
		for i in m.get_surface_count():
			var src := m.surface_get_material(i)
			if src:
				m.surface_set_material(i, material(src.resource_name, prop))
		result = [m, _relative(root, mi)]
	root.free()
	_meshes[prop] = result
	return result


## Pojedynczy egzemplarz modelu (kości kurhanu, pnie areny): węzeł z MeshInstance3D z materiałami bagna.
## Ustaw transformację zwróconego węzła (siatka w środku ma transformację z pliku).
static func instance(prop: String) -> Node3D:
	var info := mesh(prop)
	var holder := Node3D.new()
	holder.name = prop
	var mi := MeshInstance3D.new()
	mi.mesh = info[0]
	mi.transform = info[1]
	holder.add_child(mi)
	return holder


## Podmienia materiały całego modelu (stworzenia: kilka węzłów) na materiały bagna.
static func apply(node: Node, prop := "") -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			if src:
				mi.set_surface_override_material(i, material_any(src.resource_name, prop))
	for child in node.get_children():
		apply(child, prop)


## Jak material(), ale skrzydła ważek dostają przezroczysty, lekko świecący materiał.
static func material_any(blender_name: String, prop := "") -> Material:
	if _base_name(blender_name) != "Membrane":
		return material(blender_name, prop)
	if _materials.has("Membrane"):
		return _materials["Membrane"]
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.albedo_color = MEMBRANE_COLOR
	m.roughness = 0.15
	m.metallic_specular = 0.9
	m.emission_enabled = true
	m.emission = Color(0.3, 0.75, 0.85)
	m.emission_energy_multiplier = 0.25
	m.rim_enabled = true
	m.rim = 0.6
	_materials["Membrane"] = m
	return m


static func material(blender_name: String, prop := "") -> ShaderMaterial:
	var key := blender_name + "|" + prop
	if _materials.has(key):
		return _materials[key]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	var params: Dictionary = MATERIALS.get(_base_name(blender_name), {})
	for k in params:
		m.set_shader_parameter(k, params[k])
	var look: Array = LOOK.get(_base_name(blender_name), [])
	if not look.is_empty():
		m.set_shader_parameter("look_land_k", look[0])
		m.set_shader_parameter("look_through", look[1])
	var motion: Dictionary = MOTION.get(prop, {})
	for k in motion:
		m.set_shader_parameter(k, motion[k])
	_materials[key] = m
	return m


## Blender dopisuje ".001" do powtórzonych nazw.
static func _base_name(n: String) -> String:
	var dot := n.find(".")
	return n if dot < 0 else n.substr(0, dot)


static func _find_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node
	for child in node.get_children():
		var found := _find_mesh(child)
		if found:
			return found
	return null


static func _relative(root: Node, node: Node3D) -> Transform3D:
	var t := node.transform
	var p := node.get_parent()
	while p and p != root:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t
