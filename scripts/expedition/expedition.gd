extends Node3D
## Wyprawa na Dziką łąkę.
## Losowe znajdźki, dzikie krzewy, ulepszenie i drapieżnik w legowisku.
## Danger rośnie tylko z czasem: co 5 minut +1 poziom i +15% obrażeń od wrogów (stałe w RunState).
## Pogoda się od niego nie zmienia, a wyprawa nie ma limitu czasu.
## Ewakuacja: E przy lądowisku i 5 s na nim. Porażka: Kondycja 0.

signal finished(report: Dictionary)

## Walka z bossem kończy się, gdy gracz jest dalej niż tyle metrów przez tyle sekund. Przy powrocie
## boss dostaje bieżący poziom Danger.
const FIGHT_LEAVE_DISTANCE := 60.0
const FIGHT_LEAVE_SECONDS := 10.0
const EVAC_SECONDS := 5.0
const EVAC_RADIUS := 4.5
const PICKUP_COUNT := 60
## Poziom 2: więcej znajdziek, Mgliste źródło i Mgielnik.
const LEVEL2_EXTRA_PICKUPS := 8
const SPRING_POSITION := Vector3(-54, 0, 0)
const MISTBLOOM_POSITION := Vector3(-48, 0, -14)
## Spore Pod (wejście do Grzybowego Lasu): na Meadow II przy Mglistym źródle.
const SPORE_POD_POSITION := Vector3(-60, 0, 7)
## Stadka małych stworzeń blisko lądowiska: [rodzaj, środek, liczba].
const CRITTERS := [
	[Critter.Kind.POLLENBUG, Vector3(-18, 0, 32), 1],
	[Critter.Kind.POLLENBUG, Vector3(-36, 0, -24), 1],
	[Critter.Kind.POLLENBUG, Vector3(40, 0, -8), 1],
	[Critter.Kind.CHRUPIK, Vector3(28, 0, 12), 3],  # tuż przy krzewie B2 (24, 8): objadają go od poziomu Danger 1
	# Nocne: widoczne tylko po zmroku.
	[Critter.Kind.LUMIMOTH, Vector3(-20, 0, 24), 2],
	[Critter.Kind.LUMIMOTH, Vector3(28, 0, -20), 2],
	[Critter.Kind.LUMIMOTH, Vector3(-40, 0, -28), 1],
	[Critter.Kind.DRIFTER, Vector3(40, 0, -44), 1],
]
## Dalsze stadka rozsiane po całej łące (stały układ): [rodzaj, ile stadek, sztuk w stadku].
const WILD_HERDS := [
	[Critter.Kind.POLLENBUG, 6, 2],
	[Critter.Kind.CHRUPIK, 3, 3],
	[Critter.Kind.LUMIMOTH, 4, 2],
	[Critter.Kind.DRIFTER, 4, 1],
]
## Połowa boku obszaru, po którym rozsiewamy stadka (ściany łąki stoją na ±190 m, w rogach wcześniej zaczynają się wzgórza).
const HERD_HALF := 150.0

## Nocne znajdźki: leżą na łące cały czas, ale widać je i można je podnieść tylko nocą.
const NIGHT_PICKUP_COUNT := 28
const NIGHT_LOOT := [
	{"item": &"seed_moonpetal", "weight": 2.0},
	{"item": &"glow_spores", "weight": 3.0},
	{"item": &"starfall_shard", "weight": 1.0},
]

const LOOT := [
	{"item": &"seed_voidberry", "min": 1, "max": 2, "kind": "seed", "plant": &"voidberry", "weight": 3.0},
	{"item": &"seed_snapper", "min": 1, "max": 2, "kind": "seed", "plant": &"snapper", "weight": 2.0},
	{"item": &"seed_crystal_bloom", "min": 1, "max": 1, "kind": "seed", "plant": &"crystal_bloom", "weight": 1.5},
	{"item": &"seed_boomshroom", "min": 1, "max": 2, "kind": "seed", "plant": &"boomshroom", "weight": 1.5},
	{"item": &"crystal", "min": 1, "max": 2, "kind": "crystal", "weight": 3.0, "scan": &"crystal_vein", "scan_name": "Crystal Vein", "color": Color(0.45, 0.95, 1.0)},
	{"item": &"sample_glowmoss", "min": 1, "max": 1, "kind": "sample", "rare": true, "weight": 1.2, "scan": &"glowmoss", "scan_name": "Glowmoss", "color": Color(0.85, 1.0, 0.4)},
]

