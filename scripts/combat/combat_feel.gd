class_name CombatFeel
extends Node
## Odczucie trafienia: krótkie zatrzymanie (hitstop), wstrząs kamery, szerszy kąt przy dashu i zwolnienie czasu.
## Czas gry wraca do 1 sam, liczony w prawdziwych milisekundach, i przy wyjściu ze sceny.

var tuning: CombatTuning
var player: CombatPlayer
## Pauza panelu ma pierwszeństwo (ustawia arena).
var paused := false

var _stop_until := 0
var _slow_until := 0
var _slow := 1.0
var _trauma := 0.0
var _fov := 0.0
var _base_fov := 70.0


func setup(target: CombatPlayer) -> void:
	player = target
	tuning = target.tuning
	_base_fov = target.camera.fov
	target.dashed.connect(func() -> void: _fov = 1.0)


func impact(amount: float, killed: bool) -> void:
	var stop := _value("hitstop") * clampf(amount / 15.0, 0.3, 2.0) * (1.6 if killed else 1.0)
	_stop_until = maxi(_stop_until, Time.get_ticks_msec() + int(stop * 1000.0))
	shake(clampf(amount / 60.0, 0.08, 0.6) + (0.15 if killed else 0.0))


func shake(power: float) -> void:
	_trauma = minf(1.0, _trauma + power)


func slow(scale: float, seconds: float) -> void:
	_slow = scale
	_slow_until = Time.get_ticks_msec() + int(seconds * 1000.0)


func time_scale() -> float:
	var now := Time.get_ticks_msec()
	if now < _stop_until:
		return 0.05
	return _slow if now < _slow_until else 1.0


func _process(delta: float) -> void:
	if player == null or paused:
		return
	var real := delta / maxf(Engine.time_scale, 0.01)
	Engine.time_scale = time_scale()
	_trauma = maxf(0.0, _trauma - real * 2.2)
	_fov = maxf(0.0, _fov - real * 3.0)
	var power := _trauma * _trauma * _value("shake") * 0.35 * (1.0 - 0.9 * player.scope)
	player.camera.h_offset = randf_range(-1.0, 1.0) * power
	player.camera.v_offset = randf_range(-1.0, 1.0) * power
	player.camera.fov = player.scoped_fov(_base_fov + smoothstep(0.0, 1.0, _fov) * _value("fov"))


func _value(param: String) -> float:
	return tuning.value("feel", &"feel", param)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
