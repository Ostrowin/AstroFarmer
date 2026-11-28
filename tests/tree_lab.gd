extends Node3D
## Laboratorium drzew (AlienTree): jedno drzewo na obrotnicy albo seria szkiców.
## Interaktywnie:
##   Godot_v4.7.2-stable_win64.exe --path . res://tests/tree_lab.tscn
##   N / B: następne / poprzednie ziarno, S: następny rodzaj (drzewa, krzewy, skały, grzyby), D: dzień / noc, W: wiatr, kółko myszy: przybliżenie.
## Szkice do akceptacji (z oknem):
##   Godot_v4.7.2-stable_win64.exe --path . --windowed --resolution 1600x900 res://tests/tree_lab.tscn -- shots
##   Wynik: art/source/sketches/trees_gen3_*.png
## Szkice skał, grzybów i krzewów (ProcGen): ten sam wiersz z "-- props" zamiast "-- shots"
##   Wynik: art/source/sketches/gen_*.png
## Detale lasu i bagien (DetailGen) obok modeli z Blendera: "-- details" -> art/source/sketches/details_*.png
## Reszta modeli (sosna, drzewo-latarnia, Shelfcap, ściany jaskiń) obok generatorów: "-- rest" -> rest_*.png
## Góry (MountainGen) obok starego mountain.glb i panorama z bazy: "-- mountains" -> mountains_*.png
##   (po "--" można dodać only=lineup,terrace,ridge,arch,shell,pano,forest,marsh; forest / marsh: góry
##   dostawione do scen wypraw, opcje near=300 far=400 near_scale=0.7:0.95 far_scale=1:1.35 day_fog=0.004 night_fog=0.0024)

const OUT := "res://art/source/sketches/trees_gen3_%s.png"
const PLAYER := "res://art/models/player.glb"
const GROUND_SHADER := """
shader_type spatial;
uniform vec3 a : source_color = vec3(0.1, 0.2, 0.2);
uniform vec3 b : source_color = vec3(0.2, 0.16, 0.3);
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = noise(wp.xz * 0.15) * 0.6 + noise(wp.xz * 0.8) * 0.3 + noise(wp.xz * 4.0) * 0.1;
	ALBEDO = mix(a, b, smoothstep(0.35, 0.7, n)) * (0.85 + 0.3 * noise(wp.xz * 9.0));
	ROUGHNESS = 0.95;
}
"""

var _env: Environment
var _sky: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _cam: Camera3D
var _holder: Node3D
var _ground: MeshInstance3D
var _env_node: WorldEnvironment
var _night := false
var _wind := true
var _species := 0
var _seed := 1
var _orbit := 0.0
var _dist := 14.0
var _interactive := true


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_build_world()
	if OS.get_cmdline_user_args().has("shots"):
		_interactive = false
		_shots.call_deferred()
	elif OS.get_cmdline_user_args().has("props"):
		_interactive = false
		_props_shots.call_deferred()
	elif OS.get_cmdline_user_args().has("details"):
		_interactive = false
		_details_shots.call_deferred()
	elif OS.get_cmdline_user_args().has("rest"):
		_interactive = false
		_rest_shots.call_deferred()
	elif OS.get_cmdline_user_args().has("mountains"):
		_interactive = false
		_mountain_shots.call_deferred()
	else:
		_show_single()