const BUFFS := [
	{"id": "speed", "name": "Turbo Boots", "desc": "+25% speed"},
	{"id": "vitality", "name": "Vitality Module", "desc": "+25 max health"},
]

## Scena po zakończeniu. Puste = zostań (testy nasłuchują sygnału `finished`).
@export_file("*.tscn") var return_scene := "res://scenes/main.tscn"

var run: RunState

var _ending := false
var _evac_time := -1.0

@onready var _player: Player = $Player
@onready var _hud: ExpeditionHud = $HUD
@onready var _level: Node3D = $Level
@onready var _beacon: Node3D = $Level/EvacBeacon
@onready var _sun: DirectionalLight3D = $Sun

var _environment: Environment
var day_night: DayNight
## Tylko łąka: nowy wygląd i jej drapieżnik (Weepstalker w nowym wyglądzie, Thornback w starym).
var _meadow_look: MeadowLook
var _predator: Creature
## Mnożnik tempa Danger (danie z kuchni).
var _danger_rate := 1.0
## Trwająca walka z bossem (klucz z _track_fights) i jak długo gracz jest od niej daleko.
var _fight := &""
var _fight_away := 0.0
var _inventory: InventoryPanel
var _interaction: ExpeditionInteraction


func _ready() -> void:
	# Kopia środowiska: pora doby zmienia je w trakcie wyprawy, a zasób sceny jest
	# współdzielony i następna wyprawa zaczynałaby się o złej porze.
	var world_env := $WorldEnvironment as WorldEnvironment
	_environment = world_env.environment.duplicate(true)
	world_env.environment = _environment
	day_night = DayNight.new()
	day_night.name = "DayNight"
	add_child(day_night)
	day_night.setup(_environment, _sun)
	Sfx.set_ambience(&"meadow")
	Sfx.play_music("")  # muzyka bazy zostaje w bazie
	# Uruchomiona bezpośrednio z edytora (F6): wyprawa testowa bez wyposażenia.
	run = GameState.run if GameState.run else GameState.start_run({})
	_spawn_world()
	if run.level >= 2:
		_apply_level_2()
	_player.global_position = ($Level/PlayerSpawn as Node3D).global_position

	var interaction := _player.interaction as ExpeditionInteraction
	interaction.evac_requested.connect(_start_evac)
	interaction.inventory_requested.connect(_toggle_inventory)
	_interaction = interaction
	_inventory = InventoryPanel.new()
	_hud.add_child(_inventory)
	_inventory.closed.connect(_on_inventory_closed)
	_inventory.drop_requested.connect(func(id: StringName, amount: int) -> void: interaction.drop_item(id, amount))
	_hud.bind(interaction)
	_hud.set_player(_player)
	# Droga powrotna na dużej łące: słup światła nad latarnią + znacznik na HUD.
	var beam := EvacBeam.new()
	beam.name = "EvacBeam"
	beam.position = Vector3(-2.4, 3.5, -1.4)  # nad lampą latarni
	_beacon.add_child(beam)
	_hud.track_beacon(_beacon, _player)
	_player.died.connect(func() -> void: _finish(false, "You were knocked out."))
	run.danger_level_changed.connect(_on_danger_level)
	run.changed.connect(_hud.refresh)
	_hud.refresh()
	_apply_meal()
	if GameState.has_upgrade(&"lantern_moth"):
		add_companion()
	if GameState.has_upgrade(&"cryo_rifle"):
		interaction.add_cryo_slot()
	var hint := _level_2_hint() if run.level >= 2 else ""
	if hint != "":
		_hud.notify(hint)
	_hud.notify("Return to the beacon to leave")


func _process(delta: float) -> void:
	if _ending:
		return
	run.add_danger_time(_danger_rate * delta)
	_hud.set_danger(run.danger_level(), run.danger_progress())

	var alert := ""
	if _evac_time >= 0.0:
		var offset := _player.global_position - _beacon.global_position
		if Vector2(offset.x, offset.z).length() > EVAC_RADIUS:
			_evac_time = -1.0
			_hud.notify("Evac cancelled")
			Sfx.play(&"deny")
		else:
			_evac_time -= delta
			alert = "Evac %.1fs" % maxf(_evac_time, 0.0)
			if _evac_time <= 0.0:
				_finish(true)
				return
	_hud.set_alert(alert)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not _ending and GameState.run:
		GameState.finish_run(false, "Game closed mid-expedition.")
		GameState.save_game()


# --- Świat -------------------------------------------------------------------

