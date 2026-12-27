extends "res://tests/_farm_sketch_hut.gd"
## SZKIC (krok 7 farmy): nowe drzewa, skały i kosmiczna flora na prawdziwej farmie, zamiast dzisiejszych. Gra bez zmian.
##   Godot ... --fixed-fps 60 res://tests/_farm_sketch_flora.tscn -- look=new out=FOLDER
## Po "--": only=trees,rocks,flora,meadow,ref,ref_old,... (kadry), measure (czas karty: stare i nowe, pole i dom), counts.

const Flora := preload("res://tools/farm_models/flora.gd")
const OLD := ["Trees", "Rocks", "TreeScatter", "GroveScatter", "RockScatter", "HillTrees"]
const TREES := ["tree", "jelly", "cap", "coral"]
const LEAF := ["tree_pink", "tree_yellow", "tree_teal"]
## Zasięgi: z bliska, średni, koniec. Krótsze dla małych rzeczy.
const RANGE := {"tree": [26.0, 62.0, 190.0], "jelly": [26.0, 62.0, 190.0], "cap": [26.0, 62.0, 190.0], "coral": [18.0, 40.0, 130.0],
	"boulder": [18.0, 45.0, 130.0], "pillar": [22.0, 55.0, 190.0], "crystal": [18.0, 40.0, 110.0],
	"plates": [12.0, 26.0, 60.0], "pipes": [12.0, 26.0, 60.0], "pillow": [12.0, 26.0, 60.0], "egg": [12.0, 26.0, 60.0], "curl": [14.0, 30.0, 80.0]}

## Ręcznie wokół domu: [gatunek, paleta, wariant, miejsce, obrót, skala].
const HOME := [
	["tree", "tree_pink", 0, Vector2(13.2, -14.5), 0.4, 1.0], ["tree", "tree_yellow", 1, Vector2(17.5, -24.0), 2.0, 1.0], ["tree", "tree_teal", 2, Vector2(-17.5, -11.0), 1.0, 1.0],
	["tree", "tree_pink", 3, Vector2(-21.5, -19.0), 3.0, 1.1], ["tree", "tree_yellow", 0, Vector2(-7.5, -21.0), 4.4, 0.95], ["tree", "tree_pink", 1, Vector2(20.0, 8.5), 5.0, 0.95],
	["tree", "tree_teal", 3, Vector2(24.5, -9.0), 0.0, 1.05], ["tree", "tree_yellow", 2, Vector2(-19.5, 8.0), 2.6, 1.0], ["tree", "tree_pink", 2, Vector2(-9.0, 21.0), 1.6, 1.0],
	["jelly", "jelly", 0, Vector2(-12.6, -12.5), 0.0, 1.0], ["jelly", "jelly", 1, Vector2(-15.8, -17.5), 1.2, 0.9], ["jelly", "jelly", 0, Vector2(27.0, -20.0), 2.0, 1.1],
	["cap", "cap", 0, Vector2(18.5, -4.0), 0.5, 1.0], ["cap", "cap", 1, Vector2(21.6, -1.6), 2.5, 0.75], ["cap", "cap", 2, Vector2(4.5, -29.0), 0.0, 1.1], ["cap", "cap", 1, Vector2(-18.5, 15.0), 1.0, 1.0],
	["coral", "coral", 0, Vector2(12.4, -8.6), 0.2, 1.0], ["coral", "coral", 1, Vector2(-14.8, 6.4), 1.2, 1.0], ["coral", "coral", 2, Vector2(14.5, 12.5), 2.2, 1.0], ["coral", "coral", 1, Vector2(-6.4, -9.4), 0.7, 0.9],
	["pillar", "pillar", 0, Vector2(7.4, -18.0), 0.3, 1.0], ["pillar", "pillar", 1, Vector2(-4.8, -17.8), 1.0, 0.85],
	["boulder", "boulder", 0, Vector2(11.4, -5.6), 0.6, 1.0], ["boulder", "boulder", 1, Vector2(-13.5, 8.8), 2.0, 1.0], ["boulder", "boulder", 2, Vector2(9.4, 11.6), 1.0, 1.0], ["boulder", "boulder", 2, Vector2(15.6, 10.6), 3.0, 1.2],
	["crystal", "crystal", 0, Vector2(13.4, -3.6), 0.0, 1.0], ["crystal", "crystal", 1, Vector2(-15.6, -6.8), 1.5, 1.0],
	["curl", "curl", 0, Vector2(-3.7, -9.4), 0.4, 1.0], ["curl", "curl", 1, Vector2(-4.7, -8.7), 2.8, 1.0], ["curl", "curl", 0, Vector2(10.9, 8.4), 2.6, 1.15], ["curl", "curl", 1, Vector2(4.9, -16.2), 0.2, 1.1],
	["egg", "egg_b", 0, Vector2(3.6, 8.6), 0.0, 1.3], ["egg", "egg_a", 1, Vector2(-10.6, 5.2), 2.0, 1.4],
	["plates", "plates_a", 0, Vector2(-5.2, 5.0), 0.0, 1.3], ["plates", "plates_b", 0, Vector2(11.0, 1.2), 0.0, 1.4], ["plates", "plates_a", 1, Vector2(10.2, -15.0), 0.0, 1.4],
	["pipes", "pipes_a", 0, Vector2(6.6, 11.0), 0.5, 1.35], ["pipes", "pipes_b", 0, Vector2(-11.2, -7.2), 0.5, 1.4],
	["pillow", "pillow_a", 0, Vector2(-1.8, 13.0), 0.5, 1.2], ["pillow", "pillow_b", 0, Vector2(-5.4, -6.8), 1.5, 1.3],
]