func _build_world() -> void:
	var we := WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	_sky = ProceduralSkyMaterial.new()
	sky.sky_material = _sky
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.ssao_enabled = true
	_env.glow_enabled = true
	_env.glow_intensity = 0.8
	_env.fog_enabled = true
	_env.fog_density = 0.0025
	we.environment = _env
	add_child(we)
	_env_node = we
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 80.0
	_sun.rotation_degrees = Vector3(-38, -35, 0)
	add_child(_sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	ground.mesh = pm
	var gm := ShaderMaterial.new()
	var gs := Shader.new()
	gs.code = GROUND_SHADER
	gm.shader = gs
	ground.material_override = gm
	add_child(ground)
	_ground = ground
	_holder = Node3D.new()
	add_child(_holder)
	_cam = Camera3D.new()
	_cam.fov = 45.0
	add_child(_cam)
	_set_time(false)


func _set_time(night: bool) -> void:
	_night = night
	ProcGen.set_night(1.0 if night else 0.0)
	if night:
		_sky.sky_top_color = Color(0.02, 0.025, 0.07)
		_sky.sky_horizon_color = Color(0.07, 0.06, 0.16)
		_sky.ground_horizon_color = Color(0.05, 0.04, 0.1)
		_sky.ground_bottom_color = Color(0.01, 0.01, 0.03)
		_sun.light_color = Color(0.55, 0.62, 1.0)
		_sun.light_energy = 0.12
		_env.ambient_light_energy = 0.35
		_env.fog_light_color = Color(0.05, 0.05, 0.12)
		_env.glow_intensity = 1.2
	else:
		_sky.sky_top_color = Color(0.32, 0.45, 0.85)
		_sky.sky_horizon_color = Color(0.86, 0.72, 0.85)
		_sky.ground_horizon_color = Color(0.5, 0.45, 0.55)
		_sky.ground_bottom_color = Color(0.2, 0.18, 0.25)
		_sun.light_color = Color(1.0, 0.92, 0.82)
		_sun.light_energy = 1.25
		_env.ambient_light_energy = 0.8
		_env.fog_light_color = Color(0.62, 0.6, 0.78)
		_env.glow_intensity = 0.5
	MountainGen.fog_from(_env)


func _clear() -> void:
	for c in _holder.get_children():
		c.queue_free()


func _place(species: StringName, seed: int, pos: Vector3, yaw := 0.0) -> Node3D:
	var t := ProcGen.generate(species, seed).instantiate()
	t.position = pos
	t.rotation.y = yaw
	_holder.add_child(t)
	return t


func _place_player(pos: Vector3, yaw := 0.0) -> void:
	if not ResourceLoader.exists(PLAYER):
		return
	var p := (load(PLAYER) as PackedScene).instantiate() as Node3D
	p.position = pos
	p.rotation.y = yaw
	_holder.add_child(p)


func _look(from: Vector3, at: Vector3) -> void:
	_cam.position = from
	_cam.look_at(at)


# ---------------------------------------------------------------- tryb interaktywny

func _show_single() -> void:
	_clear()
	var sp: StringName = ProcGen.kinds()[_species]
	_place(sp, _seed, Vector3.ZERO)
	_place_player(Vector3(2.2, 0, 1.5), 0.6)
	print("%s  seed %d" % [sp, _seed])


func _process(delta: float) -> void:
	if not _interactive:
		return
	_orbit += delta * 0.25
	_look(Vector3(sin(_orbit) * _dist, _dist * 0.35, cos(_orbit) * _dist), Vector3(0, 3.5, 0))


func _unhandled_input(event: InputEvent) -> void:
	if not _interactive:
		return
	if event is InputEventKey and event.pressed:
		match (event as InputEventKey).keycode:
			KEY_N: _seed += 1; _show_single()
			KEY_B: _seed = maxi(1, _seed - 1); _show_single()
			KEY_S: _species = (_species + 1) % ProcGen.kinds().size(); _show_single()
			KEY_D: _set_time(not _night)
			KEY_W:
				_wind = not _wind
				for m: Dictionary in AlienTree._materials.values():
					(m["leaf"] as ShaderMaterial).set_shader_parameter("wind", 1.0 if _wind else 0.0)
					(m["bark"] as ShaderMaterial).set_shader_parameter("wind", 1.0 if _wind else 0.0)
					(m["pod"] as ShaderMaterial).set_shader_parameter("wind", 1.0 if _wind else 0.0)
	if event is InputEventMouseButton and event.pressed:
		if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_UP:
			_dist = maxf(4.0, _dist - 1.0)
		elif (event as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_dist += 1.0


# ---------------------------------------------------------------- szkice

func _shot(name: String) -> void:
	await _frames(25)
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT % name))
	print("shot ", name)


