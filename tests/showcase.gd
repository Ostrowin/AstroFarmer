extends Node
## Podgląd wszystkich roślin we wszystkich etapach, do oceny wyglądu.
## Uruchom:  Godot_v4.7.2-stable_win64.exe --path . res://tests/showcase.tscn
## Używa osobnego pliku zapisu, więc nie rusza Twojej gry.
## Zrzut jednej uprawy (etapy 0-2 i dojrzała z Bone Meal, w dzień i nocą):
##   Godot_v4.7.2-stable_win64.exe --path . --windowed --resolution 1600x900 res://tests/showcase.tscn -- shot=honeybell
## Wynik: art/source/sketches/crop_<id>_day.png i crop_<id>_night.png

const SHOWCASE_SAVE := "user://showcase_save.json"


func _enter_tree() -> void:
	# Przed _ready sceny Main, żeby ta wczytała pusty, osobny zapis.
	GameState.save_path = SHOWCASE_SAVE
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SHOWCASE_SAVE))


func _ready() -> void:
	await get_tree().process_frame
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			await _crop_shot(StringName(arg.trim_prefix("shot=")))
			return
	var entries: Array = []
	var row := 0
	for id in PlantCatalog.all_ids():
		var data := PlantCatalog.get_plant(id)
		for stage in data.stages:
			entries.append({
				"id": String(id),
				"x": -1.8 + stage * 1.8, "y": 0.0, "z": 1.5 - row * 2.0,
				"stage": stage, "progress": 0, "watered": stage == 1,
			})
		row += 1
	GameState.farm = entries
	$Main/Farm.load_from_state()
	# Drapieżnik (śpi, bo nie ma wyprawy) i znajdźki z wypraw.
	var creature := Creature.new()
	creature.position = Vector3(4.6, 0.3, -1.5)
	$Main.add_child(creature)
	var kinds := [
		{"kind": "seed", "color": Color(0.62, 0.3, 0.95)},
		{"kind": "crystal", "color": Color(0.45, 0.95, 1.0)},
		{"kind": "sample", "color": Color(0.85, 1.0, 0.4)},
		{"kind": "artifact", "color": Color(1.0, 0.8, 0.3), "buff": {"name": "Turbo-buty"}},
	]
	for i in kinds.size():
		var pickup := Pickup.new()
		pickup.setup(kinds[i])
		pickup.position = Vector3(-3.4, 0, 1.2 - i * 1.1)
		$Main.add_child(pickup)
	var player := $Main/Player as Node3D
	player.global_position = Vector3(0, 0, 5.5)
	# Kamera z bliska na rośliny (Tab przełącza na kamerę gracza).
	_close_up = Camera3D.new()
	add_child(_close_up)
	_close_up.look_at_from_position(Vector3(0.6, 3.4, 5.0), Vector3(0.4, 0.3, -1.6))
	_close_up.current = true


var _close_up: Camera3D


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_TAB and _close_up:
		if _close_up.current:
			($Main/Player as Player).camera.current = true
		else:
			_close_up.current = true


## Zrzut uprawy: rząd etapów z bliska, w dzień i nocą (dojrzałe świecące uprawy widać po zmroku).
func _crop_shot(id: StringName) -> void:
	if id == &"rice_paddy":  # budowla, nie roślina: trzy poletka w trzech etapach
		GameState.farm = []
		GameState.structures = []
		for stage in 3:
			GameState.structures.append({"id": "rice_paddy", "x": -1.5 + stage * 2.0, "y": 0.0, "z": 1.5, "stage": stage})
	else:
		var data := PlantCatalog.get_plant(id)
		var entries: Array = []
		for stage in data.stages:
			entries.append({"id": String(id), "x": -1.5 + stage * 1.5, "y": 0.0, "z": 1.5, "stage": stage, "progress": 0, "watered": true})
		entries.append({"id": String(id), "x": 3.0, "y": 0.0, "z": 1.5, "stage": data.last_stage() - 1, "progress": 0, "watered": true, "bone_fed": true})
		GameState.farm = entries
	$Main/Farm.load_from_state()
	($Main/Player as Node3D).global_position = Vector3(0, 0, 6.5)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 42.0
	cam.look_at_from_position(Vector3(0.75, 2.1, 6.2), Vector3(0.75, 0.3, 1.5))
	cam.current = true
	for layer in $Main.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	var dn := $Main.get("day_night") as DayNight
	for pair in [["day", 0.45], ["night", 0.93]]:
		GameState.time_of_day = pair[1]
		if dn:
			dn.drive_clock = false
			dn.apply(pair[1])
		for i in 90:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path("res://art/source/sketches/crop_%s_%s.png" % [id, pair[0]]))
		print("shot crop_%s_%s" % [id, pair[0]])
	get_tree().quit()
