class_name DetailGen
extends RefCounted
## Detale lasu i bagien z ziarna, zamiast modeli z Blendera. Siatki mają tę samą konwencję co modele,
## więc działają ze wspólnymi shaderami (ruch, falowanie, pulsowanie) bez zmian:
##   powierzchnie nazwane jak materiały ForestProps / MarshProps ("FernLeaf", "InkRim", "Sedge", ...),
##   kolor wierzchołka = odcień (mnożony przez kolor materiału), alfa = maska świecenia,
##   UV.x = od nasady do brzegu / czubka (siła świecenia, falowanie), UV.y = wzdłuż brzegu (blaszki).
## Detale naziemne rosną w +Y od (0,0,0), ścienne w +Z (od ściany) jak w modelach.
## Każdy rodzaj ma VARIANTS kształtów (ziarno Seeds.derive(1, rodzaj, wariant)); ForestDetails
## i MarshDetails dzielą egzemplarze między warianty.

const VARIANTS := 6
const FOREST := ["fern_a", "fern_b", "shrub", "inkcap_a", "inkcap_b", "coral", "ghost_ground", "ghost_wall_a",
	"ghost_wall_b", "ruffle", "oyster", "rock_a", "rock_b", "log", "snag", "shelfcap"]
const MARSH := ["tussock_a", "tussock_b", "tussock_dry", "reeds", "lily_a", "lily_b", "heather_a", "heather_b",
	"knees", "log_marsh", "blackroot_a", "blackroot_b", "blackroot_c", "weeper_a", "weeper_b",
	"gnarl", "gnarl_far"]
const GOLDEN := 2.39996

static var _cache := {}


class Surf:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()


var _rng := RandomNumberGenerator.new()
var _surfs := {}
var _variant := 0


static func has_kind(kind: String) -> bool:
	return FOREST.has(kind) or MARSH.has(kind)


## Siatka wariantu (z pamięci). `material`: (nazwa materiału, rodzaj) -> Material.
static func mesh(kind: String, variant: int, material: Callable) -> ArrayMesh:
	return build(DetailGen.new(), kind, variant, material)


## Wspólna budowa siatki; `g`: generator z metodą "_k_<rodzaj>" (DetailGen albo MarshFlora).
static func build(g: DetailGen, kind: String, variant: int, material: Callable) -> ArrayMesh:
	var key := "%s#%d" % [kind, variant]
	if _cache.has(key):
		return _cache[key]
	g._rng.seed = Seeds.derive(1, kind, variant)
	g._variant = variant
	g.call("_k_" + kind)
	var m := ArrayMesh.new()
	for surf_name: String in g._surfs:
		var s: Surf = g._surfs[surf_name]
		if s.verts.is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = s.verts
		arr[Mesh.ARRAY_NORMAL] = s.normals
		arr[Mesh.ARRAY_TEX_UV] = s.uvs
		arr[Mesh.ARRAY_COLOR] = s.colors
		arr[Mesh.ARRAY_INDEX] = s.indices
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.surface_set_material(m.get_surface_count() - 1, material.call(surf_name, kind))
	_cache[key] = m
	return m


# ================================================================ las

func _k_fern_a() -> void:
	var n := _rng.randi_range(8, 12)
	var L0 := _rng.randf_range(0.9, 1.35)
	for i in n:
		var az := i * GOLDEN + _rng.randf_range(-0.3, 0.3)
		_frond(Vector3(cos(az), 0, sin(az)) * 0.05, az, _rng.randf_range(0.45, 1.05), L0 * _rng.randf_range(0.7, 1.1), _rng.randf_range(1.1, 2.0))
	for i in _rng.randi_range(1, 3):
		var az := _rng.randf() * TAU
		_fiddlehead(Vector3(cos(az), 0, sin(az)) * 0.08, az, _rng.randf_range(0.25, 0.5))


func _k_fern_b() -> void:
	# obca paproć drzewiasta: krótki, kudłaty pień i korona dużych liści
	var h := _rng.randf_range(0.45, 0.95)
	var pts := _curve(Vector3.ZERO, Vector3.UP, h, 6, 0.15)
	_tube("Bark", pts, 0.1, 0.08, 7, Color(0.28, 0.2, 0.25), Color(0.36, 0.26, 0.3))
	for k in 10:
		var t := float(k) / 10.0
		var az := k * GOLDEN
		var p := _along(pts, t)
		_strip("Bark", PackedVector3Array([p, p + Vector3(cos(az), -0.6, sin(az)) * 0.12]), [0.05, 0.01], Vector3(-sin(az), 0, cos(az)), Color(0.4, 0.3, 0.32), Color(0.55, 0.42, 0.4), 0.0, 0.0, Vector3.UP)
	var top := pts[pts.size() - 1]
	var n := _rng.randi_range(7, 10)
	var L0 := _rng.randf_range(1.4, 1.9)
	for i in n:
		var az := i * GOLDEN + _rng.randf_range(-0.2, 0.2)
		_frond(top + Vector3(cos(az), 0, sin(az)) * 0.06, az, _rng.randf_range(0.2, 0.85), L0 * _rng.randf_range(0.75, 1.05), _rng.randf_range(1.2, 2.2))
	for i in _rng.randi_range(1, 2):
		_fiddlehead(top, _rng.randf() * TAU, _rng.randf_range(0.3, 0.45))


func _k_shrub() -> void:
	var stems := _rng.randi_range(5, 8)
	for i in stems:
		var az := i * GOLDEN + _rng.randf_range(-0.3, 0.3)
		var dir := Vector3(cos(az) * 0.5, 1.0, sin(az) * 0.5).normalized()
		var length := _rng.randf_range(0.8, 1.4)
		var pts := _curve(Vector3(cos(az), 0, sin(az)) * 0.06, dir, length, 6, 0.35)
		_tube("Bark", pts, 0.03, 0.012, 5, Color(0.3, 0.22, 0.28), Color(0.4, 0.3, 0.36))
		var tips: Array[Vector3] = [pts[pts.size() - 1]]
		for k in _rng.randi_range(1, 3):
			var t := _rng.randf_range(0.4, 0.85)
			var p := _along(pts, t)
			var d2 := (dir + Vector3(_rng.randf_range(-1, 1), 0.2, _rng.randf_range(-1, 1)) * 0.7).normalized()
			var tw := _curve(p, d2, length * 0.4, 4, 0.3)
			_tube("Bark", tw, 0.015, 0.008, 4, Color(0.35, 0.25, 0.3), Color(0.42, 0.3, 0.36))
			tips.append(tw[tw.size() - 1])
			_leaves_along(tw, 5, 0.09)
		_leaves_along(pts, 9, 0.11)
		for tip in tips:
			if _rng.randf() < 0.75:
				var hang := tip + Vector3(0, -_rng.randf_range(0.04, 0.14), 0)
				_tube("Bark", PackedVector3Array([tip, hang]), 0.006, 0.005, 3, Color(0.4, 0.3, 0.35), Color(0.4, 0.3, 0.35))
				var r := _rng.randf_range(0.05, 0.09)
				_blob("BulbGlow", hang - Vector3(0, r * 0.8, 0), Vector3(r, r * 1.2, r), 1, 0.12, func(_d: Vector3, _k: float) -> Color: return Color(1.0, 0.9, 1.0, 1.0))


func _k_inkcap_a() -> void:
	for i in _rng.randi_range(2, 4):
		var a := _rng.randf() * TAU
		var at := Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.0, 0.25)
		_inkcap(at, _rng.randf_range(0.5, 1.3), _rng.randf_range(0.0, 0.3))


func _k_inkcap_b() -> void:
	_inkcap(Vector3.ZERO, _rng.randf_range(1.5, 2.2), _rng.randf_range(0.0, 0.6))
	if _rng.randf() < 0.6:
		_inkcap(Vector3(_rng.randf_range(0.2, 0.35), 0, _rng.randf_range(-0.2, 0.2)), _rng.randf_range(0.7, 1.2), 0.0)


func _k_coral() -> void:
	for i in _rng.randi_range(3, 5):
		var az := i * GOLDEN + _rng.randf_range(-0.4, 0.4)
		var dir := Vector3(cos(az) * 0.35, 1.0, sin(az) * 0.35).normalized()
		_coral_branch(Vector3(cos(az), 0, sin(az)) * 0.05, dir, _rng.randf_range(0.45, 0.7), 0.05, 0)


func _k_ghost_ground() -> void:
	for i in _rng.randi_range(3, 6):
		var az := _rng.randf() * TAU
		var base := Vector3(cos(az), 0, sin(az)) * _rng.randf_range(0.0, 0.18) + Vector3(0, _rng.randf_range(0.02, 0.18), 0)
		var out := Vector3(cos(az), 0, sin(az))
		_fan("GhostTop", "GhostGill", base, out, Vector3.UP, _rng.randf_range(0.18, 0.4), _rng.randf_range(2.2, 3.4), 0.25, 0.12, Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 1.0))


func _k_ghost_wall_a() -> void:
	_wall_patch(_rng.randi_range(3, 5), 0.55, Vector2(0.2, 0.42), 2)


func _k_ghost_wall_b() -> void:
	_wall_patch(_rng.randi_range(5, 8), 0.9, Vector2(0.3, 0.7), 3)


