class_name MainMenu
extends Node3D
## Ekran startowy: farma nocą w nowym wyglądzie (kadr A z farm_look_13b_night.jpg, kamera powoli płynie), logo i przyciski
## Continue / New Game / Settings / Quit w stylu Field Notebook.
## Settings rozwija obok kartę z głośnością i pełnym ekranem (SettingsBox).

const GAME_SCENE := "res://scenes/main.tscn"
const HOUR := 0.93  # pora na zegarze GameState: noc z księżycem nad muszlą
const CAMERA_AT := Vector3(-12.6, 1.8, 16.6)
const CAMERA_TO := Vector3(-3.6, 5.0, -6.0)
const CAMERA_FOV := 58.0
const DRIFT_SECONDS := 40.0
const FADE := 0.7
## Ciepłe światło od chatki na brzegu rakiety.
const HUT_GLOW := Vector3(-8.0, 2.6, 7.4)
const CROPS := [[Vector2i(1, -5), &"voidberry"], [Vector2i(3, -7), &"honeybell"], [Vector2i(2, -9), &"moonpetal"], [Vector2i(5, -6), &"crystal_bloom"], [Vector2i(6, -9), &"voidberry"],
	[Vector2i(4, -10), &"mistbloom"], [Vector2i(7, -4), &"thermal_pepper"], [Vector2i(4, -3), &"glade_bloom"], [Vector2i(2, -2), &"snowglass_lily"], [Vector2i(6, -1), &"moonpetal"], [Vector2i(1, -11), &"heater_bloom"]]
## „Star Rodeo”: orkiestra i country, skomponowane w SoundCraft (tools/audio/star_rodeo.py).
const MUSIC := "res://audio/music/star_rodeo.ogg"

var _camera: Camera3D
var _farm_look: FarmLook
var _curtain: ColorRect
var _time := 0.0
var _confirm_new := false
var _new_button: Button
var _settings_card: PanelContainer


func _ready() -> void:
	# Tło: farma nocą. Zegar stoi w miejscu, gra jeszcze nie ruszyła.
	var main := (load(GAME_SCENE) as PackedScene).instantiate()
	for name in ["WorldEnvironment", "Sun"]:
		var node := main.get_node(name)
		node.owner = null
		main.remove_child(node)
		add_child(node)
	main.free()
	var we := get_node("WorldEnvironment") as WorldEnvironment
	we.environment = we.environment.duplicate(true)
	var valley := (load("res://scenes/levels/valley.tscn") as PackedScene).instantiate() as Node3D
	# Starej przyrody menu nigdy nie pokazuje, a jej rozsiewanie wydłużałoby start gry.
	for part: String in FarmLook.OLD_NATURE:
		valley.get_node(part).free()
	add_child(valley)
	# Stan z zapisu (do opisu pod przyciskami); gra i tak wczyta go jeszcze raz po starcie.
	GameState.load_game()
	GameState.time_of_day = HOUR
	_camera = Camera3D.new()
	_camera.far = 400
	_camera.fov = CAMERA_FOV
	add_child(_camera)
	_camera.current = true
	_move_camera()
	_build_farm(valley, we.environment)
	Sfx.set_ambience(&"valley")
	Sfx.play_music(MUSIC, -9.0)
	_build_curtain()
	_build_ui()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	_time += delta
	_move_camera()
	if _curtain and _farm_look.has_grass():
		_curtain.color.a -= delta / FADE
		if _curtain.color.a <= 0.0:
			_curtain.get_parent().queue_free()
			_curtain = null


## Kamera powoli płynie w bok i lekko w górę, tak żeby rakieta, chatka i brama nie wchodziły pod przyciski.
func _move_camera() -> void:
	var a := _time * TAU / DRIFT_SECONDS
	var side := 0.5 - 0.5 * cos(a)  # tylko w prawo od kadru: z lewej skała zasłania warsztat
	var offset := Vector3(side * 0.8, sin(a * 0.7) * 0.14, sin(a * 0.5) * 0.3)
	_camera.look_at_from_position(CAMERA_AT + offset, CAMERA_TO + Vector3(side * 0.4, 0, 0))


## Menu zawsze pokazuje nowy wygląd farmy, także zanim gra włączy go na stałe (LandLook.ACCEPTED).
## Uprawy są tu tylko obrazem: zapis gracza się nie zmienia.
func _build_farm(valley: Node3D, env: Environment) -> void:
	var farm := Farm.new()
	farm.name = "Farm"
	add_child(farm)
	for crop: Array in CROPS:
		farm.show_plant(crop[1], crop[0])
	var day_night := DayNight.new()
	day_night.name = "DayNight"
	day_night.drive_clock = false
	add_child(day_night)
	day_night.setup(env, get_node("Sun") as DirectionalLight3D)
	day_night.set_look_new(true)
	_farm_look = FarmLook.new()
	_farm_look.name = "FarmLook"
	add_child(_farm_look)
	_farm_look.grass_view = _in_view
	_farm_look.setup(valley, farm, day_night)
	var glow := OmniLight3D.new()
	glow.name = "HutGlow"
	glow.light_color = Color(1.0, 0.62, 0.28)
	glow.light_energy = 1.15
	glow.omni_range = 8.5
	glow.position = HUT_GLOW
	add_child(glow)


