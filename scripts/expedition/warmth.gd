class_name Warmth
extends RefCounted
## Wychłodzenie (zasada etapu 1 Mroźnych Szczytów, docs/Mrozne_Szczyty_etap1.md): pasek ciepła 0..100.
## Spada na mrozie (szybciej nocą i w śnieżycy), rośnie przy źródłach ciepła (Heater Bloom, Parujące Źródła,
## ciepłe szczeliny w kotle). Skutki (spowolnienie, dłuższy dash, odmrożenie) nakłada wyprawa.
## Czysta logika: testy liczą ją bez sceny.

const MAX := 100.0
## Wychłodzenie na sekundę na mrozie (od pełnego do zera ok. 3,5 min).
const DRAIN := 0.45
const NIGHT_MULT := 1.6
const BLIZZARD_MULT := 2.5
## Poniżej: farmer wolniejszy, szron na brzegach ekranu.
const SLOW_BELOW := 35.0
const SLOW := 0.9
## Poniżej: dash odnawia się dłużej.
const DASH_BELOW := 15.0
const DASH_MULT := 1.5
## Przy zerze: odmrożenie zabiera Kondycję (na sekundę).
const FROSTBITE_DPS := 1.5
## Zjedzony Thermal Pepper: od razu ciepło, potem wolniejsze wychłodzenie.
const PEPPER_WARMTH := 50.0
const PEPPER_TIME := 90.0
const PEPPER_DRAIN := 0.5
## Ciepło na sekundę przy źródłach.
const HEAT_BLOOM := 6.0
const HEAT_SPRING := 8.0
const HEAT_VENT := 6.0
## Zasięg ciepła Heater Blooma (razy skala rośliny) i ciepłej szczeliny w kotle.
const BLOOM_RADIUS := 4.0
const VENT_RADIUS := 3.5
## Ochrona (mnożniki wychłodzenia; mnożą się).
const SUIT := 0.6
const STEW := 0.5

var value := MAX
## Mnożnik wychłodzenia z ochrony (Insulated Suit, Ember Stew).
var protection := 1.0
## Ile sekund jeszcze działa zjedzony Thermal Pepper.
var pepper_left := 0.0


## Wychłodzenie na sekundę w danych warunkach (night, blizzard: 0..1).
## mult: dodatkowy mnożnik (zamieć i wspinaczka w etapie 2).
func drain_rate(night: float, blizzard: float, mult := 1.0) -> float:
	var r := DRAIN * lerpf(1.0, NIGHT_MULT, clampf(night, 0.0, 1.0)) * lerpf(1.0, BLIZZARD_MULT, clampf(blizzard, 0.0, 1.0)) * mult
	r *= protection
	if pepper_left > 0.0:
		r *= PEPPER_DRAIN
	return r


## Krok: heat = ciepło na sekundę od źródeł (0 = mróz). Zwraca obrażenia od odmrożenia w tym kroku.
func tick(delta: float, night: float, blizzard: float, heat: float, mult := 1.0) -> float:
	pepper_left = maxf(0.0, pepper_left - delta)
	if heat > 0.0:
		value = minf(MAX, value + heat * delta)
		return 0.0
	value = maxf(0.0, value - drain_rate(night, blizzard, mult) * delta)
	return FROSTBITE_DPS * delta if value <= 0.0 else 0.0


func eat_pepper() -> void:
	value = minf(MAX, value + PEPPER_WARMTH)
	pepper_left = PEPPER_TIME


## Od razu zabiera ciepło (trafienie kocura, podmuch Gale Pipera, klatka Cagefrond).
func chill(amount: float) -> void:
	value = maxf(0.0, value - amount)


func speed_factor() -> float:
	return SLOW if value < SLOW_BELOW else 1.0


func dash_factor() -> float:
	return DASH_MULT if value < DASH_BELOW else 1.0


## Siła szronu na ekranie: 0 powyżej progu spowolnienia, potem szybko rośnie (ok. 0,5 przy 28), 1 przy 5.
func frost() -> float:
	return sqrt(clampf((SLOW_BELOW - value) / (SLOW_BELOW - 5.0), 0.0, 1.0))
