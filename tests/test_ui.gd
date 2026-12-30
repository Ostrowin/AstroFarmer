extends Node
## Okna bez własnych testów: menu główne (Continue tylko z zapisem, New Game przy zapisie wymaga
## drugiego kliknięcia, Settings, pełne przejście New Game -> baza) i okno warsztatu (karty receptur,
## stany Craft / Missing / Owned / plan, robienie przez przycisk, każda karta mieści się w oknie).
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_ui.tscn

const TEST_SAVE := "user://test_ui_save.json"
const MENU := preload("res://scenes/menu.tscn")

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_path = TEST_SAVE
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	await _test_workbench()
	await _test_menu()

	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	GameState.reset()
	GameState.save_path = GameState.SAVE_PATH
	if _failures == 0:
		print("TESTY OK")
	else:
		printerr("TESTY: %d błędów" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


# --- Warsztat ----------------------------------------------------------------

func _test_workbench() -> void:
	GameState.new_game(5)
	for id in GameState.resources.keys():
		GameState.resources[id] = 0
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := WorkbenchPanel.new()
	layer.add_child(panel)
	var crafted: Array = []
	panel.crafted.connect(func(id: StringName) -> void: crafted.append(id))
	panel.open()
	await _frames(2)
	_check(panel.visible, "warsztat się otwiera")
	_check(_cards(panel).size() == Recipes.LIST.size(), "karta dla każdej receptury (%d/%d)" % [_cards(panel).size(), Recipes.LIST.size()])

	# Każda karta w polu drzewka i bez nachodzenia na inne (inaczej nie da się jej kliknąć).
	var tree: Control = _cards(panel)[0].get_parent()
	var area := Rect2(Vector2.ZERO, tree.custom_minimum_size)
	var outside: Array = []
	var overlap: Array = []
	var rects := {}
	for recipe: Dictionary in Recipes.LIST:
		var card := _card(panel, recipe["name"])
		if card == null:
			continue
		var rect := Rect2(card.position, WorkbenchPanel.NODE_SIZE)
		if not area.encloses(rect):
			outside.append(recipe["id"])
		for other: StringName in rects:
			if (rects[other] as Rect2).intersects(rect):
				overlap.append("%s/%s" % [other, recipe["id"]])
		rects[recipe["id"]] = rect
	var unplaced := Recipes.LIST.filter(func(r: Dictionary) -> bool: return not WorkbenchPanel.LAYOUT.has(r["id"])).map(func(r: Dictionary) -> StringName: return r["id"])
	_check(unplaced.is_empty(), "każda receptura ma zaplanowane miejsce w drzewku (LAYOUT) %s" % [unplaced])
	_check(outside.is_empty(), "każda karta mieści się w oknie warsztatu %s" % [outside])
	var size := panel.get_combined_minimum_size()
	_check(size.x <= 1600 and size.y <= 900, "okno warsztatu mieści się na ekranie 1600×900 (%d×%d)" % [size.x, size.y])
	_check(overlap.is_empty(), "karty na siebie nie nachodzą %s" % [overlap])
	_check(WorkbenchPanel.ICONS.size() >= Recipes.LIST.size() and Recipes.LIST.all(func(r: Dictionary) -> bool: return NotebookTheme.icon(WorkbenchPanel.ICONS.get(r["id"], &"")) != null),
		"każda karta ma ikonę")

	# Bez materiałów: Missing, przycisk wyłączony, koszt na czerwono.
	var drone := _action(panel, "Watering Drone")
	_check(drone != null and drone.text == "Missing" and drone.disabled, "brak kryształów: Missing, przycisk wyłączony")
	var spore := _card(panel, "Spore Mask")
	_check(spore != null and _texts(spore).any(func(t: String) -> bool: return t.begins_with("Plan")), "bez projektu: karta mówi, skąd wziąć plan")

	# Z materiałami: Craft, kliknięcie robi przedmiot i odświeża okno.
	GameState.add_resource(&"crystal", 6)
	panel.open()
	await _frames(1)
	drone = _action(panel, "Watering Drone")
	_check(drone != null and drone.text == "Craft" and not drone.disabled, "z kryształami: Craft")
	drone.pressed.emit()
	await _frames(1)
	_check(crafted == [&"drone"] and GameState.get_resource(&"drone_dock") == 1 and GameState.get_resource(&"crystal") == 3, "Craft robi dok drona za 3 kryształy")
	_check(_texts(panel).any(func(t: String) -> bool: return t.contains("Watering Drone 1")), "magazyn pod drzewkiem odświeżony")

	# Ulepszenie raz: po zrobieniu Owned i wyłączone.
	var can := _action(panel, "Big Watering Can")
	_check(can != null and can.text == "Craft", "Duża konewka do zrobienia")
	can.pressed.emit()
	await _frames(1)
	can = _action(panel, "Big Watering Can")
	_check(GameState.has_upgrade(&"can_mk2") and GameState.water_capacity() == GameState.WATER_CAPACITY_UPGRADED, "ulepszenie działa: większa konewka")
	_check(can != null and can.text == "Owned" and can.disabled, "zrobione ulepszenie: Owned")
	panel.close()
	_check(not panel.visible, "Close zamyka okno")
	layer.queue_free()
	await _frames(1)


func _cards(panel: Control) -> Array:
	return panel.find_children("*", "PanelContainer", true, false).filter(func(c: Control) -> bool:
		return c.custom_minimum_size == WorkbenchPanel.NODE_SIZE and not c.is_queued_for_deletion())


func _card(panel: Control, title: String) -> Control:
	for card: Control in _cards(panel):
		if _texts(card).has(title):
			return card
	return null


func _action(panel: Control, title: String) -> Button:
	var card := _card(panel, title)
	if card == null:
		return null
	var buttons := card.find_children("*", "Button", true, false)
	return buttons[0] if not buttons.is_empty() else null


func _texts(root: Node) -> Array:
	return root.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return not l.is_queued_for_deletion()).map(func(l: Label) -> String: return l.text)


