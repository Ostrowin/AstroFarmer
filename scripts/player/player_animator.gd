class_name PlayerAnimator
extends CharacterVisual
## Farmer w grze (farmer v2, art/models/chars/farmer/farmer_b.glb, kontrakt: docs/Postacie_kontrakt.md):
## własne klipy z Blendera (art/models/anims/farmer_clips.glb: bieg w ośmiu kierunkach, chód, start, stop), klipy
## Quaternius UAL (Idle, sprint, skok, przewrót, jazda, strzał) i warstwy ruchu z CharacterVisual, sterowane stanem gracza.
##   Stany: Idle, Walk, Run (bieg: osiem kierunków względem przodu modelu, np. w bok przy celowaniu), Sprint,
##   Start i Stop_L / Stop_R (ruszenie i zatrzymanie z biegu w przód), Jump (w powietrzu), Dash (przewrót), Seat (jazda).
##   Strzał: Pistol_Shoot tylko na górze ciała (można strzelać w biegu), między strzałami poza Pistol_Idle,
##   a tułów ustawia dłonie na cel niezależnie od skrętu miednicy; lądowanie w miejscu po długim
##   locie: Jump_Land na całym ciele (przerywane, gdy farmer rusza).
##   Krok: klip kroku dobrany do prędkości (z histerezą), a różnicę między prędkością postaci i klipu dzielą
##   po równo szybkość odtwarzania i długość kroku (stopy na terenie), więc stopy nie ślizgają się w truchcie
##   po wodzie (2,3 m/s) ani w sprincie z Turbo-butami.
##   Przejścia między cyklami kroku w tej samej fazie (lewa stopa z przodu w tym samym momencie, SYNC).
##   Warstwy: pochylenie przy przyspieszaniu, hamowaniu i w zakręcie, oddech po wysiłku, przysiad po lądowaniu,
##   stopy w miejscu przy obrocie (kroki), głowa patrzy tam, gdzie celuje kamera, sprężyny (plecak, kapelusz...).
## Farmer v1 (stary model z własnymi klipami) do porównania: PlayerAnimatorV1, znika w etapie 4d.

const UAL := "res://art/third_party/quaternius_ual1/UAL1_Standard.glb"
const OWN := "res://art/models/anims/farmer_clips.glb"
const STATES: Array[StringName] = [&"Idle", &"Walk", &"Run", &"Sprint", &"Start", &"Stop_L", &"Stop_R", &"Jump", &"Dash", &"Seat"]
const CLIPS := {&"Walk": &"own/Walk", &"Start": &"own/Run_Start", &"Stop_L": &"own/Run_Stop_L", &"Stop_R": &"own/Run_Stop_R",
	&"Dash": &"Roll", &"Seat": &"Driving"}
## Bieg: klip na kierunek (x = w lewo, y = w przód, względem modelu); ten sam cykl i faza, więc się mieszają.
const SPACES := {&"Run": {&"own/Run": Vector2(0, 1), &"own/Run_FL": Vector2(1, 1), &"own/Run_L": Vector2(1, 0),
	&"own/Run_BL": Vector2(1, -1), &"own/Run_B": Vector2(0, -1), &"own/Run_BR": Vector2(-1, -1), &"own/Run_R": Vector2(-1, 0),
	&"own/Run_FR": Vector2(-1, 1)}}
