extends Node3D
## Wspólny zestaw do budynków farmy w nowym stylu: proste, grube bryły z kolorem w wierzchołkach, scalone w jedną siatkę
## z dwoma materiałami (malowany i świecące szyby). Dziedziczą po nim hut.gd i rocket.gd.
## Kształty powstają tylko w narzędziu i w szkicach; gra dostaje gotowe siatki z build.gd.

const Kit := preload("res://art/source/look_frames/godot_src/kit.gd")
const PAINT := preload("res://art/materials/farm_building.gdshader")
const GLOW := preload("res://art/materials/farm_window.gdshader")

const WOOD := Color("c9823f")
const WOOD_DARK := Color("6a3d55")
const HULL := Color("cfd2e6")
const ROOF := Color("f77a50")
const ROOF_DEEP := Color("e0586a")
const GOLD := Color("ffb545")
const TEAL := Color("2a9fb0")
const VIOLET := Color("7a52c8")
const STEEL := Color("6f8fb4")

var glow_mat := ShaderMaterial.new()
var paint_mat := ShaderMaterial.new()
var lights: Array[OmniLight3D] = []
var _data := {}


func _init() -> void:
	paint_mat.shader = PAINT
	glow_mat.shader = GLOW
	_begin()


func set_night(night: float) -> void:
	for m: ShaderMaterial in [paint_mat, glow_mat]:
		m.set_shader_parameter("lit", night)
	for l in lights:
		l.light_energy = float(l.get_meta("power")) * night
		l.visible = night > 0.01


## Światło bez cienia, świeci tylko nocą.
func _light(at: Vector3, power: float, reach: float, color := Color(1.0, 0.8, 0.46), parent: Node = self) -> void:
	var o := OmniLight3D.new()
	o.position = at
	o.light_color = color
	o.omni_range = reach
	o.omni_attenuation = 1.5
	o.set_meta("power", power)
	parent.add_child(o)
	lights.append(o)


func _begin() -> void:
	for key: String in ["paint", "glow"]:
		_data[key] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "uv": PackedVector2Array(), "uv2": PackedVector2Array(), "i": PackedInt32Array()}


func _window(at: Vector3, face: Basis, r: float, frame: float) -> void:
	var out := Transform3D(face * Basis(Vector3.RIGHT, PI / 2), at)
	_part(Kit.lathe([Vector2(r + frame + 0.02, -0.12), Vector2(r + frame, 0.09), Vector2(r + 0.03, 0.12), Vector2(r - 0.02, 0.06), Vector2(r - 0.02, -0.12)], 22), GOLD, out, {"calm": 0.9})
	_part(Kit.lathe([Vector2(r, 0.0), Vector2(r * 0.6, 0.035), Vector2(0.001, 0.05)], 20), Color.WHITE, out, {"glow": r})


# --- Siatka -------------------------------------------------------------------

func _box(half: Vector3, round: float) -> ArrayMesh:
	return _chamfer(half, minf(round, minf(half.x, minf(half.y, half.z)) * 0.7))


