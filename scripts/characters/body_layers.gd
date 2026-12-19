class_name BodyLayers
extends SkeletonModifier3D
## Warstwy ciała liczone w grze, na wierzchu animacji (część CharacterVisual, kontrakt: docs/Postacie_kontrakt.md).
## Modyfikator stoi przed FootPlanter: tułów pochyla sam, a pochylenie całego ciała i przysiad oddaje stopom
## (FootPlanter.body_tilt, extra_drop), żeby stopy zostały na ziemi.
##   - Pochylenie z przyspieszenia: biegacz pochyla się w stronę, w którą przyspiesza (start: do przodu,
##     hamowanie: do tyłu, zakręt: do środka). Kąt jak u ciała w równowadze, tan(kąta) = a / g, przemnożony
##     przez `lean_gain` i ograniczony. Kąt dochodzi do celu przez sprężynę z tłumieniem: po zatrzymaniu
##     ciało przechyla się do tyłu i lekko odbija do przodu, zanim stanie.
##   - Oddech: klatka i barki falują; po wysiłku (bieg, sprint) szybciej i mocniej, potem powoli się uspokaja.
##   - Przysiad po lądowaniu: biodra uginają się sprężyście (kolana zgina IK stóp), tułów lekko do przodu.
##   - Celowanie: klip strzału nałożony na górę ciała liczy się względem miednicy, a ta w biegu jest skręcona
##     i pochylona, więc ręce celowałyby obok. Tułów obraca się tak, żeby dłonie były na wprost (przód modelu),
##     a klatka pionowo z pochyleniem celu (w Unrealu: mesh space rotation blend).

const GRAVITY := 9.8

## Kości (indeksy): biodra, kręgosłup od dołu [Spine, Chest, UpperChest] z udziałami, barki.
var hips := -1
var spine: Array[int] = []
var spine_share: Array[float] = []
var shoulders: Array[int] = []
## Dłonie: ich środek wyznacza kierunek celowania.
var hands: Array[int] = []
## Stopy na terenie (pochylenie całego ciała i przysiad); null = tylko tułów.
var planter: FootPlanter

# --- ustawienia ---
## tan(kąta pochylenia) na jednostkę a / g i największy tan(kąta) (0,24 = ok. 13,5°).
var lean_gain := 0.35
var lean_max := 0.24
## Jaka część pochylenia idzie na całe ciało (wokół stóp), a jaka dodatkowo na tułów.
var body_share := 0.45
var torso_share := 0.8
## Sprężyna pochylenia: częstotliwość (Hz) i tłumienie (1 = bez odbicia).
var lean_freq := 2.4
var lean_damping := 0.5
## Oddech: częstotliwość (Hz) i amplituda klatki (stopnie) w spoczynku i po wysiłku, uniesienie barków (m).
var breath_rate := Vector2(0.24, 0.7)
var breath_degrees := Vector2(1.2, 3.0)
var breath_lift := Vector2(0.004, 0.014)
## Przysiad po lądowaniu: częstotliwość (Hz), tłumienie, prędkość ugięcia na m/s uderzenia, największa (m/s).
var dip_freq := 2.2
var dip_damping := 0.6
var dip_gain := 0.3
var dip_max := 3.0

# --- wejście (co klatkę fizyki: feed) ---
## false (np. dash, siedzenie): pochylenie wraca do zera.
var lean_active := true
## Celowanie: 0..1 (dochodzi płynnie) i kąt celu w górę (radiany).
var aim := 0.0
var aim_pitch := 0.0

# --- stan (do testów i podglądu) ---
## Pochylenie: składowe poziome (osie szkieletu: x w bok, y = z do przodu), w jednostkach tan(kąta).
var lean := Vector2.ZERO
## Zmęczenie 0..1: rośnie w biegu i sprincie, spada w spoczynku.
var exertion := 0.0
var dip := 0.0

var _lean_velocity := Vector2.ZERO
var _lean_goal := Vector2.ZERO
var _last_velocity := Vector3.ZERO
var _accel := Vector3.ZERO
var _has_velocity := false
var _speed := 0.0
var _breath_phase := 0.0
var _dip_velocity := 0.0
var _aim := 0.0


func setup_bones(skeleton: Skeleton3D, hips_bone: int, spine_bones: Array, shares: Array, shoulder_bones: Array, hand_bones: Array) -> void:
	hips = hips_bone
	hands.clear()
	for b: int in hand_bones:
		if b >= 0:
			hands.append(b)
	spine.clear()
	spine_share.clear()
	for i in spine_bones.size():
		if spine_bones[i] >= 0:
			spine.append(spine_bones[i])
			spine_share.append(shares[i])
	shoulders.clear()
	for b: int in shoulder_bones:
		if b >= 0:
			shoulders.append(b)