const LOOPED: Array[StringName] = [&"Idle", &"Walk", &"Run", &"Sprint", &"Jump", &"Seat"]
## Prędkość (m/s), przy której klip kroku idzie bez ślizgania: średnia prędkość nasady palców opartej stopy
## na farmerze B (sprawdza tests/test_character_motion.gd). Run i Walk: własne klipy, Sprint: UAL.
const STRIDE_SPEED := {&"Walk": 1.45, &"Run": 4.95, &"Sprint": 7.35}
## Faza klipu (0..1), w której lewa stopa jest najdalej z przodu (sprawdza test).
const SYNC := {&"Walk": 0.958, &"Run": 0.89, &"Sprint": 0.85}
## Przenikanie przy wejściu w stan (s); reszta: XFADE.
const XFADE := 0.2
const XFADE_TO := {&"Jump": 0.12, &"Dash": 0.06, &"Seat": 0.3, &"Idle": 0.25, &"Start": 0.06, &"Stop_L": 0.07, &"Stop_R": 0.07}
## Start biegu: klip trwa tyle (s) i kończy się w tej fazie biegu (tools/blender/farmer_clips.py); gra rusza
## klipem tylko, gdy farmer rozpędza się jak w klipie (do co najmniej START_SPEED m/s, z pełną przyczepnością).
const START_TIME := 0.4
const START_EXIT := 0.3
const START_SPEED := 4.0
## Start tylko po staniu co najmniej tyle sekund i w stronę, w którą farmer już patrzy (cos kąta): przy zawróceniu
## farmer przechodzi przez zero prędkości, ale model się obraca, a klip startu zakłada bieg prosto przed siebie.
const START_AFTER_IDLE := 0.2
const START_FACING := 0.85
## Start przerwany, gdy ciało nie nadąża za klipem (np. farmer wbiega w ścianę): prędkość poniżej tej części
## prędkości z klipu (5 m/s, przyspieszenie 12 /s).
const START_LAG := 0.5
## Obrót przy małej prędkości (zawrócenie): stopy trzymają ziemię i robią kroki, gdy farmer jest wolniejszy niż
## TURN_LOCK_SPEED (m/s), a model obraca się szybciej niż TURN_LOCK_RATE (rad/s).
const TURN_LOCK_SPEED := 1.6
const TURN_LOCK_RATE := 3.0
## Bieg wchodzi tyle sekund przed końcem startu (w odpowiadającej fazie) i przenika się przez ten czas: oba klipy grają
## razem tę samą pozę. Przejście dopiero na końcu zatrzymałoby nogi w ostatniej klatce startu, a ciało już biegnie.
const START_HANDOFF := 0.1
## Stop: klip trwa tyle (s); tylko z biegu w przód od STOP_SPEED m/s. Lewa noga hamuje w Stop_L (faza biegu
## lewej stopy z przodu: SYNC), prawa w Stop_R (pół cyklu dalej).
const STOP_TIME := 0.62
const STOP_SPEED := 3.0
## Kierunek uznany za „przód” (cos kąta między ruchem a przodem modelu).
const FORWARD := 0.8
## Ruch od MOVE_START, stop poniżej MOVE_STOP (m/s).
const MOVE_START := 0.6
const MOVE_STOP := 0.35
## Progi (m/s): [w górę, w dół] (histereza, żeby stan nie migał na granicy).
const RUN_AT := Vector2(1.8, 1.4)
const SPRINT_AT := Vector2(6.6, 6.1)
## Wolniejszy cykl kroku dopiero po tylu sekundach (hamowanie przelatuje przez chód w ułamku sekundy).
const SLOWER_AFTER := 0.12
## Szybkość odtwarzania i długość kroku: granice (resztę różnicy prędkości bierze drugie).
const PLAYBACK_RANGE := Vector2(0.6, 1.45)
const STRIDE_RANGE := Vector2(0.6, 1.3)
## Dash: przewrót trwa co najmniej tyle (s), klip tyle razy szybciej.
const DASH_HOLD := 0.42
const DASH_PLAYBACK := 2.0
## Lądowanie: przysiad od tylu sekund lotu; Jump_Land w miejscu od tylu sekund lotu.
const LAND_DIP_AIR := 0.15
const LAND_CLIP_AIR := 0.7
## Rozglądanie się w miejscu: po tylu sekundach bezruchu, co tyle sekund (losowo), na tyle sekund.
const GLANCE_AFTER := 5.0
const GLANCE_EVERY := Vector2(3.5, 7.0)
const GLANCE_HOLD := Vector2(1.2, 2.2)
## Łańcuchy sprężyste farmera B (łańcuch z jednej kości: root = end, koniec przedłużony).
const SPRINGS := [
	{"root": &"Spring_Backpack_01", "end": &"Spring_Backpack_02", "stiffness": 3.2, "drag": 0.5, "gravity": 0.3},
	{"root": &"Spring_Hat_01", "end": &"Spring_Hat_02", "stiffness": 9.0, "drag": 0.75},  # siedzi na sztywnej bańce: tylko drga
	{"root": &"Spring_Hose_01", "end": &"Spring_Hose_04", "stiffness": 0.8, "drag": 0.3, "gravity": 1.2, "radius": 0.018},
	{"root": &"Spring_ScarfL_01", "end": &"Spring_ScarfL_01", "stiffness": 1.0, "drag": 0.3, "gravity": 0.8, "end_length": 0.06},
	{"root": &"Spring_ScarfR_01", "end": &"Spring_ScarfR_01", "stiffness": 1.0, "drag": 0.3, "gravity": 0.8, "end_length": 0.06},
	{"root": &"Spring_Antenna_01", "end": &"Spring_Antenna_02", "stiffness": 1.4, "drag": 0.2, "end_length": 0.03},
	{"root": &"Spring_PouchL_01", "end": &"Spring_PouchL_01", "stiffness": 2.0, "drag": 0.45, "gravity": 0.6, "end_length": 0.1},
	{"root": &"Spring_PouchR_01", "end": &"Spring_PouchR_01", "stiffness": 2.0, "drag": 0.45, "gravity": 0.6, "end_length": 0.1},
]
const LOOK := {"bones": [[&"Neck", 0.4], [&"Head", 1.0]], "yaw": 70.0, "pitch": 35.0, "duration": 0.35}

