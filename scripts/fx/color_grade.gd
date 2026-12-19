class_name ColorGrade
extends RefCounted
## Gradacja „bajka” za dnia (wariant C ze szkiców art/source/sketches/palette_sheet_*.png, tests/_palette_shots.gd).
## DayNight przepuszcza przez day() dzień sceny (niebo, mgła, słońce, światło otoczenia), a ekranowe
## nastawy (nasycenie, kontrast, LUT 3D, bloom, winieta) miesza z wagą dnia: świt i zmierzch przechodzą
## płynnie, noc zostaje bez zmian.
## LUT: tablica LUT_SIZE^3 w przestrzeni sRGB. Godot próbkuje ją po tonemappingu i bez korekty pół teksela,
## więc teksel i trzyma wynik dla wejścia (i + 0.5) / N. Environment nie miesza dwóch LUT-ów, dlatego
## jest LUT_LEVELS poziomów siły (0 = bez LUT-u), liczonych raz na sesję.

const LUT_SIZE := 17
const LUT_LEVELS := 9

# Niebo: góra nasycona i przesunięta w błękit, horyzont jaśniejszy, ciepły i mniej nasycony.
const SKY_SAT := 1.5
const SKY_V := 0.9
const TOP_HUE := 0.6
const TOP_HUE_K := 0.9
const HOR_HUE := 0.09
const HOR_HUE_K := 0.85
const HOR_SAT := 0.55
const HOR_V := 1.08
## Jasny błękit nad horyzontem (ten sam co w shaderze nieba DayNight); w jego stronę idzie mgła.
const SKY_MID := Color(0.8, 0.9, 1.0)
const SKY_MID_K := 0.45
# Mgła: dal przejmuje kolor nieba (perspektywa powietrzna), rzadsza i bardziej nasycona.
const FOG_TO_SKY := 0.6
const FOG_SAT := 1.5
const FOG_MUL := 0.45
# Światło: mniej z nieba, więcej i cieplej ze słońca (wyraźny podział światło/cień).
const AMBIENT_MUL := 0.8
const ENERGY_MUL := 1.3
const WARM_SUN := Color(1.0, 0.84, 0.6)
const SUN_WARM := 0.5
const GLOW := 1.0
# Ekran.
const SATURATION := 1.35
const CONTRAST := 1.13
const BLOOM := 0.07
const HDR_THRESHOLD := 0.85
const VIGNETTE := 0.35
const VIGNETTE_TINT := Color(0.16, 0.1, 0.32)
# LUT: vibrance (blade kolory dostają więcej), tonowanie (cienie indygo, światła złoto),
# zielenie w stronę szmaragdu, łagodna krzywa S, lift (cień nigdy czarny).
const VIBRANCE := 0.6
const SPLIT := 1.6
const GREENS := 0.9
const CURVE := 0.22
const LIFT := 0.08
const LUMA := Vector3(0.2126, 0.7152, 0.0722)
const SHADOW_TINT := Vector3(-0.035, -0.012, 0.07)
const LIGHT_TINT := Vector3(0.05, 0.022, -0.045)
const LIFT_COLOR := Vector3(0.45, 0.4, 1.0)

static var _luts: Array[ImageTexture3D] = []


## Dzień sceny po gradacji. Kolory nieba wychodzą liniowe (shader nieba DayNight bierze je wprost),
## pozostałe zostają w sRGB jak w scenie. open_sky = false (las pod kapeluszami): bez przesuwania
## odcienia nieba i bez odbierania światła z nieba.
static func day(raw: Dictionary, open_sky: bool) -> Dictionary:
	var d := raw.duplicate()
	var top := _sat(raw["top"], SKY_SAT, SKY_V)
	var horizon := _sat(raw["horizon"], SKY_SAT * HOR_SAT, HOR_V)
	if open_sky:
		top = Color.from_hsv(_hue_lerp(top.h, TOP_HUE, TOP_HUE_K), top.s, top.v)
		horizon = Color.from_hsv(_hue_lerp(horizon.h, HOR_HUE, HOR_HUE_K), horizon.s, horizon.v)
	var mid := top.lerp(SKY_MID, SKY_MID_K)
	d["fog"] = _sat((raw["fog"] as Color).lerp(mid, FOG_TO_SKY), FOG_SAT)
	d["top"] = top.srgb_to_linear()
	d["horizon"] = horizon.srgb_to_linear()
	d["ground"] = _sat(raw["ground"], SKY_SAT).srgb_to_linear()
	d["fog_density"] = float(raw["fog_density"]) * FOG_MUL
	if open_sky:
		d["ambient"] = float(raw["ambient"]) * AMBIENT_MUL
	d["energy"] = float(raw["energy"]) * ENERGY_MUL
	d["light"] = (raw["light"] as Color).lerp(WARM_SUN, SUN_WARM)
	d["glow"] = GLOW
	d["grade"] = 1.0
	return d


