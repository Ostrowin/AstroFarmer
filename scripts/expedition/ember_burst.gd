class_name EmberBurst
extends HeatSource
## Rzucony Thermal Pepper (druga ręka, PPM): wybuch żaru w promieniu 3 m. Stworzenia w zasięgu dostają `ember(from)`
## (Cagefrond od razu się otwiera, kocury uciekają, lodowy pancerz Hoarfrost pęka) albo zwykłe obrażenia; potem żar
## tli się kilka sekund na ziemi i grzeje (źródło ciepła jak Heater Bloom).

const BLAST_RADIUS := 3.0
const DAMAGE := 6.0
const LINGER := 5.0

var _t := 0.0
var _light: OmniLight3D
var _embers: Array[MeshInstance3D] = []


func _init() -> void:
	scan_id = &"thermal_pepper"
	scan_name = "Thermal Pepper"
	radius = 2.5
	heat = Warmth.HEAT_VENT
	aim_height = 0.2


func _ready() -> void:
	super()
	collision_layer = 0  # tylko żar: nie zasłania celowania
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.5, 0.18)
	_light.light_energy = 6.0
	_light.omni_range = 7.0
	_light.position.y = 0.6
	add_child(_light)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.45, 0.15)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.35, 0.08)
	mat.emission_energy_multiplier = 4.0
	var mesh := SphereMesh.new()
	mesh.radius = 0.06
	mesh.height = 0.08
	mesh.radial_segments = 6
	mesh.rings = 3
	for i in 14:
		var e := MeshInstance3D.new()
		e.mesh = mesh
		e.material_override = mat
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := randf() * TAU
		var d := sqrt(randf()) * 1.6
		e.position = Vector3(cos(a) * d, 0.04, sin(a) * d)
		e.scale = Vector3.ONE * randf_range(0.6, 1.6)
		add_child(e)
		_embers.append(e)
	_explode.call_deferred()  # pozycję ustawia rzucający już po dodaniu do sceny


func _explode() -> void:
	Effects.burst(get_parent(), global_position + Vector3(0, 0.4, 0), Color(1.0, 0.45, 0.12), 36)
	Effects.burst(get_parent(), global_position + Vector3(0, 0.8, 0), Color(1.0, 0.8, 0.3), 18)
	Sfx.play(&"boom", global_position)
	get_tree().call_group(&"peaks_noise", &"noise", global_position, AvalancheSlope.BLAST_TENSION)  # Szczyty II: lawiny
	_blast()


## Żar dosięga stworzeń w promieniu: reagują po swojemu (`ember`) albo dostają obrażenia.
func _blast() -> void:
	for node in get_tree().get_nodes_in_group("forest_creature"):
		var c := node as Node3D
		if c == null or c.global_position.distance_to(global_position) > BLAST_RADIUS + 0.5:
			continue
		if c.has_method("ember"):
			c.call("ember", global_position)
		elif c.has_method("take_hit"):
			c.call("take_hit", DAMAGE, global_position)
	GameState.learn(&"thermal_pepper", "throw")


func _process(delta: float) -> void:
	_t += delta
	var k := clampf(_t / LINGER, 0.0, 1.0)
	_light.light_energy = lerpf(6.0, 0.0, k) * (0.85 + 0.15 * sin(_t * 23.0))
	for e in _embers:
		e.scale = e.scale.move_toward(Vector3.ZERO, delta * 0.25)
	if _t >= LINGER:
		queue_free()


func warms(p: Vector3) -> bool:
	return _t < LINGER * 0.8 and super.warms(p)