## Biblioteka UAL dołączana przy setup() (false: model z własnymi klipami, farmer v1).
var ual := true
## Klipy kroku z UAL zamiast własnych (`-- clips=ual` przy starcie): tylko do porównań A/B, znika w etapie 4d.
var ual_steps := false
var stride_speed := STRIDE_SPEED
var _delta := 1.0 / 60.0
var _air_time := 0.0
var _fall_speed := 0.0
var _on_floor := true
var _dash_left := 0.0
var _was_dashing := false
var _slower_time := 0.0
var _idle_time := 0.0
var _glance_wait := 0.0
var _glance_left := 0.0
var _glance_point := Vector3.ZERO
var _rng := RandomNumberGenerator.new()
## Start albo stop w toku (&"" = brak) i czas od jego początku (s).
var _move_clip: StringName = &""
var _move_time := 0.0
var _still_time := 0.0
var _last_yaw := 0.0
var _yaw_rate := 0.0
var _direction := Vector2(0, 1)


func _init() -> void:
	states = STATES
	clips = CLIPS
	spaces = SPACES
	looped = LOOPED
	xfade = XFADE
	xfade_to = XFADE_TO
	sync = SYNC
	seat_state = &"Seat"
	actions = {
		&"land": {"clip": &"Jump_Land", "bones": [], "fadein": 0.06, "fadeout": 0.3},
		&"shoot": {"clip": &"Pistol_Shoot", "bones": UPPER_BODY, "fadein": 0.05, "fadeout": 0.2, "hold": &"Pistol_Idle"},
	}
	foot_ik = {}
	layers = {}
	look = LOOK
	springs = SPRINGS
	if OS.get_cmdline_user_args().has("clips=ual"):
		ual_steps = true
		states = [&"Idle", &"Walk", &"Run", &"Sprint", &"Jump", &"Dash", &"Seat"]
		clips = {&"Run": &"Jog_Fwd", &"Dash": &"Roll", &"Seat": &"Driving"}
		spaces = {}
		stride_speed = {&"Walk": 0.84, &"Run": 5.27, &"Sprint": 7.35}
		sync = {&"Walk": 0.0, &"Run": 0.915, &"Sprint": 0.85}


func setup(target: Node) -> bool:
	if ual and libraries.is_empty():
		libraries = {&"": ual_library(), &"own": own_library()}
	return super.setup(target)


