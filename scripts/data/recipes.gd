class_name Recipes
extends RefCounted
## Receptury warsztatu. "upgrade" = trwałe ulepszenie (raz), "item" = przedmiot do magazynu.

const LIST := [
	{
		"id": &"fence", "name": "Fence Posts ×4",
		"desc": "Each post stops 1 pest",
		"cost": {&"crystal": 2}, "gives": {&"fence_post": 4},
	},
	{
		"id": &"drone", "name": "Watering Drone",
		"desc": "Waters thirsty plants near its dock",
		"cost": {&"crystal": 3}, "gives": {&"drone_dock": 1},
	},
	{
		"id": &"can_mk2", "name": "Big Watering Can",
		"desc": "8 water instead of 5",
		"cost": {&"crystal": 3}, "upgrade": true,
	},
	{
		"id": &"backpack_mk2", "name": "Bigger Backpack",
		"desc": "+3 backpack slots",
		"cost": {&"crystal": 4, &"sample_glowmoss": 1}, "upgrade": true,
	},
	{
		"id": &"pistol_mk2", "name": "Pistol Mk2",
		"desc": "More damage, faster shots",
		"cost": {&"crystal": 3, &"thorn": 2}, "upgrade": true,
	},
	{
		"id": &"lamp_mk2", "name": "Bright Lamp",
		"desc": "Helmet light reaches further",
		"cost": {&"lumen_dust": 2, &"glow_spores": 2, &"starfall_shard": 1}, "upgrade": true,
	},
	{
		"id": &"spore_mask", "name": "Spore Mask",
		"desc": "No hallucinations from spores",
		"cost": {&"mycelium_fiber": 3, &"glow_spores": 2}, "upgrade": true, "requires": &"plan_spore_mask",
	},
	{
		"id": &"fungicide", "name": "Fungicide ×2",
		"desc": "Protects crops from fungus",
		"cost": {&"mycelium_fiber": 2, &"crystal": 1}, "gives": {&"fungicide": 2}, "requires": &"plan_fungicide",
	},
	{
		"id": &"waders", "name": "Waders",
		"desc": "No slowdown in shallows, leeches can't bite",
		"cost": {&"toxin_gland": 2, &"bog_iron": 3}, "upgrade": true, "requires": &"plan_waders",
		"plan_hint": "Plan: in a Mire Titan's hollow",
	},
	{
		"id": &"bone_meal", "name": "Bone Meal ×2",
		"desc": "A crop grows twice as fast",
		"cost": {&"old_bones": 2}, "gives": {&"bone_meal": 2}, "requires": &"plan_bone_meal",
		"plan_hint": "Plan: from the Bonepicker",
	},
	{
		"id": &"rice_paddy", "name": "Rice Paddy",
		"desc": "Base: grows rice, no water needed",
		"cost": {&"bog_iron": 2, &"crystal": 2}, "gives": {&"rice_paddy": 1}, "requires": &"plan_rice_paddy",
		"plan_hint": "Plan: from the Bogmaw Elder",
	},
	{
		"id": &"insulated_suit", "name": "Insulated Suit",
		"desc": "Chill 40% slower in the Frost Peaks",
		"cost": {&"frost_core": 3, &"mycelium_fiber": 2}, "upgrade": true, "requires": &"plan_insulated_suit",
		"plan_hint": "Plan: on the frozen robot's palm",
	},
	{
		"id": &"ice_pick", "name": "Ice Pick",
		"desc": "Climb ice walls (Frost Peaks II)",
		"cost": {&"frost_core": 4, &"bog_iron": 2}, "upgrade": true, "requires": &"plan_ice_pick",
		"plan_hint": "Plan: from Hoarfrost",
	},
	{
		"id": &"resonance_harp", "name": "Resonance Harp",
		"desc": "Base: lulls raiding pests (8 m)",
		"cost": {&"songglass_shard": 3, &"frost_core": 2}, "gives": {&"resonance_harp": 1}, "requires": &"plan_resonance_harp",
		"plan_hint": "Plan: from the Prism Warden",
	},
	{
		"id": &"cryo_rifle", "name": "Cryo Rifle",
		"desc": "Own hotbar slot: 3 hits freeze",
		"cost": {&"frost_core": 4, &"ark_alloy": 3}, "upgrade": true, "requires": &"plan_cryo_rifle",
		"plan_hint": "Plan: from the Mimic Crew",
	},
	{
		"id": &"cryo_pylon", "name": "Cryo Pylon",
		"desc": "Base: freezes raiding pests (7 m)",
		"cost": {&"wyrm_core": 1, &"ark_alloy": 3, &"frost_core": 2}, "gives": {&"cryo_pylon": 1}, "requires": &"plan_cryo_pylon",
		"plan_hint": "Plan: from Hjaltar",
	},
]


static func get_recipe(id: StringName) -> Dictionary:
	for recipe: Dictionary in LIST:
		if recipe["id"] == id:
			return recipe
	return {}


## "" jeśli można zrobić, inaczej powód.
static func problem(recipe: Dictionary) -> String:
	if recipe.get("upgrade", false) and GameState.has_upgrade(recipe["id"]):
		return "Owned"
	if recipe.has("requires") and not GameState.has_upgrade(recipe["requires"]):
		return String(recipe.get("plan_hint", "Plan: trade with Sporekin"))
	var missing: Array[String] = []
	var cost: Dictionary = recipe["cost"]
	for id in cost:
		var lack := int(cost[id]) - GameState.get_resource(id)
		if lack > 0:
			missing.append("%d× %s" % [lack, PlantCatalog.item_name(id)])
	if not missing.is_empty():
		return "Missing: " + ", ".join(missing)
	return ""


## Zużywa koszt i daje efekt. Zwraca true przy sukcesie.
static func craft(id: StringName) -> bool:
	var recipe := get_recipe(id)
	if recipe.is_empty() or problem(recipe) != "":
		return false
	var cost: Dictionary = recipe["cost"]
	for item in cost:
		GameState.spend_resource(item, int(cost[item]))
		if Codex.CRAFT_SOURCES.has(item):
			GameState.learn(Codex.CRAFT_SOURCES[item], "craft")
	if recipe.get("upgrade", false):
		GameState.add_upgrade(id)
	if Codex.has_entry(id):
		GameState.learn(id, "craft")
	var gives: Dictionary = recipe.get("gives", {})
	for item in gives:
		GameState.add_resource(item, int(gives[item]))
	return true


static func cost_text(recipe: Dictionary) -> String:
	var parts: Array[String] = []
	var cost: Dictionary = recipe["cost"]
	for id in cost:
		parts.append("%d× %s" % [cost[id], PlantCatalog.item_name(id)])
	return ", ".join(parts)
