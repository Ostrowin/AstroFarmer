extends "res://scripts/fx/forest_spiders.gd"
## SZKIC (arkusze 10 i 10b lasu): wielkie pająki i dwie propozycje Królowej. Gra go nie używa: przyjęte kształty są w scripts/fx/forest_spiders.gd, sieci w forest_webs.gd.
## Obce, nie ziemskie: żywe wrzeciona. Ciało to szpula nawiniętego jedwabiu na pięciu grubych nogach, bez głowy i oczu.
## Czuły punkt to jeden świecący worek. Sieci to grube, nieprzezroczyste nici.
##   weaver - wielki pająk (2,6 m wysokości), takich będą trzy,
##   spindle - Królowa A: ogromne wrzeciono, pięć nóg i dwa długie ramiona tkające nad głową,
##   veil - Królowa B: dzwon z jedwabnych fałd, nogi schowane; unosi zasłonę i wtedy widać rdzeń.
## Przód patrzy w +Z. Poza: "calm" albo "attack".

const WHO := ["weaver", "spindle", "veil"]

static var _done := {}


static func figure(who: String, pose := "calm") -> ArrayMesh:
	var key := who + "/" + pose
	if not _done.has(key):
		var g = new()
		g._rng.seed = Seeds.derive(10, who)
		g._kind = who
		_axes[who] = []
		g.call("_" + who, 1.0 if pose == "attack" else 0.0)
		_done[key] = g._dress(g._commit("spider"))
	return _done[key]


# --- Klocki ------------------------------------------------------------------------------------------------

## Gruba noga w jednym wysokim łuku, zakończona tępą stopą owiniętą jedwabiem.
func _leg(hip: Vector3, out: Vector3, reach: float, rise: float, thick: float, foot_y := 0.0) -> void:
	var side := out.cross(Vector3.UP)
	var knee := hip + out * reach * 0.42 + Vector3(0, rise, 0) + side * reach * 0.06
	var shin := hip + out * reach * 0.86 + Vector3(0, rise * 0.35 - hip.y * 0.35, 0)
	var foot := Vector3(hip.x, foot_y, hip.z) + out * reach
	_tube("paint", [hip - out * thick, knee, shin, foot], [thick * 0.95, thick * 1.2, thick * 0.7, thick * 0.5], 11, SHELL_DEEP, SHELL, 7)
	_tube("paint", [knee.lerp(shin, 0.35), knee.lerp(shin, 0.62)], [thick * 1.12, thick * 0.98], 11, SILK_DEEP, SILK, 3)
	_blob("paint", foot + Vector3(0, thick * 0.28, 0), Vector3(thick * 0.85, thick * 0.55, thick * 0.85), 8, 12, 0.04, SILK_DEEP, SILK)


## Krzywe szczudło: dwa proste odcinki i jedno załamanie, bez łuku.
func _stilt(hip: Vector3, knee: Vector3, foot: Vector3, thick: float) -> void:
	_tube("paint", [hip, knee], [thick * 1.05, thick * 0.8], 10, SHELL_DEEP, SHELL, 5)
	_tube("paint", [knee, foot], [thick * 0.85, thick * 0.42], 10, SHELL, SHELL_DEEP, 5)
	_blob("paint", knee, Vector3(thick, thick, thick) * 1.25, 9, 12, 0.08, SILK_DEEP, SILK)
	_blob("paint", foot, Vector3(thick * 0.6, thick * 0.35, thick * 0.6), 7, 10, 0.05, SHELL_DEEP, SHELL)


# --- Postacie ----------------------------------------------------------------------------------------------

## Wielki pająk: pionowe wrzeciono wysoko nad ziemią, na pięciu nierównych szczudłach. Ok. 4,5 m wysokości.
func _weaver(attack: float) -> void:
	var y := SPINDLER_HIPS - 0.35 * attack
	_spindler_body(attack)
	var legs := [[0.35, 1.7, 1.5, 2.6], [1.75, 2.5, 0.7, 3.2], [2.95, 1.4, 1.9, 2.1], [4.15, 2.2, 1.1, 2.9], [5.35, 1.5, 0.4, 2.3]]  # kąt, kolano: zasięg i wysokość, stopa
	for k in legs.size():
		var l: Array = legs[k]
		var out := Vector3(sin(l[0]), 0, cos(l[0]))
		var hip := Vector3(0, y - 0.05, 0) + out * 0.65
		var knee := out * float(l[1]) + Vector3(0, y + float(l[2]), 0)
		var foot := out * float(l[3])
		if attack > 0.5 and k == 0:  # długie przednie szczudło bije z góry
			knee = out * 1.6 + Vector3(0, y + 2.4, 0)
			foot = out * 4.2 + Vector3(0, 1.4, 0)
		_stilt(hip, knee, foot, 0.19)


