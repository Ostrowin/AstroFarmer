class_name IceTunnel
extends Node3D
## Tunel pod lodowcem (etap 3 Mroźnych Szczytów, docs/Mrozne_Szczyty_etap3.md, szkic peaks_stage3_5b_tunnel): rura
## z niebieskiego lodu między wytopionym otworem w górze lodowca (wskakuje się na zaspę) a portalem niżej (wyjście rampą).
## W środku nie ma wiatru. Co ok. 15 m wnęka, w której przeczekuje się przejście Hjaltara. W ścianach żyły Frost Core,
## zamarznięte kamienie i żebra czegoś obcego, z sufitu sople. Układ daje GlacierIce.Tunnel; węzeł stoi w (0,0,0) świata.

const SEG := 30
const STEP := 0.5
const BACK := 2.8

var tunnel: GlacierIce.Tunnel
var ground: Callable
var seed_value := 1
## Shader ziemi (nadproże portalu wygląda jak reszta lodowca).
var floor_material: Material
var veins: Array[FrostVein] = []

var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _lights: Array[OmniLight3D] = []


func _ready() -> void:
	_rng.seed = seed_value
	_noise.seed = seed_value
	_noise.frequency = 0.22
	_build_shell()
	_build_hole()
	_build_portal()
	_build_details()


func _axis(f: float) -> Vector3:
	if f >= 0.0:
		return tunnel.point(f)
	var d := tunnel.dir(0)
	var p := tunnel.pts[0] + d * f
	return Vector3(p.x, tunnel.floor_y[0], p.y)


func _side(f: float) -> Vector3:
	var s := tunnel.side(clampi(int(f), 0, tunnel.pts.size() - 1))
	return Vector3(s.x, 0, s.y)


## Punkt ściany: f = wzdłuż osi, a = kąt przekroju (0 = bok, PI/2 = sufit); wnęki wybrzuszają bok.
func wall_point(f: float, a: float) -> Vector3:
	var c := _axis(f)
	var s := _side(f)
	var k := 1.0
	if f < 0.0:  # zamknięty koniec pod otworem
		k = sqrt(maxf(0.0, 1.0 - pow(f / BACK, 2.0)))
	var x := cos(a) * GlacierIce.ARCH_R * k
	var y := GlacierIce.ARCH_MID + sin(a) * GlacierIce.ARCH_H * lerpf(0.5, 1.0, k)
	if y > 0.1:
		var n := 1.0 + 0.1 * _noise.get_noise_3d(c.x + x, c.y + y, c.z)
		x *= n
		y = GlacierIce.ARCH_MID + (y - GlacierIce.ARCH_MID) * n
	for nc in tunnel.niches:
		var g := exp(-pow((f - nc.x) / GlacierIce.NICHE_HALF, 4.0))
		if cos(a) * nc.y > 0.0:
			x += nc.y * GlacierIce.NICHE_DEPTH * g * pow(absf(cos(a)), 0.6)
			y = lerpf(y, minf(y, 3.0), g * absf(cos(a)))
	return Vector3(c.x, c.y + maxf(y, 0.03), c.z) + s * x


func _build_shell() -> void:
	var hole := tunnel.pts[0]
	var rows := int((tunnel.portal + 1.0 + BACK) / STEP)
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	for i in rows + 1:
		var f := -BACK + i * STEP
		for j in SEG + 1:
			var a := TAU * j / SEG
			var p := wall_point(f, a)
			verts.append(p)
			var n := _noise.get_noise_3d(p.x * 1.5, p.y * 1.5, p.z * 1.5)
			var c := Color(0.66, 0.83, 0.98) if n > 0.15 else (Color(0.5, 0.71, 0.94) if n > -0.25 else Color(0.36, 0.56, 0.84))
			c.a = 0.75 + 0.25 * n
			if p.y < _axis(f).y + 0.06:  # podłoga: zbity śnieg
				c = Color(0.97, 0.98, 1.0, 0.0) if n > -0.3 else Color(0.8, 0.89, 0.98, 0.1)
			cols.append(c)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in verts.size():
		st.set_color(cols[i])
		st.add_vertex(verts[i])
	var faces := PackedVector3Array()
	for i in rows:
		for j in SEG:
			var q := i * (SEG + 1) + j
			var mid := (verts[q] + verts[q + SEG + 2]) * 0.5
			var roof := sin(TAU * (j + 0.5) / SEG) > 0.35
			if roof and Vector2(mid.x, mid.z).distance_to(hole) < GlacierIce.HOLE_R + 0.15:
				continue
			for t: int in [q, q + SEG + 1, q + 1, q + 1, q + SEG + 1, q + SEG + 2]:  # przód do środka
				st.add_index(t)
				faces.append(verts[t])
	st.generate_normals()
	_solid("Shell", st.commit(), faces, "TunnelIce")


