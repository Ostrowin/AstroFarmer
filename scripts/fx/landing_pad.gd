class_name LandingPad
extends Node3D
## Lądowisko z latarnią w nowym wyglądzie (szkic marsh_new_2_pad.jpg): pękaty kremowy krążek na trzech nogach, złoty
## pierścień i znak, wygięty maszt z turkusową kulą w złotych obręczach. Rozmiar i miejsce masztu jak w evac_beacon_painted,
## więc kolizja zostaje ta sama (krążek r = 3,3 m, wierzch na 0,2 m). Nie bierze koloru krainy: to dom farmera.
## Dwa stany: spokojne światło i szybki, mocny puls z pierścieniami w górę, gdy trwa ewakuacja.

const MAST := Vector3(-2.3, 0.18, -1.35)
const LAMP := Vector3(-2.24, 3.42, -1.35)
const CREAM := Color(0.74, 0.66, 0.5)
const CREAM_DARK := Color(0.5, 0.38, 0.28)
const GOLD := Color(0.86, 0.5, 0.1)
const HOME := Color(0.16, 0.85, 0.82)
const RINGS := 3

## Czy trwa ewakuacja: () -> bool. Ustawia wyprawa.
var evac := Callable()

var _light: OmniLight3D
var _light_base := 0.0
var _t := 0.0
var _hot := 0.0  # 0 spokój, 1 ewakuacja (płynnie)
var _rings: Array[MeshInstance3D] = []

static var _mats := {}


## Podmienia model latarni `beacon` (węzeł EvacBeacon) i zwęża jej słup światła. Węzeł nadal nazywa się "Model".
static func dress(beacon: Node3D, evac_state: Callable) -> LandingPad:
	var old := beacon.get_node_or_null("Model")
	if old:
		beacon.remove_child(old)
		old.queue_free()
	var pad := LandingPad.new()
	pad.name = "Model"
	pad.evac = evac_state
	beacon.add_child(pad)
	beacon.move_child(pad, 0)
	# słup światła dodaje Expedition trochę później
	beacon.child_entered_tree.connect(func(n: Node) -> void:
		if n is EvacBeam:
			(n as EvacBeam).slim.call_deferred())
	return pad


func _ready() -> void:
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = DetailGen.build(Shapes.new(), "landing_pad", 0, material)
	add_child(body)
	for i in RINGS:
		var ring := MeshInstance3D.new()
		ring.mesh = DetailGen.build(Shapes.new(), "landing_ring", 0, material)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.set_meta("no_outline", true)
		ring.visible = false
		add_child(ring)
		_rings.append(ring)
	_light = get_parent().get_node_or_null("BeaconLight") as OmniLight3D
	if _light:
		_light_base = _light.light_energy
		_light.position = LAMP


## Ślad krainy przy brzegu: kępa i jeden kwiat (osobne modele, krążek jest wszędzie ten sam).
func add_trim(props: Array[String]) -> void:
	for i in props.size():
		var node := MarshProps.instance(props[i])
		var a := 2.5 + 0.28 * i
		node.position = Vector3(cos(a) * 3.55, -0.05, sin(a) * 3.55)
		add_child(node)


func _process(delta: float) -> void:
	_t += delta
	var on := evac.is_valid() and bool(evac.call())
	_hot = move_toward(_hot, 1.0 if on else 0.0, delta * 2.0)
	var beat := lerpf(0.5 + 0.5 * sin(_t * 1.1), 0.5 + 0.5 * sin(_t * 7.0), _hot)
	var power := lerpf(0.9 + 0.15 * beat, 1.6 + 0.9 * beat, _hot)
	var orb := material("PadHome")
	orb.set_shader_parameter("strength_in", power)
	orb.set_shader_parameter("strength_out", power)
	if _light:
		_light.light_energy = _light_base * lerpf(0.8 + 0.2 * beat, 1.5 + 0.7 * beat, _hot)
	for i in RINGS:
		var u := fposmod(_t * 0.45 + float(i) / RINGS, 1.0)
		_rings[i].visible = _hot > 0.02
		_rings[i].position = LAMP + Vector3(0, 0.9 + u * 6.0, 0)
		_rings[i].scale = Vector3.ONE * (0.9 + u * 1.5) * _hot * minf(1.0, (1.0 - u) * 5.0) + Vector3.ONE * 0.001


static func material(part: String, _kind := "") -> ShaderMaterial:
	if _mats.has(part):
		return _mats[part]
	var m := ShaderMaterial.new()
	m.shader = MarshProps.SHADER
	m.set_shader_parameter("albedo", Color.WHITE)
	m.set_shader_parameter("roughness", 0.75)
	m.set_shader_parameter("look_land_k", 0.05)
	m.set_shader_parameter("look_through", 0.0)
	m.set_shader_parameter("look_size", 3.5)
	if part == "PadHome":
		m.set_shader_parameter("glows", true)
		m.set_shader_parameter("glow_color", HOME)
		m.set_shader_parameter("pulse", 0.0)
	_mats[part] = m
	return m


