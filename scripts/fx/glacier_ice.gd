class_name GlacierIce
extends Node3D
## Lodowiec etapu 3 Mroźnych Szczytów (docs/Mrozne_Szczyty_etap3.md), warstwa na PeaksTerrain: co jest POD lodem.
## Teren to mapa wysokości, więc nie ma w nim tuneli. Dlatego:
##   1. layout(): z ziarna mapy rozkłada na lodowcu tunele (po jednej stronie), linie przesunięć i okna czystego lodu
##      (po drugiej) i miejsce na Arkę; stare szczeliny omijają te miejsca (blocks()),
##   2. carve(): wycina tunele, przyszłe szczeliny, wnęki pod oknami i jezioro w kotle w kopii mapy wysokości: z niej są
##      siatka i kolizja ziemi,
##   3. finish(): przykrywa wycięcia pokrywami z tych samych pól siatki i tym samym shaderem co lodowiec, więc nie widać
##      różnicy. PeaksTerrain._grid trzyma wierzch (pokrywy), czyli stwory i detale stoją na lodzie, a nie na dnie.
## Przesunięcie lodowca (open_line) zdejmuje pokrywę: szczelina już pod nią jest.

const TUNNELS := 3
const TUNNEL_LENGTH := Vector2(38.0, 58.0)
const TUNNEL_DEPTH := 7.0
## Przekrój tunelu: pół szerokości, środek i pół wysokości (sklepienie 5 m nad podłogą).
const ARCH_R := 3.4
const ARCH_MID := 1.9
const ARCH_H := 3.1
const NICHE_GAP := 15.0
const NICHE_DEPTH := 2.7
const NICHE_HALF := 1.5
const LINES := Vector2i(6, 8)
const LINE_LENGTH := 17.0
const LINE_GAP := 10.5
const LINE_DEPTH := 3.5
const WINDOWS := Vector2i(2, 3)
const WINDOW := Vector2(7.5, 4.6)
const WINDOW_DEPTH := 6.5
const HOLE_R := 2.1
## Jezioro w kotle: promień płyty lodu i głębokość pod nią.
const PLATE_R := 21.0
const LAKE_DEPTH := 6.0