func _shots() -> void:
	var sl: Array = AlienTree.species_list()
	# 1-2. Wszystkie gatunki obok siebie, dzień i noc.
	_clear()
	for i in sl.size():
		_place(sl[i], 11 + i, Vector3((i - 2) * 7.5, 0, 0), 0.4 * i)
	_place_player(Vector3(5.5, 0, 3.0), 0.3)
	_look(Vector3(0, 4.2, 26), Vector3(0, 3.6, 0))
	_set_time(false)
	await _shot("1_lineup_day")
	_set_time(true)
	await _shot("2_lineup_night")
	# 3. Portret każdego gatunku.
	for i in sl.size():
		_clear()
		var t := _place(sl[i], 7, Vector3.ZERO)
		var aabb := _tree_aabb(t)
		var h := aabb.end.y
		var c := aabb.get_center()
		_place_player(Vector3(aabb.end.x * 0.55 + 1.0, 0, 1.6), 0.5)
		_set_time(false)
		_look(Vector3(c.x + h * 0.55, h * 0.42, c.z + h * 1.35 + 2.0), Vector3(c.x, h * 0.5, c.z))
		await _shot("3_%s_day" % sl[i])
		_set_time(true)
		await _shot("3_%s_night" % sl[i])
	# 4. Zbliżenia liści.
	_clear()
	_set_time(false)
	var lw := _place(&"lanternwood", 7, Vector3.ZERO)
	var la := _tree_aabb(lw)
	_look(Vector3(1.5, la.end.y * 0.55, 4.5), Vector3(0, la.end.y * 0.72, 0))
	await _shot("4_closeup_lanternwood")
	_clear()
	_place(&"spiral_frond", 7, Vector3.ZERO)
	_look(Vector3(2.5, 2.0, 3.5), Vector3(0, 7.0, 0))
	await _shot("4_closeup_frond_from_below")
	_clear()
	_place(&"anemone", 7, Vector3.ZERO)
	_set_time(true)
	_look(Vector3(2.6, 3.4, 3.2), Vector3(0, 2.6, 0))
	await _shot("4_closeup_anemone_night")
	# 5. Te same gatunki, różne ziarna.
	for sp: StringName in [&"lanternwood", &"ribbon_weeper", &"anemone"]:
		_clear()
		_set_time(false)
		for k in 5:
			_place(sp, 100 + k * 17, Vector3((k - 2) * 7.0, 0, 0), k * 1.1)
		_look(Vector3(0, 4.0, 24), Vector3(0, 3.2, 0))
		await _shot("5_seeds_%s" % sp)
	# 6. Stare drzewa (TreeGenerator) obok nowych.
	_clear()
	_set_time(false)
	var old_species := [&"gnarled", &"willow", &"umbrella"]
	for i in 3:
		var o := TreeGenerator.build(old_species[i], 5 + i)
		o.position = Vector3(-14 + i * 5.5, 0, 0)
		_holder.add_child(o)
	for i in 3:
		_place([&"lanternwood", &"ribbon_weeper", &"prism_fan"][i], 5 + i, Vector3(3 + i * 6.5, 0, 0))
	_look(Vector3(0, 4.0, 25), Vector3(0, 3.2, 0))
	await _shot("6_old_vs_new")
	# 7. Gaj: wszystkie gatunki wymieszane z ziarna, farmer dla skali.
	_clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for i in 26:
		var pos := Vector3(rng.randf_range(-22, 22), 0, rng.randf_range(-30, 4))
		if pos.distance_to(Vector3(0, 0, 0)) < 5.0:
			continue
		_place(sl[rng.randi_range(0, sl.size() - 1)], rng.randi(), pos, rng.randf() * TAU)
	_place_player(Vector3(0, 0, 6), PI)
	_look(Vector3(0.5, 2.8, 12), Vector3(0, 2.6, -6))
	_set_time(false)
	await _shot("7_grove_day")
	_set_time(true)
	await _shot("7_grove_night")
	get_tree().quit()


func _props_shots() -> void:
	var OUTG := "res://art/source/sketches/gen_%s.png"
	var save := func(name: String) -> void:
		await _frames(25)
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUTG % name))
		print("shot ", name)
	# 1-2. Przegląd: skały, grzyby, krzewy w jednym kadrze, dzień i noc.
	_clear()
	var row := [[&"boulder", 3], [&"spire", 5], [&"crystal_cluster", 2], [&"cap_tree", 4], [&"cap_tree", 9], [&"puffbush", 3], [&"fernclump", 6], [&"tendrilbush", 2], [&"boulder", 8]]
	for i in row.size():
		_place(row[i][0], row[i][1], Vector3((i - 4) * 4.2, 0, -absf(i - 4) * 0.6), i * 0.7)
	_place_player(Vector3(1.6, 0, 3.2), 0.2)
	_look(Vector3(0, 3.2, 21), Vector3(0, 2.0, 0))
	_set_time(false)
	await save.call("1_overview_day")
	_set_time(true)
	await save.call("2_overview_night")
	# 3-6. Każdy generator: 5 ziaren obok siebie.
	for kind: StringName in [&"boulder", &"spire", &"crystal_cluster", &"cap_tree"]:
		_clear()
		_set_time(false)
		for k in 5:
			_place(kind, 300 + k * 13, Vector3((k - 2) * (5.5 if kind != &"cap_tree" else 7.0), 0, 0), k * 1.3)
		_place_player(Vector3(2.0, 0, 3.5), 0.3)
		_look(Vector3(0, 3.0 if kind != &"cap_tree" else 4.0, 20 if kind != &"cap_tree" else 25), Vector3(0, 1.6 if kind != &"cap_tree" else 3.2, 0))
		await save.call("3_seeds_%s" % kind)
	# 7. Krzewy: trzy gatunki po 3 ziarna, z bliska.
	_clear()
	var shrubs := [&"puffbush", &"fernclump", &"tendrilbush"]
	for i in 3:
		for k in 3:
			_place(shrubs[i], 50 + k * 7, Vector3((k - 1) * 2.2, 0, -i * 2.6), k)
	_place_player(Vector3(3.2, 0, 1.2), -0.4)
	_look(Vector3(0, 2.4, 6.5), Vector3(0, 0.4, -2.6))
	_set_time(false)
	await save.call("4_shrubs_day")
	_set_time(true)
	await save.call("4_shrubs_night")
	# 8. Zbliżenia: kryształy nocą, spód kapelusza.
	_clear()
	_place(&"crystal_cluster", 2, Vector3.ZERO)
	_set_time(true)
	_look(Vector3(2.2, 1.6, 2.6), Vector3(0, 0.9, 0))
	await save.call("5_closeup_crystals_night")
	_clear()
	var mt := _place(&"cap_tree", 4, Vector3.ZERO)
	var ma := _tree_aabb(mt)
	_set_time(true)
	_look(Vector3(1.5, 1.2, 2.5), Vector3(0, ma.end.y * 0.85, 0))
	await save.call("5_closeup_gills_night")
	# 9. Polana: wszystko razem, rozsiane z jednego ziarna (Seeds), z drzewami.
	_clear()
	var base := Seeds.derive(777, "glade")
	var rng := RandomNumberGenerator.new()
	rng.seed = base
	var kinds := [&"lanternwood", &"ribbon_weeper", &"anemone", &"cap_tree", &"cap_tree", &"boulder", &"boulder", &"spire", &"crystal_cluster", &"puffbush", &"puffbush", &"fernclump", &"fernclump", &"tendrilbush", &"tendrilbush"]
	for i in 46:
		var pos := Vector3(rng.randf_range(-20, 20), 0, rng.randf_range(-28, 2))
		if absf(pos.x) < 3.0 and pos.z > -6.0:
			continue
		var kind: StringName = kinds[rng.randi() % kinds.size()]
		_place(kind, Seeds.derive(base, String(kind), i), pos, rng.randf() * TAU)
	_place_player(Vector3(0, 0, 6), PI)
	_look(Vector3(0.6, 2.6, 12), Vector3(0, 2.2, -6))
	_set_time(false)
	await save.call("6_glade_day")
	_set_time(true)
	await save.call("6_glade_night")
	get_tree().quit()


