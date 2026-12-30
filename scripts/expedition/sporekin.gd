class_name Sporekin
extends StaticBody3D
## Sporekin: krępy, uśmiechnięty ludek z bagien (grzybki rosną mu na plecionym ponczu).
## Stoi w wiosce, kołysze się, odwraca do gracza, który podejdzie, i "mówi" dymkami z emocjami.
## Handlarz (z lampionem) otwiera handel: E przy nim.
##
## Nowy wygląd lasu: leśne Sporekiny (ForestFolk) i dziadek krzak, który jest handlarzem i nie odchodzi od ogniska.
## Reszta chodzi po placu, śpiewa, mruga, a przestraszona (strzał, biegnący gracz, stwór w pobliżu) zamyka płaszcz i udaje krzaczek.

## Ścieżki modeli zamiast preload: model wczytuje się przy pierwszym stworze, a nie przy kompilacji
## każdego skryptu, który odwołuje się do tej klasy (inaczej łąka wczytywała modele lasu i bagna).
const MODELS := [
	"res://art/models/forest/sporekin_0.glb",
	"res://art/models/forest/sporekin_1.glb",
	"res://art/models/forest/sporekin_2.glb",
	"res://art/models/forest/sporekin_3.glb",
]
const MOODS := ["!", "?", "♪", "♥", "~", ":)"]
const LOOK_RANGE := 9.0
const FOLK := preload("res://scripts/fx/forest_folk.gd")
## Liczby nowych Sporekinów.
const TUNE := {
	"walk": 0.9, "turn": 4.0, "step_rate": 7.5,
	"rest": Vector2(3.0, 8.0),  # s między spacerami
	"stop_near": 4.5,  # gdy gracz jest bliżej, staje i patrzy
	"shot": 16.0, "rush": 4.0, "beast": 11.0,  # z ilu metrów boi się strzału, biegnącego gracza i stwora
	"hide": Vector2(3.0, 5.0),  # s w przebraniu krzaczka
	"sing": 2.6, "far": 60.0,
}

@export var variant := 0
@export var trader := false
## Tylko nowy wygląd: "moss", "twig", "leafy", "sprout" albo "elder". Puste = stary model.
var kind := ""
## Plac, po którym chodzi: środek, promień i wysokość ziemi (x, z) -> y.
var plaza := Vector3.ZERO
var plaza_radius := 0.0
var ground: Callable

var _model: Node3D
var _bubble: Label3D
var _t := 0.0
var _talk := 0.0
var _phase := 0.0
var _base_yaw := 0.0
var _folk: MeshInstance3D
var _weights := {}
var _goal := Vector3.INF
var _rest := 0.0
var _pace := 0.0
var _hide := 0.0
var _sing := 0.0
var _blink := 0.0
var _calm := 0.0  # świeżo po strachu nie boi się znowu od razu


func _ready() -> void:
	add_to_group("sporekin")
	collision_layer = 1 | 4
	collision_mask = 0
	var shape := CapsuleShape3D.new()
	shape.radius = 0.75 if kind == "elder" else 0.4
	shape.height = 1.5
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = 0.75
	add_child(cs)
	if kind != "":
		_model = Node3D.new()
		add_child(_model)
		_folk = MeshInstance3D.new()
		_folk.mesh = FOLK.moving(kind)
		_folk.extra_cull_margin = 0.5
		_model.add_child(_folk)
		_make_bubble(FOLK.SHAPES[kind]["tall"] + (1.0 if kind == "elder" else 0.65))
		_rest = randf_range(0.5, 4.0)
		_blink = randf_range(1.0, 5.0)
		return
	# Handlarz ma lampion (model 0), reszta: modele 1-3.
	var model: PackedScene = load(MODELS[0] if trader else MODELS[1 + posmod(variant, 3)])
	_model = model.instantiate() as Node3D
	add_child(_model)
	ForestProps.apply(_model, "sporekin")
	_make_bubble(1.95)


func _make_bubble(height: float) -> void:
	_bubble = Label3D.new()
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.font_size = 72
	_bubble.outline_size = 14
	_bubble.modulate = Color(1.0, 0.95, 0.8)
	_bubble.position.y = height
	_bubble.visible = false
	add_child(_bubble)
	_phase = randf() * TAU
	_base_yaw = rotation.y
	_talk = randf_range(2.0, 6.0)