func _spawn_world() -> void:
	var spots := $Level/PickupSpots.get_children()
	spots.shuffle()
	for i in mini(PICKUP_COUNT, spots.size()):
		var pickup := Pickup.new()
		pickup.setup(_roll_loot())
		pickup.position = (spots[i] as Node3D).position
		_level.add_child(pickup)

	# Nocne znajdźki na wolnych miejscach (z przesunięciem, żeby nie stały na dziennych).
	for i in mini(NIGHT_PICKUP_COUNT, spots.size()):
		var spot := spots[(PICKUP_COUNT + i) % spots.size()] as Node3D
		var night_pickup := Pickup.new()
		night_pickup.setup(_roll_night_loot())
		night_pickup.position = spot.position + Vector3(-2.0, 0, 2.0)
		_level.add_child(night_pickup)

	var artifact_spots := $Level/ArtifactSpots.get_children()
	if not artifact_spots.is_empty():
		var buff: Dictionary = BUFFS.pick_random()
		var artifact := Pickup.new()
		artifact.setup({"kind": "artifact", "buff": buff, "color": Color(1.0, 0.8, 0.3)})
		artifact.position = (artifact_spots.pick_random() as Node3D).position
		_level.add_child(artifact)

	for spot in $Level/BushSpots.get_children():
		var bush := WildBush.new()
		bush.position = (spot as Node3D).position
		_level.add_child(bush)

	_meadow_look = MeadowLook.new()
	_meadow_look.name = "MeadowLook"
	add_child(_meadow_look)
	_meadow_look.setup(_level, _environment, day_night)
	_spawn_predator(_meadow_look.active)
	_meadow_look.switched.connect(_spawn_predator)

	for group: Array in _critter_groups():
		for i in int(group[2]):
			var critter := Critter.new()
			critter.kind = group[0]
			critter.home = group[1]
			critter.position = group[1] + Vector3(i * 1.2, 0.5, i * 0.7)
			_level.add_child(critter)


## Drapieżnik przy norze. Zmiana wyglądu w trakcie wyprawy (F5) podmienia go, chyba że już nie żyje.
func _spawn_predator(new_look: bool) -> void:
	if _predator:
		if not is_instance_valid(_predator) or _predator.is_dead():
			return
		_predator.queue_free()
	var den := $Level/DenSpot as Node3D
	_predator = Weepstalker.new() if new_look else Creature.new()
	_predator.position = den.position
	_predator.den_position = den.position
	_level.add_child(_predator)


## Stadka przy lądowisku + rozsiane po łące (ziarno z wyprawy, Seeds).
func _critter_groups() -> Array:
	var groups: Array = CRITTERS.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.system("critters")
	var evac := ($Level/EvacBeacon as Node3D).position
	for herd: Array in WILD_HERDS:
		for i in int(herd[1]):
			var home := Vector3.ZERO
			for attempt in 20:
				home = Vector3(rng.randf_range(-HERD_HALF, HERD_HALF), 0, rng.randf_range(-HERD_HALF, HERD_HALF))
				if Vector2(home.x - evac.x, home.z - evac.z).length() > 40.0:
					break
			groups.append([herd[0], home, herd[2]])
	return groups


## Poziom 2: mgła, Mgliste źródło, nasiono Mgielnika i dodatkowe znajdźki.
## Podpowiedź na start poziomu II (łąka: źródło na zachodzie; biomy nadpisują).
func _level_2_hint() -> String:
	return "Misty Spring: west"


func _apply_level_2() -> void:
	day_night.mist = 1.0
	var spring := MistySpring.new()
	spring.position = SPRING_POSITION
	_level.add_child(spring)
	var seed_pickup := Pickup.new()
	var mistbloom := PlantCatalog.get_plant(&"mistbloom")
	seed_pickup.setup({"kind": "seed", "item": mistbloom.seed_item(), "amount": 1, "scan": mistbloom.id,
		"scan_name": mistbloom.display_name, "color": mistbloom.accent_color})
	seed_pickup.position = MISTBLOOM_POSITION
	_level.add_child(seed_pickup)
	if not GameState.forest_unlocked():
		var pod := Pickup.new()
		pod.setup(Pickup.entry_for(&"spore_pod", 1))
		pod.position = SPORE_POD_POSITION
		_level.add_child(pod)
	var spots := $Level/PickupSpots.get_children()
	spots.shuffle()
	for i in LEVEL2_EXTRA_PICKUPS:
		var pickup := Pickup.new()
		pickup.setup(_roll_loot())
		pickup.position = (spots[i] as Node3D).position + Vector3(2.5, 0, 1.5)
		_level.add_child(pickup)