## Noga Królowej: trzy proste odcinki, dwa stawy i gruby, ostry kolec na końcu.
func _long_leg(hip: Vector3, knee: Vector3, shin: Vector3, foot: Vector3, thick: float) -> void:
	_tube("paint", [hip, knee], [thick * 1.1, thick * 0.82], 10, SHELL_DEEP, SHELL, 5)
	_tube("paint", [knee, shin], [thick * 0.84, thick * 0.66], 10, SHELL, SHELL_DEEP, 5)
	_tube("paint", [shin, shin.lerp(foot, 0.62)], [thick * 0.66, thick * 0.6], 10, SHELL_DEEP, SHELL, 4)
	_blob("paint", knee, Vector3.ONE * thick * 1.25, 9, 12, 0.08, SILK_DEEP, SILK)
	_blob("paint", shin, Vector3.ONE * thick * 1.0, 9, 12, 0.08, SILK_DEEP, SILK)
	# Kolec: szeroka nasada, lekko zakrzywiony, jasny na ostrzu.
	var from := shin.lerp(foot, 0.56)
	var side := (foot - from).normalized().cross(Vector3.UP).normalized()
	_tube("paint", [from, from.lerp(foot, 0.3), from.lerp(foot, 0.7) + side * thick * 0.18, foot], [thick * 0.6, thick * 0.95, thick * 0.45, thick * 0.02], 10, SHELL_DEEP, Color(0.85, 0.62, 0.66), 5)


func _spindle(attack: float) -> void:
	var y := 3.3 + 0.7 * attack
	# Trzy szpule jedna na drugiej, każda przesunięta, i krzywy szpic.
	_spool(Vector3(0, y, 0), [Vector2(0.0, -2.0), Vector2(0.55, -1.6), Vector2(1.75, -0.7), Vector2(2.15, 0.2), Vector2(1.7, 1.0), Vector2(1.0, 1.4)], 7.0, 0.2, SILK_DEEP, SILK, 34, 46)
	_spool(Vector3(0.15, y + 1.5, -0.2), [Vector2(0.0, -0.6), Vector2(1.0, -0.3), Vector2(1.45, 0.35), Vector2(1.05, 0.95), Vector2(0.55, 1.2)], 5.0, 0.2, SILK_DEEP, SILK, 30, 32)
	_tube("paint", [Vector3(0.15, y + 2.3, -0.2), Vector3(0.3, y + 3.4, -0.45), Vector3(0.05, y + 4.5, -0.95), Vector3(-0.35, y + 5.0, -1.5)], [0.72, 0.5, 0.26, 0.05], 14, SHELL, SHELL_DEEP, 7)
	_spool(Vector3(0, y - 0.35, 0), [Vector2(0.0, -0.8), Vector2(1.7, -0.6), Vector2(2.4, -0.05), Vector2(1.9, 0.3), Vector2(0.0, 0.4)], 1.0, 0.08, SHELL_DEEP, SHELL, 28, 16)
	for k in 5:
		var a := PI * 0.5 + (k + 0.5) * TAU / 5.0
		var out := Vector3(cos(a), 0, sin(a))
		_leg(Vector3(0, y - 0.5, 0) + out * 1.85, out, 4.3, 2.2, 0.62)
	# Dwa ramiona tkające: wysoko nad szczytem, między nimi napięta nić.
	var ends := []
	for s: float in [-1.0, 1.0]:
		var tip := Vector3((2.7 - 0.6 * attack) * s, y + 4.2 - 2.0 * attack, 1.5 + 3.4 * attack)
		_tube("paint", [Vector3(1.0 * s, y + 1.4, 0.3), Vector3(3.0 * s, y + 2.4, 0.1 + 1.2 * attack), Vector3(3.5 * s, y + 3.7 - 0.8 * attack, 0.7 + 2.0 * attack), tip], [0.42, 0.38, 0.24, 0.12], 11, SHELL_DEEP, SHELL, 7)
		_blob("paint", tip, Vector3(0.24, 0.24, 0.24), 8, 10, 0.05, SILK_DEEP, SILK)
		ends.append(tip)
	for k in 3:
		var drop := Vector3(0, -0.5 - 0.55 * k, 0.1 * k)
		_tube("paint", [ends[0], (ends[0] + ends[1]) * 0.5 + drop, ends[1]], [0.06, 0.075, 0.06], 6, SILK_DEEP, SILK, 8)
	_core(Vector3(0, y - 1.0 + 0.3 * attack, 2.2), 0.5)


## Królowa B: w spokoju wiszący kokon, w ataku rozchylone fałdy.
func _veil(attack: float) -> void:
	if attack < 0.5:
		_hanging()
		return
	_veil_cloth(attack)
	_veil_inside()
	# kąt, pierwszy staw: zasięg i wysokość, drugi staw: zasięg i wysokość, stopa: zasięg i wysokość
	var legs := [[-0.75, 2.4, 7.4, 5.6, 5.2, 5.0, 0.0], [0.62, 2.7, 8.3, 6.3, 5.9, 6.3, 0.0], [-0.18, 1.9, 8.9, 4.6, 8.2, 6.6, 2.6], [1.3, 3.2, 5.6, 5.9, 4.6, 5.7, 0.0], [-1.4, 3.0, 6.2, 5.5, 3.8, 6.1, 0.0]]
	for l: Array in legs:
		var out := Vector3(sin(l[0]), 0, cos(l[0]))
		_long_leg(Vector3(0.6 * sin(l[0]), 4.6, 0.5), out * float(l[1]) + Vector3(0, l[2], 0), out * float(l[3]) + Vector3(0, l[4], 0), out * float(l[5]) + Vector3(0, l[6], 0), 0.36)
