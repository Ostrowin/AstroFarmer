class_name PlayerInteraction
extends Node
## Celowanie środkiem ekranu, pasek narzędzi (nasiona, konewka, nawóz, płot),
## podgląd sadzenia na siatce, podlewanie, zbiór, warsztat, baza danych i drzwi wyprawy.
## Obiekt, z którym można teraz coś zrobić, dostaje obwódkę (Outline).
## Teksty w grze: po angielsku i krótko.

signal prompt_changed(text: String, ok: bool)
signal hotbar_changed(index: int)
signal notify(text: String)
signal gate_used
signal workbench_used
signal codex_used

const RAY_LENGTH := 12.0
## Warstwy: 1 world + 3 plants.
const RAY_MASK := 1 | 4

## Pasek narzędzi. "seed" sadzi gatunek, "can" to konewka,
## "fertilizer" przyspiesza wzrost (albo Bone Meal), "fence" stawia słupek płotu, "dock" dok drona.
## "variants": ponowne naciśnięcie klawisza slotu przełącza na następny wariant, który jest w magazynie
## (nasiona spoza paska: Moonpetal, Glade Bloom, Cluster Shroom, Honeybell, Heater Bloom, Thermal Pepper; nawóz albo Bone Meal).
## W traktorze: nasiona z paska sadzi siewnik, LMB opuszcza/podnosi siewnik, E wysiada.
const SLOTS := [
	{"kind": "seed", "plant": &"voidberry"},
	{"kind": "seed", "plant": &"crystal_bloom"},
	{"kind": "seed", "plant": &"snapper"},
	{"kind": "seed", "plant": &"boomshroom"},
	{"kind": "seed", "plant": &"mistbloom", "variants": [&"mistbloom", &"moonpetal", &"glade_bloom", &"cluster_shroom", &"honeybell",
		&"heater_bloom", &"thermal_pepper", &"snowglass_lily"]},
	{"kind": "can"},
	{"kind": "fertilizer", "variants": [&"fertilizer", &"bone_meal"]},
	{"kind": "fence"},
	{"kind": "dock"},
	{"kind": "log", "variants": [&"mushroom_log", &"rice_paddy", &"resonance_harp", &"cryo_pylon"]},
]

var farm: Farm
var selected := 0
## Wybrany wariant slotu: indeks slotu -> indeks w "variants".
var _variant := {}

var _target := {}
var _ghost: Node3D
var _grid: MeshInstance3D
var _grid_cell := Vector2i(999999, 999999)
var _ghost_ok: StandardMaterial3D
var _ghost_bad: StandardMaterial3D
var _last_prompt := ""
var _outline := Outline.Tracker.new()

@onready var _player: Player = get_parent()


func _ready() -> void:
	_build_ghost()


func _physics_process(_delta: float) -> void:
	if _player.vehicle is Tractor:
		_update_driving(_player.vehicle as Tractor)
		return
	_update_target()


func _unhandled_input(event: InputEvent) -> void:
	if not _player.is_mouse_captured() or not _player.input_enabled:
		return
	for i in SLOTS.size():
		if event.is_action_pressed("slot_%d" % (i + 1)):
			if i == selected:
				cycle_variant(i)
			else:
				select_slot(i)
			return
	if event.is_action_pressed("hotbar_next"):
		select_slot((selected + 1) % SLOTS.size())
	elif event.is_action_pressed("hotbar_prev"):
		select_slot((selected - 1 + SLOTS.size()) % SLOTS.size())
	elif _player.vehicle is Tractor:
		var tractor := _player.vehicle as Tractor
		if event.is_action_pressed("use_tool"):
			tractor.toggle_seeder()
		elif event.is_action_pressed("interact"):
			tractor.exit()
		elif event.is_action_pressed("music_up", true):
			tractor.change_volume(1)
		elif event.is_action_pressed("music_down", true):
			tractor.change_volume(-1)
	elif event.is_action_pressed("use_tool"):
		_use_tool()
	elif event.is_action_pressed("interact"):
		_interact()


func select_slot(index: int) -> void:
	selected = index
	hotbar_changed.emit(selected)


## Następny wariant slotu, który jest w magazynie (pierwszy wariant zawsze dostępny). Zwraca, czy się zmienił.
func cycle_variant(index: int) -> bool:
	var variants: Array = SLOTS[index].get("variants", [])
	if variants.size() < 2:
		return false
	var current := int(_variant.get(index, 0))
	for step in range(1, variants.size() + 1):
		var k := (current + step) % variants.size()
		if k == 0 or GameState.get_resource(_variant_item(index, variants[k])) > 0:
			if k == current:
				return false
			_variant[index] = k
			hotbar_changed.emit(selected)
			return true
	return false


