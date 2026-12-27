extends "res://tools/farm_models/kit.gd"
## Rakieta farmera (krok 4b, przyjęta 2026-12-26): pękaty kadłub ze złotymi obręczami na wąskiej szyi z włazem, cztery morskie stateczniki zamiast nóg, lądowisko.
## Nazwy jak w dzisiejszym modelu: Pad stoi, Capsule spada z nieba, Hatch otwiera się (rotation.x). Kolizja w LandingPod: walec 0,9 m i stateczniki,
## więc pod brzuchem kadłuba mieści się głowa farmera.

## Kadłub: wysokość -> promień.
const HULL_LINE := [Vector2(0.78, 1.7), Vector2(1.1, 1.94), Vector2(1.52, 2.35), Vector2(1.76, 2.95), Vector2(1.7, 3.6), Vector2(1.38, 4.18), Vector2(0.92, 4.6), Vector2(0.68, 4.75)]
const TURN := 1.15  # właz patrzy na ścieżkę

var capsule: Node3D
var hatch: MeshInstance3D


func _ready() -> void:
	_pad()
	_commit("Pad")
	capsule = Node3D.new()
	capsule.name = "Capsule"
	add_child(capsule)
	_hull()
	_neck()
	_legs()
	_commit("CapsuleMesh", capsule).rotation.y = TURN
	_hatch_part()
	hatch = _commit("Hatch", capsule)
	hatch.position = Basis(Vector3.UP, TURN) * Vector3(0, 0.36, 0.86)
	hatch.rotation = Vector3(deg_to_rad(100.0), TURN, 0)
	_light(Basis(Vector3.UP, TURN) * Vector3(0, 1.15, 1.75), 0.75, 3.0, Color(1.0, 0.88, 0.52), capsule)


func _pad() -> void:
	_part(Kit.lathe([Vector2(2.6, -0.1), Vector2(2.6, 0.05), Vector2(2.46, 0.14), Vector2(0.001, 0.14)], 10), Color("6c69a6"), Transform3D(), {"calm": 0.3})
	_part(Kit.lathe([Vector2(2.2, 0.13), Vector2(2.18, 0.17), Vector2(1.96, 0.17), Vector2(1.94, 0.13)], 30), GOLD, Transform3D(), {"calm": 0.9})
	# Lampki: dwie przy trapie, reszta między statecznikami.
	for a: float in [0.42, -0.42, PI * 0.5, PI, -PI * 0.5]:
		var at := Basis(Vector3.UP, TURN + a) * Vector3(0, 0, 2.32) + Vector3(0, 0.13, 0)
		_part(Kit.lathe([Vector2(0.15, 0), Vector2(0.13, 0.05), Vector2(0.001, 0.05)], 10), GOLD, Transform3D(Basis(), at), {"calm": 0.9})
		_part(_ball(0.1), Color.WHITE, Transform3D(Basis(), at + Vector3(0, 0.05, 0)), {"glow": 0.16})


func _hull() -> void:
	var line := _line(HULL_LINE)
	_part(Kit.lathe(line, 32), HULL.lightened(0.15), Transform3D(), {"calm": 0.75, "from": 6.5, "to": 1.2})
	for y: float in [2.28, 4.06]:
		var r := _radius(y)
		_part(Kit.lathe([Vector2(r - 0.1, y - 0.15), Vector2(r + 0.1, y - 0.11), Vector2(r + 0.1, y + 0.09), Vector2(r - 0.12, y + 0.15)], 32), GOLD, Transform3D(), {"calm": 0.9})
	# Złota czapka jak pokrywka i antena z lampką, lekko krzywe.
	var tip := Transform3D(Basis(Vector3.BACK, -0.07), Vector3(0, 4.58, 0))
	_part(Kit.lathe(_line([Vector2(0.7, -0.12), Vector2(0.96, -0.02), Vector2(1.0, 0.14), Vector2(0.9, 0.4), Vector2(0.64, 0.62), Vector2(0.27, 0.74), Vector2(0.001, 0.77)]), 26), GOLD, tip, {"calm": 0.8})
	_part(Kit.tube([Vector3(0, 0.65, 0), Vector3(0.03, 0.95, 0), Vector3(0.14, 1.28, 0)], 0.075, 0.05, 8, 4), STEEL, tip, {"calm": 0.9})
	_part(Kit.lathe([Vector2(0.3, 0.68), Vector2(0.26, 0.82), Vector2(0.1, 0.9), Vector2(0.001, 0.9)], 16), ROOF, tip, {"calm": 0.7})
	_part(_ball(0.15), Color.WHITE, tip * Transform3D(Basis(), Vector3(0.16, 1.36, 0)), {"glow": 0.15, "blink": true})
	# Wielkie okno nad włazem i dwa mniejsze po bokach.
	_hull_window(0.0, 3.1, 0.55, 0.2)
	_hull_window(PI * 0.5, 3.15, 0.33, 0.14)
	_hull_window(-PI * 0.5, 3.15, 0.33, 0.14)


