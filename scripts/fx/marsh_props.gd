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
	# Nowe rośliny (MarshFlora). Klosz świeci tylko brzegiem, kropla w środku cała; kolor akcentu daje MarshMood.
	"Curl": {"albedo": Color(1, 1, 1), "roughness": 0.7},
	"BigLeaf": {"albedo": Color(1, 1, 1), "roughness": 0.7},
	"Cushion": {"albedo": Color(1, 1, 1), "roughness": 0.8},
	"Bellcap": {"albedo": Color(1.0, 0.12, 0.62), "roughness": 0.6, "glows": true, "glow_color": Color(1.0, 0.12, 0.62),
		"strength_in": 0.0, "strength_out": 0.55, "pulse": 0.3, "pulse_speed": 0.9},
	"BellDrop": {"albedo": Color(1.0, 0.12, 0.62), "glows": true, "glow_color": Color(1.0, 0.12, 0.62),
		"strength_in": 1.3, "strength_out": 1.3, "pulse": 0.4, "pulse_speed": 0.9},
	# Kurhan, gniazdo i znajdźki (MarshFlora). Kość ledwo się żarzy, żeby w cieniu nie zlała się z zielenią; znajdźka świeci cała, delikatnie.
	"GiantBone": {"albedo": Color(1, 1, 1), "roughness": 0.8, "glows": true, "glow_color": Color(1.0, 0.86, 0.66),
		"strength_in": 0.045, "strength_out": 0.045, "pulse": 0.0, "far_dark": 1.0},
	"GnawedWood": {"albedo": Color(1, 1, 1), "roughness": 0.8},
	"BoneDark": {"albedo": Color(1, 1, 1), "roughness": 0.95},
	"ItemIron": {"albedo": Color(0.75, 0.75, 0.75), "glows": true, "glow_color": Color(1.0, 0.35, 0.08), "strength_in": 0.15, "strength_out": 0.15, "pulse": 0.4, "pulse_speed": 2.0},
	"ItemGland": {"albedo": Color(0.6, 0.6, 0.6), "glows": true, "glow_color": Color(0.75, 1.0, 0.1), "strength_in": 0.3, "strength_out": 0.3, "pulse": 0.4, "pulse_speed": 2.0},
	"ItemBone": {"albedo": Color(0.85, 0.85, 0.85), "glows": true, "glow_color": Color(1.0, 0.8, 0.5), "strength_in": 0.1, "strength_out": 0.1, "pulse": 0.4, "pulse_speed": 2.0},
	"ItemPaper": {"albedo": Color(0.6, 0.6, 0.6), "glows": true, "glow_color": Color(1.0, 0.75, 0.4), "strength_in": 0.1, "strength_out": 0.1, "pulse": 0.4, "pulse_speed": 2.0},
	"ItemBand": {"albedo": Color(0.7, 0.7, 0.7), "glows": true, "glow_color": Color(0.1, 0.9, 0.9), "strength_in": 0.3, "strength_out": 0.3, "pulse": 0.4, "pulse_speed": 2.0},
	"ItemStalk": {"albedo": Color(1, 1, 1), "roughness": 0.6},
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
	"Bellcap": [0.0, 0.9], "BellDrop": [0.0, 0.5], "Curl": [1.0, 0.2], "BigLeaf": [1.0, 0.9], "Cushion": [1.0, 0.35], "MossBeard": [1.0, 0.9], "Cattail": [0.5, 0.0],
	"Sedge": [1.0, 0.9], "Reed": [1.0, 0.9], "WeeperFrond": [1.0, 1.0], "TitanLeaf": [1.0, 0.9], "LilyPad": [1.0, 0.6], "Heather": [0.6, 0.8],
	"Blackbark": [1.0, 0.0], "WeeperBark": [1.0, 0.0], "Deadwood": [1.0, 0.0], "Stump": [1.0, 0.0], "Mound": [1.0, 0.0],
	"GiantBone": [0.12, 0.0], "BoneDark": [0.2, 0.0], "GnawedWood": [0.12, 0.0], "Twig": [0.35, 0.0], "ItemIron": [0.0, 0.0], "ItemGland": [0.0, 0.6], "ItemBone": [0.0, 0.0],
	"ItemPaper": [0.0, 0.2], "ItemBand": [0.0, 0.0], "ItemStalk": [0.0, 0.0],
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
	"m_grass": {"sway": 0.07, "size_ref": 0.6},
	"m_grass_tall": {"sway": 0.12, "size_ref": 1.1},
	"m_grass_dry": {"sway": 0.06, "size_ref": 0.45, "sway_speed": 1.1},
	"m_grass_giant": {"sway": 0.3, "size_ref": 4.0, "sway_speed": 0.55, "part": 4.0},
	"m_reeds": {"sway": 0.12, "size_ref": 2.2},
	"m_reeds_safe": {"sway": 0.12, "size_ref": 2.2},
	"m_reeds_giant": {"sway": 0.3, "size_ref": 6.0, "sway_speed": 0.5},
	"m_bell": {"sway": 0.06, "size_ref": 0.9, "look_size": 0.45},
	"m_bell_giant": {"sway": 0.3, "size_ref": 9.5, "sway_speed": 0.4, "look_size": 1.8},
	"m_curl": {"sway": 0.06, "size_ref": 2.0, "sway_speed": 0.6},
	"m_curl_giant": {"sway": 0.22, "size_ref": 9.0, "sway_speed": 0.35},
	"m_fan": {"sway": 0.14, "size_ref": 5.0, "sway_speed": 0.5, "look_size": 1.8, "part": 4.5},
	"m_mound": {"sway": 0.05, "size_ref": 4.5, "sway_speed": 0.5},
	"m_weep_s": {"sway": 0.12, "size_ref": 9.0, "sway_speed": 0.5},
	"m_weep_l": {"sway": 0.2, "size_ref": 17.0, "sway_speed": 0.4},
	"m_stilt": {"sway": 0.22, "size_ref": 24.0, "sway_speed": 0.3},
	"m_bone": {"look_size": 1.0},
	"m_nest": {"look_size": 1.0},
	"m_item_iron": {"look_size": 0.5}, "m_item_gland": {"look_size": 0.8}, "m_item_bones": {"look_size": 0.8},
	"m_item_tooth": {"look_size": 0.8}, "m_item_plan": {"look_size": 0.8},
	"m_titan": {"hang": 0.35, "hang_top": 95.0, "hang_len": 70.0},
	"rice_paddy": {"sway": 0.06, "size_ref": 0.6, "sway_speed": 1.0},
	"heather_a": {"sway": 0.04, "size_ref": 0.45, "sway_speed": 1.2},
	"heather_b": {"sway": 0.04, "size_ref": 0.4, "sway_speed": 1.2},
	"weeper_a": {"hang_top": 11.0, "hang_len": 8.0},
	"weeper_b": {"hang_top": 14.0, "hang_len": 10.0},
}