## Wartość slotu: gatunek (nasiona) albo przedmiot (nawóz) z uwzględnieniem wariantu.
func slot_value(index: int) -> StringName:
	var slot: Dictionary = SLOTS[index]
	var variants: Array = slot.get("variants", [])
	if not variants.is_empty():
		return variants[int(_variant.get(index, 0)) % variants.size()]
	return slot.get("plant", &"")


func _slot_plant(index: int) -> PlantData:
	return PlantCatalog.get_plant(slot_value(index))


func _variant_item(index: int, value: StringName) -> StringName:
	if SLOTS[index]["kind"] == "seed":
		return PlantCatalog.get_plant(value).seed_item()
	return value


# --- Opisy slotów dla HUD ----------------------------------------------------

func slot_count() -> int:
	return SLOTS.size()


func slot_title(index: int) -> String:
	var slot: Dictionary = SLOTS[index]
	match slot["kind"]:
		"seed":
			return _slot_plant(index).display_name
		"fertilizer":
			return PlantCatalog.item_name(slot_value(index))
		"fence":
			return "Fence"
		"dock":
			return "Drone"
		"log":
			return PlantCatalog.item_name(slot_value(index))
	return "Can"


func slot_detail(index: int) -> String:
	var slot: Dictionary = SLOTS[index]
	match slot["kind"]:
		"seed":
			return "×%d" % GameState.get_resource(_slot_plant(index).seed_item())
		"fertilizer":
			return "×%d" % GameState.get_resource(slot_value(index))
		"fence":
			return "×%d" % GameState.get_resource(&"fence_post")
		"dock":
			return "×%d" % GameState.get_resource(&"drone_dock")
		"log":
			return "×%d" % GameState.get_resource(slot_value(index))
	return "%d/%d" % [GameState.get_resource(&"water"), GameState.water_capacity()]


## Id przedmiotu do ikony slotu (pusty = kółko w kolorze slotu).
func slot_icon(index: int) -> StringName:
	var slot: Dictionary = SLOTS[index]
	match slot["kind"]:
		"seed":
			return _slot_plant(index).seed_item()
		"fertilizer":
			return slot_value(index)
		"fence":
			return &"fence_post"
		"dock":
			return &"drone_dock"
		"log":
			return slot_value(index)
	return &""


func slot_color(index: int) -> Color:
	var slot: Dictionary = SLOTS[index]
	match slot["kind"]:
		"seed":
			return _slot_plant(index).accent_color
		"fertilizer":
			return Color(0.92, 0.9, 0.82) if slot_value(index) == &"bone_meal" else RaidMarks.FERTILIZER_COLOR.lightened(0.3)
		"fence":
			return FencePost.WOOD
		"dock":
			return Color(1.0, 0.55, 0.15)
	if slot["kind"] == "log":
		match slot_value(index):
			&"rice_paddy":
				return Color(0.45, 0.6, 0.3)
			&"resonance_harp":
				return Color(1.0, 0.72, 0.82)
			&"cryo_pylon":
				return Color(0.55, 0.9, 1.0)
		return Color(0.55, 0.4, 0.28)
	return Color(0.35, 0.7, 1.0)


# --- Celowanie ---------------------------------------------------------------

