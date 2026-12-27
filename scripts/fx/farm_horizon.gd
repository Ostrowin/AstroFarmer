class_name FarmHorizon
extends Node3D
## Góry w tle farmy w nowym wyglądzie (docs/Farma_nowy_styl_plan.md, krok 8): muszla za bramą, skalne wieże i fioletowa kopuła.
## Układ jest stały, taki sam w każdym świecie. Tworzy je FarmLook; stare góry (MountainRange) zostają pod przełącznikiem.
## Siatki zapisuje tools/farm_models/build.gd z tools/farm_models/horizon.gd.

const LIBRARY := "res://art/models/nature/farm_horizon.scn"
const SHADER := preload("res://art/materials/land_mountain.gdshader")
const VARIANTS := {"tower": 3, "shell": 1, "dome": 1}
## Kolory części: [ciemny, jasny]: wieże, muszla, kopuła, a na końcu blady mech.
const COLORS := [["6a4ea0", "d0a0e0"], ["8468cc", "ecd0f2"], ["5428b8", "a860f8"], [], [], ["7cc8b8", "c4f0dc"]]
## Kierunek od domu w stopniach (0 = północ, za bramą; 90 = wschód), odległość, rodzaj, wariant, skala, obrót przodu.
const PLACES := [
	[9.0, 345.0, "shell", 0, 1.0, 0.12], [37.0, 300.0, "dome", 0, 1.0, 0.0],
	[-27.0, 330.0, "tower", 0, 1.05, 0.4], [-39.0, 400.0, "tower", 2, 1.1, 1.0], [61.0, 375.0, "tower", 1, 1.05, 2.0],
	[98.0, 325.0, "tower", 2, 0.8, 0.0], [110.0, 400.0, "tower", 0, 1.2, 2.2],
	[163.0, 345.0, "tower", 1, 0.85, 1.0], [205.0, 355.0, "shell", 0, 0.72, -0.2],
	[243.0, 330.0, "tower", 0, 0.8, 1.3], [255.0, 405.0, "tower", 2, 1.25, 0.2], [297.0, 370.0, "tower", 1, 0.9, 0.7],
]

var _mats: Array[ShaderMaterial] = []
var _env: Environment
var _fog := -Vector3.ONE


## `env`: środowisko sceny, z niego góry biorą kolor mgły.
func build(terrain: TerrainRing, env: Environment) -> void:
	_env = env
	var rock := _material({"lift": 0.3, "fog_far": 700.0})
	# Muszla jest bledsza i głębiej we mgle: ma być spokojnym tłem dla bramy.
	var shell := _material({"lift": 0.42, "fog_far": 760.0, "foot": 52.0, "spots": 70.0})
	var library := (load(LIBRARY) as PackedScene).instantiate()
	for e: Array in PLACES:
		var at := spot(e)
		var mi := MeshInstance3D.new()
		mi.name = "%s%d" % [(e[2] as String).capitalize(), get_child_count()]
		mi.mesh = (library.get_node("%s%d" % [e[2], e[3]]) as MeshInstance3D).mesh
		mi.material_override = shell if e[2] == "shell" else rock
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(at.x, terrain.height_at(at.x, at.y) + (34.0 * float(e[4]) if e[2] == "shell" else -4.0), at.y)
		mi.rotation.y = atan2(-at.x, -at.y) + float(e[5])
		mi.scale = Vector3.ONE * float(e[4])
		add_child(mi)
	library.free()


## Miejsce góry na mapie (x, z).
static func spot(e: Array) -> Vector2:
	return Vector2(sin(deg_to_rad(e[0])), -cos(deg_to_rad(e[0]))) * float(e[1])


## Góry liczą mgłę same, więc co klatkę biorą jej kolor ze środowiska (dzień, zmierzch, noc).
func _process(_delta: float) -> void:
	var c := _env.fog_light_color.srgb_to_linear() * _env.fog_light_energy
	var fog := Vector3(c.r, c.g, c.b)
	if not fog.is_equal_approx(_fog):
		_fog = fog
		for m in _mats:
			m.set_shader_parameter("fog_color", fog)


func _material(values: Dictionary) -> ShaderMaterial:
	var m := LandFlora.material("mountain", COLORS)
	m.shader = SHADER
	for key: String in values:
		m.set_shader_parameter(key, values[key])
	_mats.append(m)
	return m
