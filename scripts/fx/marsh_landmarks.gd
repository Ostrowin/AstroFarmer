class_name MarshLandmarks
extends Node3D
## Punkty orientacyjne Bagien Mgieł (wersja testowa):
##   - szkielet olbrzyma na Kościanym Kurhanie: 9 par żeber jak u wieloryba na plaży (końce zakrzywione do środka,
##     odchylone w stronę ogona, część złamana), wpół zakopane kręgi, czaszka z kłami na przedzie,
##   - arena Bogmawa: obgryzione pnie z jasnymi drzazgami na brzegu błotnego jeziora i kości ofiar.
## Kości i pnie mają kolizję (żebra: kapsuły wzdłuż dolnej części łuku).

@export var terrain_path: NodePath

const RIBS := 9
## Kształt żebra z marsh_props.py (apex 10 m): promień łuku i grubość.
const RIB_RR := 10.0 / 1.9
const RIB_RADIUS := 0.6
## Pnie przy arenie stoją co najmniej tyle w bok od osi śladów wleczenia (bruzdy sięgają ok. 2,4 m od osi).
const GROOVE_CLEAR := 5.5

var ribs: Array[Node3D] = []
var stumps: Array[Node3D] = []
var skull: Node3D

var _terrain: MarshTerrain


func _ready() -> void:
	_terrain = get_node(terrain_path) as MarshTerrain
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(_terrain.level_seed, "landmarks")
	if _terrain.barrow.z > 0.0 and _terrain.spine.size() == 2:
		_build_skeleton(rng)
	if _terrain.arena.z > 0.0:
		_build_arena(rng)


func _build_skeleton(rng: RandomNumberGenerator) -> void:
	var s0: Vector2 = _terrain.spine[0]
	var s1: Vector2 = _terrain.spine[1]
	var d := (s1 - s0).normalized()
	var d3 := Vector3(d.x, 0, d.y)
	var perp3 := Vector3(-d.y, 0, d.x)
	var body := StaticBody3D.new()
	body.name = "SkeletonBody"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for k in RIBS:
		var t := (k + 0.5) / RIBS
		var c := s0.lerp(s1, t)
		var gy := _terrain.mesh_height_at(c.x, c.y)
		var apex := lerpf(10.0, 5.0, t) + rng.randf_range(-0.6, 0.6)
		var s := apex / 10.0
		for side in [1.0, -1.0]:
			var broken := rng.randf() < 0.28
			var rib := MarshProps.instance(MarshProps.fresh("rib_broken" if broken else "rib"))
			# Model: na zewnątrz +X, w górę +Y, odchylenie +Z. Druga strona to odbicie (wyznacznik < 0).
			var basis := Basis(perp3 * side * s, Vector3.UP * s, d3 * s)
			var origin := Vector3(c.x, gy, c.y)
			rib.transform = Transform3D(basis, origin)
			add_child(rib)
			ribs.append(rib)
			_rib_collision(body, basis, origin, s, broken)
		var vert := MarshProps.instance(MarshProps.fresh("vertebra"))
		vert.transform = Transform3D(Basis(d3, Vector3.UP, perp3) * Basis.from_scale(Vector3.ONE * lerpf(1.1, 0.7, t)),
			Vector3(c.x, gy - 0.3, c.y))
		add_child(vert)
		_add_shape(body, _sphere(0.8), Vector3(c.x, gy, c.y))
	# Czaszka na przedzie, pyskiem w stronę głowy (od ogona).
	var sk := s0 - d * 5.5
	var sy := _terrain.mesh_height_at(sk.x, sk.y)
	skull = MarshProps.instance(MarshProps.fresh("skull"))
	skull.transform = Transform3D(Basis(-d3, Vector3.UP, -perp3), Vector3(sk.x, sy, sk.y))
	add_child(skull)
	_add_shape(body, _sphere(2.6), Vector3(sk.x, sy + 0.4, sk.y))


## Kapsuły wzdłuż dolnej części łuku żebra (do ok. 5 m wysokości), w przestrzeni świata.
func _rib_collision(body: StaticBody3D, basis: Basis, origin: Vector3, s: float, broken: bool) -> void:
	var th_max := PI * (0.5 if broken else 0.55)
	var pts: Array[Vector3] = []
	for i in 4:
		var th := lerpf(-0.12, th_max, i / 3.0)
		var y := -0.5 + RIB_RR * (1.0 - cos(th))
		var local := Vector3(0.6 + RIB_RR * sin(th) * 1.15, y, 0.28 * y + 0.4 * sin(th))
		pts.append(origin + basis * local)
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var cap := CapsuleShape3D.new()
		cap.radius = RIB_RADIUS * s * (1.25 if LandLook.wants_new(&"marsh") else 1.0)  # nowe żebra są grubsze
		cap.height = a.distance_to(b) + cap.radius * 2.0
		var up := (b - a).normalized()
		var x := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
		var shape := CollisionShape3D.new()
		shape.shape = cap
		shape.transform = Transform3D(Basis(x, up, x.cross(up)), (a + b) * 0.5)
		body.add_child(shape)


func _build_arena(rng: RandomNumberGenerator) -> void:
	var a := _terrain.arena
	var c := Vector2(a.x, a.y)
	var dir := (_terrain.pad_center - c).normalized()
	var body := StaticBody3D.new()
	body.name = "ArenaBody"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	# Obgryzione pnie na brzegu, głównie od strony lądowiska (tam prowadzą ślady wleczenia), ale nie na samych
	# śladach: pień w bruździe przegradzał drogę do bossa (i miejsce, gdzie ślady schodzą do błota).
	var perp := Vector2(-dir.y, dir.x)
	for k in 7:
		var ang := rng.randf_range(-1.4, 1.4) if k < 5 else rng.randf_range(1.8, 4.4)
		var dist := a.z + rng.randf_range(1.5, 7.0)
		var p := c + dir.rotated(ang) * dist
		var side := (p - c).dot(perp)
		if (p - c).dot(dir) > 0.0 and absf(side) < GROOVE_CLEAR:
			p += perp * (signf(side) if side != 0.0 else 1.0) * (GROOVE_CLEAR - absf(side))  # na skraj śladów
		var h := _terrain.mesh_height_at(p.x, p.y)
		var stump := MarshProps.instance(MarshProps.fresh("stump_a" if rng.randf() < 0.55 else "stump_b"), k % 3)
		var s := rng.randf_range(0.8, 1.25)
		stump.transform = Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * s), Vector3(p.x, h, p.y))
		add_child(stump)
		stumps.append(stump)
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.75 * s
		cyl.height = 3.0 * s
		_add_shape(body, cyl, Vector3(p.x, h + cyl.height * 0.5 - 0.5, p.y))
	# Kości ofiar przy brzegu.
	for k in 8:
		var p := c + dir.rotated(rng.randf_range(-1.2, 1.2)) * (a.z + rng.randf_range(1.0, 9.0))
		var bone := MarshProps.instance("m_bone" if LandLook.wants_new(&"marsh") else "bone_small", k % 3)
		bone.transform = Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * rng.randf_range(0.5, 0.9)),
			Vector3(p.x, _terrain.mesh_height_at(p.x, p.y), p.y))
		add_child(bone)


static func _sphere(r: float) -> SphereShape3D:
	var s := SphereShape3D.new()
	s.radius = r
	return s


static func _add_shape(body: StaticBody3D, shape: Shape3D, at: Vector3) -> void:
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = at
	body.add_child(collision)
