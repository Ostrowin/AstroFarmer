class_name ExpeditionInteraction
extends Node
## Sterowanie na wyprawie (jak w Risk of Rain 2):
##   LPM: przedmiot z paska (1-2, na Szczytach 1-3): pistolet (przytrzymaj = seria) albo jedzenie
##   (Voidberry leczy, Thermal Pepper grzeje).
##   PPM: druga ręka, czyli rzucane nasiono (Snapper, Boomshroom); R zmienia.
##   E podnosi / je / nabiera wody / wzywa ewakuację, Q skanuje, Tab otwiera plecak.
##   Przytrzymane E w miejscu do wydobycia (DeepSpot: kożuch z Bog Iron, zatopiona skrzynia na bagnach;
##   FrostVein: żyła Frost Core w szczelinie lodowca na Szczytach, na sucho).
## Akcje odkrywają fakty w bazie danych (GameState.learn).

signal prompt_changed(text: String, ok: bool)
signal hotbar_changed(index: int)
signal notify(text: String)
signal evac_requested
signal inventory_requested
## Handlarz Sporekinów (Grzybowy Las).
signal trade_requested

const RAY_LENGTH := 40.0
## Poziom wody na bagnach (= MarshTerrain.WATER_Y, sprawdza test bagien). Stworzenia, Sporekiny i miejsca
## wydobycia z lasu i bagna rozpoznaję po grupach, nie po klasie: odwołanie do klasy kompiluje ją razem
## z jej zależnościami, więc łąka wczytywała skrypty lasu i bagna (m.in. bossa bagna) bez potrzeby.
const WATER_Y := 0.0
const HALLUCINATION := "res://scripts/expedition/hallucination.gd"
const RAY_MASK := 1 | 4
const REACH := 3.0
const EVAC_REACH := 4.5
const SCAN_RANGE := 18.0
const PISTOL_RANGE := 30.0
const PISTOL_DAMAGE := 10.0
const PISTOL_INTERVAL := 0.28
## Pistolet Mk2 z warsztatu.
const PISTOL_DAMAGE_MK2 := 15.0
const PISTOL_INTERVAL_MK2 := 0.2
const THROW_RANGE := 12.0
## Cryo Rifle (projekt od The Mimic Crew): osobny slot na pasku, 3 trafienia zamrażają (CryoStatus).
const CRYO_DAMAGE := 8.0
const CRYO_INTERVAL := 0.6
const CRYO_RANGE := 25.0
const CRYO_STATUS := "res://scripts/expedition/cryo_status.gd"
const FOOD_HEAL := 30.0
const AWAKENING_COMMON := 2.0
const AWAKENING_RARE := 12.0
const THROWABLE_NAMES := {&"seed_snapper": "Snapper", &"seed_boomshroom": "Boomshroom", &"seed_cluster_shroom": "Cluster Shroom",
	&"thermal_pepper": "Pepper"}
## Rzucony Thermal Pepper: wybuch żaru (skrypt wczytywany dopiero przy rzucie: łąka nie kompiluje rzeczy Szczytów).
const EMBER_BURST := "res://scripts/expedition/ember_burst.gd"

## Pasek pod LPM (biom może dołożyć jedzenie: add_food_slot).
const SLOTS := [
	{"kind": "pistol"},
	{"kind": "food", "item": &"voidberry"},
]
## Kolory jedzenia na pasku.
const FOOD_COLORS := {&"voidberry": Color(0.62, 0.3, 0.95), &"thermal_pepper": Color(1.0, 0.45, 0.15)}
const PEPPER := &"thermal_pepper"

var selected := 0
var slots: Array = SLOTS.duplicate(true)

var _target := {}
var _shot_cooldown := 0.0
var _last_prompt := ""
var _outline := Outline.Tracker.new()

@onready var _player: Player = get_parent()


