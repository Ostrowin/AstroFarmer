class_name FrozenArk
extends Node3D
## Arka w Lodowcu (etap 3 Mroźnych Szczytów, szkice peaks_stage3_5c_ark, 5d_corridor, 5e_reactor): wielki statek wbity
## dziobem w lód przy boku lodowca. Węzeł stoi w wyrwie (na placu), dziób +Z, wyrwa po stronie -X. Wnętrze nie mieści się
## w kadłubie, więc leży osobno pod mapą (INSIDE_Y), a wejście w wyrwę przenosi gracza (enter / leave, ekran na chwilę
## ciemnieje). W środku: korytarz-pierścień, dwie komory z pustymi kapsułami, sala reaktorów (+5 ciepła/s w promieniu 5 m)
## i mostek. Liczby układu jak w tools/blender/peaks_models3.py; punkt szkicu (x, y) to w grze (y, 0, x).

signal entered
signal left
signal vented(reactor: int)

const INSIDE_Y := -80.0
const RING := 12.0
const RING_HALF := 2.0
## Sale: środek (lokalnie we wnętrzu), promień, kąt drzwi na pierścieniu (0 = +Z, rośnie ku +X), strona ściany.
const REACTOR_ROOM := Vector3(27.0, 0, 0)
const BRIDGE := Vector3(-23.0, 0, 0)
const PODS_OUT := Vector3(0, 0, 22.5)
const PODS_IN := Vector3.ZERO
const ROOMS := [
	{"c": REACTOR_ROOM, "r": 9.0, "door": 90.0, "out": true},
	{"c": BRIDGE, "r": 6.0, "door": 270.0, "out": true},
	{"c": PODS_OUT, "r": 5.5, "door": 0.0, "out": true},
	{"c": PODS_IN, "r": 6.3, "door": 315.0, "out": false},
]
const REACTORS: Array[Vector3] = [Vector3(28.5, 0, -3.8), Vector3(28.5, 0, 3.8)]
const ENTRY := Vector3(0, 0.1, -18.0)
const EXIT_Z := -20.0
const HEAT := 5.0
const HEAT_RADIUS := 5.0
## Zimny metal, ale bez wiatru.
const CHILL := 0.5
const VENT_TIME := 2.0
const VENT_GAP := 8.0
const VENT_RADIUS := 4.0
const BREACH_RADIUS := 2.2

var inside := false
var interior: Node3D
var heat: Array[HeatSource] = []
var blackout := 0.0

var _t := 0.0
var _lamps: Array[OmniLight3D] = []
var _base: Array[float] = []
var _vent_left: Array[float] = [0.0, 0.0]
var _vent_steam: Array[GPUParticles3D] = []


func _ready() -> void:
	add_to_group("frozen_ark")
	_build_hull()
	_build_inside()


func get_scan_info() -> Dictionary:
	return {"id": &"frozen_ark", "name": "Frozen Ark"}


# --- Z zewnątrz -------------------------------------------------------------------

func _build_hull() -> void:
	var hull := PeaksProps.instance("ark_hull")
	hull.name = "Hull"
	add_child(hull)
	var mesh := hull.find_child("Hull", true, false) as MeshInstance3D
	if mesh:
		var faces := mesh.mesh.get_faces()
		# Wyrwa jest otwarta: bez trójkątów kadłuba wokół niej.
		var open := PackedVector3Array()
		for i in range(0, faces.size(), 3):
			var c := (faces[i] + faces[i + 1] + faces[i + 2]) / 3.0
			if c.distance_to(Vector3(0, 2.0, 0)) > 3.4:
				open.append_array(PackedVector3Array([faces[i], faces[i + 1], faces[i + 2]]))
		var body := GlacierIce.body_for(open)
		body.remove_from_group("terrain")
		body.set_script(preload("res://scripts/expedition/ark_body.gd"))
		hull.add_child(body)
	# Otwór wyrwy: ciemność z ciepłym blaskiem w głębi (za nią jest już przeniesienie do środka).
	var dark := MeshInstance3D.new()
	dark.name = "BreachDark"
	var quad := QuadMesh.new()
	quad.size = Vector2(6.4, 6.0)
	dark.mesh = quad
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.55)
	tex.fill_to = Vector2(0.98, 0.55)
	var gr := Gradient.new()
	gr.set_color(0, Color(0.85, 0.4, 0.14))
	gr.add_point(0.35, Color(0.3, 0.12, 0.05))
	gr.add_point(0.7, Color(0.03, 0.025, 0.03))
	gr.add_point(0.96, Color(0.02, 0.02, 0.025))
	gr.set_color(gr.get_point_count() - 1, Color(0, 0, 0, 0))
	tex.gradient = gr
	dm.albedo_texture = tex
	dark.material_override = dm
	dark.position = Vector3(-0.75, 2.4, 0)
	dark.rotation.y = -PI * 0.5
	dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dark)
	var glow := OmniLight3D.new()
	glow.name = "BreachLight"
	glow.light_color = Color(1.0, 0.55, 0.25)
	glow.light_energy = 2.4
	glow.omni_range = 11.0
	glow.position = Vector3(-1.8, 2.2, 0)
	add_child(glow)
	var steam := PeaksProps.steam(1.6, 14, 2.4, Vector2.ZERO, 0.5)
	steam.position = Vector3(-1.5, 1.0, 0)
	add_child(steam)


