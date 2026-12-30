extends "res://tools/meadow_models/trees.gd"
## Części Weepstalkera (szkic przyjęty przez autora 2026-12-28: art/source/sketches/meadow_big_2_weepstalker_day.jpg).
## Skrypt scripts/expedition/weepstalker.gd składa je i porusza nimi. Przód to -Z.
## Części kolorów: 0 kora, 1 i 2 wstęgi, 3 ciemne wnętrze, 4 kropla.

const PARTS := ["crown", "curtain", "body", "thigh", "shin", "foot", "drop"]
## Długości kości nóg; te same liczby zna weepstalker.gd.
const THIGH := 2.9
const SHIN := 2.7
const CROWN := 5.8   # od czubka korony do końców wstęg, gdy śpi


static func part(label: String) -> ArrayMesh:
	var b = new()
	b._rng.seed = hash(label)
	b.call("_w_" + label)
	return b._done()


## Korona z czubkiem w zerze: wstęgi spływają w dół. Z przodu jest przerwa, którą zasłania osobna kurtyna.
func _w_crown() -> void:
	_add(Kit.lathe(_soft([Vector2(1.9, -0.55), Vector2(1.5, -0.1), Vector2(0.8, 0.2), Vector2(0.001, 0.32)], 2), 20), 1, 0.55, Transform3D(), {"through": 0.3})
	for layer in 2:
		var n: int = 26 if layer else 15
		for i in n:
			var a := -PI * 0.5 + (i + 0.5) * TAU / n
			if absf(angle_difference(a, -PI * 0.5)) < 0.5:
				continue
			_hang(a, layer, i, TAU / n)


func _w_curtain() -> void:
	# Zawias w przedniej krawędzi korony: węzeł stoi w (0, 0, -1,2) od czubka.
	for i in 5:
		_hang(-PI * 0.5 + (i - 2) * 0.23, 1, i, 0.24, Vector3(0, 0, 1.2))


func _hang(a: float, layer: int, i: int, step: float, shift := Vector3.ZERO) -> void:
	var d := Vector3(cos(a), 0, sin(a))
	var reach := _rng.randf_range(3.1, 3.5) if layer else 2.6
	var low := CROWN * (_rng.randf_range(0.8, 0.99) if layer else 0.72)
	var pts := [d * 0.35 + Vector3(0, 0.25, 0) + shift, d * reach * 0.5 + Vector3(0, 0.12, 0) + shift, d * reach * 0.88 - Vector3(0, 0.9, 0) + shift,
		d * reach - Vector3(0, low * 0.55, 0) + shift, d * reach * 0.97 - Vector3(0, low, 0) + shift]
	_strip(pts, d, step * reach * (_rng.randf_range(0.46, 0.6) if layer else 0.62), 2 if layer and i % 4 == 1 else 1, 0.62 if layer else 0.12, (-0.2 if i % 2 else 0.2) + _rng.randf_range(-0.1, 0.1))


## Ciemna bryła bez głowy: oczy świecą prosto z niej.
func _w_body() -> void:
	var m := _ball(1.0, 26, 14)
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for k in v.size():
		var a := atan2(v[k].z, v[k].x)
		v[k] = v[k] * Vector3(1.9, 1.35, 1.6) * (1.0 + 0.05 * sin(a * 5.0 + v[k].y * 3.0))
	_add(Kit.fin(v, arr[Mesh.ARRAY_INDEX]), 3, func(p: Vector3) -> float: return clampf(0.3 + p.y * 0.35, 0.0, 1.0))
	_add(Kit.tube([Vector3(-0.1, -0.9, -0.2), Vector3(-0.2, -1.6, -0.3), Vector3(-0.25, -2.1, -0.3)], 0.5, 0.2, 10, 3), 3, 0.4)


## Udo: od biodra w zerze w dół osi -Y, z garbami jak kora.
func _w_thigh() -> void:
	_limb(THIGH, 0.82, 0.68)


func _w_shin() -> void:
	_limb(SHIN, 0.68, 0.52)


func _limb(long: float, r0: float, r1: float) -> void:
	_add(_ball(r0 * 0.99, 16, 9), 0, 0.5)
	var line := [Vector3(0, 0, 0), Vector3(0.05, -long * 0.33, 0.03), Vector3(-0.05, -long * 0.66, -0.03), Vector3(0, -long, 0)]
	var m := Kit.tube(line, r0, r1, 18, 4)
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for k in v.size():
		var ends := smoothstep(0.0, 0.7, -v[k].y) * smoothstep(0.0, 0.5, long + v[k].y)  # przy stawach gładko, żeby kolano nie miało kantu
		var bump := lerpf(0.93, 1.0 + 0.09 * cos(atan2(v[k].z, v[k].x) * 5.0 + v[k].y * 1.3), ends)
		v[k] = Vector3(v[k].x * bump, v[k].y, v[k].z * bump)
	_add(Kit.fin(v, arr[Mesh.ARRAY_INDEX]), 0, func(p: Vector3) -> float: return clampf(0.75 + p.y / long * 0.5, 0.1, 1.0))


## Stopa jak rozlany korzeń. Zero w kostce, podeszwa 0,55 m niżej.
func _w_foot() -> void:
	var m := Kit.lathe(_soft([Vector2(1.12, -0.6), Vector2(1.0, -0.36), Vector2(0.7, 0.0), Vector2(0.52, 0.4)], 3), 25)
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for k in v.size():
		var low := smoothstep(0.1, -0.55, v[k].y)
		var bump := 1.0 + 0.2 * low * cos(atan2(v[k].z, v[k].x) * 5.0)
		v[k] = Vector3(v[k].x * bump, v[k].y, v[k].z * bump)
	_add(Kit.fin(v, arr[Mesh.ARRAY_INDEX]), 0, func(p: Vector3) -> float: return clampf(0.45 + p.y, 0.0, 1.0))


## Kropla pod brzuchem: czuły punkt. Zero w jej środku.
func _w_drop() -> void:
	_add(Kit.lathe(_soft([Vector2(0.001, -0.5), Vector2(0.34, -0.34), Vector2(0.42, 0.0), Vector2(0.24, 0.42), Vector2(0.12, 0.8)], 3), 18), 4, func(p: Vector3) -> float: return clampf(0.6 - p.y, 0.0, 1.0), Transform3D(), {"glow": 0.8})