func _physics_process(delta: float) -> void:
	_shot_cooldown -= delta
	_update_target()
	_update_dig(delta)
	# Seria z pistoletu przy przytrzymanym LPM.
	if slots[selected]["kind"] in ["pistol", "cryo"] and _can_act() and Input.is_action_pressed("use_tool") and _shot_cooldown <= 0.0:
		if slots[selected]["kind"] == "cryo":
			_fire_cryo()
		else:
			_fire()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory") and _player.input_enabled:
		get_viewport().set_input_as_handled()
		inventory_requested.emit()
		return
	if not _can_act():
		return
	for i in slots.size():
		if event.is_action_pressed("slot_%d" % (i + 1)):
			select_slot(i)
			return
	if event.is_action_pressed("hotbar_next"):
		select_slot((selected + 1) % slots.size())
	elif event.is_action_pressed("hotbar_prev"):
		select_slot((selected - 1 + slots.size()) % slots.size())
	elif event.is_action_pressed("use_tool") and slots[selected]["kind"] == "food":
		_eat()
	elif event.is_action_pressed("use_offhand"):
		_throw()
	elif event.is_action_pressed("cycle_offhand"):
		_cycle_offhand()
	elif event.is_action_pressed("interact"):
		_interact()
	elif event.is_action_pressed("scan"):
		_scan()


## Węzeł sceny wyprawy, do którego trafiają efekty, rzucone rośliny i wyrzucone rzeczy.
func _world() -> Node:
	return _player.get_parent()


func _can_act() -> bool:
	return _player.is_mouse_captured() and _player.input_enabled


func select_slot(index: int) -> void:
	selected = index
	hotbar_changed.emit(selected)


## Dodatkowe jedzenie na pasku (np. Thermal Pepper na Mroźnych Szczytach).
func add_food_slot(item: StringName) -> void:
	for slot: Dictionary in slots:
		if slot.get("item", &"") == item:
			return
	slots.append({"kind": "food", "item": item})
	hotbar_changed.emit(selected)


## Cryo Rifle na pasku (gracz ma ją z warsztatu).
func add_cryo_slot() -> void:
	for slot: Dictionary in slots:
		if slot["kind"] == "cryo":
			return
	slots.append({"kind": "cryo"})
	hotbar_changed.emit(selected)


# --- Sloty dla HUD -----------------------------------------------------------

func slot_count() -> int:
	return slots.size()


func slot_title(index: int) -> String:
	if slots[index]["kind"] == "pistol":
		return "Pistol" + (" Mk2" if GameState.has_upgrade(&"pistol_mk2") else "")
	if slots[index]["kind"] == "cryo":
		return "Cryo Rifle"
	return PlantCatalog.item_name(slots[index]["item"])


func slot_detail(index: int) -> String:
	var slot: Dictionary = slots[index]
	if slot["kind"] in ["pistol", "cryo"]:
		return "LMB"
	return "×%d" % _run_count(slot["item"])


func slot_icon(index: int) -> StringName:
	if slots[index]["kind"] == "cryo":
		return &"cryo_rifle"
	return &"" if slots[index]["kind"] == "pistol" else slots[index]["item"]


func slot_color(index: int) -> Color:
	if slots[index]["kind"] == "pistol":
		return Color(1, 0.9, 0.4)
	if slots[index]["kind"] == "cryo":
		return Color(0.5, 0.88, 1.0)
	return FOOD_COLORS.get(slots[index]["item"], Color(0.62, 0.3, 0.95))


## Opis drugiej ręki dla HUD.
func offhand_text() -> String:
	var run := GameState.run
	if run == null or run.offhand == &"":
		return "RMB\n—"
	return "RMB %s\n×%d" % [THROWABLE_NAMES.get(run.offhand, PlantCatalog.item_name(run.offhand)), run.count(run.offhand)]


func offhand_color() -> Color:
	var run := GameState.run
	if run == null or run.offhand == &"":
		return Color(0.5, 0.5, 0.6)
	if run.offhand == PEPPER:
		return Color(1.0, 0.4, 0.1)
	return Color(0.9, 0.25, 0.3) if run.offhand == &"seed_snapper" else Color(1, 0.45, 0.2)


# --- Celowanie ---------------------------------------------------------------

