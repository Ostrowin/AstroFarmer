class_name IcePlate
extends Node3D
## Płyta lodu w Sercu Lodowca (arena Hjaltara, etap 3 Mroźnych Szczytów, szkice peaks_stage3_5f_arena, 5g_floes):
## ok. 40 nieregularnych brył lodu nad ciemnym jeziorem. Na początku stykają się (widać tylko pęknięcia). Wyskok Hjaltara
## zatapia kilka (przerębel), po 20 s znów zamarzają. W fazie 4 płyta rozpada się na kry (shatter): kołyszą się, pod
## farmerem po 20-30 s toną, a nowe przypływają. Strzał z Cryo Rifle w wodę robi małą krę na 8 s.
## Woda: −20 ciepła/s, po 1 s przy brzegu kry farmer się na nią wydostaje. Węzeł stoi w środku płyty, na jej wierzchu.

const RADIUS := GlacierIce.PLATE_R
const CELL := 6.4
const THICK := 0.9
const WATER := -0.55
const REFREEZE := 20.0
const DRIFT_BACK := 12.0
const STAND := Vector2(20.0, 30.0)
const SINK_TELL := 1.5
const GAP := 0.84
const WATER_CHILL := 20.0
const CLIMB_TIME := 1.0
const CRYO_TIME := 8.0
const CRYO_RADIUS := 1.7


class Floe:
	var c := Vector2.ZERO
	var poly := PackedVector2Array()
	var body: AnimatableBody3D
	var mesh: MeshInstance3D
	var full: CollisionShape3D
	var small: CollisionShape3D
	## Serak na bryle: nie pęka przed fazą 4.
	var anchored := false
	var gone := false
	var back := 0.0
	var stand := 0.0
	var limit := 25.0
	var tell := -1.0
	var life := -1.0
	var phase := 0.0
	var scale := 1.0


var floes: Array[Floe] = []
var broken := false
var in_water := false

var _t := 0.0
var _exit := 0.0
var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()


func setup(seed_value: int) -> void:
	_rng.seed = seed_value
	_noise.seed = seed_value
	_noise.frequency = 0.28
	_build_water()
	var pts: Array[Vector2] = []
	var rows := int(RADIUS / CELL) + 2
	for j in range(-rows, rows + 1):
		for i in range(-rows, rows + 1):
			var p := Vector2((i + 0.5 * (j & 1)) * CELL, j * CELL * 0.87)
			p += Vector2(_rng.randf_range(-1.6, 1.6), _rng.randf_range(-1.6, 1.6))
			if p.length() < RADIUS + CELL * 0.9:
				pts.append(p)
	for k in pts.size():
		var poly := PackedVector2Array()
		for a in 28:
			poly.append(Vector2.from_angle(TAU * a / 28.0) * (RADIUS + 0.25))
		for q in pts.size():
			if q != k and pts[q].distance_to(pts[k]) < CELL * 2.6:
				poly = _clip(poly, (pts[k] + pts[q]) * 0.5, (pts[k] - pts[q]).normalized())
		if poly.size() >= 3 and _area(poly) > 4.0:
			_add(poly, true)