func _update_target() -> void:
	if farm == null:
		return
	var camera := _player.camera
	var origin := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(origin, origin - camera.global_basis.z * RAY_LENGTH, RAY_MASK, [_player.get_rid()])
	_target = _player.get_world_3d().direct_space_state.intersect_ray(query)
	_ghost.visible = false
	_grid.visible = false
	var highlight: Node = null

	var collider: Object = _target.get("collider")
	# Celownik na ziemi pod rośliną / słupkiem = celowanie w nią (łatwiej trafić).
	if collider is Node and (collider as Node).is_in_group("soil") and _target.has("position"):
		var occupant := farm.occupant(Farm.cell_of(_target["position"]))
		if occupant:
			collider = occupant
			_target["collider"] = occupant
	var slot: Dictionary = SLOTS[selected]
	if collider is Plant:
		var plant := collider as Plant
		var plant_name := plant.display_name()
		if not _in_reach(plant.global_position):
			_set_prompt(plant_name, true)
		elif plant.is_ripe():
			_set_prompt("[E] Harvest", true)
			highlight = plant
		elif slot["kind"] == "can" and plant.is_thirsty() and plant.needs_sprout_item():
			if GameState.get_resource(plant.data.sprout_item) > 0:
				_set_prompt("[LMB] Water (Misty Water)", true)
				highlight = plant
			else:
				_set_prompt("Needs Misty Water", false)
		elif slot["kind"] == "can" and plant.is_thirsty():
			if GameState.get_resource(&"water") > 0:
				_set_prompt("[LMB] Water", true)
				highlight = plant
			else:
				_set_prompt("Can is empty", false)
		elif slot["kind"] == "fertilizer" and slot_value(selected) == &"bone_meal" and not plant.needs_sprout_item():
			if plant.bone_fed:
				_set_prompt(plant.status_text(), true)
			elif GameState.get_resource(&"bone_meal") > 0:
				_set_prompt("[LMB] Bone Meal", true)
				highlight = plant
			else:
				_set_prompt("No Bone Meal", false)
		elif slot["kind"] == "fertilizer" and not plant.needs_sprout_item():
			if GameState.get_resource(&"fertilizer") > 0:
				_set_prompt("[LMB] Fertilize", true)
				highlight = plant
			else:
				_set_prompt("No fertilizer", false)
		else:
			_set_prompt(plant.status_text(), true)
		_outline.set_target(highlight)
		return
	if collider is Tractor:
		var tractor := collider as Tractor
		if _in_reach(_target["position"]) and tractor.can_enter(_player):
			_set_prompt("[E] Drive", true)
			highlight = tractor
		else:
			_set_prompt("", true)
		_outline.set_target(highlight)
		return
	if collider is MushroomLog:
		var log := collider as MushroomLog
		if _in_reach(log.global_position):
			_set_prompt("[E] Harvest mushrooms" if log.mushrooms > 0 else "[E] Take log", true)
			highlight = log
		else:
			_set_prompt(log.get_status(), true)
		_outline.set_target(highlight)
		return
	if collider is ResonanceHarp:
		var harp := collider as ResonanceHarp
		_set_prompt("%s · [E] Take %s" % [harp.get_status(), harp.take_label()] if _in_reach(harp.global_position) else harp.get_status(), true)
		_outline.set_target(harp if _in_reach(harp.global_position) else null)
		return
	if collider is RicePaddy:
		var paddy := collider as RicePaddy
		if _in_reach(paddy.global_position):
			_set_prompt("[E] Harvest rice" if paddy.is_ripe() else "%s · [E] Take paddy" % paddy.get_status(), true)
			highlight = paddy
		else:
			_set_prompt(paddy.get_status(), true)
		_outline.set_target(highlight)
		return
	if collider is DroneDock:
		var dock := collider as DroneDock
		if _in_reach(dock.global_position):
			_set_prompt("[E] Take drone", true)
			highlight = dock
		else:
			_set_prompt(dock.get_status(), true)
		_outline.set_target(highlight)
		return
	if collider is FencePost:
		var post := collider as FencePost
		if _in_reach(post.global_position):
			_set_prompt("[E] Take post", true)
			highlight = post
		else:
			_set_prompt("", true)
		_outline.set_target(highlight)
		return
	for group in ["codex", "workbench", "gate"]:
		if collider is Node and (collider as Node).is_in_group(group):
			var reach: float = {"codex": 4.5, "workbench": 4.0, "gate": 5.0}[group]
			if _in_reach(_target["position"], reach):
				_set_prompt({"codex": "[E] Database", "workbench": "[E] Workbench", "gate": "[E] Expedition"}[group], true)
				highlight = collider as Node
			else:
				_set_prompt("", true)
			_outline.set_target(highlight)
			return
	if collider is Node and (collider as Node).is_in_group("water") and slot["kind"] == "can":
		if _in_reach(_target["position"]) and GameState.get_resource(&"water") < GameState.water_capacity():
			_set_prompt("[LMB] Fill can", true)
			highlight = collider as Node
		else:
			_set_prompt("", true)
		_outline.set_target(highlight)
		return
	_outline.set_target(null)
	if slot["kind"] == "seed" and collider != null:
		var data := _slot_plant(selected)
		var problem := farm.placement_problem(data, _target["position"], _target["normal"], collider, _player.global_position)
		_show_ghost(_target["position"], problem == "")
		_set_prompt("[LMB] Plant" if problem == "" else problem, problem == "")
		return
	if slot["kind"] == "fence" and collider != null:
		var problem := farm.post_problem(_target["position"], _target["normal"], collider, _player.global_position)
		_show_ghost(_target["position"], problem == "")
		_set_prompt("[LMB] Place post" if problem == "" else problem, problem == "")
		return
	if slot["kind"] == "log" and collider != null and slot_value(selected) in [&"resonance_harp", &"cryo_pylon"]:
		var problem := farm.harp_problem(_target["position"], _target["normal"], collider, _player.global_position, slot_value(selected))
		_show_ghost(_target["position"], problem == "")
		_set_prompt(("[LMB] Place pylon" if slot_value(selected) == &"cryo_pylon" else "[LMB] Place harp") if problem == "" else problem, problem == "")
		return
	if slot["kind"] == "log" and collider != null and slot_value(selected) == &"rice_paddy":
		var problem := farm.paddy_problem(_target["position"], _target["normal"], collider, _player.global_position)
		_show_ghost(_target["position"], problem == "")
		_set_prompt("[LMB] Place paddy" if problem == "" else problem, problem == "")
		return
	if slot["kind"] == "log" and collider != null:
		var problem := farm.log_problem(_target["position"], _target["normal"], collider, _player.global_position)
		_show_ghost(_target["position"], problem == "")
		_set_prompt("[LMB] Place log" if problem == "" else problem, problem == "")
		return
	if slot["kind"] == "dock" and collider != null:
		var problem := farm.dock_problem(_target["position"], _target["normal"], collider, _player.global_position)
		_show_ghost(_target["position"], problem == "")
		_set_prompt("[LMB] Place drone" if problem == "" else problem, problem == "")
		return
	_set_prompt("", true)