func _update_target() -> void:
	var camera := _player.camera
	var origin := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(origin, origin - camera.global_basis.z * RAY_LENGTH, RAY_MASK, [_player.get_rid()])
	_target = _player.get_world_3d().direct_space_state.intersect_ray(query)
	var collider: Object = _target.get("collider")
	var scan_hint := _scan_hint(collider)
	var hint := ("  " + scan_hint) if scan_hint != "" else ""
	var highlight: Node = null
	var run := GameState.run
	var has_space := run != null and run.free_space() > 0

	if _is_creature(collider, true):
		_set_prompt(String(collider.call("get_scan_info")["name"]) + hint, true)
	elif collider is MistySpring:
		if _in_reach(_target["position"], EVAC_REACH) and has_space:
			_set_prompt("[E] Collect water" + hint, true)
			highlight = collider as Node
		else:
			_set_prompt(("Backpack full" if not has_space else "") + hint, has_space)
	elif _in_group(collider, "sporekin"):
		var kin: Variant = collider
		if kin.trader and _in_reach(kin.global_position, EVAC_REACH):
			_set_prompt("[E] Trade" + hint, true)
			highlight = kin
		else:
			_set_prompt(String(kin.get_scan_info()["name"]) + hint, true)
	elif collider is Pickup:
		var pickup := collider as Pickup
		if not _in_reach(pickup.global_position):
			_set_prompt(pickup.display_name() + hint, true)
		elif pickup.kind == "artifact" or pickup.kind == "plan":
			_set_prompt("[E] %s" % pickup.display_name(), true)
			highlight = pickup
		elif not has_space:
			_set_prompt("Backpack full" + hint, false)
		else:
			_set_prompt("[E] %s ×%d%s" % [pickup.display_name(), pickup.amount, hint], true)
			highlight = pickup
	elif collider is WildBush:
		var bush := collider as WildBush
		if _in_reach(bush.global_position) and not bush.eaten:
			_set_prompt("[E] Eat" + hint, true)
			highlight = bush
		else:
			_set_prompt(hint.strip_edges(), true)
	elif _in_group(collider, "pepper_bush"):
		var pepper: Variant = collider
		if not _in_reach(pepper.global_position) or int(pepper.pods) <= 0:
			_set_prompt(hint.strip_edges(), true)
		elif not has_space:
			_set_prompt("Backpack full" + hint, false)
		else:
			_set_prompt("[E] Pick" + hint, true)
			highlight = pepper
	elif _in_group(collider, "heat_source") or _in_group(collider, "scan_body"):
		_set_prompt(String(_scan_info(collider)["name"]) + hint, true)
	elif collider is Node and (collider as Node).is_in_group("evac"):
		if _in_reach(_target["position"], EVAC_REACH):
			_set_prompt("[E] Evacuate", true)
			highlight = collider as Node
		else:
			_set_prompt("", true)
	elif slots[selected]["kind"] == "food" and _can_eat(slots[selected]["item"]):
		_set_prompt("[LMB] Eat", true)
	else:
		_set_prompt("", true)
	_outline.set_target(highlight)


## Miejsce do wydobycia, w którym farmer stoi (na bagnie w wodzie, nie na korzeniu nad nią; żyły Szczytów na sucho);
## null, jeśli żadne.
func _dig_spot() -> Variant:
	var p := _player.global_position
	for node in get_tree().get_nodes_in_group("deep_spot"):
		var spot: Variant = node
		if spot.get("dry") != true and p.y > WATER_Y + 0.5:  # kożuch i skrzynia z bagna nie mają pola `dry`
			continue
		if spot.contains(p):
			return spot
	return null


## Co daje wydobycie: kożuch Bog Iron, żyła Frost Core (skrzynia: nic do plecaka, relikt wypuszcza poziom).
static func _dig_item(spot: Variant) -> StringName:
	match String(spot.kind):
		"iron":
			return &"bog_iron"
		"vein":
			return &"frost_core"
	return &""


## Przytrzymane E w kożuchu albo przy skrzyni: postęp, podpowiedź z procentami, nagroda (Bog Iron do plecaka).
func _update_dig(delta: float) -> void:
	var spot: Variant = _dig_spot()
	if spot == null:
		return
	var run := GameState.run
	var full: bool = _dig_item(spot) != &"" and (run == null or run.free_space() <= 0)
	var holding: bool = _player.input_enabled and Input.is_action_pressed("interact") and not full
	if holding:
		if spot.dig(delta):
			dig_done(spot)
	else:
		spot.relax(delta)
	var pct := "  %d%%" % int(100.0 * spot.progress / spot.dig_time) if spot.progress > 0.0 else ""
	_set_prompt("Backpack full" if full else "[Hold E] %s%s" % [spot.label(), pct], not full)