## Nocne świecenie w nowym wyglądzie: "materiał|model" -> parametry (tip_accent: kolor akcentu krainy z MarshMood).
const NIGHT_TIPS := {
	"Curl|m_curl": {"tip_glow": 0.8, "tip_from": 0.72}, "Curl|m_curl_giant": {"tip_glow": 0.8, "tip_from": 0.72},
	"Sedge|m_grass_tall": {"tip_glow": 0.3, "tip_from": 0.75}, "Sedge|m_grass_giant": {"tip_glow": 0.3, "tip_from": 0.75},
	"Cattail|m_reeds": {"tip_glow": 0.6, "tip_from": 0.6, "tip_rim": 0.6}, "Cattail|m_reeds_giant": {"tip_glow": 0.6, "tip_from": 0.6, "tip_rim": 0.6},
	"BellDrop|m_reeds": {"tip_glow": 1.6, "tip_from": -1.0}, "BellDrop|m_reeds_giant": {"tip_glow": 1.6, "tip_from": -1.0},
	"Leech|leech": {"tip_glow": 0.45, "tip_from": 2.0, "tip_mask": 1.0},
}

## Stwory w nowym wyglądzie: "materiał|model" -> [ciało, znak, próg jasności, świecenie znaku nocą, pogrubienie].
## Ciało w śliwce lub granacie odcina się od zieleni, ciepły znak ostrzega. Zieleni stwory nie biorą (look_land_k).
const COATS := {
	"Chitin|razorwing": [Color("7a34ac"), Color("ff8420"), Vector2(0.06, 0.2), 0.35, 0.025],
	"FrogSkin|puffer_frog": [Color("8a44d0"), Color("ffc23c"), Vector2(0.06, 0.3), 0.3, 0.0],
	"Feather|shoebill": [Color("4a62c8"), Color("9fb0f0"), Vector2(0.05, 0.12), 0.15, 0.02],
	"BirdLeg|shoebill": [Color("d8662a"), Color("ff9a40"), Vector2(0.1, 0.4), 0.3, 0.035],
	"Beak|shoebill": [Color("d8662a"), Color("ffb44c"), Vector2(0.1, 0.3), 0.3, 0.015],
	"Scale|basilisk": [Color("a03068"), Color("ff9a3c"), Vector2(0.06, 0.4), 0.25, 0.03],
	"Feather|bonepicker": [Color("7a3660"), Color("e8c8a0"), Vector2(0.06, 0.3), 0.12, 0.01],
	"BirdSkin|bonepicker": [Color("e0503c"), Color("ff8a5c"), Vector2(0.1, 0.25), 0.25, 0.015],
	"BogSkin|bogmaw": [Color("9a2f86"), Color("f09a34"), Vector2(0.06, 0.25), 0.2, 0.02],
}

static var _meshes: Dictionary = {}
static var _materials: Dictionary = {}  # nazwa|model -> Material


