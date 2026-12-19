class_name MimicCrew
extends Node
## The Mimic Crew (mini-boss Arki, etap 3 Mroźnych Szczytów, docs/Mrozne_Szczyty_etap3.md): jedna istota w kilku ciałach.
##   Faza 1: cztery skorupy (MimicShell) w korytarzu i komorach, w jednej jest rdzeń. Skaner pokazuje, w której (szew
##   świeci 5 s, ×1,5). Trafiona pusta pęka w chmurę szronu (−10 ciepła, mgła) i po 10 s wyrasta nowa. Co 90 obrażeń
##   w rdzeń gasną światła, a rdzeń przeskakuje do innej skorupy.
##   Faza 2 (poniżej 50%): rdzeń ucieka do sali reaktorów i pokazuje się bez przebrania (MimicTrue). Co 20 s wyrastają dwie
##   skorupy, które idą do farmera i pękają.

signal woke
signal phase_changed(phase: int)
signal defeated(at: Vector3)

const HEALTH := 360.0
const PHASE2 := 0.5
const SHELLS := 4
const JUMP_DAMAGE := 90.0
const REVEAL_MULT := 1.5
const REGROW := 10.0
const BOMB_GAP := 20.0
const CLOUD_RADIUS := 3.5
const CLOUD_CHILL := 10.0
const CLOUD_TIME := 3.0
const BLACKOUT := 1.5
const NOTICE := 9.0
## Miejsca skorup (lokalnie we wnętrzu Arki): pierścień i komory.
const SPOTS: Array[Vector3] = [Vector3(10.4, 0, 6.0), Vector3(-10.4, 0, 6.0), Vector3(0, 0, 21.0), Vector3(1.5, 0, 1.5), Vector3(12.0, 0, -2.0),
	Vector3(-11.6, 0, -3.0)]

var ark: FrozenArk
var player: Player
var health := HEALTH
var phase := 1
var dead := false
var engaged := false
var shells: Array[MimicShell] = []
var body: MimicTrue
## Mgła pękniętej skorupy na ekranie (0..1), czyta ją PeaksStage3.
var cloud := 0.0
## Wywołanie: zabierz ciepło (float).
var chill: Callable

var _since_jump := 0.0
var _regrow: Array[float] = []
var _bomb := 8.0


func setup(a: FrozenArk, p: Player) -> void:
	ark = a
	player = p
	ark.vented.connect(_on_vent)
	for k in SHELLS:
		_grow(SPOTS[k], k == SHELLS - 2)


func awake() -> bool:
	return engaged and not dead


func fraction() -> float:
	return health / HEALTH


func core_shell() -> MimicShell:
	for s in shells:
		if is_instance_valid(s) and s.core and not s.dead:
			return s
	return null


func _grow(at: Vector3, core: bool, bomb := false) -> MimicShell:
	var s := MimicShell.new()
	s.ark = ark
	s.core = core
	s.bomb = bomb
	s.hunting = engaged
	s.position = at + Vector3(0, 0.1, 0)
	s.rotation.y = randf() * TAU
	ark.interior.add_child(s)
	s.struck.connect(_on_struck)
	s.burst.connect(_on_burst)
	s.scanned.connect(func(_x: MimicShell) -> void: _engage())
	shells.append(s)
	return s


func _engage() -> void:
	if engaged:
		return
	engaged = true
	for s in shells:
		if is_instance_valid(s):
			s.hunting = true
	woke.emit()


func _on_struck(s: MimicShell, amount: float) -> void:
	_engage()
	if not s.core:
		s.shatter()
		return
	_damage(amount * (REVEAL_MULT if s.revealed > 0.0 else 1.0))
	if dead or phase == 2:
		return
	if _since_jump >= JUMP_DAMAGE:
		_jump(s)


func _damage(amount: float) -> void:
	if dead:
		return
	health = maxf(0.0, health - amount)
	_since_jump += amount
	if phase == 1 and health <= HEALTH * PHASE2:
		_reveal()
	elif health <= 0.0:
		_die()


## Światła gasną, rdzeń przeskakuje do innej skorupy (gdy innej nie ma, wyrasta nowa).
func _jump(from: MimicShell) -> void:
	_since_jump = 0.0
	ark.blackout = BLACKOUT
	from.core = false
	from.revealed = 0.0
	GameState.learn(&"mimic_crew", "jump")
	var others := shells.filter(func(s: MimicShell) -> bool: return is_instance_valid(s) and not s.dead and s != from)
	if others.is_empty():
		_grow(_dark_spot(), true)
	else:
		(others.pick_random() as MimicShell).core = true


func _on_burst(s: MimicShell) -> void:
	shells.erase(s)
	if player.global_position.distance_to(s.global_position) < CLOUD_RADIUS:
		cloud = 1.0
		if chill.is_valid():
			chill.call(CLOUD_CHILL)
		GameState.learn(&"mimic_crew", "cloud")
	if not s.bomb and phase == 1:
		_regrow.append(REGROW)


## Najciemniejsze miejsce: daleko od gracza.
func _dark_spot() -> Vector3:
	var p := ark.to_inside(player.global_position)
	var best := SPOTS[0]
	for q in SPOTS:
		if q.distance_to(p) > best.distance_to(p):
			best = q
	return best


func _reveal() -> void:
	phase = 2
	ark.blackout = BLACKOUT
	_regrow.clear()
	for s in shells.duplicate():
		if is_instance_valid(s):
			s.shatter()
	shells.clear()
	body = MimicTrue.new()
	body.ark = ark
	body.position = FrozenArk.REACTOR_ROOM + Vector3(2.0, 0.1, 0)
	ark.interior.add_child(body)
	body.struck.connect(_damage)
	phase_changed.emit(2)
	GameState.learn(&"mimic_crew", "true")


func _on_vent(i: int) -> void:
	if body and is_instance_valid(body) and not body.dead:
		if body.position.distance_to(FrozenArk.REACTORS[i]) < FrozenArk.VENT_RADIUS + 1.0:
			body.steam_stun()


func shot_fired(from: Vector3, to: Vector3, collider: Object) -> void:
	if collider is Node and (collider as Node).has_meta("reactor"):
		ark.vent(int((collider as Node).get_meta("reactor")))
	if body and is_instance_valid(body):
		body.shot(from, to)


func _die() -> void:
	dead = true
	var at := body.global_position if is_instance_valid(body) else player.global_position
	if is_instance_valid(body):
		body.finish()
	for s in shells.duplicate():
		if is_instance_valid(s):
			s.shatter()
	GameState.learn(&"mimic_crew", "kill")
	defeated.emit(at)


func _process(delta: float) -> void:
	cloud = move_toward(cloud, 0.0, delta / CLOUD_TIME)
	if dead or ark == null or not ark.inside:
		return
	if not engaged:
		for s in shells:
			if is_instance_valid(s) and s.global_position.distance_to(player.global_position) < NOTICE:
				_engage()
				break
	for i in range(_regrow.size() - 1, -1, -1):
		_regrow[i] -= delta
		if _regrow[i] <= 0.0:
			_regrow.remove_at(i)
			_grow(_dark_spot(), false)
	if phase == 2:
		_bomb -= delta
		if _bomb <= 0.0:
			_bomb = BOMB_GAP
			for k in 2:
				_grow(FrozenArk.ring_point(80.0 + 20.0 * k, FrozenArk.RING), false, true)