## Wszystko, co kamera może zobaczyć w czasie płynięcia, z zapasem na szeroki ekran.
func _in_view(at: Vector2) -> bool:
	var from := Vector2(CAMERA_AT.x, CAMERA_AT.z)
	var way := at - from
	return way.length() < 5.0 or absf(way.angle_to(Vector2(CAMERA_TO.x, CAMERA_TO.z) - from)) < deg_to_rad(62.0)


## Trawa powstaje chwilę po starcie, więc do tego czasu tło za przyciskami jest ciemne, a potem się odsłania.
func _build_curtain() -> void:
	var layer := CanvasLayer.new()
	layer.name = "Curtain"
	layer.layer = 0
	add_child(layer)
	_curtain = ColorRect.new()
	_curtain.color = LevelLoader.BG
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_curtain)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "Ui"
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = NotebookTheme.theme()
	layer.add_child(root)

	var box := VBoxContainer.new()
	box.anchor_top = 0.5
	box.anchor_bottom = 0.5
	box.offset_left = 90
	box.offset_top = -230
	box.add_theme_constant_override("separation", 14)
	root.add_child(box)

	var title := VBoxContainer.new()
	title.add_theme_constant_override("separation", -18)
	box.add_child(title)
	title.add_child(_title_label("ASTRO", Color.WHITE))
	title.add_child(_title_label("FARMER", NotebookTheme.ACCENT))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 18)
	box.add_child(spacer)

	var has_save := FileAccess.file_exists(GameState.save_path)
	if has_save:
		box.add_child(_button("Continue", _continue, true))
	_new_button = _button("New Game", _new_game, not has_save)
	box.add_child(_new_button)
	box.add_child(_button("Settings", _toggle_settings, false))
	box.add_child(_button("Quit", func() -> void: get_tree().quit(), false))

	if has_save:
		var info := Label.new()
		info.text = "Cycle %d  ·  Database %d%%" % [GameState.cycle, Codex.completion(GameState.research, GameState.max_level(), GameState.forest_unlocked(), GameState.marsh_unlocked(), GameState.peaks_unlocked())]
		info.label_settings = NotebookTheme.world_label_settings(16)
		box.add_child(info)

	_settings_card = PanelContainer.new()
	_settings_card.add_theme_stylebox_override("panel", NotebookTheme.card(NotebookTheme.PANEL, NotebookTheme.BORDER, 3, 0.96, 16))
	_settings_card.anchor_top = 0.5
	_settings_card.anchor_bottom = 0.5
	_settings_card.offset_left = 460
	_settings_card.offset_top = -40
	_settings_card.custom_minimum_size = Vector2(440, 0)
	_settings_card.add_child(SettingsBox.new())
	_settings_card.visible = false
	root.add_child(_settings_card)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _settings_card.visible:
		_settings_card.visible = false


func _toggle_settings() -> void:
	_settings_card.visible = not _settings_card.visible
	if _settings_card.visible:
		(_settings_card.get_child(0) as SettingsBox).refresh()


func _title_label(text: String, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	var ls := NotebookTheme.label_settings(84, color)
	ls.outline_size = 14
	ls.outline_color = NotebookTheme.TEXT
	ls.shadow_size = 0
	ls.shadow_color = Color(0, 0, 0, 0.45)
	ls.shadow_offset = Vector2(0, 6)
	l.label_settings = ls
	return l


func _button(text: String, on_pressed: Callable, main := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 54)
	b.add_theme_font_size_override("font_size", 22)
	if main:
		var accent := NotebookTheme.card(NotebookTheme.ACCENT, NotebookTheme.ACCENT.darkened(0.35), 3, 1.0, 8)
		b.add_theme_stylebox_override("normal", accent)
		var hover := accent.duplicate() as StyleBoxFlat
		hover.bg_color = NotebookTheme.ACCENT.lightened(0.12)
		b.add_theme_stylebox_override("hover", hover)
		b.add_theme_color_override("font_color", Color.WHITE)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.pressed.connect(on_pressed)
	return b


func _continue() -> void:
	LevelLoader.go(GAME_SCENE, "Base")


## Nowa gra kasuje postęp, więc przy istniejącym zapisie trzeba kliknąć drugi raz.
func _new_game() -> void:
	if FileAccess.file_exists(GameState.save_path) and not _confirm_new:
		_confirm_new = true
		_new_button.text = "Erase save?  Click again"
		return
	GameState.new_game()
	GameState.save_game()
	LevelLoader.go(GAME_SCENE, "Base")
