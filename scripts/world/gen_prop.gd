class_name GenProp
extends StaticBody3D
## Rekwizyt z generatora (ProcGen) zamiast gotowego modelu: głaz, iglica, gniazdo kryształów, drzewo-grzyb.
## Używany w scenach scenes/levels/props/*.tscn, więc działa i w rozsiewach (PropScatter), i w obiektach
## postawionych ręcznie. Kształt pochodzi ze stałej puli wariantów rodzaju (wspólnej dla wszystkich światów,
## generowanej raz), a który wariant stoi w danym miejscu, wybiera ziarno poziomu i pozycja (Seeds),
## więc każdy świat wygląda inaczej. Kolizja: walec z wymiarów obiektu.

## Rodzaj obiektu dla ProcGen (&"boulder", &"spire", &"crystal_cluster", &"cap_tree", ...).
@export var kind: StringName = &"boulder"
## Ile różnych kształtów tego rodzaju (pula wspólna dla wszystkich światów).
@export var variants := 24
## Zasięgi poziomów szczegółów w metrach od kamery; `far` = 0: zawsze widoczny.
@export var near := 30.0
@export var mid := 70.0
@export var far := 140.0

## Wygenerowany obiekt (rozmiary, kolizja); dostępny po _ready.
var gen: GenMeshes


func _ready() -> void:
	var p := global_position
	var variant := Seeds.derive(Seeds.level(), "%s@%d,%d" % [kind, roundi(p.x), roundi(p.z)]) % variants
	gen = ProcGen.cached_meshes(kind, Seeds.derive(1, String(kind), variant))
	var model := gen.instantiate(near if far > 0.0 else 0.0, far, mid)
	model.name = "Model"
	add_child(model)
	if gen.collider.x > 0.0:
		var shape := CylinderShape3D.new()
		shape.radius = gen.collider.x
		shape.height = gen.collider.y
		var col := CollisionShape3D.new()
		col.name = "Collision"
		col.shape = shape
		col.position = gen.collider_offset + Vector3(0, gen.collider.y * 0.5, 0)
		add_child(col)


## Wysokość obiektu (np. dla światła pod kapeluszem grzyba).
func height() -> float:
	return gen.size.y if gen else 3.0
