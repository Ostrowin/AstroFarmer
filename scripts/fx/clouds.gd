class_name Clouds
extends MeshInstance3D
## Chmury nad otwartymi poziomami (farma, łąka, menu) i ich cienie płynące po ziemi. Tworzy je DayNight.
## Niebo: warstwa w shaderze nieba, liczona tylko tam, gdzie widać niebo. Cienie: ten węzeł, czyli jeden prostokąt na
## ekranie (cloud_shadow.gdshader), który przyciemnia wszystko naraz; niewidoczny (zerowy koszt) nocą, w burzy
## i po wyłączeniu w ustawieniach (Display.cloud_shadows). Kształt i przesunięcie są wspólne.

## Prędkość chmur (m/s).
const SPEED := 5.0
const TILE := 900.0  # CLOUD_TILE w clouds.gdshaderinc
const SHADOW_SHADER := preload("res://art/materials/cloud_shadow.gdshader")

## Wygląd: kolor od słońca, kolor spodu, rozciągnięcie, próg, opal (tęczowe brzegi), poszarpanie.
const STYLES := {
	&"puffy": {"lit": Color(1.0, 0.94, 0.88), "shade": Color(0.5, 0.5, 0.84), "stretch": Vector2(1, 1), "cut": 0.56, "opal": 0.0, "wisp": 0.34},
	&"opal": {"lit": Color(0.98, 0.95, 0.96), "shade": Color(0.4, 0.56, 0.86), "stretch": Vector2(1.0, 1.35), "cut": 0.56, "opal": 1.0, "wisp": 0.3},
	&"ribbons": {"lit": Color(1.0, 0.88, 0.88), "shade": Color(0.58, 0.4, 0.8), "stretch": Vector2(0.8, 2.0), "cut": 0.55, "opal": 0.35, "wisp": 0.5},
}

static var _noise: NoiseTexture2D

## Wyłącznik chmur i cieni naraz (porównania w testach).
var enabled := true
var style := &"ribbons"
var offset := Vector2(0.13, 0.37)

var _sky: ShaderMaterial
var _mat: ShaderMaterial


static func noise() -> NoiseTexture2D:
	if _noise == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.seed = 11
		n.frequency = 0.011
		n.fractal_octaves = 4
		n.fractal_gain = 0.42
		_noise = NoiseTexture2D.new()
		_noise.width = 512
		_noise.height = 512
		_noise.seamless = true
		_noise.generate_mipmaps = true
		_noise.noise = n
	return _noise


func setup(sky: ShaderMaterial) -> void:
	name = "Clouds"
	_sky = sky
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	mesh = quad
	_mat = ShaderMaterial.new()
	_mat.shader = SHADOW_SHADER
	# Pierwszy wśród przezroczystych: mgły, woda, szkło i napisy rysują się już na gotowym cieniu.
	_mat.render_priority = Material.RENDER_PRIORITY_MIN
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -50000.0, Vector3.ONE * 100000.0)
	for m: ShaderMaterial in [_sky, _mat]:
		m.set_shader_parameter("cloud_tex", noise())
	set_style(style)


func set_style(key: StringName) -> void:
	style = key
	var s: Dictionary = STYLES[key]
	for m: ShaderMaterial in [_sky, _mat]:
		m.set_shader_parameter("cloud_stretch", s["stretch"])
	_sky.set_shader_parameter("cloud_opal", s["opal"])
	_sky.set_shader_parameter("cloud_wisp", s["wisp"])


func _process(delta: float) -> void:
	offset += ShaderGlobals.wind_dir * STYLES[style]["stretch"] * SPEED / TILE * delta


## Co klatkę z DayNight.apply(). `amount`: 0 = poziom bez chmur; `storm`: 0..1 zła pogoda (więcej chmur, bez osobnych
## cieni); `light_dir`: w stronę słońca albo księżyca; `light`: kolor słońca.
func apply(amount: float, night: float, storm: float, light_dir: Vector3, light: Color, horizon: Color, fog: float) -> void:
	amount *= float(enabled)
	_sky.set_shader_parameter("clouds", amount)
	if amount <= 0.0:
		visible = false
		return
	var s: Dictionary = STYLES[style]
	var cut: float = s["cut"] - storm * 0.16
	var hor := Vector3(horizon.r, horizon.g, horizon.b)
	# W dzień kolory stylu zabarwione słońcem, w nocy ledwo widoczne sylwetki na tle gwiazd.
	var sun := light.srgb_to_linear()
	var lit: Color = (s["lit"] as Color).srgb_to_linear() * Color(1, 1, 1).lerp(sun, 0.3)
	var under: Color = (s["shade"] as Color).srgb_to_linear()
	var k := (1.0 - night) * (1.0 - storm * 0.5)
	var moon := Vector3(0.012, 0.014, 0.03) * night
	_sky.set_shader_parameter("cloud_lit", Vector3(lit.r, lit.g, lit.b) * 0.8 * k + moon)
	_sky.set_shader_parameter("cloud_shade", (Vector3(under.r, under.g, under.b) * 0.75 + hor * 0.25) * k + moon * 0.25)
	var shadow := amount * (1.0 - night) * (1.0 - storm) * smoothstep(0.12, 0.4, light_dir.y)
	for m: ShaderMaterial in [_sky, _mat]:
		m.set_shader_parameter("cloud_offset", offset)
		m.set_shader_parameter("cloud_cut", cut)
	visible = Display.cloud_shadows and shadow > 0.01
	if visible:
		_mat.set_shader_parameter("sun_dir", light_dir)
		_mat.set_shader_parameter("strength", shadow)
		_mat.set_shader_parameter("fog", fog)