class Shapes extends DetailGen:
	const SEG := 48

	func _k_landing_pad() -> void:
		var dark := func(_t: float, _a: float, _p: Vector3) -> Color: return CREAM_DARK
		var gold := func(_t: float, _a: float, _p: Vector3) -> Color: return GOLD
		# pękaty brzeg, wierzch na wysokości kolizji
		_turn("Pad", Vector3.ZERO, [Vector2(2.3, -0.7), Vector2(3.0, -0.5), Vector2(3.26, -0.2), Vector2(3.28, 0.0), Vector2(3.14, 0.14), Vector2(2.9, 0.2), Vector2(2.7, 0.2)], CREAM_DARK, SEG)
		_turn("Pad", Vector3.ZERO, [Vector2(2.72, 0.2), Vector2(0.01, 0.2)], CREAM, SEG)
		_turn("Pad", Vector3.ZERO, [Vector2(2.84, 0.19), Vector2(2.78, 0.25), Vector2(2.55, 0.25), Vector2(2.5, 0.19)], GOLD, SEG)
		# znak lądowania: pierścień i trzy kliny
		_turn("Pad", Vector3.ZERO, [Vector2(1.63, 0.2), Vector2(1.6, 0.225), Vector2(1.27, 0.225), Vector2(1.24, 0.2)], GOLD, SEG)
		for i in 3:
			_wedge(TAU * i / 3.0 + 0.5)
		for i in 3:
			var a := TAU * i / 3.0 + 1.55
			var d := Vector3(cos(a), 0, sin(a))
			_tube_c("Pad", _smooth3(PackedVector3Array([d * 2.7 + Vector3(0, -0.1, 0), d * 3.25 + Vector3(0, 0.0, 0), d * 3.5 - Vector3(0, 0.55, 0)]), 7), [0.3, 0.36, 0.4, 0.42, 0.42, 0.38, 0.25], 12, dark)
		# maszt
		_turn("Pad", MAST, [Vector2(0.62, 0.0), Vector2(0.58, 0.13), Vector2(0.38, 0.27), Vector2(0.28, 0.5)], GOLD, 24)
		var mast := _smooth3(PackedVector3Array([MAST + Vector3(0, 0.2, 0), MAST + Vector3(-0.42, 1.0, -0.1), MAST + Vector3(-0.3, 2.0, -0.1), LAMP - Vector3(0, 0.6, 0)]), 12)
		var radii := []
		for i in mast.size():
			radii.append(lerpf(0.27, 0.18, float(i) / (mast.size() - 1)))
		_tube_c("Pad", mast, radii, 14, func(_t: float, _a: float, _p: Vector3) -> Color: return CREAM)
		# kula w klatce z trzech obręczy
		_turn("Pad", LAMP, [Vector2(0.16, -0.76), Vector2(0.42, -0.68), Vector2(0.46, -0.56), Vector2(0.3, -0.5)], GOLD, 20)
		_turn("Pad", LAMP, [Vector2(0.24, 0.62), Vector2(0.19, 0.78), Vector2(0.01, 0.96)], GOLD, 16)
		for i in 3:
			var b := Basis(Vector3.UP, PI * i / 3.0 + 0.3)
			var pts := PackedVector3Array()
			for k in 37:
				var a := TAU * k / 36.0
				pts.append(LAMP + b * Vector3(cos(a), sin(a), 0) * 0.7)
			_tube_c("Pad", pts, [0.065], 8, gold)
		var ball := []
		for k in 13:
			var a := -PI * 0.5 + PI * k / 12.0
			ball.append(Vector2(maxf(cos(a) * 0.6, 0.005), sin(a) * 0.6))
		_turn("PadHome", LAMP, ball, HOME * 0.5, 24)

	func _k_landing_ring() -> void:
		var pts := PackedVector3Array()
		for k in 41:
			var a := TAU * k / 40.0
			pts.append(Vector3(cos(a), 0, sin(a)))
		_tube_c("PadHome", pts, [0.035], 6, func(_t: float, _a: float, _p: Vector3) -> Color: return HOME)

	## Bryła obrotowa: profil idzie po zewnętrznym obrysie od dołu do góry i do osi; alfa 1 = świeci, jeśli materiał świeci.
	func _turn(part: String, at: Vector3, prof: Array, color: Color, seg: int) -> void:
		var s := _s(part)
		var start := s.verts.size()
		for i in prof.size():
			var p: Vector2 = prof[i]
			var tan := ((prof[mini(i + 1, prof.size() - 1)] as Vector2) - (prof[maxi(i - 1, 0)] as Vector2)).normalized()
			for k in seg + 1:
				var a := TAU * k / seg
				_v(s, at + Vector3(cos(a) * p.x, p.y, sin(a) * p.x), Vector3(cos(a) * tan.y, -tan.x, sin(a) * tan.y), Vector2.ZERO, Color(color, 1.0))
		_ring_indices(s, start, prof.size(), seg)

	## Klin znaku: niska, zaokrąglona płytka skierowana do środka.
	func _wedge(a: float) -> void:
		var s := _s("Pad")
		var b := Basis(Vector3.UP, a)
		var at := b * Vector3(0, 0, 0.72)
		var outline := PackedVector2Array([Vector2(-0.24, 0.34), Vector2(0.24, 0.34), Vector2(0.16, -0.34), Vector2(-0.16, -0.34)])
		var top := []
		var low := []
		for q in outline:
			top.append(_v(s, at + b * Vector3(q.x * 0.9, 0.24, q.y * 0.93), Vector3.UP, Vector2.ZERO, GOLD))
			low.append(_v(s, at + b * Vector3(q.x, 0.19, q.y), b * Vector3(q.x, 0.2, q.y), Vector2.ZERO, GOLD))
		_tri(s, top[0], top[1], top[2], Vector3.UP)
		_tri(s, top[0], top[2], top[3], Vector3.UP)
		for i in 4:
			var j := (i + 1) % 4
			_tri(s, top[i], low[i], top[j], s.normals[low[i]])
			_tri(s, top[j], low[i], low[j], s.normals[low[j]])