## W traktorze: siewnik sadzi gatunek z wybranego slotu (inny slot = tylko zbiera).
func _update_driving(tractor: Tractor) -> void:
	_ghost.visible = false
	_grid.visible = false
	_outline.set_target(null)
	var slot: Dictionary = SLOTS[selected]
	tractor.seed_plant = slot_value(selected) if slot["kind"] == "seed" else &""
	var action := "[LMB] Raise seeder" if tractor.seeder_down else "[LMB] Lower seeder"
	_set_prompt("%s · [E] Get off · [+/-] Music" % action, true)


## Podgląd na siatce: zielone/czerwone pole + kratki dookoła.
func _show_ghost(point: Vector3, ok: bool) -> void:
	var snapped := Farm.snap(point)
	_ghost.visible = true
	_ghost.global_position = snapped
	_set_ghost_ok(ok)
	_grid.visible = true
	var cell := Farm.cell_of(point)
	if cell != _grid_cell:
		_grid_cell = cell
		_rebuild_grid(cell, point.y)


func _rebuild_grid(center: Vector2i, y: float) -> void:
	const RADIUS := 3
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	var lo := Farm.cell_center(center - Vector2i(RADIUS, RADIUS)) - Vector3(Farm.CELL, 0, Farm.CELL) * 0.5
	var size := (RADIUS * 2 + 1) * Farm.CELL
	var h := y + 0.03
	for i in RADIUS * 2 + 2:
		var offset := i * Farm.CELL
		mesh.surface_add_vertex(Vector3(lo.x + offset, h, lo.z))
		mesh.surface_add_vertex(Vector3(lo.x + offset, h, lo.z + size))
		mesh.surface_add_vertex(Vector3(lo.x, h, lo.z + offset))
		mesh.surface_add_vertex(Vector3(lo.x + size, h, lo.z + offset))
	mesh.surface_end()
	_grid.mesh = mesh


func _in_reach(point: Vector3, reach := Farm.REACH) -> bool:
	var from := _player.global_position
	return Vector2(point.x - from.x, point.z - from.z).length() <= reach


# --- Akcje -------------------------------------------------------------------

