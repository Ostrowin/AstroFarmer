class_name CombatLabHud
extends CanvasLayer
## HUD areny walki: celownik ze znacznikiem trafienia, ładunki dasha, liczby obrażeń i panel strojenia (Tab).

const KEYS := "1-7 / Wheel  weapon     LMB  attack     RMB  scope (7)     Shift  dash     Space  jump     Ctrl  run / slam     E  harvest\n" \
	+ "V  next dash     B  next jump     H  next enemy     G  spawn     K  clear     N  freeze     Tab  panel"

var lab: Node3D
var player: CombatPlayer
var weapons: CombatWeapons

var _root: Control
var _panel: PanelContainer
var _list: VBoxContainer
var _status: Label
var _message: Label
var _cross: Control
var _scope: ColorRect
var _marker := 0.0
var _marker_kill := false
var _message_time := 0.0


func setup(target: Node3D) -> void:
	lab = target
	player = lab.get("player")
	weapons = lab.get("weapons")
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_scope()
	_cross = Control.new()
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cross.draw.connect(_draw_cross)
	_root.add_child(_cross)
	_cross.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_status = _label(22)
	_status.position = Vector2(24, 20)
	_message = _label(30)
	_message.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.offset_top = 90.0
	var keys := _label(16)
	keys.text = KEYS
	keys.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 20)
	keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	keys.modulate.a = 0.8
	_build_panel()
	weapons.hit_landed.connect(_on_hit)
	weapons.rule_fired.connect(say)
	weapons.weapon_changed.connect(rebuild)


func say(text: String) -> void:
	_message.text = text
	_message_time = 1.6


func toggle_panel() -> void:
	var open := not _panel.visible
	_panel.visible = open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	rebuild()


func _process(delta: float) -> void:
	if player == null:
		return
	if _panel.visible and player.is_mouse_captured():
		_panel.visible = false  # klik w świat wraca do gry
	_message_time -= delta
	_message.modulate.a = clampf(_message_time * 2.0, 0.0, 1.0)
	_marker = maxf(0.0, _marker - delta * 5.0)
	_cross.queue_redraw()
	_scope.visible = player.scope > 0.0
	(_scope.material as ShaderMaterial).set_shader_parameter("amount", smoothstep(0.35, 1.0, player.scope))
	_status.text = _status_text()


func _status_text() -> String:
	var t := player.tuning
	var rules := PackedStringArray()
	for id: StringName in CombatTuning.RULES:
		if t.rule_on(id):
			rules.append(CombatTuning.title("rule", id))
	var dps := 0.0
	for e in get_tree().get_nodes_in_group("forest_creature"):
		if e is TrainingDummy:
			dps = maxf(dps, (e as TrainingDummy).dps)
	var enemies: Dictionary = lab.get("ENEMIES")
	var lines := PackedStringArray([
		"Health %d     Kills %d" % [ceili(player.health), lab.get("kills")],
		"Weapon   " + CombatTuning.title("weapon", t.weapon),
		"Dash   " + CombatTuning.title("dash", t.dash),
		"Jump   " + CombatTuning.title("jump", t.jump),
		"Rules   " + (", ".join(rules) if not rules.is_empty() else "none"),
		"Enemies   %s%s" % [enemies[lab.get("enemy_kind")]["name"], "  (frozen)" if lab.get("frozen") else ""],
		"DPS on target   %d" % roundi(dps)])
	if weapons.flow > 0:
		lines.append("Flow ×%d" % weapons.flow)
	return "\n".join(lines)


func _draw_cross() -> void:
	var c := _cross.size * 0.5
	var col := Color(1, 0.8, 0.3) if weapons.is_empowered() else Color(1, 1, 1, 0.9)
	if player.scope > 0.5:
		_draw_scope(c)
		_draw_marker(c)
		return
	_draw_threats(c)
	_cross.draw_circle(c, 2.5, col)
	if player.tuning.weapon == &"scatter":
		_cross.draw_arc(c, 26.0, 0.0, TAU, 32, Color(col, 0.5), 1.5, true)
	if weapons.charge > 0.0:
		var full := weapons.charge >= 1.0
		_cross.draw_arc(c, 18.0, -PI * 0.5, -PI * 0.5 + TAU * weapons.charge, 32, Color(1, 0.95, 0.6) if full else Color(1, 0.6, 0.25), 4.0, true)
	_draw_marker(c)
	# Ładunki dasha pod celownikiem.
	var n := int(player.max_charges())
	for i in n:
		var at := c + Vector2((i - (n - 1) * 0.5) * 22.0 - 9.0, 50.0)
		var fill := clampf(player.charges - i, 0.0, 1.0)
		_cross.draw_rect(Rect2(at, Vector2(18, 5)), Color(0, 0, 0, 0.45))
		_cross.draw_rect(Rect2(at, Vector2(18.0 * fill, 5)), Color(0.6, 1.0, 0.75, 1.0 if fill >= 1.0 else 0.5))
	if player.tuning.rule_on(&"harvest"):
		var ripe := weapons.ripe_target()
		if ripe and not player.camera.is_position_behind(ripe.global_position):
			var spot := player.camera.unproject_position(ripe.global_position + Vector3(0, 1.7, 0))
			_cross.draw_string(ThemeDB.fallback_font, spot - Vector2(14, 0), "[E]", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 0.8, 0.3))