## Kępa świecących wachlarzy na ścianie: płaskie rozety przyklejone do ściany i półki odstające od niej.
func _wall_patch(n: int, spread: float, size: Vector2, shelves: int) -> void:
	for i in n:
		var base := Vector3(_rng.randf_range(-spread, spread), _rng.randf_range(-spread * 0.8, spread * 0.8), 0.01 * i)
		var R := _rng.randf_range(size.x, size.y)
		var prof: Array[Vector2] = []
		for k in 6:
			var u := float(k) / 5.0
			prof.append(Vector2(R * u, R * 0.12 * u * u))
		var a0 := _rng.randf_range(0.0, 0.8)
		_lathe("GhostTop", base, _basis(Vector3(0, 0, 1)).rotated(Vector3(0, 0, 1), _rng.randf() * TAU), prof, a0, a0 + _rng.randf_range(3.2, 5.6), 26,
			_rng.randf_range(0.15, 0.3), float(_rng.randi_range(6, 11)), _rng.randf() * TAU, Color(0.85, 0.95, 0.85, 1.0), Color(1.15, 1.2, 1.05, 1.0), false)
	for i in shelves:
		var base := Vector3(_rng.randf_range(-spread, spread), _rng.randf_range(-spread * 0.6, spread * 0.6), 0)
		var out := Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(0.1, 0.35), 1.0).normalized()
		_fan("GhostTop", "GhostGill", base, out, Vector3.UP, _rng.randf_range(size.x, size.y) * 0.8, _rng.randf_range(2.2, 3.0), 0.25, 0.14, Color.WHITE, Color.WHITE)


func _k_ruffle() -> void:
	var layers := _rng.randi_range(2, 4)
	for l in layers:
		var R := _rng.randf_range(0.4, 0.7) * lerpf(1.0, 0.55, float(l) / layers)
		var b := _basis(Vector3(0, 0, 1))
		var prof: Array[Vector2] = []
		for k in 7:
			var u := float(k) / 6.0
			prof.append(Vector2(R * u, R * (0.25 + 0.2 * l) * u * u))
		_lathe("RuffleGlow", Vector3(0, 0, 0.02 * l), b, prof, 0.0, TAU, 40, _rng.randf_range(0.18, 0.3), float(_rng.randi_range(9, 15)), _rng.randf() * TAU,
			Color(0.9, 1.0, 0.9, 1.0), Color(1.1, 1.2, 1.0, 1.0), false)


func _k_oyster() -> void:
	var n := _rng.randi_range(3, 6)
	for i in n:
		var y := lerpf(-0.35, 0.4, float(i) / maxf(n - 1, 1)) + _rng.randf_range(-0.08, 0.08)
		var base := Vector3(_rng.randf_range(-0.2, 0.2), y, 0)
		var out := Vector3(_rng.randf_range(-0.25, 0.25), 0.05, 1.0).normalized()
		_fan("OysterTop", "GillOrange", base, out, Vector3.UP, _rng.randf_range(0.28, 0.55), _rng.randf_range(2.2, 3.2), 0.18, 0.08,
			Color(_rng.randf_range(0.85, 1.15), 1.0, _rng.randf_range(0.9, 1.2), 0.0), Color(1.0, 1.0, 1.0, 1.0))


## Shelfcap: półka-huba na ścianie kanionu, po której chodzi gracz (ForestShelves, skala 1,8).
## Blat płaski na y = 0 (kolizja: x ±0,8, z 0,1..1,0), pod nią 2-4 młode półeczki.
func _k_shelfcap() -> void:
	_shelf(Vector3.ZERO, _rng.randf_range(0.98, 1.08), _rng.randf_range(1.0, 1.1), 0.24, true)
	for i in _rng.randi_range(2, 4):
		var sx := (1.0 if i % 2 == 0 else -1.0) * _rng.randf_range(0.3, 0.8)
		var r := _rng.randf_range(0.2, 0.4)
		_shelf(Vector3(sx, -_rng.randf_range(0.36, 0.65), 0), r, r * _rng.randf_range(0.85, 1.1), r * 0.32, false)


## Półka-huba: pół elipsy od ściany (płaszczyzna z = 0) w +Z, falisty obrys z płatami, na blacie
## strefy przyrostu (jaśniejsze i ciemniejsze pasy), gruby zaokrąglony wałek, spód "ShelfGlow"
## (świecące blaszki: UV.x od ściany do brzegu, UV.y wzdłuż brzegu). `walk`: blat płaski (chodzi się po nim),
## inaczej brzeg lekko podniesiony.
func _shelf(c: Vector3, rx: float, rz: float, thick: float, walk: bool) -> void:
	var na := 30 if walk else 14
	var nr := 10 if walk else 5
	var a_half := deg_to_rad(98.0)
	var ph := _rng.randf() * TAU
	var lobes := float(_rng.randi_range(3, 6))
	var bands := _rng.randf_range(4.0, 7.0)
	var lift := 0.0 if walk else _rng.randf_range(0.04, 0.12)
	var lip := thick * 0.55
	# profil: [promień 0..1, wysokość, powierzchnia]; od środka po blacie, przez wałek, spodem z powrotem
	var rows: Array = []
	for i in nr + 1:
		var u := float(i) / nr
		var y := -0.045 * (thick / 0.24) * smoothstep(0.8, 1.0, u)
		y += 0.008 * sin(u * bands * TAU) * smoothstep(0.05, 0.25, u)
		rows.append([u * 0.97, y])
	rows.append([1.0, -0.3 * lip])
	rows.append([1.015, -0.6 * lip])
	var split := rows.size() - 1
	rows.append([1.0, -0.9 * lip])
	for i in nr + 1:
		var u := 1.0 - float(i) / nr
		rows.append([0.96 * u, -lerpf(thick, lip, pow(u, 0.7)) - 0.012 * sin(u * PI)])
	for row: Array in rows:
		row[1] = float(row[1]) + lift * float(row[0]) * float(row[0])
	for part in 2:
		var surf := _s("ShelfTop" if part == 0 else "ShelfGlow")
		var r0 := 0 if part == 0 else split
		var r1 := split if part == 0 else rows.size() - 1
		var start := surf.verts.size()
		for i in range(r0, r1 + 1):
			var p: Array = rows[i]
			var prev: Array = rows[maxi(i - 1, 0)]
			var nxt: Array = rows[mini(i + 1, rows.size() - 1)]
			var tan := Vector2(float(nxt[0]) - float(prev[0]), float(nxt[1]) - float(prev[1])).normalized()
			var n2 := Vector2(-tan.y, tan.x)
			var r := float(p[0])
			for k in na + 1:
				var f := float(k) / na
				var th := lerpf(-a_half, a_half, f)
				var e := 1.0 + 0.07 * sin(th * lobes + ph) + 0.03 * sin(th * 13.0 + ph * 2.0)
				var pos := c + Vector3(sin(th) * rx * r * e, float(p[1]), cos(th) * rz * r * e)
				var nrm := Vector3(sin(th) * n2.x / rx, n2.y, cos(th) * n2.x / rz)
				var col: Color
				if part == 0:
					var z := 0.5 + 0.5 * sin(r * bands * PI + 0.6 * sin(th * 5.0 + ph))
					col = Color(0.6, 0.5, 0.5).lerp(Color(1.3, 1.36, 1.42), z * z * (3.0 - 2.0 * z))
					col *= lerpf(0.65, 1.0, smoothstep(0.0, 0.45, r))
					col = col.lerp(Color(1.5, 1.6, 1.75), smoothstep(0.86, 1.0, r))
					col.a = 0.0
				else:
					col = Color(1, 1, 1, lerpf(0.35, 1.0, clampf(r, 0.0, 1.0)))
				_v(surf, pos, nrm, Vector2(clampf(r, 0.0, 1.0), f), col)
		_ring_indices(surf, start, r1 - r0 + 1, na)


func _k_rock_a() -> void:
	_rock(Vector3(0, 0.25, 0), Vector3(_rng.randf_range(0.8, 1.1), _rng.randf_range(0.6, 0.85), _rng.randf_range(0.75, 1.0)))
	if _rng.randf() < 0.5:
		var a := _rng.randf() * TAU
		_rock(Vector3(cos(a), 0.05, sin(a)) * 0.9, Vector3.ONE * _rng.randf_range(0.25, 0.4))


func _k_rock_b() -> void:
	_rock(Vector3(0, 0.4, 0), Vector3(_rng.randf_range(1.4, 1.8), _rng.randf_range(0.9, 1.3), _rng.randf_range(1.2, 1.6)))
	for i in _rng.randi_range(1, 3):
		var a := _rng.randf() * TAU
		_rock(Vector3(cos(a), 0.1, sin(a)) * _rng.randf_range(1.3, 1.8), Vector3.ONE * _rng.randf_range(0.3, 0.55))


