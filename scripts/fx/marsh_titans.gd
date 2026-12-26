class_name MarshTitans
extends Node3D
## Olbrzymy Mire Titan na Bagnach Mgieł (poprawka autora 2026-11-25, szkic: docs/Bagna_Mgiel_szkic.md, sekcja Mire Titan).
## Rozstawienie losuje MarshTerrain (`titans`). Tu:
##   - model pnia z konarami, liśćmi, hubami-schodami i bliznami (art/models/marsh/titan_*.glb, 3 warianty)
##     i kolizja z danych modelu (titan_*.json): pień (walce), najniższe konary (kapsuły), huby (płaskie walce),
##   - korzenie budowane tu pod losowy teren: kręte, długie, z pnia łukiem w dół, nad lądem nisko, nad głęboką wodą
##     wznoszą się w most. Zwykłe rozchodzą się dookoła, celowe idą przez kanały (mosty), do sąsiednich olbrzymów
##     (splatają się w połowie drogi) i do areny. Jeden korzeń zawsze dochodzi pod pierwszą hubę (wejście na górę).
##     Kolizja korzeni: łańcuch kapsuł. Odcinki trafiają do terenu (MarshTerrain.add_root), żeby rośliny je omijały,
##   - bioluminescencja: purpurowe blizny w korze (pień z modelu, korzenie tu) pulsują falą; w dzień ledwo, nocą mocno
##     (set_night), do tego światło przy pniu i w dziupli nocą.

@export var terrain_path: NodePath

const MODEL_PATH := "res://art/models/marsh/titan_%d.glb"
const DATA_PATH := "res://art/models/marsh/titan_%d.json"
const ROOT_SEG := 16
const SPREAD_ROOTS := Vector2i(6, 8)
const BRIDGE_RANGE := Vector2(30.0, 100.0)
const NEIGHBOR_RANGE := 150.0
const ARENA_RANGE := 170.0
const SCAR_DAY := 0.35
const SCAR_NIGHT := 5.0
const SCAR_NIGHT_NEW := 3.3  # nowe blizny są grubsze; słabsze nie zagłuszają zagrożeń i znajdziek
const MOSS := Color(0.1, 0.15, 0.045)

## Na olbrzyma: {"center": Vector3, "roots": Array, "shelves": Array[Vector3], "limb_tops": Array[Vector3], "hollow": Vector3}
var titans: Array[Dictionary] = []
var lights: Array[OmniLight3D] = []

## Kształty nowego wyglądu (MarshFlora._k_m_titan) zamiast liści, bród, hub i blizn z modelu. Kolizja jest ta sama.
var new_shapes := LandLook.wants_new(&"marsh")

var _terrain: MarshTerrain
var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _arrays: Dictionary = {}  # materiał -> [verts, normals, colors, uvs, indices]
static var _data_cache: Dictionary = {}
static var _bare: Dictionary = {}  # wariant -> siatka samego pnia z konarami


func _ready() -> void:
	_terrain = get_node(terrain_path) as MarshTerrain
	_rng.seed = Seeds.derive(_terrain.level_seed, "titans")
	_noise.seed = _rng.randi()
	_noise.frequency = 0.08
	for i in _terrain.titans.size():
		_build_titan(i)
	_build_root_mesh()
	set_night(0.0)


static func data(variant: int) -> Dictionary:
	if not _data_cache.has(variant):
		var f := FileAccess.open(DATA_PATH % variant, FileAccess.READ)
		_data_cache[variant] = JSON.parse_string(f.get_as_text()) if f else {}
	return _data_cache[variant]


