class_name ExpeditionHud
extends Hud
## HUD wyprawy: paski Kondycji i Danger, plecak, odliczanie ewakuacji.

var _health_bar: ProgressBar
var _health_label: Label
var _danger_bar: ProgressBar
## Pasek zdrowia mini-bossa / bossa (ukryty, gdy nie ma walki).
var _boss_label: Label
var _boss_bar: ProgressBar
var _boss_row: HBoxContainer
var _boss_badge: PanelContainer
var _boss_badge_label: Label
var _boss_level := -2
var _danger_label: Label
var _danger_level := -1
var _danger_tween: Tween
const DANGER_FONT := 18
const DANGER_FLASH := 1.2
var _alert: Label
var _offhand_panel: PanelContainer
var _offhand_label: Label
## Znacznik latarni ewakuacyjnej (romb nad nią albo strzałka przy krawędzi ekranu).
var beacon_marker: BeaconMarker
var _overlay_shown := true


func _ready() -> void:
	super()
	_offhand_panel = PanelContainer.new()
	_offhand_panel.anchor_left = 0.5
	_offhand_panel.anchor_right = 0.5
	_offhand_panel.anchor_top = 1.0
	_offhand_panel.anchor_bottom = 1.0
	_offhand_panel.offset_left = 100
	_offhand_panel.offset_right = 260
	_offhand_panel.offset_top = -94
	_offhand_panel.offset_bottom = -24
	_offhand_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_offhand_label = Label.new()
	_offhand_label.label_settings = NotebookTheme.label_settings(15)
	_offhand_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_offhand_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_offhand_panel.add_child(_offhand_label)
	_root.add_child(_offhand_panel)
	var bars := VBoxContainer.new()
	bars.anchor_left = 0.5
	bars.anchor_right = 0.5
	bars.offset_left = -200
	bars.offset_right = 200
	bars.offset_top = 14
	bars.add_theme_constant_override("separation", 4)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bars)

	_health_label = _make_label(16)
	bars.add_child(_health_label)
	_health_bar = _make_bar(NotebookTheme.HEALTH, 20)
	bars.add_child(_health_bar)
	_danger_label = _make_label(DANGER_FONT)
	bars.add_child(_danger_label)
	_danger_bar = _make_bar(NotebookTheme.danger(0), 14)
	bars.add_child(_danger_bar)
	_boss_row = HBoxContainer.new()
	_boss_row.visible = false
	_boss_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.add_child(_boss_row)
	_boss_label = _make_label(18)
	_boss_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_row.add_child(_boss_label)
	_boss_badge = NotebookTheme.key_badge("", 15)
	_boss_badge_label = _boss_badge.get_child(0) as Label
	_boss_row.add_child(_boss_badge)
	_boss_bar = _make_bar(Color(0.55, 0.75, 0.25), 18)
	_boss_bar.visible = false
	bars.add_child(_boss_bar)

	_alert = _make_label(26)
	_alert.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_alert.label_settings.font_color = Color(1, 0.55, 0.45)
	_alert.anchor_left = 0.5
	_alert.anchor_right = 0.5
	_alert.offset_left = -500
	_alert.offset_right = 500
	_alert.offset_top = 128
	_root.add_child(_alert)
	set_danger(0, 0.0)


func refresh() -> void:
	super()
	if _offhand_label == null or _interaction == null or not _interaction.has_method("offhand_text"):
		return
	# Druga ręka obok paska: przesuwa się, gdy biom dokłada slot (Thermal Pepper na Szczytach).
	var extra := maxi(0, int(_interaction.slot_count()) - 2) * 78
	_offhand_panel.offset_left = 100 + extra
	_offhand_panel.offset_right = 260 + extra
	_offhand_label.text = _interaction.offhand_text()
	_offhand_panel.add_theme_stylebox_override("panel",
		NotebookTheme.card(NotebookTheme.SLOT, _interaction.offhand_color().darkened(0.2), 3, 0.95, 6))


func set_player(player: Player) -> void:
	track_player(player)
	player.health_changed.connect(_on_health_changed)
	_on_health_changed(player.health, player.max_health)


## Pokazuje drogę do latarni ewakuacyjnej (znacznik / strzałka z odległością).
func track_beacon(beacon: Node3D, player: Node3D) -> void:
	beacon_marker = BeaconMarker.new()
	beacon_marker.name = "BeaconMarker"
	beacon_marker.target = beacon
	beacon_marker.player = player
	_root.add_child(beacon_marker)
	_root.move_child(beacon_marker, 0)  # pod kartami HUD


func _process(delta: float) -> void:
	super(delta)
	if beacon_marker:
		beacon_marker.visible = _overlay_shown and not modal and _fade.modulate.a < 0.01


func show_overlay(show: bool) -> void:
	super(show)
	_overlay_shown = show


## Danger: numer poziomu i pasek, który napełnia się do następnego (progress 0..1).
func set_danger(level: int, progress: float) -> void:
	_danger_bar.value = progress * _danger_bar.max_value
	if level == _danger_level:
		return
	_danger_level = level
	_danger_label.text = "Danger %d" % level
	_danger_bar.add_theme_stylebox_override("fill", NotebookTheme.bar(NotebookTheme.danger(level)))


