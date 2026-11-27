extends Node
## Porównanie stylów graficznych na prawdziwych kadrach z gry: każdy kadr 4 razy
## (0now = obecny wygląd, A = kinowa atmosfera, B = komiks tuszem, C = pikselowe lo-fi).
## A zmienia środowisko 3D (mgła wolumetryczna, AO, SSIL, bloom, głębia ostrości) + gradacja 2D;
## B i C to kontury z głębi (tests/style_lab/edges.gdshader) + filtr 2D na cały ekran.
## Uruchom (z oknem, nie headless):
##   Godot_v4.7.2-stable_win64.exe --path . --windowed --resolution 1600x900 res://tests/_style_shots.tscn
## Argumenty po "--": level=base|forest|marsh (tylko jeden poziom), styles=A,C (tylko te style).
## Wynik: art/source/sketches/style_<kadr>_<0now|A|B|C>.png

const MAIN := preload("res://scenes/main.tscn")
const FOREST := preload("res://scenes/levels/expedition_mushroom.tscn")
const MARSH := preload("res://scenes/levels/expedition_marsh.tscn")
const SH_EDGES := preload("res://tests/style_lab/edges.gdshader")
const SH_CINEMA := preload("res://tests/style_lab/cinema.gdshader")
const SH_INK := preload("res://tests/style_lab/ink.gdshader")
const SH_PIXEL := preload("res://tests/style_lab/pixel.gdshader")
const OUT := "res://art/source/sketches/style_%s_%s.png"

var _level := ""
var _styles: PackedStringArray = ["0now", "A", "B", "C"]
var _player: Node3D
var _dn: DayNight
var _quad: MeshInstance3D
var _edges_mat: ShaderMaterial
var _post: ColorRect
var _mats := {}
var _env: Environment
var _sun: DirectionalLight3D
var _cam: Camera3D
var _saved := {}
const ENV_KEYS := ["tonemap_mode", "tonemap_exposure", "ssao_enabled", "ssao_intensity", "ssao_radius", "ssil_enabled", "ssil_intensity",
	"glow_enabled", "glow_intensity", "glow_bloom", "glow_hdr_threshold", "volumetric_fog_enabled", "volumetric_fog_density",
	"volumetric_fog_albedo", "volumetric_fog_emission", "volumetric_fog_anisotropy", "volumetric_fog_length", "adjustment_enabled", "adjustment_contrast", "adjustment_saturation"]


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("level="):
			_level = arg.get_slice("=", 1)
		if arg.begins_with("styles="):
			_styles = arg.get_slice("=", 1).split(",")
	_run.call_deferred()


func _run() -> void:
	GameState.save_path = "user://test_style_shots.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	_build_post()
	if _level in ["", "base"]:
		await _base()
	if _level in ["", "forest"]:
		await _forest()
	if _level in ["", "marsh"]:
		await _marsh()
	get_tree().quit()


func _build_post() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_post = ColorRect.new()
	_post.set_anchors_preset(Control.PRESET_FULL_RECT)
	_post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_post)
	for k: String in ["A", "B", "C"]:
		var m := ShaderMaterial.new()
		m.shader = {"A": SH_CINEMA, "B": SH_INK, "C": SH_PIXEL}[k]
		_mats[k] = m
	_edges_mat = ShaderMaterial.new()
	_edges_mat.shader = SH_EDGES
	_edges_mat.render_priority = 100


func _attach(root: Node, player: Node3D, dn: DayNight) -> void:
	_player = player
	_dn = dn
	_dn.drive_clock = false
	var hud := root.get_node_or_null("HUD") as CanvasLayer
	if hud:
		hud.visible = false
	if "input_enabled" in player:
		player.set("input_enabled", false)
	var cam := player.get_node("CameraPivot/CameraPitch/SpringArm3D/Camera3D") as Camera3D
	_cam = cam
	_env = (root.get_node("WorldEnvironment") as WorldEnvironment).environment
	_sun = root.get_node_or_null("Sun") as DirectionalLight3D
	_saved.clear()
	_quad = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	_quad.mesh = q
	_quad.material_override = _edges_mat
	_quad.extra_cull_margin = 16384.0
	_quad.custom_aabb = AABB(Vector3(-5000, -5000, -5000), Vector3(10000, 10000, 10000))
	_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_quad.position = Vector3(0, 0, -0.5)
	cam.add_child(_quad)


func _cinema(on: bool, is_night: bool) -> void:
	if on and _saved.is_empty():
		for k: String in ENV_KEYS:
			_saved[k] = _env.get(k)
		_saved["sun_fog"] = _sun.light_volumetric_fog_energy if _sun else 1.0
	if not on:
		for k: String in _saved:
			if k != "sun_fog":
				_env.set(k, _saved[k])
		if _sun and _saved.has("sun_fog"):
			_sun.light_volumetric_fog_energy = _saved["sun_fog"]
		_cam.attributes = null
		return
	_env.tonemap_mode = Environment.TONE_MAPPER_AGX
	_env.tonemap_exposure = 1.9 if is_night else 1.05
	_env.ssao_enabled = true
	_env.ssao_intensity = 2.6
	_env.ssao_radius = 1.6
	_env.ssil_enabled = true
	_env.ssil_intensity = 1.4
	_env.glow_enabled = true
	_env.glow_intensity = 1.6 if is_night else 0.6
	_env.glow_bloom = 0.12
	_env.glow_hdr_threshold = 0.7 if is_night else 0.95
	_env.volumetric_fog_enabled = true
	_env.volumetric_fog_density = 0.012 if is_night else 0.007
	_env.volumetric_fog_albedo = Color(0.6, 0.75, 1.0) if is_night else Color(1.0, 0.97, 0.92)
	_env.volumetric_fog_emission = Color(0.02, 0.035, 0.07) if is_night else Color(0, 0, 0)
	_env.volumetric_fog_anisotropy = 0.6
	_env.volumetric_fog_length = 90.0
	_env.adjustment_enabled = true
	_env.adjustment_contrast = 1.12
	_env.adjustment_saturation = 1.25
	if _sun:
		_sun.light_volumetric_fog_energy = 2.5
	var ca := CameraAttributesPractical.new()
	ca.dof_blur_far_enabled = true
	ca.dof_blur_far_distance = 28.0
	ca.dof_blur_far_transition = 30.0
	ca.dof_blur_amount = 0.06
	_cam.attributes = ca