## Nagroda za wydobycie (relikt ze skrzyni wypuszcza poziom przez sygnał `dug`).
func dig_done(spot: Variant) -> void:
	var run := GameState.run
	var item := _dig_item(spot)
	if item == &"" or run == null:
		return
	var added := run.add_item(item, spot.amount)
	if added <= 0:
		return
	Sfx.play(&"pickup", spot.global_position)
	var color := Color(0.55, 0.92, 1.0) if item == &"frost_core" else Color(0.75, 0.4, 0.2)
	Effects.fly_to(_world(), spot.global_position + Vector3(0, 0.3, 0), _player, color)
	notify.emit("+%d %s" % [added, PlantCatalog.item_name(item)])
	GameState.learn(item, "pickup")
	run.add_awakening(AWAKENING_COMMON)
	hotbar_changed.emit(selected)


func _scan_hint(collider: Object) -> String:
	var info := _scan_info(collider)
	if info.is_empty():
		return ""
	var id: StringName = info["id"]
	if collider.has_method("on_scanned"):
		return "[Q] Scan" if _distance_to(_target["position"]) <= SCAN_RANGE else ""
	if GameState.knows(id, "scan") if Codex.has_entry(id) else GameState.has_discovery(id):
		return ""
	return "[Q] Scan" if _distance_to(_target["position"]) <= SCAN_RANGE else ""


static func _scan_info(collider: Object) -> Dictionary:
	if collider == null or not collider.has_method("get_scan_info"):
		return {}
	return collider.call("get_scan_info")


func _in_reach(point: Vector3, reach := REACH) -> bool:
	return _distance_to(point) <= reach


func _distance_to(point: Vector3) -> float:
	var from := _player.global_position
	return Vector2(point.x - from.x, point.z - from.z).length()


func _run_count(item: StringName) -> int:
	return GameState.run.count(item) if GameState.run else 0


# --- Akcje -------------------------------------------------------------------

func _pistol_damage() -> float:
	return PISTOL_DAMAGE_MK2 if GameState.has_upgrade(&"pistol_mk2") else PISTOL_DAMAGE


func _pistol_interval() -> float:
	return PISTOL_INTERVAL_MK2 if GameState.has_upgrade(&"pistol_mk2") else PISTOL_INTERVAL


## Strzał z pistoletu: promień ze środka ekranu, smuga od lufy do celu.
func _fire() -> void:
	if _player.climb:  # na lodospadzie obie ręce zajęte
		return
	_shot_cooldown = _pistol_interval()
	_player.stop_sprint()
	_player.play_shoot()
	var camera := _player.camera
	var muzzle := _player.global_position + Vector3(0, 1.25, 0) + camera.global_basis.x * 0.35
	var to: Vector3 = _target.get("position", camera.global_position - camera.global_basis.z * PISTOL_RANGE)
	if muzzle.distance_to(to) > PISTOL_RANGE:
		to = muzzle + (to - muzzle).normalized() * PISTOL_RANGE
	Effects.beam(_world(), muzzle, to, Color(1, 0.9, 0.45, 0.9))
	Sfx.play(&"shot", muzzle)
	var collider: Object = _target.get("collider")
	if _world().has_method("shot_fired"):  # Szczyty II: hałas budzi lawiny, nawis, drzewa Songglass
		_world().call("shot_fired", muzzle, to, collider)
	if not _is_creature(collider, true):
		return
	if _distance_to((collider as Node3D).global_position) > PISTOL_RANGE:
		return
	Effects.burst(_world(), to, Color(1, 0.6, 0.3), 6)
	var id: StringName = collider.call("get_scan_info")["id"]
	GameState.learn(id, "hit")
	if "last_hit_point" in collider:  # słabe punkty liczone od miejsca trafienia (żagiel, miech, oczy)
		collider.set("last_hit_point", to)
	var damage := _pistol_damage()
	# Zamrożony Cryo Rifle obrywa z pistoletu ×1,5 (węzeł CryoStatus na stworze; łąka nie wczytuje jego skryptu).
	var cryo := (collider as Node).get_node_or_null("CryoStatus")
	if cryo and float(cryo.get("frozen")) > 0.0:
		damage *= 1.5
	collider.call("take_hit", damage, _player.global_position)