## Towarzysz Lantern Moth (nagroda za Rot Shepherda).
func add_companion() -> LanternMoth:
	var moth := LanternMoth.new()
	moth.name = "LanternMoth"
	moth.target = _player
	add_child(moth)
	return moth


## Danie z kuchni zjedzone przed wyjściem.
func _apply_meal() -> void:
	if run.meal == &"":
		return
	var meal := Meals.get_meal(run.meal)
	match meal.get("effect", ""):
		"vitality":
			_player.add_max_health(float(meal.get("health", 25.0)))
		"speed":
			_player.speed_multiplier = maxf(_player.speed_multiplier, 1.2)
		"calm":
			_danger_rate = Meals.danger_rate(run.meal)
	if not run.buffs.has(meal["name"]):
		run.buffs.append(meal["name"])
	_hud.notify(meal["name"])


func _roll_night_loot() -> Dictionary:
	var total := 0.0
	for entry: Dictionary in NIGHT_LOOT:
		total += float(entry["weight"])
	var roll := randf() * total
	var chosen: Dictionary = NIGHT_LOOT[0]
	for entry: Dictionary in NIGHT_LOOT:
		roll -= float(entry["weight"])
		if roll <= 0.0:
			chosen = entry
			break
	var result := Pickup.entry_for(chosen["item"], 1)
	result["night_only"] = true
	return result


func _roll_loot() -> Dictionary:
	var total := 0.0
	for entry: Dictionary in LOOT:
		total += float(entry["weight"])
	var roll := randf() * total
	var chosen: Dictionary = LOOT[0]
	for entry: Dictionary in LOOT:
		roll -= float(entry["weight"])
		if roll <= 0.0:
			chosen = entry
			break
	var result := chosen.duplicate()
	result["amount"] = randi_range(int(chosen["min"]), int(chosen["max"]))
	if chosen["kind"] == "seed":
		var plant := PlantCatalog.get_plant(chosen["plant"])
		result["scan"] = plant.id
		result["scan_name"] = plant.display_name
		result["color"] = plant.accent_color
	return result


# --- Plecak ---------------------------------------------------------

func _toggle_inventory() -> void:
	if _ending:
		return
	if _inventory.visible:
		_inventory.close()
		return
	_player.input_enabled = false
	_hud.modal = true
	_inventory.open(run)


func _on_inventory_closed() -> void:
	_hud.modal = false
	if not _ending:
		_player.input_enabled = true
		_player.capture_mouse()


# --- Danger ------------------------------------------------------------------

func _on_danger_level(level: int) -> void:
	_hud.set_danger(level, run.danger_progress())
	_hud.flash_danger()
	Sfx.play(&"alarm")


## Trwające walki z bossami: klucz -> miejsce bossa. Pierwsza, przy której jest gracz, zatrzymuje poziom Danger
## dla ciosów wrogów, więc długa walka nie karze gracza. Biomy wołają to co klatkę.
func _track_fights(fights: Dictionary) -> void:
	if _fight != &"":
		if fights.has(_fight) and _near_fight(fights[_fight]):
			_fight_away = 0.0
			return
		_fight_away += get_process_delta_time()
		if fights.has(_fight) and _fight_away < FIGHT_LEAVE_SECONDS:
			return
		_fight = &""
		run.fight_level = -1
	for key: StringName in fights:
		if _near_fight(fights[key]):
			_fight = key
			_fight_away = 0.0
			run.fight_level = run.danger_level()
			return


func _near_fight(at: Vector3) -> bool:
	var p := _player.global_position
	return Vector2(at.x - p.x, at.z - p.z).length() < FIGHT_LEAVE_DISTANCE


# --- Koniec wyprawy ----------------------------------------------------------

func _start_evac() -> void:
	if _ending or _evac_time >= 0.0:
		return
	_evac_time = EVAC_SECONDS
	Sfx.play(&"evac", _beacon.global_position)
	_hud.notify("Stay on the pad")


func _finish(success: bool, cause := "") -> void:
	if _ending:
		return
	_ending = true
	_player.input_enabled = false
	if _inventory and _inventory.visible:
		_inventory.close()
	_hud.set_alert("")
	var text := "Evacuated" if success else cause
	await _hud.fade_out(text)
	var report := GameState.finish_run(success, cause)
	GameState.save_game()
	finished.emit(report)
	if return_scene != "":
		await get_tree().create_timer(1.4).timeout
		LevelLoader.go(return_scene, "Base")
