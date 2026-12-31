class_name Spindler
extends GiantSpider
## Spindler: wielki pająk z pajęczego obszaru lasu (4,7 m). Trzy na wyprawę; zabite nie wracają, bo nikt ich nie dosyła.
## Stoi nieruchomo, rusza, gdy gracz podejdzie albo strzeli. Podnosi szczudło, na ziemi pojawia się czerwony krąg,
## potem bije i na chwilę grzęźnie: to dobry moment na strzał w świecący worek pod ciałem.

enum State { STILL, CHASE, WINDUP, STUCK, BACK }

## Wszystkie liczby Spindlera. Pierwsza wersja, do strojenia przez autora.
const TUNE := {
	"health": 240.0,
	"notice": 12.0,  # z ilu metrów zauważa gracza
	"leave": 17.0,  # ile metrów poza obszarem odpuszcza
	"speed": 4.8,
	"turn": 3.4,
	"reach": 4.6,  # z ilu metrów bije
	"windup": 0.75,
	"aim_until": 0.65,  # przez jaką część zamachu jeszcze celuje
	"lead": 0.45,  # ile sekund ruchu gracza przewiduje: samo bieganie po prostej nie wystarczy
	"apart": 0.45,  # tyle sekund dzieli zamachy dwóch Spindlerów, żeby każdy krąg dało się zauważyć
	"alarm": 24.0,  # w tym promieniu obudzony budzi pozostałe
	"stab": 0.12,
	"radius": 1.25,
	"damage": 22.0,
	"stuck": 0.85,
	"rest": 0.45,
	"angry": 6.0,  # tyle sekund broni się trafiony w czasie walki z Królową
	"fiber": 2,
}

var state: State = State.STILL
var hits := 0
var stabs := 0
## Królowa walczy: Spindlery wracają na swoje miejsca i się nie dołączają, żeby walka była czytelna. Trafiony broni się chwilę.
var hush := false
var den := Vector3.ZERO

var _timer := 0.0
var _rest := 0.0
var _angry := 0.0
var _leg := 0
var _aim := Vector3.ZERO
var _from := Vector3.ZERO
var _t := randf() * 9.0


func _ready() -> void:
	max_health = TUNE["health"]
	super._ready()
	add_to_group("spindler")


func scan_id() -> StringName:
	return &"spindler"


func scan_name() -> String:
	return "Spindler"


func crit_spot() -> Array:
	return [_core, Vector3.ZERO, SHAPES.SPINDLER_CORE_R * 1.15]


func _build() -> void:
	_capsule(0.85, 1.0, 4.6)
	_make_rig("spindler", SpiderRig.spindler_points(), SHAPES.SPINDLER_THICK, SHAPES.SPINDLER_CORE)
	_add_mesh("spindler")
	rig.stride = 0.95
	rig.step_time = 0.2
	rig.step_lift = 0.7


func attack_tell() -> float:
	return clampf(1.0 - _timer / float(TUNE["windup"]), 0.0, 1.0) if state == State.WINDUP else -1.0


func attack_zone() -> Array:
	return [_aim, TUNE["radius"]] if state == State.WINDUP else []


func awake() -> bool:
	return state != State.STILL and state != State.BACK


func _on_hit() -> void:
	_angry = TUNE["angry"]
	if not awake():
		_wake()


## Budzi się i alarmuje pozostałe: walczy się z grupą, a nie po kolei z każdym.
func _wake() -> void:
	state = State.CHASE
	_rest = 0.4
	Sfx.play(&"roar", global_position, 0.25)
	if hush:
		return
	for s: Spindler in _others():
		if s.state == State.STILL and not s.hush and s.global_position.distance_to(global_position) < float(TUNE["alarm"]):
			s.state = State.CHASE
			s._rest = 0.9


func _others() -> Array:
	return get_tree().get_nodes_in_group("spindler").filter(func(s: Spindler) -> bool: return s != self and not s.dead)


## Naraz zamachują się najwyżej dwa i nigdy w tej samej chwili.
func _my_turn() -> bool:
	var busy := 0
	for s: Spindler in _others():
		if s.state == State.WINDUP:
			busy += 1
			if s._timer > float(TUNE["windup"]) - float(TUNE["apart"]):
				return false
	return busy < 2


