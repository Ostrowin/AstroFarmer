class_name FarmLook
extends Node3D
## Nowy wygląd farmy (docs/Farma_nowy_styl_plan.md, kroki 2-4 i 6-10): miętowa ziemia ze ścieżką, szeroka trawa w grupach,
## budynki, uprawy, maszyny, drzewa, skały i flora (FarmFlora), góry w tle (FarmHorizon) oraz jezioro i źródło (FarmLake).
## Działa tylko z nowym wyglądem krainy (LandLook, F5 albo "-- look=new"). W starym wyglądzie niczego nie buduje,
## a po powrocie do starego oddaje dolinie jej ziemię, trawę i krzewy.
## Trawa jest tylko obrazem: sadzić można wszędzie jak dotąd, a na zajętych polach trawa znika (mapa pól).

const GROUND := preload("res://art/materials/farm_ground.gdshader")
const GRASS := preload("res://art/materials/farm_grass.gdshader")
const HUT := "res://art/models/buildings/farm_hut.scn"  # z tools/farm_models/build.gd
const ROCKET := "res://art/models/buildings/farm_rocket.scn"
const GATE := "res://art/models/buildings/farm_gate.scn"
const WORKSHOP := "res://art/models/buildings/farm_workshop.scn"
const GEAR_SPEED := 0.22                    # radiany na sekundę: pełny obrót w ok. 29 s
const OLD_GROUND := "ground_valley.tres"
const MachineLook := preload("res://scripts/farm/machine_look.gd")

const PATH_AREA := Rect2(-36, -38, 112, 112)  # metry: mapa ścieżek od domu do jeziora
const PATH_PX := 400
const PATCH_SIZE := 440.0                   # metry: mapa łat całej doliny
const PATCH_PX := 256
const CELL_HALF := 192                      # pola siatki od środka do brzegu mapy
const HOME_RADIUS := 46.0                   # dalej trawa z gotowych łat
const CHUNK := 8.0
const NEAR := 14.0                          # metry: dalej prostsze kępy
const FAR := 48.0                           # metry: dalej zostaje sam kolor ziemi
## Układ trawy przy domu i kolory ziemi są stałe, niezależne od świata gracza.
const LAYOUT := 4242

## Łaty koloru ustawione ręcznie wokół domu (środek, promień, kolor); dalej decyduje szum.
const SPOTS := [
	[Vector2(-3.4, 5.6), 4.2, 1], [Vector2(5.2, 10.0), 5.6, 2], [Vector2(-12.5, -5.0), 5.0, 2],
	[Vector2(-2.6, -8.0), 4.0, 1], [Vector2(-3.0, 15.5), 4.5, 2], [Vector2(12.0, 0.0), 4.5, 1], [Vector2(-10.0, 7.0), 3.6, 0],
]
## Ścieżki: punkty i połowa szerokości. Dolina i brama, rakieta, chatka, warsztat.
const PATHS := [
	[[Vector2(5.0, 30.0), Vector2(2.4, 21.0), Vector2(1.2, 14.0), Vector2(0.5, 9.0), Vector2(-0.9, 4.0), Vector2(-1.3, -2.0), Vector2(-0.5, -7.0), Vector2(0.0, -12.0)], 1.2],
	[[Vector2(0.4, 8.6), Vector2(-0.9, 9.0), Vector2(-2.2, 9.3)], 0.9],
	[[Vector2(-1.1, 1.0), Vector2(-3.6, 2.6), Vector2(-6.4, 2.7), Vector2(-8.0, 1.0)], 0.95],
	[[Vector2(-6.4, 2.7), Vector2(-9.0, 3.4), Vector2(-11.2, 2.6)], 0.8],
]
## Od końca pierwszej ścieżki do plaży nad jeziorem. Osobno, bo układ gajów liczy się od ścieżek przy domu.
const LAKE_PATH := [[Vector2(5.0, 29.0), Vector2(6.6, 38.0), Vector2(3.2, 48.0), Vector2(3.8, 58.0), Vector2(5.2, 68.0)], 1.35]
## Dawne pole: trawa rośnie tu w luźnych grupach (decyzja autora z 2026-12-27), gracz sadzi, gdzie chce.
const FIELD := Rect2(0.2, -13.0, 7.4, 16.6)
## Bez trawy: ganek chatki, lądowisko.
const PORCH := Rect2(-9.7, -1.2, 3.4, 2.1)
const PAD := Vector2(-4, 9.5)
const PAD_R := 2.7
## Trawa B wybrana przez autora: część grup, która zostaje, i kępy na metr kwadratowy.
const KEEP := 0.8
const DENSITY := 5.0
## Dzisiejsze drzewa, skały, krzewy i góry doliny: w nowym wyglądzie znikają razem z kolizją.
const OLD_NATURE := ["Trees", "Rocks", "TreeScatter", "GroveScatter", "RockScatter", "HillTrees", "ShrubScatter", "Mountains"]
## Mięta, fiolet, koral.
const TIP: Array[Color] = [Color("40cc98"), Color("9a68e6"), Color("f87c5e")]
const ROOT: Array[Color] = [Color("178a80"), Color("5038a8"), Color("b04468")]