## Strzał z Cryo Rifle: mroźny promień, 3 trafienia zamrażają; w wodę jeziora: kra (cryo_splash w wyprawie).
func _fire_cryo() -> void:
	if _player.climb:
		return
	_shot_cooldown = CRYO_INTERVAL
	_player.stop_sprint()
	_player.play_shoot()
	var camera := _player.camera
	var muzzle := _player.global_position + Vector3(0, 1.25, 0) + camera.global_basis.x * 0.35
	var to: Vector3 = _target.get("position", camera.global_position - camera.global_basis.z * CRYO_RANGE)
	var collider: Object = _target.get("collider")
	if muzzle.distance_to(to) > CRYO_RANGE:
		to = muzzle + (to - muzzle).normalized() * CRYO_RANGE
		collider = null
	Effects.beam(_world(), muzzle, to, Color(0.5, 0.92, 1.0, 0.95))
	Sfx.play(&"shot", muzzle, 0.3)
	var water: bool = _world().has_method("cryo_splash") and bool(_world().call("cryo_splash", camera.global_position, to))
	if _world().has_method("shot_fired"):
		_world().call("shot_fired", muzzle, to, collider)
	if water or not _is_creature(collider, true):
		return
	Effects.burst(_world(), to, Color(0.7, 0.95, 1.0), 10)
	GameState.learn(collider.call("get_scan_info")["id"], "hit")
	if "last_hit_point" in collider:
		collider.set("last_hit_point", to)
	collider.call("take_hit", CRYO_DAMAGE, _player.global_position)
	if is_instance_valid(collider) and not (collider as Node).is_queued_for_deletion() and collider.get("dead") != true:
		load(CRYO_STATUS).call("hit", collider)


## Czy jedzenie z paska coś da: Voidberry przy niepełnej Kondycji, Thermal Pepper przy niepełnym cieple.
func _can_eat(item: StringName) -> bool:
	if _run_count(item) <= 0:
		return false
	if item == PEPPER:
		return _world().has_method("warmth_value") and float(_world().call("warmth_value")) < Warmth.MAX - 1.0
	return _player.health < _player.max_health


func _eat() -> void:
	var run := GameState.run
	var item: StringName = slots[selected].get("item", &"voidberry")
	if run == null or not _can_eat(item):
		return
	if not run.remove_item(item):
		Sfx.play(&"deny")
		return
	Sfx.play(&"eat", _player.global_position)
	hotbar_changed.emit(selected)
	if item == PEPPER:
		_world().call("eat_pepper")
		GameState.learn(PEPPER, "eat")
		notify.emit("+%d warmth" % int(Warmth.PEPPER_WARMTH))
		return
	_player.heal(FOOD_HEAL)
	GameState.learn(&"voidberry", "eat")
	notify.emit("+%d health" % int(FOOD_HEAL))


## PPM: rzut tym, co jest w drugiej ręce.
func _throw() -> void:
	var run := GameState.run
	var collider: Object = _target.get("collider")
	if run == null or run.offhand == &"":
		Sfx.play(&"deny")
		notify.emit("Nothing to throw")
		return
	if collider == null or _distance_to(_target["position"]) > THROW_RANGE:
		Sfx.play(&"deny")
		notify.emit("Too far")
		return
	var item := run.offhand
	if not run.remove_item(item):
		Sfx.play(&"deny")
		return
	_player.stop_sprint()
	_player.play_shoot()
	var landing: Vector3 = _target["position"]
	var on_creature := _is_creature(collider, false)
	if item == PEPPER:  # żar: wybucha tam, gdzie upadnie
		var burst: Node3D = load(EMBER_BURST).new()
		_world().add_child(burst)
		burst.global_position = landing
		Sfx.play(&"throw", _player.global_position)
		hotbar_changed.emit(selected)
		return
	if _in_group(collider, "hammer_cap"):  # wisi na ścianie kanionu: nasiono ląduje tam, gdzie uderza kapelusz
		landing = collider.get("impact_point")
	elif on_creature:
		landing = Vector3((collider as Node3D).global_position.x, _player.global_position.y, (collider as Node3D).global_position.z)
	var plant: Node3D = TrapPlant.new() if item == &"seed_snapper" else BoomPlant.new()
	if item == &"seed_cluster_shroom":
		(plant as BoomPlant).cluster = true
	if _world().has_method("surface_y"):  # bagno: nasiono pływa na wodzie i błocie, nie tonie
		landing.y = float(_world().call("surface_y", landing))
	_world().add_child(plant)
	plant.global_position = landing
	Sfx.play(&"throw", _player.global_position)
	hotbar_changed.emit(selected)


