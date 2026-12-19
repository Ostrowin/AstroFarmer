class_name RimeWeb
extends StaticBody3D
## Szronowa sieć Rimeweavera nad szczeliną (etap 3 Mroźnych Szczytów): most, po którym da się przejść, ale lepki.
## Na sieci ruch ×0,6, a kto stoi na niej 2 s, przykleja się (1 dash uwalnia). Zostaje do końca wyprawy.
## Oś X wzdłuż szczeliny, Z w poprzek. Spowolnienie nakłada PeaksStage3 (slow_at), przyklejenie sieć sama.

const SIZE := Vector3(4.5, 0.16, 5.0)
const SLOW := 0.6
const STICK_TIME := 2.0

var stuck := false

var _on := 0.0
var _at := Vector3.ZERO
var _was_dashing := false


func _ready() -> void:
	add_to_group("rime_web")
	collision_layer = 1
	collision_mask = 0
	var box := BoxShape3D.new()
	box.size = SIZE
	var cs := CollisionShape3D.new()
	cs.shape = box
	cs.position.y = -0.1
	add_child(cs)
	var model := PeaksProps.instance("web")
	add_child(model)
	model.scale = Vector3(0.05, 1.0, 0.05)
	create_tween().tween_property(model, "scale", Vector3.ONE, 1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func get_scan_info() -> Dictionary:
	return {"id": &"rime_web", "name": "Rime Web"}


func supports(p: Vector3) -> bool:
	var q := to_local(p)
	return absf(q.x) < SIZE.x * 0.5 and absf(q.z) < SIZE.z * 0.5 and q.y > -0.5 and q.y < 0.9


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	if stuck and not supports(player.global_position) and player.global_position.distance_to(_at) > 3.0:
		stuck = false  # przeniesiony gdzie indziej (nowa szczelina, odrzut)
		_on = 0.0
	if stuck:
		player.global_position = Vector3(_at.x, player.global_position.y, _at.z)
		player.velocity.x = 0.0
		player.velocity.z = 0.0
		var dashing := player.is_dashing()
		if dashing and not _was_dashing:
			stuck = false
			_on = -1.0  # chwila na zejście
			GameState.learn(&"rime_web", "free")
			Effects.burst(get_parent(), player.global_position + Vector3(0, 0.4, 0), Color(0.9, 0.96, 1.0), 16)
		_was_dashing = dashing
		return
	if supports(player.global_position):
		if _on <= 0.0 and _on + delta > 0.0:
			GameState.learn(&"rime_web", "cross")
		_on += delta
		if _on >= STICK_TIME:
			stuck = true
			_was_dashing = player.is_dashing()
			_at = player.global_position
			GameState.learn(&"rime_web", "stick")
	else:
		_on = 0.0