## Szyja z ramą włazu i dysza.
func _neck() -> void:
	_part(Kit.lathe([Vector2(0.5, 0.5), Vector2(0.84, 0.56), Vector2(0.86, 1.72), Vector2(0.98, 1.86), Vector2(0.98, 2.02)], 24), STEEL.darkened(0.45), Transform3D(), {"calm": 0.6})
	_part(Kit.lathe(_line([Vector2(0.86, 0.16), Vector2(0.92, 0.26), Vector2(0.72, 0.5), Vector2(0.5, 0.62)]), 22), ROOF, Transform3D(), {"calm": 0.3})
	_part(_capsule_plate(0.6, 1.0, 0.16), GOLD, Transform3D(Basis(), Vector3(0, 0.34, 0.74)), {"calm": 0.9})
	# Wnętrze widać przez otwarty właz.
	_part(_capsule_plate(0.44, 0.98, 0.1), WOOD_DARK, Transform3D(Basis(), Vector3(0, 0.38, 0.83)), {"calm": 0.6})
	_part(_ball(0.13), Color.WHITE, Transform3D(Basis(), Vector3(0, 1.42, 0.96)), {"glow": 0.13})


## Cztery grube stateczniki, na których rakieta stoi: od dolnej obręczy w dół i na zewnątrz, najszersze przy stopie.
func _legs() -> void:
	var fin := _fin_mesh()
	for i in 4:
		var turn := Basis(Vector3.UP, (i + 0.5) * TAU / 4.0)
		_part(fin, TEAL, Transform3D(turn, Vector3.ZERO), {"calm": 0.4})
		_part(Kit.lathe([Vector2(0.4, 0), Vector2(0.38, 0.1), Vector2(0.22, 0.24), Vector2(0.001, 0.26)], 14), GOLD, Transform3D(Basis(), turn * Vector3(0, 0.13, 2.14)), {"calm": 0.9})


## Płetwa z owalnych przekrojów: wysokość, brzeg od środka, brzeg zewnętrzny, pół grubości.
func _fin_mesh() -> ArrayMesh:
	var rows: Array[Vector4] = [Vector4(2.72, 1.64, 1.69, 0.03), Vector4(2.4, 1.45, 1.88, 0.12), Vector4(1.8, 1.36, 2.12, 0.16),
		Vector4(1.1, 1.5, 2.36, 0.18), Vector4(0.5, 1.68, 2.52, 0.18), Vector4(0.2, 1.8, 2.52, 0.17)]
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	var steps := (rows.size() - 1) * 4
	for k in steps + 1:
		var at := k / 4.0
		var i := mini(int(at), rows.size() - 2)
		var q := rows[i].cubic_interpolate(rows[i + 1], rows[maxi(i - 1, 0)], rows[mini(i + 2, rows.size() - 1)], at - i)
		for n in 14:
			var a := TAU * n / 14.0
			v.append(Vector3(sin(a) * q.w, q.x, (q.y + q.z) * 0.5 + cos(a) * (q.z - q.y) * 0.5))
	for k in steps:
		for n in 14:
			var a := k * 14 + n
			var b := k * 14 + (n + 1) % 14
			ix.append_array([a, b, a + 14, b, b + 14, a + 14])
	return Kit.fin(v, ix)


## Właz obraca się przy dolnej krawędzi: zamknięty stoi, otwarty leży jak pomost.
func _hatch_part() -> void:
	_part(_capsule_plate(0.45, 0.98, 0.12), TEAL, Transform3D(), {"calm": 0.6})
	_part(_capsule_plate(0.45, 0.98, 0.04), TEAL.lightened(0.15), Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 0.04)), {"calm": 0.6})
	_part(_ball(0.07), GOLD, Transform3D(Basis(), Vector3(0.26, 0.8, 0.13)), {"calm": 0.9})
	for y: float in [0.3, 0.62, 0.94]:
		_part(_box(Vector3(0.3, 0.05, 0.04), 0.02), GOLD, Transform3D(Basis(), Vector3(0, y, -0.05)), {"calm": 0.9})


func _hull_window(angle: float, y: float, r: float, frame: float) -> void:
	var slope := (_radius(y + 0.1) - _radius(y - 0.1)) / 0.2
	var face := Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, atan(slope))
	var d := Basis(Vector3.UP, angle) * Vector3(0, 0, _radius(y) - r * r * 0.1)
	_window(d + Vector3(0, y, 0), face, r, frame)


func _radius(y: float) -> float:
	var line := _line(HULL_LINE)
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		if y >= a.y and y <= b.y:
			return lerpf(a.x, b.x, (y - a.y) / maxf(b.y - a.y, 0.001))
	return 0.0


func _line(points: Array) -> Array:
	return Kit.smooth(points.map(func(q: Vector2) -> Vector3: return Vector3(q.x, q.y, 0)), 3) \
		.map(func(q: Vector3) -> Vector2: return Vector2(maxf(q.x, 0.001), q.y))