func _k_log() -> void:
	var r := _rng.randf_range(0.5, 0.65)
	var pts := PackedVector3Array()
	var bend := _rng.randf_range(-0.25, 0.25)
	for k in 15:
		var t := float(k) / 14.0
		pts.append(Vector3(lerpf(-3.5, 3.5, t), r * 0.9 + sin(t * PI) * 0.05, sin(t * PI) * bend))
	_log_body("Bark", pts, r, Color(0.2, 0.14, 0.16), Color(0.15, 0.28, 0.17), Color(0.5, 0.4, 0.32))
	for i in _rng.randi_range(2, 4):
		var t := _rng.randf_range(0.15, 0.85)
		var p := _along(pts, t)
		var a := _rng.randf_range(-0.6, PI + 0.6)
		var d := Vector3(_rng.randf_range(-0.3, 0.3), sin(a), cos(a)).normalized()
		_tube("Bark", PackedVector3Array([p + d * r * 0.7, p + d * (r + _rng.randf_range(0.2, 0.5))]), r * 0.22, r * 0.15, 6, Color(0.36, 0.26, 0.28), Color(0.6, 0.5, 0.42))
	for i in _rng.randi_range(4, 8):
		var t := _rng.randf_range(0.1, 0.9)
		var a := _rng.randf_range(0.1, PI - 0.1)
		var side := Vector3(0, sin(a) * 0.6, cos(a)).normalized()
		var p := _along(pts, t) + side * r * 0.95
		var out := (side + Vector3(_rng.randf_range(-0.3, 0.3), 0.2, 0)).normalized()
		_fan("GhostTop", "GhostGill", p, out, Vector3.UP, _rng.randf_range(0.1, 0.22), _rng.randf_range(2.0, 2.8), 0.1, 0.1, Color.WHITE, Color.WHITE)


func _k_snag() -> void:
	var h := _rng.randf_range(5.0, 8.0)
	var r0 := _rng.randf_range(0.45, 0.65)
	var pts := _curve(Vector3.ZERO, Vector3.UP, h, 12, 0.12)
	var sides := 10
	var s := _s("Birch")
	var start := s.verts.size()
	var normal := Vector3.RIGHT
	var vlen := 0.0
	var marks := FastNoiseLite.new()
	marks.seed = _rng.randi()
	marks.frequency = 1.4
	for i in pts.size():
		var t := float(i) / (pts.size() - 1)
		var tan := _tangent(pts, i)
		normal = (normal - tan * normal.dot(tan)).normalized()
		var bi := tan.cross(normal)
		var r := r0 * (1.0 + 0.6 * pow(1.0 - t, 6.0)) * lerpf(1.0, 0.65, t)
		if i > 0:
			vlen += pts[i].distance_to(pts[i - 1])
		for k in sides + 1:
			var a := TAU * k / sides
			var dv := normal * cos(a) + bi * sin(a)
			var p := pts[i] + dv * r
			if i == pts.size() - 1:
				p += tan * _rng.randf_range(0.0, 0.9)  # postrzępiony, złamany wierzchołek
			var m := marks.get_noise_3d(dv.x * 2.0, p.y * 1.6, dv.z * 2.0)
			var dark := 0.35 if m > 0.35 else 1.0
			_v(s, p, dv, Vector2(t, float(k) / sides), Color(dark, dark, dark * 1.05, 0.0))
	_ring_indices(s, start, pts.size(), sides)
	for i in _rng.randi_range(2, 5):
		var hh := _rng.randf_range(1.0, h * 0.8)
		var a := _rng.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		var p := _along(pts, hh / h) + out * r0 * lerpf(1.0, 0.7, hh / h) * 0.9
		_fan("OysterTop", "GillOrange", p, out, Vector3.UP, _rng.randf_range(0.18, 0.38), _rng.randf_range(2.0, 2.8), -0.12, 0.08, Color.WHITE * Color(1, 1, 1, 0), Color.WHITE)


# ================================================================ bagno

func _k_tussock_a() -> void:
	_tussock(Color(0.32, 0.48, 0.2), Color(0.72, 0.78, 0.36), true, 1.0)


func _k_tussock_b() -> void:
	_tussock(Color(0.45, 0.22, 0.18), Color(0.9, 0.5, 0.3), true, 0.9)


func _k_tussock_dry() -> void:
	_tussock(Color(0.55, 0.45, 0.22), Color(0.98, 0.86, 0.52), false, 0.8)


func _k_reeds() -> void:
	var n := _rng.randi_range(9, 16)
	var stems: Array[PackedVector3Array] = []
	for i in n:
		var a := _rng.randf() * TAU
		var base := Vector3(cos(a), -0.3, sin(a)) * Vector3(_rng.randf_range(0.0, 0.45), 1.0, _rng.randf_range(0.0, 0.45))
		var dir := Vector3(_rng.randf_range(-0.12, 0.12), 1.0, _rng.randf_range(-0.12, 0.12)).normalized()
		var pts := _curve(base, dir, _rng.randf_range(1.5, 2.5), 5, 0.06)
		stems.append(pts)
		_strip("Reed", pts, [0.025, 0.02, 0.016, 0.012, 0.008, 0.002], _side_of(dir), Color(0.4, 0.55, 0.25), Color(0.85, 0.82, 0.5), 0.0, 0.0, Vector3(cos(a), 0, sin(a)))
	for i in _rng.randi_range(6, 12):
		var a := _rng.randf() * TAU
		var base := Vector3(cos(a), -0.3, sin(a)) * 0.3
		var out := Vector3(cos(a), 0, sin(a))
		var pts := _arc(base, (Vector3.UP * 2.0 + out).normalized(), _rng.randf_range(0.8, 1.5), _rng.randf_range(0.6, 1.4), out, 6)
		_strip("Reed", pts, [0.04, 0.05, 0.045, 0.035, 0.02, 0.008, 0.001], _side_of(out), Color(0.35, 0.5, 0.22), Color(0.75, 0.75, 0.42), 0.0, 0.0, out)
	for i in _rng.randi_range(2, 5):
		var pts: PackedVector3Array = stems[_rng.randi() % stems.size()]
		var top := pts[pts.size() - 1]
		var lo := _along(pts, 0.8)
		var dir := (top - lo).normalized()
		_tube("Cattail", PackedVector3Array([lo, lo + dir * 0.06, lo + dir * 0.24, lo + dir * 0.28]), 0.03, 0.028, 7, Color.WHITE, Color.WHITE)


func _k_lily_a() -> void:
	for i in _rng.randi_range(3, 6):
		_pad(Vector3(_rng.randf_range(-0.6, 0.6), 0.01, _rng.randf_range(-0.6, 0.6)), _rng.randf_range(0.22, 0.55))


func _k_lily_b() -> void:
	for i in _rng.randi_range(2, 4):
		_pad(Vector3(_rng.randf_range(-0.5, 0.5), 0.01, _rng.randf_range(-0.5, 0.5)), _rng.randf_range(0.25, 0.5))
	for i in _rng.randi_range(1, 2):
		_flower(Vector3(_rng.randf_range(-0.3, 0.3), 0.03, _rng.randf_range(-0.3, 0.3)), _rng.randf_range(0.09, 0.15))


func _k_heather_a() -> void:
	_heather(Color(0.32, 0.36, 0.22), Color(0.85, 0.35, 0.7))


func _k_heather_b() -> void:
	_heather(Color(0.3, 0.3, 0.24), Color(0.92, 0.8, 0.95))


func _k_knees() -> void:
	for i in _rng.randi_range(3, 7):
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(1.4, 3.2)
		var h := _rng.randf_range(0.3, 1.0)
		var rb := _rng.randf_range(0.12, 0.22)
		var prof: Array[Vector2] = [Vector2(rb * 1.4, -0.5), Vector2(rb, 0.0), Vector2(rb * 0.7, h * 0.6), Vector2(rb * 0.85, h * 0.85), Vector2(rb * 0.4, h), Vector2(0.01, h * 1.04)]
		_lathe("Blackbark", Vector3(cos(a) * d, 0, sin(a) * d), _basis(Vector3(_rng.randf_range(-0.15, 0.15), 1, _rng.randf_range(-0.15, 0.15)).normalized()),
			prof, 0.0, TAU, 9, 0.06, 5.0, _rng.randf() * TAU, Color(0.13, 0.11, 0.1), Color(0.22, 0.2, 0.17), true)


func _k_log_marsh() -> void:
	var r := _rng.randf_range(0.42, 0.55)
	var pts := PackedVector3Array()
	var bend := _rng.randf_range(-0.3, 0.3)
	for k in 15:
		var t := float(k) / 14.0
		pts.append(Vector3(lerpf(-3.5, 3.5, t), r * 0.35 + sin(t * PI) * 0.06, sin(t * PI) * bend))
	_log_body("Blackbark", pts, r, Color(0.16, 0.13, 0.12), Color(0.22, 0.3, 0.18), Color(0.4, 0.32, 0.25))
	for i in _rng.randi_range(3, 6):
		var t := _rng.randf_range(0.1, 0.9)
		var a := _rng.randf_range(0.3, PI - 0.3)
		var side := Vector3(0, sin(a) * 0.5, cos(a)).normalized()
		var p := _along(pts, t) + side * r * 0.95
		_fan("Bracket", "BracketGill", p, (side + Vector3(0, 0.15, 0)).normalized(), Vector3.UP, _rng.randf_range(0.12, 0.26), _rng.randf_range(2.0, 2.8), -0.08, 0.06, Color(1, 1, 1, 0.6), Color.WHITE)


func _k_blackroot_a() -> void:
	_blackroot(8.0, 0.32, 2)


