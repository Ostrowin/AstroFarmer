extends "res://tools/farm_models/kit.gd"
## Warsztat (krok 4d, szkic): gruby stół na morskich łapach, fioletowa tablica z oknem w zębatce, wielki młot na blacie, wielki klucz niżej, oparty o bok.
## Przód patrzy na +Z, obrys przy ziemi jak w kolizji (2,1 x 1,0 m). Zębatka (Gear) kręci się powoli wokół własnej osi Z.

const GEAR_AT := Vector3(0, 2.02, -0.2)  # najniższy ząb 9 cm nad blatem


func _ready() -> void:
	_table()
	_board()
	_hammer()
	_wrench()
	_commit("WorkshopMesh")
	_part(_gear(0.5, 0.68, 0.17, 0.1, 9), HULL, Transform3D(), {"calm": 0.9})
	_commit("Gear").position = GEAR_AT
	glow_mat.set_shader_parameter("night_power", 0.85)
	_light(Vector3(0, 1.75, 0.6), 0.6, 2.6, Color(1.0, 0.9, 0.55))


func _table() -> void:
	for i in 2:
		var tilt := Basis(Vector3.BACK, [0.012, -0.015][i])
		_part(_box(Vector3([1.24, 1.3][i], 0.13, 0.3), 0.09), WOOD * [1.0, 1.14][i], Transform3D(tilt, Vector3([0.03, -0.02][i], 0.95, [-0.2, 0.38][i])), {"calm": 0.45})
	for x: float in [-0.82, 0.82]:
		var leg := _round([Vector2(0.4, -0.1), Vector2(0.43, 0.12), Vector2(0.3, 0.5), Vector2(0.36, 0.88)])
		_part(Kit.lathe(leg, 16), TEAL, Transform3D(Basis(), Vector3(x, 0, 0.05)), {"calm": 0.4, "ground": true})
	# Skrzynia pod blatem.
	_part(_box(Vector3(0.34, 0.27, 0.3), 0.08), ROOF, Transform3D(Basis(Vector3.UP, 0.15), Vector3(0.02, 0.25, 0.1)), {"calm": 0.4, "ground": true, "roof": 0.7})
	_part(_box(Vector3(0.37, 0.05, 0.33), 0.03), GOLD, Transform3D(Basis(Vector3.UP, 0.15), Vector3(0.02, 0.36, 0.1)), {"calm": 0.9})


func _board() -> void:
	_part(_capsule_plate(1.08, 1.95, 0.2), GOLD, Transform3D(Basis(), Vector3(0, 0, -0.62)), {"calm": 0.9, "ground": true})
	_part(_capsule_plate(0.94, 1.95, 0.2), VIOLET * 1.15, Transform3D(Basis(), Vector3(0, 0, -0.52)), {"calm": 0.5, "ground": true})
	# Tył tablicy: ta sama płyta w drugą stronę.
	_part(_capsule_plate(0.94, 1.95, 0.1), VIOLET * 1.15, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -0.6)), {"calm": 0.5, "ground": true})
	_window(GEAR_AT, Basis(), 0.4, 0.14)


## Młot stoi oparty o tablicę, głową do góry.
func _hammer() -> void:
	var t := Transform3D(Basis(Vector3.BACK, -0.1), Vector3(1.06, 1.0, -0.08))
	_part(Kit.tube([Vector3(0, 0, 0), Vector3(0.03, 1.0, 0), Vector3(0, 2.1, 0)], 0.13, 0.1, 10, 3), WOOD * 0.85, t, {"calm": 0.6})
	var head := t * Transform3D(Basis(Vector3.BACK, PI / 2 + 0.05), Vector3(0, 2.08, 0))
	_part(Kit.lathe(_round([Vector2(0.001, -0.56), Vector2(0.3, -0.54), Vector2(0.34, -0.4), Vector2(0.27, 0.0), Vector2(0.34, 0.4), Vector2(0.3, 0.54), Vector2(0.001, 0.56)]), 20), ROOF, head, {"calm": 0.5, "roof": 0.7})
	for y: float in [-0.36, 0.36]:
		_part(Kit.lathe([Vector2(0.3, y - 0.1), Vector2(0.39, y - 0.07), Vector2(0.39, y + 0.07), Vector2(0.3, y + 0.1)], 20), GOLD, head, {"calm": 0.9, "roof": 0.7})


## Klucz stoi na ziemi oparty o lewy bok stołu, niżej niż młot.
func _wrench() -> void:
	var t := Transform3D(Basis(Vector3.BACK, -0.24), Vector3(-1.78, -0.03, 0.3))
	_part(Kit.tube([Vector3(0, 0, 0), Vector3(-0.02, 0.8, 0), Vector3(0, 1.4, 0)], 0.17, 0.14, 10, 3), STEEL.lightened(0.15), t, {"calm": 0.6})
	var arc := []
	for i in 11:
		var a := lerpf(PI * 0.5 + 0.75, PI * 2.5 - 0.75, i / 10.0) + 0.35
		arc.append(Vector3(cos(a) * 0.32, 1.7 + sin(a) * 0.32, 0))
	_part(Kit.tube(arc, 0.17, 0.17, 12, 2), STEEL.lightened(0.15), t, {"calm": 0.6})
	_part(Kit.lathe([Vector2(0.14, 1.15), Vector2(0.22, 1.18), Vector2(0.22, 1.31), Vector2(0.14, 1.35)], 14), GOLD, t, {"calm": 0.9})


## Zębatka w płaszczyźnie XY: otwór, promień, wysokość zębów, pół grubości, liczba zębów.
func _gear(hole: float, r: float, tooth: float, deep: float, teeth: int) -> ArrayMesh:
	var n := teeth * 8
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	# Pary okręgów: przód, ścięty brzeg, bok, tył; każda ścianka ma własne punkty, więc krawędzie są wyraźne.
	for strip: Array in [[[0, 0.0, 1.0], [1, -0.05, 1.0]], [[1, -0.05, 1.0], [1, 0.0, 0.5]], [[1, 0.0, 0.5], [1, 0.0, -1.0]], [[1, 0.0, -1.0], [0, 0.0, -1.0]], [[0, 0.0, -1.0], [0, 0.0, 1.0]]]:
		var base := v.size()
		for k in n:
			var a := TAU * k / n
			var high: float = [0.0, 0.75, 1.0, 1.0, 1.0, 0.75, 0.0, 0.0][k % 8]
			for e: Array in strip:
				var radius: float = (r + tooth * high if e[0] == 1 else hole) + float(e[1])
				v.append(Vector3(cos(a) * radius, sin(a) * radius, deep * float(e[2])))
		for k in n:
			var a := base + k * 2
			var b := base + (k + 1) % n * 2
			ix.append_array([a, b, a + 1, b, b + 1, a + 1])
	return Kit.fin(v, ix)


func _round(points: Array) -> Array:
	return Kit.smooth(points.map(func(q: Vector2) -> Vector3: return Vector3(q.x, q.y, 0)), 3) \
		.map(func(q: Vector3) -> Vector2: return Vector2(maxf(q.x, 0.001), q.y))