## Pudełko ze ściętymi krawędziami: 24 wierzchołki, miękkie światło na krawędziach.
func _chamfer(h: Vector3, c: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	var quad := func(a: Vector3, b: Vector3, d: Vector3, e: Vector3) -> void:
		var n := (d - a).cross(b - a)
		if n.dot(a + b + d + e) < 0.0:
			var swap := b
			b = e
			e = swap
		var s := v.size()
		v.append_array([a, b, d, e])
		ix.append_array([s, s + 1, s + 2, s, s + 2, s + 3])
	var i := h - Vector3.ONE * c
	for axis in 3:
		for s: float in [-1.0, 1.0]:
			var pts := []
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := Vector3.ZERO
				p[axis] = h[axis] * s
				p[(axis + 1) % 3] = i[(axis + 1) % 3] * q.x
				p[(axis + 2) % 3] = i[(axis + 2) % 3] * q.y
				pts.append(p)
			quad.call(pts[0], pts[1], pts[2], pts[3])
	for axis in 3:
		var u := (axis + 1) % 3
		var w := (axis + 2) % 3
		for su: float in [-1.0, 1.0]:
			for sw: float in [-1.0, 1.0]:
				var pts := []
				for e: Array in [[-1.0, true], [1.0, true], [1.0, false], [-1.0, false]]:
					var p := Vector3.ZERO
					p[axis] = i[axis] * float(e[0])
					p[u] = (h[u] if e[1] else i[u]) * su
					p[w] = (i[w] if e[1] else h[w]) * sw
					pts.append(p)
				quad.call(pts[0], pts[1], pts[2], pts[3])
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var a := Vector3(h.x * x, i.y * y, i.z * z)
				var b := Vector3(i.x * x, h.y * y, i.z * z)
				var d := Vector3(i.x * x, i.y * y, h.z * z)
				if (d - a).cross(b - a).dot(a + b + d) < 0.0:
					var swap := b
					b = d
					d = swap
				var s := v.size()
				v.append_array([a, b, d])
				ix.append_array([s, s + 1, s + 2])
	return Kit.fin(v, ix)


func _ball(r: float) -> ArrayMesh:
	var p := []
	for i in 9:
		p.append(Vector2(maxf(sin(PI * i / 8.0) * r, 0.001), -cos(PI * i / 8.0) * r))
	return Kit.lathe(p, 14)


## Owalna płyta stojąca na ziemi: `r` połowa szerokości, `mid` wysokość środka górnego łuku, `deep` grubość.
func _capsule_plate(r: float, mid: float, deep: float) -> ArrayMesh:
	var ring := []
	for i in 13:
		var a := PI * i / 12.0
		ring.append(Vector2(cos(a) * r, mid + sin(a) * r * 0.95))
	ring.append(Vector2(-r * 0.88, 0.0))
	ring.append(Vector2(r * 0.88, 0.0))
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	var n := ring.size()
	var c := Vector2(0, mid * 0.75)
	for layer: Array in [[1.0, 0.0], [1.0, deep - 0.05], [0.93, deep], [0.93, deep], [0.0, deep + 0.03]]:
		for q: Vector2 in ring:
			var p := c + (q - c) * float(layer[0])
			v.append(Vector3(p.x, p.y, layer[1]))
	for k: int in [0, 1, 3]:
		for i in n:
			var a := k * n + i
			var b := k * n + (i + 1) % n
			ix.append_array([a, a + n, b, b, a + n, b + n])
	return Kit.fin(v, ix)


func _part(mesh: ArrayMesh, color: Color, t: Transform3D, o := {}) -> void:
	var d: Dictionary = _data["glow" if o.has("glow") else "paint"]
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var base: int = (d["v"] as PackedVector3Array).size()
	# Szew obrotowych brył: punkty w tym samym miejscu dostają wspólny kierunek, chyba że to ostra krawędź.
	var shared := {}
	for k in v.size():
		var key := v[k].snappedf(0.001)
		shared[key] = (shared.get(key, Vector3.ZERO) as Vector3) + n[k]
	for k in v.size():
		var sum := (shared[v[k].snappedf(0.001)] as Vector3).normalized()
		if sum.dot(n[k]) > 0.6:
			n[k] = sum
	var base_col := color.srgb_to_linear()
	var col := base_col
	for k in v.size():
		var p := t * v[k]
		d["v"].append(p)
		d["n"].append((t.basis * n[k]).normalized())
		var shade: float = lerpf(1.1, 0.62, smoothstep(o["from"], o["to"], v[k].y)) if o.has("from") else 1.0
		col = Color(base_col.r * shade, base_col.g * shade, base_col.b * shade)
		col.a = lerpf(0.5, 1.0, smoothstep(-0.1, 0.7, p.y)) if o.has("ground") else 1.0
		if o.has("blink"):
			col.a = 0.0
		d["c"].append(col)
		if o.has("glow"):
			# Szyba leży w płaszczyźnie XZ, płyta włazu (glow_at) w XY.
			var q := (v[k] - (o.get("glow_at", Vector3.ZERO) as Vector3)) / float(o["glow"])
			d["uv"].append(Vector2(q.x, q.y) if o.has("glow_at") else Vector2(q.x, -q.z))
		else:
			var sway: float = smoothstep(3.6, 6.2, v[k].y) if o.has("sway") else float(o.get("sway_all", 0.0))
			d["uv"].append(Vector2(sway, o.get("grain", 0.0)))
		d["uv2"].append(Vector2(o.get("calm", 0.0), 0.8 if o.has("sway") else float(o.get("roof", 0.0))))
	for i: int in arr[Mesh.ARRAY_INDEX]:
		d["i"].append(base + i)


## Zamyka zebrane części w jedną siatkę i zaczyna następną.
func _commit(node_name: String, parent: Node = self) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	var triangles := 0
	for key: String in ["paint", "glow"]:
		var d: Dictionary = _data[key]
		if (d["v"] as PackedVector3Array).is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = d["v"]
		arr[Mesh.ARRAY_NORMAL] = d["n"]
		arr[Mesh.ARRAY_COLOR] = d["c"]
		arr[Mesh.ARRAY_TEX_UV] = d["uv"]
		arr[Mesh.ARRAY_TEX_UV2] = d["uv2"]
		arr[Mesh.ARRAY_INDEX] = d["i"]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(mesh.get_surface_count() - 1, paint_mat if key == "paint" else glow_mat)
		triangles += (d["i"] as PackedInt32Array).size() / 3
	var node := MeshInstance3D.new()
	node.name = node_name
	node.mesh = mesh
	parent.add_child(node)
	print("%s: %d trójkątów, %s" % [node_name, triangles, mesh.get_aabb()])
	_begin()
	return node