var active := false
## Tylko menu główne: miejsce (x, z) -> czy kamera je widzi. Trawa poza kadrem wtedy nie powstaje, więc gra startuje szybciej.
var grass_view := Callable()

var _valley: Node3D
var _farm: Farm
var _day_night: DayNight
var _ground_mat: ShaderMaterial
var _near_mat: ShaderMaterial
var _far_mat: ShaderMaterial
var _old_ground := {}  # siatka ziemi -> jej materiał sprzed podmiany
var _grass: Node3D
var _flora: FarmFlora
var _horizon: FarmHorizon
var _lake: FarmLake
var _glowing: FarmNight
var _old_ponds: Array[Node3D] = []
var _home_paths := 0   # tyle pierwszych odcinków to ścieżki przy domu
var _rooted := {}      # pola pod pniami, skałami i wodą
var _lake_cells := {}
var _hut: Node3D
var _pod: LandingPod
var _gate: Node3D
var _workshop: Node3D
var _gear: Node3D
var _old_bench: Array[Node3D] = []       # stary model warsztatu
var _solid: Array[CollisionShape3D] = [] # kolizja łap bramy i klucza warsztatu, tylko w nowym wyglądzie
var _lit: Array[ShaderMaterial] = []     # materiały budynków z parametrem lit (noc)
var _lamps: Array[OmniLight3D] = []
var _night := -1.0
var _segments: Array = []
var _soil := {}        # pole 0,5 m -> czy jest tam goła ziemia
var _cells: Image
var _cells_tex: ImageTexture
var _taken := {}       # pole siatki -> 1 zajęte, 0,5 tuż przy uprawie
var _near_mesh: ArrayMesh
var _far_mesh: ArrayMesh
var _big := _noise(11, 0.017)
var _tone := _noise(23, 0.02)
var _groups := _noise(37, 0.09)


func setup(valley: Node3D, farm: Farm, day_night: DayNight) -> void:
	_valley = valley
	_farm = farm
	_day_night = day_night
	_farm.changed.connect(_update_cells)
	for node in _valley.get_children():
		if node.is_in_group("water"):
			_old_ponds.append(node as Node3D)
	_follow()


func _process(delta: float) -> void:
	_follow()
	if active:
		_light_buildings(GameState.night_amount(GameState.time_of_day))
		_gear.rotate_z(-GEAR_SPEED * delta)


func _exit_tree() -> void:
	CropLook.close()
	MachineLook.close()
	LandFlora.close()


## Czy trawa już stoi (powstaje dwie klatki fizyki po włączeniu).
func has_grass() -> bool:
	return _grass != null


## Czy na polu siatki trawa jest wyłączona.
func is_cell_taken(cell: Vector2i) -> bool:
	return _taken.get(cell, 0.0) == 1.0


## Czy na polu stoi pień albo skała (trawa tam nie rośnie).
func is_cell_rooted(cell: Vector2i) -> bool:
	return _rooted.has(cell)


## Pole tuż przy uprawie: trawa niska i miętowa.
func is_cell_low(cell: Vector2i) -> bool:
	return _taken.get(cell, 0.0) == 0.5


func _follow() -> void:
	var on := _day_night != null and _day_night.is_look_new()
	if on != active:
		active = on
		_switch()


