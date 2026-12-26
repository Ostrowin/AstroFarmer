class_name DayNight
extends Node
## Pora doby: pcha zegar GameState i co klatkę ustawia niebo, słońce/księżyc,
## mgłę i światło otoczenia. Dzień każdej sceny bierze się ze sceny i przechodzi przez
## gradację „bajka” (ColorGrade: nasycone niebo, kolorowe cienie, LUT, winieta);
## świt, zmierzch i noc są wspólne i bez gradacji. Pogoda wyprawy (burza) i mgła poziomu 2
## nakładają się na porę doby.

const SKY_SHADER := """
shader_type sky;
uniform vec3 top_color = vec3(0.3, 0.5, 0.9);
uniform vec3 horizon_color = vec3(0.9, 0.7, 0.8);
uniform vec3 ground_color = vec3(0.2, 0.16, 0.3);
uniform float stars = 0.0;
// 0 = stary gradient (horyzont sięga wysoko), 1 = gradacja dnia: wąskie jasne pasmo przy horyzoncie,
// nad nim jasny błękit, wyżej kolor góry (bez szarej lawendy z mieszania barw dopełniających).
uniform float sky_shape = 0.0;
uniform float sun_disc = 1.0;
uniform vec3 sun_color = vec3(1.0, 0.95, 0.85);
uniform vec3 moon_dir = vec3(0.35, 0.5, -0.8);
uniform vec3 moon2_dir = vec3(-0.6, 0.3, -0.7);
// Zorza (Mroźne Szczyty): falista wstęga w poprzek nieba z jasnym dolnym brzegiem i pionowymi promieniami.
uniform float aurora = 0.0;
uniform vec2 aurora_dir = vec2(0.0, -1.0);
// Chmury (Clouds): tylko w widoku, światło otoczenia z nieba ich nie potrzebuje.
#include "res://art/materials/clouds.gdshaderinc"
uniform float clouds = 0.0;
uniform vec3 cloud_lit = vec3(1.0);
uniform vec3 cloud_shade = vec3(0.4, 0.4, 0.7);
uniform float cloud_opal = 0.0;
uniform float cloud_wisp = 0.3;

vec3 add_clouds(vec3 col, vec3 eye, vec3 cam, vec3 sun) {
	// Kopuła zamiast płaszczyzny (kula o promieniu 1200 m): nad głową zgadza się z cieniami, a przy horyzoncie chmury
	// nie zbiegają się w nieskończoność.
	float ry = 1200.0 * eye.y;
	float dist = sqrt(ry * ry + 2400.0 * CLOUD_H + CLOUD_H * CLOUD_H) - ry;
	vec2 uv = (cam.xz + eye.xz * dist) / CLOUD_TILE * cloud_stretch + cloud_offset;
	float base = texture(cloud_tex, uv).r;
	// Kłęby: wartość bezwzględna szumu daje okrągłe bąble z ostrymi wcięciami między nimi.
	// Detal rozciągnięty słabiej niż sama wstęga, inaczej patrząc wzdłuż wiatru widać kreski jak deszcz.
	vec2 duv = uv / cloud_stretch;
	float puff = abs(texture(cloud_tex, duv * 3.7 + cloud_offset * 1.3).r - 0.5) + abs(texture(cloud_tex, duv * 8.3).r - 0.5) * 0.5;
	float n = base + (puff - 0.16) * cloud_wisp;
	float m = smoothstep(cloud_cut, cloud_cut + 0.07, n) * smoothstep(0.02, 0.16, eye.y) * clouds;
	if (m <= 0.0) {
		return col;
	}
	// Grubość w stronę słońca: brzeg od słońca jasny, spód i środek w cieniu.
	float ahead = texture(cloud_tex, uv + normalize(sun.xz + 0.0001) * 0.012 * cloud_stretch).r;
	float thick = smoothstep(cloud_cut, cloud_cut + 0.32, n);
	float lit = clamp(0.5 + (base - ahead) * 9.0 + (puff - 0.16) * 3.0 - thick * 0.35, 0.0, 1.0);
	vec3 c = mix(cloud_shade, cloud_lit, lit);
	// Opal: pasma barw wzdłuż cienkiego brzegu, jak w obłokach perłowych.
	float edge = 1.0 - smoothstep(0.0, 0.45, thick);
	c = mix(c, c * (0.7 + 0.6 * cos(6.2832 * (thick * 2.2 + base * 1.5 + vec3(0.0, 0.33, 0.67)))), cloud_opal * edge * 0.75);
	float glow = pow(max(dot(eye, sun), 0.0), 24.0);
	c += cloud_lit * glow * edge * 0.8;
	return mix(col, c, m * mix(0.75, 0.97, thick));
}

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise1(float x) {
	float i = floor(x);
	float f = fract(x);
	float a = fract(sin(i * 127.1) * 43758.5453);
	float b = fract(sin((i + 1.0) * 127.1) * 43758.5453);
	return mix(a, b, f * f * (3.0 - 2.0 * f));
}

float fbm1(float x) {
	return noise1(x) * 0.6 + noise1(x * 2.3 + 5.1) * 0.3 + noise1(x * 5.7 + 1.7) * 0.1;
}

void sky() {
	vec3 col;
	if (EYEDIR.y >= 0.0) {
		float y = clamp(EYEDIR.y, 0.0, 1.0);
		col = mix(horizon_color, top_color, pow(y, 0.5));
		if (sky_shape > 0.0) {
			float k = 1.0 - pow(1.0 - y, 6.0);
			vec3 mid = mix(top_color, vec3(0.8, 0.9, 1.0), 0.45);
			vec3 band = k < 0.3 ? mix(horizon_color, mid, k / 0.3) : mix(mid, top_color, (k - 0.3) / 0.7);
			col = mix(col, band, sky_shape);
		}
		vec3 cell = floor(EYEDIR * 220.0);
		float star = step(0.9965, hash(cell)) * smoothstep(0.0, 0.25, EYEDIR.y);
		col += vec3(star) * (0.5 + 0.5 * hash(cell + 3.0)) * stars;
		float d = dot(EYEDIR, normalize(moon_dir));
		col += vec3(0.85, 0.9, 1.0) * smoothstep(0.9988, 0.9992, d) * 1.4 * stars;
		col += vec3(0.2, 0.25, 0.45) * pow(max(d, 0.0), 60.0) * 0.4 * stars;
		col += vec3(0.75, 0.5, 1.0) * smoothstep(0.99965, 0.9998, dot(EYEDIR, normalize(moon2_dir))) * stars;
		if (aurora > 0.0) {
			float az = atan(EYEDIR.x, EYEDIR.z) * 2.2;
			float zc = 0.17 + 0.2 * fbm1(az + TIME * 0.015);
			float dz = EYEDIR.y - zc;
			float lower = smoothstep(-0.006, 0.004, dz);
			float fade = pow(clamp(1.0 - dz / 0.16, 0.0, 1.0), 1.8);
			float rays = mix(0.2, 1.3, smoothstep(0.3, 0.7, fbm1(az * 22.0 + 3.0 + TIME * 0.05)));
			float side = smoothstep(-0.25, 0.3, dot(normalize(EYEDIR.xz + vec2(0.0001)), normalize(aurora_dir)));
			vec3 acol = mix(vec3(0.15, 1.0, 0.45), vec3(0.65, 0.25, 1.0), smoothstep(0.2, 0.5, EYEDIR.y));
			col += acol * lower * fade * rays * side * aurora;
		}
		if (LIGHT0_ENABLED) {
			float s = dot(EYEDIR, LIGHT0_DIRECTION);
			col += sun_color * smoothstep(0.9993, 0.9996, s) * 2.0 * sun_disc;
			col += sun_color * pow(max(s, 0.0), 40.0) * 0.25 * sun_disc;
		}
		if (clouds > 0.0 && !AT_CUBEMAP_PASS && EYEDIR.y > 0.02) {
			col = add_clouds(col, EYEDIR, POSITION, LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.0, 1.0, 0.0));
		}
	} else {
		col = mix(horizon_color, ground_color, clamp(-EYEDIR.y * 4.0, 0.0, 1.0));
	}
	COLOR = col;
}
"""