class Tunnel:
	## Oś co 1 m (od otworu w górze lodowca do portalu na dole), podłoga i wierzch lodu w każdym punkcie.
	var pts := PackedVector2Array()
	var floor_y := PackedFloat32Array()
	var surf_y := PackedFloat32Array()
	## Indeks portalu: od niego do końca odkryta rampa.
	var portal := 0
	## Wnęki: Vector2(indeks osi, strona -1/1).
	var niches: Array[Vector2] = []

	func dir(i: int) -> Vector2:
		return (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()

	func side(i: int) -> Vector2:
		var d := dir(i)
		return Vector2(-d.y, d.x)

	func point(f: float) -> Vector3:
		var i := clampi(int(f), 0, pts.size() - 2)
		var k := clampf(f - i, 0.0, 1.0)
		var p := pts[i].lerp(pts[i + 1], k)
		return Vector3(p.x, lerpf(floor_y[i], floor_y[i + 1], k), p.y)

	## Najbliższy punkt osi: Vector2(odległość, indeks z ułamkiem).
	func near(p: Vector2) -> Vector2:
		var best := INF
		var at := 0.0
		for i in pts.size() - 1:
			var ab := pts[i + 1] - pts[i]
			var k := clampf((p - pts[i]).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
			var d := p.distance_squared_to(pts[i] + ab * k)
			if d < best:
				best = d
				at = i + k
		return Vector2(sqrt(best), at)


class ShiftLine:
	## Od ślepego końca (a) do wyjścia rampą (b).
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var opened := false
	var cover: Node3D
	var nodes := PackedInt32Array()

	func near(p: Vector2) -> Vector2:
		var ab := b - a
		var k := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		return Vector2(p.distance_to(a + ab * k), k * ab.length())


var tunnels: Array[Tunnel] = []
var lines: Array[ShiftLine] = []
## Okna czystego lodu: środek i kierunek dłuższej osi (w poprzek lodowca).
var windows: Array[Dictionary] = []
## Arka: Vector3(x, z, 1 = jest), kierunek od wyrwy na lodowiec (poziomo) i kierunek dziobu (w górę lodowca).
var ark := Vector3.ZERO
var ark_out := Vector2.RIGHT
var ark_bow := Vector2.UP
var plate_y := 0.0

var _t: PeaksTerrain
var _rng := RandomNumberGenerator.new()
## Wycięte wysokości (siatka ziemi) i oznaczenia węzłów: 0 = nic, 1 = wycięty pod pokrywą, 2 = wycięty odkryty.
var _carved := PackedFloat32Array()
## Wierzch lodu sprzed wycięć (nadproża portali i kołnierze otworów).
var _top := PackedFloat32Array()
var _mark := PackedByteArray()
var _cells: Dictionary = {}


## Rozkład w układzie lodowca (s = droga od kotła w dół, lat = w bok). Osobne ziarno: reszta mapy jak w etapach 1-2.
func layout(t: PeaksTerrain) -> void:
	_t = t
	name = "GlacierIce"
	_rng.seed = Seeds.derive(t.level_seed, "glacier3")
	var glen := t.glacier_s[t.glacier_s.size() - 1]
	# Pod stromym czołem przy kotle: od miejsca, w którym lodowiec schodzi łagodniej niż 0,8 m na metr.
	var first := 24.0
	while first < glen * 0.4 and (_gz(first - 6.0) - _gz(first + 10.0)) / 16.0 > 0.75:
		first += 1.0
	var step := (glen - 8.0 - first) / TUNNELS
	var sd := 1.0 if _rng.randf() < 0.5 else -1.0
	var ranges: Array[Vector3] = []
	for i in TUNNELS:
		var s0 := first + step * i + _rng.randf_range(0.0, 2.0)
		var length := clampf(step - 4.0, TUNNEL_LENGTH.x, TUNNEL_LENGTH.y)
		length = minf(length, glen - 4.0 - s0)
		var tn := Tunnel.new()
		var ph := _rng.randf() * TAU
		var raw := PackedVector2Array()
		for k in int(length) + 1:
			raw.append(gp(s0 + k, sd * (12.5 + 1.6 * sin(k * 0.13 + ph))))
		tn.pts = _resample(raw)
		tunnels.append(tn)
		ranges.append(Vector3(s0 - 5.0, s0 + length + 5.0, sd))
		sd = -sd
	var want_w := _rng.randi_range(WINDOWS.x, WINDOWS.y)
	var want_l := _rng.randi_range(LINES.x, LINES.y)
	# Wolna strona lodowca w każdym miejscu: naprzeciw tunelu.
	var free: Array[Vector2] = []
	var s := first - 2.0
	while s < glen - 10.0:
		var side := 0.0
		var both := false
		for r in ranges:
			if s > r.x - 3.0 and s < r.y + 3.0:
				if side != 0.0 and side != -r.z:
					both = true
				side = -r.z
		if not both:
			free.append(Vector2(s, side if side != 0.0 else 1.0))
		s += 1.0
	var taken: Array[float] = []
	for k in want_w:
		if free.is_empty():
			break
		var at := free[int(free.size() * (k + 0.5 + _rng.randf_range(-0.12, 0.12)) / want_w)]
		if taken.any(func(q: float) -> bool: return absf(q - at.x) < 24.0):
			continue
		taken.append(at.x)
		windows.append({"c": gp(at.x, at.y * 11.5), "ax": gn(at.x)})
	for f in free:
		if lines.size() >= want_l:
			break
		if taken.any(func(q: float) -> bool: return absf(q - f.x) < LINE_GAP):
			continue
		taken.append(f.x)
		var ln := ShiftLine.new()
		var tilt := _rng.randf_range(-2.0, 2.0)
		ln.a = gp(f.x - tilt, f.y * 20.0)
		ln.b = gp(f.x + tilt, f.y * (20.0 - LINE_LENGTH))
		lines.append(ln)
	_layout_ark(first, glen)


## Arka: bok lodowca, jedno z trzech miejsc, po stronie bez tunelu; wyrwa ku lodowcowi.
func _layout_ark(first: float, glen: float) -> void:
	var spots: Array[Vector3] = []
	for f: float in [0.1, 0.25, 0.4, 0.55, 0.7, 0.85]:
		var s := lerpf(first, glen, f)
		for side: float in [1.0, -1.0]:
			var p := gp(s, side * 26.0)
			if absf(p.x) > _t.half_size - 14.0 or absf(p.y) > _t.half_size - 14.0:
				continue
			if p.distance_to(_t.robot) < 48.0 or p.distance_to(_t.springs_center) < 50.0 or _t.line_distance("trail", p.x, p.y) < 18.0 \
					or p.distance_to(_t.summit) < 62.0:
				continue
			var bad := 0.0
			for tn in tunnels:
				bad += maxf(0.0, 16.0 - tn.near(p).x)
			for ln in lines:  # przy zakręcie lodowca bok bywa blisko jego środka
				bad += 3.0 * maxf(0.0, 13.0 - ln.near(p).x)
			for w in windows:
				bad += 3.0 * maxf(0.0, 18.0 - p.distance_to(w["c"]))
			bad += 2.0 * maxf(0.0, 25.0 - _t.line_distance("glacier", p.x, p.y))
			spots.append(Vector3(s, side, bad))
	if spots.is_empty():
		spots.append(Vector3(glen * 0.55, 1.0, 0.0))
	spots.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z < b.z)
	var pick := spots[_rng.randi() % mini(3, spots.size())]
	var at := gp(pick.x, pick.y * 26.0)
	ark = Vector3(at.x, at.y, 1.0)
	ark_out = -gn(pick.x) * pick.y
	ark_bow = -gd(pick.x)


func _gz(s: float) -> float:
	return PeaksTerrain._interp(_t.glacier_s, _t.glacier_z, s)


## Kierunek dziobu Arki (wyrwa modelu jest po stronie -X, dziób +Z, więc wynika z kierunku wyrwy).
func ark_bow_dir() -> Vector2:
	var b := Vector3(-ark_out.x, 0, -ark_out.y).cross(Vector3.UP)
	return Vector2(b.x, b.z).normalized()


## Punkt lodowca: droga s od kotła, lat w bok.
func gp(s: float, lat: float) -> Vector2:
	var g := _t.glacier
	var gs := _t.glacier_s
	s = clampf(s, 0.0, gs[gs.size() - 1])
	var i := 0
	while i < gs.size() - 2 and gs[i + 1] < s:
		i += 1
	var k := (s - gs[i]) / maxf(gs[i + 1] - gs[i], 0.001)
	return g[i].lerp(g[i + 1], k) + gn(s) * lat


## Kierunek w dół lodowca (wygładzony na 8 m) i normalna w bok.
func gd(s: float) -> Vector2:
	var g := _t.glacier
	var gs := _t.glacier_s
	var a := Vector2(PeaksTerrain._interp(gs, _xs(g, 0), s - 4.0), PeaksTerrain._interp(gs, _xs(g, 1), s - 4.0))
	var b := Vector2(PeaksTerrain._interp(gs, _xs(g, 0), s + 4.0), PeaksTerrain._interp(gs, _xs(g, 1), s + 4.0))
	return (b - a).normalized()


func gn(s: float) -> Vector2:
	var d := gd(s)
	return Vector2(-d.y, d.x)


var _axis_cache: Array[PackedFloat32Array] = []


func _xs(g: PackedVector2Array, axis: int) -> PackedFloat32Array:
	if _axis_cache.is_empty():
		var ax := PackedFloat32Array()
		var ay := PackedFloat32Array()
		for p in g:
			ax.append(p.x)
			ay.append(p.y)
		_axis_cache = [ax, ay]
	return _axis_cache[axis]


static func _resample(raw: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array([raw[0]])
	var acc := 0.0
	for i in range(1, raw.size()):
		var a := raw[i - 1]
		var seg := a.distance_to(raw[i])
		while acc + seg >= 1.0:
			var k := (1.0 - acc) / seg
			a = a.lerp(raw[i], k)
			out.append(a)
			seg = a.distance_to(raw[i])
			acc = 0.0
		acc += seg
	return out


## Miejsca zajęte przez tunele, linie, okna i plac Arki (bez starych szczelin i rzeczy, które zawisłyby w powietrzu).
## Pytania idą w dziesiątki tysięcy (każdy węzeł terenu), więc odległości są raz policzone na siatce terenu.
func blocks(x: float, z: float, margin := 0.0) -> bool:
	if _near.is_empty():
		_index_blocked()
	var n := BiomeTerrain.SAMPLES
	var ext := _t._extent()
	var ix := clampi(roundi((x + ext) / _t.cell), 0, n - 1)
	var iz := clampi(roundi((z + ext) / _t.cell), 0, n - 1)
	return _near[iz * n + ix] < margin


const BLOCK_REACH := 6.0
var _near := PackedFloat32Array()


func _index_blocked() -> void:
	var n := BiomeTerrain.SAMPLES
	_near.resize(n * n)
	_near.fill(99.0)
	for tn in tunnels:
		var bb := _bounds(tn.pts, 10.0 + BLOCK_REACH)
		for i in _nodes_in(bb[0], bb[1]):
			_near[i] = minf(_near[i], tn.near(_node_pos(i)).x - 10.0)
	for ln in lines:
		var bb := _bounds(PackedVector2Array([ln.a, ln.b]), 5.0 + BLOCK_REACH)
		for i in _nodes_in(bb[0], bb[1]):
			_near[i] = minf(_near[i], ln.near(_node_pos(i)).x - 5.0)
	var spots: Array[Vector2] = [Vector2(ark.x, ark.y)]
	for w in windows:
		spots.append(w["c"])
	for c in spots:
		for i in _nodes_in(c - Vector2.ONE * 16.0, c + Vector2.ONE * 16.0):
			_near[i] = minf(_near[i], _node_pos(i).distance_to(c) - 9.5)


# --- Wycinanie ------------------------------------------------------------------

func _node_pos(i: int) -> Vector2:
	var n := BiomeTerrain.SAMPLES
	var ext := _t._extent()
	return Vector2(-ext + (i % n) * _t.cell, -ext + (i / n) * _t.cell)


func _nodes_in(lo: Vector2, hi: Vector2) -> PackedInt32Array:
	var n := BiomeTerrain.SAMPLES
	var ext := _t._extent()
	var out := PackedInt32Array()
	for iz in range(maxi(1, floori((lo.y + ext) / _t.cell)), mini(n - 2, ceili((hi.y + ext) / _t.cell)) + 1):
		for ix in range(maxi(1, floori((lo.x + ext) / _t.cell)), mini(n - 2, ceili((hi.x + ext) / _t.cell)) + 1):
			out.append(iz * n + ix)
	return out


static func _bounds(pts: PackedVector2Array, r: float) -> Array[Vector2]:
	var lo := pts[0]
	var hi := pts[0]
	for p in pts:
		lo = lo.min(p)
		hi = hi.max(p)
	return [lo - Vector2.ONE * r, hi + Vector2.ONE * r]


## Kopia mapy wysokości z wyciętymi tunelami, szczelinami, wnękami pod oknami i jeziorem.
func carve(grid: PackedFloat32Array) -> PackedFloat32Array:
	_carved = grid.duplicate()
	_top = grid.duplicate()
	_mark.resize(grid.size())
	_mark.fill(0)
	for k in tunnels.size():
		_profile(tunnels[k])
		_carve_tunnel(tunnels[k], "tunnel%d" % k)
	for k in lines.size():
		var ln := lines[k]
		var bb := _bounds(PackedVector2Array([ln.a, ln.b]), 3.0)
		for i in _nodes_in(bb[0], bb[1]):
			var q := ln.near(_node_pos(i))
			var d := LINE_DEPTH * (1.0 - smoothstep(1.35, 2.9, q.x)) * (1.0 - smoothstep(LINE_LENGTH - 10.0, LINE_LENGTH, q.y))
			if d > 0.12:
				_dig(i, grid[i] - d, 1, "line%d" % k)
				ln.nodes.append(i)
	for k in windows.size():
		var w := windows[k]
		var c: Vector2 = w["c"]
		var ax: Vector2 = w["ax"]
		for i in _nodes_in(c - Vector2.ONE * 9.0, c + Vector2.ONE * 9.0):
			var v := _node_pos(i) - c
			var e := Vector2(v.dot(ax) / WINDOW.x, v.cross(ax) / WINDOW.y).length()
			if e < 1.0:
				_dig(i, grid[i] - WINDOW_DEPTH * (1.0 - smoothstep(0.75, 1.05, e)), 1, "window%d" % k)
	plate_y = _t.plate_y
	for i in _nodes_in(_t.summit - Vector2.ONE * PLATE_R, _t.summit + Vector2.ONE * PLATE_R):
		if _node_pos(i).distance_to(_t.summit) < PLATE_R - 1.0:
			_dig(i, plate_y - LAKE_DEPTH, 1, "")
	return _carved


## Wysokość lodu w punkcie, jakby nic nie było wycięte.
func top_at(x: float, z: float) -> float:
	var n := BiomeTerrain.SAMPLES
	var ext := _t._extent()
	var fx := clampf((x + ext) / _t.cell, 0.0, n - 1.001)
	var fz := clampf((z + ext) / _t.cell, 0.0, n - 1.001)
	var i := int(fz) * n + int(fx)
	var u := fx - int(fx)
	return lerpf(lerpf(_top[i], _top[i + 1], u), lerpf(_top[i + n], _top[i + n + 1], u), fz - int(fz))


func _dig(i: int, y: float, mark: int, key: String) -> void:
	_carved[i] = minf(_carved[i], y)
	_mark[i] = maxi(_mark[i], mark)
	if key == "":
		return
	# Pola siatki, które dotykają wyciętego węzła: pokrywa tej rzeczy.
	if not _cells.has(key):
		_cells[key] = {}
	var n := BiomeTerrain.SAMPLES
	for c in [i, i - 1, i - n, i - n - 1]:
		(_cells[key] as Dictionary)[c] = true


## Podłoga tunelu: równo pod lodem, a przy portalu rampa na powierzchnię (nachylenie do 0,6).
func _profile(tn: Tunnel) -> void:
	var n := tn.pts.size()
	for p in tn.pts:
		tn.surf_y.append(_t.mesh_height_at(p.x, p.y))
	var smooth := PeaksTerrain._movavg(tn.surf_y, 9)
	tn.floor_y.resize(n)
	tn.floor_y[n - 1] = tn.surf_y[n - 1]
	for i in range(n - 2, -1, -1):
		# Stromy lodowiec: raczej głębiej niż stromiej (podłoga nigdy nie schodzi szybciej niż 0,9 m na metr).
		tn.floor_y[i] = clampf(minf(smooth[i], tn.surf_y[i]) - TUNNEL_DEPTH, tn.floor_y[i + 1] - 0.6, tn.floor_y[i + 1] + 0.9)
	# Otwór nie głębszy niż 9 m: na stromym czole tunel zaczyna się niżej.
	while tn.surf_y[0] - tn.floor_y[0] > 9.0 and tn.pts.size() > 24:
		tn.pts.remove_at(0)
		tn.surf_y.remove_at(0)
		tn.floor_y.remove_at(0)
	n = tn.pts.size()
	tn.portal = n - 1
	for i in range(n - 1, -1, -1):
		if tn.surf_y[i] - tn.floor_y[i] >= ARCH_MID + ARCH_H + 0.9:
			tn.portal = i
			break
	var s := 9.0
	var sd := 1.0
	while s < tn.portal - 5.0:
		tn.niches.append(Vector2(s, sd))
		sd = -sd
		s += NICHE_GAP


func _carve_tunnel(tn: Tunnel, key: String) -> void:
	var bb := _bounds(tn.pts, 9.0)
	var hole := tn.pts[0]
	for i in _nodes_in(bb[0], bb[1]):
		var p := _node_pos(i)
		var q := tn.near(p)
		var fy := tn.point(q.y).y
		var covered := q.y < tn.portal + 0.5
		var reach := 8.0 if covered else 3.6
		if q.x > reach:
			continue
		if covered:
			_dig(i, fy - 0.7, 1, key)
		else:
			# Odkryta rampa przed portalem: dno równo z podłogą, ściany strome.
			var k := smoothstep(2.6, 3.6, q.x)
			var y := lerpf(fy, _carved[i], k)
			if y < _carved[i] - 0.05:
				_dig(i, y, 2, "")
	_cells[key]["hole"] = hole


func carved(i: int) -> bool:
	return not _mark.is_empty() and _mark[i] > 0


# --- Pokrywy --------------------------------------------------------------------

## Pokrywy nad wycięciami; `material` = shader ziemi. Wołane po zbudowaniu siatki i masek terenu.
func finish(material: Material) -> void:
	var n := BiomeTerrain.SAMPLES
	for i in _mark.size():
		if _mark[i] == 2:
			_t._grid[i] = _carved[i]
	var colors := {}
	for i in _mark.size():
		if _mark[i] == 1:
			var m := _surface_mask(i)
			colors[i] = m
			_t._snow[i] = m.r
			_t._ice[i] = m.g
	for key: String in _cells:
		var cells: Dictionary = _cells[key]
		var hole: Vector2 = cells.get("hole", Vector2.INF)
		var tn: Tunnel = tunnels[int(key.trim_prefix("tunnel"))] if key.begins_with("tunnel") else null
		var list := PackedInt32Array()
		for c: Variant in cells:
			if not (c is int):
				continue
			var mid := _node_pos(c) + Vector2.ONE * _t.cell * 0.5
			if tn:
				if mid.distance_to(hole) < HOLE_R + 1.2:
					continue  # wytopiony otwór (brzeg domyka lodowy kołnierz)
				var open := false
				for q in [c, c + 1, c + n, c + n + 1]:
					if _mark[q] == 2:
						open = true
				var near := tn.near(mid)
				if open or near.y > tn.portal - 0.6:
					continue  # przed portalem nic nie zwisa (domyka go nadproże)
			list.append(c)
		var is_window := key.begins_with("window")
		var cover := _cover(list, colors, _clear_material() if is_window else material, is_window)
		cover.name = key.capitalize().replace(" ", "")
		add_child(cover)
		if is_window:
			_window_rim(windows[int(key.trim_prefix("window"))])
		if key.begins_with("line"):
			lines[int(key.trim_prefix("line"))].cover = cover


## Wał śniegu i brył wokół okna czystego lodu: zakrywa kwadratowe brzegi pól siatki.
func _window_rim(w: Dictionary) -> void:
	var lump := SphereMesh.new()
	lump.radius = 1.0
	lump.height = 1.1
	lump.radial_segments = 12
	lump.rings = 6
	lump.material = PeaksProps.material("RimSnow")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = lump
	mm.instance_count = 44
	var c: Vector2 = w["c"]
	var ax: Vector2 = w["ax"]
	var ay := Vector2(-ax.y, ax.x)
	for i in mm.instance_count:
		var a := TAU * i / mm.instance_count
		var p := c + ax * cos(a) * (WINDOW.x + 1.1) + ay * sin(a) * (WINDOW.y + 1.1)
		var s := _rng.randf_range(0.7, 1.9)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s * 1.4, s * 0.3, s)),
			Vector3(p.x, _t.mesh_height_at(p.x, p.y) - 0.1, p.y)))
	var mi := MultiMeshInstance3D.new()
	mi.name = "WindowRim"
	mi.multimesh = mm
	add_child(mi)