func _switch() -> void:
	CropLook.active = active
	MachineLook.active = active
	for node in _farm.placed():
		if node is DroneDock or node is MushroomLog or node is RicePaddy:
			node.refresh_look()
	for plant in _farm.plants():
		plant.refresh_look()
	_switch_nature()
	if active and _ground_mat == null:
		_make_materials()
		_add_flora()
		_build_grass()
		_hut = _load_building(HUT)
		_valley.get_node("Hut").add_child(_hut)
		_pod = _valley.get_node("LandingPod") as LandingPod
		_pod.add_rocket(_load_building(ROCKET))
		_add_gate()
		_add_workshop()
		_glowing = FarmNight.new()
		_glowing.name = "FarmNight"
		add_child(_glowing)
		_glowing.setup(_valley, [_near_mat, _far_mat], _ground_mat, _lake.water())
	if active:
		_update_cells()
		for mi: MeshInstance3D in _valley.find_children("*", "MeshInstance3D", true, false):
			if mi.material_override and mi.material_override.resource_path.ends_with(OLD_GROUND):
				_old_ground[mi] = mi.material_override
				mi.material_override = _ground_mat
	else:
		for mi: MeshInstance3D in _old_ground:
			mi.material_override = _old_ground[mi]
		_old_ground.clear()
	if _grass:
		_grass.visible = active
	if _hut:
		_hut.visible = active
		for part: String in ["Model", "LampLight"]:
			(_valley.get_node("Hut/" + part) as Node3D).visible = not active
	if _pod:
		_pod.show_rocket(active)
	if _gate:
		_gate.visible = active
		for part: String in ["Model", "Glow"]:
			(_valley.get_node("ExpeditionGate/" + part) as Node3D).visible = not active
	if _workshop:
		_workshop.visible = active
		for part in _old_bench:
			part.visible = not active
	for shape in _solid:
		shape.disabled = not active
	var bio := _valley.get_node_or_null("Bioluminescence") as Bioluminescence
	if bio:
		bio.set_ground_hidden(active)
		bio.set_air_hidden(active)
	if _glowing:
		_glowing.visible = active


# --- Drzewa, skały i flora ------------------------------------------------------------

## Wyłączony węzeł zabiera swoje ciała z fizyki, więc stare pnie nie blokują drogi ani sadzenia.
func _switch_nature() -> void:
	for part: String in OLD_NATURE:
		var node := _valley.get_node_or_null(part) as Node3D
		if node:
			node.visible = not active
			node.process_mode = Node.PROCESS_MODE_DISABLED if active else Node.PROCESS_MODE_INHERIT
	# Stawy wychodzą też z grupy "water": dron szuka w niej najbliższej wody.
	for pond in _old_ponds:
		pond.visible = not active
		pond.process_mode = Node.PROCESS_MODE_DISABLED if active else Node.PROCESS_MODE_INHERIT
		if active:
			pond.remove_from_group("water")
		else:
			pond.add_to_group("water")
	if _lake:
		_lake.set_wet(active)
	for node: Node3D in [_flora, _horizon, _lake]:
		if node:
			node.visible = active
			node.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED


func _add_flora() -> void:
	_clear_lake()
	_flora = FarmFlora.new()
	_flora.name = "FarmFlora"
	_valley.add_child(_flora)
	var hills := _valley.get_node("Hills") as TerrainRing
	_flora.build(func(p: Vector2) -> float: return path_edge(p, _home_paths), _ponds(), hills)
	_horizon = FarmHorizon.new()
	_horizon.name = "FarmHorizon"
	_valley.add_child(_horizon)
	_horizon.build(hills, (_day_night.get_parent().get_node("WorldEnvironment") as WorldEnvironment).environment)
	_lake = FarmLake.new()
	_lake.name = "FarmLake"
	_valley.add_child(_lake)
	_lake.build((_day_night.get_parent().get_node("WorldEnvironment") as WorldEnvironment).environment, _day_night)
	_lake.set_wet(true)
	_flora.make_room(_player_things(), {})
	_rooted = _bare_cells()
	for cell: Vector2i in _rooted:
		_set_cell(cell, Color.WHITE)
	_cells_tex.update(_cells)


## Uprawy i budowle gracza: Vector3(x, z, promień).
func _player_things() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for node in _farm.placed():
		var p := node.global_position
		out.append(Vector3(p.x, p.z, 0.7 if node is Plant else 1.9))
	return out


