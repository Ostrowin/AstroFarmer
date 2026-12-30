extends Node
## Dane gry i powiązania między nimi (bez świata): katalog roślin, nazwy i ikony przedmiotów,
## receptury warsztatu, kuchnia, handel ze Sporekinami, baza danych (czy każdy fakt da się
## odkryć w kodzie gry), pełny zapis i wczytanie stanu gry, zgodność ze starymi zapisami.
## Łapie literówki w id, które w grze nie dają błędu, tylko po cichu nie działają: fakt, którego
## nie da się odkryć (baza danych nigdy nie dojdzie do 100%), przedmiot z surowym id zamiast nazwy,
## projekt, którego nie ma skąd wziąć, pole stanu, które nie trafia do zapisu.
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_data.tscn

const TEST_SAVE := "user://test_data_save.json"

## Zasoby, które nie są przedmiotami w magazynie (konewka liczy porcje wody).
const NOT_ITEMS := [&"water"]
## Przedmioty bez ikony w art/ui/icons (w plecaku i magazynie pusty kwadrat). Do dorobienia;
## każdy NOWY przedmiot bez ikony to błąd testu.
const KNOWN_NO_ICON := [&"rice_paddy"]

var _failures := 0
## Cały kod gry (scripts/), do szukania odwołań do id.
var _code := ""
## Kod rozgrywki: bez definicji danych i okien (tu szukamy, skąd gracz dostaje projekt).
var _gameplay := ""
## Kod bez jednego pliku (żeby id z definicji nie liczyło się jako użycie).
var _files := {}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_path = TEST_SAVE
	_read_code("res://scripts")
	_check(_files.size() > 50, "wczytano kod gry (%d plików)" % _files.size())

	_test_plants()
	_test_items()
	_test_recipes()
	_test_meals()
	_test_trades()
	_test_codex()
	_test_save()

	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	GameState.save_path = GameState.SAVE_PATH
	if _failures == 0:
		print("TESTY OK")
	else:
		printerr("TESTY: %d błędów" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


# --- Rośliny -----------------------------------------------------------------

func _test_plants() -> void:
	var bad: Array[String] = []
	for id: StringName in PlantCatalog.all_ids():
		var data := PlantCatalog.get_plant(id)
		if data == null or data.id != id:
			bad.append("%s: id w pliku .tres" % id)
			continue
		if data.display_name.is_empty() or data.stages < 1:
			bad.append("%s: nazwa albo etapy" % id)
		if data.harvest_item != &"" and PlantCatalog.item_name(data.harvest_item) == String(data.harvest_item):
			bad.append("%s: plon %s bez nazwy" % [id, data.harvest_item])
		if not PlantCatalog.item_name(StringName("seed_%s" % id)).ends_with("Seeds"):
			bad.append("%s: nasiona bez nazwy" % id)
		if not Codex.has_entry(id):
			bad.append("%s: brak wpisu w bazie danych" % id)
	_check(bad.is_empty(), "rośliny: %d gatunków z nazwą, plonem, nasionami i wpisem w bazie danych %s" % [PlantCatalog.all_ids().size(), bad])


# --- Przedmioty: nazwy i ikony -----------------------------------------------

func _test_items() -> void:
	var items := _all_items()
	var unnamed: Array = []
	var no_icon: Array = []
	for id: StringName in items:
		if PlantCatalog.item_name(id) == String(id):
			unnamed.append(id)
		if NotebookTheme.icon(id) == null and not KNOWN_NO_ICON.has(id):
			no_icon.append(id)
	_check(unnamed.is_empty(), "każdy przedmiot ma nazwę zamiast id (%d przedmiotów) %s" % [items.size(), unnamed])
	_check(no_icon.is_empty(), "każdy przedmiot ma ikonę w art/ui/icons %s" % [no_icon])
	var stale := KNOWN_NO_ICON.filter(func(id: StringName) -> bool: return NotebookTheme.icon(id) != null)
	_check(stale.is_empty(), "lista przedmiotów bez ikony jest aktualna (już mają: %s)" % [stale])


## Wszystkie id przedmiotów, które gra może dać graczowi.
func _all_items() -> Array:
	var found := {}
	for id: StringName in PlantCatalog.all_ids():
		var data := PlantCatalog.get_plant(id)
		found[StringName("seed_%s" % id)] = true
		if data.harvest_item != &"":
			found[data.harvest_item] = true
	for id in PlantCatalog.OTHER_ITEMS:
		found[id] = true
	for list: Array in [Recipes.LIST, Meals.LIST, Trades.LIST]:
		for entry: Dictionary in list:
			for id in entry.get("cost", {}):
				found[id] = true
			for id in entry.get("gives", {}):
				found[id] = true
	for id in GameState.STARTING_RESOURCES:
		found[id] = true
	for m in _matches("(?:add_resource|add_item)\\(&\"([a-z0-9_]+)\"", _code):
		found[StringName(m[1])] = true
	for id in NOT_ITEMS:
		found.erase(id)
	return found.keys()


# --- Warsztat ----------------------------------------------------------------

func _test_recipes() -> void:
	var ids := {}
	var bad: Array[String] = []
	for recipe: Dictionary in Recipes.LIST:
		var id: StringName = recipe["id"]
		if ids.has(id):
			bad.append("%s: powtórzone id" % id)
		ids[id] = true
		if String(recipe.get("name", "")).is_empty() or String(recipe.get("desc", "")).is_empty():
			bad.append("%s: nazwa albo opis" % id)
		if (recipe["cost"] as Dictionary).is_empty():
			bad.append("%s: bez kosztu" % id)
		if not recipe.get("upgrade", false) and (recipe.get("gives", {}) as Dictionary).is_empty():
			bad.append("%s: nic nie daje" % id)
		if recipe.has("requires") and not _obtainable_plan(recipe["requires"]):
			bad.append("%s: projektu %s nie da się zdobyć" % [id, recipe["requires"]])
	_check(bad.is_empty(), "warsztat: %d receptur, każda coś daje, projekty da się zdobyć %s" % [Recipes.LIST.size(), bad])
	# Ulepszenia z warsztatu są gdzieś sprawdzane w grze (inaczej craft nic nie zmienia).
	var unused: Array = []
	for recipe: Dictionary in Recipes.LIST:
		if recipe.get("upgrade", false) and not _used_outside(recipe["id"], ["res://scripts/data/recipes.gd", "res://scripts/ui/workbench_panel.gd"]):
			unused.append(recipe["id"])
	_check(unused.is_empty(), "każde ulepszenie z warsztatu działa gdzieś w grze %s" % [unused])
	for key in Codex.CRAFT_SOURCES:
		_check(Codex.has_entry(Codex.CRAFT_SOURCES[key]), "materiał %s odkrywa istniejący wpis %s" % [key, Codex.CRAFT_SOURCES[key]])


## Projekt (upgrade "plan_*" albo inny warunek) da się zdobyć: handel albo nagroda w kodzie rozgrywki.
func _obtainable_plan(id: StringName) -> bool:
	var offer := Trades.get_offer(id)
	if not offer.is_empty() and offer.get("plan", false):
		return true
	return _gameplay.contains("&\"%s\"" % id)


# --- Kuchnia -----------------------------------------------------------------

func _test_meals() -> void:
	var ids := {}
	var bad: Array[String] = []
	for meal: Dictionary in Meals.LIST:
		var id: StringName = meal["id"]
		if ids.has(id):
			bad.append("%s: powtórzone id" % id)
		ids[id] = true
		if (meal["cost"] as Dictionary).is_empty() or String(meal.get("desc", "")).is_empty():
			bad.append("%s: koszt albo opis" % id)
		# Efekt działa przez nazwę efektu ("calm") albo przez id dania (&"stew" w lesie).
		var effect := String(meal.get("effect", ""))
		var handled := _used_outside(effect, ["res://scripts/data/meals.gd"], "\"%s\"") or _used_outside(id, ["res://scripts/data/meals.gd", "res://scripts/autoload/game_state.gd"])
		if effect.is_empty() or not handled:
			bad.append("%s: efekt '%s' nigdzie nie działa" % [id, effect])
		if float(meal.get("danger_rate", 1.0)) <= 0.0 or float(meal.get("danger_rate", 1.0)) > 1.0:
			bad.append("%s: tempo Danger" % id)
	_check(bad.is_empty(), "kuchnia: %d dań, każde z działającym efektem %s" % [Meals.LIST.size(), bad])
	_check(Meals.can_cook(Meals.get_meal(&"salad"), {&"voidberry": 3}) and not Meals.can_cook(Meals.get_meal(&"salad"), {&"voidberry": 2}), "kuchnia: składniki liczone dokładnie")
	_check(not Meals.can_cook({}, {&"voidberry": 99}), "kuchnia: nieznane danie się nie gotuje")


# --- Handel ------------------------------------------------------------------

func _test_trades() -> void:
	var ids := {}
	var bad: Array[String] = []
	for offer: Dictionary in Trades.LIST:
		var id: StringName = offer["id"]
		if ids.has(id):
			bad.append("%s: powtórzone id" % id)
		ids[id] = true
		if offer.get("plan", false):
			if not _used_outside(id, ["res://scripts/data/trades.gd", "res://scripts/ui/trade_panel.gd"]):
				bad.append("%s: projekt do niczego" % id)
		elif (offer.get("gives", {}) as Dictionary).is_empty():
			bad.append("%s: nic nie daje" % id)
		if offer.has("requires") and not _gameplay.contains("&\"%s\"" % offer["requires"]):
			bad.append("%s: warunku %s nie da się spełnić" % [id, offer["requires"]])
	_check(bad.is_empty(), "handel: %d ofert, plany do czegoś służą, warunki do spełnienia %s" % [Trades.LIST.size(), bad])


# --- Baza danych -------------------------------------------------------------

func _test_codex() -> void:
	var bad: Array[String] = []
	for id: StringName in Codex.ENTRIES:
		var entry: Dictionary = Codex.ENTRIES[id]
		if not Codex.CATEGORIES.has(entry.get("category", "")):
			bad.append("%s: kategoria" % id)
		if not [1, 2].has(int(entry.get("level", 0))) or String(entry.get("name", "")).is_empty():
			bad.append("%s: poziom albo nazwa" % id)
		var hows := {}
		for fact: Dictionary in entry["facts"]:
			if String(fact.get("text", "")).is_empty() or String(fact.get("hint", "")).is_empty():
				bad.append("%s/%s: tekst albo podpowiedź" % [id, fact.get("how", "?")])
			if hows.has(fact["how"]):
				bad.append("%s/%s: powtórzona akcja" % [id, fact["how"]])
			hows[fact["how"]] = true
	_check(bad.is_empty(), "baza danych: %d wpisów z kategorią, poziomem i faktami %s" % [Codex.ENTRIES.size(), bad])

	# Każde learn(&"wpis", "akcja") w kodzie trafia w istniejący fakt (literówka = fakt nigdy się nie odkryje).
	var literal := {}
	var wrong: Array[String] = []
	for m in _matches("learn\\(&\"([a-z0-9_]+)\",\\s*\"([a-z_]+)\"\\)", _code):
		literal["%s/%s" % [m[1], m[2]]] = true
		if Codex.fact(StringName(m[1]), m[2]).is_empty():
			wrong.append("%s/%s" % [m[1], m[2]])
	_check(literal.size() > 20, "znaleziono wywołania learn w kodzie (%d)" % literal.size())
	_check(wrong.is_empty(), "każde learn(&\"wpis\", \"akcja\") w kodzie ma fakt w bazie danych %s" % [wrong])

	# Każdy fakt da się odkryć: jest dla niego wywołanie w kodzie (dosłowne albo ogólne dla tej akcji).
	var generic := {}
	for m in _matches("learn\\(([^&\"][^,\\n]*),\\s*\"([a-z_]+)\"\\)", _code):
		generic[m[2]] = true
	var unreachable: Array[String] = []
	for id: StringName in Codex.ENTRIES:
		for fact: Dictionary in Codex.ENTRIES[id]["facts"]:
			var how: String = fact["how"]
			if literal.has("%s/%s" % [id, how]) or generic.has(how):
				continue
			if how == "craft" and (not Recipes.get_recipe(id).is_empty() or Codex.CRAFT_SOURCES.values().has(id)):
				continue
			unreachable.append("%s/%s" % [id, how])
	_check(unreachable.is_empty(), "każdy fakt w bazie danych da się odkryć w grze %s" % [unreachable])

	# Kompletność: 0% na starcie, 100% przy wszystkich faktach (też las i bagno).
	var all := {}
	for id: StringName in Codex.ENTRIES:
		all[id] = (Codex.ENTRIES[id]["facts"] as Array).map(func(f: Dictionary) -> String: return f["how"])
	_check(Codex.completion({}, 2, true, true) == 0 and Codex.completion(all, 2, true, true) == 100, "kompletność bazy danych 0% -> 100%")
	_check(Codex.is_hidden({}, &"weepstalker") and not Codex.is_hidden({&"weepstalker": ["scan"]}, &"weepstalker"), "Weepstalker pojawia się w bazie danych dopiero po odkryciu")
	_check(Codex.entry_count(1) >= Codex.LEVEL2_REQUIRED, "poziom 2 łąki da się odblokować (%d wpisów poziomu 1, potrzeba %d)" % [Codex.entry_count(1), Codex.LEVEL2_REQUIRED])


# --- Zapis -------------------------------------------------------------------

func _test_save() -> void:
	GameState.new_game(424242)
	GameState.cycle = 7
	GameState.runs_started = 5
	GameState.add_resource(&"crystal", 9)
	GameState.add_resource(&"bog_iron", 2)
	GameState.learn(&"voidberry", "scan")
	GameState.learn(&"voidberry", "eat")
	GameState.learn(&"leech", "attach")
	GameState.learn(&"thornback", "scan")
	GameState.change_balance(GameState.START_BIOME, -35)
	GameState.unlock_biome_level(GameState.START_BIOME, 2)
	GameState.farm = [{"id": "voidberry", "x": 1.5, "y": 0.0, "z": -2.5, "stage": 1, "progress": 1, "watered": true, "mutation": "golden", "bone_fed": true}]
	GameState.structures = [{"id": "drone_dock", "x": 3.5, "z": 0.5}, {"id": "mushroom_log", "x": -2.5, "z": 4.5, "mushrooms": 2}]
	GameState.machines = {"drone": {"x": 2.0, "z": 2.0}}
	GameState.add_upgrade(&"can_mk2")
	GameState.add_upgrade(&"plan_waders")
	GameState.raid_pressure = 63
	GameState.pending_cycles = 2
	GameState.time_of_day = 0.61
	GameState.flashlight_on = false
	_check(GameState.save_game() == OK, "zapis: plik zapisany")
	var before: Variant = JSON.parse_string(FileAccess.get_file_as_string(TEST_SAVE))

	GameState.reset()
	_check(GameState.load_game() and GameState.world_seed == 424242, "zapis: wczytany świat (ziarno)")
	_check(GameState.cycle == 7 and GameState.runs_started == 5 and GameState.pending_cycles == 2, "zapis: cykle i wyprawy")
	_check(GameState.get_resource(&"crystal") == 9 + int(GameState.STARTING_RESOURCES.get(&"crystal", 0)) and GameState.get_resource(&"bog_iron") == 2, "zapis: magazyn")
	_check(GameState.knows(&"voidberry", "eat") and GameState.knows(&"leech", "attach") and GameState.has_discovery(&"thornback"), "zapis: baza danych i odkrycia")
	_check(GameState.get_balance(GameState.START_BIOME) == -35 and GameState.max_level() == 2, "zapis: Równowaga i poziom łąki")
	_check(GameState.raid_pressure == 63, "zapis: Niepokój fauny")
	_check(GameState.farm.size() == 1 and GameState.farm[0]["mutation"] == "golden" and GameState.farm[0]["bone_fed"], "zapis: uprawy z mutacją i Bone Meal")
	_check(GameState.structures.size() == 2 and int(GameState.structures[1]["mushrooms"]) == 2 and GameState.machines.has("drone"), "zapis: budowle i maszyny")
	_check(GameState.has_upgrade(&"can_mk2") and GameState.has_upgrade(&"plan_waders"), "zapis: ulepszenia i projekty")
	_check(is_equal_approx(GameState.time_of_day, 0.61) and not GameState.flashlight_on, "zapis: pora doby i latarka")
	GameState.save_game()
	var after: Variant = JSON.parse_string(FileAccess.get_file_as_string(TEST_SAVE))
	_check(typeof(before) == TYPE_DICTIONARY and before == after, "zapis -> wczytanie -> zapis daje ten sam plik (żadne pole nie ginie)")

	# Uszkodzony plik nie psuje stanu.
	var file := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	file.store_string("{ to nie jest json")
	file.close()
	_check(not GameState.load_game() and GameState.cycle == 7, "uszkodzony zapis: nie wczytuje i nie czyści stanu")

	# Stare zapisy: Ogłuszacz Mk2 to Pistolet Mk2, akcja "stun" to "hit", skan bez wpisu w bazie danych.
	GameState.from_dict({"cycle": 3, "upgrades": ["stunner_mk2"], "research": {"thornback": ["scan", "stun"]}, "discoveries": ["chrupik"]})
	_check(GameState.has_upgrade(&"pistol_mk2"), "stary zapis: Stunner Mk2 -> Pistol Mk2")
	_check(GameState.knows(&"thornback", "hit") and not GameState.knows(&"thornback", "stun"), "stary zapis: stun -> hit")
	_check(GameState.knows(&"chrupik", "scan"), "stary zapis: odkrycie ze skanera trafia do bazy danych")
	# Bogmaw Elder nie ma faktu ze skanu: zeskanowany (samo odkrycie) nie dostaje fałszywego faktu po wczytaniu.
	_check(Codex.fact(&"bogmaw_elder", "scan").is_empty(), "Bogmaw Elder bez faktu ze skanu (warunek sprawdzenia)")
	GameState.reset()
	GameState.add_discovery(&"bogmaw_elder")
	GameState.save_game()
	GameState.load_game()
	_check(GameState.has_discovery(&"bogmaw_elder") and Codex.known_count(GameState.research, &"bogmaw_elder") == 0, "zeskanowany Bogmaw po wczytaniu: 0 faktów, nie fałszywy 'scan'")
	_check(GameState.world_seed != 0, "stary zapis bez ziarna świata dostaje nowe")


# --- Pomocnicze --------------------------------------------------------------

func _read_code(dir: String) -> void:
	for sub in DirAccess.get_directories_at(dir):
		_read_code(dir + "/" + sub)
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			var path := dir + "/" + f
			var text := FileAccess.get_file_as_string(path)
			_files[path] = text
			_code += text + "\n"
			if not path.begins_with("res://scripts/data/") and not path.begins_with("res://scripts/ui/"):
				_gameplay += text + "\n"


## Czy `id` (jako &"id" albo według wzoru) pojawia się w kodzie poza podanymi plikami.
func _used_outside(id: String, skip: Array, pattern := "&\"%s\"") -> bool:
	var needle := pattern % id
	for path: String in _files:
		if not skip.has(path) and (_files[path] as String).contains(needle):
			return true
	return false


func _matches(pattern: String, text: String) -> Array:
	var re := RegEx.new()
	re.compile(pattern)
	var out := []
	for m in re.search_all(text):
		var groups := []
		for i in m.get_group_count() + 1:
			groups.append(m.get_string(i))
		out.append(groups)
	return out


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		printerr("  FAIL ", label)