static func _v(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


# --- Olbrzym: model i kolizja ---------------------------------------------------

func _build_titan(i: int) -> void:
	var t: Dictionary = _terrain.titans[i]
	var pos: Vector2 = t["pos"]
	var variant: int = t["variant"]
	var info := data(variant)
	var holder := Node3D.new()
	holder.name = "Titan%d" % i
	holder.position = Vector3(pos.x, MarshTerrain.WATER_Y, pos.y)
	holder.rotation.y = float(t["yaw"])
	add_child(holder)
	var model := (load(MODEL_PATH % variant) as PackedScene).instantiate() as Node3D
	holder.add_child(model)
	if new_shapes:
		_dress(holder, model, variant)
	MarshProps.apply(model, "titan")
	var xf := holder.transform
	var body := StaticBody3D.new()
	body.name = "Collision"
	body.collision_layer = 1
	body.collision_mask = 0
	holder.add_child(body)
	# Pień: walce wzdłuż osi.
	var trunk: Array = info.get("trunk", [])
	for k in trunk.size() - 1:
		var a := _v(trunk[k]["p"])
		var b := _v(trunk[k + 1]["p"])
		var cyl := CylinderShape3D.new()
		cyl.radius = float(trunk[k]["r"]) * 0.93
		cyl.height = a.distance_to(b) + 0.4
		_add_shape(body, cyl, a, b)
	# Najniższe konary: kapsuły (po wierzchu da się chodzić).
	var limb_tops: Array[Vector3] = []
	var limbs: Array = []  # [PackedVector3Array punkty w świecie, PackedFloat32Array promienie]
	for limb: Array in info.get("limbs", []):
		var lp := PackedVector3Array()
		var lr := PackedFloat32Array()
		for q: Dictionary in limb:
			lp.append(xf * _v(q["p"]))
			lr.append(float(q["r"]))
		limbs.append([lp, lr])
		for k in limb.size() - 1:
			var a := _v(limb[k]["p"])
			var b := _v(limb[k + 1]["p"])
			var r := minf(float(limb[k]["r"]), float(limb[k + 1]["r"])) * 0.92
			var cap := CapsuleShape3D.new()
			cap.radius = r
			cap.height = a.distance_to(b) + 2.0 * r
			_add_shape(body, cap, a, b)
		var mid: Dictionary = limb[int(limb.size() * 0.3)]
		limb_tops.append(xf * (_v(mid["p"]) + Vector3(0, float(mid["r"]) * 0.95, 0)))
	# Huby-schody: płaskie walce, wierzch na wysokości środka huby.
	var shelves: Array[Vector3] = []
	for sh: Dictionary in info.get("shelves", []):
		var c := _v(sh["p"])
		var cyl := CylinderShape3D.new()
		cyl.radius = float(sh["r"]) * 0.6
		cyl.height = 0.5
		var col := CollisionShape3D.new()
		col.shape = cyl
		col.position = c - Vector3(0, 0.25, 0)
		body.add_child(col)
		shelves.append(xf * c)
	var hollow := xf * _v(info.get("hollow", [0, 30, 0]))
	var center := Vector3(pos.x, MarshTerrain.WATER_Y, pos.y)
	var entry := {"center": center, "roots": [], "shelves": shelves, "limb_tops": limb_tops, "hollow": hollow,
		"r0": float(t["r0"]), "trunk": trunk, "xf": xf, "limbs": limbs}
	titans.append(entry)
	_build_roots(i, entry)
	# Nocą: purpurowa poświata przy pniu (dziupla i huby świecą same).
	for spec in [[center + Vector3(0, 6.0, 0), Color(0.7, 0.35, 1.0), 34.0]]:  # jedno światło na drzewo (wydajność)
		var light := OmniLight3D.new()
		light.light_color = spec[1]
		light.omni_range = spec[2]
		light.shadow_enabled = false
		light.light_volumetric_fog_energy = 1.0
		add_child(light)
		light.global_position = spec[0]
		lights.append(light)


## Nowy wygląd: z modelu zostaje kora, resztę buduje MarshFlora.
func _dress(holder: Node3D, model: Node3D, variant: int) -> void:
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.name.begins_with("Leaves"):
			mi.visible = false
			mi.queue_free()
			continue
		if not _bare.has(variant):
			var bark := ArrayMesh.new()
			for s in mi.mesh.get_surface_count():
				if mi.mesh.surface_get_material(s).resource_name.begins_with("Blackbark"):
					bark.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mi.mesh.surface_get_arrays(s))
					bark.surface_set_material(bark.get_surface_count() - 1, mi.mesh.surface_get_material(s))
			_bare[variant] = bark
		mi.mesh = _bare[variant]
	var crown := MeshInstance3D.new()
	crown.name = "Crown"
	# Huby, blizny i dziupla nie kołyszą się razem z liśćmi i mają te same materiały co set_night.
	crown.mesh = DetailGen.build(MarshFlora.new(), "m_titan", variant, func(n: String, kind: String) -> Material:
		return MarshProps.material(n, kind if n in ["BigLeaf", "Cushion", "Curl", "BellDrop"] else "titan"))
	holder.add_child(crown)


