class_name LandFlora
extends RefCounted
## Wspólne kształty drzew, skał i flory w nowym wyglądzie. Siatka zna tylko części i odcień, a kolory podaje kraina:
##   var m := LandFlora.material("coral", [["22405c", "22789c"], ["22789c", "58c8c0"], ["e0a040", "ffe08a"]])
##   LandFlora.place(rodzic, "coral", 0, m, Transform3D(...))   # trzy poziomy szczegółów
##   LandFlora.add_shapes(ciało, "coral", 0, skala)              # kolizja
## Używa tego farma (FarmFlora); łąka może wziąć te same kształty z własną paletą (docs/Farma_nowy_styl_plan.md, punkt 10).
## Siatki zapisuje tools/farm_models/build.gd z tools/farm_models/flora.gd.

const LIBRARY := "res://art/models/nature/land_flora.scn"
const SHADER := preload("res://art/materials/land_flora.gdshader")
## Gatunek -> ile ma różnych kształtów.
const VARIANTS := {"tree": 4, "jelly": 2, "cap": 3, "coral": 3, "boulder": 3, "pillar": 2, "crystal": 2,
	"plates": 2, "pipes": 2, "pillow": 2, "egg": 2, "curl": 2}
## Do ilu metrów wersja z bliska, średnia i z daleka.
const RANGES := {"tree": [26.0, 62.0, 190.0], "jelly": [26.0, 62.0, 190.0], "cap": [26.0, 62.0, 190.0], "coral": [18.0, 40.0, 130.0],
	"boulder": [18.0, 45.0, 130.0], "pillar": [22.0, 55.0, 190.0], "crystal": [18.0, 40.0, 110.0],
	"plates": [12.0, 26.0, 60.0], "pipes": [12.0, 26.0, 60.0], "pillow": [12.0, 26.0, 60.0], "egg": [12.0, 26.0, 60.0], "curl": [14.0, 30.0, 80.0]}
## Odginanie od farmera; tylko mała flora, która nie ma kolizji.
const PUSH := {"plates": 0.35, "pipes": 0.3, "egg": 0.3, "curl": 0.35}
## Kolizja: walec [środek podstawy, promień, wysokość] albo pudełko [środek, obrót, połowa boków].
const SOLIDS := {
	"tree": [[[Vector3.ZERO, 0.85, 3.0]]],
	"jelly": [[[Vector3.ZERO, 0.6, 3.0]]],
	"cap": [[[Vector3.ZERO, 0.95, 3.0]]],
	"coral": [[[Vector3.ZERO, 0.55, 1.6]]],
	"crystal": [[[Vector3.ZERO, 0.65, 1.3]]],
	"boulder": [
		[[Vector3(0, 0.62, 0), 1.3, Vector3(1.15, 0.86, 0.9)], [Vector3(-1.25, 0.25, 0.55), 2.6, Vector3(0.6, 0.5, 0.55)]],
		[[Vector3(0, 0.95, 0), 3.9, Vector3(0.82, 1.28, 0.78)], [Vector3(1.0, 0.28, 0.35), 5.2, Vector3(0.65, 0.54, 0.6)]],
		[[Vector3(0, 0.3, 0), 6.5, Vector3(0.9, 0.56, 0.68)]],
	],
	"pillar": [[[Vector3.ZERO, 1.2, 5.2]], [[Vector3.ZERO, 1.05, 3.2]]],
}
## Promień miejsca przy ziemi (skala 1): tyle trzeba zostawić wolnego.
const FOOTPRINT := {"tree": 0.95, "jelly": 0.7, "cap": 1.05, "coral": 0.65, "crystal": 0.8, "boulder": 1.75, "pillar": 1.35,
	"plates": 0.75, "pipes": 0.65, "pillow": 0.8, "egg": 0.45, "curl": 0.5}

static var _meshes := {}


static func is_solid(kind: String) -> bool:
	return SOLIDS.has(kind)


static func mesh(kind: String, variant: int, lod := 0) -> Mesh:
	if _meshes.is_empty():
		var scene := (load(LIBRARY) as PackedScene).instantiate()
		for mi: MeshInstance3D in scene.get_children():
			_meshes[String(mi.name)] = mi.mesh
		scene.free()
	return _meshes["%s%d_%d" % [kind, variant, lod]]


## `rows`: kolory części [ciemny, jasny]; pusty wiersz = jak pierwszy. Część 5 to mech na skałach.
## `far`: tańsza wersja do trzeciego poziomu szczegółów.
static func material(kind: String, rows: Array, far := false) -> ShaderMaterial:
	var low := PackedColorArray()
	var high := PackedColorArray()
	for i in 6:
		var row: Array = rows[i] if i < rows.size() and not (rows[i] as Array).is_empty() else rows[0]
		low.append(Color(row[0]))
		high.append(Color(row[1]))
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("low", low)
	m.set_shader_parameter("high", high)
	m.set_shader_parameter("lite", far)
	m.set_shader_parameter("push", PUSH.get(kind, 0.0))
	if kind == "jelly":
		m.set_shader_parameter("breathe", Vector2(5.0, 0.025))
	return m


## Trzy poziomy szczegółów jako dzieci `parent`; z daleka bez cienia.
static func place(parent: Node3D, kind: String, variant: int, near: Material, far: Material, at := Transform3D()) -> void:
	for lod in 3:
		var mi := MeshInstance3D.new()
		mi.name = "Lod%d" % lod
		mi.mesh = mesh(kind, variant, lod)
		mi.material_override = far if lod == 2 else near
		mi.transform = at
		mi.visibility_range_begin = 0.0 if lod == 0 else RANGES[kind][lod - 1]
		mi.visibility_range_end = RANGES[kind][lod]
		if lod == 2:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)


## Kolizja pnia albo skały. Skalę wpisuje w kształt, bo skalowane ciała źle działają w fizyce.
static func add_shapes(body: CollisionObject3D, kind: String, variant: int, size := 1.0) -> void:
	var list: Array = SOLIDS[kind]
	for q: Array in list[mini(variant, list.size() - 1)]:
		var node := CollisionShape3D.new()
		var center: Vector3 = q[0]
		if q[2] is Vector3:
			var box := BoxShape3D.new()
			box.size = (q[2] as Vector3) * 2.0 * size
			node.shape = box
			node.rotation.y = q[1]
			node.position = center * size
		else:
			var tube := CylinderShape3D.new()
			tube.radius = float(q[1]) * size
			tube.height = float(q[2]) * size
			node.shape = tube
			node.position = (center + Vector3(0, float(q[2]) * 0.5 - 0.1, 0)) * size
		body.add_child(node)


## Po wyjściu z krainy siatki nie zostają w pamięci.
static func close() -> void:
	_meshes.clear()