func get_scan_info() -> Dictionary:
	return {"id": &"sporekin", "name": "Sporekin Trader" if trader else "Sporekin"}


func _process(delta: float) -> void:
	_t += delta
	if kind != "":
		_live(delta)
		return
	# Kołysanie z nogi na nogę i oddech.
	_model.rotation.z = sin(_t * 1.6 + _phase) * 0.05
	_model.scale = Vector3(1.0, 1.0 + sin(_t * 2.2 + _phase) * 0.02, 1.0)
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var target_yaw := _base_yaw
	if player:
		var to := player.global_position - global_position
		to.y = 0.0
		if to.length() < LOOK_RANGE:
			target_yaw = atan2(to.x, to.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, minf(delta * 3.0, 1.0))
	# Dymki z emocjami co jakiś czas (częściej, gdy gracz jest blisko).
	_talk -= delta * (2.0 if player and player.global_position.distance_to(global_position) < LOOK_RANGE else 1.0)
	if _talk <= 0.0:
		say(MOODS.pick_random())
		_talk = randf_range(4.0, 9.0)


func say(text: String) -> void:
	if kind != "":
		var player := get_tree().get_first_node_in_group("player") as Node3D
		if _hide > 0.0 and text != "!":
			return  # krzaczki nie gadają
		if text == "♪":
			_sing = TUNE["sing"]
			if player and player.global_position.distance_to(global_position) < 14.0:
				Sfx.play(&"chime", global_position, 0.25)
	_bubble.text = text
	_bubble.visible = true
	_bubble.scale = Vector3.ONE * 0.3
	var tw := create_tween()
	tw.tween_property(_bubble, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.6)
	tw.tween_callback(func() -> void: _bubble.visible = false)
	# Podskok przy mówieniu.
	var hop := create_tween()
	hop.tween_property(_model, "position:y", 0.12, 0.12)
	hop.tween_property(_model, "position:y", 0.0, 0.18)


# --- Nowy wygląd: leśne Sporekiny ----------------------------------------------------------------------------

func hiding() -> bool:
	return _hide > 0.0


func walking() -> bool:
	return _pace > 0.1


## Zamyka płaszcz i udaje krzaczek.
func scare(seconds := -1.0) -> void:
	if kind == "":
		return
	if _hide <= 0.0:
		say("!")
		Sfx.play(&"plant", global_position, 0.2)
	_hide = maxf(_hide, seconds if seconds > 0.0 else randf_range(TUNE["hide"].x, TUNE["hide"].y))
	_sing = 0.0
	_goal = Vector3.INF


## Strzał w pobliżu (woła wyprawa).
func hear_shot(from: Vector3, to: Vector3) -> void:
	if Geometry3D.get_closest_point_to_segment(global_position, from, to).distance_to(global_position) < float(TUNE["shot"]):
		scare()


