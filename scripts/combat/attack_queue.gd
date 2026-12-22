class_name AttackQueue
extends Node
## Kolejka do ataku (zasada „queue” na arenie): naraz atakuje najwyżej `attackers` wrogów, a kolejne pozwolenia dzieli
## `gap` sekund. Reszta krąży wokół gracza. Pierwszeństwo ma ten, kto czeka najdłużej; wróg poza ekranem czeka dłużej.
## Wróg pyta przez ForestCreature._may_attack(); pozwolenie dostaje najwcześniej w następnym kroku fizyki.

## Tyle sekund ma wybrany wróg, żeby zacząć atak; potem oddaje kolejkę.
const HOLD := 2.5
## O tyle sekund później przychodzi kolej na wroga, którego gracz nie widzi.
const UNSEEN_DELAY := 2.0
## Tyle sekund liczy się pytanie: Shardskipper pyta tylko między koziołkami.
const ASK_TIME := 0.8

var lab: Node3D
var player: CombatPlayer

## Wróg -> {"age": s od pozwolenia, "started": czy zaczął atak}.
var _holders := {}
## Wróg -> do kiedy liczy się jego pytanie.
var _asking := {}
## Wróg -> chwila, od której czeka na swoją kolej.
var _since := {}
var _time := 0.0
var _gap := 0.0


func setup(target: Node3D) -> void:
	lab = target
	player = lab.get("player")
	process_physics_priority = -10  # przed wrogami


func is_on() -> bool:
	return player.tuning.rule_on(&"queue")


## Pytanie wroga, który chce zaatakować.
func ask(enemy: ForestCreature) -> bool:
	if _holders.has(enemy):
		return true
	_asking[enemy] = _time + ASK_TIME
	if not _since.has(enemy):
		_since[enemy] = _time
	return false


func holders() -> Array:
	return _holders.keys()


func _physics_process(delta: float) -> void:
	_time += delta
	_gap = maxf(0.0, _gap - delta)
	var on := is_on()
	var tell := player.tuning.value("rule", &"tells", "length") if player.tuning.rule_on(&"tells") else 0.0
	var alive: Array[Node] = lab.call("spawned")
	for e: ForestCreature in alive:
		e.attack_gate = ask if on else Callable()
		e.tell_min = tell
	if not on:
		_holders.clear()
		_asking.clear()
		_since.clear()
		return
	for table: Dictionary in [_holders, _since, _asking]:
		for e: Variant in table.keys():
			if not is_instance_valid(e) or not e in alive:
				table.erase(e)
	for e: ForestCreature in _holders.keys():
		var h: Dictionary = _holders[e]
		h["age"] += delta
		var attacking := e.attack_tell() >= 0.0
		if e.is_stunned() or (h["started"] and not attacking) or (not h["started"] and not attacking and h["age"] > HOLD):
			_holders.erase(e)
			_since[e] = _time  # na koniec kolejki
		elif attacking:
			h["started"] = true
	# Kto zaczął bez pozwolenia (np. przed włączeniem zasady albo po ogłuszeniu), też zajmuje miejsce.
	var busy := _holders.size()
	for e: ForestCreature in alive:
		if not _holders.has(e) and e.attack_tell() >= 0.0:
			busy += 1
	if _gap <= 0.0 and busy < int(player.tuning.value("rule", &"queue", "attackers")):
		var best: ForestCreature = null
		var best_wait := -INF
		for e: ForestCreature in _asking:
			if _asking[e] < _time or e.is_stunned():
				continue
			var wait: float = _time - _since[e] - (0.0 if player.camera.is_position_in_frustum(e.global_position + Vector3(0, 0.6, 0)) else UNSEEN_DELAY)
			if wait > best_wait:
				best_wait = wait
				best = e
		if best:
			_asking.erase(best)
			_holders[best] = {"age": 0.0, "started": false}
			_gap = player.tuning.value("rule", &"queue", "gap")
