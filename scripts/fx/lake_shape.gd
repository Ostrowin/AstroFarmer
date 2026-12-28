class_name LakeShape
extends RefCounted
## Linia brzegu jeziora na farmie: wspólna dla modelu (tools/farm_models/horizon.gd), kolizji (FarmLake), drzew i trawy.
## Osobny plik bez odwołań do stanu gry, bo narzędzie budujące modele działa bez niego.

const LIBRARY := "res://art/models/nature/farm_lake.scn"
const CENTER := Vector2(2, 124)
const HALF := Vector2(104, 54)


## Brzeg: ile metrów od środka w kierunku a. Szerokie jajo, dwie zatoki i cypel.
static func shore(a: float) -> float:
	var r := HALF.x * HALF.y / sqrt(pow(HALF.y * cos(a), 2.0) + pow(HALF.x * sin(a), 2.0))
	r *= 1.0 + 0.075 * sin(a * 3.0 + 0.7) + 0.05 * sin(a * 5.0 + 2.1)
	for q: Array in [[-2.35, 0.17, 13.0], [2.05, 0.2, 9.0], [-0.98, 0.1, -17.0]]:
		r += float(q[2]) * exp(-pow(angle_difference(q[0], a) / float(q[1]), 2.0))
	return r


## Szerokość plaży w kierunku a, w metrach: raz szeroka, raz prawie znika pod trawą.
static func beach(a: float) -> float:
	return 5.6 * (0.12 + 1.9 * pow(0.5 + 0.5 * sin(a * 5.0 + 1.6 * sin(a * 2.0) - 0.6), 1.6))


## Metry od linii wody, ujemne = w jeziorze.
static func from_water(p: Vector2) -> float:
	var rel := p - CENTER
	return rel.length() - shore(rel.angle())


## Czy miejsce zajmuje woda albo plaża.
static func covers(p: Vector2, margin := 0.0) -> bool:
	var rel := p - CENTER
	return rel.length() < shore(rel.angle()) + beach(rel.angle()) + margin