## Miejsca dawnych stawów: układ gajów liczy się od nich, żeby drzewa zostały tam, gdzie były.
func _ponds() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for node in _old_ponds:
		out.append(Vector2(node.position.x, node.position.z))
	return out


## Stary zapis: to, co gracz miał w miejscu jeziora, wraca do magazynu.
func _clear_lake() -> void:
	_farm.clear_area(func(p: Vector3) -> bool: return LakeShape.covers(Vector2(p.x, p.z), 1.0) or Vector2(p.x, p.z).distance_to(FarmLake.SPRING) < 1.6)


## Pola bez trawy: pnie i skały, jezioro z plażą, źródło i ścieżka nad wodę.
func _bare_cells() -> Dictionary:
	var out := _flora.rooted_cells()
	if _lake_cells.is_empty():
		for x in range(-122, 124):
			for y in range(56, CELL_HALF):
				if LakeShape.covers(Vector2(x + 0.5, y + 0.5), -0.3 * LakeShape.beach((Vector2(x + 0.5, y + 0.5) - LakeShape.CENTER).angle())):
					_lake_cells[Vector2i(x, y)] = true
		for i in range(_home_paths, _segments.size()):
			var s: Array = _segments[i]
			var box := Rect2(s[0], Vector2.ZERO).expand(s[1]).grow(2.0)
			for x in range(floori(box.position.x), ceili(box.end.x)):
				for y in range(floori(box.position.y), ceili(box.end.y)):
					var p := Vector2(x + 0.5, y + 0.5)
					if p.distance_to(Geometry2D.get_closest_point_to_segment(p, s[0], s[1])) < float(s[2]):
						_lake_cells[Vector2i(x, y)] = true
	out.merge(_lake_cells)
	return out


# --- Budynki ----------------------------------------------------------------------

## Nowy model, potem dziecko starego budynku: miejsce, kolizja, grupy i obwódka zostają.
func _load_building(path: String) -> Node3D:
	var node := (load(path) as PackedScene).instantiate() as Node3D
	node.name = "FarmModel"
	for child in node.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = (child as MeshInstance3D).mesh if child is MeshInstance3D else (child as MultiMeshInstance3D).multimesh.mesh
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i) as ShaderMaterial
			if m and not _lit.has(m):
				_lit.append(m)
	# Dym: kłęby rusza shader. Pozycje ustawiamy tutaj, bo narzędzie bez karty graficznej ich nie zapisuje.
	for child in node.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := (child as MultiMeshInstance3D).multimesh
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D())
	for child in node.find_children("*", "OmniLight3D", true, false):
		_lamps.append(child as OmniLight3D)
	_night = -1.0
	return node


func _add_gate() -> void:
	var place := _valley.get_node("ExpeditionGate")
	_gate = _load_building(GATE)
	place.add_child(_gate)
	for side: float in [-1.0, 1.0]:
		var shape := CylinderShape3D.new()
		shape.radius = 0.72
		shape.height = 1.9
		_add_solid(place, "CollisionPawLeft" if side < 0.0 else "CollisionPawRight", shape, Vector3(2.12 * side, 0.95, 0))


## Zębatka kręci się w _process. Klucz stoi obok stołu, więc ma własną kolizję, aż do blatu, żeby nikt nie utknął w szparze.
func _add_workshop() -> void:
	var place := _valley.get_node("Workbench")
	for child in place.get_children():
		if child is Node3D and not child is CollisionShape3D:
			_old_bench.append(child)
	_workshop = _load_building(WORKSHOP)
	_gear = _workshop.get_node("Gear")
	place.add_child(_workshop)
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.88, 2.1, 0.42)
	_add_solid(place, "CollisionWrench", shape, Vector3(-1.48, 1.05, 0.3))


func _add_solid(place: Node, label: String, shape: Shape3D, at: Vector3) -> void:
	var node := CollisionShape3D.new()
	node.name = label
	node.shape = shape
	node.position = at
	place.add_child(node)
	_solid.append(node)


