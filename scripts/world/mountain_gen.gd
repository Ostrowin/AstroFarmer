class_name MountainGen
extends RefCounted
## Góry z ziarna (ProcGen): tło poziomu, gracz nigdy do nich nie dochodzi.
##   &"mount_terrace" tarasowy szczyt: piętra skał z nawisami i świecącą szczeliną pod nawisem,
##                    żleby i ostrogi, 1-2 szczyty poboczne, kryształowe czapy na szczycie i półkach,
##   &"mount_ridge"   grań kryształowych iglic: postrzępiony grzbiet (zęby, żleby na zboczach)
##                    z kępami olbrzymich kryształów (10-40 m) na grani,
##   &"mount_arch"    góra-łuk (dwie nogi w piargach) albo stojący kamienny pierścień: pod łukiem
##                    wiszą kryształy, wnętrze pierścienia świeci nocą (punkty orientacyjne),
##   &"mount_shell"   góra-muszla: skamieniała spirala (wieża jak u świderka albo stojący amonit)
##                    na żebrowanym kopcu, z kolcami; nocą świecą szwy i bruzdy.
## Wymiary w metrach (80-170 m wysokości), y = 0 to teren, podstawa sięga SINK m niżej.
## Jeden poziom szczegółów (góry są zawsze daleko), bez cieni (ustawia MountainRange). Detal (warstwy,
## żebra, mech, świecenie) robi art/materials/mountain.gdshader, a mgłę u podnóża i chmury soczewkowe
## nad szczytami art/materials/mountain_mist.gdshader. Paletę (kolory, świecenie) wybiera ziarno.
## Bryły: "południkowe" (profil od podnóża do szczytu obrócony wokół osi; obrys pięter zależny od kąta,
## żleby, ostrogi, szum grzbietowy z zawinięciem przestrzeni), rury (łuk, pierścień, spirale muszli)
## i pole wysokości (grań).

const KINDS: Array = [&"mount_terrace", &"mount_ridge", &"mount_arch", &"mount_shell"]
const VERSION := 5
const SHADER := preload("res://art/materials/mountain.gdshader")
const MIST_SHADER := preload("res://art/materials/mountain_mist.gdshader")
## Jak głęboko podstawa sięga pod y = 0 (teren wokół góry bywa nierówny).
const SINK := 14.0
## Palety (sRGB): podnóże, szczyt, mech, świecenie nocą, kryształy.
const PALETTES := [
	{"foot": Color(0.52, 0.32, 0.55), "top": Color(0.9, 0.6, 0.78), "moss": Color(0.42, 0.78, 0.68),
		"glow": Color(0.3, 0.95, 1.0), "crystal": Color(0.82, 0.95, 1.0)},
	{"foot": Color(0.36, 0.3, 0.62), "top": Color(0.72, 0.62, 0.92), "moss": Color(0.36, 0.7, 0.7),
		"glow": Color(1.0, 0.42, 0.85), "crystal": Color(1.0, 0.62, 0.92)},
	{"foot": Color(0.66, 0.38, 0.42), "top": Color(0.98, 0.74, 0.62), "moss": Color(0.62, 0.78, 0.45),
		"glow": Color(1.0, 0.72, 0.3), "crystal": Color(1.0, 0.86, 0.58)},
	{"foot": Color(0.28, 0.4, 0.55), "top": Color(0.62, 0.8, 0.88), "moss": Color(0.7, 0.86, 0.58),
		"glow": Color(0.74, 0.5, 1.0), "crystal": Color(0.82, 0.72, 1.0)},
	{"foot": Color(0.6, 0.48, 0.56), "top": Color(0.94, 0.84, 0.82), "moss": Color(0.5, 0.8, 0.74),
		"glow": Color(0.45, 1.0, 0.72), "crystal": Color(0.76, 1.0, 0.86)},
]
const PART_KEYS := {"Rock": "rock", "Shell": "shell", "Crystals": "crystal", "Mist": "mist", "Cloud": "cloud"}

static var _mats := {}
static var _fog_color := Color(0.8, 0.68, 0.86)
static var _fog_density := 0.004
## Gęstość mgły dla gór nocą (w silniku noc ma 0.02: świecenie 300 m dalej by znikło). Ustawia MountainRange.
static var night_fog := 0.0024
static var _night_fog_set := -1.0
## Ile razy jaśniejsza od mgły świata jest mgła gór (LandLook, ciemna noc łąki); 1 = taka sama.
static var haze := 1.0
static var _fog_sun := Vector3.ZERO
static var _fog_sun_dir := Vector3.FORWARD
static var _own_glow := 1.0
## Od jakiego udziału mgły (0..1) detal gór gaśnie (szumy w shaderze nieliczone). Ustawia MountainRange.
static var detail_fog := 0.8
static var _detail_fog_set := -1.0

var _rng := RandomNumberGenerator.new()
var _n := FastNoiseLite.new()
var _rn := FastNoiseLite.new()
var _pal: Dictionary
var _pal_i := 0
var _surfs := {}
var _top := 1.0
var _extent := Vector2.ONE
var _off := 0.0
var _mist_reach := 0.0


class Surf:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var flat := false


static func has_kind(kind: StringName) -> bool:
	return KINDS.has(kind)


static func generate(kind: StringName, seed: int) -> GenMeshes:
	var g := MountainGen.new()
	g._rng.seed = seed
	g._setup_noise()
	g._pal_i = g._rng.randi() % PALETTES.size()
	g._pal = PALETTES[g._pal_i]
	match kind:
		&"mount_terrace":
			g._terrace()
		&"mount_ridge":
			g._ridge()
		&"mount_arch":
			g._arch()
		_:
			g._shell()
	var m := GenMeshes.new()
	for part: String in PART_KEYS:
		if not g._surfs.has(part):
			continue
		var s: Surf = g._surfs[part]
		if s.verts.is_empty():
			continue
		if not s.flat and part != "Mist" and part != "Cloud":
			g._smooth_normals(s)
		m.meshes[part] = g._mesh(s)
		if part == "Mist":
			# kłęby rosną w shaderze: granice siatki powiększone, żeby nie znikały przy krawędzi kadru
			var box := (m.meshes[part] as ArrayMesh).get_aabb()
			(m.meshes[part] as ArrayMesh).custom_aabb = box.grow(g._mist_reach * 1.3)
		m.materials[part] = "mountain/p%d/%s" % [g._pal_i, PART_KEYS[part]]
	m.size = Vector3(g._extent.x * 2.0, g._top, g._extent.y * 2.0)
	return m


## Materiał po kluczu "mountain/p<paleta>/<część>" (rock, shell, crystal, mist, cloud).
static func material(key: String) -> Material:
	var pal := key.get_slice("/", 1)
	var part := key.get_slice("/", 2)
	var k := pal + "/" + part
	if _mats.has(k):
		return _mats[k]
	var p: Dictionary = PALETTES[clampi(int(pal.trim_prefix("p")), 0, PALETTES.size() - 1)]
	var m := ShaderMaterial.new()
	if part == "mist" or part == "cloud":
		m.shader = MIST_SHADER
		m.set_shader_parameter("part", 0 if part == "mist" else 1)
		m.set_shader_parameter("opacity", 0.5 if part == "mist" else 0.8)
		m.render_priority = 1 if part == "cloud" else 0
	else:
		m.shader = SHADER
		m.set_shader_parameter("part", {"rock": 0, "shell": 1, "crystal": 2}.get(part, 0))
		m.set_shader_parameter("moss", p["moss"])
	m.set_shader_parameter("glow", p["glow"])
	m.set_shader_parameter("lattice_tex", NoiseLattice.texture())
	_mats[k] = m
	_apply(m)
	return m