func _use_tool() -> void:
	var collider: Object = _target.get("collider")
	var slot: Dictionary = SLOTS[selected]
	if slot["kind"] == "seed":
		if collider == null or collider is Plant:
			return
		var data := _slot_plant(selected)
		var point: Vector3 = _target["position"]
		var problem := farm.placement_problem(data, point, _target["normal"], collider, _player.global_position)
		if problem != "":
			Sfx.play(&"deny")
			return
		farm.plant_seed(data, point)
		Sfx.play(&"plant", point)
		Effects.burst(farm, point + Vector3(0, 0.1, 0), Color(0.55, 0.42, 0.3), 10)
		return
	if slot["kind"] == "fence":
		if collider == null or collider is Plant or collider is FencePost:
			return
		if farm.post_problem(_target["position"], _target["normal"], collider, _player.global_position) != "":
			Sfx.play(&"deny")
			return
		farm.place_post(_target["position"])
		Sfx.play(&"craft", _target["position"])
		Effects.burst(farm, _target["position"] + Vector3(0, 0.1, 0), FencePost.WOOD, 10)
		return
	if slot["kind"] == "log" and slot_value(selected) in [&"resonance_harp", &"cryo_pylon"]:
		if collider == null or collider is Plant or collider is FencePost or collider is DroneDock or collider is MushroomLog \
				or collider is RicePaddy or collider is ResonanceHarp:
			return
		if farm.harp_problem(_target["position"], _target["normal"], collider, _player.global_position, slot_value(selected)) != "":
			Sfx.play(&"deny")
			return
		farm.place_harp(_target["position"], slot_value(selected))
		Sfx.play(&"chime", _target["position"])
		Effects.burst(farm, _target["position"] + Vector3(0, 0.6, 0), Color(1.0, 0.75, 0.85), 14)
		return
	if slot["kind"] == "log" and slot_value(selected) == &"rice_paddy":
		if collider == null or collider is Plant or collider is FencePost or collider is DroneDock or collider is MushroomLog or collider is RicePaddy:
			return
		if farm.paddy_problem(_target["position"], _target["normal"], collider, _player.global_position) != "":
			Sfx.play(&"deny")
			return
		farm.place_paddy(_target["position"])
		Sfx.play(&"water", _target["position"])
		Effects.burst(farm, _target["position"] + Vector3(0, 0.2, 0), Color(0.35, 0.5, 0.3), 12)
		return
	if slot["kind"] == "log":
		if collider == null or collider is Plant or collider is FencePost or collider is DroneDock or collider is MushroomLog or collider is RicePaddy:
			return
		if farm.log_problem(_target["position"], _target["normal"], collider, _player.global_position) != "":
			Sfx.play(&"deny")
			return
		farm.place_log(_target["position"])
		Sfx.play(&"craft", _target["position"])
		Effects.burst(farm, _target["position"] + Vector3(0, 0.2, 0), Color(0.45, 0.32, 0.22), 10)
		return
	if slot["kind"] == "dock":
		if collider == null or collider is Plant or collider is FencePost or collider is DroneDock:
			return
		if farm.dock_problem(_target["position"], _target["normal"], collider, _player.global_position) != "":
			Sfx.play(&"deny")
			return
		farm.place_dock(_target["position"])
		Sfx.play(&"craft", _target["position"])
		Effects.burst(farm, _target["position"] + Vector3(0, 0.1, 0), Color(1.0, 0.55, 0.15), 10)
		return
	if slot["kind"] == "fertilizer":
		if not (collider is Plant) or not _in_reach((collider as Plant).global_position):
			return
		var target := collider as Plant
		if target.is_ripe():
			return
		if slot_value(selected) == &"bone_meal":
			if not farm.bone_meal(target):
				Sfx.play(&"deny")
				return
			Sfx.play(&"plant", target.global_position)
			Effects.burst(farm, target.global_position + Vector3(0, 0.2, 0), Color(0.92, 0.9, 0.82), 18)
			return
		if not farm.fertilize(target):
			Sfx.play(&"deny")
			return
		Sfx.play(&"plant", target.global_position)
		Effects.burst(farm, target.global_position + Vector3(0, 0.3, 0), RaidMarks.FERTILIZER_COLOR.lightened(0.3), 16)
		return

	# Konewka
	if collider is Plant:
		var plant := collider as Plant
		if not _in_reach(plant.global_position) or not plant.is_thirsty():
			return
		if farm.water_plant(plant) != "":
			Sfx.play(&"deny")
			return
		Sfx.play(&"water", plant.global_position)
		Effects.burst(farm, plant.global_position + Vector3(0, 0.6, 0), Color(0.35, 0.7, 1.0), 14)
	elif collider is Node and (collider as Node).is_in_group("water") and _in_reach(_target["position"]):
		var missing := GameState.water_capacity() - GameState.get_resource(&"water")
		if missing > 0:
			GameState.add_resource(&"water", missing)
			Sfx.play(&"fill", _target["position"])