## Detal (las albo bagno) jako pojedynczy węzeł; `model` = true: model z Blendera.
func _place_detail(kind: String, variant: int, pos: Vector3, model: bool, yaw := 0.0, forest := true) -> void:
	var info: Array = ForestProps.mesh(kind, variant, model) if forest else MarshProps.mesh(kind, variant, model)
	if info[0] == null:
		return
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = yaw
	var mi := MeshInstance3D.new()
	mi.mesh = info[0]
	mi.transform = info[1]
	holder.add_child(mi)
	_holder.add_child(holder)


func _details_shots() -> void:
	var OUTD := "res://art/source/sketches/details_%s.png"
	var save := func(name: String) -> void:
		await _frames(25)
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUTD % name))
		print("shot ", name)
	# Rząd z tyłu: modele z Blendera; z przodu: 3 warianty z generatora.
	var rows := [
		["1_forest_ground", ["fern_a", "fern_b", "shrub", "inkcap_a", "inkcap_b", "coral", "ghost_ground"], 2.6, true],
		["2_forest_rocks_logs", ["rock_a", "rock_b", "log", "snag"], 6.0, true],
		["4_marsh", ["tussock_a", "tussock_b", "tussock_dry", "reeds", "lily_a", "lily_b", "heather_a", "heather_b", "knees", "log_marsh"], 2.4, false],
		["5_marsh_trees", ["blackroot_a", "blackroot_b", "blackroot_c", "weeper_a", "weeper_b"], 12.0, false],
	]
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			only = arg.get_slice("=", 1)
	for row: Array in rows:
		if only != "" and not String(row[0]).begins_with(only):
			continue
		_clear()
		var kinds: Array = row[1]
		var gap: float = row[2]
		var forest: bool = row[3]
		for i in kinds.size():
			var x := (i - (kinds.size() - 1) * 0.5) * gap
			if kinds[i] == "log" or kinds[i] == "log_marsh":
				x += 0.0
			_place_detail(kinds[i], 0, Vector3(x, 0, -gap * 1.2), true, 0.0, forest)
			for v in 3:
				_place_detail(kinds[i], v, Vector3(x + (v - 1) * gap * 0.28, 0, v * gap * 0.55), false, v * 1.7, forest)
		_place_player(Vector3(kinds.size() * gap * 0.5 + 0.8, 0, 0.5), -0.5)
		var w := kinds.size() * gap
		_look(Vector3(0, w * 0.22 + 1.2, w * 0.62 + 3.0), Vector3(0, 0.8, 0))
		# las: najpierw noc (tak wygląda najczęściej), bagno: najpierw dzień
		_set_time(forest)
		await save.call(row[0] + ("_night" if forest else "_day"))
		_set_time(not forest)
		await save.call(row[0] + ("_day" if forest else "_night"))
	# 3. Ścienne: na pionowej ścianie, z lewej modele, z prawej warianty.
	if only != "" and only != "3":
		get_tree().quit()
		return
	_clear()
	var wall := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(16, 6, 0.5)
	wall.mesh = bm
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.16, 0.13, 0.2)
	wall.material_override = wm
	wall.position = Vector3(0, 3, -0.25)
	_holder.add_child(wall)
	var wk := ["ghost_wall_a", "ghost_wall_b", "ruffle", "oyster"]
	for i in wk.size():
		var y := 4.8 - i * 1.2
		_place_detail(wk[i], 0, Vector3(-5.5, y, 0), true)
		for v in 3:
			_place_detail(wk[i], v, Vector3(-1.5 + v * 2.6, y, 0), false)
	_place_player(Vector3(6.5, 0, 2.0), -0.3)
	_look(Vector3(0.5, 3.0, 11.0), Vector3(0.5, 2.8, 0))
	_set_time(true)
	await save.call("3_forest_wall_night")
	_set_time(false)
	await save.call("3_forest_wall_day")
	get_tree().quit()


