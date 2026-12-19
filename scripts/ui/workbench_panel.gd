class_name WorkbenchPanel
extends UiPanel
## Okno warsztatu jako drzewko ulepszeń: karty receptur połączone liniami.
## Linie pokazują kolejność rozwoju (wizualnie, bez blokowania). Dwie pierwsze kolumny to dolina:
## pierwszy rząd z kryształów, drugi z rzadszych materiałów, trzeci z nocnych; czwarty rząd to las
## (plany od Sporekinów). Trzecia kolumna to bagno w kolejności zdobywania planów:
## Waders (dziupla olbrzyma) -> Bone Meal (Bonepicker) -> Rice Paddy (Bogmaw Elder).
## Karta: ikona, nazwa, koszt, stan (Owned / Craft / Missing).

signal crafted(id: StringName)

const NODE_SIZE := Vector2(320, 104)
## Odstęp kolumn i rzędów siatki kart.
const STEP := Vector2(360, 135)
const COLUMNS := 4
const TREE_SIZE := Vector2(1440, 660)
## Pozycje kart w drzewku (lewy górny róg). Receptura spoza listy dostaje pierwsze wolne pole siatki.
const LAYOUT := {
	&"fence": Vector2(20, 10), &"can_mk2": Vector2(380, 10), &"waders": Vector2(740, 10),
	&"backpack_mk2": Vector2(20, 145), &"pistol_mk2": Vector2(380, 145), &"bone_meal": Vector2(740, 145),
	&"drone": Vector2(20, 280), &"lamp_mk2": Vector2(380, 280), &"rice_paddy": Vector2(740, 280),
	&"spore_mask": Vector2(20, 415), &"fungicide": Vector2(380, 415), &"insulated_suit": Vector2(740, 415),
	&"ice_pick": Vector2(740, 550), &"resonance_harp": Vector2(380, 550),
	&"cryo_rifle": Vector2(1100, 550), &"cryo_pylon": Vector2(1100, 415),
}
const LINKS := [[&"fence", &"backpack_mk2"], [&"can_mk2", &"pistol_mk2"], [&"backpack_mk2", &"drone"], [&"pistol_mk2", &"lamp_mk2"],
	[&"waders", &"bone_meal"], [&"bone_meal", &"rice_paddy"], [&"insulated_suit", &"ice_pick"], [&"ice_pick", &"cryo_rifle"], [&"cryo_rifle", &"cryo_pylon"]]
const ICONS := {
	&"fence": &"fence_post", &"can_mk2": &"water_misty", &"backpack_mk2": &"sample_glowmoss", &"drone": &"drone_dock",
	&"pistol_mk2": &"thorn", &"lamp_mk2": &"glow_spores",
	&"spore_mask": &"spore_mask", &"fungicide": &"fungicide", &"waders": &"waders", &"bone_meal": &"bone_meal", &"rice_paddy": &"rice",
	&"insulated_suit": &"frost_core", &"ice_pick": &"ice_pick", &"resonance_harp": &"resonance_harp",
	&"cryo_rifle": &"cryo_rifle", &"cryo_pylon": &"cryo_pylon",
}


## Linie między kartami drzewka.
class Links:
	extends Control
	var segments: Array = []

	func _draw() -> void:
		for seg: Array in segments:
			draw_line(seg[0], seg[1], seg[2], 4.0, true)


func open() -> void:
	_rebuild()
	open_panel(TREE_SIZE.x + 60, 0)
	_center.call_deferred()


## Pozycja każdej karty: z LAYOUT albo pierwsze wolne pole siatki
## (nowa receptura bez wpisu w LAYOUT nie ląduje poza oknem).
static func slots() -> Dictionary:
	var out := LAYOUT.duplicate()
	var taken := LAYOUT.values()
	var i := 0
	for recipe: Dictionary in Recipes.LIST:
		if out.has(recipe["id"]):
			continue
		while true:
			var at := Vector2(20 + (i % COLUMNS) * STEP.x, 10 + int(i / float(COLUMNS)) * STEP.y)
			i += 1
			if not taken.has(at):
				out[recipe["id"]] = at
				taken.append(at)
				break
	return out