## Okna i lampy: 0 = dzień, 1 = noc. Meta `day` = ile światła zostaje w dzień (portal).
func _light_buildings(night: float) -> void:
	if absf(night - _night) < 0.002:
		return
	_night = night
	for m in _lit:
		m.set_shader_parameter("lit", night)
	for lamp in _lamps:
		lamp.light_energy = lerpf(lamp.get_meta("day", 0.0), lamp.get_meta("power"), night)
		lamp.visible = lamp.light_energy > 0.01


# --- Zajęte pola ----------------------------------------------------------------

func _update_cells() -> void:
	if not active or _cells == null:
		return
	var now := {}
	for node in _farm.placed():
		var cell := Farm.cell_of(node.global_position)
		# Kłoda, pole ryżu i dok są szersze niż jedno pole.
		var wide := 0 if node is Plant else 1
		for x in range(-wide, wide + 1):
			for y in range(-wide, wide + 1):
				now[cell + Vector2i(x, y)] = 1.0
		if node is Plant:
			for x in range(-1, 2):
				for y in range(-1, 2):
					now.get_or_add(cell + Vector2i(x, y), 0.5)
	if _flora and _flora.make_room(_player_things(), now):
		var rooted := _bare_cells()
		for cell: Vector2i in _rooted:
			if not rooted.has(cell):
				_set_cell(cell, Color.BLACK)
		_rooted = rooted
		_cells_tex.update(_cells)
	if now == _taken:
		return
	for cell: Vector2i in _taken:
		_set_cell(cell, Color.WHITE if _rooted.has(cell) else Color.BLACK)
	for cell: Vector2i in now:
		_set_cell(cell, Color.WHITE if _rooted.has(cell) else Color(now[cell], 0, 0))
	_taken = now
	_cells_tex.update(_cells)


func _set_cell(cell: Vector2i, color: Color) -> void:
	var at := cell + Vector2i(CELL_HALF, CELL_HALF)
	if at.x >= 0 and at.y >= 0 and at.x < CELL_HALF * 2 and at.y < CELL_HALF * 2:
		_cells.set_pixelv(at, color)


# --- Ziemia -----------------------------------------------------------------------

func _make_materials() -> void:
	for path: Array in PATHS + [LAKE_PATH]:
		if path == LAKE_PATH:
			_home_paths = _segments.size()
		var curve := Curve2D.new()
		var pts: Array = path[0]
		for i in pts.size():
			var dir: Vector2 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) * 0.18
			curve.add_point(pts[i], -dir, dir)
		var baked := curve.tessellate(3, 6.0)
		for i in baked.size() - 1:
			_segments.append([baked[i], baked[i + 1], path[1]])
	_ground_mat = ShaderMaterial.new()
	_ground_mat.shader = GROUND
	_ground_mat.set_shader_parameter("path_map", ImageTexture.create_from_image(_paint_paths()))
	_ground_mat.set_shader_parameter("patch_map", ImageTexture.create_from_image(_paint_patches()))
	_ground_mat.set_shader_parameter("path_rect", Vector4(PATH_AREA.position.x, PATH_AREA.position.y, PATH_AREA.size.x, PATH_AREA.size.y))
	_ground_mat.set_shader_parameter("patch_size", PATCH_SIZE)
	_cells = Image.create_empty(CELL_HALF * 2, CELL_HALF * 2, false, Image.FORMAT_R8)
	_cells_tex = ImageTexture.create_from_image(_cells)
	_near_mat = _grass_mat(0.45)
	_far_mat = _grass_mat(0.0)


func _grass_mat(paint: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = GRASS
	m.set_shader_parameter("cell_map", _cells_tex)
	m.set_shader_parameter("cell_half", float(CELL_HALF))
	m.set_shader_parameter("paint", paint)
	return m


## 0,5 = brzeg, w górę do środka ścieżki. Liczy tylko piksele blisko każdego odcinka.
func _paint_paths() -> Image:
	var image := Image.create_empty(PATH_PX, PATH_PX, false, Image.FORMAT_L8)
	var step := PATH_AREA.size.x / PATH_PX
	var best := PackedFloat32Array()
	best.resize(PATH_PX * PATH_PX)
	best.fill(4.2)
	for s: Array in _segments:
		var box := Rect2(s[0], Vector2.ZERO).expand(s[1]).grow(float(s[2]) + 4.2)
		var from := Vector2i(((box.position - PATH_AREA.position) / step).floor()).clampi(0, PATH_PX - 1)
		var to := Vector2i(((box.end - PATH_AREA.position) / step).ceil()).clampi(0, PATH_PX - 1)
		for y in range(from.y, to.y + 1):
			for x in range(from.x, to.x + 1):
				var p := PATH_AREA.position + Vector2(x + 0.5, y + 0.5) * step
				var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, s[0], s[1])) - float(s[2])
				var i := y * PATH_PX + x
				if d < best[i]:
					best[i] = d
	for y in PATH_PX:
		for x in PATH_PX:
			var v := clampf(0.5 - best[y * PATH_PX + x] * 0.12, 0.0, 1.0)
			image.set_pixel(x, y, Color(v, v, v))
	image.generate_mipmaps()
	return image