## Mgła środowiska (kolor, gęstość) dla gór: liczą ją same, bo nocą mają rzadszą (patrz shader).
static func set_fog(color: Color, density: float) -> void:
	if color.is_equal_approx(_fog_color) and is_equal_approx(density, _fog_density) and is_equal_approx(night_fog, _night_fog_set) \
			and is_equal_approx(detail_fog, _detail_fog_set):
		return
	_fog_color = color
	_fog_density = density
	_night_fog_set = night_fog
	_detail_fog_set = detail_fog
	for m: ShaderMaterial in _mats.values():
		_apply(m)


## Blask mgły w stronę tarczy: kolor liniowy (czerń = bez blasku) i kierunek do światła. Ustawia LandLook.
static func set_fog_sun(color: Color, dir: Vector3) -> void:
	_fog_sun = Vector3(color.r, color.g, color.b)
	_fog_sun_dir = dir
	for m: ShaderMaterial in _mats.values():
		_apply_sun(m)


## Siła własnego świecenia gór: 1 = zwykła. Ustawia LandLook, po wyjściu z krainy wraca 1.
static func set_glow(value: float) -> void:
	_own_glow = value
	for m: ShaderMaterial in _mats.values():
		m.set_shader_parameter("own_glow", value)


static func _apply_sun(m: ShaderMaterial) -> void:
	m.set_shader_parameter("own_glow", _own_glow)
	m.set_shader_parameter("fog_sun", _fog_sun)
	m.set_shader_parameter("fog_sun_dir", _fog_sun_dir)


## Mgła z danego środowiska (wyłączona mgła = gęstość 0); `cap` > 0 ogranicza gęstość (las, bagno).
static func fog_from(env: Environment, cap := 0.0) -> void:
	if env:
		var d := env.fog_density if env.fog_enabled else 0.0
		set_fog(env.fog_light_color * env.fog_light_energy * haze, minf(d, cap) if cap > 0.0 else d)


## Noc przychodzi z parametru globalnego (ShaderGlobals), tu tylko mgła.
static func _apply(m: ShaderMaterial) -> void:
	m.set_shader_parameter("fog_color", _fog_color)
	m.set_shader_parameter("fog_density", _fog_density)
	m.set_shader_parameter("night_fog", minf(night_fog, _fog_density) if _fog_density > 0.0 else 0.0)
	m.set_shader_parameter("detail_fog", detail_fog)
	_apply_sun(m)


func _setup_noise() -> void:
	_n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_n.frequency = 1.0
	_n.fractal_type = FastNoiseLite.FRACTAL_NONE
	_n.seed = _rng.randi()
	# szum grzbietowy (ridged multifractal): ostre grzbiety, wyższe oktawy ważone niższymi
	_rn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_rn.frequency = 1.0
	_rn.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_rn.fractal_octaves = 4
	_rn.fractal_lacunarity = 2.1
	_rn.fractal_gain = 0.5
	_rn.fractal_weighted_strength = 0.45
	_rn.seed = _rng.randi()
	_off = _rng.randf() * 100.0


# ================================================================ gatunki

func _terrace() -> void:
	var H := _rng.randf_range(95.0, 150.0)
	var R := H * _rng.randf_range(0.55, 0.78)
	var main := _new_body(Vector3.ZERO, H, R)
	main["lean"] = Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * H * 0.08
	main["sx"] = _rng.randf_range(0.85, 1.18)
	main["sz"] = _rng.randf_range(0.85, 1.18)
	_profile_terrace(main, _rng.randi_range(4, 7), _rng.randf_range(0.12, 0.22))
	_features(main, _rng.randi_range(2, 5), _rng.randi_range(1, 3))
	_emit_body(main, 50, 96)
	var crystal: Color = _pal["crystal"]
	# kryształowa czapa na szczycie
	var top: Vector3 = _body_eval(main, 1.0, 0.0)[0]
	_cluster(top - Vector3(0, 3, 0), Vector3.UP, _rng.randi_range(5, 10), H * _rng.randf_range(0.12, 0.2), 0.55, crystal)
	_crystals_on_shelves(main, _rng.randi_range(2, 4), crystal)
	for i in _rng.randi_range(1, 2):
		var a := _rng.randf() * TAU
		var d := R * _rng.randf_range(0.5, 0.8)
		var sb := _new_body(Vector3(cos(a) * d, 0, sin(a) * d), H * _rng.randf_range(0.42, 0.72), R * _rng.randf_range(0.45, 0.62))
		sb["lean"] = Vector3(cos(a), 0, sin(a)) * float(sb["H"]) * _rng.randf_range(0.0, 0.15)
		_profile_terrace(sb, _rng.randi_range(3, 5), _rng.randf_range(0.1, 0.25))
		_features(sb, _rng.randi_range(1, 3), _rng.randi_range(0, 2))
		_emit_body(sb, 30, 64)
		if _rng.randf() < 0.6:
			var st: Vector3 = _body_eval(sb, 1.0, 0.0)[0]
			_cluster(st - Vector3(0, 2, 0), Vector3.UP, _rng.randi_range(3, 6), float(sb["H"]) * _rng.randf_range(0.1, 0.18), 0.6, crystal)
	_mist_band(Vector3.ZERO, R * 1.05, R * 1.05, H * 0.22)
	if _rng.randf() < 0.55:
		_cloud(top + Vector3(0, H * _rng.randf_range(0.02, 0.12), 0), R * _rng.randf_range(0.45, 0.7))