func _solid(node_name: String, mesh: ArrayMesh, faces: PackedVector3Array, surface: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = PeaksProps.material(surface)
	mi.set_meta("no_outline", true)
	mi.add_child(GlacierIce.body_for(faces))
	add_child(mi)
	return mi


## Siatka z punktów p(i, j), dwustronna (ściany otworu i portalu widać z obu stron).
func _patch(nu: int, nv: int, at: Callable, node_name: String, color: Callable) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := PackedVector3Array()
	for shell in 2:  # shader lodu rysuje tylko przód: dwie powłoki, odwrócone (osobne grupy wygładzania normalnych)
		st.set_smooth_group(shell)
		for i in nu + 1:
			for j in nv + 1:
				var p: Vector3 = at.call(float(i) / nu, float(j) / nv)
				pts.append(p)
				st.set_color(color.call(p))
				st.add_vertex(p)
	var faces := PackedVector3Array()
	var half := (nu + 1) * (nv + 1)
	for i in nu:
		for j in nv:
			var q := i * (nv + 1) + j
			for t: int in [q, q + 1, q + nv + 1, q + 1, q + nv + 2, q + nv + 1]:
				st.add_index(t)
				faces.append(pts[t])
			for t: int in [q, q + nv + 1, q + 1, q + 1, q + nv + 1, q + nv + 2]:
				st.add_index(half + t)
	st.generate_normals()
	return _solid(node_name, st.commit(), faces, "TunnelRim")


func _rim_color(p: Vector3) -> Color:
	var n := _noise.get_noise_3d(p.x * 2.0, p.y * 2.0, p.z * 2.0)
	return Color(0.78, 0.9, 1.0, 0.5) if n > 0.0 else Color(0.62, 0.8, 0.96, 0.7)


func _build_hole() -> void:
	var h := tunnel.pts[0]
	var r := GlacierIce.HOLE_R
	var y0 := tunnel.floor_y[0] + GlacierIce.ARCH_MID + GlacierIce.ARCH_H - 0.9
	# Szyb i kołnierz razem: od sufitu tunelu w górę, potem wywinięty brzeg na lodowiec.
	_patch(40, 9, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var d := Vector2(cos(a), sin(a))
		var wob := 1.0 + 0.06 * sin(a * 3.0 + 1.0) + 0.04 * sin(a * 7.0)
		var rim := h + d * (r + 0.3)
		var top := float(ground.call(rim.x, rim.y))
		if v < 0.55:
			var k := v / 0.55
			return Vector3(h.x + d.x * r * wob, lerpf(y0, top + 0.1, k), h.y + d.y * r * wob)
		var k2 := (v - 0.55) / 0.45
		var rr := lerpf(r * wob, r + 3.6, k2)
		var p := h + d * rr
		return Vector3(p.x, float(ground.call(p.x, p.y)) + 0.34 * sin(PI * minf(k2 * 1.6, 1.0)) + 0.03 - 0.12 * k2 * k2, p.y), "Hole", _rim_color)
	var pile := MeshInstance3D.new()
	pile.name = "SnowPile"
	var s := SphereMesh.new()
	s.radius = 1.9
	s.height = 1.3
	s.material = PeaksProps.material("PkSnow")
	pile.mesh = s
	add_child(pile)
	pile.position = _axis(0.0)
	var steam := PeaksProps.steam(1.6, 12, 2.2)
	add_child(steam)
	steam.position = Vector3(h.x, float(ground.call(h.x + 3.0, h.y)) - 0.5, h.y)


func _build_portal() -> void:
	var f := float(tunnel.portal) + 0.3
	var c := _axis(f)
	var s := _side(f)
	var d2 := tunnel.dir(tunnel.portal)
	var d := Vector3(d2.x, 0, d2.y)
	var top := func(x: float, back: float) -> float:
		var p := c + s * x - d * back
		return float(ground.call(p.x, p.z)) + 0.07
	# Czoło: od łuku tunelu na zewnątrz, aż pod lód po bokach i do wierzchu nad łukiem.
	_patch(36, 5, func(u: float, v: float) -> Vector3:
		var a := lerpf(-0.45, PI + 0.45, u)
		var lip := 1.0 + 0.1 * sin(v * PI)
		var ca := cos(a)
		var sa := sin(a)
		var x := lerpf(ca * GlacierIce.ARCH_R * 0.97, ca * 9.5, v)
		var y := lerpf(GlacierIce.ARCH_MID + sa * GlacierIce.ARCH_H * 0.97, GlacierIce.ARCH_MID + sa * 9.5, v)
		y = minf(c.y + y, float(top.call(x, 0.0)))
		return Vector3(c.x, 0, c.z) + s * x + d * (0.25 * lip * (1.0 - v)) + Vector3.UP * y, "Portal", _rim_color)
	# Nadproże: zakrywa przerwę między czołem a pokrywą lodowca.
	var lintel := _patch(12, 3, func(u: float, v: float) -> Vector3:
		var x := lerpf(-10.0, 10.0, u)
		var back := lerpf(-0.05, 4.2, v)
		var p := c + s * x - d * back
		return Vector3(p.x, float(top.call(x, back)), p.z), "Lintel", func(p: Vector3) -> Color:
			return Color(0.15 + 0.3 * _noise.get_noise_3d(p.x, p.y, p.z), 0.62, 0.0, 0.0))
	if floor_material:
		lintel.material_override = floor_material
	var steam := PeaksProps.steam(1.5, 8, 1.8)
	add_child(steam)
	steam.position = c + Vector3(0, 1.5, 0)


func _build_details() -> void:
	var last := float(tunnel.portal) - 2.0
	# Sople pod sklepieniem.
	var cone := IceHall.ice_cone(0.16, 1.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cone
	mm.instance_count = int(last * 2.2)
	for i in mm.instance_count:
		var f := _rng.randf_range(2.5, last)
		var p := wall_point(f, PI * 0.5 + _rng.randf_range(-0.8, 0.8))
		var ln := _rng.randf_range(0.3, 1.2)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.7 + ln * 0.5, ln, 0.7 + ln * 0.5)), p + Vector3(0, 0.12 - ln * 0.5, 0)))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Icicles"
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# Zamarznięte w ścianach: kamienie i żebra.
	for k in int(last / 5.0):
		var f := 4.0 + k * 5.0 + _rng.randf_range(-1.0, 1.0)
		if f > last or _near_niche(f):
			continue
		var sd := 1.0 if _rng.randf() < 0.5 else -1.0
		var a := _rng.randf_range(0.1, 0.8)
		var p := wall_point(f, a if sd > 0.0 else PI - a)
		if k % 2 == 0:
			var rock := PeaksProps.instance("boulder")
			add_child(rock)
			rock.position = p + _side(f) * sd * 0.25
			rock.scale = Vector3.ONE * _rng.randf_range(0.6, 1.1)
			rock.rotation = Vector3(_rng.randf() * TAU, _rng.randf() * TAU, 0)
		else:
			for j in 4:
				var rib := MeshInstance3D.new()
				rib.mesh = _rib_mesh()
				add_child(rib)
				var base := _axis(f + j * 0.45) + _side(f) * sd * 3.15 + Vector3(0, 0.6, 0)
				rib.position = base
				rib.basis = Basis(_side(f) * -sd, Vector3.UP, (_side(f) * -sd).cross(Vector3.UP))
	# Żyły Frost Core (2-3), bez pochylni: jesteśmy na podłodze.
	var want := _rng.randi_range(2, 3)
	for k in want:
		var f := lerpf(6.0, last - 1.0, (k + 0.5) / want)
		while _near_niche(f):
			f += 1.0
		var sd := 1.0 if k % 2 == 0 else -1.0
		var v := FrostVein.new()
		v.ramp = false
		v.amount = _rng.randi_range(1, 2)
		v.wall_dir = _side(f) * sd
		v.position = _axis(f) + _side(f) * sd * 2.2
		add_child(v)
		veins.append(v)
	# Światło przez lód: chłodna poświata co kawałek, w połowie wnęki jaśniej.
	var f2 := 5.0
	while f2 < last:
		_lamp(_axis(f2) + Vector3(0, 3.4, 0), 1.5, 11.0)
		f2 += 12.0
	for nc in tunnel.niches:
		_lamp(_axis(nc.x) + _side(nc.x) * nc.y * 4.6 + Vector3(0, 1.8, 0), 1.0, 4.5)