func _surface_mask(i: int) -> Color:
	var n := BiomeTerrain.SAMPLES
	var g := _t._grid
	var nrm := Vector3(-(g[i + 1] - g[i - 1]) / (2.0 * _t.cell), 1.0, -(g[i + n] - g[i - n]) / (2.0 * _t.cell)).normalized()
	var p := _node_pos(i)
	return _t._masks(p.x, p.y, g[i], nrm)


func _cover(cells: PackedInt32Array, colors: Dictionary, mat: Material, clear: bool) -> Node3D:
	var n := BiomeTerrain.SAMPLES
	var g := _t._grid
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var index := {}
	var faces := PackedVector3Array()
	var lift := 0.03 if clear else 0.0
	var at := func(i: int) -> Vector3:
		var p := _node_pos(i)
		return Vector3(p.x, g[i] + lift, p.y)
	for c in cells:
		for q: int in [c, c + 1, c + n, c + n + 1]:
			if index.has(q):
				continue
			index[q] = index.size()
			st.set_normal(Vector3(-(g[q + 1] - g[q - 1]) / (2.0 * _t.cell), 1.0, -(g[q + n] - g[q - n]) / (2.0 * _t.cell)).normalized())
			st.set_color(Color(0.8, 0.9, 0.95) if clear else colors[q] if colors.has(q) else _surface_mask(q))
			st.add_vertex(at.call(q))
	for c in cells:
		for q: int in [c, c + 1, c + n, c + 1, c + n + 1, c + n]:
			st.add_index(index[q])
			faces.append(at.call(q))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.set_meta("no_outline", true)
	if clear:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	mi.add_child(body_for(faces))
	return mi