static func _clip(poly: PackedVector2Array, at: Vector2, n: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var da := (a - at).dot(n)
		var db := (b - at).dot(n)
		if da >= 0.0:
			out.append(a)
		if (da >= 0.0) != (db >= 0.0):
			out.append(a.lerp(b, da / (da - db)))
	return out


static func _area(poly: PackedVector2Array) -> float:
	var s := 0.0
	for i in poly.size():
		s += poly[i].cross(poly[(i + 1) % poly.size()])
	return absf(s) * 0.5


func _add(poly: PackedVector2Array, plate: bool) -> Floe:
	var f := Floe.new()
	for p in poly:
		f.c += p
	f.c /= poly.size()
	for p in poly:
		f.poly.append(p - f.c)
	f.phase = _rng.randf() * TAU
	f.limit = _rng.randf_range(STAND.x, STAND.y)
	f.body = AnimatableBody3D.new()
	f.body.sync_to_physics = false
	f.body.collision_layer = 1
	f.body.collision_mask = 0
	f.body.set_meta("plate", true)
	f.full = _shape(f.poly, 1.0)
	f.small = _shape(f.poly, GAP)
	f.small.disabled = true
	f.body.add_child(f.full)
	f.body.add_child(f.small)
	f.mesh = MeshInstance3D.new()
	f.mesh.mesh = _mesh(f.poly, f.c, plate)
	f.mesh.material_override = PeaksProps.material("PlateIce")
	f.mesh.set_meta("no_outline", true)
	f.body.add_child(f.mesh)
	f.body.position = Vector3(f.c.x, 0.03, f.c.y)
	add_child(f.body)
	floes.append(f)
	return f


func _shape(poly: PackedVector2Array, s: float) -> CollisionShape3D:
	var pts := PackedVector3Array()
	for p in poly:
		pts.append(Vector3(p.x * s, 0.0, p.y * s))
		pts.append(Vector3(p.x * s, -THICK, p.y * s))
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	var cs := CollisionShape3D.new()
	cs.shape = shape
	return cs


## Bryła lodu: wierzch z łatami śniegu (gęsta siatka koncentryczna), ścięty brzeg, ściany w dół.
func _mesh(poly: PackedVector2Array, c: Vector2, plate: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := poly.size()
	var rings := [[0.0, 0.0], [0.35, 0.0], [0.7, 0.0], [0.97, 0.0], [1.0, -0.07], [0.99, -THICK]]
	var idx := 0
	for r: Array in rings:
		for i in n:
			var p := poly[i] * float(r[0])
			var w := p + c
			var k := _noise.get_noise_2d(w.x, w.y)
			st.set_color(Color(0.62, 0.82, 1.0).lerp(Color(0.86, 0.95, 1.0), clampf(0.5 + k, 0.0, 1.0)))
			st.add_vertex(Vector3(p.x, float(r[1]) + (0.04 * k if plate else 0.0), p.y))
			idx += 1
	for r in rings.size() - 1:
		for i in n:
			var a := r * n + i
			var b := r * n + (i + 1) % n
			for t: int in [a, a + n, b, b, a + n, b + n]:
				st.add_index(t)
	st.generate_normals()
	return st.commit()


func _build_water() -> void:
	var m := CylinderMesh.new()
	m.top_radius = RADIUS + 1.5
	m.bottom_radius = RADIUS + 1.5
	m.height = 0.02
	m.radial_segments = 48
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	mi.mesh = m
	mi.material_override = PeaksProps.material("LakeWater")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = WATER
	mi.set_meta("no_outline", true)
	add_child(mi)
	var dark := MeshInstance3D.new()  # dno jeziora
	dark.name = "LakeBed"
	var d := m.duplicate() as CylinderMesh
	dark.mesh = d
	dark.material_override = PeaksProps.material("PkWater")
	dark.position.y = -GlacierIce.LAKE_DEPTH + 0.4
	add_child(dark)


## Bryła pod punktem (świat); null = woda albo brzeg.
func floe_at(p: Vector3) -> Floe:
	var q := to_local(p)
	for f in floes:
		if f.gone:
			continue
		var v := Vector2(q.x, q.z) - Vector2(f.body.position.x, f.body.position.z)
		if Geometry2D.is_point_in_polygon(v / f.scale, f.poly):
			return f
	return null


func contains(p: Vector3, margin := 0.0) -> bool:
	var q := to_local(p)
	return Vector2(q.x, q.z).length() < RADIUS + margin and absf(q.y) < 30.0


func drop(f: Floe, back: float) -> void:
	if f.gone:
		return
	f.gone = true
	f.back = back
	f.tell = -1.0
	f.stand = 0.0
	f.full.disabled = true
	f.small.disabled = true
	var at := f.body.global_position
	for k in 3:
		Effects.burst(get_parent(), at + Vector3(_rng.randf_range(-2, 2), 0.2, _rng.randf_range(-2, 2)), Color(0.75, 0.9, 1.0), 12)


## Przerębel: bryły w promieniu r od punktu toną (te z serakami zostają). Zwraca, ile.
func break_hole(at: Vector3, r: float) -> int:
	var q := to_local(at)
	var n := 0
	for f in floes:
		if f.gone or (f.anchored and not broken):
			continue
		var d := Vector2(q.x, q.z).distance_to(f.c)
		if d < r or floe_at(at) == f:
			drop(f, REFREEZE if not broken else DRIFT_BACK)
			n += 1
	Sfx.play(&"boom", at, 0.1)
	return n


## Faza 4: płyta rozpada się na kry.
func shatter() -> void:
	broken = true
	for f in floes:
		f.anchored = false
		if not f.gone:
			f.full.disabled = true
			f.small.disabled = false
		if _rng.randf() < 0.22:
			drop(f, _rng.randf_range(6.0, DRIFT_BACK))


## Koniec walki: jezioro zamarza w jedną płytę.
func freeze_over() -> void:
	broken = false
	for f in floes.duplicate():
		if f.life >= 0.0:
			f.body.queue_free()
			floes.erase(f)
			continue
		f.gone = false
		f.back = 0.0
		f.tell = -1.0
		f.stand = 0.0
		f.full.disabled = false
		f.small.disabled = true


## Mała kra z Cryo Rifle (w punkcie na wodzie) na 8 s.
func cryo_floe(at: Vector3) -> void:
	var q := to_local(at)
	var poly := PackedVector2Array()
	for a in 10:
		poly.append(Vector2(q.x, q.z) + Vector2.from_angle(TAU * a / 10.0) * CRYO_RADIUS * _rng.randf_range(0.85, 1.1))
	var f := _add(poly, false)
	f.life = CRYO_TIME
	f.mesh.material_override = PeaksProps.material("PkIce")
	Effects.burst(get_parent(), at + Vector3(0, 0.3, 0), Color(0.7, 0.95, 1.0), 20)


## Czy promień strzału wpada do wody (zanim trafi w bryłę): punkt na wodzie albo INF.
func water_hit(from: Vector3, to: Vector3) -> Vector3:
	var y := global_position.y + WATER
	if from.y <= y or to.y > y:
		return Vector3.INF
	var p := from.lerp(to, (from.y - y) / (from.y - to.y))
	if not contains(p) or floe_at(p) != null:
		return Vector3.INF
	return p


func _physics_process(delta: float) -> void:
	_t += delta
	var player := get_tree().get_first_node_in_group("player") as Player
	var under: Floe = null
	if player and contains(player.global_position) and player.is_on_floor():
		under = floe_at(player.global_position)
	for f in floes.duplicate():
		if f.gone:
			f.back -= delta
			f.mesh.position.y = maxf(f.mesh.position.y - 2.2 * delta, -5.0)
			f.mesh.visible = f.mesh.position.y > -4.9
			if f.back <= 0.0 and not (player and contains(player.global_position) and floe_under(f, player.global_position)):
				f.gone = false
				f.mesh.visible = true
				f.mesh.position.y = -2.0
				f.limit = _rng.randf_range(STAND.x, STAND.y)
				f.full.disabled = broken
				f.small.disabled = not broken
			continue
		f.mesh.position.y = move_toward(f.mesh.position.y, 0.0, 2.5 * delta)
		if f.life >= 0.0:
			f.life -= delta
			if f.life < 0.0:
				Effects.burst(get_parent(), f.body.global_position, Color(0.75, 0.9, 1.0), 12)
				f.body.queue_free()
				floes.erase(f)
			continue
		var want := GAP if broken else 1.0
		f.scale = move_toward(f.scale, want, 0.4 * delta)
		f.mesh.scale = Vector3(f.scale, 1.0, f.scale)
		var rot := Vector3.ZERO
		var y := 0.03
		if broken:
			rot = Vector3(sin(_t * 0.9 + f.phase), 0, cos(_t * 0.7 + f.phase)) * 0.025
			y += 0.05 * sin(_t * 1.2 + f.phase)
			if f == under:  # przechył pod ciężarem i pękanie
				var v: Vector3 = to_local(player.global_position) - f.body.position
				rot += Vector3(v.z, 0, -v.x) * 0.018
				y -= 0.08
				f.stand += delta
				if f.stand > f.limit and f.tell < 0.0:
					f.tell = SINK_TELL
		if f.tell >= 0.0:
			f.tell -= delta
			rot += Vector3(sin(_t * 37.0), 0, cos(_t * 31.0)) * 0.015
			if f.tell < 0.0:
				drop(f, DRIFT_BACK)
				continue
		f.body.rotation = f.body.rotation.lerp(rot, clampf(4.0 * delta, 0.0, 1.0))
		f.body.position.y = lerpf(f.body.position.y, y, clampf(4.0 * delta, 0.0, 1.0))
	_update_water(player, delta)


func floe_under(f: Floe, p: Vector3) -> bool:
	var q := to_local(p)
	return Geometry2D.is_point_in_polygon((Vector2(q.x, q.z) - f.c) / 1.1, f.poly)


## Farmer w wodzie: unosi się, traci ciepło, po 1 s przy krze albo brzegu wychodzi.
func _update_water(player: Player, delta: float) -> void:
	if player == null:
		return
	var q := to_local(player.global_position)
	var wet := contains(player.global_position, 0.6) and q.y < WATER - 0.5 and floe_at(player.global_position) == null
	if wet and not in_water:
		in_water = true
		_exit = 0.0
		player.reset_fall()
		GameState.learn(&"glacier_heart", "water")
		Effects.burst(get_parent(), player.global_position + Vector3(0, 1.2, 0), Color(0.6, 0.8, 0.95), 24)
	if not in_water:
		return
	if not wet and q.y > WATER - 0.2:
		_leave_water(player)
		return
	player.climb = true
	player.climb_speed = clampf((WATER - 1.15 - q.y) * 4.0, -3.0, 4.0)
	player.slow(0.45, 0.2)
	get_tree().call_group(&"peaks_world", &"chill", WATER_CHILL * delta)
	var edge := exit_point(player.global_position)
	if edge == Vector3.INF:
		_exit = 0.0
		return
	_exit += delta
	if _exit >= CLIMB_TIME:
		player.global_position = edge
		_leave_water(player)


func _leave_water(player: Player) -> void:
	in_water = false
	player.climb = false
	player.climb_speed = 0.0
	player.velocity = Vector3.ZERO
	player.reset_fall()


## Najbliższa kra albo brzeg w zasięgu 2,2 m: punkt, na który się wychodzi.
func exit_point(p: Vector3) -> Vector3:
	var q := to_local(p)
	var v := Vector2(q.x, q.z)
	var best := INF
	var at := Vector3.INF
	if v.length() > RADIUS - 2.2:
		best = maxf(0.0, RADIUS - v.length())
		var e := v.normalized() * (RADIUS + 1.0)
		at = global_transform * Vector3(e.x, 0.35, e.y)
	for f in floes:
		if f.gone:
			continue
		for i in f.poly.size():
			var a := f.c + f.poly[i] * f.scale
			var b := f.c + f.poly[(i + 1) % f.poly.size()] * f.scale
			var e := Geometry2D.get_closest_point_to_segment(v, a, b)
			var d := e.distance_to(v)
			if d < best and d < 2.2:
				best = d
				var inner := e + (f.c - e).normalized() * minf(0.9, f.c.distance_to(e) * 0.8)
				at = global_transform * Vector3(inner.x, 0.35, inner.y)
	return at