func _ridge() -> void:
	var rp := {
		"L": _rng.randf_range(230.0, 330.0), "W": _rng.randf_range(48.0, 72.0), "H": _rng.randf_range(80.0, 125.0),
		"bend_a": _rng.randf_range(8.0, 26.0), "bend_f": _rng.randf_range(0.006, 0.014), "bend_p": _rng.randf() * TAU,
		"expo": _rng.randf_range(1.15, 1.6), "teeth": [],
	}
	var L: float = rp["L"]
	var H: float = rp["H"]
	var teeth: Array = rp["teeth"]
	for i in _rng.randi_range(4, 7):
		teeth.append([_rng.randf_range(-0.42, 0.42) * L, _rng.randf_range(6.0, 15.0), _rng.randf_range(0.08, 0.24) * H])
	# kępy kryształów: na zębach grani i w kilku losowych miejscach grzbietu
	var sites: Array[Vector3] = []
	for t: Array in teeth:
		sites.append(_ridge_eval(rp, t[0], 0.0)[0])
	for i in _rng.randi_range(2, 4):
		sites.append(_ridge_eval(rp, _rng.randf_range(-0.4, 0.4) * L, 0.0)[0])
	var s := _s("Rock")
	var nx := 124
	var nz := 44
	var start := s.verts.size()
	var centers := PackedVector3Array()
	for i in nx:
		var x := lerpf(-L * 0.53, L * 0.53, float(i) / (nx - 1))
		centers.append(Vector3(x, -500.0, _ridge_bend(rp, x)))
		for j in nz:
			var e := _ridge_eval(rp, x, float(j) / (nz - 1) * 2.0 - 1.0)
			var p: Vector3 = e[0]
			var glow: float = e[1]
			for site in sites:
				glow = maxf(glow, smoothstep(16.0, 4.0, p.distance_to(site)) * 0.5)
			_v(s, p, _rock_color(e[3], p.y / 16.0, 0.8), glow, Vector2.ZERO, Vector2(e[2], e[3]))
			_note(p)
	_grid(s, start, nx, nz, false, false, centers)
	var crystal: Color = _pal["crystal"]
	for k in sites.size():
		var big := k < 2 or _rng.randf() < 0.25
		var hero := H * (_rng.randf_range(0.2, 0.34) if big else _rng.randf_range(0.09, 0.18))
		var up := (Vector3.UP + Vector3(_rng.randf_range(-0.25, 0.25), 0, _rng.randf_range(-0.6, 0.6))).normalized()
		_cluster(sites[k] - Vector3(0, 2, 0), up, _rng.randi_range(3, 8), hero, 0.5, crystal)
	# drobne kępy na zboczach
	for i in _rng.randi_range(3, 6):
		var p: Vector3 = _ridge_eval(rp, _rng.randf_range(-0.38, 0.38) * L, _rng.randf_range(0.25, 0.6) * (1.0 if _rng.randf() < 0.5 else -1.0))[0]
		_cluster(p - Vector3(0, 1, 0), Vector3.UP, _rng.randi_range(2, 4), H * _rng.randf_range(0.05, 0.09), 0.6, crystal)
	_mist_band(Vector3.ZERO, L * 0.5, float(rp["W"]) * 1.15, H * 0.22)
	if _rng.randf() < 0.3:
		var hi := sites[0]
		for site in sites:
			if site.y > hi.y:
				hi = site
		_cloud(hi + Vector3(0, H * 0.12, 0), H * _rng.randf_range(0.35, 0.5))


func _arch() -> void:
	if _rng.randf() < 0.35:
		_ring()
		return
	var S := _rng.randf_range(95.0, 150.0)
	var Ha := _rng.randf_range(105.0, 150.0)
	var T := _rng.randf_range(12.0, 19.0)
	var k := _rng.randf_range(0.6, 0.95)
	var zb := _rng.randf_range(-18.0, 18.0)
	var asym := _rng.randf_range(-0.1, 0.1)
	var segs := 120
	var pts := PackedVector3Array()
	var radii := PackedFloat32Array()
	var refs := PackedVector3Array()
	var ref := Vector3(asym * S, -Ha * 0.25, zb * 0.5)
	for i in segs:
		var t := float(i) / (segs - 1)
		var sn := sin(PI * t)
		var x := -cos(PI * t) * S * 0.5 + asym * S * sn
		var y := Ha * pow(sn, k) - (1.0 - sn) * SINK * 2.0
		var z := zb * sn + _n.get_noise_1d(t * 3.0 + _off) * 6.0
		pts.append(Vector3(x, y, z))
		radii.append(T * (0.8 + 1.1 * pow(1.0 - sn, 2.0)) * (1.0 + 0.12 * _n.get_noise_1d(t * 7.0 - _off)))
		refs.append(ref)
	_sweep("Rock", pts, radii, refs, 26, false, _rng.randf_range(1.15, 1.5), 0.34, "arch", Ha)
	# piargi u nóg
	for side: int in [0, segs - 1]:
		var foot := pts[side]
		var mb := _new_body(Vector3(foot.x, 0, foot.z), Ha * _rng.randf_range(0.2, 0.32), T * _rng.randf_range(2.2, 3.0))
		_profile_mound(mb)
		mb["rough"] = 0.12
		_features(mb, _rng.randi_range(2, 4), 1)
		_emit_body(mb, 22, 56)
	# kryształy zwisające spod łuku i kilka na grzbiecie
	var crystal: Color = _pal["crystal"]
	for i in _rng.randi_range(5, 9):
		var j := int(segs * _rng.randf_range(0.36, 0.64))
		var under := pts[j] - Vector3(0, radii[j] * 0.85, 0)
		var dir := (Vector3.DOWN + Vector3(_rng.randf_range(-0.3, 0.3), 0, _rng.randf_range(-0.3, 0.3))).normalized()
		var length := _rng.randf_range(6.0, 17.0)
		_crystal(under, dir, length, length * _rng.randf_range(0.1, 0.15), _crystal_color(crystal))
	var jt := int(segs * _rng.randf_range(0.42, 0.58))
	_cluster(pts[jt] + Vector3(0, radii[jt] * 0.8, 0), Vector3.UP, _rng.randi_range(2, 5), _rng.randf_range(8.0, 14.0), 0.5, crystal)
	_mist_band(Vector3(asym * S, 0, zb * 0.5), S * 0.5 + T * 2.5, T * 3.5, Ha * 0.18)
	if _rng.randf() < 0.25:
		_cloud(pts[segs / 2] + Vector3(0, radii[segs / 2] + 10.0, 0), S * 0.35)


func _ring() -> void:
	var Rr := _rng.randf_range(52.0, 78.0)
	var T := _rng.randf_range(10.0, 16.0)
	var yc := Rr * _rng.randf_range(0.55, 0.78)
	var tilt := _rng.randf_range(-0.25, 0.25)
	var right := Vector3.RIGHT
	var up := Vector3.UP.rotated(right, tilt)
	var O := Vector3(0, yc, 0)
	var segs := 120
	var pts := PackedVector3Array()
	var radii := PackedFloat32Array()
	var refs := PackedVector3Array()
	for i in segs:
		var a := TAU * i / segs
		var ca := cos(a)
		var sa := sin(a)
		var wob := 1.0 + 0.05 * _n.get_noise_2d(ca * 1.5 + _off, sa * 1.5)
		var c := O + (right * ca + up * sa) * Rr * wob
		pts.append(c)
		# grubiej tam, gdzie pierścień wchodzi w ziemię
		var low := smoothstep(yc * 0.6, -yc * 0.2, c.y)
		radii.append(T * (1.0 + 0.25 * _n.get_noise_2d(ca * 2.5 - _off, sa * 2.5)) * (1.0 + low * 0.9))
		refs.append(O)
	_sweep("Rock", pts, radii, refs, 24, true, _rng.randf_range(1.1, 1.45), 0.3, "ring", yc + Rr)
	var cross := sqrt(maxf(Rr * Rr - yc * yc, 1.0))
	for sx: float in [-1.0, 1.0]:
		var mb := _new_body(right * cross * sx, (yc + Rr) * _rng.randf_range(0.16, 0.26), T * _rng.randf_range(2.4, 3.2))
		_profile_mound(mb)
		mb["rough"] = 0.12
		_features(mb, _rng.randi_range(2, 4), 1)
		_emit_body(mb, 22, 56)
	# kryształy zwisające do środka ze szczytu pierścienia
	var crystal: Color = _pal["crystal"]
	for i in _rng.randi_range(4, 8):
		var a := PI * 0.5 + _rng.randf_range(-0.45, 0.45)
		var c := O + (right * cos(a) + up * sin(a)) * (Rr - T * 0.8)
		var dir := (O - c).normalized() + Vector3(_rng.randf_range(-0.25, 0.25), 0, _rng.randf_range(-0.25, 0.25))
		var length := _rng.randf_range(6.0, 15.0)
		_crystal(c, dir.normalized(), length, length * _rng.randf_range(0.1, 0.15), _crystal_color(crystal))
	_mist_band(Vector3.ZERO, cross + T * 2.5, T * 3.5, yc * 0.3)