static func body_for(faces: PackedVector3Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group("terrain")
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	return body


func _clear_material() -> Material:
	return PeaksProps.material("PkClearIce")


## Przesunięcie lodowca: pokrywa znika, szczelina jest otwarta (wysokości i maska lodu też).
func open_line(k: int) -> void:
	var ln := lines[k]
	if ln.opened:
		return
	ln.opened = true
	for i in ln.nodes:
		_t._grid[i] = _carved[i]
		_t._ice[i] = 1.0
		_t._snow[i] = 0.0
	if ln.cover:
		ln.cover.queue_free()
		ln.cover = null


## Tunel, w którym jest punkt: {"tunnel": Tunnel, "k": numer, "f": indeks osi, "lat": w bok} albo pusty słownik.
func tunnel_at(p: Vector3) -> Dictionary:
	for k in tunnels.size():
		var tn := tunnels[k]
		var q := tn.near(Vector2(p.x, p.z))
		if q.x > ARCH_R + NICHE_DEPTH + 0.3 or q.y > tn.portal + 1.0:
			continue
		var c := tn.point(q.y)
		if p.y < c.y - 1.5 or p.y > c.y + ARCH_MID + ARCH_H + 0.6:
			continue
		var i := clampi(int(q.y), 0, tn.pts.size() - 1)
		return {"tunnel": tn, "k": k, "f": q.y, "lat": (Vector2(p.x, p.z) - tn.pts[i]).dot(tn.side(i))}
	return {}


## We wnęce: bokiem głębiej niż ściana tunelu, przy osi wnęki.
func in_niche(p: Vector3) -> bool:
	var at := tunnel_at(p)
	if at.is_empty():
		return false
	for nc in (at["tunnel"] as Tunnel).niches:
		if absf(float(at["f"]) - nc.x) < NICHE_HALF + 0.5 and float(at["lat"]) * nc.y > ARCH_R - 0.7:
			return true
	return false