func _physics_process(delta: float) -> void:
	_t += delta
	_stun = maxf(0.0, _stun - delta)
	_trap = maxf(0.0, _trap - delta)
	if dead:
		_walk(Vector3.ZERO, delta)
		return
	var player := _player()
	if player == null:
		return
	var to := _flat(player.global_position - global_position)
	if not awake() and to.length() > 90.0:
		return  # daleko i w spokoju: nic nie liczy
	var move := Vector3.ZERO
	_rest = maxf(0.0, _rest - delta)
	_angry = maxf(0.0, _angry - delta)
	if is_stunned():
		if state == State.WINDUP:
			_let_go()
			state = State.CHASE
		_walk(Vector3.ZERO, delta)
		return
	match state:
		State.STILL, State.BACK:
			if to.length() < float(TUNE["notice"]) and not hush:
				_wake()
			elif state == State.BACK:
				_turn_to(den, delta, TUNE["turn"])
				move = _flat(den - global_position).limit_length(1.0) * float(TUNE["speed"]) * 0.7
				if _flat(den - global_position).length() < 1.0:
					state = State.STILL
		State.CHASE:
			_turn_to(player.global_position, delta, TUNE["turn"])
			if (hush and _angry <= 0.0) or _flat(player.global_position - home).length() > home_radius + float(TUNE["leave"]):
				state = State.BACK
			elif to.length() < float(TUNE["reach"]) and _rest <= 0.0 and _may_attack() and _my_turn():
				_start(player)
			elif to.length() > float(TUNE["reach"]) * 0.9:  # zachodzi z boku, żeby trójka nie stała w jednym miejscu
				var side := 0.6 * smoothstep(4.0, 7.0, to.length()) * _wait_side
				move = to.normalized().rotated(Vector3.UP, side) * float(TUNE["speed"])
			elif to.length() < 1.6:  # gracz stoi pod nim: odsuwa się, żeby móc uderzyć
				move = -to.normalized() * float(TUNE["speed"]) * 0.6
			else:  # między ciosami krąży, więc trudniej celować w worek
				move = _circle_dir(to, 3.6) * float(TUNE["speed"]) * 0.5
		State.WINDUP:
			_timer -= delta
			var k := attack_tell()
			if k < float(TUNE["aim_until"]):
				var goal := player.global_position + _flat(player.velocity).limit_length(6.0) * float(TUNE["lead"])
				_aim = _aim.lerp(goal, 1.0 - exp(-delta * 9.0))
				_aim = rig.reach_to(_leg, Vector3(_aim.x, _ground(_aim.x, _aim.z), _aim.z))
			_show_mark(_aim, TUNE["radius"], k)
			var high := _from.lerp(_aim, 0.35) + Vector3(0, 3.4, 0)
			if _timer > float(TUNE["stab"]):
				rig.legs[_leg]["held"] = _from.lerp(high, smoothstep(0.0, 0.75, k))
			else:
				rig.legs[_leg]["held"] = high.lerp(_aim, 1.0 - maxf(_timer, 0.0) / float(TUNE["stab"]))
			if _timer <= 0.0:
				_stab(player)
		State.STUCK:
			_timer -= delta
			if _timer <= 0.0:
				_let_go()
				_rest = TUNE["rest"]
				state = State.CHASE
	_walk(move, delta)


## Bije tą nogą, która jest najbliżej gracza.
func _start(player: Player) -> void:
	var best := INF
	for k in rig.legs.size():
		var away := _flat((rig.legs[k]["foot"] as Vector3) - player.global_position).length()
		if away < best:
			best = away
			_leg = k
	_from = rig.legs[_leg]["foot"]
	_aim = rig.reach_to(_leg, player.global_position)
	_timer = _tell_time(TUNE["windup"])
	state = State.WINDUP
	Sfx.play(&"dash", global_position, 0.1)


func _stab(player: Player) -> void:
	stabs += 1
	_mark.visible = false
	rig.legs[_leg]["held"] = _aim
	Sfx.play(&"snap", _aim)
	Effects.burst(get_parent(), _aim + Vector3(0, 0.3, 0), Color(0.6, 0.45, 0.8), 14)
	if _flat(player.global_position - _aim).length() < float(TUNE["radius"]) + 0.3 and absf(player.global_position.y - _aim.y) < 1.8:
		hits += 1
		_hurt(player, TUNE["damage"])
	_timer = TUNE["stuck"]
	state = State.STUCK


func _let_go() -> void:
	_mark.visible = false
	rig.legs[_leg]["held"] = Vector3.INF


func _fall_depth() -> float:
	return 1.35


func _drop_entry() -> Dictionary:
	return Pickup.entry_for(&"mycelium_fiber", TUNE["fiber"])