func _rebuild() -> void:
	clear()
	_box.add_child(label("Workbench", 28))
	var at := slots()
	var bottom := 0.0
	for id: StringName in at:
		bottom = maxf(bottom, (at[id] as Vector2).y + NODE_SIZE.y + 6)
	var tree := Control.new()
	tree.custom_minimum_size = Vector2(TREE_SIZE.x, maxf(TREE_SIZE.y, bottom))
	_box.add_child(tree)
	var links := Links.new()
	links.set_anchors_preset(Control.PRESET_FULL_RECT)
	links.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tree.add_child(links)
	for pair: Array in LINKS:
		var a: Vector2 = at[pair[0]] + Vector2(NODE_SIZE.x * 0.5, NODE_SIZE.y)
		var b: Vector2 = at[pair[1]] + Vector2(NODE_SIZE.x * 0.5, 0)
		var done: bool = _state(Recipes.get_recipe(pair[0])) == "owned"
		links.segments.append([a, b, NotebookTheme.ACCENT2 if done else NotebookTheme.SLOT_BORDER])
	for recipe: Dictionary in Recipes.LIST:
		var card := _node(recipe)
		card.position = at[recipe["id"]]
		tree.add_child(card)
	_box.add_child(label(_stock_text(), 15, TREE_SIZE.x - 20, NotebookTheme.MUTED))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_child(button("Close", close))
	_box.add_child(buttons)


## "owned" (ulepszenie już jest), "ready" (stać nas), "missing" (brakuje materiałów).
static func _state(recipe: Dictionary) -> String:
	if recipe.get("upgrade", false) and GameState.has_upgrade(recipe["id"]):
		return "owned"
	return "ready" if Recipes.problem(recipe) == "" else "missing"


func _node(recipe: Dictionary) -> Control:
	var state := _state(recipe)
	var color: Color = {"owned": NotebookTheme.ACCENT2, "ready": NotebookTheme.ACCENT, "missing": NotebookTheme.SLOT_BORDER}[state]
	var card := PanelContainer.new()
	card.size = NODE_SIZE
	card.custom_minimum_size = NODE_SIZE
	var style := NotebookTheme.card(NotebookTheme.SLOT, color, 3, 1.0, 10)
	card.add_theme_stylebox_override("panel", style)
	card.tooltip_text = recipe["desc"] + ("\n" + Recipes.problem(recipe) if state == "missing" else "")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)

	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(62, 62)
	badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color(color, 0.25)
	badge_style.border_color = color
	badge_style.set_border_width_all(2)
	badge_style.set_corner_radius_all(31)
	badge.add_theme_stylebox_override("panel", badge_style)
	var icon := TextureRect.new()
	icon.texture = NotebookTheme.icon(ICONS.get(recipe["id"], &""))
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.add_child(icon)
	row.add_child(badge)

	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 2)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	text.add_child(label(recipe["name"], 18))
	var locked := Recipes.problem(recipe).begins_with("Plan")
	var cost := label(Recipes.problem(recipe) if locked else (Recipes.cost_text(recipe) if state != "owned" else recipe["desc"]), 13, 220,
		NotebookTheme.MUTED if state != "missing" else NotebookTheme.BAD)
	text.add_child(cost)
	var action := Button.new()
	action.text = {"owned": "Owned", "ready": "Craft", "missing": "Missing"}[state]
	action.custom_minimum_size = Vector2(96, 30)
	action.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	action.disabled = state != "ready"
	action.add_theme_font_size_override("font_size", 14)
	if state == "ready":
		var accent := NotebookTheme.card(NotebookTheme.ACCENT, NotebookTheme.ACCENT.darkened(0.3), 2, 1.0, 4)
		accent.shadow_offset = Vector2(0, 2)
		action.add_theme_stylebox_override("normal", accent)
		action.add_theme_color_override("font_color", Color.WHITE)
	elif state == "owned":
		var owned := NotebookTheme.card(NotebookTheme.ACCENT2, NotebookTheme.ACCENT2.darkened(0.3), 2, 1.0, 4)
		owned.shadow_offset = Vector2.ZERO
		action.add_theme_stylebox_override("disabled", owned)
		action.add_theme_color_override("font_disabled_color", Color.WHITE)
	action.pressed.connect(_craft.bind(recipe["id"]))
	text.add_child(action)
	return card


func _craft(id: StringName) -> void:
	if not Recipes.craft(id):
		Sfx.play(&"deny")
		return
	Sfx.play(&"craft")
	crafted.emit(id)
	_rebuild()


static func _stock_text() -> String:
	var parts: Array[String] = []
	for id in [&"crystal", &"sample_glowmoss", &"thorn", &"lumen_dust", &"glow_spores", &"starfall_shard", &"mycelium_fiber", &"toxin_gland", &"bog_iron", &"old_bones", &"bone_meal", &"rice", &"bogmaw_tooth", &"rice_paddy", &"fence_post", &"drone_dock", &"mushroom_log", &"fungicide", &"frost_core", &"thermal_pepper", &"songglass_shard", &"resonance_harp", &"ark_alloy", &"wyrm_core", &"cryo_pylon"]:
		var count := GameState.get_resource(id)
		if count > 0 or id in [&"crystal", &"fence_post"]:
			parts.append("%s %d" % [PlantCatalog.item_name(id), count])
	return "Storage: " + "  ·  ".join(parts)