func _shell() -> void:
	var H := _rng.randf_range(105.0, 165.0)
	var tower := _rng.randf() < 0.55
	var pts := PackedVector3Array()
	var radii := PackedFloat32Array()
	var refs := PackedVector3Array()
	var ribx := PackedFloat32Array()
	var ribs := float(_rng.randi_range(13, 20))
	var foot := 0.0
	if tower:
		# świderek: rura nawinięta na stożek, promień maleje wykładniczo ku wierzchołkowi
		var nw := _rng.randf_range(6.5, 9.0)
		var g := -log(_rng.randf_range(0.74, 0.82)) * nw
		var kh := _rng.randf_range(0.55, 0.8)
		var ov := _rng.randf_range(0.82, 0.95)
		var n := int(nw * 26.0)
		var y := -1.2
		var bend := Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)).normalized() * _rng.randf_range(0.0, 0.9)
		var phi0 := _rng.randf() * TAU
		var axes := PackedVector3Array()
		for i in n:
			var s := float(i) / (n - 1)
			var rt := exp(-g * s)
			var phi := phi0 + s * nw * TAU
			if i > 0:
				y += 2.0 * rt * ov * nw / (n - 1)
			var axis := Vector3(0, y, 0)
			axes.append(axis)
			pts.append(axis + Vector3(cos(phi), 0, sin(phi)) * rt * kh)
			radii.append(rt * (1.0 if i < n - 1 else 0.05))
			ribx.append(s * nw * ribs)
		# skala do wysokości, wygięcie osi jak pazur
		var top := pts[n - 1].y
		var sc := H / maxf(top, 0.1)
		for i in n:
			var hy := pts[i].y * sc
			var curl := bend * H * 0.18 * pow(clampf(hy / H, 0.0, 1.0), 2.0)
			pts[i] = pts[i] * sc + curl
			refs.append(axes[i] * sc + curl)
			radii[i] *= sc
		foot = (kh + 1.0) * sc * 1.15
	else:
		# amonit stojący na krawędzi: spirala logarytmiczna, ostatni zwój znika w ziemi
		var nw := _rng.randf_range(2.4, 3.2)
		var q := _rng.randf_range(0.38, 0.5)
		var b := -log(q) / TAU
		var k := (1.0 - q) / (1.0 + q) * 1.12
		var n := int(nw * 52.0)
		var tilt := _rng.randf_range(-0.3, 0.3)
		var right := Vector3.RIGHT
		var upv := Vector3.UP.rotated(right, tilt)
		var r_end := 1.0
		var rt_end := k * r_end
		var O := Vector3(0, r_end - rt_end - 0.05, 0)
		for i in n:
			var s := float(i) / (n - 1)
			var dphi := (s - 1.0) * nw * TAU
			var rs := r_end * exp(b * dphi)
			var a := dphi - PI * 0.5
			pts.append(O + (right * cos(a) + upv * sin(a)) * rs)
			radii.append(k * rs * (0.0 if i == 0 else 1.0))
			refs.append(O)
			ribx.append(s * nw * ribs)
		var top := 0.0
		for i in n:
			top = maxf(top, pts[i].y + radii[i])
		H *= 0.82
		var sc := H / top
		for i in n:
			pts[i] *= sc
			refs[i] *= sc
			radii[i] *= sc
		foot = r_end * sc * 0.75
	_sweep("Shell", pts, radii, refs, 20 if tower else 24, false, 1.0, 0.06, "tower" if tower else "ammonite", H, ribx)
	# żebrowany kopiec, z którego wyrasta muszla
	var mb := _new_body(Vector3.ZERO, H * _rng.randf_range(0.13, 0.2), maxf(foot, H * 0.3) * _rng.randf_range(1.05, 1.25))
	_profile_mound(mb)
	mb["ribs"] = _rng.randi_range(14, 22)
	mb["rib_amp"] = _rng.randf_range(0.05, 0.09)
	mb["lobe"] = 0.1
	_emit_body(mb, 22, 88)
	# kolce (perłowe, świecą nocą) wzdłuż ramienia zwojów
	var pearl := (_pal["crystal"] as Color).lerp(Color(1.0, 0.95, 0.9), 0.55)
	var step := maxi(6, pts.size() / int(_rng.randf_range(14.0, 22.0)))
	for i in range(step, pts.size() - step, step):
		var c := pts[i]
		var out := c - refs[i]
		out.y = 0.0 if tower else out.y
		out = out.normalized()
		var dir := (out + Vector3.UP * (0.6 if tower else 0.2)).normalized()
		var length := radii[i] * _rng.randf_range(0.5, 0.95)
		if length < 2.0:
			continue
		_crystal(c + out * radii[i] * 0.9, dir, length, length * _rng.randf_range(0.12, 0.18), _crystal_color(pearl), 5)
	_mist_band(Vector3.ZERO, float(mb["R"]) * 1.05, float(mb["R"]) * 1.05, H * 0.16)
	if tower and _rng.randf() < 0.45:
		_cloud(pts[pts.size() - 1] + Vector3(0, H * 0.04, 0), H * _rng.randf_range(0.28, 0.4))


# ================================================================ bryły południkowe

func _new_body(c: Vector3, H: float, R: float) -> Dictionary:
	return {"c": c, "H": H, "R": R, "sx": 1.0, "sz": 1.0, "yaw": _rng.randf() * TAU, "lean": Vector3.ZERO,
		"kps": [], "len": [], "shelf_t": [], "gullies": [], "spurs": [], "lobe": _rng.randf_range(0.12, 0.2),
		"rough": _rng.randf_range(0.07, 0.1), "yj": H * 0.012, "off": _rng.randf() * 100.0, "ribs": 0, "rib_amp": 0.0,
		"dark": 1.0}