## Własne klipy farmera (Blender, tools/blender/farmer_clips.py).
static func own_library() -> AnimationLibrary:
	var scene := (load(OWN) as PackedScene).instantiate()
	var library := (scene.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation_library(&"")
	scene.free()
	return library


## Klipy Quaternius UAL. Bez pamięci w zmiennej statycznej: load() trzyma plik w pamięci podręcznej zasobów,
## a biblioteka jest wspólna dla wszystkich instancji sceny (ok. 1 ms). Zasób w zmiennej statycznej zwalniałby się
## przy wyjściu po zamknięciu systemu zasobów (Godot 4.7: wywrotka procesu).
static func ual_library() -> AnimationLibrary:
	var scene := (load(UAL) as PackedScene).instantiate()
	var library := (scene.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation_library(&"")
	scene.free()
	return library


## Co klatkę fizyki, przed update(): czas w powietrzu, lądowanie.
func tick(delta: float, on_floor: bool) -> void:
	_delta = delta
	if on_floor and not _on_floor and _air_time > LAND_DIP_AIR:
		impact(_fall_speed)
		if _air_time > LAND_CLIP_AIR and not seated:
			fire(&"land")
	if on_floor:
		_air_time = 0.0
		_fall_speed = 0.0
	else:
		_air_time += delta
	_on_floor = on_floor
	set_grounded(on_floor and _dash_left <= 0.0)


## Wywoływane co klatkę fizyki przez gracza.
func update(player: Player) -> void:
	if tree == null or seated:
		return
	var velocity := player.velocity
	if not _on_floor:
		_fall_speed = maxf(_fall_speed, -velocity.y)
	var horizontal := Vector2(velocity.x, velocity.z).length()
	var dashing := player.is_dashing()
	if dashing and not _was_dashing:
		_dash_left = DASH_HOLD
	_was_dashing = dashing
	_dash_left = maxf(0.0, _dash_left - _delta)
	drive(velocity, _delta)
	set_lean_active(_dash_left <= 0.0)

	var next := &"Idle"
	var playback := 1.0
	var stride := 1.0
	var phase := -1.0
	var fade := -1.0
	var moving := horizontal > (MOVE_STOP if _is_cycle(state) else MOVE_START)
	# Kierunek ruchu względem przodu modelu (x = w lewo, y = w przód); przy staniu zostaje ostatni.
	var local := (model as Node3D).global_basis.inverse() * velocity
	if horizontal > 0.3:
		_direction = Vector2(local.x, local.z).normalized()
	var aiming := player.is_aiming() and _dash_left <= 0.0
	var forward := _direction.y > FORWARD and not aiming
	var wants := player.move_direction.length_squared() > 0.01
	var grounded := _on_floor and _dash_left <= 0.0
	_move_time += _delta
	if _move_clip != &"" and (not grounded or aiming or (_move_clip == &"Start") != wants):
		_move_clip = &""  # skok, dash, celowanie, puszczenie klawisza w starcie albo ruszenie w stopie
	if _move_clip == &"Start" and _move_time > 0.08 and horizontal < START_LAG * 5.0 * (1.0 - exp(-12.0 * _move_time)):
		_move_clip = &""  # ciało stoi (ściana): klip startu ślizgałby stopami
	if _move_clip == &"" and grounded and forward and player.traction > 0.9 and not ual_steps:
		var facing := (model as Node3D).global_basis.z
		var ahead := Vector2(facing.x, facing.z).normalized().dot(Vector2(player.move_direction.x, player.move_direction.z).normalized())
		if wants and state == &"Idle" and _still_time >= START_AFTER_IDLE and ahead > START_FACING \
				and player.run_speed() >= START_SPEED and player.run_speed() < SPRINT_AT.y:
			_begin(&"Start")
		elif not wants and state == &"Run" and horizontal > STOP_SPEED:
			var left := absf(fposmod(cycle_phase() - float(sync[&"Run"]) + 0.5, 1.0) - 0.5)
			_begin(&"Stop_L" if left < 0.25 else &"Stop_R")
	# Czas stania liczony po decyzji o starcie: w klatce ruszenia prędkość już rośnie.
	_still_time = _still_time + _delta if state == &"Idle" and horizontal < MOVE_START else 0.0
	if _dash_left > 0.0:
		next = &"Dash"
		playback = DASH_PLAYBACK
	elif not _on_floor and player.velocity.y > -20.0 and (_air_time > 0.12 or velocity.y > 1.0):
		next = &"Jump"
	elif _move_clip == &"Start" and _move_time < START_TIME - START_HANDOFF:
		next = &"Start"
	elif _move_clip == &"Start":
		_move_clip = &""
		phase = fposmod(START_EXIT + (_move_time - START_TIME) / _cycle_length(&"Run"), 1.0)  # bieg tam, gdzie jest start
		fade = START_HANDOFF
		next = &"Run"
	elif _move_clip != &"" and _move_time < STOP_TIME:
		next = _move_clip
	elif moving:
		_move_clip = &""
		next = _cycle_for(horizontal)
		if next == &"Walk" and aiming and _direction.y < FORWARD:
			next = &"Run"  # chód jest tylko w przód; w bok i do tyłu wolny bieg krótkimi krokami
		var natural: float = stride_speed[next]
		var ratio := horizontal / natural
		if foot_planter:
			playback = clampf(sqrt(ratio), PLAYBACK_RANGE.x, PLAYBACK_RANGE.y)
			stride = clampf(ratio / playback, STRIDE_RANGE.x, STRIDE_RANGE.y)
		else:
			playback = clampf(ratio, 0.5, 1.6)
	else:
		_move_clip = &""
	set_lean_active(_dash_left <= 0.0 and _move_clip == &"")  # start i stop mają pochylenie w klipie
	# Osiem kierunków tylko przy celowaniu: wtedy model celowo nie patrzy tam, gdzie biegnie. Bez celowania model
	# obraca się w stronę ruchu, a mieszanie kierunków w czasie obrotu (zawrócenie, skręt) ślizgało stopami.
	var steer := _direction if aiming else Vector2(0, 1)
	set_direction(&"Run", steer if next == &"Run" else Vector2(0, 1))
	if moving and bool(tree.get("parameters/land/active")):
		tree.set("parameters/land/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	set_state(next, playback, phase, fade)
	set_stride(stride, Vector3(steer.x, 0.0, steer.y) if next == &"Run" else Vector3.BACK)
	# Obrót modelu (rad/s): przy zawróceniu z małą prędkością stopy w miejscu, z krokami.
	var yaw := (model as Node3D).global_rotation.y
	_yaw_rate = lerpf(_yaw_rate, absf(angle_difference(_last_yaw, yaw)) / maxf(_delta, 0.001), 0.5)
	_last_yaw = yaw
	var pivoting := horizontal < TURN_LOCK_SPEED and _yaw_rate > TURN_LOCK_RATE and next != &"Dash"
	set_lock_feet(_on_floor and (next == &"Idle" or pivoting))
	# Po strzale (Player.is_aiming) ręce zostają w pozie z pistoletem, a tułów na celu; nie w przewrocie.
	set_hold(&"shoot", aiming)
	set_aim(aiming, asin(clampf(-player.camera.global_basis.z.y, -1.0, 1.0)))
	_update_look(player, next)


func _begin(clip: StringName) -> void:
	_move_clip = clip
	_move_time = 0.0


func _cycle_length(state_name: StringName) -> float:
	return _player.get_animation(clip_of(state_name)).length if _player and _player.has_animation(clip_of(state_name)) else 1.0


## Cykl kroku dla prędkości: wyższy od razu, niższy po SLOWER_AFTER s (hamowanie).
func _cycle_for(speed: float) -> StringName:
	var goal := &"Walk"
	if speed >= SPRINT_AT.x or (state == &"Sprint" and speed > SPRINT_AT.y):
		goal = &"Sprint"
	elif speed >= RUN_AT.x or ((state == &"Run" or state == &"Sprint") and speed > RUN_AT.y):
		goal = &"Run"
	if not _is_cycle(state) or _rank(goal) >= _rank(state):
		_slower_time = 0.0
		return goal
	_slower_time += _delta
	return goal if _slower_time >= SLOWER_AFTER else state


func _is_cycle(state_name: StringName) -> bool:
	return stride_speed.has(state_name) or state_name == &"Start"


func _rank(state_name: StringName) -> int:
	return [&"Walk", &"Run", &"Sprint"].find(state_name)


## Głowa: celowanie (postać obrócona do kamery) albo w miejscu tam, gdzie patrzy kamera, jeśli jest przed
## farmerem; po dłuższym bezruchu rozglądanie się na boki. W biegu głowa jak w animacji.
func _update_look(player: Player, next: StringName) -> void:
	var head := player.global_position + Vector3(0, 1.55, 0)
	var cam := player.camera
	var forward := -cam.global_basis.z
	var facing := (model as Node3D).global_basis.z
	var in_front := Vector2(forward.x, forward.z).normalized().dot(Vector2(facing.x, facing.z).normalized()) > 0.25
	_idle_time = _idle_time + _delta if next == &"Idle" else 0.0
	if player.is_aiming() and in_front:
		set_look_target(cam.global_position + forward * 20.0)
		return
	if next != &"Idle":
		set_look_target(null)
		return
	if _idle_time > GLANCE_AFTER:
		_glance_wait -= _delta
		if _glance_left > 0.0:
			_glance_left -= _delta
			set_look_target(_glance_point)
			return
		if _glance_wait <= 0.0:
			_glance_wait = _rng.randf_range(GLANCE_EVERY.x, GLANCE_EVERY.y)
			_glance_left = _rng.randf_range(GLANCE_HOLD.x, GLANCE_HOLD.y)
			var side := facing.rotated(Vector3.UP, deg_to_rad(_rng.randf_range(-65.0, 65.0)))
			_glance_point = head + side * 3.0 + Vector3(0, _rng.randf_range(-0.8, 1.2), 0)
	set_look_target(cam.global_position + forward * 20.0 if in_front else null)


func shoot() -> void:
	fire(&"shoot")