func _add_shape(body: StaticBody3D, shape: Shape3D, a: Vector3, b: Vector3) -> void:
	var col := CollisionShape3D.new()
	col.shape = shape
	var dir := (b - a).normalized()
	var x := dir.cross(Vector3.FORWARD if absf(dir.y) > 0.9 else Vector3.UP).normalized()
	var z := x.cross(dir).normalized()
	col.transform = Transform3D(Basis(x, dir, z), (a + b) * 0.5)
	body.add_child(col)


# --- Korzenie ---------------------------------------------------------------------

## Promień pnia na wysokości y (z danych modelu).
func _trunk_r(entry: Dictionary, y: float) -> float:
	var trunk: Array = entry["trunk"]
	for k in trunk.size() - 1:
		var a := float(trunk[k]["p"][1])
		var b := float(trunk[k + 1]["p"][1])
		if y <= b:
			return lerpf(float(trunk[k]["r"]), float(trunk[k + 1]["r"]), clampf((y - a) / maxf(b - a, 0.01), 0.0, 1.0))
	return float(trunk[-1]["r"])


func _build_roots(i: int, entry: Dictionary) -> void:
	var c3: Vector3 = entry["center"]
	var c := Vector2(c3.x, c3.z)
	var plans: Array = []  # [koniec Vector2, rodzaj, h0 (wysokość przy pniu, -1 = losowa)]
	# Korzeń wejściowy: dochodzi pod najniższą hubę (z wierzchu korzenia wskakuje się na pierwszy stopień).
	var shelves: Array[Vector3] = entry["shelves"]
	var stair_angle := INF
	if not shelves.is_empty():
		var first := shelves[0]
		for s in shelves:
			if s.y < first.y:
				first = s
		var d := Vector2(first.x, first.z) - c
		stair_angle = d.angle()
		plans.append([c + d.normalized() * _rng.randf_range(50.0, 70.0), "stair", first.y - 1.0])
	var n := _rng.randi_range(SPREAD_ROOTS.x, SPREAD_ROOTS.y)
	for k in n:
		var a := TAU * k / n + _rng.randf_range(-0.2, 0.2)
		if stair_angle != INF and absf(angle_difference(a, stair_angle)) < 0.35:
			a += 0.5
		plans.append([c + Vector2.from_angle(a) * _rng.randf_range(45.0, 80.0), "spread", -1.0])
	# Mosty: w poprzek najbliższych kanałów, kończą się 16 m za nimi (do 3, różne kierunki).
	var cands: Array = []
	for ch in _terrain.channels:
		var pts: PackedVector2Array = ch["points"]
		for k in pts.size() - 1:
			var q := pts[k]
			var dq := q.distance_to(c)
			if dq < BRIDGE_RANGE.x or dq > BRIDGE_RANGE.y:
				continue
			var tng := (pts[k + 1] - pts[k]).normalized()
			var nrm := Vector2(-tng.y, tng.x)
			if nrm.dot(q - c) < 0.0:
				nrm = -nrm
			var end := q + nrm * (16.0 + float(ch["half"]))
			if absf(end.x) < _terrain.half_size - 12.0 and absf(end.y) < _terrain.half_size - 12.0:
				cands.append([dq, q, end])
	cands.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var chosen: Array[float] = []
	for cand: Array in cands:
		var ang := ((cand[1] as Vector2) - c).angle()
		var free := true
		for a2 in chosen:
			if absf(angle_difference(ang, a2)) < deg_to_rad(55.0):
				free = false
		if free and _crosses_deep(c, cand[2]):
			chosen.append(ang)
			plans.append([cand[2], "channel", -1.0])
		if chosen.size() >= 3:
			break
	# Do sąsiadów: korzenie z obu stron mijają się i splatają w połowie drogi.
	for j in _terrain.titans.size():
		if j == i:
			continue
		var o: Vector2 = _terrain.titans[j]["pos"]
		if o.distance_to(c) <= NEIGHBOR_RANGE:
			var dv := (o - c).normalized()
			plans.append([c + (o - c) * 0.64 + Vector2(-dv.y, dv.x) * (3.5 if i < j else -3.5), "tree", -1.0])
	# Do areny: dwa korzenie wchodzą w błotne jezioro.
	var ar := Vector2(_terrain.arena.x, _terrain.arena.y)
	if _terrain.arena.z > 0.0 and ar.distance_to(c) <= ARENA_RANGE:
		var dv := (c - ar).normalized()
		var perp := Vector2(-dv.y, dv.x)
		for s in [-1.0, 1.0]:
			plans.append([ar + dv * _terrain.arena.z * 0.45 + perp * s * 7.0, "arena", -1.0])
	var body := StaticBody3D.new()
	body.name = "Roots%d" % i
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for plan: Array in plans:
		var path := _root_path(entry, c, plan[0], plan[1], plan[2])
		var pts: PackedVector3Array = path[0]
		var radii: PackedFloat32Array = path[1]
		(entry["roots"] as Array).append({"points": pts, "radii": radii, "kind": plan[1]})
		_terrain.add_root(pts, radii)
		for k in pts.size() - 1:
			var r := minf(radii[k], radii[k + 1]) * 0.92
			var cap := CapsuleShape3D.new()
			cap.radius = r
			cap.height = pts[k].distance_to(pts[k + 1]) + 2.0 * r
			_add_shape(body, cap, pts[k], pts[k + 1])
		var smooth := _resample(pts, radii, 3)
		_tube("Blackbark", smooth[0], smooth[1], ROOT_SEG, true, 0.12)
		if plan[1] != "spread" or pts[0].distance_to(pts[-1]) > 70.0:
			_vine(smooth[0], smooth[1])
		if _rng.randf() < 0.7:
			_scar(smooth[0], smooth[1])