## Clear Tells: łuk wokół celownika pokazuje stronę, z której uderzy wróg spoza ekranu (góra = przed, dół = za plecami).
func _draw_threats(c: Vector2) -> void:
	if not player.tuning.rule_on(&"tells"):
		return
	for e: ForestCreature in lab.call("spawned"):
		var k := e.attack_tell()
		if k < 0.0 or player.camera.is_position_in_frustum(e.global_position + Vector3(0, 0.5, 0)):
			continue
		var to := player.camera.global_basis.inverse() * (e.global_position - player.global_position)
		var a := atan2(to.z, to.x)
		_cross.draw_arc(c, 120.0, a - 0.28, a + 0.28, 20, Color(1.0, 0.25, 0.18, 0.35 + 0.6 * k), 6.0 + 8.0 * k, true)


func _draw_marker(c: Vector2) -> void:
	if _marker > 0.0:
		var m := Color(1, 0.35, 0.25, _marker) if _marker_kill else Color(1, 1, 1, _marker)
		var r := 9.0 + (1.0 - _marker) * (9.0 if _marker_kill else 4.0)
		for d: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
			_cross.draw_line(c + d * r, c + d * (r + 7.0), m, 3.0 if _marker_kill else 2.0, true)


## Siatka lunety: cienkie linie z podziałką, odległość do celu; nad głową wroga robi się złota.
func _draw_scope(c: Vector2) -> void:
	var hot := weapons.head_target != null
	var col := Color(1.0, 0.8, 0.3) if hot else Color(0.75, 1.0, 0.9, 0.85)
	var r := _cross.size.y * 0.44
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN, Vector2.UP]:
		_cross.draw_line(c + d * 14.0, c + d * r, Color(col, 0.55), 1.5, true)
		for i in range(1, 6):
			var at := c + d * (14.0 + i * r * 0.12)
			_cross.draw_line(at - d.orthogonal() * 5.0, at + d.orthogonal() * 5.0, Color(col, 0.55), 1.5, true)
	_cross.draw_circle(c, 2.0, col)
	if hot:
		_cross.draw_arc(c, 11.0, 0.0, TAU, 24, col, 2.5, true)
	var aim := weapons.scope_ray()
	var font := ThemeDB.fallback_font
	_cross.draw_string(font, c + Vector2(24, 40), "%d m" % roundi(player.camera.global_position.distance_to(aim["at"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, col)
	if hot:
		_cross.draw_string(font, c + Vector2(24, 64), "CRITICAL ×%s" % String.num(player.tuning.weapon_value("critical"), 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, col)


func _build_scope() -> void:
	_scope = ColorRect.new()
	_scope.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scope.visible = false
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float amount = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) / fwidth(UV) * fwidth(UV.y);
	float d = length(p);
	float outside = smoothstep(0.44, 0.447, d);
	float rim = smoothstep(0.33, 0.44, d) * 0.45;
	float ring = smoothstep(0.436, 0.44, d) * (1.0 - smoothstep(0.447, 0.452, d));
	COLOR = vec4(vec3(0.25, 0.55, 0.45) * ring, max(outside, rim) * amount);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	_scope.material = mat
	_root.add_child(_scope)
	_scope.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _on_hit(amount: float, killed: bool, at: Vector3) -> void:
	_marker = 1.0
	_marker_kill = killed
	if amount > 5000.0:
		return
	var number := Label3D.new()
	number.text = str(roundi(amount))
	number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	number.no_depth_test = true
	number.font_size = 40 + int(clampf(amount, 0.0, 60.0) * 0.6)
	number.pixel_size = 0.008
	number.outline_size = 12
	number.modulate = Color(1, 0.5, 0.3) if killed else Color(1, 0.95, 0.8)
	if weapons.last_crit:
		number.text = "CRITICAL  " + number.text
		number.modulate = Color(1, 0.82, 0.25)
	# W lunecie świat jest przybliżony, więc liczba musi być mniejsza.
	number.pixel_size = 0.008 / lerpf(1.0, player.scope_zoom * 0.8, player.scope)
	lab.add_child(number)
	number.global_position = at + Vector3(randf_range(-0.3, 0.3), 0.5, randf_range(-0.3, 0.3))
	var tween := number.create_tween().set_parallel()
	tween.tween_property(number, "global_position:y", number.global_position.y + 1.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(number, "modulate:a", 0.0, 0.35).set_delay(0.35)
	tween.tween_property(number, "outline_modulate:a", 0.0, 0.35).set_delay(0.35)
	tween.chain().tween_callback(number.queue_free)


# --- Panel ------------------------------------------------------------------------

func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.visible = false
	_root.add_child(_panel)
	_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_panel.offset_left = -520.0
	_panel.offset_top = 16.0
	_panel.offset_right = -16.0
	_panel.offset_bottom = -16.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.06, 0.11, 0.93)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(14)
	_panel.add_theme_stylebox_override("panel", style)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 5)
	scroll.add_child(_list)


## Panel od nowa: wybory i suwaki dla aktualnych wariantów.
func rebuild() -> void:
	if _list == null or not _panel.visible:
		return
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var t := player.tuning
	_choice("Dash", "dash")
	_choice("Jump", "jump")
	_choice("Weapon", "weapon")
	_title("Rules")
	for id: StringName in CombatTuning.RULES:
		var box := CheckBox.new()
		box.text = CombatTuning.title("rule", id)
		box.add_theme_font_size_override("font_size", 16)
		box.button_pressed = t.rule_on(id)
		box.focus_mode = Control.FOCUS_NONE
		box.toggled.connect(_toggle_rule.bind(id))
		_list.add_child(box)
		_info(CombatTuning.RULES[id]["info"])
		if t.rule_on(id):
			_sliders("rule", id)
	_title("Feel")
	_sliders("feel", &"feel")
	_title("Values")
	var row := HBoxContainer.new()
	_list.add_child(row)
	_button(row, "Copy to clipboard", _copy)
	_button(row, "Reset sliders", _reset)


func _toggle_rule(on: bool, id: StringName) -> void:
	player.tuning.rules[id] = on
	rebuild.call_deferred()


func _copy() -> void:
	DisplayServer.clipboard_set(JSON.stringify(player.tuning.to_dict(), "  "))
	say("Copied")


func _reset() -> void:
	player.tuning.reset_values()
	lab.call_deferred("refresh", "Sliders reset")


func _choice(text: String, group: String) -> void:
	_title(text)
	var flow := HFlowContainer.new()
	_list.add_child(flow)
	var current: StringName = player.tuning.get(group)
	for id: StringName in CombatTuning.GROUPS[group]:
		var b := _button(flow, CombatTuning.title(group, id), _pick.bind(group, id))
		b.toggle_mode = true
		b.button_pressed = current == id
	_info(CombatTuning.GROUPS[group][current]["info"])
	_sliders(group, current)


func _pick(group: String, id: StringName) -> void:
	player.tuning.set(group, id)
	lab.call_deferred("refresh")


func _sliders(group: String, id: StringName) -> void:
	var t := player.tuning
	for param in CombatTuning.params(group, id):
		var limits: Array = CombatTuning.RANGES[param]
		var row := HBoxContainer.new()
		_list.add_child(row)
		var label := Label.new()
		label.text = param.capitalize()
		label.custom_minimum_size.x = 130
		label.add_theme_font_size_override("font_size", 15)
		row.add_child(label)
		var slider := HSlider.new()
		slider.min_value = limits[0]
		slider.max_value = limits[1]
		slider.step = limits[2]
		slider.value = t.value(group, id, param)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.focus_mode = Control.FOCUS_NONE
		slider.scrollable = false
		row.add_child(slider)
		var number := Label.new()
		number.text = String.num(slider.value, 3)
		number.custom_minimum_size.x = 56
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		number.add_theme_font_size_override("font_size", 15)
		row.add_child(number)
		slider.value_changed.connect(_slide.bind(group, id, param, number))


func _slide(v: float, group: String, id: StringName, param: String, number: Label) -> void:
	player.tuning.set_value(group, id, param, v)
	number.text = String.num(v, 3)
	player.apply_tuning()


func _info(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.modulate.a = 0.75
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(label)


func _title(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color(0.7, 1.0, 0.75))
	_list.add_child(label)


func _button(parent: Node, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _label(font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.1, 0.9))
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(label)
	return label