## Polana na arkusze gatunków.
const CLEARING := Vector2(60, 76)

var _root: Node3D
var _show := {}      # arkusz gatunków -> węzeł
var _counts := {}
var _grid := ScatterGrid.new(8.0)
var _terrain: TerrainRing


func _build() -> void:
	super()
	GameState.structures = []
	var tools := player.find_children("*", "PlayerInteraction", true, false)[0]
	(tools.get("_grid") as Node3D).visible = false
	(tools.get("_ghost") as Node3D).visible = false
	SHOT_LIST["ref_old"] = SHOT_LIST["ref"]
	SHOT_LIST["grove"] = [Vector3(6.0, 2.6, 23.0), Vector3(-6.0, 3.0, 60.0), Vector2(4.2, 28.0), 60.0, "day"]
	SHOT_LIST["grove_old"] = SHOT_LIST["grove"]
	SHOT_LIST["field"] = [Vector3(1.5, 2.9, 8.5), Vector3(8.5, 1.6, -12.0), Vector2(3.4, 2.6), 60.0, "day"]
	SHOT_LIST["field_old"] = SHOT_LIST["field"]
	SHOT_LIST["field_night"] = SHOT_LIST["field"].slice(0, 4) + ["night"]
	SHOT_LIST["high"] = [Vector3(30.0, 34.0, 62.0), Vector3(0.0, 0.0, -10.0), Vector2(0.0, 5.0), 60.0, "day"]
	SHOT_LIST["high_old"] = SHOT_LIST["high"]
	for id: String in ["trees", "trees_night", "rocks", "flora", "flora_night", "meadow"]:
		var close := id.begins_with("flora")
		SHOT_LIST[id] = [_at(0, 1.7 if close else 3.4, 6.5 if close else 19.5), _at(0, 0.55 if close else 3.2, 0), CLEARING + (Vector2(4.2, 0.3) if close else Vector2(2.6, 5.6)), 46.0 if close else 54.0, "night" if id.ends_with("night") else "day"]
	SHOT_LIST["rocks"] = [_at(0, 2.4, 10.5), _at(0, 1.4, 0), CLEARING + Vector2(1.0, 1.5), 50.0, "day"]
	SHOT_LIST["meadow"] = [_at(0, 2.8, 13.0), _at(0, 2.2, 0), CLEARING + Vector2(1.0, 2.4), 50.0, "day"]
	_terrain = level.get_node("Valley/Hills") as TerrainRing
	_root = Node3D.new()
	_root.name = "NewFlora"
	level.add_child(_root)
	var start := Time.get_ticks_msec()
	_layout()
	print("rozstawienie: %d ms, %s" % [Time.get_ticks_msec() - start, _counts])
	for kind: String in Flora.VARIANTS:
		print("Mesh %s: %s" % [kind, range(3).map(func(l: int) -> int: return Flora.triangles(kind, 0, l))])