func _k_blackroot_b() -> void:
	_blackroot(14.0, 0.42, 4)


func _k_blackroot_c() -> void:
	_blackroot(20.0, 0.52, 5)


func _k_gnarl() -> void:
	_gnarl(true)


## To samo drzewo z daleka: bez najcieńszych gałązek, mniej boków.
func _k_gnarl_far() -> void:
	_rng.seed = Seeds.derive(1, "gnarl", _variant)
	_gnarl(false)


func _k_weeper_a() -> void:
	_weeper(11.0)


func _k_weeper_b() -> void:
	_weeper(14.0)


# ================================================================ drzewa bagna

## Powykręcane martwe drzewo: gruby, pochylony pień, łamane gałęzie w trzech rzędach i pnącza (UV.x: shader je kołysze).
## Ma działać jako sylwetka na tle blasku, więc detal siedzi na krawędziach. Wysokość ok. 9-11 m.
func _gnarl(near: bool) -> void:
	var lean := Vector3(_rng.randf_range(-0.25, 0.25), 1.0, _rng.randf_range(-0.25, 0.25)).normalized()
	_gnarl_branch(Vector3(0, -0.3, 0), lean, 0.62, 8.5, 0, near)
	for i in 6:
		var a := TAU * i / 6.0 + _rng.randf_range(-0.3, 0.3)
		var pts := _gnarl_path(Vector3(0, 1.0, 0), Vector3(cos(a), -0.5, sin(a)).normalized(), _rng.randf_range(2.2, 3.0), 0.2, 5)
		_gnarl_tube(pts, 0.3, 5)


func _gnarl_branch(from: Vector3, dir: Vector3, r: float, length: float, depth: int, near: bool) -> void:
	var steps: int = [8, 6, 5, 3][depth]
	var sides: int = ([9, 6, 4, 3] if near else [6, 4, 3, 3])[depth]
	var pts := _gnarl_path(from, dir, length, 0.16 if depth == 0 else 0.32, steps)
	if near or depth < 3:
		_gnarl_tube(pts, r, sides)
	if depth >= 3:
		return
	for i in [6, 4, 3][depth]:
		var k := _rng.randf_range(0.45 if depth == 0 else 0.3, 1.0)
		var idx := clampi(int(k * steps), 1, steps)
		var along := (pts[idx] - pts[idx - 1]).normalized()
		var out := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.15, 0.6), _rng.randf_range(-1, 1)).normalized()
		_gnarl_branch(pts[idx], (along * 0.35 + out).normalized(), r * lerpf(0.6, 0.3, k), length * _rng.randf_range(0.4, 0.62), depth + 1, near)
	if depth > 0 and _rng.randf() < 0.75:
		for i in 3:
			var at := pts[_rng.randi_range(2, steps)]
			var vine := _gnarl_path(at, Vector3.DOWN, _rng.randf_range(1.0, 3.2), 0.05, 4)
			var face := Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)).normalized()
			if near or i == 0:
				_strip("Deadwood", vine, [0.035, 0.03, 0.03, 0.022, 0.004], face.cross(Vector3.UP), Color(0.3, 0.32, 0.28), Color(0.4, 0.45, 0.36), 0.0, 0.0, face)


## Łamana linia gałęzi: kierunek skręca na każdym odcinku.
func _gnarl_path(from: Vector3, dir: Vector3, length: float, bend: float, steps: int) -> PackedVector3Array:
	var pts := PackedVector3Array([from])
	var d := dir
	for i in steps:
		d = (d + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.6, 0.9), _rng.randf_range(-1, 1)) * bend).normalized()
		pts.append(pts[i] + d * length / steps)
	return pts


func _gnarl_tube(pts: PackedVector3Array, r: float, sides: int) -> void:
	var start := _s("Deadwood").verts.size()
	_tube("Deadwood", pts, r, r * 0.12, sides, Color(0.26, 0.25, 0.27), Color(0.36, 0.34, 0.36))
	var s := _s("Deadwood")
	for i in range(start, s.uvs.size()):
		s.uvs[i] = Vector2(0.0, s.uvs[i].y)  # drewno się nie kołysze, tylko pnącza


## Martwy, czarny pień (cypryśnik): rozszerzona podstawa z przyporami korzeni, złamany, postrzępiony wierzchołek,
## konary z brodami mchu (UV.x wzdłuż pasma: shader je kołysze i rozświetla końce), turkusowe huby.
## Wysokość jak w modelu (pień i kolana w MarshDetails liczą się z promieni z TREES), drobna zmiana w wariantach.
func _blackroot(height: float, r0: float, branches: int) -> void:
	var h := height * _rng.randf_range(0.92, 1.08)
	var y0 := -0.6
	var lean := Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * 0.05 * h
	var ph := _rng.randf() * 10.0
	var pts := PackedVector3Array()
	var radii: Array[float] = []
	for k in 10:
		var t := k / 9.0
		var wob := Vector3(sin(t * 5.0 + ph) * 0.3, 0, cos(t * 4.0 + ph * 1.3) * 0.3) * r0
		pts.append(Vector3(0, y0 + (h - y0) * t, 0) + lean * pow(t, 1.4) + wob)
		radii.append(r0 * (1.0 + 1.9 * exp(-k * 1.25)) * (1.0 - 0.5 * t))
	var lich := FastNoiseLite.new()
	lich.seed = _rng.randi()
	lich.frequency = 0.9
	var bark := func(t: float, a: float, p: Vector3) -> Color:
		var n := 0.5 + 0.5 * sin(a * 6.0 + t * 30.0 + ph)
		var c := Color(0.25, 0.23, 0.22) * (0.8 + 0.4 * n)
		var l := lich.get_noise_3dv(p)
		if l > 0.25:
			c = c.lerp(Color(0.58, 0.6, 0.55), minf(1.0, (l - 0.25) * 3.0) * 0.6)
		if p.y < 1.0:
			c = c.lerp(Color(0.29, 0.35, 0.23), clampf(1.0 - p.y, 0.0, 1.0) * 0.75)
		return Color(c.r, c.g, c.b, 0.0)
	_tube_c("Blackbark", pts, radii, 14, bark, 0.18)
	_broken_top(pts[pts.size() - 1], radii[radii.size() - 1], (pts[pts.size() - 1] - pts[pts.size() - 2]).normalized(), 14, bark)
	for k in _rng.randi_range(4, 6):
		var a := k / 5.0 * TAU + _rng.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		var p0 := pts[0] + Vector3(0, 0.5 + _rng.randf_range(0.9, 1.6), 0)
		var reach := r0 * _rng.randf_range(2.6, 4.0)
		var rp := PackedVector3Array([p0 + d * r0 * 1.2, Vector3(0, 0.3, 0) + d * reach * 0.6, Vector3(0, -0.5, 0) + d * reach])
		_tube_c("Blackbark", _smooth3(rp, 5), [r0 * 0.55, r0 * 0.5, r0 * 0.42, r0 * 0.3, r0 * 0.15], 8, bark)
	var nb := maxi(1, branches + _rng.randi_range(-1, 1))
	for k in nb:
		var t := _rng.randf_range(0.45, 0.88)
		var start := _along(pts, t)
		var rs := lerpf(radii[0], radii[radii.size() - 1], t) * 0.4
		var a := _rng.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		var L := _rng.randf_range(1.5, maxf(1.6, 0.28 * h))
		var broken := _rng.randf() < 0.3
		if broken:
			L *= 0.45
		var up := _rng.randf_range(0.2, 0.7)
		var bp := PackedVector3Array([start, start + d * L * 0.35 + Vector3(0, L * up * 0.5, 0), start + d * L * 0.7 + Vector3(0, L * up * 0.7, 0), start + d * L + Vector3(0, L * up * 0.45, 0)])
		for i in range(1, 4):
			bp[i] += _rand_vec() * 0.2
		var sm := _smooth3(bp, 7)
		_tube_c("Blackbark", sm, [rs, rs * 0.85, rs * 0.7, rs * 0.55, rs * 0.4, rs * (0.3 if broken else 0.22), rs * (0.28 if broken else 0.1)], 8, bark)
		for q in _rng.randi_range(6, 12):
			_beards(_along(sm, _rng.randf_range(0.2, 1.0)), _rng.randi_range(2, 5), _rng.randf_range(0.6, minf(3.5, h * 0.25)))
	if h > 6.0:
		_beards(pts[pts.size() - 1] - Vector3(0, 0.2, 0), _rng.randi_range(3, 8), 1.6)
	for k in _rng.randi_range(1, 3):
		var a := _rng.randf() * TAU
		var hz := _rng.randf_range(0.8, 3.0)
		var t := clampf((hz - y0) / (h - y0), 0.0, 1.0)
		var out := Vector3(cos(a), 0, sin(a))
		var c := _along(pts, t) + out * lerpf(radii[0], radii[radii.size() - 1], t) * 1.6
		for j in _rng.randi_range(2, 4):
			var base := c + Vector3(_rng.randf_range(-0.15, 0.15), j * 0.22, _rng.randf_range(-0.15, 0.15))
			_fan("Bracket", "BracketGill", base, (out + Vector3(0, 0.4, 0)).normalized(), Vector3.UP, _rng.randf_range(0.12, 0.28), _rng.randf_range(2.0, 2.8), _rng.randf_range(0.1, 0.25), 0.08, Color(1, 1, 1, 0.3), Color(1, 1, 1, 1))