## Prędkość ciała postaci (świat, m/s) co klatkę fizyki: z niej przyspieszenie i zmęczenie.
func feed(velocity: Vector3, delta: float) -> void:
	var skel := get_skeleton()
	if skel == null or delta <= 0.0:
		return
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	if not _has_velocity:
		_last_velocity = horizontal
		_has_velocity = true
	var accel := (horizontal - _last_velocity) / delta
	_last_velocity = horizontal
	# Zderzenia (ściana, skok na schodek) dają skoki prędkości: wygładzone i przycięte.
	_accel = _accel.lerp(accel.limit_length(25.0), 1.0 - exp(-12.0 * delta))
	_speed = horizontal.length()
	var local := (skel.global_basis.inverse() * _accel)
	_lean_goal = (Vector2(local.x, local.z) / GRAVITY * lean_gain).limit_length(lean_max) if lean_active else Vector2.ZERO
	var effort := 0.09 if _speed > 6.5 else (0.025 if _speed > 3.0 else -0.05)
	exertion = clampf(exertion + effort * delta, 0.0, 1.0)


## Lądowanie z prędkością `speed_down` (m/s, dodatnia): przysiad.
func impact(speed_down: float) -> void:
	_dip_velocity = minf(speed_down * dip_gain, dip_max)


func _process_modification_with_delta(delta: float) -> void:
	var skel := get_skeleton()
	if skel == null or hips < 0 or delta <= 0.0:
		return
	# Sprężyny: pochylenie i przysiad.
	var w := TAU * lean_freq
	_lean_velocity += ((_lean_goal - lean) * w * w - _lean_velocity * 2.0 * lean_damping * w) * delta
	lean += _lean_velocity * delta
	lean = lean.limit_length(lean_max * 1.4)
	var wd := TAU * dip_freq
	var dip_accel := -dip * wd * wd - _dip_velocity * 2.0 * dip_damping * wd
	_dip_velocity += dip_accel * delta
	dip = clampf(dip + _dip_velocity * delta, 0.0, 0.25)
	if dip <= 0.0 and _dip_velocity < 0.0:
		_dip_velocity = 0.0
	# Uwaga: _dip_velocity > 0 = biodra w dół.

	var up := Vector3.UP
	var body := _tilt(lean * body_share)
	if planter:
		planter.body_tilt = body
		planter.extra_drop = dip
	# Tułów: reszta pochylenia, przysiad (do przodu) i oddech (klatka do tyłu przy wdechu).
	var rate := lerpf(breath_rate.x, breath_rate.y, exertion)
	_breath_phase = fmod(_breath_phase + TAU * rate * delta, TAU)
	var breath := sin(_breath_phase)
	var calm := 1.0 - 0.6 * clampf(_speed / 5.0, 0.0, 1.0)
	var breath_angle := deg_to_rad(lerpf(breath_degrees.x, breath_degrees.y, exertion)) * calm * breath
	var torso := lean * torso_share + Vector2(0.0, dip * 1.6)
	for i in spine.size():
		var share := spine_share[i]
		var pose := skel.get_bone_global_pose(spine[i])
		var rot := Basis(_tilt(torso * share))
		if i > 0:  # oddech na klatce (bez lędźwi)
			rot = rot * Basis(Vector3.RIGHT, -breath_angle * share)
		skel.set_bone_global_pose(spine[i], Transform3D(rot * pose.basis, pose.origin))
	_aim = move_toward(_aim, aim, delta / 0.14)
	if _aim > 0.001 and hands.size() == 2 and not spine.is_empty():
		_aim_torso(skel, smoothstep(0.0, 1.0, _aim))
	var lift := lerpf(breath_lift.x, breath_lift.y, exertion) * calm * (0.5 + 0.5 * breath)
	for b in shoulders:
		var pose := skel.get_bone_global_pose(b)
		pose.origin += up * lift
		skel.set_bone_global_pose(b, pose)


## Obrót, który przechyla pion w stronę wektora (x, z) w jednostkach tan(kąta).
func _tilt(v: Vector2) -> Quaternion:
	if v.length_squared() < 1e-8:
		return Quaternion.IDENTITY
	return Quaternion(Vector3.UP, Vector3(v.x, 1.0, v.y).normalized())


## Tułów na cel: obrót, który ustawia środek dłoni na wprost (+Z szkieletu), a klatkę pionowo z pochyleniem celu,
## rozłożony na kręgosłup.
func _aim_torso(skel: Skeleton3D, weight: float) -> void:
	var chest := skel.get_bone_global_pose(spine.back())
	var reach := (skel.get_bone_global_pose(hands[0]).origin + skel.get_bone_global_pose(hands[1]).origin) * 0.5 - chest.origin
	if Vector2(reach.x, reach.z).length() < 0.05:
		return
	var turn := Quaternion(Vector3.UP, -atan2(reach.x, reach.z))
	var up := (turn * chest.basis.y).normalized()
	var want := Quaternion(Vector3.RIGHT, deg_to_rad(6.0) - aim_pitch * 0.5) * Vector3.UP
	var total := Quaternion(up, want) * turn
	for i in spine.size():
		var pose := skel.get_bone_global_pose(spine[i])
		skel.set_bone_global_pose(spine[i], Transform3D(Basis(Quaternion.IDENTITY.slerp(total, weight * spine_share[i])) * pose.basis, pose.origin))