## Kierunek księżyca (światło nocą pada z tej strony).
const MOON_DIR := Vector3(0.35, 0.5, -0.8)

# Paleta: świt, zmierzch, noc. Dzień czytany ze sceny w setup().
const DAWN := {
	"top": Color(0.3, 0.35, 0.65), "horizon": Color(1.0, 0.68, 0.58), "ground": Color(0.2, 0.15, 0.25),
	"fog": Color(0.9, 0.7, 0.75), "fog_density": 0.005, "ambient": 0.7,
	"light": Color(1.0, 0.75, 0.6), "energy": 0.7, "glow": 0.8, "grade": 0.0,
}
const DUSK := {
	"top": Color(0.22, 0.2, 0.48), "horizon": Color(1.0, 0.5, 0.35), "ground": Color(0.2, 0.12, 0.2),
	"fog": Color(0.95, 0.55, 0.45), "fog_density": 0.005, "ambient": 0.65,
	"light": Color(1.0, 0.6, 0.35), "energy": 0.7, "glow": 0.8, "grade": 0.0,
}
## Noc prawie czarna: widać tylko sylwetki gór na tle gwiazd, latarkę i to, co samo świeci
## (później bioluminescencja). Światło otoczenia nocą nie pochodzi z nieba, tylko z NIGHT_AMBIENT.
const NIGHT := {
	"top": Color(0.0012, 0.0014, 0.005), "horizon": Color(0.004, 0.0038, 0.01), "ground": Color(0.002, 0.002, 0.004),
	"fog": Color(0.002, 0.002, 0.005), "fog_density": 0.02, "ambient": 1.0,
	"light": Color(0.5, 0.6, 1.0), "energy": 0.02, "glow": 1.3, "grade": 0.0,
}
const NIGHT_AMBIENT := Color(0.004, 0.005, 0.01)