func _paint_patches() -> Image:
	var image := Image.create_empty(PATCH_PX, PATCH_PX, false, Image.FORMAT_RGB8)
	for y in PATCH_PX:
		for x in PATCH_PX:
			var p := (Vector2(x + 0.5, y + 0.5) / PATCH_PX - Vector2(0.5, 0.5)) * PATCH_SIZE
			image.set_pixel(x, y, Color(1.0 if _kind(p) == 1 else 0.0, _tone.get_noise_2dv(p) * 0.5 + 0.5, 0))
	image.generate_mipmaps()
	return image


## Odległość od brzegu ścieżki w metrach, ujemna = na ścieżce.
func path_edge(p: Vector2, count := -1) -> float:
	var best := 1e9
	for s: Array in _segments if count < 0 else _segments.slice(0, count):
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, s[0], s[1])) - s[2])
	return best


## 0 = mięta, 1 = fiolet, 2 = koral.
func _kind(p: Vector2) -> int:
	if p.length_squared() < 625.0:
		for spot: Array in SPOTS:
			if p.distance_to(spot[0]) < float(spot[1]) + _groups.get_noise_2dv(p) * 1.2:
				return spot[2]
	var v := _big.get_noise_2dv(p) * 0.5 + 0.5
	return 1 if v > 0.62 else (2 if v < 0.38 else 0)


## Kolor główny, a w nim małe skupiska drugiego koloru.
func _mixed(kind: int, p: Vector2) -> int:
	if _groups.get_noise_2dv(p * 5.0 + Vector2(300, 90)) < 0.2:
		return kind
	return [1, 0, 1][kind] if _groups.get_noise_2dv(p * 0.7 - Vector2(200, 0)) > 0.0 else [2, 2, 0][kind]


# --- Trawa ------------------------------------------------------------------------

func _build_grass() -> void:
	# Kolizje doliny są gotowe do zapytań dopiero po kroku fizyki.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	var start := Time.get_ticks_msec()
	_near_mesh = _tuft(6, 3, _near_mat)
	_far_mesh = _tuft(3, 2, _far_mat)
	var grass := Node3D.new()
	grass.name = "Grass"
	grass.visible = active
	_home_grass(grass)
	if not grass_view.is_valid():
		_wild_grass(grass)
	add_child(grass)
	_grass = grass
	_soil.clear()
	if OS.is_debug_build():
		print("FarmLook: grass built in %d ms" % (Time.get_ticks_msec() - start))


## Goła ziemia doliny: bez budynku, stawu, skały i pnia. Rośliny, budowle i gracz się nie liczą.
func _is_soil(p: Vector2) -> bool:
	var key := Vector2i((p * 2.0).floor())
	if not _soil.has(key):
		var at := (Vector2(key) + Vector2(0.5, 0.5)) * 0.5
		var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, 40, at.y), Vector3(at.x, -4, at.y), 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		var node: Node = hit.get("collider")
		_soil[key] = node != null and (node.is_in_group("soil") or not _valley.is_ancestor_of(node))
	return _soil[key]


func _is_free(p: Vector2) -> bool:
	return not PORCH.has_point(p) and p.distance_to(PAD) > PAD_R and path_edge(p) > 0.12 and _is_soil(p)


