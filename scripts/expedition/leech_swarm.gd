class_name LeechSwarm
extends Node3D
## Pijawki przyssane do farmera (Bagna Mgieł, etap 1): najwyżej MAX, każda zabiera DRAIN Kondycji/s.
## Widać je na nogach i przedramieniu (przypięte do kości modelu, wiją się). Pozbyć się ich można:
##   - stojąc DRY_TIME s na suchym (kępa, korzeń, konar): odpadają wszystkie,
##   - dashem: odpada jedna,
##   - Boomshroomem obok siebie: odpadają wszystkie (pijawki w wodzie w zasięgu giną).
## `immune` (Waders): pijawki się nie przysysają. `self_detach` (Honey Tea): każda odpada sama po tylu sekundach.

signal attached_changed(count: int)

const MAX := 5
const DRAIN := 0.6
const DRY_TIME := 3.0
const BOOM_REACH := 1.5
## Miejsca na ciele: kość (nazwa z profilu humanoida, model podaje swoją przez Player.bone_name),
## przesunięcie od osi kości (lokalnie), obrót wokół kości.
const SLOTS := [
	[&"LeftLowerLeg", Vector3(0.07, 0.18, 0.06), 0.4],
	[&"RightLowerLeg", Vector3(-0.07, 0.24, 0.05), -0.5],
	[&"LeftUpperLeg", Vector3(0.09, 0.2, -0.05), 2.4],
	[&"RightUpperLeg", Vector3(-0.08, 0.15, 0.08), -0.2],
	[&"RightLowerArm", Vector3(0.05, 0.12, 0.04), 1.2],
]

var player: Player
var terrain: MarshTerrain
var immune := false
var self_detach := 0.0
## Do testów: ile pijawek odpadło i dlaczego.
var shaken := {"dry": 0, "dash": 0, "boom": 0, "tea": 0}

var _slots: Array[Node3D] = []
var _attached: Array = []  # [indeks miejsca, model, czas przyssania (s)]
var _dry := 0.0
var _was_dashing := false


func setup(p: Player, t: MarshTerrain) -> void:
	player = p
	terrain = t
	add_to_group("leeches")
	player.model_changed.connect(_on_model_changed)
	_build_slots()


## Nowy model farmera (F7): nowe miejsca na jego kościach, przyssane pijawki przechodzą na nie.
func _on_model_changed() -> void:
	var old := _slots.duplicate()
	_build_slots()
	for entry: Array in _attached:
		var model: Node3D = entry[1]
		model.reparent(_slots[entry[0]], false)
	for holder: Node3D in old:
		if is_instance_valid(holder) and holder.get_parent() is BoneAttachment3D:
			holder.get_parent().queue_free()


func _build_slots() -> void:
	_slots.clear()
	var skeleton: Skeleton3D = null
	var model := player.get_node_or_null("Visual/Model")
	if model:
		var found := model.find_children("*", "Skeleton3D", true, false)
		skeleton = found[0] as Skeleton3D if not found.is_empty() else null
	for slot: Array in SLOTS:
		var holder: Node3D
		var bone := player.bone_name(slot[0])
		if skeleton and skeleton.find_bone(bone) >= 0:
			var ba := BoneAttachment3D.new()
			ba.bone_name = bone
			skeleton.add_child(ba)
			holder = ba
		else:
			holder = Node3D.new()
			player.add_child(holder)
			holder.position = Vector3(0, 0.5, 0)
		var mount := Node3D.new()
		mount.position = slot[1]
		# Pijawka wzdłuż kości (model: głowa z przodu, +Z), obrócona wokół niej.
		mount.basis = Basis(Vector3.UP, float(slot[2])) * Basis(Vector3.RIGHT, -PI * 0.5)
		holder.add_child(mount)
		_slots.append(mount)


func count() -> int:
	return _attached.size()


## Farmer stoi w wodzie (nie na kępie, korzeniu ani konarze).
func player_in_water() -> bool:
	if player == null or terrain == null:
		return false
	var p := player.global_position
	return terrain.water_depth(p.x, p.z) > 0.05 and p.y < MarshTerrain.WATER_Y + 0.35


func can_attach() -> bool:
	return not immune and _attached.size() < MAX and player != null and player.health > 0.0


func attach() -> bool:
	if not can_attach():
		return false
	var used := _attached.map(func(a: Array) -> int: return a[0])
	var slot := 0
	while slot in used:
		slot += 1
	var model := Leech.MODEL.instantiate() as Node3D
	model.scale = Vector3(2.2, 2.0, 1.0) * randf_range(0.9, 1.15)  # grube, żeby było widać na nogach
	_slots[slot].add_child(model)
	MarshProps.apply(model, "leech")
	_attached.append([slot, model, 0.0])
	Sfx.play(&"bite", player.global_position)
	GameState.learn(&"leech", "attach")
	attached_changed.emit(_attached.size())
	return true


func _physics_process(delta: float) -> void:
	if _attached.is_empty() or player == null:
		_dry = 0.0
		_was_dashing = player.is_dashing() if player else false
		return
	if player.health > 0.0:
		player.take_enemy_damage(DRAIN * _attached.size() * delta, Vector3.INF, true)
	if self_detach > 0.0:  # Honey Tea: najstarsze odpadają same
		for entry: Array in _attached:
			entry[2] = float(entry[2]) + delta
		var old := _attached.filter(func(e: Array) -> bool: return float(e[2]) >= self_detach).size()
		if old > 0:
			_attached.sort_custom(func(a: Array, b: Array) -> bool: return float(a[2]) < float(b[2]))
			detach(old, "tea")
			if _attached.is_empty():
				return
	var dashing := player.is_dashing()
	if dashing and not _was_dashing:
		detach(1, "dash")
	_was_dashing = dashing
	if player_in_water():
		_dry = 0.0
	else:
		_dry += delta
		if _dry >= DRY_TIME:
			detach(_attached.size(), "dry")
			_dry = 0.0


## Boomshroom: jeśli wybuch był blisko farmera, odpadają wszystkie.
func on_boom(at: Vector3, boom_radius: float) -> int:
	if player == null or _attached.is_empty():
		return 0
	if Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() <= boom_radius + BOOM_REACH:
		var n := _attached.size()
		detach(n, "boom")
		return n
	return 0


## Odpada `n` pijawek (ostatnio przyssane pierwsze): spadają na ziemię albo do wody i znikają.
func detach(n: int, reason: String) -> void:
	for i in mini(n, _attached.size()):
		var entry: Array = _attached.pop_back()
		var model: Node3D = entry[1]
		var at := model.global_transform
		model.get_parent().remove_child(model)
		get_parent().add_child(model)
		model.global_transform = at
		var floor_y := MarshTerrain.WATER_Y
		if terrain:
			floor_y = maxf(terrain.mesh_height_at(at.origin.x, at.origin.z), MarshTerrain.WATER_Y)
		var tween := model.create_tween()
		tween.tween_property(model, "global_position:y", minf(floor_y, at.origin.y), 0.35).set_ease(Tween.EASE_IN)
		tween.tween_property(model, "scale", Vector3.ONE * 0.01, 0.6)
		tween.tween_callback(model.queue_free)
		shaken[reason] = int(shaken.get(reason, 0)) + 1
	if n > 0:
		GameState.learn(&"leech", "shake")
		Effects.burst(get_parent(), player.global_position + Vector3(0, 0.5, 0), Color(0.45, 0.2, 0.08), 8)
		attached_changed.emit(_attached.size())