## Czy ten węzeł pcha zegar (w testach można wyłączyć).
var drive_clock := true
## Gradacja „bajka” za dnia (ColorGrade). Mroźne Szczyty (frost) jej nie mają, dopóki nie powstanie ich szkic.
var storybook := true
## Mgła poziomu 2 (0..1).
var mist := 0.0
## Sufit z kapeluszy (Grzybowy Las): 0 = otwarte niebo, 1 = wieczny półmrok
## (słabsze słońce i światło otoczenia, gęstsza fioletowa mgła).
var canopy := 0.0
const CANOPY_FOG := Color(0.2, 0.15, 0.32)
## Bagna Mgieł: mleczna, żółtawozielona mgła i trochę słabsze słońce (koc mgły przy wodzie robi FogVolume).
var marsh := 0.0
## Mroźne Szczyty: przejrzyste powietrze (rzadsza mgła), chłodna noc z księżycem na śniegu i zorzą.
var frost := 0.0
const FROST_FOG := Color(0.78, 0.86, 0.98)
const FROST_NIGHT_AMBIENT := Color(0.05, 0.07, 0.11)
const FROST_NIGHT_FOG := Color(0.02, 0.03, 0.06)
const FROST_MOON := Color(0.62, 0.74, 1.0)
const FROST_MOON_ENERGY := 0.2
## Zamieć (etap 2 Szczytów, Whiteout): 0..1, biała mgła na ok. 15 m, niebo znika.
var whiteout := 0.0
## Pod lodem i w Arce (etap 3 Szczytów): 1 = bez słońca i nieba, samo światło wnętrza (PeaksStage3).
var indoor := 0.0
## Gęstość mgły w pełnej zamieci (Clearsight Tea ją zmniejsza).
var whiteout_density := 0.2
const WHITEOUT_FOG := Color(0.86, 0.9, 0.96)
const WHITEOUT_NIGHT_FOG := Color(0.12, 0.14, 0.2)
## Kierunek zorzy na niebie (XZ; ustawia poziom, np. nad granią po przeciwnej stronie niż lądowisko).
var aurora_dir := Vector2(0, -1)
const MARSH_FOG := Color(0.72, 0.74, 0.6)
## Bagno nocą: księżyc we mgle zamiast czarnej nocy łąki (chłodne światło otoczenia, słaby księżyc, jaśniejsza mgła).
const MARSH_NIGHT_AMBIENT := Color(0.075, 0.095, 0.115)
const MARSH_NIGHT_FOG := Color(0.06, 0.08, 0.095)
const MARSH_MOON := Color(0.6, 0.72, 1.0)
const MARSH_MOON_ENERGY := 0.24