func _cycle_offhand() -> void:
	var run := GameState.run
	if run == null:
		return
	if run.cycle_offhand() == &"":
		notify.emit("Nothing to throw")
	hotbar_changed.emit(selected)


func _interact() -> void:
	var collider: Object = _target.get("collider")
	var run := GameState.run
	if _in_group(collider, "sporekin"):
		var kin: Variant = collider
		if kin.trader and _in_reach(kin.global_position, EVAC_REACH):
			kin.say(":)")
			trade_requested.emit()
		return
	if collider is Pickup:
		var pickup := collider as Pickup
		if not _in_reach(pickup.global_position) or run == null:
			return
		if pickup.phantom:  # halucynacja: rozwiewa się w dłoni
			load(HALLUCINATION).call("_vanish", pickup)
			Sfx.play(&"deny")
			notify.emit("Not real")
			return
		if pickup.kind == "plan":
			GameState.add_upgrade(pickup.plan_id)
			Sfx.play(&"craft", pickup.global_position)
			Effects.burst(_world(), pickup.global_position + Vector3(0, 0.5, 0), pickup.color)
			notify.emit("Learned: %s" % pickup.plan_name)
			pickup.queue_free()
			return
		if pickup.kind == "artifact":
			_apply_buff(pickup.buff)
			Sfx.play(&"pickup", pickup.global_position)
			Effects.burst(_world(), pickup.global_position + Vector3(0, 0.5, 0), pickup.color)
			pickup.queue_free()
			return
		var added := run.add_item(pickup.item_id, pickup.amount)
		if added <= 0:
			Sfx.play(&"deny")
			notify.emit("Backpack full")
			return
		run.ensure_offhand()
		Sfx.play(&"pickup", pickup.global_position)
		Effects.fly_to(_world(), pickup.global_position + Vector3(0, 0.4, 0), _player, pickup.color)
		notify.emit("+%d %s" % [added, pickup.display_name()])
		if pickup.scan_id != &"":
			_learn_pickup(pickup)
		if pickup.dropped:
			pass
		elif pickup.rare:
			run.add_awakening(AWAKENING_RARE)
			notify.emit("Awakening +%d" % int(AWAKENING_RARE))
		else:
			run.add_awakening(AWAKENING_COMMON)
		if added < pickup.amount:
			pickup.amount -= added
		else:
			pickup.queue_free()
		hotbar_changed.emit(selected)
	elif _in_group(collider, "pepper_bush"):
		var pepper: Variant = collider
		if not _in_reach(pepper.global_position) or run == null or int(pepper.pods) <= 0:
			return
		if run.free_space() <= 0:
			Sfx.play(&"deny")
			notify.emit("Backpack full")
			return
		var got := run.add_item(PEPPER, mini(int(pepper.pods), run.free_space()))
		pepper.pick()
		Sfx.play(&"pickup", pepper.global_position)
		Effects.fly_to(_world(), pepper.global_position + Vector3(0, 0.5, 0), _player, Color(1.0, 0.45, 0.15))
		notify.emit("+%d Thermal Pepper" % got)
		GameState.learn(PEPPER, "pickup")
		run.ensure_offhand()
		run.add_awakening(AWAKENING_COMMON)
		hotbar_changed.emit(selected)
	elif collider is WildBush:
		var bush := collider as WildBush
		if _in_reach(bush.global_position) and bush.eat():
			_player.heal(WildBush.HEAL)
			GameState.learn(&"voidberry", "eat")
			Sfx.play(&"eat", bush.global_position)
			notify.emit("+%d health" % int(WildBush.HEAL))
	elif collider is MistySpring and _in_reach(_target["position"], EVAC_REACH):
		if run == null or run.add_item(&"water_misty", 1) <= 0:
			Sfx.play(&"deny")
			notify.emit("Backpack full")
			return
		Sfx.play(&"fill", _target["position"])
		notify.emit("+1 Misty Water")
		GameState.learn(&"misty_spring", "pickup")
	elif collider is Node and (collider as Node).is_in_group("evac") and _in_reach(_target["position"], EVAC_REACH):
		evac_requested.emit()