## Profil tarasowy: `tiers` pięter (ściana z lekkim nachyleniem, wnęka i nawis pod krawędzią, płaska półka),
## na szczycie mała kopuła. Punkty: [promień względny, wysokość względna, piętro, świecenie, zagłębienie].
func _profile_terrace(b: Dictionary, tiers: int, r_top: float) -> void:
	var H: float = b["H"]
	var cap := _rng.randf_range(0.04, 0.08)
	var w: Array[float] = []
	var l: Array[float] = []
	var wsum := 0.0
	var lsum := 0.0
	for k in tiers:
		w.append(_rng.randf_range(0.8, 1.25) * (1.0 - 0.3 * k / tiers))
		l.append(_rng.randf_range(0.7, 1.3))
		wsum += w[k]
		lsum += l[k]
	var kps: Array = [[1.12, -SINK / H, 0.0, 0.0, 0.0], [1.0, 0.0, 0.0, 0.0, 0.1]]
	var shelves: Array[int] = []
	var r := 1.0
	var y := 0.0
	for k in tiers:
		var th := w[k] / wsum * (1.0 - cap)
		var dl := l[k] / lsum * (1.0 - r_top)
		var batter := dl * _rng.randf_range(0.25, 0.45)
		var lip := batter * _rng.randf_range(0.2, 0.9) if _rng.randf() < 0.75 else 0.0
		var tk := float(k)
		if k > 0:
			kps.append([r, y, tk, 0.0, 0.35])
		kps.append([r - batter * 0.5, y + th * 0.5, tk, 0.0, 0.0])
		kps.append([r - batter, y + th * 0.8, tk, 1.0 if lip > 0.0 else 0.45, 0.85 if lip > 0.0 else 0.4])
		kps.append([r - batter + lip, y + th * 0.9, tk, 0.15, 0.1])
		kps.append([r - batter + lip * 0.55, y + th, tk + 0.5, 0.0, 0.0])
		shelves.append(kps.size() - 1)
		r -= dl
		y += th
	kps.append([r * 0.75, 1.0 - cap * 0.55, float(tiers), 0.0, 0.0])
	kps.append([r * 0.35, 1.0 - cap * 0.12, float(tiers), 0.0, 0.0])
	kps.append([0.0, 1.0, float(tiers), 0.0, 0.0])
	b["kps"] = kps
	_finish_profile(b)
	var lens: Array = b["len"]
	var st: Array = []
	for i in shelves:
		st.append((float(lens[i]) + float(lens[i + 1])) * 0.5)
	b["shelf_t"] = st


## Profil kopca (piarg, osad): wklęsły stożek bez pięter.
func _profile_mound(b: Dictionary) -> void:
	var H: float = b["H"]
	b["kps"] = [[1.12, -SINK / H, 0.0, 0.0, 0.0], [1.0, 0.0, 0.0, 0.0, 0.1], [0.72, 0.2, 0.3, 0.0, 0.0],
		[0.46, 0.48, 0.6, 0.0, 0.0], [0.22, 0.8, 0.9, 0.0, 0.0], [0.06, 0.97, 1.0, 0.0, 0.0], [0.0, 1.0, 1.0, 0.0, 0.0]]
	b["yj"] = H * 0.03
	_finish_profile(b)


func _features(b: Dictionary, gullies: int, spurs: int) -> void:
	for i in gullies:
		(b["gullies"] as Array).append([_rng.randf() * TAU, _rng.randf_range(0.05, 0.11), _rng.randf_range(0.08, 0.2)])
	for i in spurs:
		(b["spurs"] as Array).append([_rng.randf() * TAU, _rng.randf_range(0.14, 0.3), _rng.randf_range(0.05, 0.12)])


## Długości łuku profilu (0..1) w metrach rzeczywistych, żeby wiersze siatki rozkładały się równo.
func _finish_profile(b: Dictionary) -> void:
	var kps: Array = b["kps"]
	var H: float = b["H"]
	var R: float = b["R"]
	var lens: Array = [0.0]
	var acc := 0.0
	for i in range(1, kps.size()):
		var a: Array = kps[i - 1]
		var c: Array = kps[i]
		acc += Vector2((float(c[0]) - float(a[0])) * R, (float(c[1]) - float(a[1])) * H).length()
		lens.append(acc)
	for i in lens.size():
		lens[i] = float(lens[i]) / maxf(acc, 0.001)
	b["len"] = lens


func _eval_profile(b: Dictionary, t: float) -> Array:
	var kps: Array = b["kps"]
	var lens: Array = b["len"]
	var k := 0
	while k < lens.size() - 2 and t > float(lens[k + 1]):
		k += 1
	var f := clampf((t - float(lens[k])) / maxf(float(lens[k + 1]) - float(lens[k]), 0.00001), 0.0, 1.0)
	var a: Array = kps[k]
	var c: Array = kps[k + 1]
	return [lerpf(a[0], c[0], f), lerpf(a[1], c[1], f), lerpf(a[2], c[2], f), lerpf(a[3], c[3], f), lerpf(a[4], c[4], f)]


## Wiersze siatki: każdy punkt profilu to wiersz (ostre krawędzie nawisów), reszta po długości łuku.
func _row_ts(b: Dictionary, rows: int) -> PackedFloat32Array:
	var lens: Array = b["len"]
	var extra := maxi(rows - lens.size(), 0)
	var out := PackedFloat32Array()
	for k in lens.size() - 1:
		var sub := maxi(1, roundi((float(lens[k + 1]) - float(lens[k])) * extra) + 1)
		for q in sub:
			out.append(lerpf(lens[k], lens[k + 1], float(q) / sub))
	out.append(1.0)
	return out


func _body_eval(b: Dictionary, t: float, th: float) -> Array:
	return _body_eval_kp(b, _eval_profile(b, t), th)


## Punkt bryły dla punktu profilu `kp` i kąta `th`: [pozycja, świecenie, zagłębienie, wysokość 0..1, piętro].
func _body_eval_kp(b: Dictionary, kp: Array, th: float) -> Array:
	var H: float = b["H"]
	var R: float = b["R"]
	var rp: float = kp[0]
	var y: float = float(kp[1]) * H
	var tier: float = kp[2]
	var glow: float = kp[3]
	var crev: float = kp[4]
	var h01 := clampf(y / H, 0.0, 1.0)
	var low := 1.0 - h01
	var ca := cos(th)
	var sa := sin(th)
	var off: float = b["off"]
	var lobe: float = b["lobe"]
	# obrys piętra: każde piętro ma własne płaty
	var o := 1.0 + lobe * _n.get_noise_3d(ca * 1.4 + off, sa * 1.4, tier * 0.43)
	o += lobe * 0.5 * _n.get_noise_3d(ca * 3.1 - off, sa * 3.1, tier * 0.43 + 9.0)
	var gk := 0.0
	for gu: Array in b["gullies"]:
		var d := angle_difference(th, gu[0])
		var gw: float = float(gu[1]) * (0.7 + low * 0.9)
		var k := exp(-d * d / (gw * gw))
		o -= k * float(gu[2]) * (0.3 + 0.7 * low)
		gk = maxf(gk, k)
	for sp: Array in b["spurs"]:
		var d := angle_difference(th, sp[0])
		var sw: float = sp[1]
		o += exp(-d * d / (sw * sw)) * float(sp[2]) * (0.4 + 0.6 * low)
	var ribs: int = b["ribs"]
	if ribs > 0:
		var rib := pow(absf(cos(th * ribs * 0.5)), 3.0)
		o *= 1.0 + float(b["rib_amp"]) * (rib - 0.5) * 2.0
		glow = maxf(glow, smoothstep(0.8, 0.98, 1.0 - rib) * 0.7 * smoothstep(0.95, 0.4, h01))
		crev = maxf(crev, (1.0 - rib) * 0.4)
	var r := rp * R * o
	var sx: float = b["sx"]
	var sz: float = b["sz"]
	# szum grzbietowy na zawiniętej przestrzeni (domain warp): ostre grzbiety i rysy
	var q := Vector3(ca * r * sx, y, sa * r * sz) / R * 2.2 + Vector3(off, 0, 0)
	var wq := q + Vector3(_n.get_noise_3d(q.x + 31.0, q.y, q.z), _n.get_noise_3d(q.x, q.y + 17.0, q.z), _n.get_noise_3d(q.x, q.y, q.z + 7.0)) * 0.35
	var ridged := _rn.get_noise_3dv(wq) * 0.5 + 0.5
	r += (ridged - 0.45) * float(b["rough"]) * R * clampf(rp * 1.6, 0.12, 1.0)
	y += _n.get_noise_3d(q.x * 1.7, q.z * 1.7, 5.0 + off) * float(b["yj"])
	# świecąca szczelina pod nawisem przerwana w odcinki, żleby, sieć drobnych rys z dolin szumu
	glow *= clampf(0.5 + 1.3 * _n.get_noise_3d(ca * 2.5, sa * 2.5, tier * 1.7 + 40.0), 0.0, 1.0)
	glow = maxf(glow, pow(gk, 6.0) * smoothstep(0.95, 0.3, h01) * 0.9)
	var crack := smoothstep(0.22, 0.06, ridged) * smoothstep(0.0, 0.08, h01)
	glow = maxf(glow, crack * 0.6)
	crev = maxf(crev, maxf(gk * 0.7, crack * 0.6))
	var lean: Vector3 = b["lean"]
	var pos := Vector3(ca * r * sx, y, sa * r * sz).rotated(Vector3.UP, b["yaw"]) + (b["c"] as Vector3) + lean * pow(h01, 1.5)
	return [pos, glow, crev, h01, tier]