## Chmury i ich cienie; tylko pod otwartym niebem bez własnej pogody (farma, łąka, menu).
var clouds: Clouds
## Kraina rozpoznana po scenie poziomu (LandLook.SCENES).
var land := &""
## Wygląd krainy (LandLook): nadpisuje wynik na końcu apply(). Bez niego poziom ma stary, wspólny wygląd.
var look: LandLook

var _look_new := false

var _env: Environment
var _sun: DirectionalLight3D
var _sky_mat: ShaderMaterial
var _day: Dictionary = {}
var _weather_from: Dictionary = {}
var _weather_to: Dictionary = {}
var _weather_t := 1.0
var _graded: Dictionary = {}
var _graded_canopy := -1.0
var _lut_level := -1
var _specular_before := 1.0
var _before_look := {}  # środowisko sprzed nowego wyglądu
var _bloom0 := 0.0
var _threshold0 := 1.0
var _vignette: ColorRect


func setup(env: Environment, sun: DirectionalLight3D) -> void:
	_env = env
	_sun = sun
	land = LandLook.land_of(get_parent())
	_look_new = LandLook.wants_new(land)
	var day_sky: ProceduralSkyMaterial = null
	if env.sky:
		day_sky = env.sky.sky_material as ProceduralSkyMaterial
	_day = {
		"top": day_sky.sky_top_color if day_sky else Color(0.32, 0.5, 0.86),
		"horizon": day_sky.sky_horizon_color if day_sky else Color(0.86, 0.66, 0.82),
		"ground": day_sky.ground_bottom_color if day_sky else Color(0.2, 0.16, 0.3),
		"fog": env.fog_light_color, "fog_density": env.fog_density, "ambient": env.ambient_light_energy,
		"light": sun.light_color, "energy": sun.light_energy, "glow": env.glow_intensity, "grade": 0.0,
	}
	_bloom0 = env.glow_bloom
	_threshold0 = env.glow_hdr_threshold
	_build_vignette()
	_sky_mat = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = SKY_SHADER
	_sky_mat.shader = shader
	_sky_mat.set_shader_parameter("moon_dir", MOON_DIR)
	var sky := Sky.new()
	sky.sky_material = _sky_mat
	# Światło i odbicia z nieba liczone na raty, po jednej warstwie na klatkę. Domyślnie shader z TIME przelicza całą kostkę
	# 256 co klatkę: 1,7-1,9 ms na GTX 1050 w każdym kadrze, a niebo zmienia się przez minuty.
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky = sky
	env.fog_sky_affect = 0.15
	clouds = Clouds.new()
	clouds.setup(_sky_mat)
	add_child(clouds)
	_weather_from = _no_weather()
	_weather_to = _no_weather()
	if _look_new:
		_start_look()
	apply(GameState.time_of_day)


## Pogoda wyprawy: płynne przejście w 4 s do nowej mgły i światła.
func set_weather(fog_density: float, light_scale: float, light_color: Color, fog_color: Color) -> void:
	_weather_from = _current_weather()
	_weather_to = {"mix": 1.0, "fog_density": fog_density, "scale": light_scale, "light": light_color, "fog": fog_color}
	_weather_t = 0.0


