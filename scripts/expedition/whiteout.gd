class_name Whiteout
extends RefCounted
## Zamieć (zasada etapu 2 Mroźnych Szczytów, docs/Mrozne_Szczyty_etap2.md): przychodzi na całą mapę co 3-5 min
## i trwa 40-60 s. Widać wtedy ok. 15 m, wychłodzenie ×2. Przed nią 5 s zapowiedzi (wiatr, smugi na brzegach
## ekranu), żeby gracz zdążył skręcić do ciepła. Czysta logika z ziarna mapy (test liczy ją bez sceny);
## wygląd (mgła, smugi, światła przez biel) nakłada PeaksStage2.

enum State { CALM, CUE, ACTIVE }

## Pierwsza zamieć po lądowaniu, potem przerwy (s).
const FIRST := Vector2(80.0, 120.0)
const GAP := Vector2(180.0, 300.0)
const CUE := 5.0
const LENGTH := Vector2(40.0, 60.0)
## Narastanie i opadanie bieli (s).
const RAMP := 3.0
## Widoczność w pełnej zamieci (m) i gęstość mgły, która ją daje (95% bieli na tej odległości).
const VISIBILITY := 15.0
const FOG_DENSITY := 3.0 / VISIBILITY
## Clearsight Tea: o tyle metrów dalej.
const TEA_BONUS := 10.0
## Mnożnik wychłodzenia w pełnej zamieci.
const CHILL_MULT := 2.0

var state := State.CALM
## Ile sekund zostało do zmiany stanu.
var left := 0.0
## Siła bieli 0..1 (płynnie) i zapowiedzi 0..1.
var amount := 0.0
var cue := 0.0
var count := 0
## Przerwy między zamieciami (etap 3: rzadziej).
var gap := GAP

var _rng := RandomNumberGenerator.new()


func _init(seed_value := 0) -> void:
	_rng.seed = seed_value
	left = _rng.randf_range(FIRST.x, FIRST.y)


## Krok czasu. Zwraca nazwę zdarzenia ("cue", "start", "end") albo "".
func tick(delta: float) -> String:
	left -= delta
	var event := ""
	if left <= 0.0:
		match state:
			State.CALM:
				state = State.CUE
				left = CUE
				event = "cue"
			State.CUE:
				state = State.ACTIVE
				left = _rng.randf_range(LENGTH.x, LENGTH.y)
				count += 1
				event = "start"
			State.ACTIVE:
				state = State.CALM
				left = _rng.randf_range(gap.x, gap.y)
				event = "end"
	var target := 1.0 if state == State.ACTIVE else 0.0
	amount = move_toward(amount, target, delta / RAMP)
	cue = move_toward(cue, 1.0 if state == State.CUE else 0.0, delta / 1.5)
	return event


## Zamieć od razu (test, wycie bossa); `length` = czas trwania.
func force(length := 45.0) -> void:
	state = State.ACTIVE
	left = length
	count += 1


func active() -> bool:
	return state == State.ACTIVE


## Mnożnik wychłodzenia (1 bez zamieci, CHILL_MULT w pełnej).
func chill_mult() -> float:
	return lerpf(1.0, CHILL_MULT, amount)