## Brody mchu: pasma zwisające z punktu `p` (nie niżej niż 0,3 m nad ziemią).
func _beards(p: Vector3, count: int, max_len: float) -> void:
	for i in count:
		var q := p + Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.1, 0.05), _rng.randf_range(-0.3, 0.3))
		var L := minf(max_len, _rng.randf_range(0.5, 1.0) * max_len)
		if q.y - L < 0.3:
			L = maxf(0.2, q.y - 0.3)
		var sway := Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * 0.12 * L
		var bp := PackedVector3Array([q, q + sway * 0.4 - Vector3(0, L * 0.33, 0), q + sway - Vector3(0, L * 0.7, 0), q + sway * 0.8 - Vector3(0, L, 0)])
		var beard := func(t: float, _a: float, _p: Vector3) -> Color:
			var c := Color(0.77, 0.79, 0.68).lerp(Color(0.62, 0.67, 0.57), t)
			return Color(c.r, c.g, c.b, 0.15 + 0.5 * t)
		_tube_c("MossBeard", bp, [0.035, 0.03, 0.018, 0.004], 3, beard)


## Złamany wierzchołek: postrzępiony pierścień drzazg i ciemne wnętrze.
func _broken_top(top: Vector3, r: float, axis: Vector3, sides: int, bark: Callable) -> void:
	var s := _s("Blackbark")
	var side := _side_of(axis)
	var bi := axis.cross(side)
	var ph := _rng.randf() * TAU
	var ring_lo: Array[int] = []
	var ring_hi: Array[int] = []
	for k in sides + 1:
		var a := TAU * k / sides
		var dv := side * cos(a) + bi * sin(a)
		var spike := (0.7 * maxf(0.0, sin(a * 3.0 + ph)) + 0.25 * _rng.randf()) * r * 2.0
		ring_lo.append(_v(s, top + dv * r, dv, Vector2(1.0, float(k) / sides), bark.call(1.0, a, top)))
		ring_hi.append(_v(s, top + dv * r * 0.8 + axis * spike, dv, Vector2(1.0, float(k) / sides), bark.call(1.0, a, top + axis * spike)))
	for k in sides:
		_tri(s, ring_lo[k], ring_hi[k], ring_lo[k + 1], s.normals[ring_lo[k]])
		_tri(s, ring_lo[k + 1], ring_hi[k], ring_hi[k + 1], s.normals[ring_lo[k + 1]])
	var ci := _v(s, top - axis * r * 0.4, axis, Vector2(1, 0), Color(0.18, 0.15, 0.13, 0.0))
	for k in sides:
		_tri(s, ci, ring_hi[k], ring_hi[k + 1], axis)


## Obca wierzba: pochylony pień, 7 konarów do kopuły, setki pasm liści zwisających do wody
## (shader bagna kołysze je wg wysokości w modelu: hang_top / hang_len z MarshProps.MOTION),
## część zakończona świecącą kroplą miodu.
func _weeper(height: float) -> void:
	var h := height * _rng.randf_range(0.95, 1.05)
	var y0 := -0.5
	var a0 := _rng.randf() * TAU
	var lean := Vector3(cos(a0), 0, sin(a0)) * _rng.randf_range(0.15, 0.28) * h
	var ph := _rng.randf() * 10.0
	var pts := PackedVector3Array()
	var radii: Array[float] = []
	for k in 8:
		var t := k / 7.0
		pts.append(Vector3(0, y0 + (h - y0) * t, 0) + lean * pow(t, 1.6) + Vector3(sin(k * 1.3 + ph) * 0.3, 0, cos(k * 1.1 + ph) * 0.3))
		radii.append(0.95 * (1.0 + 0.9 * exp(-k * 1.4)) * (1.0 - 0.45 * t))
	var wbark := func(t: float, a: float, p: Vector3) -> Color:
		var n := 0.5 + 0.5 * sin(a * 7.0 + t * 24.0 + ph)
		var c := Color(0.41, 0.37, 0.29) * (0.75 + 0.4 * n)
		if p.y < 1.0:
			c = c.lerp(Color(0.29, 0.35, 0.23), 0.6)
		return Color(c.r, c.g, c.b, 0.0)
	_tube_c("WeeperBark", pts, radii, 16, wbark, 0.12)
	var top := pts[pts.size() - 1]
	var C := top + Vector3(0, 0.8, 0)
	var Rc := 0.48 * h * _rng.randf_range(0.9, 1.1)
	var limbs := _rng.randi_range(6, 8)
	for k in limbs:
		var aa := float(k) / limbs * TAU + _rng.randf_range(-0.3, 0.3)
		var d := Vector3(cos(aa), 0, sin(aa))
		var lp := PackedVector3Array([top - Vector3(0, 1.0, 0), top + d * Rc * 0.35 + Vector3(0, Rc * 0.28, 0), C + d * Rc * 0.75 + Vector3(0, Rc * 0.12, 0)])
		_tube_c("WeeperBark", _smooth3(lp, 6), [0.42, 0.36, 0.28, 0.2, 0.13, 0.08], 7, wbark)
	var fronds := _rng.randi_range(560, 700)
	for i in fronds:
		var aa := _rng.randf() * TAU
		var rr := Rc * sqrt(_rng.randf())
		var dz := Rc * 0.32 * (1.0 - pow(rr / Rc, 2.0))
		var q := C + Vector3(cos(aa) * rr, dz, sin(aa) * rr)
		var out := Vector3(cos(aa), 0, sin(aa))
		var L := (q.y - 0.3) * _rng.randf_range(0.35, 0.9) * (0.55 + 0.45 * rr / Rc)
		var q1 := q + out * _rng.randf_range(0.4, 1.0) + Vector3(0, 0.2, 0)
		var q2 := q + out * _rng.randf_range(0.6, 1.3) + Vector3(_rng.randf_range(-0.3, 0.3), -L, _rng.randf_range(-0.3, 0.3))
		var bp := PackedVector3Array()
		var widths: Array = []
		for k in 7:
			var u := k / 6.0
			bp.append(q * pow(1.0 - u, 2.0) + q1 * (2.0 * u * (1.0 - u)) + q2 * u * u)
			widths.append(0.09 * (1.0 - 0.5 * u) + 0.015)
		var tip := Color(0.72, 0.67, 0.4) if _rng.randf() < 0.7 else Color(0.58, 0.62, 0.35)
		_strip("WeeperFrond", bp, widths, Vector3(-out.z, 0, out.x), Color(0.37, 0.41, 0.23), tip, 0.0, 0.0, out)
		if _rng.randf() < 0.42:
			var br := _rng.randf_range(0.045, 0.09)
			_blob("HoneyBead", q2 - Vector3(0, 0.04 + br, 0), Vector3(br, br * 1.25, br), 0, 0.05, func(_d: Vector3, _k: float) -> Color: return Color(1, 1, 1, 1))
	for i in _rng.randi_range(140, 180):
		var aa := _rng.randf() * TAU
		var rr := Rc * 0.9 * sqrt(_rng.randf())
		var dz := Rc * 0.32 * (1.0 - pow(rr / Rc, 2.0))
		var q := C + Vector3(cos(aa) * rr, dz + 0.1, sin(aa) * rr)
		var out := Vector3(cos(aa), 0, sin(aa))
		var q2 := q + out * _rng.randf_range(1.0, 2.2) - Vector3(0, _rng.randf_range(0.4, 1.2), 0)
		var bp := PackedVector3Array()
		var widths: Array = []
		for k in 5:
			var u := k / 4.0
			bp.append(q.lerp(q2, u) + Vector3(0, 0.35 * sin(u * PI), 0))
			widths.append(0.22 * (1.0 - 0.6 * u))
		_strip("WeeperFrond", bp, widths, Vector3(-out.z, 0, out.x), Color(0.47, 0.49, 0.3), Color(0.5, 0.52, 0.3), 0.0, 0.0, Vector3.UP)


# ================================================================ części