## Czy gracz wchodzi w wyrwę (z zewnątrz).
func at_breach(p: Vector3) -> bool:
	var q := to_local(p)
	return Vector2(q.x, q.z).length() < BREACH_RADIUS and absf(q.y) < 3.5


## Miejsce przed wyrwą, na które wychodzi się z Arki.
func outside_point() -> Vector3:
	return global_transform * Vector3(-5.0, 0.6, 0)


# --- W środku ---------------------------------------------------------------------

func _build_inside() -> void:
	interior = Node3D.new()
	interior.name = "Inside"
	interior.top_level = true
	add_child(interior)
	interior.global_transform = Transform3D(Basis.IDENTITY, Vector3(global_position.x, INSIDE_Y, global_position.z))
	var model := PeaksProps.instance("ark_inside")
	interior.add_child(model)
	for n: Node in model.find_children("*", "MeshInstance3D", true, false):
		n.set_meta("no_outline", true)
	var shell := model.find_child("Shell", true, false) as MeshInstance3D
	if shell:
		var body := GlacierIce.body_for(shell.mesh.get_faces())
		body.remove_from_group("terrain")
		interior.add_child(body)
	for c: Vector3 in [PODS_OUT, PODS_IN]:
		var skip := 180.0 if c == PODS_OUT else 315.0
		for k in range(1, 10):
			_column(c + ring_point(skip + 36.0 * k, 5.5 - 0.75 if c == PODS_OUT else 6.3 - 0.75), 0.7, 2.6)
	for i in REACTORS.size():
		var body := _column(REACTORS[i], 1.45, 5.6)
		body.add_to_group("reactor")
		body.set_meta("reactor", i)
		var src := HeatSource.new()
		src.scan_id = &"frozen_ark"
		src.scan_name = "Reactor"
		src.radius = HEAT_RADIUS
		src.heat = HEAT
		src.aim_height = 6.4
		src.position = REACTORS[i]
		interior.add_child(src)
		heat.append(src)
		_lamp(REACTORS[i] + Vector3(0, 3.0, 0), Color(1.0, 0.5, 0.2), 4.5, 13.0)
		var st := PeaksProps.steam(1.6, 40, 2.4, Vector2.ZERO, 3.0)
		st.lifetime = 1.6
		st.preprocess = 0.0
		st.emitting = false
		st.position = REACTORS[i] + Vector3(0, 0.6, 0)
		interior.add_child(st)
		_vent_steam.append(st)
	for k in 6:  # pierścień
		_lamp(ring_point(30.0 + 60.0 * k, RING) + Vector3(0, 2.9, 0), Color(0.5, 0.9, 1.0), 1.5 if k != 2 else 0.7, 8.5)
	_lamp(REACTOR_ROOM + Vector3(-4.0, 5.4, 0), Color(0.5, 0.85, 1.0), 1.8, 14.0)
	_lamp(BRIDGE + Vector3(0, 3.6, 0), Color(0.5, 0.9, 1.0), 1.8, 9.0)
	_lamp(PODS_OUT + Vector3(0, 3.4, 0), Color(0.5, 0.85, 1.0), 1.2, 8.0)
	_lamp(PODS_IN + Vector3(0, 3.8, 0), Color(0.5, 0.85, 1.0), 1.2, 9.0)
	_lamp(Vector3(0, 1.9, -19.0), Color(0.8, 0.93, 1.0), 2.4, 7.0)
	# Mgła przy podłodze.
	for c: Vector3 in [ring_point(60, RING), ring_point(200, RING), ring_point(310, RING), PODS_IN, BRIDGE]:
		var mist := PeaksProps.steam(3.0, 10, 3.2, Vector2.ZERO, 0.05)
		mist.position = c + Vector3(0, 0.25, 0)
		interior.add_child(mist)


