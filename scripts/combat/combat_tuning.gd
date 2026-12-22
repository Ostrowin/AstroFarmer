class_name CombatTuning
extends RefCounted
## Warianty walki na arenie testowej (scenes/levels/combat_lab.tscn) i ich liczby do strojenia suwakami.
## Nic z tego nie zmienia zwykłej gry. Zapis: user://combat_lab.json.

const SAVE := "user://combat_lab.json"

## Parametr -> [min, max, krok].
const RANGES := {
	"speed": [5.0, 60.0, 0.5], "time": [0.05, 0.6, 0.01], "cooldown": [0.1, 4.0, 0.05], "charges": [1.0, 4.0, 1.0],
	"invuln": [0.0, 0.6, 0.02], "hover": [0.0, 1.0, 1.0], "carry": [0.0, 1.5, 0.05],
	"height": [1.0, 6.0, 0.1], "air_jumps": [0.0, 3.0, 1.0], "air_height": [0.5, 5.0, 0.1], "fall_gravity": [1.0, 3.0, 0.1],
	"glide_fall": [0.5, 6.0, 0.1], "slam_speed": [10.0, 50.0, 1.0], "slam_damage": [0.0, 60.0, 1.0], "slam_radius": [1.0, 8.0, 0.25],
	"damage": [1.0, 120.0, 1.0], "interval": [0.05, 2.0, 0.01], "range": [2.0, 200.0, 1.0], "pellets": [2.0, 20.0, 1.0],
	"spread": [0.0, 20.0, 0.5], "recoil": [0.0, 12.0, 0.5], "charge": [0.1, 2.0, 0.05], "radius": [0.5, 8.0, 0.25],
	"arc_speed": [8.0, 40.0, 1.0], "chains": [1.0, 8.0, 1.0], "chain_range": [2.0, 12.0, 0.5], "width": [20.0, 180.0, 5.0],
	"lunge": [0.0, 15.0, 0.5], "finisher": [1.0, 4.0, 0.1], "knock": [0.0, 2.0, 0.05],
	"critical": [1.0, 5.0, 0.1], "zoom": [2.0, 12.0, 0.5], "aim_walk": [0.1, 1.0, 0.05],
	"poise": [0.1, 1.0, 0.05], "stun": [0.3, 4.0, 0.1], "bonus": [1.0, 4.0, 0.1], "threshold": [0.05, 0.6, 0.05],
	"heal": [0.0, 50.0, 1.0], "reach": [2.0, 10.0, 0.25], "slow": [0.1, 1.0, 0.05], "slow_time": [0.1, 2.0, 0.05],
	"stacks": [1.0, 10.0, 1.0], "rate": [0.0, 0.3, 0.01], "keep": [1.0, 10.0, 0.5],
	"attackers": [1.0, 6.0, 1.0], "gap": [0.0, 2.0, 0.05], "length": [0.2, 1.5, 0.05],
	"hitstop": [0.0, 0.15, 0.005], "shake": [0.0, 2.0, 0.05], "knockback": [0.0, 2.0, 0.05], "fov": [0.0, 20.0, 1.0],
}