## Siatka modelu z podmienionymi materiałami (z pamięci podręcznej) i transformacja z pliku.
## Rodzaje z DetailGen są generowane z ziarna (`variant`: jeden z DetailGen.VARIANTS kształtów);
## `use_model` = true: zawsze model z Blendera (porównania).
static func mesh(prop: String, variant := 0, use_model := false) -> Array:
	if MarshFlora.has_kind(prop):
		var fkey := "%s#%d" % [prop, variant]
		if not _meshes.has(fkey):
			_meshes[fkey] = [MarshFlora.mesh(prop, variant, func(n: String, p: String) -> Material: return material(n, p)), Transform3D.IDENTITY]
		return _meshes[fkey]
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
static func instance(prop: String, variant := 0) -> Node3D:
	var info := mesh(prop, variant)
	var holder := Node3D.new()
	holder.name = prop
	var mi := MeshInstance3D.new()
	mi.mesh = info[0]
	mi.transform = info[1]
	holder.add_child(mi)
	return holder


## Nowy kształt, jeśli bagno ma nowy wygląd: "rib" -> "m_rib" (kości i pnie z MarshFlora).
static func fresh(prop: String) -> String:
	return "m_" + prop if LandLook.wants_new(&"marsh") else prop


## Podmienia materiały całego modelu (stworzenia: kilka węzłów) na materiały bagna.
static func apply(node: Node, prop := "") -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if LandLook.wants_new(&"marsh"):
			mi.mesh = _thicker(mi.mesh, prop)
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			if src:
				mi.set_surface_override_material(i, material_any(src.resource_name, prop))
	for child in node.get_children():
		apply(child, prop)


## Siatka stwora z pogrubionymi nogami i piórami (COATS). W siatce, a nie w shaderze: błysk trafienia i zapowiedź
## ataku to nakładki na tej samej siatce i pod grubszą skórą nie byłoby ich widać.
static func _thicker(source: Mesh, prop: String) -> Mesh:
	var by := []
	for i in source.get_surface_count():
		var src := source.surface_get_material(i)
		var coat: Array = COATS.get((_base_name(src.resource_name) if src else "") + "|" + prop, [])
		by.append(float(coat[4]) if not coat.is_empty() else 0.0)
	if by.is_empty() or by.max() <= 0.0:
		return source
	var key := "thick|%s|%d" % [prop, source.get_instance_id()]
	if _meshes.has(key):
		return _meshes[key][0]
	var out := ImporterMesh.new()
	for i in source.get_surface_count():
		var arr := source.surface_get_arrays(i)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for k in verts.size():
			verts[k] += normals[k] * float(by[i])
		arr[Mesh.ARRAY_VERTEX] = verts
		if prop == "bogmaw" and i == 0 and source.get_aabb().size.z > 8.0:
			_add_hips(arr)
		out.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, source.surface_get_material(i))
	out.generate_lods(60.0, 25.0, [])
	_meshes[key] = [out.get_mesh(), source]  # źródło trzymane, żeby numer nie wrócił do innej siatki
	return _meshes[key][0]


## Biodra Bogmawa: w modelu tylne nogi kończą się pustym walcem obok tułowia. Gruby, zamknięty mostek łączy je z ciałem.
static func _add_hips(arr: Array) -> void:
	var g := MarshFlora.new()
	for side: float in [1.0, -1.0]:
		# trzy zachodzące na siebie bryły: normalne wszędzie na zewnątrz, więc jasna krawędź zostaje cienka
		for q: Array in [[Vector3(0.65 * side, 1.02, -2.0), 0.74], [Vector3(1.0 * side, 0.98, -2.12), 0.66], [Vector3(1.28 * side, 0.84, -2.25), 0.54]]:
			g._blob("Hip", q[0], Vector3.ONE * float(q[1]), 3, 0.02, func(_d: Vector3, _k: float) -> Color: return Color(0.08, 0.08, 0.06, 0.0))
	var hip: DetailGen.Surf = g._surfs["Hip"]
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var from := verts.size()
	verts.append_array(hip.verts)
	normals.append_array(hip.normals)
	colors.append_array(hip.colors)
	uvs.append_array(hip.uvs)
	for k in hip.indices:
		indices.append(k + from)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = indices
	arr[Mesh.ARRAY_TANGENT] = null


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
	if LandLook.wants_new(&"marsh"):  # skrzydła ważki mają być widoczne na zielonej mgle
		m.albedo_color = Color(1.0, 0.86, 0.62, 0.62)
		m.emission = Color(1.0, 0.6, 0.25)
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
	var coat: Array = COATS.get(_base_name(blender_name) + "|" + prop, [])
	if not coat.is_empty():
		m.set_shader_parameter("coat", 1.0)
		m.set_shader_parameter("coat_lo", coat[0])
		m.set_shader_parameter("coat_hi", coat[1])
		m.set_shader_parameter("coat_edge", coat[2])
		m.set_shader_parameter("coat_glow", coat[3])
		m.set_shader_parameter("look_land_k", 0.08)
		m.set_shader_parameter("look_size", 1.5)
	var tips: Dictionary = NIGHT_TIPS.get(_base_name(blender_name) + "|" + prop, {})
	for k in tips:
		m.set_shader_parameter(k, tips[k])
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