func _interact() -> void:
	var collider: Object = _target.get("collider")
	if collider is Plant:
		var plant := collider as Plant
		if not plant.is_ripe() or not _in_reach(plant.global_position):
			return
		var pos := plant.global_position
		var color := plant.data.accent_color
		var gained := farm.harvest(plant)
		Sfx.play(&"harvest", pos)
		Effects.burst(farm, pos + Vector3(0, 0.5, 0), color)
		var delay := 0.0
		for item in gained:
			for i in mini(gained[item], 4):
				Effects.fly_to(farm, pos + Vector3(0, 0.5, 0), _player, color, delay)
				delay += 0.06
		notify.emit(_describe_gain(gained))
	elif collider is FencePost and _in_reach((collider as FencePost).global_position):
		farm.remove_post(collider as FencePost)
		Sfx.play(&"pickup", _player.global_position)
	elif collider is MushroomLog and _in_reach((collider as MushroomLog).global_position):
		var got := farm.use_log(collider as MushroomLog)
		if got > 0:
			Sfx.play(&"harvest", _player.global_position)
			notify.emit("+%d Mushroom" % got)
		else:
			Sfx.play(&"pickup", _player.global_position)
	elif collider is ResonanceHarp and _in_reach((collider as ResonanceHarp).global_position):
		farm.take_harp(collider as ResonanceHarp)
		Sfx.play(&"pickup", _player.global_position)
	elif collider is RicePaddy and _in_reach((collider as RicePaddy).global_position):
		var got := farm.use_paddy(collider as RicePaddy)
		if got > 0:
			Sfx.play(&"harvest", _player.global_position)
			notify.emit("+%d Rice" % got)
		else:
			Sfx.play(&"pickup", _player.global_position)
	elif collider is DroneDock and _in_reach((collider as DroneDock).global_position):
		farm.remove_dock(collider as DroneDock)
		Sfx.play(&"pickup", _player.global_position)
	elif collider is Tractor and _in_reach(_target["position"]):
		(collider as Tractor).enter(_player)
	elif collider is Node and (collider as Node).is_in_group("workbench") and _in_reach(_target["position"], 4.0):
		workbench_used.emit()
	elif collider is Node and (collider as Node).is_in_group("codex") and _in_reach(_target["position"], 4.5):
		codex_used.emit()
	elif collider is Node and (collider as Node).is_in_group("gate") and _in_reach(_target["position"], 5.0):
		gate_used.emit()


static func describe_gain(gained: Dictionary) -> String:
	return _describe_gain(gained)


static func _describe_gain(gained: Dictionary) -> String:
	var parts: Array[String] = []
	for item in gained:
		parts.append("+%d %s" % [gained[item], PlantCatalog.item_name(item)])
	return ", ".join(parts)


# --- Podgląd sadzenia --------------------------------------------------------

func _build_ghost() -> void:
	_ghost_ok = _ghost_material(Color(0.4, 1.0, 0.5, 0.45))
	_ghost_bad = _ghost_material(Color(1.0, 0.35, 0.3, 0.45))
	_ghost = Node3D.new()
	_ghost.top_level = true
	var tile := MeshInstance3D.new()
	var tile_mesh := BoxMesh.new()
	tile_mesh.size = Vector3(Farm.CELL * 0.94, 0.03, Farm.CELL * 0.94)
	tile.mesh = tile_mesh
	tile.position.y = 0.02
	_ghost.add_child(tile)
	var sprout := MeshInstance3D.new()
	var sprout_mesh := CylinderMesh.new()
	sprout_mesh.top_radius = 0.0
	sprout_mesh.bottom_radius = 0.08
	sprout_mesh.height = 0.35
	sprout_mesh.radial_segments = 5
	sprout.mesh = sprout_mesh
	sprout.position.y = 0.2
	_ghost.add_child(sprout)
	add_child(_ghost)
	_set_ghost_ok(true)
	_grid = MeshInstance3D.new()
	_grid.top_level = true
	var grid_material := StandardMaterial3D.new()
	grid_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	grid_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grid_material.albedo_color = Color(1, 1, 1, 0.35)
	_grid.material_override = grid_material
	add_child(_grid)


func _ghost_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	return mat


func _set_ghost_ok(ok: bool) -> void:
	for child in _ghost.get_children():
		(child as MeshInstance3D).material_override = _ghost_ok if ok else _ghost_bad


func _set_prompt(text: String, ok: bool) -> void:
	var key := "%s|%s" % [text, ok]
	if key == _last_prompt:
		return
	_last_prompt = key
	prompt_changed.emit(text, ok)