## Przy domu: grupy przy brzegu ścieżki, budynku, skały albo pola, dalej wielkie plamy z polanami, i wąski pas wzdłuż ścieżek.
## Zwraca: kwadrat -> lista [Transform3D, kolor, jasność].
func home_tufts() -> Dictionary:
	var tufts := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = LAYOUT
	for i in 3400:
		var c := Vector2.from_angle(rng.randf() * TAU) * HOME_RADIUS * sqrt(rng.randf())
		var keep := rng.randf()
		var size := rng.randf()
		if keep > KEEP:
			continue
		var r := _group_radius(c, size)
		if r == 0.0 or (grass_view.is_valid() and not grass_view.call(c)):
			continue
		var kind := _kind(c)
		var far := clampf((c.length() - 26.0) / 26.0, 0.0, 1.0)
		var own := RandomNumberGenerator.new()
		own.seed = LAYOUT + i
		for j in int(PI * r * r * DENSITY * lerpf(1.0, 0.18, far)):
			var q := sqrt(own.randf())
			var p := c + Vector2.from_angle(own.randf() * TAU) * r * q
			var yaw := own.randf() * TAU
			# Środek grupy wyższy niż brzeg: zwarta kępa, a nie pojedyncze źdźbła.
			var s := own.randf_range(0.8, 1.15) * lerpf(1.2, 0.62, q * q) * lerpf(1.0, 1.9, far)
			var shade := own.randf_range(0.88, 1.1)
			if _is_free(p):
				_add_tuft(tufts, p, yaw, s, _mixed(kind, p), shade)
	for i in _segments.size():
		var a: Vector2 = _segments[i][0]
		var b: Vector2 = _segments[i][1]
		if grass_view.is_valid() and not grass_view.call(a):
			continue
		var side := (b - a).normalized().orthogonal()
		var own := RandomNumberGenerator.new()
		own.seed = LAYOUT + 90000 + i
		for j in int(a.distance_to(b) * DENSITY * 2.4):
			var along := a.lerp(b, own.randf())
			var hand := 1.0 if own.randf() < 0.5 else -1.0
			var strength := _groups.get_noise_2dv(along * 2.6 + Vector2(hand * 40.0, 0))
			var width := lerpf(0.25, 1.0, clampf(strength + 0.5, 0.0, 1.0))
			var spread := own.randf()
			var p: Vector2 = along + side * hand * (float(_segments[i][2]) + 0.16 + spread * spread * width)
			var yaw := own.randf() * TAU
			var s := own.randf_range(0.5, 0.95)
			var shade := own.randf_range(0.88, 1.1)
			if strength >= -0.24 and p.length() < 34.0 and _is_free(p):
				_add_tuft(tufts, p, yaw, s, _mixed(_kind(p), p), shade)
	return tufts


func _home_grass(root: Node3D) -> void:
	var tufts := home_tufts()
	for cell: Vector2i in tufts:
		var center := Vector3((cell.x + 0.5) * CHUNK, 0, (cell.y + 0.5) * CHUNK)
		_place(root, center, 0.0, _multimeshes(tufts[cell], center))


func _group_radius(c: Vector2, size: float) -> float:
	var home := c.length()
	var edge := path_edge(c)
	var g := _groups.get_noise_2dv(c)
	if FIELD.grow(1.3).has_point(c) and edge > 1.5:
		return lerpf(0.9, 1.7, size) if _groups.get_noise_2dv(c * 0.9 + Vector2(50, 0)) > 0.02 else 0.0
	if edge > 0.45 and edge < 1.5 and home < 30.0 and g > -0.12:
		return lerpf(0.7, 1.3, size)
	if absf(c.distance_to(PAD) - PAD_R - 0.7) < 0.5 and g > -0.1:
		return lerpf(0.6, 1.0, size)
	if home < 24.0:
		for k in 8:
			if not _is_soil(c + Vector2.from_angle(k * TAU / 8.0) * 1.3):
				return lerpf(0.8, 1.4, size)
	if home > 13.0 and _groups.get_noise_2dv(c * 0.45) > 0.12 and edge > 2.5:
		return lerpf(1.6, 2.6, size)
	return 0.0


func _add_tuft(tufts: Dictionary, p: Vector2, yaw: float, s: float, kind: int, shade: float) -> void:
	var t := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), Vector3(p.x, -0.03, p.y))
	(tufts.get_or_add(Vector2i((p / CHUNK).floor()), []) as Array).append([t, kind, shade])