## Czy prosta od pnia do końca korzenia przechodzi nad głęboką wodą. Wierzchołek kanału przy samym końcu odnogi
## dawał koniec korzenia obok stawu: korzeń mijał kanał bokiem i zamiast mostu szedł nisko nad płycizną.
func _crosses_deep(from: Vector2, to: Vector2) -> bool:
	var steps := maxi(1, int(from.distance_to(to) / 1.5))
	for s in steps + 1:
		var q := from.lerp(to, s / float(steps))
		if _terrain.mesh_height_at(q.x, q.y) < -1.5:
			return true
	return false


## Krzywa korzenia (jak w szkicu, tools/blender/marsh_titans.py: root_path): wije się falami na boki, z pnia schodzi
## łagodnie w dół, nad lądem biegnie 1-2 m nad ziemią, nad głęboką wodą wznosi się w most, na końcu wbija się w bagno.
func _root_path(entry: Dictionary, center: Vector2, end_xy: Vector2, kind: String, h0_override: float) -> Array:
	var rad0 := _rng.randf_range(2.4, 3.2)
	var h0 := h0_override - rad0 if h0_override > 0.0 else _rng.randf_range(6.0, 12.0)
	var r_at := _trunk_r(entry, h0)
	var d0 := end_xy - center
	var length := d0.length()
	var dir := d0.normalized()
	var side := Vector2(-dir.y, dir.x)
	var start := center + dir * r_at * 0.55
	var n := maxi(16, int(length / 3.5))
	var waves := _rng.randf_range(0.8, 1.4) if kind in ["channel", "stair"] else _rng.randf_range(1.2, 2.6)
	var amp := minf(length * 0.12, _rng.randf_range(5.0, 12.0))
	if kind == "stair":
		amp *= 0.4
	elif kind == "channel":
		amp *= 0.2  # most: przechodzi w poprzek nurtu, nie obok
	var phase := _rng.randf_range(0.0, TAU)
	var cruise := _rng.randf_range(1.0, 2.2)
	var xy: Array[Vector2] = []
	for i in n:
		var u := i / float(n - 1)
		var env := pow(sin(minf(1.0, u * 1.1) * PI), 0.8)
		xy.append(start.lerp(end_xy, u) + side * (amp * env * sin(u * PI * waves + phase)))
	# Najniższy teren do połowy drogi do sąsiednich punktów: punkty są co ok. 3,5 m, a wąska odnoga kanału potrafiła
	# się zmieścić między nimi, więc korzeń szedł nisko nad głęboką wodą zamiast mostem.
	var low := PackedFloat32Array()
	for i in n:
		var m := _terrain.mesh_height_at(xy[i].x, xy[i].y)
		for j: int in [i - 1, i + 1]:
			if j < 0 or j >= n:
				continue
			for f: float in [0.17, 0.33, 0.5]:
				var q := xy[i].lerp(xy[j], f)
				m = minf(m, _terrain.mesh_height_at(q.x, q.y))
		low.append(m)
	var zs := PackedFloat32Array()
	var lift := PackedFloat32Array()  # most: podniesienie nad głęboką wodą (także na sąsiednich punktach)
	lift.resize(n)
	for i in n:
		var g := low[i]
		if g < -0.9:
			var l := 4.0 + 2.0 * clampf((-g - 0.9) / 1.5, 0.0, 1.0)
			for j in range(maxi(0, i - 2), mini(n, i + 3)):
				lift[j] = maxf(lift[j], l - 0.5 * absf(j - i))
	for i in n:
		var q := xy[i]
		var g := _terrain.mesh_height_at(q.x, q.y)
		var z := maxf(maxf(g, 0.0) + cruise, lift[i])
		var k := clampf(i / float(n - 1) * length / 30.0, 0.0, 1.0)
		zs.append(lerpf(h0, z, k * k * (3.0 - 2.0 * k)))
	for pass_i in 3:
		var sm := zs.duplicate()
		for i in range(1, n - 1):
			sm[i] = (zs[i - 1] + 2.0 * zs[i] + zs[i + 1]) / 4.0
		zs = sm
	for i in n:  # po wygładzeniu most nad głęboką wodą nie schodzi niżej niż 3,2 m
		if low[i] < -1.2:
			zs[i] = maxf(zs[i], 3.2)
	var pts := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in n:
		var u := i / float(n - 1)
		var rad := rad0 * (1.0 - 0.62 * pow(u, 0.8)) + 0.55
		var q := xy[i]
		var g := _terrain.mesh_height_at(q.x, q.y)
		var z := zs[i]
		var tail := clampf((u * length - (length - 9.0)) / 9.0, 0.0, 1.0)
		if tail > 0.0:
			z = lerpf(z, g - 1.2, pow(tail, 1.3))
		else:
			z = maxf(z, g + rad * 0.5)
		pts.append(Vector3(q.x, z, q.y))
		radii.append(rad)
	return [pts, radii]