## Ostatnie modele zamienione na generatory: z tyłu stare modele, z przodu warianty z ziaren.
func _rest_shots() -> void:
	var OUTR := "res://art/source/sketches/rest_%s.png"
	var save := func(name: String) -> void:
		await _frames(30)
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUTR % name))
		print("shot ", name)
	# 1-2. Sosna i drzewo-latarnia: stare modele z tyłu, po 3 ziarna z przodu.
	_clear()
	for i in 2:
		var old := (load(["res://art/models/nature/tree_pine_painted.glb", "res://art/models/nature/tree_lantern_painted.glb"][i]) as PackedScene).instantiate() as Node3D
		old.position = Vector3(-4.0 + i * 8.0, 0, -9.0)
		_holder.add_child(old)
	for k in 3:
		_place(&"spiral_pine", 21 + k * 13, Vector3(-13.0 + k * 4.2, 0, -1.0 + k * 0.8), k * 1.3)
		_place(&"lantern_parasol", 31 + k * 11, Vector3(4.5 + k * 4.4, 0, -1.0 + (2 - k) * 0.8), k * 1.9)
	_place_player(Vector3(1.0, 0, 4.0), 0.2)
	_look(Vector3(0, 4.2, 22), Vector3(0, 3.0, -2))
	_set_time(false)
	await save.call("1_trees_day")
	_set_time(true)
	await save.call("2_trees_night")
	# 3-4. Portrety: sosna w dzień z bliska, drzewo-latarnia nocą (lampiony).
	_clear()
	var pine := _place(&"spiral_pine", 21, Vector3.ZERO)
	var pa := _tree_aabb(pine)
	_place_player(Vector3(1.8, 0, 2.2), 0.4)
	_set_time(false)
	_look(Vector3(3.0, pa.end.y * 0.45, pa.end.y * 1.25 + 1.5), Vector3(0, pa.end.y * 0.5, 0))
	await save.call("3_pine_portrait_day")
	_set_time(true)
	await save.call("3_pine_portrait_night")
	_clear()
	_place(&"lantern_parasol", 31, Vector3.ZERO)
	_place_player(Vector3(1.4, 0, 1.8), 0.4)
	_set_time(true)
	_look(Vector3(2.2, 2.4, 6.5), Vector3(0, 3.0, 0))
	await save.call("4_lantern_portrait_night")
	_set_time(false)
	await save.call("4_lantern_portrait_day")
	# 5. Shelfcapy na ścianie kanionu (skala jak w grze 1,8): z lewej model, z prawej schody z wariantów.
	_clear()
	var wall := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(22, 10, 0.5)
	wall.mesh = bm
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.2, 0.16, 0.22)
	wall.material_override = wm
	wall.position = Vector3(0, 5, -0.25)
	_holder.add_child(wall)
	var put := func(variant: int, pos: Vector3, model: bool) -> void:
		var info: Array = ForestProps.mesh("shelfcap", variant, model)
		var mi := MeshInstance3D.new()
		mi.mesh = info[0]
		mi.transform = Transform3D(Basis.from_scale(Vector3.ONE * 1.8), pos - Vector3(0, 0, 0.25)) * (info[1] as Transform3D)
		_holder.add_child(mi)
	put.call(0, Vector3(-7.5, 1.2, 0), true)
	put.call(0, Vector3(-5.5, 2.35, 0), true)
	for v in 6:
		put.call(v, Vector3(-1.5 + v * 1.9, 1.1 + v * 1.15, 0), false)
	_place_player(Vector3(-1.5, 1.12, 0.9), 0.3)
	_look(Vector3(2.0, 4.6, 15.0), Vector3(2.0, 4.0, 0))
	_set_time(true)
	await save.call("5_shelves_night")
	_set_time(false)
	await save.call("5_shelves_day")
	_look(Vector3(-0.6, 5.2, 4.2), Vector3(-0.2, 1.4, 0.6))
	await save.call("5_shelves_top_day")
	# 6. Ściany jaskini: wszystkie warianty kęp, nocą.
	_clear()
	_holder.add_child(wall.duplicate())
	var wk := ["ghost_wall_a", "oyster", "ruffle"]
	for i in wk.size():
		for v in DetailGen.VARIANTS:
			_place_detail(wk[i], v, Vector3(-6.0 + v * 2.4, 6.0 - i * 1.7, 0), false)
	_look(Vector3(0, 4.3, 10.0), Vector3(0, 4.3, 0))
	_set_time(true)
	await save.call("6_cave_wall_night")
	get_tree().quit()