func _emit_body(b: Dictionary, rows: int, cols: int, surf := "Rock") -> void:
	var s := _s(surf)
	var ts := _row_ts(b, rows)
	var start := s.verts.size()
	var centers := PackedVector3Array()
	var c: Vector3 = b["c"]
	var lean: Vector3 = b["lean"]
	var H: float = b["H"]
	var dark: float = b["dark"]
	for t: float in ts:
		var kp := _eval_profile(b, t)
		var hy: float = kp[1]
		centers.append(c + lean * pow(clampf(hy, 0.0, 1.0), 1.5) + Vector3(0, hy * H, 0))
		for j in cols:
			var e := _body_eval_kp(b, kp, TAU * j / cols)
			var p: Vector3 = e[0]
			_v(s, p, _rock_color(e[3], e[4], dark), e[1], Vector2.ZERO, Vector2(e[2], e[3]))
			_note(p)
	_grid(s, start, ts.size(), cols, true, false, centers)


func _crystals_on_shelves(b: Dictionary, count: int, col: Color) -> void:
	var st: Array = b["shelf_t"]
	if st.is_empty():
		return
	var H: float = b["H"]
	var c: Vector3 = b["c"]
	for i in count:
		var t: float = st[_rng.randi() % st.size()]
		var p: Vector3 = _body_eval(b, t, _rng.randf() * TAU)[0]
		var out := Vector3(p.x - c.x, 0, p.z - c.z).normalized()
		_cluster(p - Vector3(0, 1.5, 0), (Vector3.UP + out * 0.35).normalized(), _rng.randi_range(2, 5), H * _rng.randf_range(0.05, 0.1), 0.6, col)


# ================================================================ grań (pole wysokości)

func _ridge_bend(rp: Dictionary, x: float) -> float:
	return float(rp["bend_a"]) * sin(x * float(rp["bend_f"]) + float(rp["bend_p"]))


## Punkt grani: `x` wzdłuż, `v` w poprzek (-1..1 od podnóża do podnóża). [pozycja, świecenie, zagłębienie, wysokość 0..1].
func _ridge_eval(rp: Dictionary, x: float, v: float) -> Array:
	var L: float = rp["L"]
	var W: float = rp["W"]
	var H: float = rp["H"]
	var u := 2.0 * x / L
	var e := pow(maxf(0.0, 1.0 - u * u), 0.55)
	var jag := _rn.get_noise_2d(x * 0.018 + _off, _off) * 0.5 + 0.5
	var crest := H * e * (0.5 + 0.5 * jag)
	for t: Array in rp["teeth"]:
		var dx := x - float(t[0])
		var tw: float = t[1]
		crest += float(t[2]) * exp(-dx * dx / (tw * tw)) * pow(e, 0.3)
	var wid := W * (0.4 + 0.6 * pow(e, 0.35)) * (0.85 + 0.3 * (_n.get_noise_2d(x * 0.01, _off + 3.0) * 0.5 + 0.5))
	var z := _ridge_bend(rp, x) + v * wid * 1.12
	var frac := absf(v) * 1.12
	var side := signf(v)
	var y := crest * pow(maxf(0.0, 1.0 - frac), float(rp["expo"]))
	# żleby wzdłuż spadku: szum grzbietowy rozciągnięty w poprzek grani, odjęty (ostre koryta)
	var gq := _rn.get_noise_2d(x * 0.05 + side * 37.0, frac * 1.3 + _off) * 0.5 + 0.5
	var gully := smoothstep(0.55, 0.95, gq)
	y -= gully * H * 0.07 * smoothstep(0.0, 0.25, frac) * (1.0 - frac * 0.4)
	y += (_rn.get_noise_2d(x * 0.03, z * 0.03 + _off) * 0.5) * H * 0.06 * (1.0 - frac)
	var edge := smoothstep(1.0, 0.86, frac) * smoothstep(1.06, 0.97, absf(u))
	y = lerpf(-SINK, y, edge)
	var glow := gully * gully * smoothstep(0.1, 0.4, frac) * 0.9
	return [Vector3(x, y, z), glow, gully * 0.8, clampf(y / H, 0.0, 1.0)]


# ================================================================ rury (łuk, pierścień, muszle)