func _at(x: float, y: float, z: float) -> Vector3:
	return Vector3(CLEARING.x + x, y, CLEARING.y + z)


func _swap(new: bool) -> void:
	super(true)
	for part: String in OLD:
		(level.get_node("Valley/" + part) as Node3D).visible = not new
	if _root:
		_root.visible = new


# --- Rozstawienie -----------------------------------------------------------------

func _layout() -> void:
	var look := level.get_node("FarmLook") as FarmLook
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	_grid.add(CLEARING.x, CLEARING.y, 19.0)
	_grid.add(0, -14, 5.0)
	_grid.add(-8, -3, 6.0)
	_grid.add(-12, 1.2, 4.0)
	_grid.add(-4, 9.5, 5.0)
	for node in level.get_node("Valley").get_children():
		if node.is_in_group("water"):
			_grid.add((node as Node3D).position.x, (node as Node3D).position.z, 5.0)
	for e: Array in HOME:
		_put(e[0], e[1], e[2], e[3], e[4], e[5])
		_grid.add(e[3].x, e[3].y, 2.6 if e[0] in TREES else 1.2)
	# Gaje: każdy ma jeden główny gatunek i kolor, między nimi szerokie polany.
	var groves: Array[Vector2] = []
	var tries := 0
	while groves.size() < 78 and tries < 6000:
		tries += 1
		var c := Vector2(rng.randf_range(-184, 184), rng.randf_range(-184, 184))
		if c.length() < 36.0 or groves.any(func(g: Vector2) -> bool: return g.distance_to(c) < 27.0):
			continue
		groves.append(c)
		var pick := groves.size() % 13
		var kind: String = "tree" if pick < 8 else ("cap" if pick < 10 else ("coral" if pick < 12 else "jelly"))
		var color: String = LEAF[(groves.size() / 2) % 3] if kind == "tree" else kind
		var number: int = {"tree": rng.randi_range(6, 9), "cap": rng.randi_range(4, 6), "coral": rng.randi_range(6, 9), "jelly": rng.randi_range(3, 4)}[kind]
		var gap: float = {"tree": 3.1, "cap": 2.8, "coral": 1.8, "jelly": 3.4}[kind]
		for i in number:
			for attempt in 12:
				var p := c + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * (3.0 + number * 1.25)
				if absf(p.x) < 189.0 and absf(p.y) < 189.0 and look.path_edge(p) > 2.0 and _grid.is_free(p.x, p.y, gap):
					var own := color
					if kind == "tree" and i == number - 1:
						own = LEAF[(groves.size() / 2 + 1) % 3]  # jedno drzewo w drugim kolorze
					_put(kind, own, rng.randi() % int(Flora.VARIANTS[kind]), p, rng.randf() * TAU, rng.randf_range(0.9, 1.3))
					_grid.add(p.x, p.y, gap)
					break
		# Na skraju gaju: skała albo filar i kilka kęp flory.
		for i in rng.randi_range(1, 2):
			var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(9.0, 14.0)
			if absf(p.x) < 186.0 and absf(p.y) < 186.0 and _grid.is_free(p.x, p.y, 2.0) and look.path_edge(p) > 2.0:
				var stone: String = ["boulder", "boulder", "boulder", "pillar", "crystal"][rng.randi() % 5]
				_put(stone, stone, rng.randi() % int(Flora.VARIANTS[stone]), p, rng.randf() * TAU, rng.randf_range(0.9, 1.6))
				_grid.add(p.x, p.y, 2.0)
		var plant: String = ["plates", "pipes", "pillow", "egg", "curl"][rng.randi() % 5]
		for i in rng.randi_range(4, 7):
			var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(4.0, 13.0)
			if absf(p.x) < 189.0 and absf(p.y) < 189.0 and _grid.is_free(p.x, p.y, 0.8) and look.path_edge(p) > 1.0:
				_put(plant, plant if plant == "curl" else plant + ["_a", "_b"][rng.randi() % 2], rng.randi() % 2, p, rng.randf() * TAU, rng.randf_range(0.9, 1.4))
				_grid.add(p.x, p.y, 0.8)
	# Wzgórza za granicą: te same gatunki, tylko wersja z daleka.
	var hills := 0
	tries = 0
	while hills < 170 and tries < 8000:
		tries += 1
		var p := Vector2(rng.randf_range(-300, 300), rng.randf_range(-300, 300))
		if maxf(absf(p.x), absf(p.y)) < 208.0 or sin(p.x * 0.05) * cos(p.y * 0.043) < 0.0 or not _grid.is_free(p.x, p.y, 4.5):
			continue
		_grid.add(p.x, p.y, 4.5)
		var kind: String = "tree" if hills % 6 else "jelly"
		var mi := Flora.make(kind, rng.randi() % int(Flora.VARIANTS[kind]), LEAF[int(absf(p.x) / 60.0) % 3] if kind == "tree" else kind, 2)
		mi.position = Vector3(p.x, _terrain.height_at(p.x, p.y) - 0.4, p.y)
		mi.rotation.y = rng.randf() * TAU
		mi.scale = Vector3.ONE * rng.randf_range(1.1, 1.6)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 300.0
		_root.add_child(mi)
		hills += 1
	_counts["wzgórza"] = hills
	print("dziś: ", OLD.map(func(n: String) -> String: return "%s %d" % [n, level.get_node("Valley/" + n).get_child_count()]))