## Liść paproci: osadka łukiem w dół i pary listków (coraz mniejszych ku czubkowi).
func _frond(base: Vector3, az: float, elev: float, length: float, droop: float) -> void:
	var out := Vector3(cos(az), 0, sin(az))
	var side := Vector3(-sin(az), 0, cos(az))
	var d := (out * cos(elev) + Vector3.UP * sin(elev)).normalized()
	var pts := PackedVector3Array([base])
	var p := base
	var segs := 10
	for k in segs:
		d = d.rotated(side, droop / segs * 0.9)
		d = (d + Vector3.DOWN * 0.04).normalized()
		p += d * length / segs
		pts.append(p)
	_strip("FernLeaf", pts, [0.03, 0.026, 0.022, 0.02, 0.018, 0.016, 0.014, 0.012, 0.01, 0.007, 0.003], side, Color(0.7, 0.85, 0.9), Color(1.4, 1.5, 1.3), 0.0, 0.0, Vector3.UP)
	var s := _s("FernLeaf")
	for k in range(1, segs):
		var t := float(k) / segs
		var pk := pts[k]
		var dk := (pts[k + 1] - pts[k]).normalized()
		var up := side.cross(dk).normalized()
		if up.y < 0.0:
			up = -up
		var pl := length * 0.24 * pow(sin(PI * clampf(t * 1.05, 0.0, 1.0)), 0.7) * (1.0 - 0.25 * t)
		for sg: float in [-1.0, 1.0]:
			var pd := (side * sg * 0.9 + dk * 0.45 - up * 0.12).normalized()
			var tip := pk + pd * pl
			var w := pl * 0.3
			var across := pd.cross(up).normalized()
			var mid := pk + pd * pl * 0.45
			var col := Color(0.85, 1.0, 1.0).lerp(Color(1.5, 1.6, 1.35), t)
			var i0 := _v(s, pk, up, Vector2(t, 0.5), Color(col.r * 0.8, col.g * 0.8, col.b * 0.8, 0.0))
			var i1 := _v(s, mid + across * w, up, Vector2(t, 0.0), Color(col.r, col.g, col.b, 0.0))
			var i2 := _v(s, tip, up, Vector2(t, 0.5), Color(col.r * 1.15, col.g * 1.15, col.b * 1.1, 0.0))
			var i3 := _v(s, mid - across * w, up, Vector2(t, 1.0), Color(col.r, col.g, col.b, 0.0))
			_tri(s, i0, i1, i2, up)
			_tri(s, i0, i2, i3, up)


## Zwinięty młody liść (pastorał) ze świecącym koralikiem w środku spirali.
func _fiddlehead(base: Vector3, az: float, h: float) -> void:
	var out := Vector3(cos(az), 0, sin(az))
	var side := Vector3(-sin(az), 0, cos(az))
	var pts := PackedVector3Array([base, base + Vector3(0, h * 0.5, 0) + out * 0.03])
	var top := base + Vector3(0, h, 0) + out * 0.05
	var R := h * 0.22
	for k in 14:
		var a := float(k) / 13.0 * TAU * 1.3
		var rr := R * (1.0 - float(k) / 16.0)
		pts.append(top + (Vector3.UP * cos(a) + out * sin(a)) * rr - Vector3.UP * R)
	_tube("FernLeaf", pts, 0.022, 0.012, 5, Color(0.9, 1.1, 1.0), Color(1.4, 1.5, 1.3))
	var c := pts[pts.size() - 1]
	_blob("CoralTip", c, Vector3.ONE * 0.025, 1, 0.1, func(_d: Vector3, _k: float) -> Color: return Color(1, 1, 1, 1))
	var _unused := side


func _leaves_along(pts: PackedVector3Array, n: int, size: float) -> void:
	var s := _s("ShrubLeaf")
	for i in n:
		var t := _rng.randf_range(0.3, 1.0)
		var p := _along(pts, t)
		var d := (Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.2, 0.8), _rng.randf_range(-1, 1))).normalized()
		var up := (Vector3.UP + _rand_vec() * 0.5).normalized()
		var across := d.cross(up).normalized()
		var L := size * _rng.randf_range(0.7, 1.3)
		var col := Color(1.0, 1.0, 1.0).lerp(Color(1.4, 1.2, 1.5), _rng.randf())
		var i0 := _v(s, p, up, Vector2(0, 0.5), Color(col.r * 0.8, col.g * 0.8, col.b * 0.8, 0))
		var i1 := _v(s, p + d * L * 0.5 + across * L * 0.22, up, Vector2(0.5, 0), Color(col.r, col.g, col.b, 0))
		var i2 := _v(s, p + d * L, up, Vector2(1, 0.5), Color(col.r * 1.1, col.g * 1.1, col.b * 1.1, 0))
		var i3 := _v(s, p + d * L * 0.5 - across * L * 0.22, up, Vector2(0.5, 1), Color(col.r, col.g, col.b, 0))
		_tri(s, i0, i1, i2, up)
		_tri(s, i0, i2, i3, up)


## Czernidłak: blady trzon, dzwonowaty ciemny kapelusz z bruzdami, świecący, postrzępiony brzeg.
func _inkcap(at: Vector3, h: float, opening: float) -> void:
	var lean := Vector3(_rng.randf_range(-0.12, 0.12), 1.0, _rng.randf_range(-0.12, 0.12)).normalized()
	var pts := _curve(at, lean, h, 5, 0.08)
	var r := h * _rng.randf_range(0.04, 0.055)
	_tube("StemPale", pts, r * 1.4, r, 7, Color(0.95, 0.95, 0.95), Color(1.05, 1.0, 1.05))
	var top := pts[pts.size() - 1]
	var cap_h := h * _rng.randf_range(0.42, 0.55) * (1.0 - opening * 0.5)
	var cap_r := h * _rng.randf_range(0.15, 0.2) * (1.0 + opening)
	var c := top - Vector3(0, cap_h * 0.85, 0)
	var prof: Array[Vector2] = []
	for k in 9:
		var u := float(k) / 8.0
		var a := u * PI * 0.5
		prof.append(Vector2(cap_r * sin(a) * (1.0 + opening * u * u), cap_h * cos(a)))
	_lathe("InkCap", c, _basis(Vector3.UP), prof, 0.0, TAU, 16, 0.05, 8.0, _rng.randf() * TAU, Color(0.9, 0.9, 1.0), Color(1.3, 1.2, 1.4), false)
	var rim_r: float = prof[prof.size() - 1].x
	var band: Array[Vector2] = [Vector2(rim_r * 0.98, cap_h * 0.08), Vector2(rim_r * 1.02, -cap_h * 0.02), Vector2(rim_r * 1.04, -cap_h * 0.14)]
	_lathe("InkRim", c, _basis(Vector3.UP), band, 0.0, TAU, 20, 0.12, 13.0, _rng.randf() * TAU, Color(1, 1, 1, 1), Color(1, 1, 1, 1), false)


func _coral_branch(p: Vector3, dir: Vector3, length: float, r: float, depth: int) -> void:
	var pts := _curve(p, dir, length, 4, 0.2)
	_tube("Coral", pts, r, r * 0.75, 6, Color(1.0, 1.0, 1.0), Color(1.3, 1.2, 1.4))
	var end := pts[pts.size() - 1]
	var d := (end - pts[pts.size() - 2]).normalized()
	if depth >= 2 or length < 0.15:
		_blob("CoralTip", end, Vector3.ONE * r * 1.7, 1, 0.1, func(_d: Vector3, _k: float) -> Color: return Color(1, 1, 1, 1))
		return
	var k := _rng.randi_range(2, 3)
	for i in k:
		var axis := d.cross(Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1))).normalized()
		if axis.length() < 0.1:
			axis = Vector3.RIGHT
		var nd := d.rotated(axis, _rng.randf_range(0.35, 0.8)).rotated(d, TAU * i / k)
		nd = (nd + Vector3.UP * 0.35).normalized()
		_coral_branch(end, nd, length * _rng.randf_range(0.6, 0.8), r * 0.72, depth + 1)


## Wachlarz / huba: płaski półkolisty kapelusz rosnący z `base` w stronę `out`, wierzch i spód osobno.
func _fan(top_name: String, gill_name: String, base: Vector3, out: Vector3, up: Vector3, R: float, spread: float, cup: float, wave: float, col_top: Color, col_gill: Color) -> void:
	var x := (out - up * out.dot(up)).normalized()
	var z := x.cross(up).normalized()
	var b := Basis(x, up, -z)
	var top: Array[Vector2] = []
	var under: Array[Vector2] = []
	for k in 6:
		var u := float(k) / 5.0
		var y := cup * R * u * u + 0.12 * R * (1.0 - u)
		top.append(Vector2(R * u + 0.01, y))
	for k in 6:
		var u := 1.0 - float(k) / 5.0
		var y := cup * R * u * u + 0.12 * R * (1.0 - u) - 0.05 * R * (1.0 - u * 0.6)
		under.append(Vector2(R * u + 0.01, y))
	var phase := _rng.randf() * TAU
	var k_wave := float(_rng.randi_range(5, 9))
	_lathe(top_name, base, b, top, -spread * 0.5, spread * 0.5, 18, wave, k_wave, phase, col_top, col_top * Color(1.1, 1.1, 1.1, 1.0), false)
	_lathe(gill_name, base, b, under, -spread * 0.5, spread * 0.5, 18, wave, k_wave, phase, col_gill, col_gill, false, true)


func _rock(c: Vector3, r: Vector3) -> void:
	var stone := Color(0.21, 0.19, 0.25) * _rng.randf_range(0.85, 1.15)
	var moss := Color(0.14, 0.28, 0.2)
	var mn := FastNoiseLite.new()
	mn.seed = _rng.randi()
	mn.frequency = 2.2
	var colfn := func(d: Vector3, k: float) -> Color:
		var m := smoothstep(0.35, 0.7, d.y + mn.get_noise_3dv(d) * 0.35)
		var base := stone * (0.75 + 0.45 * clampf(k - 0.85, 0.0, 0.3) / 0.3)
		var col := base.lerp(moss, m)
		return Color(col.r, col.g, col.b, 0.0)
	_blob("Rock", c, r, 2, 0.18, colfn, 0.3)