const DASHES := {
	&"roll": {"name": "Roll", "info": "As in the game now", "speed": 17.0, "time": 0.18, "cooldown": 2.0, "charges": 1.0, "invuln": 0.0, "hover": 0.0, "carry": 0.0},
	&"double": {"name": "Double Roll", "info": "Two charges, dodges attacks, keeps height in the air", "speed": 19.0, "time": 0.17, "cooldown": 1.6, "charges": 2.0, "invuln": 0.2, "hover": 1.0, "carry": 0.0},
	&"slide": {"name": "Slide", "info": "Keeps its speed, jump out of it to fly far", "speed": 15.0, "time": 0.22, "cooldown": 1.2, "charges": 1.0, "invuln": 0.12, "hover": 0.0, "carry": 0.7},
	&"blink": {"name": "Spore Blink", "info": "Burst into spores and appear further away", "speed": 48.0, "time": 0.11, "cooldown": 2.2, "charges": 2.0, "invuln": 0.2, "hover": 1.0, "carry": 0.0},
}
const JUMPS := {
	&"single": {"name": "Single", "info": "As in the game now", "height": 1.5, "air_jumps": 0.0, "fall_gravity": 1.0},
	&"double": {"name": "Double Jump", "info": "Second jump in the air", "height": 1.8, "air_jumps": 1.0, "air_height": 1.8, "fall_gravity": 1.5},
	&"glide": {"name": "Double + Glide", "info": "Hold Space to float down", "height": 1.8, "air_jumps": 1.0, "air_height": 1.8, "fall_gravity": 1.5, "glide_fall": 1.8},
	&"slam": {"name": "Double + Slam", "info": "Ctrl in the air: drop and hit around you", "height": 2.0, "air_jumps": 1.0, "air_height": 2.0, "fall_gravity": 1.5,
		"slam_speed": 28.0, "slam_damage": 20.0, "slam_radius": 4.0},
}
const WEAPONS := {
	&"pistol": {"name": "Pistol", "info": "As in the game now", "damage": 10.0, "critical": 2.0, "interval": 0.28, "range": 30.0, "recoil": 0.0, "knock": 0.1},
	&"scatter": {"name": "Seed Scatter", "info": "Handful of hard seeds, strong up close", "damage": 5.0, "critical": 2.0, "pellets": 8.0, "spread": 6.0, "interval": 0.8, "range": 16.0, "recoil": 4.0, "knock": 0.12},
	&"lance": {"name": "Thorn Lance", "info": "Hold to charge, release: pierces everything", "damage": 45.0, "critical": 2.0, "charge": 0.8, "interval": 0.35, "range": 60.0, "recoil": 3.0, "knock": 0.6},
	&"lobber": {"name": "Spore Lobber", "info": "Lobbed pod, bursts in a cloud", "damage": 26.0, "radius": 3.0, "arc_speed": 20.0, "interval": 0.9, "recoil": 1.0, "knock": 0.6},
	&"arc": {"name": "Arc Coupler", "info": "Robot salvage: current jumps between targets", "damage": 6.0, "interval": 0.18, "range": 14.0, "chains": 3.0, "chain_range": 6.0, "recoil": 0.0, "knock": 0.0},
	&"sickle": {"name": "Sickle", "info": "Three cuts, the third is the strongest", "damage": 16.0, "finisher": 2.0, "interval": 0.38, "range": 3.0, "width": 120.0, "lunge": 6.0, "knock": 0.35},
	&"longshot": {"name": "Longshot", "info": "Hold RMB to look through the scope, then shoot. Heads glow and take triple damage", "damage": 40.0, "critical": 3.0, "zoom": 6.0,
		"interval": 1.1, "range": 150.0, "aim_walk": 0.45, "recoil": 2.0, "knock": 0.5},
}
## Zasady walki: każdą można włączyć osobno.
const RULES := {
	&"stagger": {"name": "Stagger", "info": "Enough damage in a row stuns, stunned take more", "poise": 0.5, "stun": 1.4, "bonus": 1.5},
	&"harvest": {"name": "Harvest", "info": "Weak enemy glows: E finishes it and heals you", "threshold": 0.35, "heal": 12.0, "reach": 5.0},
	&"perfect": {"name": "Perfect Dodge", "info": "Dash through an attack: time slows, next hit is stronger", "slow": 0.35, "slow_time": 0.7, "bonus": 2.0},
	&"flow": {"name": "Flow", "info": "Kills return a dash and speed up your fire", "stacks": 5.0, "rate": 0.08, "keep": 4.0},
	&"queue": {"name": "Attack Queue", "info": "Only a few enemies attack at once, the rest circle you", "attackers": 2.0, "gap": 0.4},
	&"tells": {"name": "Clear Tells", "info": "Longer warnings: enemy heats up, the ground shows where it hits", "length": 0.7},
}
const FEEL := {&"feel": {"name": "Feel", "info": "", "hitstop": 0.03, "shake": 0.5, "knockback": 1.0, "fov": 6.0}}
const GROUPS := {"dash": DASHES, "jump": JUMPS, "weapon": WEAPONS, "rule": RULES, "feel": FEEL}

var dash: StringName = &"roll"
var jump: StringName = &"single"
var weapon: StringName = &"pistol"
var rules := {}
## Zmienione suwakiem: "grupa.wariant.parametr" -> wartość.
var changed := {}


func value(group: String, id: StringName, param: String) -> float:
	return float(changed.get(_key(group, id, param), (GROUPS[group][id] as Dictionary).get(param, 0.0)))


func dash_value(param: String) -> float:
	return value("dash", dash, param)


func jump_value(param: String) -> float:
	return value("jump", jump, param)


func weapon_value(param: String) -> float:
	return value("weapon", weapon, param)


func rule_on(id: StringName) -> bool:
	return bool(rules.get(id, false))


func set_value(group: String, id: StringName, param: String, v: float) -> void:
	var limits: Array = RANGES[param]
	v = clampf(v, limits[0], limits[1])
	if is_equal_approx(v, float(GROUPS[group][id][param])):
		changed.erase(_key(group, id, param))
	else:
		changed[_key(group, id, param)] = v


## Parametry wariantu w kolejności z tabeli.
static func params(group: String, id: StringName) -> PackedStringArray:
	var out := PackedStringArray()
	for key: String in GROUPS[group][id]:
		if key != "name" and key != "info":
			out.append(key)
	return out


static func title(group: String, id: StringName) -> String:
	return GROUPS[group][id]["name"]


func cycle(group: String, step := 1) -> StringName:
	var ids: Array = GROUPS[group].keys()
	var next: StringName = ids[posmod(ids.find(get(group)) + step, ids.size())]
	set(group, next)
	return next


func reset_values() -> void:
	changed.clear()


func to_dict() -> Dictionary:
	var on := []
	for id in rules:
		if rules[id]:
			on.append(String(id))
	return {"dash": String(dash), "jump": String(jump), "weapon": String(weapon), "rules": on, "changed": changed}


func from_dict(data: Dictionary) -> void:
	for group: String in ["dash", "jump", "weapon"]:
		var id := StringName(str(data.get(group, "")))
		if GROUPS[group].has(id):
			set(group, id)
	rules.clear()
	for id in data.get("rules", []):
		if RULES.has(StringName(str(id))):
			rules[StringName(str(id))] = true
	changed.clear()
	var values: Dictionary = data.get("changed", {})
	for key: String in values:
		var part := key.split(".")
		if part.size() == 3 and GROUPS.has(part[0]) and GROUPS[part[0]].has(StringName(part[1])) and GROUPS[part[0]][StringName(part[1])].has(part[2]):
			set_value(part[0], StringName(part[1]), part[2], float(values[key]))


func save(path := SAVE) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(to_dict(), "  "))


func load_saved(path := SAVE) -> void:
	if FileAccess.file_exists(path):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary:
			from_dict(data)


static func _key(group: String, id: StringName, param: String) -> String:
	return "%s.%s.%s" % [group, id, param]
