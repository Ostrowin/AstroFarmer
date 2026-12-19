class_name FallingSerac
extends StaticBody3D
## Serak (etap 3 Mroźnych Szczytów): wysoki, kanciasty blok lodu. Stoi jako osłona, a po przesunięciu lodowca się
## przewraca: 1,5 s przechyla się i trzeszczy, na lodzie rośnie cień z błękitną obwódką tam, gdzie upadnie (25 obrażeń).
## Przewrócony zostaje do końca wyprawy jako przeszkoda i osłona.

signal fallen(serac: FallingSerac)

enum State { STAND, TELL, FALL, DOWN }

const TELL := 1.5
const FALL := 0.5
const DAMAGE := 25.0
const HEIGHTS: Array[float] = [6.5, 5.0, 5.6]
const RADII: Array[float] = [1.5, 1.25, 1.65]

var kind := 0
var ground: Callable
var state := State.STAND
## Ile przelotów Hjaltara go skruszyło (arena).
var wear := 0

var _model: Node3D
var _shape: CollisionShape3D
var _t := 0.0
var _dir := Vector3.FORWARD
var _tell: Node3D
var _base: Basis
var _scale := 1.0


func _ready() -> void:
	add_to_group("serac")
	collision_layer = 1
	collision_mask = 0
	var all := PeaksProps.instance("serac3")
	_model = all.find_child("Serac%d" % kind, true, false) as Node3D
	_model.owner = null
	_model.get_parent().remove_child(_model)
	all.free()
	_model.transform = Transform3D.IDENTITY
	add_child(_model)
	var box := BoxShape3D.new()
	box.size = Vector3(RADII[kind] * 1.7, height(), RADII[kind] * 1.5)
	_shape = CollisionShape3D.new()
	_shape.shape = box
	_shape.position.y = height() * 0.46
	add_child(_shape)
	_base = Basis(Vector3.UP, rotation.y)


func height() -> float:
	return HEIGHTS[kind]


func get_scan_info() -> Dictionary:
	return {"id": &"serac", "name": "Serac"}


## Przewraca się w stronę punktu `toward` (gracz), jeśli jest blisko, inaczej w losową stronę.
func topple(toward: Vector3) -> void:
	if state != State.STAND:
		return
	state = State.TELL
	_t = 0.0
	_base = global_basis
	var v := toward - global_position
	v.y = 0.0
	if v.length() < 1.0 or v.length() > 14.0:
		var a := randf() * TAU
		v = Vector3(cos(a), 0, sin(a))
	_dir = v.normalized()
	_tell = _build_tell()
	GameState.learn(&"serac", "see")


## Miejsce upadku: pas od podstawy w stronę `_dir`.
func hits(p: Vector3) -> bool:
	var v := p - global_position
	var along := Vector3(v.x, 0, v.z).dot(_dir)
	var side := absf(Vector3(v.x, 0, v.z).dot(Vector3.UP.cross(_dir)))
	return along > -0.5 and along < height() + 0.4 and side < RADII[kind] + 0.3 and absf(v.y) < 4.0


func _build_tell() -> Node3D:
	var root := Node3D.new()
	root.top_level = true
	add_child(root)
	var side := Vector3.UP.cross(_dir)
	var w := RADII[kind] + 0.2
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 8
	var at := func(i: int, sd: float) -> Vector3:
		var p := global_position + _dir * (0.8 + (height() - 0.4) * i / rows) + side * sd * w
		return Vector3(p.x, _ground(p.x, p.z) + 0.07, p.z)
	for i in rows:
		for q: Array in [[i, -1.0], [i, 1.0], [i + 1, -1.0], [i, 1.0], [i + 1, 1.0], [i + 1, -1.0]]:
			st.add_vertex(at.call(q[0], q[1]))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.06, 0.12, 0.24, 0.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	root.set_meta("mat", m)
	for sd: float in [-1.0, 1.0]:  # błękitna obwódka
		for i in rows:
			var a: Vector3 = at.call(i, sd)
			var b: Vector3 = at.call(i + 1, sd)
			root.add_child(_bar(a, b))
	root.add_child(_bar(at.call(rows, -1.0), at.call(rows, 1.0)))
	return root


func _bar(a: Vector3, b: Vector3) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = Vector3(0.1, 0.06, a.distance_to(b))
	var mi := MeshInstance3D.new()
	mi.mesh = box
	mi.material_override = PeaksProps.material("PkGlowIce")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var f := (b - a).normalized()
	mi.transform = Transform3D(Basis.looking_at(f, Vector3.UP if absf(f.y) < 0.95 else Vector3.RIGHT), (a + b) * 0.5)
	return mi


## Rozpada się (arena Hjaltara: po trzech przelotach albo gdy płyta pęka).
func crumble() -> void:
	for k in 4:
		Effects.burst(get_parent(), global_position + Vector3(0, 1.0 + k * 1.2, 0), Color(0.78, 0.92, 1.0), 24)
	Sfx.play(&"boom", global_position, 0.1)
	queue_free()


func _ground(x: float, z: float) -> float:
	return float(ground.call(x, z)) if ground.is_valid() else global_position.y


func _physics_process(delta: float) -> void:
	if state == State.STAND or state == State.DOWN:
		return
	_t += delta
	var axis := Vector3.UP.cross(_dir).normalized()
	if state == State.TELL:
		var k := _t / TELL
		(_tell.get_meta("mat") as StandardMaterial3D).albedo_color.a = 0.6 * k
		_model.global_basis = Basis(axis, 0.16 * k * k + sin(_t * 40.0) * 0.008) * _base
		if fmod(_t, 0.4) < delta:
			Sfx.play(&"snap", global_position, 0.3)
		if k >= 1.0:
			state = State.FALL
			_t = 0.0
		return
	var f := minf(1.0, _t / FALL)
	# Leży wzdłuż zbocza: kąt do punktu, w którym upada wierzchołek.
	var tip := global_position + _dir * height()
	var slope := atan2(_ground(tip.x, tip.z) - global_position.y, height())
	_model.global_basis = Basis(axis, lerpf(0.16, PI * 0.5 - slope - 0.06, f * f)) * _base
	if f >= 1.0:
		_land(axis)


func _land(_axis: Vector3) -> void:
	state = State.DOWN
	_tell.queue_free()
	_shape.global_transform = Transform3D(_model.global_basis, global_position + _model.global_basis.y.normalized() * height() * 0.46 + Vector3(0, 0.6, 0))
	_model.position.y += 0.6
	for k in 5:
		Effects.burst(get_parent(), global_position + _dir * (1.0 + k * height() / 5.0) + Vector3(0, 0.5, 0), Color(0.75, 0.9, 1.0), 18)
	Sfx.play(&"boom", global_position)
	var player := get_tree().get_first_node_in_group("player") as Player
	if player and hits(player.global_position):
		player.take_damage(DAMAGE, global_position)
		player.knockback(global_position, 9.0)
		GameState.learn(&"serac", "hit")
	for n in get_tree().get_nodes_in_group("forest_creature"):
		var c := n as ForestCreature
		if c and not c.dead and c.max_health < 300.0 and hits(c.global_position):
			c.take_hit(60.0, global_position)
	fallen.emit(self)