## Pień leżący wzdłuż punktów: kora z mchem na górze (kolor z normalnej), jaśniejsze, przecięte końce.
func _log_body(mat: String, pts: PackedVector3Array, r: float, bark: Color, moss: Color, wood: Color) -> void:
	var sides := 12
	var s := _s(mat)
	var start := s.verts.size()
	var normal := Vector3.UP
	var noise := FastNoiseLite.new()
	noise.seed = _rng.randi()
	noise.frequency = 1.2
	for i in pts.size():
		var t := float(i) / (pts.size() - 1)
		var tan := _tangent(pts, i)
		normal = (normal - tan * normal.dot(tan)).normalized()
		var bi := tan.cross(normal)
		for k in sides + 1:
			var a := TAU * k / sides
			var dv := normal * cos(a) + bi * sin(a)
			var n := noise.get_noise_3dv(pts[i] * 0.8 + dv)
			var rr := r * (1.0 + n * 0.12 + 0.08 * sin(a * 7.0 + t * 12.0))
			var m := smoothstep(0.55, 0.95, dv.y + n * 0.4)
			var col := bark.lerp(moss, m) * (0.85 + 0.3 * absf(sin(a * 7.0 + t * 12.0)))
			_v(s, pts[i] + dv * rr, dv, Vector2(t, float(k) / sides), Color(col.r, col.g, col.b, 0.0))
	_ring_indices(s, start, pts.size(), sides)
	for e: int in [0, pts.size() - 1]:
		var c := pts[e]
		var n := -_tangent(pts, e) if e == 0 else _tangent(pts, e)
		var ci := _v(s, c, n, Vector2(0, 0), Color(wood.r * 0.7, wood.g * 0.7, wood.b * 0.7, 0))
		var ring: Array[int] = []
		var normal0 := (Vector3.UP - n * Vector3.UP.dot(n)).normalized()
		var bi0 := n.cross(normal0)
		for k in sides:
			var a := TAU * k / sides
			var dv := normal0 * cos(a) + bi0 * sin(a)
			var ring_col := wood * (0.85 + 0.25 * sin(float(k) * 2.3))
			ring.append(_v(s, c + dv * r * 0.98, n, Vector2(1, float(k) / sides), Color(ring_col.r, ring_col.g, ring_col.b, 0)))
		for k in sides:
			_tri(s, ci, ring[k], ring[(k + 1) % sides], n)


func _tussock(c0: Color, c1: Color, mound: bool, size: float) -> void:
	if mound:
		var colfn := func(d: Vector3, _k: float) -> Color:
			var col := Color(0.2, 0.18, 0.11).lerp(Color(0.25, 0.3, 0.14), clampf(d.y, 0.0, 1.0))
			return Color(col.r, col.g, col.b, 0.0)
		_blob("Mound", Vector3(0, -0.02, 0), Vector3(0.45, 0.22, 0.45) * size, 1, 0.2, colfn, 0.35)
	for i in _rng.randi_range(40, 70):
		var a := _rng.randf() * TAU
		var d := sqrt(_rng.randf()) * 0.32 * size
		var out := Vector3(cos(a), 0, sin(a))
		var base := out * d + Vector3(0, (0.16 if mound else 0.0) * size * (1.0 - d / (0.33 * size)), 0)
		var dir := (Vector3.UP * 1.5 + out * (0.3 + d * 2.0)).normalized()
		var pts := _arc(base, dir, _rng.randf_range(0.45, 1.0) * size, _rng.randf_range(0.5, 1.6), out, 4)
		var tint := _rng.randf_range(0.85, 1.15)
		_strip("Sedge", pts, [0.03, 0.026, 0.02, 0.012, 0.002], _side_of(out), c0 * tint, c1 * tint, 0.0, 0.0, out)


func _pad(c: Vector3, R: float) -> void:
	var notch := _rng.randf_range(0.25, 0.45)
	var start := _rng.randf() * TAU
	var prof: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(R * 0.5, 0.0), Vector2(R * 0.92, 0.004), Vector2(R, 0.03)]
	var b := _basis(Vector3.UP).rotated(Vector3.UP, start)
	var col := Color(0.28, 0.48, 0.22) * _rng.randf_range(0.85, 1.15)
	_lathe("LilyPad", c, b, prof, notch * 0.5, TAU - notch * 0.5, 22, 0.02, 6.0, start, col * 0.8, col * 1.25, false)


func _flower(c: Vector3, R: float) -> void:
	var s := _s("LilyFlower")
	var n := _rng.randi_range(8, 12)
	for layer in 2:
		for i in n:
			var a := TAU * i / n + layer * PI / n
			var out := Vector3(cos(a), 0, sin(a))
			var rise := 0.6 + layer * 0.5
			var pts := PackedVector3Array([c, c + (out * 0.6 + Vector3.UP * rise * 0.5).normalized() * R * 0.6, c + (out + Vector3.UP * rise).normalized() * R * (1.0 - layer * 0.25)])
			_strip("LilyFlower", pts, [R * 0.15, R * 0.35, R * 0.1], out.cross(Vector3.UP).normalized(), Color(1, 0.95, 0.95, 1), Color(1, 0.85, 0.9, 1), 1.0, 1.0, Vector3.UP)
	_blob("LilyFlower", c + Vector3(0, R * 0.25, 0), Vector3.ONE * R * 0.25, 1, 0.1, func(_d: Vector3, _k: float) -> Color: return Color(1.3, 1.1, 0.4, 1.0))
	var _u := s


func _heather(stem: Color, bloom: Color) -> void:
	var s := _s("Heather")
	for i in _rng.randi_range(18, 32):
		var a := _rng.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		var base := out * _rng.randf_range(0.0, 0.18)
		var pts := _arc(base, (Vector3.UP * 2.0 + out).normalized(), _rng.randf_range(0.2, 0.45), _rng.randf_range(0.0, 0.5), out, 4)
		_strip("Heather", pts, [0.012, 0.01, 0.008, 0.006, 0.003], _side_of(out), stem, stem * 1.2, 0.0, 0.0, out)
		for k in _rng.randi_range(4, 8):
			var t := _rng.randf_range(0.45, 1.0)
			var p := _along(pts, t)
			var w := _rng.randf_range(0.012, 0.022)
			var tint := bloom * _rng.randf_range(0.85, 1.15)
			var up := (out + Vector3.UP).normalized()
			var across := out.cross(Vector3.UP).normalized()
			var i0 := _v(s, p - across * w, up, Vector2(1, 0), Color(tint.r, tint.g, tint.b, 0))
			var i1 := _v(s, p + across * w, up, Vector2(1, 1), Color(tint.r, tint.g, tint.b, 0))
			var i2 := _v(s, p + Vector3(0, w * 2.2, 0), up, Vector2(1, 0.5), Color(tint.r * 1.1, tint.g * 1.1, tint.b * 1.1, 0))
			_tri(s, i0, i1, i2, up)


# ================================================================ prymitywy

func _s(surf_name: String) -> Surf:
	if not _surfs.has(surf_name):
		_surfs[surf_name] = Surf.new()
	return _surfs[surf_name]


## Kolory podaję jak w sRGB (tak się je dobiera na oko), a shadery lasu i bagna oczekują liniowych
## (tak eksportuje Blender), więc tu przeliczam. Alfa (maska świecenia) bez zmian.
func _v(s: Surf, p: Vector3, n: Vector3, uv: Vector2, col: Color) -> int:
	var lin := Color(col.r, col.g, col.b).srgb_to_linear()
	lin.a = col.a
	s.verts.append(p)
	s.normals.append(n.normalized())
	s.uvs.append(uv)
	s.colors.append(lin)
	return s.verts.size() - 1


## Trójkąt z przodem po stronie `n` (Godot: przód zgodnie z ruchem wskazówek zegara).
func _tri(s: Surf, i0: int, i1: int, i2: int, n: Vector3) -> void:
	var a := s.verts[i0]
	if (s.verts[i1] - a).cross(s.verts[i2] - a).dot(n) > 0.0:
		s.indices.append_array([i0, i2, i1])
	else:
		s.indices.append_array([i0, i1, i2])


func _ring_indices(s: Surf, start: int, rings: int, sides: int) -> void:
	for i in rings - 1:
		for k in sides:
			var a := start + i * (sides + 1) + k
			var b := a + sides + 1
			_tri(s, a, b, a + 1, s.normals[a])
			_tri(s, a + 1, b, b + 1, s.normals[a + 1])


## Rurka z promieniem w każdym punkcie i kolorem z funkcji `colfn(t, kąt, punkt) -> Color`;
## `wobble` > 0: nieregularny przekrój (kora, pnie).
func _tube_c(surf_name: String, pts: PackedVector3Array, radii: Array, sides: int, colfn: Callable, wobble := 0.0) -> void:
	var s := _s(surf_name)
	var start := s.verts.size()
	var t0 := (pts[1] - pts[0]).normalized()
	var normal := t0.cross(Vector3.RIGHT if absf(t0.x) < 0.9 else Vector3.FORWARD).normalized()
	var ph := _rng.randf() * TAU
	for i in pts.size():
		var t := float(i) / (pts.size() - 1)
		var tan := _tangent(pts, i)
		normal = (normal - tan * normal.dot(tan)).normalized()
		var bi := tan.cross(normal)
		var r: float = radii[mini(i, radii.size() - 1)]
		for k in sides + 1:
			var a := TAU * k / sides
			var dv := normal * cos(a) + bi * sin(a)
			var w := 1.0 + wobble * (0.6 * sin(a * 3.0 + ph + t * 4.0) + 0.4 * sin(a * 7.0 + ph * 2.0 - t * 6.0))
			var p := pts[i] + dv * r * w
			_v(s, p, dv, Vector2(t, float(k) / sides), colfn.call(t, a, p))
	_ring_indices(s, start, pts.size(), sides)