func _exit_tree() -> void:
	if look:
		look.leave()


func _process(delta: float) -> void:
	if drive_clock:
		GameState.advance_time(delta)
	if _weather_t < 1.0:
		_weather_t = minf(_weather_t + delta / 4.0, 1.0)
	if _env:
		apply(GameState.time_of_day)


func _unhandled_input(event: InputEvent) -> void:
	# Debug: F8 przesuwa zegar o 2 godziny.
	if event.is_action_pressed("debug_skip_time"):
		GameState.advance_time(GameState.DAY_SECONDS / 12.0)


func _unhandled_key_input(event: InputEvent) -> void:
	# Debug: F5 przełącza stary i nowy wygląd krainy.
	var key := event as InputEventKey
	if OS.is_debug_build() and key and key.pressed and not key.echo and key.physical_keycode == KEY_F5:
		set_look_new(not _look_new)
		print("Look: %s, %s%s" % [land, "new" if _look_new else "old", "" if look else " (this land has no new look yet)"])


func is_look_new() -> bool:
	return _look_new


## Przełącza wygląd krainy w locie (F5, porównania w testach).
func set_look_new(on: bool) -> void:
	_look_new = on
	if LandLook.PALETTES.has(land):
		if on:
			_start_look()
		else:
			_stop_look()
		apply(GameState.time_of_day)
	elif look:
		look.set_new(on)
		apply(GameState.time_of_day)


## Nowy wygląd krainy bez własnego skryptu nastroju (farma, menu). Stary wygląd nie ma tam LandLook wcale.
func _start_look() -> void:
	if look or not LandLook.PALETTES.has(land):
		return
	_before_look = {"sky": _env.sky}
	_specular_before = _sun.light_specular
	for p in _env.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_STORAGE and p["type"] in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_COLOR, TYPE_VECTOR3]:
			_before_look[p["name"]] = _env.get(p["name"])
	look = LandLook.new()
	look.setup(land, self, _env, _sun, Vector2(0, -1), get_parent().find_child("Mountains", true, false) as MountainRange)


func _stop_look() -> void:
	if look == null:
		return
	look.leave()
	look = null
	for key: String in _before_look:
		_env.set(key, _before_look[key])
	_sun.light_specular = _specular_before
	_lut_level = -1


## Paleta dla pory doby t (0..1).
static func palette(t: float, day: Dictionary) -> Dictionary:
	t = fposmod(t, 1.0)
	# Klatki kluczowe: noc -> świt -> dzień -> zmierzch -> noc.
	var keys := [[0.0, NIGHT], [0.21, NIGHT], [0.25, DAWN], [0.3, day], [0.7, day], [0.75, DUSK], [0.79, NIGHT], [1.0, NIGHT]]
	for i in keys.size() - 1:
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if t <= b[0]:
			var k := smoothstep(0.0, 1.0, (t - a[0]) / maxf(b[0] - a[0], 0.0001))
			return _mix(a[1], b[1], k)
	return NIGHT.duplicate()