## Gładsza krzywa do siatki (Catmull-Rom, `per` punktów na odcinek).
static func _resample(pts: PackedVector3Array, radii: PackedFloat32Array, per: int) -> Array:
	var out := PackedVector3Array()
	var rr := PackedFloat32Array()
	for i in pts.size() - 1:
		var p0 := pts[maxi(i - 1, 0)]
		var p1 := pts[i]
		var p2 := pts[i + 1]
		var p3 := pts[mini(i + 2, pts.size() - 1)]
		for k in per:
			var t := k / float(per)
			out.append(p1.cubic_interpolate(p2, p0, p3, t))
			rr.append(lerpf(radii[i], radii[i + 1], t))
	out.append(pts[-1])
	rr.append(radii[-1])
	return [out, rr]


# --- Siatki (rurki) -----------------------------------------------------------------

func _arr(mat: String) -> Array:
	if not _arrays.has(mat):
		_arrays[mat] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
	return _arrays[mat]


## Rurka wzdłuż punktów (ramka transportowana, UV.x wzdłuż, UV.y dookoła). bark: kolor kory z mchem na wierzchu.
func _tube(mat: String, pts: PackedVector3Array, radii: PackedFloat32Array, seg: int, bark: bool, wobble := 0.0,
		color := Color(1, 1, 1, 1), alpha_mid := false) -> void:
	var a := _arr(mat)
	var verts: PackedVector3Array = a[0]
	var normals: PackedVector3Array = a[1]
	var colors: PackedColorArray = a[2]
	var uvs: PackedVector2Array = a[3]
	var idx: PackedInt32Array = a[4]
	var n := pts.size()
	var base := verts.size()
	var tangent := (pts[1] - pts[0]).normalized()
	var normal := tangent.cross(Vector3.UP).normalized()
	if normal.length() < 0.1:
		normal = Vector3.RIGHT
	var total := 0.0
	for i in n:
		if i > 0:
			total += pts[i].distance_to(pts[i - 1])
		var t := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		normal = (normal - t * normal.dot(t)).normalized()
		var binormal := t.cross(normal)
		for j in seg + 1:
			var ang := TAU * j / seg
			var dirv := normal * cos(ang) + binormal * sin(ang)
			var r := radii[i]
			if wobble > 0.0:
				r *= 1.0 + wobble * _noise.get_noise_3dv(pts[i] * 0.6 + dirv * 2.0)
			var p := pts[i] + dirv * r
			verts.append(p)
			normals.append(dirv)
			uvs.append(Vector2(i / float(n - 1), j / float(seg)))
			if bark:
				colors.append(_bark(p, dirv))
			else:
				var c := color
				if alpha_mid:
					c.a = 0.35 + 0.65 * sqrt(sin(PI * i / float(n - 1)))
				colors.append(c)
	for i in n - 1:
		for j in seg:
			var v0 := base + i * (seg + 1) + j
			var v1 := v0 + seg + 1
			idx.append_array([v0, v1, v0 + 1, v0 + 1, v1, v1 + 1])
	a[0] = verts
	a[1] = normals
	a[2] = colors
	a[3] = uvs
	a[4] = idx