## Góry (MountainGen): rzędy wariantów obok starego mountain.glb (dzień i noc), potem panorama z bazy
## w scenie gry (kamera farmera, mgła i pora doby jak w grze), nowe góry i stare z tych samych miejsc.
func _mountain_shots() -> void:
	var OUTM := "res://art/source/sketches/mountains_%s.png"
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			only = arg.get_slice("=", 1)
	var want := func(key: String) -> bool:
		return only == "" or key in only.split(",")
	var save := func(name: String) -> void:
		await _frames(30)
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUTM % name))
		print("shot ", name)
	(_ground.mesh as PlaneMesh).size = Vector2(9000, 9000)
	_sun.shadow_enabled = false
	_env.fog_density = 0.00035
	_cam.fov = 40.0
	_cam.far = 7000.0
	var rows := [
		["lineup", [[&"old", 0], [&"mount_terrace", 0], [&"mount_ridge", 0], [&"mount_arch", 0], [&"mount_shell", 0], [&"mount_shell", 1]]],
		["terrace", [[&"old", 0], [&"mount_terrace", 1], [&"mount_terrace", 2], [&"mount_terrace", 3]]],
		["ridge", [[&"old", 0], [&"mount_ridge", 1], [&"mount_ridge", 2]]],
		["arch", [[&"old", 0], [&"mount_arch", 1], [&"mount_arch", 2], [&"mount_arch", 3]]],
		["shell", [[&"old", 0], [&"mount_shell", 2], [&"mount_shell", 3], [&"mount_shell", 4]]],
	]
	var n := 1
	for row: Array in rows:
		if not want.call(row[0]):
			n += 1
			continue
		_clear()
		await _frames(2)
		_mountain_row(row[1])
		_set_time(false)
		await save.call("%d_%s_day" % [n, row[0]])
		_set_time(true)
		await save.call("%d_%s_night" % [n, row[0]])
		n += 1
	if want.call("pano"):
		await _mountain_pano(save)
	if want.call("forest"):
		await _mountain_biome("forest")
	if want.call("marsh"):
		await _mountain_biome("marsh")
	get_tree().quit()