## Krzywa przez 3 albo 4 punkty kontrolne (Bézier), `n` punktów.
func _smooth3(cp: PackedVector3Array, n: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n:
		var u := float(i) / (n - 1)
		if cp.size() == 3:
			out.append(cp[0] * pow(1.0 - u, 2.0) + cp[1] * (2.0 * u * (1.0 - u)) + cp[2] * u * u)
		else:
			var m := 1.0 - u
			out.append(cp[0] * m * m * m + cp[1] * 3.0 * m * m * u + cp[2] * 3.0 * m * u * u + cp[3] * u * u * u)
	return out


func _tube(surf_name: String, pts: PackedVector3Array, r0: float, r1: float, sides: int, c0: Color, c1: Color) -> void:
	var s := _s(surf_name)
	var start := s.verts.size()
	var t0 := (pts[1] - pts[0]).normalized()
	var normal := t0.cross(Vector3.RIGHT if absf(t0.x) < 0.9 else Vector3.FORWARD).normalized()
	for i in pts.size():
		var t := float(i) / (pts.size() - 1)
		var tan := _tangent(pts, i)
		normal = (normal - tan * normal.dot(tan)).normalized()
		var bi := tan.cross(normal)
		var r := lerpf(r0, r1, t)
		var col := c0.lerp(c1, t)
		for k in sides + 1:
			var a := TAU * k / sides
			var dv := normal * cos(a) + bi * sin(a)
			_v(s, pts[i] + dv * r, dv, Vector2(t, float(k) / sides), col)
	_ring_indices(s, start, pts.size(), sides)


## Pasek (źdźbło, liść, płatek): szerokości w punktach, kolor od nasady do czubka, przód po stronie `face`.
func _strip(surf_name: String, pts: PackedVector3Array, widths: Array, side_hint: Vector3, c0: Color, c1: Color, a0: float, a1: float, face: Vector3) -> void:
	var s := _s(surf_name)
	var start := s.verts.size()
	for i in pts.size():
		var t := float(i) / (pts.size() - 1)
		var tan := _tangent(pts, i)
		var side := (side_hint - tan * side_hint.dot(tan)).normalized()
		var n := side.cross(tan).normalized()
		if n.dot(face) < 0.0:
			n = -n
		var w: float = widths[mini(i, widths.size() - 1)]
		var col := c0.lerp(c1, t)
		col.a = lerpf(a0, a1, t)
		_v(s, pts[i] - side * w * 0.5, n, Vector2(t, 0.0), col)
		_v(s, pts[i] + side * w * 0.5, n, Vector2(t, 1.0), col)
	for i in pts.size() - 1:
		var a := start + i * 2
		_tri(s, a, a + 2, a + 1, s.normals[a])
		_tri(s, a + 1, a + 2, a + 3, s.normals[a + 1])


## Bryła obrotowa z profilu (r, y) w układzie `b` (oś Y = oś obrotu, kąt 0 = oś X), kąty od a0 do a1.
## UV.x = r / r_max (nasada -> brzeg), UV.y = kąt (0..1). `down`: normalne w dół (spód huby).
func _lathe(surf_name: String, c: Vector3, b: Basis, prof: Array[Vector2], a0: float, a1: float, seg: int, wave: float, k_wave: float, phase: float, c0: Color, c1: Color, closed_cone: bool, down := false) -> void:
	var s := _s(surf_name)
	var start := s.verts.size()
	var rmax := 0.001
	for p in prof:
		rmax = maxf(rmax, p.x)
	for i in prof.size():
		var p := prof[i]
		var prev := prof[maxi(i - 1, 0)]
		var nxt := prof[mini(i + 1, prof.size() - 1)]
		var tan := (nxt - prev).normalized()
		var n2 := Vector2(-tan.y, tan.x)
		var u := clampf(p.x / rmax, 0.0, 1.0)
		var col := c0.lerp(c1, u)
		for k in seg + 1:
			var f := float(k) / seg
			var a := lerpf(a0, a1, f)
			var w := 1.0 + wave * sin(a * k_wave + phase) * u * u
			var yw := wave * 0.6 * rmax * sin(a * k_wave * 0.7 + phase * 1.3) * u * u
			var local := Vector3(cos(a) * p.x * w, p.y + yw, sin(a) * p.x * w)
			var nl := Vector3(cos(a) * n2.x, n2.y, sin(a) * n2.x)
			if down:
				nl = -nl
			_v(s, c + b * local, b * nl, Vector2(u, f), col)
	var row := seg + 1
	for i in prof.size() - 1:
		for k in seg:
			var a := start + i * row + k
			_tri(s, a, a + row, a + 1, s.normals[a])
			_tri(s, a + 1, a + row, a + row + 1, s.normals[a + 1])
	var _unused := closed_cone


## Bryła z szumem (skały, kopce, bulwy): dwudziestościan z RockGen podzielony `level` razy.
## `colfn(kierunek, wypukłość) -> Color`. `flat`: spłaszczone dno (0..1).
func _blob(surf_name: String, c: Vector3, r: Vector3, level: int, amp: float, colfn: Callable, flat := 0.0) -> void:
	var s := _s(surf_name)
	var ico: Array = RockGen._ico_template(level)
	var dirs: PackedVector3Array = ico[0]
	var faces: PackedInt32Array = ico[1]
	var noise := FastNoiseLite.new()
	noise.seed = _rng.randi()
	noise.frequency = 1.6
	var start := s.verts.size()
	var yaw := _rng.randf() * TAU
	for d in dirs:
		var k := 1.0 + noise.get_noise_3dv(d) * amp * 2.0
		var v := Vector3(d.x * r.x, d.y * r.y, d.z * r.z) * k
		v = v.rotated(Vector3.UP, yaw)
		if flat > 0.0:
			v.y = maxf(v.y, -r.y * (1.0 - flat))
		_v(s, c + v, d, Vector2(0.5 + d.y * 0.5, 0.5), colfn.call(d, k))
	var acc := PackedVector3Array()
	acc.resize(dirs.size())
	for f in range(0, faces.size(), 3):
		var ia := start + faces[f]
		var ib := start + faces[f + 1]
		var ic := start + faces[f + 2]
		var fn := (s.verts[ib] - s.verts[ia]).cross(s.verts[ic] - s.verts[ia])
		if fn.dot((s.verts[ia] + s.verts[ib] + s.verts[ic]) / 3.0 - c) < 0.0:
			fn = -fn
		acc[ia - start] += fn
		acc[ib - start] += fn
		acc[ic - start] += fn
		_tri(s, ia, ib, ic, fn)
	for i in acc.size():
		s.normals[start + i] = acc[i].normalized()


func _curve(start: Vector3, dir: Vector3, length: float, steps: int, bend: float) -> PackedVector3Array:
	var pts := PackedVector3Array([start])
	var d := dir.normalized()
	var p := start
	var wob := Vector3.ZERO
	for i in steps:
		wob = wob.lerp(_rand_vec() * bend, 0.5)
		d = (d + wob * 0.35).normalized()
		p += d * (length / steps)
		pts.append(p)
	return pts


## Łuk: zaczyna w kierunku `dir`, wygina się w dół na zewnątrz (`out`) o kąt `bend`.
func _arc(base: Vector3, dir: Vector3, length: float, bend: float, out: Vector3, steps: int) -> PackedVector3Array:
	var side := out.cross(Vector3.UP).normalized()
	if side.length() < 0.1:
		side = Vector3.RIGHT
	var pts := PackedVector3Array([base])
	var d := dir.normalized()
	var p := base
	for i in steps:
		d = d.rotated(side, -bend / steps)
		p += d * length / steps
		pts.append(p)
	return pts


func _side_of(d: Vector3) -> Vector3:
	var s := d.cross(Vector3.UP)
	if s.length() < 0.1:
		s = d.cross(Vector3.RIGHT)
	return s.normalized()


func _tangent(pts: PackedVector3Array, i: int) -> Vector3:
	var n := pts.size()
	if i == 0:
		return (pts[1] - pts[0]).normalized()
	if i == n - 1:
		return (pts[n - 1] - pts[n - 2]).normalized()
	return (pts[i + 1] - pts[i - 1]).normalized()


func _along(pts: PackedVector3Array, f: float) -> Vector3:
	var x := clampf(f, 0.0, 1.0) * (pts.size() - 1)
	var i := mini(int(x), pts.size() - 2)
	return pts[i].lerp(pts[i + 1], x - i)


func _basis(axis: Vector3) -> Basis:
	var y := axis.normalized()
	var x := y.cross(Vector3.FORWARD)
	if x.length() < 0.05:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	return Basis(x, y, x.cross(y).normalized())


func _rand_vec() -> Vector3:
	return Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1))
