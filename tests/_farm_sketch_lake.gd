extends "res://tests/_farm_sketch_hut.gd"
## SZKIC (krok 8 farmy): olbrzymie jezioro na południu doliny zamiast siedmiu małych stawów, a przy domu małe źródło. Gra bez zmian.
##   Godot ... --fixed-fps 60 res://tests/_farm_sketch_lake.tscn -- look=new out=FOLDER
## Po "--": only=shore,wide,isle,home,spring,high,... (kadry, z końcówką _old dzisiejsze), measure (czas karty: stare i nowe).

const Shapes := preload("res://tools/farm_models/horizon.gd")
const LAKE := preload("res://art/materials/land_lake.gdshader")
const WATER := preload("res://art/materials/land_water.gdshader")
const BANK := [["a8809c", "ecccd8"], ["48496a", "9898b4"], ["6a3cc0", "c090ff"], ["ff8cc0", "ffd8ec"], ["1c7f9a", "4cd0d0"], ["1f9a78", "4fe0a4"]]
const REED := [["1c7f9a", "4cd0d0"], ["8a50f0", "e0a0ff"]]
const CENTER := Vector2(2, 124)
const SPRING := Vector2(8, 5)
## Dwie z sześciu polan leżą dziś w miejscu jeziora: przenoszą się na zachód i północ. Pozostałe cztery zostają.
const NEW_GLADES := [[Vector2(-128, -8), 19.0], [Vector2(16, -120), 16.0]]
const BIG := 8.0  # tyle metrów wolnego dookoła potrzebuje duża budowla, np. kopuła

var _lake: Node3D
var _lake_mat: ShaderMaterial
var _hidden: Array[Node3D] = []