## Rząd gór od lewej do prawej (odstęp z szerokości), kamera na wysokości ok. 25 m tak, żeby objąć cały rząd.
func _mountain_row(items: Array) -> void:
	var nodes: Array[Node3D] = []
	var widths: Array[float] = []
	var top := 0.0
	for it: Array in items:
		var node: Node3D
		var size: Vector3
		if it[0] == &"old":
			node = (load("res://art/models/nature/mountain.glb") as PackedScene).instantiate() as Node3D
			node.scale = Vector3.ONE * 2.4
			size = Vector3(50, 53, 40) * 2.4
		else:
			var g := ProcGen.generate(it[0], Seeds.derive(1, String(it[0]), it[1]))
			node = g.instantiate()
			size = g.size
			for c in node.get_children():
				(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			print("%s v%d: %.0f x %.0f x %.0f m" % [it[0], it[1], size.x, size.y, size.z])
		nodes.append(node)
		widths.append(size.x)
		top = maxf(top, size.y)
		_holder.add_child(node)
	var gap := 50.0
	var total := -gap
	for w in widths:
		total += w + gap
	var x := -total * 0.5
	for i in nodes.size():
		nodes[i].position = Vector3(x + widths[i] * 0.5, -MountainGen.SINK * 0.4, 0)
		x += widths[i] + gap
	var aspect := 1600.0 / 900.0
	var hfov := 2.0 * atan(tan(deg_to_rad(_cam.fov) * 0.5) * aspect)
	var d := maxf(total * 0.5 / tan(hfov * 0.5) * 1.04, top * 1.6)
	_look(Vector3(0, 25.0, d), Vector3(0, top * 0.42, 0))


## Usuwa świat laboratorium (ziemia, słońce, kamera, środowisko) przed wczytaniem sceny gry.
func _drop_lab() -> void:
	var nodes: Array = [_ground, _sun, _cam, _env_node]
	for node: Variant in nodes:
		if is_instance_valid(node) and not (node as Node).is_queued_for_deletion():
			(node as Node).queue_free()
	if is_instance_valid(_holder):
		_clear()


## Panorama z bazy: scena gry, góry z MountainRange w miejsce starych, kadry w stronę punktów orientacyjnych.
func _mountain_pano(save: Callable) -> void:
	_drop_lab()
	await _frames(3)
	GameState.save_path = "user://test_mountain_shots.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	GameState.new_game(2026)
	var m := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(m)
	await _frames(5)
	var valley := m.get_node("Valley") as Node3D
	# góry ze sceny (MountainRange); gdyby scena miała jeszcze stare modele, nowe obok nich do porównania
	var mr := valley.get_node("Mountains") as MountainRange
	var old_mts: Node3D = null
	if mr == null:
		old_mts = valley.get_node("Mountains") as Node3D
		mr = MountainRange.new()
		mr.name = "MountainRange"
		mr.terrain = NodePath("../Hills")
		mr.near_radius = 290.0
		mr.far_radius = 390.0
		valley.add_child(mr)
	print("%d mountains" % mr.placed.size())
	var hud := m.get_node_or_null("HUD") as CanvasLayer
	if hud:
		hud.visible = false
	var player := m.get_node("Player") as Node3D
	if "input_enabled" in player:
		player.set("input_enabled", false)
	var dn: DayNight = m.get("day_night")
	dn.drive_clock = false
	var p := player.global_position
	# kierunki: punkty orientacyjne, potem najbliższa grań i tarasowy szczyt
	var dirs: Array[Vector3] = []
	for kind: StringName in [&"mount_arch", &"mount_shell", &"mount_ridge", &"mount_terrace"]:
		for pl: Array in mr.placed:
			if pl[0] == kind:
				var q: Vector3 = pl[2]
				dirs.append(Vector3(q.x - p.x, 0, q.z - p.z).normalized())
				break
	var shot := func(name: String, dir: Vector3, t: float) -> void:
		var at := p + dir * 6.0
		player.global_position = at
		if "velocity" in player:
			player.set("velocity", Vector3.ZERO)
		var yaw := atan2(-dir.x, -dir.z)
		(player.get_node("CameraPivot") as Node3D).rotation.y = yaw
		(player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(4.0)
		var vis := player.get_node_or_null("Visual") as Node3D
		if vis:
			vis.rotation.y = yaw
		GameState.time_of_day = t
		dn.apply(t)
		await _frames(90)
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://art/source/sketches/mountains_%s.png" % name))
		print("shot %s · %d kl./s" % [name, Engine.get_frames_per_second()])
	for i in dirs.size():
		for night in 2:
			var t := 0.93 if night == 1 else 0.4
			var tag := "night" if night == 1 else "day"
			mr.visible = true
			if old_mts:
				old_mts.visible = false
			await shot.call("6_pano%d_%s" % [i + 1, tag], dirs[i], t)
			if i < 2 and old_mts:
				mr.visible = false
				old_mts.visible = true
				await shot.call("6_pano%d_%s_old" % [i + 1, tag], dirs[i], t)
	m.queue_free()
	await _frames(3)


## Góry w Grzybowym Lesie i na Bagnach Mgieł: scena wyprawy z jej węzłem Level/Mountains (gdyby go nie było,
## MountainRange dostawiony w czasie działania, teren = Level/Terrain), kadry farmera w stronę gór z dwóch miejsc,
## dzień z mgłą gór jak w środowisku ("env"), dzień z ograniczoną mgłą gór (`day_fog`) i noc.
## Wynik: mountains_7_forest*.png, mountains_8_marsh*.png.
func _mountain_biome(biome: String) -> void:
	_drop_lab()
	await _frames(3)
	var forest := biome == "forest"
	var cfg := {
		"near": 300.0, "far": 400.0, "near_scale": Vector2(0.7, 0.95), "far_scale": Vector2(1.0, 1.35),
		"day_fog": 0.004, "night_fog": 0.0024, "off": 0.0,
	} if forest else {
		"near": 330.0, "far": 430.0, "near_scale": Vector2(0.7, 0.95), "far_scale": Vector2(1.0, 1.35),
		"day_fog": 0.0065, "night_fog": 0.0035, "off": 0.0,
	}
	for arg in OS.get_cmdline_user_args():
		for key: String in cfg:
			if arg.begins_with(key + "="):
				var v := arg.get_slice("=", 1)
				if ":" in v:
					cfg[key] = Vector2(float(v.get_slice(":", 0)), float(v.get_slice(":", 1)))
				else:
					cfg[key] = float(v)
	GameState.save_path = "user://test_mountain_shots.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	GameState.new_game(777 if forest else 4242)
	GameState.start_run({}, {"biome": &"mushroom" if forest else &"marsh"})
	var scene := load("res://scenes/levels/expedition_mushroom.tscn" if forest else "res://scenes/levels/expedition_marsh.tscn") as PackedScene
	var lvl := scene.instantiate()
	lvl.set("return_scene", "")
	add_child(lvl)
	await _frames(5)
	if lvl.get("director"):
		(lvl.get("director") as Object).set("enabled", false)
	var hud := lvl.get_node_or_null("HUD") as CanvasLayer
	if hud:
		hud.visible = false
	var player := lvl.get_node("Player") as Node3D
	if "input_enabled" in player:
		player.set("input_enabled", false)
	var dn: DayNight = lvl.get("day_night")
	dn.drive_clock = false
	# stworzenia (boss, Pasterz, Bonepicker, czaple...) zasłaniają horyzont: daleko pod ziemię, bez przetwarzania
	for group: String in ["forest_creature", "creature", "critter", "sporekin", "shoebill", "hammer_cap", "lantern_moth"]:
		for node in get_tree().get_nodes_in_group(group):
			if node is Node3D:
				(node as Node3D).global_position += Vector3(0, -800, 0)
			node.process_mode = Node.PROCESS_MODE_DISABLED
	# góry ze sceny (wtedy opcje near / far / skale / night_fog nie działają, day_fog ze sceny); bez nich dostawione
	var mr := lvl.get_node_or_null("Level/Mountains") as MountainRange
	if mr and mr.day_fog > 0.0 and not " day_fog=" in " " + " ".join(OS.get_cmdline_user_args()):
		cfg["day_fog"] = mr.day_fog
	if mr == null:
		mr = MountainRange.new()
		mr.name = "Mountains"
		mr.terrain = NodePath("../Terrain")
		mr.near_radius = cfg["near"]
		mr.far_radius = cfg["far"]
		mr.near_scale = cfg["near_scale"]
		mr.far_scale = cfg["far_scale"]
		mr.night_fog = cfg["night_fog"]
		lvl.get_node("Level").add_child(mr)
	# off=1: góry ukryte (porównanie kl./s z tymi samymi kadrami)
	mr.visible = float(cfg.get("off", 0.0)) <= 0.0
	print("%s: %d mountains, %s" % [biome, mr.placed.size(), cfg])
	# dwa miejsca z otwartym niebem: las - Słoneczna Polana i arena, bagno - lądowisko i szczyt Kościanego Kurhanu
	var spots: Array[Vector3] = []
	if forest:
		var ft := lvl.get_node("Level/Terrain") as ForestTerrain
		spots = [ft.glade_point(), ft.arena_point()]
	else:
		var mt := lvl.get_node("Level/Terrain") as MarshTerrain
		spots = [mt.surface_point(mt.pad_center.x, mt.pad_center.y), mt.barrow_point()]
	var kinds: Array[StringName] = [&"mount_arch", &"mount_ridge", &"mount_shell", &"mount_terrace"]
	var n := 0
	for k in kinds.size():
		var target := Vector3.INF
		for pl: Array in mr.placed:
			if pl[0] == kinds[k]:
				target = mr.to_global(pl[2])
				break
		if target == Vector3.INF:
			continue
		var p: Vector3 = spots[k >> 1] + Vector3(0, 0.3, 0)
		var dir := Vector3(target.x - p.x, 0, target.z - p.z).normalized()
		n += 1
		for mode: String in ["env", "day", "night"]:
			mr.day_fog = 0.0 if mode == "env" else float(cfg["day_fog"])
			var t := 0.93 if mode == "night" else 0.42
			player.global_position = p - dir * 4.0
			if "velocity" in player:
				player.set("velocity", Vector3.ZERO)
			var yaw := atan2(-dir.x, -dir.z)
			(player.get_node("CameraPivot") as Node3D).rotation.y = yaw
			(player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(5.0)
			var vis := player.get_node_or_null("Visual") as Node3D
			if vis:
				vis.rotation.y = yaw
			GameState.time_of_day = t
			dn.apply(t)
			await _frames(90)
			var name := "%d_%s%d_%s" % [7 if forest else 8, biome, n, mode]
			if mr.visible:
				get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://art/source/sketches/mountains_%s.png" % name))
			else:
				name += " (bez gór)"
			print("shot %s (%s, %.0f m, mgła gór %.4f, noc %.2f) · %d kl./s" % [name, kinds[k], Vector2(target.x - p.x, target.z - p.z).length(),
				MountainGen._fog_density, MountainGen._night, Engine.get_frames_per_second()])
	lvl.queue_free()
	await _frames(3)


func _tree_aabb(t: Node3D) -> AABB:
	var box := AABB(t.position, Vector3.ZERO)
	for c in t.get_children():
		if c is MeshInstance3D:
			box = box.merge((c as MeshInstance3D).get_aabb())
	return box


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