# --- Menu główne -------------------------------------------------------------

func _test_menu() -> void:
	# Bez zapisu: New Game jako główny przycisk, bez Continue.
	var menu := MENU.instantiate()
	add_child(menu)
	await _frames(2)
	_check(_button(menu, "Continue") == null and _button(menu, "New Game") != null, "bez zapisu: New Game, bez Continue")
	_check(_button(menu, "Settings") != null and _button(menu, "Quit") != null, "Settings i Quit")
	var settings := menu.find_children("*", "SettingsBox", true, false)
	_check(settings.size() == 1 and not (settings[0].get_parent() as Control).visible, "karta ustawień schowana")
	_button(menu, "Settings").pressed.emit()
	_check((settings[0].get_parent() as Control).visible, "Settings rozwija kartę ustawień")
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	menu._unhandled_input(esc)
	_check(not (settings[0].get_parent() as Control).visible, "Esc chowa kartę ustawień")
	await _check_menu_farm(menu)
	menu.queue_free()
	await _frames(2)
	_check(not CropLook.active, "po wyjściu z menu gra sama wybiera wygląd upraw")

	# Z zapisem: Continue, opis postępu, New Game pyta drugi raz.
	GameState.new_game(9)
	GameState.cycle = 4
	GameState.save_game()
	menu = MENU.instantiate()
	add_child(menu)
	await _frames(2)
	_check(_button(menu, "Continue") != null, "z zapisem: Continue")
	_check(_texts(menu).any(func(t: String) -> bool: return t.begins_with("Cycle 4")), "pod przyciskami cykl i baza danych z zapisu")
	var new_game := _button(menu, "New Game")
	new_game.pressed.emit()
	_check(new_game.text.begins_with("Erase save") and not LevelLoader.active() and GameState.cycle == 4, "New Game przy zapisie: najpierw pyta, nic nie kasuje")

	# Drugie kliknięcie: nowa gra, zapis, baza wczytana ekranem wczytywania.
	get_tree().current_scene = null  # zmiana sceny nie usunie testu
	new_game.pressed.emit()
	_check(GameState.cycle == 0 and GameState.world_seed != 9 and LevelLoader.active(), "drugie kliknięcie: nowa gra i wczytywanie bazy")
	await LevelLoader.wait()
	var base := get_tree().current_scene
	_check(base != null and base.scene_file_path == MainMenu.GAME_SCENE, "po New Game bieżącą sceną jest baza")
	_check(FileAccess.file_exists(TEST_SAVE) and GameState.get_resource(&"seed_voidberry") == GameState.STARTING_RESOURCES[&"seed_voidberry"], "nowa gra zapisana, wyposażenie startowe")
	if base:
		base.queue_free()
	menu.queue_free()
	await _frames(2)


## Za przyciskami zawsze stoi nowa farma nocą, a zapis gracza nic o niej nie wie.
func _check_menu_farm(menu: Node) -> void:
	var look := menu.get_node("FarmLook") as FarmLook
	_check(look.active and menu.has_node("Valley/FarmFlora") and menu.has_node("FarmLook/FarmNight") and not menu.has_node("Valley/TreeScatter"), "menu: nowa farma i nowa noc, choć gra ma jeszcze stary wygląd")
	_check((menu.get_node("Farm") as Farm).plant_count() == MainMenu.CROPS.size() and GameState.farm.is_empty() and GameState.structures.is_empty(), "menu: uprawy tylko na obrazku, zapis bez zmian")
	var limit := Time.get_ticks_msec() + 30000
	while menu.has_node("Curtain") and Time.get_ticks_msec() < limit:
		await get_tree().process_frame
	_check(look.has_grass() and not menu.has_node("Curtain"), "menu: gdy trawa stoi, zasłona znika")
	var camera := menu.get_viewport().get_camera_3d()
	# Cały obieg kamery: budynki zostają na ekranie i na prawo od przycisków, a obraz naprawdę płynie.
	# Liczone dla ekranu 1920 × 1080, bo test bez okna ma kwadratowy ekran 64 × 64.
	var half := tan(deg_to_rad(camera.fov * 0.5)) * 1920.0 / 1080.0
	var buttons := _button(menu, "New Game").get_global_rect().end.x / 1920.0
	var spots := {"chatka": Vector3(-8, 2, -3), "brama": Vector3(0, 2, -14), "rakieta": Vector3(-4, 3, 9.5)}
	var seen := {}
	for second in 400:
		menu.set("_time", float(second))
		menu.call("_move_camera")
		for spot: String in spots:
			var p: Vector3 = camera.global_transform.affine_inverse() * (spots[spot] as Vector3)
			var x := 0.5 + 0.5 * p.x / (-p.z * half)
			var span: Vector2 = seen.get(spot, Vector2(INF, -INF))
			seen[spot] = Vector2(minf(span.x, x), maxf(span.y, x))
	_check(seen.values().all(func(v: Vector2) -> bool: return v.x > buttons + 0.02 and v.y < 0.98), "menu: chatka, brama i rakieta nigdy nie wchodzą pod przyciski (%s, przyciski do %.2f)" % [seen, buttons])
	_check(seen["rakieta"].y - seen["rakieta"].x > 0.01, "menu: kamera płynie")


func _button(root: Node, text: String) -> Button:
	for b: Button in root.find_children("*", "Button", true, false):
		if b.text == text and not b.is_queued_for_deletion():
			return b
	return null


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		printerr("  FAIL ", label)