## Reszta doliny: kilka gotowych łat powtarzanych w plamach szumu. Wspólne siatki, więc tanio w pamięci i przy starcie.
func _wild_grass(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = LAYOUT + 7
	var patches := []
	for kind in 3:
		for variant in 4:
			var list := []
			for blob in 3:
				var c := Vector2.from_angle(blob * TAU / 3.0 + rng.randf()) * rng.randf_range(1.6, 3.2)
				var r := rng.randf_range(1.5, 2.6)
				for j in int(PI * r * r * 1.3):
					var q := sqrt(rng.randf())
					var p := c + Vector2.from_angle(rng.randf() * TAU) * r * q
					var s := rng.randf_range(1.3, 1.9) * lerpf(1.15, 0.65, q * q)
					var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(p.x, -0.03, p.y))
					list.append([t, _mixed(kind, p + Vector2(variant * 60.0, blob * 30.0)), rng.randf_range(0.88, 1.1)])
			patches.append(_multimeshes(list, Vector3.ZERO))
	var half := int(CELL_HALF / CHUNK)
	for x in range(-half, half):
		for y in range(-half, half):
			var c := (Vector2(x, y) + Vector2(0.5, 0.5)) * CHUNK + Vector2(rng.randf_range(-2, 2), rng.randf_range(-2, 2))
			var pick := rng.randi() % 4
			var yaw := rng.randf() * TAU
			if c.length() < HOME_RADIUS + 5.0 or _groups.get_noise_2dv(c * 0.45) < 0.06:
				continue
			if LakeShape.from_water(c) < -4.0:
				continue
			_place(root, Vector3(c.x, 0, c.y), yaw, patches[_kind(c) * 4 + pick])


## [siatka z bliska, siatka z daleka]: z daleka co druga kępa, prostsza i większa.
func _multimeshes(list: Array, center: Vector3) -> Array:
	var out := []
	for far: bool in [false, true]:
		var step := 2 if far else 1
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = _far_mesh if far else _near_mesh
		mm.instance_count = ceili(list.size() / float(step))
		for n in mm.instance_count:
			var tuft: Array = list[n * step]
			var t: Transform3D = tuft[0]
			t.origin -= center
			mm.set_instance_transform(n, t.scaled_local(Vector3.ONE * 1.4) if far else t)
			mm.set_instance_color(n, (TIP[tuft[1]] * float(tuft[2])).srgb_to_linear())
			mm.set_instance_custom_data(n, ROOT[tuft[1]].srgb_to_linear())
		out.append(mm)
	return out


func _place(root: Node3D, at: Vector3, yaw: float, meshes: Array) -> void:
	for far in 2:
		var node := MultiMeshInstance3D.new()
		node.multimesh = meshes[far]
		node.position = at
		node.rotation.y = yaw
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_begin = NEAR if far else 0.0
		node.visibility_range_end = FAR if far else NEAR
		root.add_child(node)


## Kępa szerokich, wygiętych źdźbeł. UV.y = wysokość.
func _tuft(blades: int, segments: int, material: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for b in blades:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, b * TAU / float(blades) + rng.randf_range(-0.3, 0.3))
		var side := dir.cross(Vector3.UP)
		var height := rng.randf_range(0.42, 0.66)
		var lean := rng.randf_range(0.2, 0.42)
		var start := dir * rng.randf_range(0.02, 0.12)
		var normal := (Vector3.UP * 0.6 - dir).normalized()
		var rows := []
		for k in segments + 1:
			var t := k / float(segments)
			rows.append([start + dir * lean * t * t + Vector3.UP * height * (t - 0.3 * t * t), 0.075 * (1.0 - pow(t, 2.6)) + 0.004, t])
		for k in segments:
			var a: Array = rows[k]
			var c: Array = rows[k + 1]
			for v: Array in [[a, -1], [a, 1], [c, 1], [a, -1], [c, 1], [c, -1]]:
				st.set_normal(normal)
				st.set_uv(Vector2(0.5 + 0.5 * v[1], v[0][2]))
				st.add_vertex((v[0][0] as Vector3) + side * float(v[0][1]) * float(v[1]))
	st.set_material(material)
	return st.commit()


static func _noise(noise_seed: int, frequency: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = noise_seed
	n.frequency = frequency
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.fractal_octaves = 2
	return n
