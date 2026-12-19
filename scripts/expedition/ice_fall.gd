class_name IceFall
extends Node3D
## Lodospad na skalnej ścianie (etap 2 Mroźnych Szczytów, docs/Mrozne_Szczyty_etap2.md): z Ice Pickiem farmer wchodzi
## po nim na półkę ze znajdźkami (skrót). Wspinaczkę liczy PeaksStage2 (Player.climb); tu tylko geometria i wygląd.
## base = stopa ściany (świat), lip = krawędź półki, top = punkt na półce, out = poziomo od ściany do wspinacza.

const MODEL := "icefall"
const MODEL_H := 10.0
const MODEL_W := 8.0
## Odległość farmera od ściany w czasie wspinaczki.
const HUG := 0.6

var base := Vector3.ZERO
var lip := Vector3.ZERO
var top := Vector3.ZERO
var out := Vector3.BACK
var width := 6.0


func _ready() -> void:
	add_to_group("icefall")
	var into := -out
	var up := (lip - base).normalized()
	var x := into - up * into.dot(up)
	x = x.normalized()
	var z := x.cross(up).normalized()
	var model := PeaksProps.instance(MODEL)
	model.name = "Ice"
	var h := base.distance_to(lip)
	model.transform = Transform3D(Basis(x, up, z) * Basis.from_scale(Vector3(1.0, h / MODEL_H, width / MODEL_W)), base)
	add_child(model)


func get_scan_info() -> Dictionary:
	return {"id": &"icefall", "name": "Icefall"}


func right() -> Vector3:
	return Vector3.UP.cross(out).normalized()


## Czy farmer stoi przy ścianie (w pasie lodospadu, poniżej krawędzi).
func at_wall(p: Vector3) -> bool:
	var q := p - base
	var lateral := q.dot(right())
	var away := Vector2(q.x, q.z).dot(Vector2(out.x, out.z))
	return absf(lateral) < width * 0.5 and away < 1.6 and away > -1.5 and q.y > -1.0 and p.y < lip.y - 0.3


## Punkt na ścianie na wysokości y (pochyła linia base -> lip), z boku `lateral`, HUG od lodu.
func wall_point(y: float, lateral: float) -> Vector3:
	var t := clampf((y - base.y) / maxf(lip.y - base.y, 0.1), 0.0, 1.0)
	var w := base.lerp(lip, t) + right() * clampf(lateral, -width * 0.45, width * 0.45) + out * HUG
	return Vector3(w.x, y, w.z)