func apply(t: float) -> void:
	var p := palette(t, _graded_day())
	var night := GameState.night_amount(t)
	ShaderGlobals.set_night(night)
	var w := _current_weather()
	var wm: float = w["mix"]
	# Pogoda przyciemniona nocą, żeby burza w nocy nie świeciła.
	var bright := 1.0 - night * 0.9
	var fog_color: Color = (p["fog"] as Color).lerp((w["fog"] as Color) * bright, wm)
	var top: Color = (p["top"] as Color).lerp((w["fog"] as Color).darkened(0.4) * bright, wm)
	var horizon: Color = (p["horizon"] as Color).lerp((w["fog"] as Color) * bright, wm)
	if mist > 0.0:
		fog_color = fog_color.lerp(Color(0.7, 0.8, 0.95) * bright, mist * 0.7)
	_sky_mat.set_shader_parameter("top_color", Vector3(top.r, top.g, top.b))
	_sky_mat.set_shader_parameter("horizon_color", Vector3(horizon.r, horizon.g, horizon.b))
	var ground: Color = p["ground"]
	_sky_mat.set_shader_parameter("ground_color", Vector3(ground.r, ground.g, ground.b))
	_sky_mat.set_shader_parameter("stars", night * (1.0 - wm * 0.8))
	_sky_mat.set_shader_parameter("sun_disc", 1.0 - night)
	_sky_mat.set_shader_parameter("aurora", frost * night * (1.0 - wm * 0.8) * 0.9)
	_sky_mat.set_shader_parameter("aurora_dir", aurora_dir)
	if canopy > 0.0:
		fog_color = fog_color.lerp(CANOPY_FOG * bright, canopy * 0.85)
	if marsh > 0.0:
		fog_color = fog_color.lerp(MARSH_FOG * bright, marsh * 0.75).lerp(MARSH_NIGHT_FOG, marsh * night * 0.8)
	if frost > 0.0:
		fog_color = fog_color.lerp(FROST_FOG * bright, frost * 0.6).lerp(FROST_NIGHT_FOG, frost * night * 0.8)
	_env.fog_light_color = fog_color
	_env.fog_density = lerpf(p["fog_density"], w["fog_density"], wm) + mist * 0.008 + canopy * 0.008 + marsh * 0.003
	if frost > 0.0:
		_env.fog_density *= lerpf(1.0, 0.35, frost * (1.0 - night * 0.6))
	if whiteout > 0.0:
		_env.fog_light_color = fog_color.lerp(WHITEOUT_FOG.lerp(WHITEOUT_NIGHT_FOG, night), whiteout * 0.95)
		_env.fog_density = lerpf(_env.fog_density, whiteout_density, whiteout)
	_env.fog_sky_affect = lerpf(0.15, 1.0, whiteout)
	# Niebo jako źródło światła otoczenia rozjaśnia scenę nawet przy małej sile,
	# więc nocą przechodzimy na prawie czarny kolor otoczenia.
	_env.ambient_light_sky_contribution = 1.0 - night
	_env.ambient_light_color = NIGHT_AMBIENT.lerp(MARSH_NIGHT_AMBIENT, marsh * night).lerp(FROST_NIGHT_AMBIENT, frost * night)
	_env.ambient_light_energy = p["ambient"] * lerpf(1.0, 0.5, canopy)
	_env.glow_intensity = p["glow"]
	var light: Color = (p["light"] as Color).lerp(w["light"], wm * (1.0 - night))
	_sun.light_color = light
	_sun.light_energy = p["energy"] * lerpf(1.0, w["scale"], wm) * lerpf(1.0, 0.3, canopy) * lerpf(1.0, 0.85, marsh)
	if marsh > 0.0 and night > 0.0:
		_sun.light_color = light.lerp(MARSH_MOON, night * marsh)
	if indoor > 0.0:
		_sun.light_energy *= 1.0 - indoor
		_env.ambient_light_sky_contribution *= 1.0 - indoor
		_env.ambient_light_color = _env.ambient_light_color.lerp(Color(0.16, 0.24, 0.32), indoor)
		_env.ambient_light_energy = lerpf(_env.ambient_light_energy, 0.95, indoor)
		_env.fog_light_color = _env.fog_light_color.lerp(Color(0.05, 0.09, 0.13), indoor)
		_env.fog_density = lerpf(_env.fog_density, 0.012, indoor)
		_sun.light_energy = maxf(_sun.light_energy, MARSH_MOON_ENERGY * night * marsh * lerpf(1.0, 0.4, wm))
	if frost > 0.0 and night > 0.0:
		_sun.light_color = light.lerp(FROST_MOON, night * frost)
		_sun.light_energy = maxf(_sun.light_energy, FROST_MOON_ENERGY * night * frost * lerpf(1.0, 0.4, wm))
	var to_light := _light_dir(t, night)
	_sun.basis = Basis.looking_at(-to_light)
	var open_sky := 0.0 if look else clampf(1.0 - canopy - marsh - frost, 0.0, 1.0) * (1.0 - mist * 0.7)
	clouds.apply(open_sky, night, wm, to_light, light, horizon, _env.fog_density)
	_apply_grade(p["grade"])
	if look:
		look.apply(night, w, mist, t)