func _column(at: Vector3, r: float, h: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = h
	var cs := CollisionShape3D.new()
	cs.shape = cyl
	cs.position.y = h * 0.5
	body.add_child(cs)
	interior.add_child(body)
	body.position = at
	return body


func _lamp(at: Vector3, color: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.shadow_enabled = false
	interior.add_child(l)
	l.position = at
	_lamps.append(l)
	_base.append(energy * 1.6)


## Punkt na okręgu (kąt jak w szkicu: 0 = +Z gry, rośnie ku +X).
static func ring_point(deg: float, r: float) -> Vector3:
	var a := deg_to_rad(deg)
	return Vector3(sin(a) * r, 0, cos(a) * r)


func to_inside(p: Vector3) -> Vector3:
	return p - interior.global_position


func from_inside(p: Vector3) -> Vector3:
	return p + interior.global_position


func contains(p: Vector3) -> bool:
	return absf(p.y - INSIDE_Y) < 20.0


## Sala, w której jest punkt (lokalny): indeks w ROOMS, -1 = pierścień albo łącznik.
static func room_of(q: Vector3) -> int:
	for i in ROOMS.size():
		var c: Vector3 = ROOMS[i]["c"]
		if Vector2(q.x - c.x, q.z - c.z).length() < float(ROOMS[i]["r"]):
			return i
	return -1


## Dokąd iść z `from` do `to` (lokalnie): przez drzwi sal i wzdłuż pierścienia, prosto, gdy nic nie zasłania.
static func steer(from: Vector3, to: Vector3) -> Vector3:
	var a := room_of(from)
	var b := room_of(to)
	if a == b and a >= 0:
		return to
	if a >= 0:  # najpierw przez drzwi
		return ring_point(ROOMS[a]["door"], RING)
	var goal := to
	if b >= 0:
		goal = ring_point(ROOMS[b]["door"], RING)
		if from.distance_to(goal) < 2.4 or _in_connector(from, b):
			return ROOMS[b]["c"] if b != 0 else REACTOR_ROOM - Vector3(5.0, 0, 0)
	if absf(Vector2(from.x, from.z).length() - RING) > RING_HALF + 0.4 and b < 0 and Vector2(to.x, to.z).length() < RING + RING_HALF + 0.5:
		return ring_point(rad_to_deg(atan2(from.x, from.z)), RING)
	var fa := atan2(from.x, from.z)
	var ga := atan2(goal.x, goal.z)
	var d := angle_difference(fa, ga)
	if absf(d) < 0.35:
		return goal
	return ring_point(rad_to_deg(fa + signf(d) * 0.3), RING)


static func _in_connector(p: Vector3, room: int) -> bool:
	var door := ring_point(ROOMS[room]["door"], 1.0)
	var along := p.dot(door)
	var side := (p - door * along).length()
	var r := Vector2(p.x, p.z).length()
	return side < 1.7 and along > 0.0 and (r > RING + RING_HALF - 0.6 if ROOMS[room]["out"] else r < RING - RING_HALF + 0.6)


func enter() -> void:
	inside = true
	entered.emit()


func leave() -> void:
	inside = false
	left.emit()


## Strzał w wentyl reaktora: para bucha na 2 s. Zwraca true, jeśli zadziałał.
func vent(i: int) -> bool:
	if _vent_left[i] > 0.0:
		return false
	_vent_left[i] = VENT_GAP
	_vent_steam[i].restart()
	_vent_steam[i].emitting = true
	Sfx.play(&"water", from_inside(REACTORS[i]), 0.1)
	get_tree().create_timer(VENT_TIME).timeout.connect(func() -> void: _vent_steam[i].emitting = false)
	vented.emit(i)
	return true


func _process(delta: float) -> void:
	_t += delta
	for i in _vent_left.size():
		_vent_left[i] = maxf(0.0, _vent_left[i] - delta)
	if not inside:
		return
	blackout = maxf(0.0, blackout - delta)
	for i in _lamps.size():
		var e := _base[i]
		if i == 4 or i == 9:  # dwie lampy mrugają
			e *= 0.15 if sin(_t * 9.0 + sin(_t * 2.3) * 4.0) > 0.55 else 1.0
		_lamps[i].light_energy = e * (0.04 if blackout > 0.0 else 1.0) * (1.0 + 0.05 * sin(_t * 1.7 + i))