func _near_niche(f: float) -> bool:
	for nc in tunnel.niches:
		if absf(f - nc.x) < 2.6:
			return true
	return false


func _lamp(at: Vector3, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(0.5, 0.8, 1.0)
	l.light_energy = energy
	l.omni_range = reach
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 45.0
	add_child(l)
	l.position = at
	_lights.append(l)


static var _rib: ArrayMesh


## Żebro: łuk kości od nasady w ścianie w głąb tunelu (lokalnie +X = do środka, +Y = w górę).
static func _rib_mesh() -> ArrayMesh:
	if _rib:
		return _rib
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color(0.86, 0.84, 0.78, 0.0))
	var rings := 8
	var seg := 6
	var pos := func(i: int, j: int) -> Vector3:
		var t := float(i) / rings
		var c := Vector3(-0.35 + 1.0 * t * t, 1.9 * sin(t * 1.5), 0.0)
		var r := 0.1 * (1.0 - 0.8 * t)
		var a := TAU * j / seg
		return c + Vector3(cos(a) * r, 0, sin(a) * r)
	for i in rings:
		for j in seg:
			for q: Array in [[i, j], [i + 1, j], [i, j + 1], [i, j + 1], [i + 1, j], [i + 1, j + 1]]:
				st.add_vertex(pos.call(q[0], q[1]))
	st.generate_normals()
	_rib = st.commit()
	_rib.surface_set_material(0, PeaksProps.material("AlShell"))
	return _rib


## Drżenie przed przejściem Hjaltara: światła pulsują (siła 0..1).
func tremble(amount: float) -> void:
	for i in _lights.size():
		_lights[i].light_energy = 1.4 + amount * (1.5 + sin(Time.get_ticks_msec() * 0.02 + i) * 1.2)


func set_night(night: float) -> void:
	for v in veins:
		v.set_night(night)