## Rura wzdłuż `pts` o promieniach `radii`; przekrój: elipsa (oś "na zewnątrz" = od punktu `refs[i]`,
## druga oś `ell` razy dłuższa) z szumem grzbietowym. `closed`: zamknięty pierścień. Kolumna szwu jest
## zdublowana (ciągłe UV wokół), normalne zszywa _smooth_normals. `mode` wybiera kolory i świecenie.
func _sweep(surf: String, pts: PackedVector3Array, radii: PackedFloat32Array, refs: PackedVector3Array, sides: int,
		closed: bool, ell: float, rough: float, mode: String, H: float, ribx := PackedFloat32Array()) -> void:
	var s := _s(surf)
	var n := pts.size()
	var cols := sides + 1
	var start := s.verts.size()
	var centers := PackedVector3Array()
	var shell_a := (_pal["top"] as Color).lerp(Color(1.0, 0.95, 0.88), 0.45)
	var shell_b := (_pal["foot"] as Color).lerp(_pal["top"] as Color, 0.55)
	for i in n:
		var tg: Vector3
		if closed:
			tg = pts[(i + 1) % n] - pts[(i - 1 + n) % n]
		else:
			tg = pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]
		tg = tg.normalized()
		var out := pts[i] - refs[i]
		var nn := (out - tg * out.dot(tg)).normalized()
		var bb := tg.cross(nn)
		var to_ref := (refs[i] - pts[i]).normalized()
		var si := float(i) / (n - 1)
		var rr := radii[i]
		if mode == "arch" or mode == "ring":
			var f := fposmod(pts[i].y / 15.0 + 0.3 * _n.get_noise_1d(si * 5.0 + _off), 1.0)
			rr *= 1.0 + 0.14 * pow(f, 3.0) * absf(tg.y)
		centers.append(pts[i])
		for j in cols:
			var psi := TAU * float(j % sides) / sides
			var dn := nn * cos(psi) + bb * sin(psi)
			var p := pts[i] + (nn * cos(psi) + bb * sin(psi) * ell) * rr
			var q := p * 0.024 + Vector3(_off, 0, 0)
			var ridged := _rn.get_noise_3dv(q) * 0.5 + 0.5
			p += dn * (ridged - 0.45) * rough * rr
			if mode == "arch" or mode == "ring":
				# ciosana skała: odległość od osi schodkowana (płaskie ścianki i krawędzie), poziome rowki warstw
				var rad := (p - pts[i]).length()
				var stepm := 2.8
				rad = lerpf(rad, round(rad / stepm) * stepm, 0.55)
				rad -= rr * 0.06 * smoothstep(0.82, 1.0, fposmod(p.y / 9.0, 1.0))
				p = pts[i] + (p - pts[i]).normalized() * rad
			var h01 := clampf(p.y / H, 0.0, 1.0)
			var crack := smoothstep(0.22, 0.06, ridged)
			var glow := crack * 0.5
			var crev := crack * 0.5
			var col: Color
			var u := 0.0
			match mode:
				"arch":
					# wnętrze bramy świeci (jak w pierścieniu), od spodu najmocniej
					var under := smoothstep(0.5, 0.95, -dn.y) * smoothstep(4.0, 30.0, pts[i].y)
					var inner := smoothstep(0.5, 0.95, dn.dot(to_ref)) * smoothstep(0.0, 18.0, p.y) * 0.85
					glow = maxf(glow, maxf(under, inner))
					crev = maxf(crev, under * 0.4)
					col = _rock_color(h01, p.y / 18.0, 1.0)
				"ring":
					var inner := smoothstep(0.45, 0.95, dn.dot(to_ref)) * smoothstep(-5.0, 10.0, p.y)
					glow = maxf(glow, inner)
					crev = maxf(crev, inner * 0.3)
					col = _rock_color(h01, p.y / 18.0, 1.0)
				"tower":
					# szew między zwojami: pas tuż przy styku z zwojem niżej i wyżej
					var seam := smoothstep(0.5, 0.78, absf(dn.y)) * smoothstep(-0.2, 0.3, dn.dot(nn))
					glow = seam
					crev = seam * 0.7
					col = shell_a.lerp(shell_b, pow(si, 1.5) * 0.8)
					u = ribx[i]
				_:
					# amonit: bruzda przy wewnętrznym zwoju, kil na zewnętrznej krawędzi
					var umb := smoothstep(0.45, 0.85, dn.dot(to_ref))
					var keel := pow(maxf(0.0, dn.dot(nn)), 8.0)
					p += dn * keel * radii[i] * 0.12
					glow = umb
					crev = umb * 0.7
					col = shell_a.lerp(shell_b, (1.0 - si) * 0.7)
					u = ribx[i]
			_v(s, p, col, glow, Vector2(u, float(j) / sides), Vector2(crev, h01))
			_note(p)
	_grid(s, start, n, cols, false, closed, centers)


# ================================================================ kryształy, mgła, chmury

func _cluster(base: Vector3, up: Vector3, n: int, hero: float, spread: float, col: Color) -> void:
	for i in n:
		var d := (up + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.2, 0.6), _rng.randf_range(-1, 1)) * spread).normalized()
		var length := hero * (1.0 if i == 0 else _rng.randf_range(0.35, 0.8))
		var p := base + Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * hero * 0.18
		_crystal(p, d, length, length * _rng.randf_range(0.1, 0.16), _crystal_color(col))


func _crystal_color(c: Color) -> Color:
	var v := _rng.randf_range(0.85, 1.1)
	return Color(minf(c.r * v, 1.0), minf(c.g * v, 1.0), minf(c.b * v, 1.0)).lerp(Color.WHITE, _rng.randf_range(0.0, 0.2))


## Graniastosłup z ostrym czubkiem (płaskie ścianki). UV.y: 0 nasada .. 1 czubek, UV2.y: faza pulsu.
func _crystal(base: Vector3, dir: Vector3, length: float, rad: float, col: Color, sides := 6) -> void:
	var s := _s("Crystals")
	s.flat = true
	var axis := dir.normalized()
	var side := axis.cross(Vector3.UP)
	if side.length() < 0.05:
		side = axis.cross(Vector3.RIGHT)
	side = side.normalized().rotated(axis, _rng.randf() * TAU)
	var side2 := axis.cross(side)
	var body := length * _rng.randf_range(0.66, 0.8)
	var taper := _rng.randf_range(0.75, 1.0)
	var root := base - axis * length * 0.15
	var tip := base + axis * length
	var mid := base + axis * body * 0.5
	var lin := col.srgb_to_linear()
	var phase := _rng.randf()
	var ub := body / length
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var o0 := (side * cos(a0) + side2 * sin(a0)) * rad
		var o1 := (side * cos(a1) + side2 * sin(a1)) * rad
		var b0 := root + o0
		var b1 := root + o1
		var t0 := base + axis * body + o0 * taper
		var t1 := base + axis * body + o1 * taper
		var shade := 0.82 + 0.3 * float(i % 2)
		var c2 := Color(lin.r * shade, lin.g * shade, lin.b * shade)
		_ftri(s, b0, t0, t1, 0.0, ub, ub, c2, mid, phase)
		_ftri(s, b0, t1, b1, 0.0, ub, 0.0, c2, mid, phase)
		_ftri(s, t0, tip, t1, ub, 1.0, ub, c2.lightened(0.12), mid, phase)
		_note(tip)


## Trójkąt z płaską normalną od punktu `inside` (przód zgodnie z ruchem wskazówek zegara, jak w Godocie).
func _ftri(s: Surf, a: Vector3, b: Vector3, c: Vector3, ua: float, ub: float, uc: float, col: Color, inside: Vector3, phase: float) -> void:
	var fn := (c - a).cross(b - a)
	if fn.dot(a - inside) < 0.0:
		var t := b
		b = c
		c = t
		var tu := ub
		ub = uc
		uc = tu
		fn = -fn
	var nrm := fn.normalized()
	var i := s.verts.size()
	s.verts.append_array([a, b, c])
	s.normals.append_array([nrm, nrm, nrm])
	s.uvs.append_array([Vector2(0, ua), Vector2(0, ub), Vector2(0, uc)])
	s.uv2s.append_array([Vector2(0, phase), Vector2(0, phase), Vector2(0, phase)])
	s.colors.append_array([col, col, col])
	s.indices.append_array([i, i + 1, i + 2])