func _build() -> void:
	super()
	GameState.structures = []
	var tools := player.find_children("*", "PlayerInteraction", true, false)[0]
	(tools.get("_grid") as Node3D).visible = false
	(tools.get("_ghost") as Node3D).visible = false
	SHOT_LIST["home"] = [Vector3(0.5, 3.4, -2.5), Vector3(3.0, 1.6, 40.0), Vector2(1.6, 3.6), 60.0, "day"]
	SHOT_LIST["shore"] = [Vector3(7.0, 3.6, 50.0), Vector3(-3.0, 4.6, 110.0), Vector2(5.2, 57.0), 62.0, "day"]
	SHOT_LIST["shoredusk"] = SHOT_LIST["shore"].slice(0, 4) + ["dusk"]
	SHOT_LIST["shorenight"] = SHOT_LIST["shore"].slice(0, 4) + ["night"]
	SHOT_LIST["wide"] = [Vector3(-66.0, 5.0, 74.0), Vector3(20.0, 3.4, 124.0), Vector2(-62.0, 78.0), 64.0, "day"]
	SHOT_LIST["widenight"] = SHOT_LIST["wide"].slice(0, 4) + ["night"]
	SHOT_LIST["high"] = [Vector3(0.0, 62.0, -28.0), Vector3(0.0, 0.0, 86.0), Vector2(0.0, 5.0), 62.0, "day"]
	SHOT_LIST["north"] = [Vector3(30.0, 4.0, 186.0), Vector3(2.0, 9.0, 60.0), Vector2(26.0, 181.0), 62.0, "day"]
	SHOT_LIST["spring"] = [Vector3(5.2, 2.0, 8.6), Vector3(8.1, 0.95, 4.8), Vector2(6.2, 5.6), 46.0, "day"]
	SHOT_LIST["springnight"] = SHOT_LIST["spring"].slice(0, 4) + ["night"]
	SHOT_LIST["yard"] = [Vector3(1.5, 2.9, 12.5), Vector3(8.5, 0.8, -4.0), Vector2(3.0, 7.6), 56.0, "day"]
	SHOT_LIST["map"] = [Vector3(0.0, 372.0, 0.1), Vector3(0.0, 0.0, 0.0), Vector2(0.0, 5.0), 58.0, "day"]
	for id: String in ["home", "shore", "high", "yard", "map"]:
		SHOT_LIST[id + "_old"] = SHOT_LIST[id]
	var valley := level.get_node("Valley")
	var look := level.get_node("FarmLook") as FarmLook
	var flora := valley.get_node("FarmFlora") as FarmFlora
	_lake = Node3D.new()
	level.add_child(_lake)
	_lake.position = Vector3(CENTER.x, 0, CENTER.y)
	var bank := LandFlora.material("bank", BANK)
	_lake_mat = ShaderMaterial.new()
	_lake_mat.shader = LAKE
	_peaks()
	_mesh(_lake, Shapes.lake_bank(), bank)
	_mesh(_lake, Shapes.lake_water(), _lake_mat)
	# Wyspa z olbrzymim drzewem-meduzą: punkt, do którego chce się dojść wzrokiem.
	_mesh(_lake, Shapes.plain("island"), bank, Vector3(-26, 0, 4))
	_plant("jelly", 0, "jelly", Vector3(-26, 1.6, 4), 2.7, 0.4)
	_plant("coral", 2, "coral", Vector3(-19.5, 1.0, 8.5), 1.5, 0.4)
	_plant("curl", 0, "", Vector3(-31.5, 0.9, 9.0), 1.7, 2.6)
	for q: Array in [[-52, -30, 4.6], [-45, -36, 3.0], [-58, -22, 2.4], [16, -40, 3.6], [23, -36, 2.2], [40, -24, 4.0], [49, -28, 2.6], [62, 8, 5.0], [55, 16, 3.0], [-8, 34, 4.2], [-62, 14, 3.4], [6, -30, 1.7]]:
		var mi := _mesh(_lake, Shapes.plain("lily", int(absf(q[0])) % 3), bank, Vector3(q[0], 0.09, q[1]))
		mi.scale = Vector3(1, 0.62, 1) * float(q[2])
	# Kępy olbrzymich pędów i skały na brzegu, między nimi długie puste plaże.
	for q: Array in [[4.12, 2.2, 0.3], [4.17, 1.5, 2.8], [4.22, 2.7, 0.9], [5.35, 2.4, 1.4], [5.4, 1.6, 0.2], [2.6, 2.6, 0.5], [0.5, 2.0, 2.0], [0.56, 2.8, 0.4]]:
		var a: float = q[0]
		_plant("curl", 0, "", Vector3(cos(a), 0, sin(a)) * (Shapes.lake_shore(a) - 1.5), q[1], q[2])
	for q: Array in [[4.3, "boulder", 0, 1.9], [5.25, "pillar", 0, 1.3], [5.18, "boulder", 1, 1.5], [3.5, "boulder", 0, 2.2], [2.7, "pillar", 1, 1.5], [0.4, "boulder", 1, 2.1], [1.5, "boulder", 0, 1.8]]:
		var a: float = q[0]
		_plant(q[1], q[2], q[1], Vector3(cos(a), -0.05, sin(a)) * (Shapes.lake_shore(a) + 0.5), q[3], a * 3.0)
	# Źródło przy domu.
	var spring := Node3D.new()
	spring.position = Vector3(SPRING.x, 0, SPRING.y) - _lake.position
	spring.rotation.y = -0.7
	_lake.add_child(spring)
	_mesh(spring, Shapes.plain("spring"), bank)
	var wet := ShaderMaterial.new()
	wet.shader = WATER
	_mesh(spring, Shapes.water(0), wet, Vector3(0, 0.3, 0)).scale = Vector3(0.29, 1, 0.29)
	# W grze: gaje w jeziorze i w korytarzu widokowym od domu nie powstaną, trawa ominie wodę.
	for item in flora.items:
		var at: Vector2 = item["at"]
		var rel := at - CENTER
		var corridor := at.y > 26.0 and at.y < 74.0 and absf(at.x - 3.0) < 10.0 + (at.y - 26.0) * 0.3
		if rel.length() < Shapes.lake_shore(rel.angle()) + 4.0 or corridor or NEW_GLADES.any(func(g: Array) -> bool: return at.distance_to(g[0]) < float(g[1])):
			_hidden.append(item["node"])
	for node in valley.get_children():
		if node.is_in_group("water"):
			_hidden.append(node as Node3D)
	for x in range(-120, 121):
		for y in range(58, 192):
			var rel := Vector2(x + 0.5, y + 0.5) - CENTER
			if rel.length() < Shapes.lake_shore(rel.angle()) + 3.5:
				look._set_cell(Vector2i(x, y), Color.WHITE)
	for x in range(6, 10):
		for y in range(3, 7):
			look._set_cell(Vector2i(x, y), Color(0.5, 0, 0) if Vector2(x + 0.5, y + 0.5).distance_to(SPRING) > 1.3 else Color.WHITE)
	(look.get("_cells_tex") as ImageTexture).update(look.get("_cells"))
	print("znika drzew, skał i flory: %d" % (_hidden.size() - 7))
	_count_room(flora)


func _glades() -> Array:
	return FarmFlora.GLADES.filter(func(g: Array) -> bool: return not _in_lake(g[0], float(g[1]))) + NEW_GLADES


func _in_lake(p: Vector2, margin := 0.0) -> bool:
	var rel := p - CENTER
	return rel.length() < Shapes.lake_shore(rel.angle()) + margin


