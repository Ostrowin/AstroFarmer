extends Node
## Okno gry (autoload "Display"). Domyślnie pełny ekran; wybór gracza (F11, Alt+Enter
## albo przełącznik w ustawieniach) zapisuje się w user://settings.cfg.
## Też jakość cieni dla słabszych kart: wszystkie cienie świateł i osobno cienie chmur.

signal fullscreen_changed(on: bool)

const SHADOW_LIGHTS := &"shadow_lights"

## Cienie słońca, latarki i innych lamp w każdym poziomie.
var shadows := true
## Cienie chmur płynące po ziemi (Clouds).
var cloud_shadows := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var config := ConfigFile.new()
	config.load(Sfx.settings_path)
	set_fullscreen(bool(config.get_value("display", "fullscreen", true)), false)
	cloud_shadows = bool(config.get_value("display", "cloud_shadows", true))
	shadows = bool(config.get_value("display", "shadows", true))
	get_tree().node_added.connect(_on_node_added)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		toggle_fullscreen()
		get_viewport().set_input_as_handled()


func is_fullscreen() -> bool:
	var mode := DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


func toggle_fullscreen() -> void:
	set_fullscreen(not is_fullscreen())


func set_fullscreen(on: bool, save := true) -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	if save:
		_save("fullscreen", on)
	fullscreen_changed.emit(on)


func set_shadows(on: bool, save := true) -> void:
	shadows = on
	for light in get_tree().get_nodes_in_group(SHADOW_LIGHTS):
		(light as Light3D).shadow_enabled = on
	if save:
		_save("shadows", on)


func set_cloud_shadows(on: bool, save := true) -> void:
	cloud_shadows = on
	if save:
		_save("cloud_shadows", on)


## Każde światło z cieniem trafia do grupy, więc nowe poziomy i lampy słuchają ustawienia bez dopisywania kodu.
func _on_node_added(node: Node) -> void:
	if node is Light3D and (node as Light3D).shadow_enabled:
		node.add_to_group(SHADOW_LIGHTS)
		(node as Light3D).shadow_enabled = shadows


func _save(key: String, value: Variant) -> void:
	var config := ConfigFile.new()
	config.load(Sfx.settings_path)
	config.set_value("display", key, value)
	config.save(Sfx.settings_path)