func _live(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	var away := player.global_position.distance_to(global_position) if player else INF
	if away > float(TUNE["far"]):
		return
	_hide = maxf(0.0, _hide - delta)
	_sing = maxf(0.0, _sing - delta)
	_calm = 5.0 if _hide > 0.0 else maxf(0.0, _calm - delta)
	if _hide <= 0.0 and _calm <= 0.0 and _danger(player, away):
		scare()
	# Dymki jak dotąd, częściej przy graczu.
	_talk -= delta * (2.0 if away < LOOK_RANGE else 1.0)
	if _talk <= 0.0:
		say(MOODS.pick_random())
		_talk = randf_range(4.0, 9.0)
	var yaw := _base_yaw
	var speed := 0.0
	if _hide > 0.0 or _sing > 0.0 or away < float(TUNE["stop_near"]):
		if away < LOOK_RANGE:
			yaw = _toward_yaw(player.global_position)
	elif _goal != Vector3.INF:
		var to := _goal - global_position
		to.y = 0.0
		yaw = atan2(to.x, to.z)
		_base_yaw = yaw
		if to.length() < 0.25 or not _free_way(global_position + to.limit_length(0.9)):
			_goal = Vector3.INF
			_rest = randf_range(TUNE["rest"].x, TUNE["rest"].y)
		elif absf(angle_difference(rotation.y, yaw)) < 0.7:
			speed = TUNE["walk"]
	else:
		if away < LOOK_RANGE:
			yaw = _toward_yaw(player.global_position)
		_rest -= delta
		if _rest <= 0.0:
			_pick_goal()
	rotation.y = lerp_angle(rotation.y, yaw, minf(delta * float(TUNE["turn"]), 1.0))
	_pace = move_toward(_pace, speed, delta * 4.0)
	if _pace > 0.0:
		var next := global_position + Vector3(sin(rotation.y), 0, cos(rotation.y)) * _pace * delta
		next.y = float(ground.call(next.x, next.z)) if ground.is_valid() else next.y
		global_position = next
	# Mrugnięcie: 0,16 s co kilka sekund, także w przebraniu.
	_blink -= delta
	if _blink < -0.16:
		_blink = randf_range(1.5, 6.0)
	var stride := sin(_t * float(TUNE["step_rate"])) * _pace / float(TUNE["walk"])
	_weigh("fear", 1.0 if _hide > 0.0 else 0.0, delta * 7.0)
	_weigh("sing", (0.85 + 0.15 * sin(_t * 7.0)) if _sing > 0.0 else 0.0, delta * 5.0)
	_weigh("right", maxf(stride, 0.0), 1.0)
	_weigh("left", maxf(-stride, 0.0), 1.0)
	_weigh("blink", sin(PI * clampf(-_blink / 0.16, 0.0, 1.0)) if _sing <= 0.0 else 0.0, 1.0)
	# Kołysanie: w marszu na boki, w śpiewie szerzej, w strachu drży.
	var rock := 0.05 * sin(_t * 1.6 + _phase)
	if _sing > 0.0:
		rock = 0.09 * sin(_t * 3.5)
	elif _hide > 0.0:
		rock = 0.012 * sin(_t * 34.0)
	_model.rotation.z = lerpf(_model.rotation.z, rock + 0.07 * stride, minf(delta * 10.0, 1.0))
	_model.scale = Vector3(1.0, 1.0 + sin(_t * 2.2 + _phase) * 0.02, 1.0)


func _weigh(move: String, goal: float, step: float) -> void:
	var now: float = _weights.get(move, 0.0)
	var next := move_toward(now, goal, step)
	if next != now:
		_weights[move] = next
		_folk.set("blend_shapes/" + move, next)


func _toward_yaw(at: Vector3) -> float:
	return atan2(at.x - global_position.x, at.z - global_position.z)


## Boi się stwora w pobliżu i gracza, który na niego biegnie. Dziadek boi się tylko strzałów.
func _danger(player: Player, away: float) -> bool:
	if kind == "elder":
		return false
	if player and away < float(TUNE["rush"]) and player.sprinting and player.velocity.dot(global_position - player.global_position) > 0.0:
		return true
	if Engine.get_process_frames() % 20 != get_instance_id() % 20:
		return false
	for c: Node3D in get_tree().get_nodes_in_group("forest_creature"):
		if c.global_position.distance_to(global_position) < float(TUNE["beast"]) and not c.get("dead"):
			return true
	return false


func _pick_goal() -> void:
	_rest = randf_range(TUNE["rest"].x, TUNE["rest"].y)
	if kind == "elder" or plaza_radius <= 0.0:
		return
	for attempt in 6:
		var p := plaza + Vector3.FORWARD.rotated(Vector3.UP, randf_range(0, TAU)) * randf_range(2.6, plaza_radius)
		var flat := Vector2(p.x, p.z)
		var here := Vector2(global_position.x, global_position.z)
		var fire := Vector2(plaza.x, plaza.z)
		if flat.distance_to(here) < 1.5 or Geometry2D.get_closest_point_to_segment(fire, here, flat).distance_to(fire) < 1.7:
			continue
		if _free_way(p):
			_goal = p
			return


## Czy droga jest wolna: chatki, lampiony, tabliczka, inni i gracz.
func _free_way(to: Vector3) -> bool:
	var from := global_position + Vector3(0, 0.7, 0)
	to = Vector3(to.x, (float(ground.call(to.x, to.z)) if ground.is_valid() else to.y) + 0.7, to.z)
	var side := (to - from).cross(Vector3.UP).normalized() * 0.4
	for off: Vector3 in [Vector3.ZERO, side, -side]:
		if not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from + off, to + off, 1 | 2, [get_rid()])).is_empty():
			return false
	return true
