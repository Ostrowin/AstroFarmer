class_name WaterEmergence
extends Node3D
## Wynurzenie z wody (Bagna Mgieł, odpowiednik kokonu z grzybni w lesie): na tafli zaczynają pękać
## bąble, rozchodzą się kręgi, coraz szybciej; po `hatch_time` plusk i rozbryzg, a reżyser wypuszcza
## stworzenia (sygnał `hatched`). Słychać to z kierunku, więc gracz może się odwrócić.
## Węzeł stoi na poziomie wody (y = MarshTerrain.WATER_Y) albo na kępie (wtedy kręgi są w błocie).

signal hatched(emergence: WaterEmergence)

const RING_COUNT := 4
const BUBBLES := 14

@export var hatch_time := 1.5
## Promień miejsca wynurzenia (większe stworzenia = szerzej).
@export var radius := 1.3

var done := false

var _t := 0.0
var _rings: Array[MeshInstance3D] = []
var _bubbles: Array[MeshInstance3D] = []
var _ring_mat: StandardMaterial3D
var _bubble_mat: StandardMaterial3D


func _ready() -> void:
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.albedo_color = Color(0.85, 0.9, 0.82, 0.0)
	_ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var torus := TorusMesh.new()
	torus.inner_radius = 0.92
	torus.outer_radius = 1.0
	torus.rings = 32
	torus.ring_segments = 3
	for i in RING_COUNT:
		var ring := MeshInstance3D.new()
		ring.mesh = torus
		ring.material_override = _ring_mat
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.scale = Vector3(0.01, 0.02, 0.01)
		ring.position.y = 0.03
		add_child(ring)
		_rings.append(ring)
	_bubble_mat = StandardMaterial3D.new()
	_bubble_mat.albedo_color = Color(0.55, 0.6, 0.5)
	_bubble_mat.roughness = 0.05
	_bubble_mat.metallic_specular = 1.0
	var bubble := SphereMesh.new()
	bubble.radius = 0.07
	bubble.height = 0.1
	bubble.radial_segments = 8
	bubble.rings = 4
	for i in BUBBLES:
		var b := MeshInstance3D.new()
		b.mesh = bubble
		b.material_override = _bubble_mat
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.visible = false
		add_child(b)
		_bubbles.append(b)
	Sfx.play(&"fill", global_position)  # zastępczo: bulgot (zamówione w Muzyka_zamowienia.md)


func _process(delta: float) -> void:
	_t += delta
	var k := clampf(_t / hatch_time, 0.0, 1.0)
	# Kręgi: rozchodzą się jeden po drugim, coraz częściej i szerzej; po wynurzeniu bledną.
	var fade := 1.0 if not done else clampf(1.0 - (_t - hatch_time) / 1.2, 0.0, 1.0)
	_ring_mat.albedo_color.a = 0.55 * fade * (0.4 + 0.6 * k)
	var speed := lerpf(0.8, 2.2, k)
	for i in RING_COUNT:
		var phase := fmod(_t * speed + float(i) / RING_COUNT, 1.0)
		var r := radius * (0.2 + phase * (0.9 + 0.6 * k))
		_rings[i].scale = Vector3(r, 0.02, r)
	# Bąble: pękają w losowych miejscach w kręgu (gęściej pod koniec).
	for b in _bubbles:
		if not b.visible:
			if not done and randf() < delta * lerpf(3.0, 14.0, k):
				var a := randf() * TAU
				var d := sqrt(randf()) * radius * 0.8
				b.position = Vector3(cos(a) * d, 0.0, sin(a) * d)
				b.scale = Vector3.ONE * randf_range(0.6, 1.4)
				b.visible = true
		else:
			b.scale *= 1.0 + delta * 2.5
			b.position.y += delta * 0.15
			if b.scale.x > 1.9 or done:
				b.visible = false
	if not done and _t >= hatch_time:
		_burst()
	elif done and fade <= 0.0:
		queue_free()


func _burst() -> void:
	done = true
	Sfx.play(&"water", global_position)  # zastępczo: plusk
	Effects.burst(get_parent(), global_position + Vector3(0, 0.15, 0), Color(0.7, 0.8, 0.72), 30)
	hatched.emit(self)