## Płaskie miejsce w dolinie (metry kwadratowe): dziś i z jeziorem; osobno miejsca, gdzie w promieniu BIG nic nie stoi.
func _count_room(flora: FarmFlora) -> void:
	var ponds: Array[Vector3] = []
	for node in level.get_node("Valley").get_children():
		if node.is_in_group("water"):
			ponds.append(Vector3((node as Node3D).position.x, (node as Node3D).position.z, 2.8))
	var homes := [Vector3(0, -14, 3.0), Vector3(-8, -3, 3.4), Vector3(-12, 1.2, 2.2), Vector3(-4, 9.5, 2.8)]
	for new: bool in [false, true]:
		var small := ScatterGrid.new(8.0)
		var taken: Array = homes + ([Vector3(SPRING.x, SPRING.y, 1.2)] if new else ponds)
		for item in flora.items:
			if item["solid"] and not (new and item["node"] in _hidden):
				taken.append(Vector3(item["at"].x, item["at"].y, item["radius"]))
		for t: Vector3 in taken:
			small.add(t.x, t.y, t.z)
		var plant := 0
		var big := 0
		for x in range(-190, 190, 2):
			for y in range(-190, 190, 2):
				var p := Vector2(x + 1, y + 1)
				if new and _in_lake(p, 3.0):
					continue
				if small.is_free(p.x, p.y):
					plant += 4
					if small.is_free(p.x, p.y, BIG) and not (new and _in_lake(p, BIG)):
						big += 4
		print("miejsce %s: do sadzenia %d m2, na duże budowle %d m2" % ["z jeziorem" if new else "dziś", plant, big])
	print("polany: ", _glades().size(), " z tego dawnych: ", _glades().size() - NEW_GLADES.size())


func _mesh(parent: Node3D, mesh: Mesh, mat: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if mat is ShaderMaterial and (mat as ShaderMaterial).shader in [LAKE, WATER] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


func _plant(kind: String, variant: int, palette: String, at: Vector3, size: float, yaw: float) -> void:
	var rows: Array = FarmFlora.PALETTES[palette] if palette != "" else REED
	var holder := Node3D.new()
	holder.position = at
	_lake.add_child(holder)
	LandFlora.place(holder, kind, variant, LandFlora.material(kind, rows), LandFlora.material(kind, rows, true), Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size)))
	for mi: MeshInstance3D in holder.get_children():  # większe rzeczy widać z dalej
		mi.visibility_range_begin *= maxf(size * 0.8, 1.0)
		mi.visibility_range_end *= maxf(size * 0.8, 1.0) * (1.6 if mi.name == "Lod2" else 1.0)


func _peaks() -> void:
	var list := PackedVector4Array()
	var tints := PackedColorArray()
	for e: Array in FarmHorizon.PLACES:
		var at := FarmHorizon.spot(e)
		if list.size() == 8:
			break
		if at.y < -200.0 and e[2] == "tower":
			continue
		var s: float = e[4]
		list.append({"tower": Vector4(at.x, at.y, 58.0 * s, [118.0, 80.0, 160.0][e[3]] * s), "shell": Vector4(at.x, at.y, 100.0 * s, 135.0 * s), "dome": Vector4(at.x, at.y, 62.0, 62.0)}[e[2]])
		var c: Color = {"tower": Color("b088d0"), "shell": Color("e0c4ee"), "dome": Color("7a40d8")}[e[2]]
		c.a = 0.0 if e[2] == "tower" else 1.0
		tints.append(c)
	while list.size() < 8:
		list.append(Vector4.ZERO)
		tints.append(Color.BLACK)
	_lake_mat.set_shader_parameter("peaks", list)
	_lake_mat.set_shader_parameter("peak_tint", tints)
	_lake_mat.set_shader_parameter("peak_count", 8)


func _process(_delta: float) -> void:
	if _lake_mat and env and dn and dn.look:
		var low := env.fog_light_color.srgb_to_linear() * env.fog_light_energy
		var top := dn.look.color("top", GameState.night_amount(GameState.time_of_day)).srgb_to_linear()
		_lake_mat.set_shader_parameter("sky_low", Vector3(low.r, low.g, low.b))
		_lake_mat.set_shader_parameter("sky_top", Vector3(top.r, top.g, top.b))


func _swap(new: bool) -> void:
	super(true)
	if _lake:
		_lake.visible = new
		for node in _hidden:
			node.visible = not new


## Widok mapy: z tak wysoka wszystko byłoby za mgłą i poza zasięgiem widoczności, więc na ten jeden kadr oba znikają.
func _map(on: bool) -> void:
	env.fog_enabled = not on
	if not on:
		return
	for mi: GeometryInstance3D in level.find_children("*", "GeometryInstance3D", true, false):
		if mi.name == "Lod2":
			mi.visibility_range_begin = 0.0
			mi.visibility_range_end = 0.0
	for g: Array in _glades():
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = float(g[1]) - 1.0
		torus.outer_radius = float(g[1])
		ring.mesh = torus
		var ink := StandardMaterial3D.new()
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.albedo_color = Color("fff6c0")
		ring.material_override = ink
		ring.position = Vector3(g[0].x, 1.0, g[0].y) - _lake.position
		_lake.add_child(ring)


func _view(id: String) -> void:
	_swap(not id.ends_with("old"))
	if id.begins_with("map"):
		_map(true)  # robić jako ostatni kadr
	await super(id)


## Pełna farma: pole, dom i brzeg jeziora, stare i nowe na przemian.
func _measure() -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for view: Array in [["play", "day"], ["home", "day"], ["home", "night"], ["shore", "day"], ["shore", "night"], ["wide", "day"], ["wide", "night"]]:
		if view[0] in ["shore", "wide"]:
			await _view(view[0] if view[1] == "day" else view[0] + "night")
		else:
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
		for key: String in sums:
			print("%s %s, %s: %s ms" % [view[0], view[1], key, sums[key]])
