class_name BiomeTerrain
extends Node3D
## Wspólna podstawa terenów wypraw (Grzybowy Las, Bagna Mgieł, Mroźne Szczyty): mapa wysokości
## 257 x 257 punktów co `cell` m (2^n + 1, dobre dla Jolt), siatka z normalnymi z różnic wysokości,
## kolizja HeightMapShape3D, niewidzialne ściany na brzegu pola gry i zapytania o wysokość.
## Podklasa losuje układ i liczy height_at(x, z); po zbudowaniu siatki zapytania czytają `_grid`
## (dokładna wysokość widocznej ziemi). Poza siatką height_at liczy dalej ten sam wzór
## (tak stoją góry tła z MountainRange).

## Połowa boku obszaru gry (dalej teren rośnie w wał i stoją ściany).
@export var half_size := 200.0
## Oczko siatki w metrach; siatka ma zawsze SAMPLES x SAMPLES punktów.
@export var cell := 2.0
## 0 = ziarno z wyprawy (Seeds.level()).
@export var terrain_seed := 0

const SAMPLES := 257

var rng := RandomNumberGenerator.new()
## Ziarno poziomu dla podsystemów (Seeds.derive(level_seed, "nazwa")): terrain_seed albo ziarno wyprawy.
var level_seed := 1
## Wysokości węzłów siatki (po zbudowaniu).
var _grid := PackedFloat32Array()


## Wysokość terenu w punkcie (wzór podklasy).
func height_at(_x: float, _z: float) -> float:
	return 0.0


## Wysokość kolizji w węźle siatki (np. dno do brodzenia na bagnie).
func _collision_height(h: float) -> float:
	return h


func _extent() -> float:
	return (SAMPLES - 1) * cell * 0.5


func _heights() -> PackedFloat32Array:
	var heights := PackedFloat32Array()
	heights.resize(SAMPLES * SAMPLES)
	var ext := _extent()
	for iz in SAMPLES:
		var z := -ext + iz * cell
		for ix in SAMPLES:
			heights[iz * SAMPLES + ix] = height_at(-ext + ix * cell, z)
	return heights


func _build_mesh(heights: PackedFloat32Array) -> ArrayMesh:
	var ext := _extent()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	verts.resize(SAMPLES * SAMPLES)
	normals.resize(SAMPLES * SAMPLES)
	for iz in SAMPLES:
		for ix in SAMPLES:
			var i := iz * SAMPLES + ix
			var hl := heights[iz * SAMPLES + maxi(ix - 1, 0)]
			var hr := heights[iz * SAMPLES + mini(ix + 1, SAMPLES - 1)]
			var hu := heights[maxi(iz - 1, 0) * SAMPLES + ix]
			var hd := heights[mini(iz + 1, SAMPLES - 1) * SAMPLES + ix]
			verts[i] = Vector3(-ext + ix * cell, heights[i], -ext + iz * cell)
			normals[i] = Vector3(-(hr - hl) / (2.0 * cell), 1.0, -(hd - hu) / (2.0 * cell)).normalized()
	var indices := PackedInt32Array()
	indices.resize((SAMPLES - 1) * (SAMPLES - 1) * 6)
	var n := 0
	for iz in SAMPLES - 1:
		for ix in SAMPLES - 1:
			var a := iz * SAMPLES + ix
			var b := a + 1
			var c := a + SAMPLES
			var d := c + 1
			indices[n] = a
			indices[n + 1] = b
			indices[n + 2] = c
			indices[n + 3] = b
			indices[n + 4] = d
			indices[n + 5] = c
			n += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var colors := _vertex_colors(heights)
	if not colors.is_empty():
		arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Kolory węzłów siatki dla shadera ziemi (np. maski śniegu i lodu w Szczytach); pusto = bez kolorów.
func _vertex_colors(_heights_: PackedFloat32Array) -> PackedColorArray:
	return PackedColorArray()


## Mapa wysokości ma odstęp 1 j., więc kształt jest skalowany o `cell` (równo we wszystkich osiach),
## a wysokości dzielone przez `cell`.
func _build_collision(heights: PackedFloat32Array) -> void:
	var body := StaticBody3D.new()
	body.name = "Ground"
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group("terrain")
	add_child(body)
	var data := PackedFloat32Array()
	data.resize(heights.size())
	for i in heights.size():
		data[i] = _collision_height(heights[i]) / cell
	var shape := HeightMapShape3D.new()
	shape.map_width = SAMPLES
	shape.map_depth = SAMPLES
	shape.map_data = data
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.scale = Vector3.ONE * cell
	body.add_child(collision)


func _build_bounds() -> void:
	var body := StaticBody3D.new()
	body.name = "Bounds"
	body.collision_layer = 1
	add_child(body)
	var wall := half_size + 8.0
	for side in [Vector3(0, 0, wall), Vector3(0, 0, -wall), Vector3(wall, 0, 0), Vector3(-wall, 0, 0)]:
		var shape := BoxShape3D.new()
		shape.size = Vector3(wall * 2.0, _bounds_height(), 1.0) if side.x == 0.0 else Vector3(1.0, _bounds_height(), wall * 2.0)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = side
		body.add_child(collision)


## Wysokość niewidzialnych ścian (środek na y = 0).
func _bounds_height() -> float:
	return 200.0


## Wysokość na trójkątach siatki (ten sam podział co w _build_mesh: a-b-c i b-d-c).
func mesh_height_at(x: float, z: float) -> float:
	var ext := _extent()
	var fx := clampf((x + ext) / cell, 0.0, SAMPLES - 1.001)
	var fz := clampf((z + ext) / cell, 0.0, SAMPLES - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var u := fx - ix
	var v := fz - iz
	var a := _grid[iz * SAMPLES + ix]
	var b := _grid[iz * SAMPLES + ix + 1]
	var c := _grid[(iz + 1) * SAMPLES + ix]
	var d := _grid[(iz + 1) * SAMPLES + ix + 1]
	if u + v <= 1.0:
		return a + (b - a) * u + (c - a) * v
	return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)


## Punkt na widocznej ziemi.
func surface_point(x: float, z: float) -> Vector3:
	var y := mesh_height_at(x, z) if not _grid.is_empty() else height_at(x, z)
	return global_transform * Vector3(x, y, z)


## Nachylenie (0 = płasko, 1 = pion) z siatki.
func slope_at(x: float, z: float) -> float:
	var e := 1.0
	var dx := mesh_height_at(x + e, z) - mesh_height_at(x - e, z)
	var dz := mesh_height_at(x, z + e) - mesh_height_at(x, z - e)
	return 1.0 - Vector3(-dx, 2.0 * e, -dz).normalized().y


## Tekstura wysokości terenu (dla shaderów: woda, śnieg).
func height_texture() -> ImageTexture:
	var img := Image.create(SAMPLES, SAMPLES, false, Image.FORMAT_RF)
	for iz in SAMPLES:
		for ix in SAMPLES:
			img.set_pixel(ix, iz, Color(_grid[iz * SAMPLES + ix], 0, 0))
	return ImageTexture.create_from_image(img)