## Kłęby mgły wokół podnóża (eliptycznie): czworokąty, które shader obraca do kamery.
## Wszystkie 4 wierzchołki kłębu leżą w jego środku; UV = róg, UV2 = połowa szerokości i wysokości.
func _mist_band(c: Vector3, rx: float, rz: float, h: float) -> void:
	var s := _s("Mist")
	var n := clampi(int((rx + rz) * 0.11), 10, 26)
	for i in n:
		var a := TAU * (float(i) + _rng.randf_range(-0.35, 0.35)) / n
		var k := _rng.randf_range(0.95, 1.22)
		var center := c + Vector3(cos(a) * rx * k, h * _rng.randf_range(0.15, 0.4), sin(a) * rz * k)
		var size := Vector2(maxf(rx, rz) * _rng.randf_range(0.24, 0.38), h * _rng.randf_range(0.4, 0.6))
		var start := s.verts.size()
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			_v(s, center, Color.WHITE, 0.0, corner, size)
		s.indices.append_array([start, start + 1, start + 2, start + 1, start + 3, start + 2])
		_mist_reach = maxf(_mist_reach, maxf(size.x, size.y))


## Chmura soczewkowa: 2-3 spłaszczone dyski jeden nad drugim. UV.y = odległość od środka, UV2 = środek dysku.
func _cloud(c: Vector3, R: float) -> void:
	var s := _s("Cloud")
	var segs := 36
	var rings := 7
	for d in _rng.randi_range(2, 3):
		var rr := R * (1.0 - d * 0.24) * _rng.randf_range(0.9, 1.1)
		var th := rr * _rng.randf_range(0.1, 0.16)
		var cc := c + Vector3(_rng.randf_range(-0.12, 0.12) * R, d * th * 1.5, _rng.randf_range(-0.12, 0.12) * R)
		var start := s.verts.size()
		var centers := PackedVector3Array()
		for i in rings:
			var phi := PI * float(i) / (rings - 1)
			centers.append(cc)
			for j in segs:
				var a := TAU * j / segs
				var wob := 1.0 + 0.12 * _n.get_noise_2d(cos(a) * 1.8 + d * 3.0, sin(a) * 1.8 - _off)
				var p := cc + Vector3(cos(a) * sin(phi) * rr * wob, cos(phi) * th, sin(a) * sin(phi) * rr * wob)
				var vi := _v(s, p, Color.WHITE, 0.0, Vector2(float(j) / segs, sin(phi)), Vector2(cc.x, cc.z))
				s.normals[vi] = Vector3(cos(a) * sin(phi) / rr, cos(phi) / th, sin(a) * sin(phi) / rr).normalized()
		_grid(s, start, rings, segs, true, false, centers)


# ================================================================ prymitywy

func _s(surf_name: String) -> Surf:
	if not _surfs.has(surf_name):
		_surfs[surf_name] = Surf.new()
	return _surfs[surf_name]


## Kolor skały (sRGB): od podnóża do szczytu, co drugie piętro jaśniej, szczyt lekko bielszy.
func _rock_color(h01: float, tier: float, dark := 1.0) -> Color:
	var c := (_pal["foot"] as Color).lerp(_pal["top"] as Color, pow(h01, 0.85))
	var ti := int(floor(tier))
	var v := (1.06 if ti % 2 == 0 else 0.95) * dark
	c = Color(c.r * v, c.g * v, c.b * v)
	return c.lerp(Color(1.0, 0.97, 1.0), smoothstep(0.86, 1.0, h01) * 0.3)


## Wierzchołek. Kolor podawany jak w sRGB (dobierany na oko), zapisywany liniowo; alfa = maska świecenia.
func _v(s: Surf, p: Vector3, col: Color, glow: float, uv: Vector2, uv2: Vector2) -> int:
	var lin := Color(col.r, col.g, col.b).srgb_to_linear()
	lin.a = clampf(glow, 0.0, 1.0)
	s.verts.append(p)
	s.normals.append(Vector3.UP)
	s.uvs.append(uv)
	s.uv2s.append(uv2)
	s.colors.append(lin)
	return s.verts.size() - 1


func _note(p: Vector3) -> void:
	_top = maxf(_top, p.y)
	_extent = Vector2(maxf(_extent.x, absf(p.x)), maxf(_extent.y, absf(p.z)))


## Trójkąty siatki wierszy × kolumn (wierszami od `start`). `wrap_c` / `wrap_r`: zamknięte kolumny / wiersze.
## Strona: suma iloczynów normalnych z kierunkiem od `centers[wiersz]`; ujemna = odwracam całą siatkę.
func _grid(s: Surf, start: int, rows: int, cols: int, wrap_c: bool, wrap_r: bool, centers: PackedVector3Array) -> void:
	var first := s.indices.size()
	var rmax := rows if wrap_r else rows - 1
	var cmax := cols if wrap_c else cols - 1
	var score := 0.0
	for i in rmax:
		var i2 := (i + 1) % rows
		for j in cmax:
			var j2 := (j + 1) % cols
			var a := start + i * cols + j
			var b := start + i2 * cols + j
			var c := start + i * cols + j2
			var d := start + i2 * cols + j2
			s.indices.append_array([a, c, b, c, d, b])
			var fn := (s.verts[b] - s.verts[a]).cross(s.verts[c] - s.verts[a])
			score += fn.dot(s.verts[a] - centers[i])
	if score < 0.0:
		for k in range(first, s.indices.size(), 3):
			var t := s.indices[k + 1]
			s.indices[k + 1] = s.indices[k + 2]
			s.indices[k + 2] = t


## Gładkie normalne (suma normalnych ścianek ważona polem); te same pozycje (szwy rur, biegun szczytu)
## dostają wspólną normalną.
func _smooth_normals(s: Surf) -> void:
	var nv := s.verts.size()
	var acc := PackedVector3Array()
	acc.resize(nv)
	for k in range(0, s.indices.size(), 3):
		var i0 := s.indices[k]
		var i1 := s.indices[k + 1]
		var i2 := s.indices[k + 2]
		var fn := (s.verts[i2] - s.verts[i0]).cross(s.verts[i1] - s.verts[i0])
		acc[i0] += fn
		acc[i1] += fn
		acc[i2] += fn
	var group := {}
	var keys: Array[Vector3i] = []
	keys.resize(nv)
	for i in nv:
		var key := Vector3i((s.verts[i] * 40.0).round())
		keys[i] = key
		group[key] = (group.get(key, Vector3.ZERO) as Vector3) + acc[i]
	for i in nv:
		var v: Vector3 = group[keys[i]]
		s.normals[i] = v.normalized() if v.length_squared() > 1e-12 else Vector3.UP


func _mesh(s: Surf) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = s.verts
	arr[Mesh.ARRAY_NORMAL] = s.normals
	arr[Mesh.ARRAY_TEX_UV] = s.uvs
	arr[Mesh.ARRAY_TEX_UV2] = s.uv2s
	arr[Mesh.ARRAY_COLOR] = s.colors
	arr[Mesh.ARRAY_INDEX] = s.indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