## Nowy poziom: napis na chwilę rośnie, a pasek dostaje jasną obwódkę.
func flash_danger() -> void:
	if _danger_tween:
		_danger_tween.kill()
	var ring := NotebookTheme.bar(NotebookTheme.PANEL_DARK, true)
	ring.border_color = Color.WHITE
	ring.shadow_color = NotebookTheme.danger(_danger_level)
	ring.shadow_size = 9
	var brown := NotebookTheme.BORDER
	_danger_bar.add_theme_stylebox_override("background", ring)
	_danger_label.label_settings.font_size = 27
	_danger_tween = create_tween().set_parallel()
	_danger_tween.tween_property(_danger_label.label_settings, "font_size", DANGER_FONT, 0.4).set_delay(DANGER_FLASH - 0.4)
	_danger_tween.tween_property(ring, "border_color", brown, 0.4).set_delay(DANGER_FLASH - 0.4)
	_danger_tween.tween_property(ring, "shadow_color:a", 0.0, 0.4).set_delay(DANGER_FLASH - 0.4)


## Pasek ciepła (wychłodzenie na Mroźnych Szczytach): pod Danger, tworzony przy pierwszym użyciu.
var _warmth_label: Label
var _warmth_bar: ProgressBar
var _frost: ColorRect
var _warming := false
const WARMTH_COLOR := Color(0.45, 0.78, 1.0)
const WARMTH_WARMING := Color(1.0, 0.6, 0.25)


func show_warmth(on: bool) -> void:
	if on and _warmth_bar == null:
		var bars := _danger_bar.get_parent()
		_warmth_label = _make_label(16)
		_warmth_bar = _make_bar(WARMTH_COLOR, 14)
		bars.add_child(_warmth_label)
		bars.add_child(_warmth_bar)
		bars.move_child(_warmth_label, _danger_bar.get_index() + 1)
		bars.move_child(_warmth_bar, _warmth_label.get_index() + 1)
		_frost = ColorRect.new()
		_frost.name = "Frost"
		_frost.set_anchors_preset(Control.PRESET_FULL_RECT)
		_frost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://art/materials/frost_vignette.gdshader")
		mat.set_shader_parameter("noise_tex", preload("res://art/materials/ground_noise.tres"))
		_frost.material = mat
		_root.add_child(_frost)
		_root.move_child(_frost, 0)  # pod kartami HUD
		set_frost(0.0)
	if _warmth_bar:
		_warmth_label.visible = on
		_warmth_bar.visible = on
		_frost.visible = on


func set_warmth(value: float, warming := false) -> void:
	if _warmth_bar == null:
		return
	_warmth_bar.value = value
	_warmth_label.text = "Warmth %d%s" % [int(ceilf(value)), " +" if warming else ""]
	if warming != _warming:
		_warming = warming
		_warmth_bar.add_theme_stylebox_override("fill", NotebookTheme.bar(WARMTH_WARMING if warming else WARMTH_COLOR))


func warmth_shown() -> bool:
	return _warmth_bar != null and _warmth_bar.visible


func set_frost(amount: float) -> void:
	if _frost:
		(_frost.material as ShaderMaterial).set_shader_parameter("amount", amount)


## Zamieć (etap 2 Szczytów): smugi śniegu na brzegach ekranu (0..1) i biel owinięcia Echoveila (0..1).
var _whiteout: ColorRect


func set_whiteout(streaks: float, blind := 0.0, wind := 1.0) -> void:
	if _whiteout == null:
		if streaks <= 0.0 and blind <= 0.0:
			return
		_whiteout = ColorRect.new()
		_whiteout.name = "Whiteout"
		_whiteout.set_anchors_preset(Control.PRESET_FULL_RECT)
		_whiteout.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://art/materials/whiteout_overlay.gdshader")
		mat.set_shader_parameter("noise_tex", preload("res://art/materials/ground_noise.tres"))
		_whiteout.material = mat
		_root.add_child(_whiteout)
		_root.move_child(_whiteout, 0)
	var m := _whiteout.material as ShaderMaterial
	m.set_shader_parameter("streaks", streaks)
	m.set_shader_parameter("blind", blind)
	m.set_shader_parameter("wind", wind)
	_whiteout.visible = streaks > 0.001 or blind > 0.001


func whiteout_shown() -> bool:
	return _whiteout != null and _whiteout.visible


## `level` = poziom Danger, z którym bije boss (ustalony na początku walki); -1 = bez plakietki.
func show_boss(title: String, fraction: float, level := -1) -> void:
	_boss_row.visible = true
	if level != _boss_level:
		_boss_level = level
		_boss_badge.visible = level >= 0
		_boss_badge_label.text = "Danger %d" % level
		(_boss_badge.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = NotebookTheme.danger(level)
	_boss_bar.visible = true
	_boss_label.text = title
	_boss_bar.value = clampf(fraction, 0.0, 1.0) * _boss_bar.max_value


func hide_boss() -> void:
	_boss_row.visible = false
	_boss_bar.visible = false


func boss_visible() -> bool:
	return _boss_bar.visible


func set_alert(text: String) -> void:
	_alert.text = text


func _on_health_changed(health: float, max_health: float) -> void:
	_health_bar.max_value = max_health
	_health_bar.value = health
	_health_label.text = "Health %d/%d" % [ceili(health), int(max_health)]


func _status_text() -> String:
	return GameState.clock_text(GameState.time_of_day)


func _inventory_text() -> String:
	var run := GameState.run
	if run == null:
		return ""
	return "Backpack %d/%d" % [run.used_space(), run.capacity]


## Na wyprawie licznik plecaka jest zawsze widoczny (Tab otwiera pełny plecak).
func details_visible() -> bool:
	return not modal


func _make_bar(fill: Color, height := 16) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(400, height)
	bar.show_percentage = false
	bar.max_value = 100.0
	bar.add_theme_stylebox_override("background", NotebookTheme.bar(Color(NotebookTheme.PANEL_DARK, 0.9), true))
	bar.add_theme_stylebox_override("fill", NotebookTheme.bar(fill))
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar
