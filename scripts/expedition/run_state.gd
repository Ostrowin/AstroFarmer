class_name RunState
extends RefCounted
## Stan jednej wyprawy: plecak, zagrożenie (Danger), odkrycia z tej wyprawy.
## Nie jest zapisywany: wyjście z gry w trakcie wyprawy liczy się jako porażka.

signal changed
signal danger_level_changed(level: int)

## Bazowa pojemność plecaka (bez ulepszeń z warsztatu).
const BACKPACK_CAPACITY := 10
## Danger: co tyle sekund wyprawy poziom rośnie o 1, bez górnego limitu...
const DANGER_LEVEL_SECONDS := 300.0
## ...a wrogowie zadają o tyle więcej obrażeń za każdy poziom (dodawane, nie mnożone).
const DANGER_DAMAGE_STEP := 0.15

## Pojemność tej wyprawy (z ulepszeniami); ustawia GameState.start_run.
var capacity := BACKPACK_CAPACITY
## Przedmioty w plecaku: id -> ilość. Wyposażenie z bazy też zajmuje miejsce.
var backpack: Dictionary = {}
## Danger: czas wyprawy w sekundach (danie z kuchni go spowalnia). Rośnie tylko z czasem.
var danger_time := 0.0
## Poziom, z którym biją wrogowie w trwającej walce z bossem; -1 = brak walki, liczy się bieżący.
var fight_level := -1
## Nowe odkrycia zrobione na tej wyprawie (same odkrycia są już w GameState).
var discoveries: Array[StringName] = []
## Co gracz zabrał z bazy (do raportu).
var loadout: Dictionary = {}
## Nazwy aktywnych ulepszeń wyprawy.
var buffs: Array[String] = []
## Poziom łąki (2 = Mgliste źródło, Mgielnik).
var level := 1
## Biom wyprawy i jej ziarno (Seeds: z niego teren, rozsiew i stwory tej wyprawy).
var biome: StringName = &"meadow"
var seed := 1
## Danie z kuchni zjedzone przed wyjściem (id z Meals) albo &"".
var meal: StringName = &""
## Przedmiot w drugiej ręce (PPM): jedno z THROWABLES albo &"".
var offhand: StringName = &""

## Przedmioty, które można włożyć do drugiej ręki i rzucać (PPM).
const THROWABLES: Array[StringName] = [&"seed_snapper", &"seed_boomshroom", &"seed_cluster_shroom", &"thermal_pepper"]


func used_space() -> int:
	var total := 0
	for id in backpack:
		total += int(backpack[id])
	return total


func free_space() -> int:
	return capacity - used_space()


func count(id: StringName) -> int:
	return int(backpack.get(id, 0))


## Dodaje tyle, ile się zmieści. Zwraca, ile faktycznie dodano.
func add_item(id: StringName, amount: int) -> int:
	var added := mini(amount, free_space())
	if added > 0:
		backpack[id] = count(id) + added
		changed.emit()
	return added


func remove_item(id: StringName, amount := 1) -> bool:
	if count(id) < amount:
		return false
	backpack[id] = count(id) - amount
	if backpack[id] <= 0:
		backpack.erase(id)
	if id == offhand and count(id) == 0:
		offhand = &""
		ensure_offhand()
	changed.emit()
	return true


# --- Druga ręka (PPM) -------------------------------------------------------

## Rzucane przedmioty, które są w plecaku.
func throwables() -> Array[StringName]:
	var result: Array[StringName] = []
	for id in THROWABLES:
		if count(id) > 0:
			result.append(id)
	return result


## Wkłada przedmiot do drugiej ręki (tylko rzucane, które są w plecaku).
func set_offhand(id: StringName) -> bool:
	if not THROWABLES.has(id) or count(id) <= 0:
		return false
	offhand = id
	changed.emit()
	return true


## Pusta ręka: weź pierwszy rzucany przedmiot z plecaka.
func ensure_offhand() -> void:
	if offhand != &"" and count(offhand) > 0:
		return
	var available := throwables()
	offhand = available[0] if not available.is_empty() else &""


## R: następny rzucany przedmiot.
func cycle_offhand() -> StringName:
	var available := throwables()
	if available.is_empty():
		offhand = &""
	else:
		var index := available.find(offhand)
		offhand = available[(index + 1) % available.size()]
	changed.emit()
	return offhand


# --- Danger ------------------------------------------------------------------

func add_danger_time(seconds: float) -> void:
	var before := danger_level()
	danger_time += maxf(seconds, 0.0)
	if danger_level() != before:
		danger_level_changed.emit(danger_level())


func danger_level() -> int:
	return int(danger_time / DANGER_LEVEL_SECONDS)


## Jaka część bieżącego poziomu już minęła: 0..1 (pasek na HUD).
func danger_progress() -> float:
	return fmod(danger_time, DANGER_LEVEL_SECONDS) / DANGER_LEVEL_SECONDS


## Mnożnik obrażeń od wrogów (Player.take_enemy_damage). W walce z bossem stoi na poziomie z jej początku.
func enemy_damage_mult() -> float:
	return 1.0 + DANGER_DAMAGE_STEP * (fight_level if fight_level >= 0 else danger_level())