## Kolor kory (jak _bark w szkicu): szarobrązowa, bruzdy, porosty, smugi mchu, mokry pas przy wodzie, mech na wierzchu.
func _bark(p: Vector3, nrm: Vector3) -> Color:
	# Ta sama kora co pień z modelu (marsh_titans.py: _bark): szarobrązowa, bruzdy, porosty, smugi mchu.
	var n := _noise.get_noise_3d(p.x * 0.3, p.y * 0.8, p.z * 0.3) * 0.6
	var c := Color(0.15, 0.12, 0.095) * (0.75 + 0.45 * n)
	var furrow := _noise.get_noise_3d(p.x * 1.4, p.y * 0.5, p.z * 1.4) * 0.6
	c *= 0.7 + 0.4 * clampf(0.5 + furrow, 0.0, 1.0)
	var lich := _noise.get_noise_3d(p.x * 0.12 + 30.0, p.y * 0.12, p.z * 0.12) * 0.6
	if lich > 0.25:
		c = c.lerp(Color(0.36, 0.37, 0.3), minf(1.0, (lich - 0.25) * 3.0) * 0.45)
	var streak := _noise.get_noise_3d(p.x * 0.2 + 5.0, p.y * 0.04, p.z * 0.2) * 0.6
	if streak > 0.15:
		c = c.lerp(Color(0.13, 0.19, 0.06), minf(1.0, (streak - 0.15) * 2.5) * 0.7)
	if p.y < 1.5:
		c = c.lerp(Color(0.05, 0.07, 0.035), clampf((1.5 - p.y) / 1.5, 0.0, 1.0) * 0.8)
	if nrm.y > 0.5:  # mech na wierzchu korzenia (tam się chodzi), stonowany jak smugi na pniu
		var k := pow(clampf((nrm.y - 0.5) / 0.5, 0.0, 1.0), 0.8) * 0.6
		c = c.lerp(MOSS * (0.85 + 0.35 * clampf(0.5 + n, 0.0, 1.0)), k)
	c.a = 0.0
	return c


## Pnącze owinięte spiralą wokół korzenia.
func _vine(pts: PackedVector3Array, radii: PackedFloat32Array) -> void:
	var turns := _rng.randf_range(4.0, 9.0)
	var u0 := _rng.randf_range(0.1, 0.3)
	var u1 := _rng.randf_range(0.6, 0.95)
	var ph := _rng.randf_range(0.0, TAU)
	var m := 50
	var vp := PackedVector3Array()
	var vr := PackedFloat32Array()
	for i in m:
		var f := lerpf(u0, u1, i / float(m - 1)) * (pts.size() - 1)
		var k := mini(int(f), pts.size() - 2)
		var c := pts[k].lerp(pts[k + 1], f - k)
		var rad := lerpf(radii[k], radii[k + 1], f - k)
		var t := (pts[k + 1] - pts[k]).normalized()
		var nx := (Vector3.UP - t * Vector3.UP.dot(t)).normalized()
		var ny := t.cross(nx)
		var a := ph + turns * TAU * i / float(m - 1)
		vp.append(c + (nx * cos(a) + ny * sin(a)) * rad * 1.02)
		vr.append(0.35 + 0.15 * sin(i * 0.7))
	_tube("Blackbark", vp, vr, 6, true)