## Wyrzuca przedmioty z plecaka na ziemię przed graczem (można je podnieść z powrotem).
func drop_item(id: StringName, amount: int) -> bool:
	var run := GameState.run
	if run == null or amount <= 0 or not run.remove_item(id, amount):
		return false
	var forward := Basis(Vector3.UP, _player.camera.global_rotation.y) * Vector3.FORWARD
	var pickup := Pickup.new()
	var entry := Pickup.entry_for(id, amount)
	entry["dropped"] = true
	pickup.setup(entry)
	_world().add_child(pickup)
	pickup.global_position = _player.global_position + forward * 1.4 + Vector3(randf_range(-0.3, 0.3), -_player.global_position.y, 0)
	Sfx.play(&"throw", _player.global_position)
	hotbar_changed.emit(selected)
	return true


func _scan() -> void:
	var collider: Object = _target.get("collider")
	var info := _scan_info(collider)
	if info.is_empty():
		return
	if _distance_to(_target["position"]) > SCAN_RANGE:
		notify.emit("Too far")
		return
	if collider.has_method("on_scanned"):  # skorupy Mimika: skaner mówi, co widzi naprawdę
		Sfx.play(&"scan", _target["position"])
		notify.emit(String(collider.call("on_scanned")))
	var id: StringName = info["id"]
	var is_new := not GameState.has_discovery(id)
	if GameState.learn(id, "scan") == "" and not GameState.add_discovery(id):
		return
	if GameState.run:
		GameState.run.discoveries.append(id)
		GameState.run.changed.emit()
	Sfx.play(&"scan", _target["position"])
	Effects.burst(_world(), _target["position"] + Vector3(0, 0.3, 0), Color(0.3, 0.95, 1.0), 16)
	if is_new and not Codex.has_entry(id):
		notify.emit("New: %s" % info["name"])


func _apply_buff(buff: Dictionary) -> void:
	match buff.get("id", ""):
		"speed":
			_player.speed_multiplier = 1.25
		"vitality":
			_player.add_max_health(25.0)
	if GameState.run:
		GameState.run.buffs.append(buff.get("name", ""))
		GameState.run.changed.emit()
	notify.emit("%s: %s" % [buff.get("name", ""), buff.get("desc", "")])


## Fakt za podniesienie; strony dziennika Arki mają każda swój.
func _learn_pickup(pickup: Pickup) -> void:
	match pickup.how:
		"page_one":
			GameState.learn(&"ark_log", "page_one")
		"page_two":
			GameState.learn(&"ark_log", "page_two")
		"page_three":
			GameState.learn(&"ark_log", "page_three")
		"page_four":
			GameState.learn(&"ark_log", "page_four")
		_:
			GameState.learn(pickup.scan_id, "pickup")


func _set_prompt(text: String, ok: bool) -> void:
	var key := "%s|%s" % [text, ok]
	if key == _last_prompt:
		return
	_last_prompt = key
	prompt_changed.emit(text, ok)


## Stworzenie, w które można strzelać i które pokazuje nazwę: łąka (Creature, Critter) po klasie,
## las i bagno po grupach. `shoebill` = false: bez czapli (nasiona nie lądują pod nią).
func _is_creature(collider: Object, shoebill: bool) -> bool:
	return collider is Creature or collider is Critter or _in_group(collider, "hammer_cap") 		or _in_group(collider, "forest_creature") or (shoebill and _in_group(collider, "shoebill"))


func _in_group(obj: Object, group: StringName) -> bool:
	return obj is Node and (obj as Node).is_in_group(group)
