class_name PlantCatalog
extends RefCounted
## Spis wszystkich gatunków i nazw przedmiotów.
## preload zamiast skanowania folderu, żeby działało też w eksporcie.

const PLANTS := {
	&"voidberry": preload("res://data/plants/voidberry.tres"),
	&"crystal_bloom": preload("res://data/plants/crystal_bloom.tres"),
	&"snapper": preload("res://data/plants/snapper.tres"),
	&"boomshroom": preload("res://data/plants/boomshroom.tres"),
	&"mistbloom": preload("res://data/plants/mistbloom.tres"),
	&"moonpetal": preload("res://data/plants/moonpetal.tres"),
	&"glade_bloom": preload("res://data/plants/glade_bloom.tres"),
	&"cluster_shroom": preload("res://data/plants/cluster_shroom.tres"),
	&"honeybell": preload("res://data/plants/honeybell.tres"),
	&"heater_bloom": preload("res://data/plants/heater_bloom.tres"),
	&"thermal_pepper": preload("res://data/plants/thermal_pepper.tres"),
	&"snowglass_lily": preload("res://data/plants/snowglass_lily.tres"),
}


static func get_plant(id: StringName) -> PlantData:
	return PLANTS.get(id)


static func all_ids() -> Array:
	return PLANTS.keys()


## Przedmioty, które nie pochodzą z roślin (próbki, minerały z wypraw).
const OTHER_ITEMS := {
	&"sample_glowmoss": "Glowmoss",
	&"fertilizer": "Fertilizer",
	&"fence_post": "Fence Post",
	&"drone_dock": "Watering Drone",
	&"pollen": "Pollen",
	&"water_misty": "Misty Water",
	&"thorn": "Thornback Spike",
	&"glow_spores": "Glow Spores",
	&"starfall_shard": "Starfall Shard",
	&"lumen_dust": "Lumen Dust",
	&"mycelium_fiber": "Mycelium Fiber",
	&"mushroom_log": "Mushroom Log",
	&"mushroom": "Mushroom",
	&"fungicide": "Fungicide",
	&"spore_pod": "Spore Pod",
	&"toxin_gland": "Toxin Gland",
	&"bog_iron": "Bog Iron",
	&"old_bones": "Old Bones",
	&"bone_meal": "Bone Meal",
	&"rice": "Rice",
	&"rice_paddy": "Rice Paddy",
	&"bogmaw_tooth": "Bogmaw Tooth",
	&"thermal_pepper": "Thermal Pepper",
	&"frost_core": "Frost Core",
	&"warm_bulb": "Warm Bulb",
	&"rimecat_pelt": "Rimecat Pelt",
	&"songglass_shard": "Songglass Shard",
	&"snowglass_petal": "Snowglass Petal",
	&"matron_crest": "Matron Crest",
	&"resonance_harp": "Resonance Harp",
	&"ark_alloy": "Ark Alloy",
	&"ark_log": "Ark Log",
	&"wyrm_core": "Wyrm Core",
	&"cryo_pylon": "Cryo Pylon",
	&"hjaltar_tusk": "Hjaltar's Tusk",
}


## Czytelna nazwa przedmiotu z magazynu.
static func item_name(item_id: StringName) -> String:
	if OTHER_ITEMS.has(item_id):
		return OTHER_ITEMS[item_id]
	var text := String(item_id)
	if text.begins_with("seed_"):
		var plant := get_plant(StringName(text.trim_prefix("seed_")))
		if plant:
			return "%s Seeds" % plant.display_name
	for plant: PlantData in PLANTS.values():
		if plant.harvest_item == item_id:
			return plant.harvest_item_name
	return text