## Świecąca żyła wzdłuż boku korzenia (purpurowa blizna, w grze pulsuje falą wzdłuż).
func _scar(pts: PackedVector3Array, radii: PackedFloat32Array) -> void:
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	var u0 := _rng.randf_range(0.02, 0.15)
	var u1 := _rng.randf_range(0.35, 0.7)
	var ang0 := side * _rng.randf_range(0.6, 1.2)
	if new_shapes:
		# dwa, trzy krótkie, grube pęknięcia zamiast jednej długiej linii
		var length := 0.0
		for i in pts.size() - 1:
			length += pts[i].distance_to(pts[i + 1])
		for q in 3:
			var a := u0 + (u1 - u0) * q / 3.0
			_scar_line(pts, radii, side, ang0, a, a + minf(6.0 / length, (u1 - u0) * 0.25), 9, 0.05, 0.2, 7)
		return
	_scar_line(pts, radii, side, ang0, u0, u1, 40, 0.08, 0.07, 5)


func _scar_line(pts: PackedVector3Array, radii: PackedFloat32Array, side: float, ang0: float, u0: float, u1: float, m: int,
		thin: float, thick: float, seg: int) -> void:
	var vp := PackedVector3Array()
	var vr := PackedFloat32Array()
	for i in m:
		var f := lerpf(u0, u1, i / float(m - 1)) * (pts.size() - 1)
		var k := mini(int(f), pts.size() - 2)
		var c := pts[k].lerp(pts[k + 1], f - k)
		var rad := lerpf(radii[k], radii[k + 1], f - k)
		var t := (pts[k + 1] - pts[k]).normalized()
		var nx := (Vector3.UP - t * Vector3.UP.dot(t)).normalized()
		var ny := t.cross(nx)
		var a := ang0 + 0.25 * sin(i * 0.5 + side) + 0.1 * sin(i * 1.7)
		vp.append(c + (nx * cos(a) + ny * sin(a)) * (rad + 0.04))
		vr.append(thin + thick * sin(PI * i / float(m - 1)))
	_tube("TitanScar", vp, vr, seg, false, 0.0, Color(1, 1, 1, 1), true)


func _build_root_mesh() -> void:
	var mesh := ArrayMesh.new()
	for mat: String in _arrays:
		var a: Array = _arrays[mat]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = a[0]
		arrays[Mesh.ARRAY_NORMAL] = a[1]
		arrays[Mesh.ARRAY_COLOR] = a[2]
		arrays[Mesh.ARRAY_TEX_UV] = a[3]
		arrays[Mesh.ARRAY_INDEX] = a[4]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, MarshProps.material_any(mat, "titan"))
	var mi := MeshInstance3D.new()
	mi.name = "Roots"
	mi.mesh = mesh
	add_child(mi)
	_arrays.clear()


# --- Noc ------------------------------------------------------------------------------

## Blizny i huby świecą nocą (0 = dzień, 1 = noc); światła przy pniu i w dziupli tylko nocą.
func set_night(night: float) -> void:
	var scar := MarshProps.material("TitanScar", "titan")
	var scar_glow := lerpf(SCAR_DAY, SCAR_NIGHT_NEW if new_shapes else SCAR_NIGHT, night)
	scar.set_shader_parameter("strength_in", scar_glow)
	scar.set_shader_parameter("strength_out", scar_glow)
	for name in ["TitanShelf", "TitanShelfGill"]:
		var m := MarshProps.material(name, "titan")
		var s := (2.2 if name == "TitanShelfGill" else 1.2) * (0.66 if new_shapes else 1.0)
		m.set_shader_parameter("strength_in", s * night)
		m.set_shader_parameter("strength_out", s * night)
	for light in lights:
		light.light_energy = 2.2 * night
		light.visible = night > 0.05


## Najbliższy olbrzym (do testów i znajdziek): indeks albo -1.
func nearest(p: Vector3) -> int:
	var best := -1
	var bd := INF
	for i in titans.size():
		var d := Vector2(p.x, p.z).distance_to(Vector2(titans[i]["center"].x, titans[i]["center"].z))
		if d < bd:
			bd = d
			best = i
	return best