## LUT dla siły k (0..1); null przy sile 0.
static func lut(k: float) -> ImageTexture3D:
	var level := roundi(clampf(k, 0.0, 1.0) * (LUT_LEVELS - 1))
	if level == 0:
		return null
	if _luts.is_empty():
		_build_luts()
	return _luts[level]


static func level(k: float) -> int:
	return roundi(clampf(k, 0.0, 1.0) * (LUT_LEVELS - 1))


static func _build_luts() -> void:
	var n := LUT_SIZE
	var src := PackedVector3Array()
	var dst := PackedVector3Array()
	for b in n:
		for g in n:
			for r in n:
				var c := (Vector3(r, g, b) + Vector3.ONE * 0.5) / float(n)
				src.append(c)
				dst.append(grade(c))
	_luts.clear()
	_luts.append(null)
	for lv in range(1, LUT_LEVELS):
		var k := float(lv) / float(LUT_LEVELS - 1)
		var imgs: Array[Image] = []
		var i := 0
		for b in n:
			var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
			for g in n:
				for r in n:
					var c := src[i].lerp(dst[i], k)
					img.set_pixel(r, g, Color(c.x, c.y, c.z))
					i += 1
			imgs.append(img)
		var tex := ImageTexture3D.new()
		tex.create(Image.FORMAT_RGBA8, n, n, n, false, imgs)
		_luts.append(tex)


## Gradacja jednego koloru sRGB (0..1).
static func grade(c: Vector3) -> Vector3:
	# zielenie (trawa, liście): trochę w stronę szmaragdu, więcej nasycenia, ciemniej
	var hc := Color(c.x, c.y, c.z)
	var wg := smoothstep(0.17, 0.25, hc.h) * (1.0 - smoothstep(0.42, 0.5, hc.h)) * smoothstep(0.04, 0.15, hc.s)
	if wg > 0.0:
		hc = Color.from_hsv(hc.h + 0.025 * GREENS * wg, clampf(hc.s * (1.0 + 0.3 * GREENS * wg), 0.0, 1.0), hc.v * (1.0 - 0.14 * GREENS * wg))
		c = Vector3(hc.r, hc.g, hc.b)
	var lum := c.dot(LUMA)
	var s := maxf(c.x, maxf(c.y, c.z)) - minf(c.x, minf(c.y, c.z))
	var grey := Vector3(lum, lum, lum)
	c = grey + (c - grey) * (1.0 + VIBRANCE * (1.0 - s))
	var ws := 1.0 - smoothstep(0.0, 0.55, lum)
	var wh := smoothstep(0.45, 1.0, lum)
	var tint := (SHADOW_TINT * ws + LIGHT_TINT * wh) * SPLIT
	c += tint - Vector3.ONE * tint.dot(LUMA)
	var l0 := c.dot(LUMA)
	c += LIFT_COLOR * LIFT * pow(1.0 - clampf(l0, 0.0, 1.0), 3.0)
	var l2 := c.dot(LUMA)
	c += Vector3.ONE * (lerpf(l2, smoothstep(0.0, 1.0, l2), CURVE) - l2)
	return c.clamp(Vector3.ZERO, Vector3.ONE)


static func _sat(c: Color, k: float, vk := 1.0) -> Color:
	return Color.from_hsv(c.h, clampf(c.s * k, 0.0, 1.0), clampf(c.v * vk, 0.0, 1.0))


static func _hue_lerp(a: float, b: float, k: float) -> float:
	var d := fposmod(b - a + 0.5, 1.0) - 0.5
	return fposmod(a + d * k, 1.0)