func _put(kind: String, palette: String, variant: int, at: Vector2, yaw: float, size: float, parent: Node3D = null, y := 0.0) -> void:
	var ranges: Array = RANGE[kind]
	for lod in 3:
		var mi := Flora.make(kind, variant, palette, lod)
		mi.position = Vector3(at.x, y, at.y)
		mi.rotation.y = yaw
		mi.scale = Vector3.ONE * size
		mi.visibility_range_begin = 0.0 if lod == 0 else ranges[lod - 1]
		mi.visibility_range_end = ranges[lod]
		if lod == 2:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(parent if parent else _root).add_child(mi)
	if parent == null:
		_counts[kind] = int(_counts.get(kind, 0)) + 1


# --- Arkusz gatunków --------------------------------------------------------------------

## Gatunki w rzędzie na polanie wśród nowych gajów.
func _sheet(id: String) -> void:
	for key: String in _show:
		(_show[key] as Node3D).visible = false
	id = "trees" if id in ["front", "side"] else id.trim_suffix("_night")
	if id not in ["trees", "rocks", "flora", "meadow"]:
		return
	if not _show.has(id):
		var root := Node3D.new()
		level.add_child(root)
		if id == "meadow":  # kawałek miodowej ziemi pod próbą palety łąki
			var ground := MeshInstance3D.new()
			var plane := PlaneMesh.new()
			plane.size = Vector2(60, 40)
			ground.mesh = plane
			var m := Flora.material("boulder").duplicate() as ShaderMaterial
			var tones := PackedColorArray()
			tones.resize(6)
			tones.fill(Color("d8893c"))
			m.set_shader_parameter("low", tones)
			m.set_shader_parameter("high", tones)
			ground.material_override = m
			ground.position = _at(0, 0.05, 0)
			root.add_child(ground)
		var list: Array = {
			"trees": [["tree", "tree_pink", 0, Vector2(-13.6, -1.0), 0.0, 1.0], ["tree", "tree_yellow", 1, Vector2(-6.6, -2.5), 1.0, 1.0], ["tree", "tree_teal", 2, Vector2(-0.4, -1.0), 2.0, 1.0],
				["jelly", "jelly", 0, Vector2(5.8, -1.5), 0.0, 1.0], ["cap", "cap", 0, Vector2(12.4, -2.0), 0.0, 1.0], ["coral", "coral", 0, Vector2(-9.9, 4.0), 0.0, 1.0], ["coral", "coral", 1, Vector2(8.8, 4.6), 0.0, 1.0]],
			"rocks": [["boulder", "boulder", 0, Vector2(-6.2, 0), 0.2, 1.0], ["boulder", "boulder", 1, Vector2(-2.6, -0.6), 0.6, 1.0], ["boulder", "boulder", 2, Vector2(-3.4, 2.6), 0.6, 0.8], ["pillar", "pillar", 0, Vector2(3.0, -2.0), 0.4, 0.9],
				["crystal", "crystal", 0, Vector2(5.2, 0.6), 0.0, 1.0], ["crystal", "crystal", 1, Vector2(7.2, -0.6), 0.0, 1.0]],
			"flora": [["plates", "plates_a", 0, Vector2(-3.9, 0), 0.0, 1.0], ["plates", "plates_b", 1, Vector2(-2.7, 0.7), 0.0, 1.0], ["pipes", "pipes_a", 0, Vector2(-1.5, 0), 0.4, 1.0], ["pipes", "pipes_b", 1, Vector2(-0.5, 0.8), 0.0, 1.0],
				["pillow", "pillow_a", 0, Vector2(0.7, 0), 0.0, 1.0], ["pillow", "pillow_b", 1, Vector2(1.6, 1.2), 0.0, 0.9], ["egg", "egg_a", 0, Vector2(2.4, 0.2), 0.0, 1.0], ["egg", "egg_b", 1, Vector2(2.9, 0.9), 0.0, 1.0], ["curl", "curl", 0, Vector2(3.0, -1.4), 0.0, 0.9]],
			"meadow": [["coral", "meadow_coral", 0, Vector2(-5.4, 0), 0.0, 1.3], ["curl", "meadow_curl", 0, Vector2(-2.6, 0), 0.0, 1.2], ["boulder", "meadow_boulder", 0, Vector2(-1.0, -3.2), 0.0, 1.0], ["pillar", "meadow_pillar", 0, Vector2(3.4, -2.6), 0.0, 1.0],
				["crystal", "meadow_crystal", 0, Vector2(4.6, 1.2), 0.0, 1.0], ["cap", "meadow_cap", 1, Vector2(8.0, -1.0), 0.0, 0.9]],
		}[id]
		for e: Array in list:
			_put(e[0], e[1], e[2], (e[3] as Vector2) + CLEARING, e[4], e[5], root)
		_show[id] = root
	(_show[id] as Node3D).visible = true


func _view(id: String) -> void:
	_swap(not id.ends_with("old"))
	_sheet(id)
	await super(id)


## Pełna farma, pole i dom, stare i nowe na przemian.
func _measure() -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for view: Array in [["play", "day"], ["play", "night"], ["home", "day"], ["home", "night"]]:
		await show_view(view[0], view[1])
		var sums := {}
		for lap in 3:
			for v: Array in [["stare", false], ["nowe", true]]:
				_swap(v[1])
				await frames(15)
				var times: Array[float] = []
				for i in 60:
					await get_tree().process_frame
					times.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
				times.sort()
				(sums.get_or_add(v[0], []) as Array).append(snappedf(times[30], 0.01))
				if lap == 0:
					print("   %s: %.2f mln trójkątów, %d wywołań" % [v[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		for key: String in sums:
			print("%s %s, %s: %s ms" % [view[0], view[1], key, sums[key]])


func _models() -> Array[Node]:
	return [_show["trees"], player]


func _black() -> void:
	SHOT_LIST["front"] = SHOT_LIST["trees"]
	SHOT_LIST["side"] = SHOT_LIST["trees"]
	await _view("trees")
	_swap(true)
	await super()