func _style(s: String, is_night: bool) -> void:
	_cinema(s == "A", is_night)
	_quad.visible = s != "0now" and s != "A"
	_post.visible = s != "0now"
	if s == "0now":
		return
	_post.material = _mats[s]
	var m := _mats[s] as ShaderMaterial
	match s:
		"A":
			m.set_shader_parameter("grade", 0.3 if is_night else 0.35)
		"B":
			_set_edges(Color(0.07, 0.05, 0.1), 1.6, 1.0, 0.05, 110.0, 0.65)
			m.set_shader_parameter("night_lift", 0.05 if is_night else 0.0)
		"C":
			_set_edges(Color(0.05, 0.04, 0.09), 3.0, 0.9, 0.07, 60.0, 0.6)
			m.set_shader_parameter("night_lift", 0.06 if is_night else 0.0)


func _set_edges(ink: Color, thickness: float, strength: float, depth_k: float, fade: float, normal_k: float) -> void:
	_edges_mat.set_shader_parameter("normal_k", normal_k)
	_edges_mat.set_shader_parameter("ink", ink)
	_edges_mat.set_shader_parameter("thickness", thickness)
	_edges_mat.set_shader_parameter("strength", strength)
	_edges_mat.set_shader_parameter("depth_k", depth_k)
	_edges_mat.set_shader_parameter("fade_far", fade)


func _shots(name: String, at: Vector3, look: Vector3, times: Array, pitch := -8.0) -> void:
	_player.global_position = at
	if "velocity" in _player:
		_player.set("velocity", Vector3.ZERO)
	var dir := Vector2(look.x - at.x, look.z - at.z).normalized()
	var yaw := atan2(-dir.x, -dir.y)
	(_player.get_node("CameraPivot") as Node3D).rotation.y = yaw
	(_player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(pitch)
	var vis := _player.get_node_or_null("Visual") as Node3D
	if vis:
		vis.rotation.y = yaw
	for t: float in times:
		GameState.time_of_day = t
		_dn.apply(t)
		await _frames(70)
		var tag := "%s_%s" % [name, "night" if t > 0.8 else "day"]
		for s: String in _styles:
			_style(s, t > 0.8)
			await _frames(40 if s == "A" else 4)
			var img := get_viewport().get_texture().get_image()
			img.save_png(ProjectSettings.globalize_path(OUT % [tag, s]))
		print("shot ", tag)


func _base() -> void:
	GameState.new_game()
	var m := MAIN.instantiate()
	add_child(m)
	await _frames(10)
	_attach(m, m.get_node("Player") as Node3D, m.get("day_night") as DayNight)
	var hut := (m.get_node("Valley/Hut") as Node3D).global_position
	var gate := (m.get_node("Valley/ExpeditionGate") as Node3D).global_position
	var target := hut.lerp(gate, 0.4)
	var at := target + (_player.global_position - target).normalized() * 14.0
	at.y = _player.global_position.y
	await _shots("base", at, target, [0.38, 0.92])
	m.queue_free()
	await _frames(5)


func _forest() -> void:
	GameState.new_game()
	GameState.time_of_day = 0.45
	GameState.start_run({}, {"biome": &"mushroom"})
	var f := FOREST.instantiate()
	f.set("return_scene", "")
	var terr := f.get_node("Level/Terrain")
	if "terrain_seed" in terr:
		terr.set("terrain_seed", 777)
	add_child(f)
	await _frames(10)
	if f.get("director"):
		(f.get("director") as Object).set("enabled", false)
	_attach(f, f.get_node("Player") as Node3D, f.get("day_night") as DayNight)
	var p := _player.global_position + Vector3(0, 0.3, 0)
	await _shots("forest", p, p + Vector3(8, 0, -20), [0.45, 0.93], -2.0)
	f.queue_free()
	await _frames(5)


func _marsh() -> void:
	GameState.new_game()
	GameState.time_of_day = 0.42
	GameState.start_run({}, {"biome": &"marsh"})
	var mm := MARSH.instantiate()
	mm.set("return_scene", "")
	(mm.get_node("Level/Terrain") as MarshTerrain).terrain_seed = 4242
	add_child(mm)
	await _frames(10)
	if mm.get("director"):
		(mm.get("director") as Object).set("enabled", false)
	_attach(mm, mm.get_node("Player") as Node3D, mm.get("day_night") as DayNight)
	var terrain := mm.get_node("Level/Terrain") as MarshTerrain
	var main: PackedVector2Array = terrain.channels[0]["points"]
	var pad := terrain.pad_center
	var near := main[0]
	for q in main:
		if q.distance_to(pad) < near.distance_to(pad):
			near = q
	var at2 := pad + (near - pad).normalized() * 6.0
	var at := terrain.floor_point(at2.x, at2.y) + Vector3(0, 0.3, 0)
	await _shots("marsh", at, Vector3(near.x, 0, near.y), [0.42, 0.93])
	mm.queue_free()
	await _frames(5)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