## Dzień po gradacji (liczony od nowa, gdy poziom zmieni canopy; frost/storybook = false: dzień ze sceny).
func _graded_day() -> Dictionary:
	if not storybook or frost > 0.0:
		return _day
	if _graded.is_empty() or _graded_canopy != canopy:
		_graded = ColorGrade.day(_day, canopy <= 0.0)
		_graded_canopy = canopy
	return _graded


## Ekranowa część gradacji z wagą dnia g (0 nocą, 1 w dzień): niebo, nasycenie, kontrast, LUT, bloom, winieta.
func _apply_grade(g: float) -> void:
	_sky_mat.set_shader_parameter("sky_shape", g if canopy <= 0.0 else 0.0)
	_env.adjustment_enabled = g > 0.001
	_env.adjustment_saturation = lerpf(1.0, ColorGrade.SATURATION, g)
	_env.adjustment_contrast = lerpf(1.0, ColorGrade.CONTRAST, g)
	var level := ColorGrade.level(g)
	if level != _lut_level:
		_lut_level = level
		_env.adjustment_color_correction = ColorGrade.lut(g)
	_env.glow_bloom = lerpf(_bloom0, ColorGrade.BLOOM, g)
	_env.glow_hdr_threshold = lerpf(_threshold0, ColorGrade.HDR_THRESHOLD, g)
	set_vignette(ColorGrade.VIGNETTE_TINT, ColorGrade.VIGNETTE * g)


func set_vignette(tint: Color, amount: float) -> void:
	_vignette.visible = amount > 0.001
	var mat := _vignette.material as ShaderMaterial
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("amount", amount)


## Winieta (lekko fioletowa) nad światem 3D, pod całym interfejsem (HUD ma warstwę 10).
func _build_vignette() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -10
	add_child(layer)
	_vignette = ColorRect.new()
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float amount = 0.0;
uniform vec3 tint : source_color;
void fragment() {
	vec2 d = UV - 0.5;
	d.x *= 1.25;
	COLOR = vec4(tint, smoothstep(0.32, 0.85, length(d)) * amount);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("tint", ColorGrade.VIGNETTE_TINT)
	_vignette.material = mat
	_vignette.visible = false
	layer.add_child(_vignette)


## Kierunek, z którego pada światło: słońce po łuku w dzień, księżyc w nocy.
static func _light_dir(t: float, night: float) -> Vector3:
	var arc := clampf((fposmod(t, 1.0) - 0.22) / 0.56, 0.0, 1.0)
	var elevation := sin(arc * PI) * deg_to_rad(62.0) + deg_to_rad(6.0)
	var azimuth := lerpf(deg_to_rad(100.0), deg_to_rad(-100.0), arc)
	var sun := Vector3(sin(azimuth) * cos(elevation), sin(elevation), -cos(azimuth) * cos(elevation))
	return sun.lerp(MOON_DIR.normalized(), smoothstep(0.5, 1.0, night)).normalized()


func _current_weather() -> Dictionary:
	return _mix(_weather_from, _weather_to, smoothstep(0.0, 1.0, _weather_t))


func _no_weather() -> Dictionary:
	return {"mix": 0.0, "fog_density": _day.get("fog_density", 0.004), "scale": 1.0,
		"light": _day.get("light", Color.WHITE), "fog": _day.get("fog", Color.WHITE)}


static func _mix(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var out := {}
	for key in a:
		var va = a[key]
		var vb = b.get(key, va)
		if va is Color:
			out[key] = (va as Color).lerp(vb, k)
		else:
			out[key] = lerpf(float(va), float(vb), k)
	return out
