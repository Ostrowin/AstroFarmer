class_name BogBasilisk
extends ForestCreature
## Bog Basilisk (Bagna Mgieł, etap 1): jaszczur (ok. 4,5 m z ogonem) z fioletowym grzebieniem, biega po wodzie
## (i po lądzie) zygzakiem ku graczowi. **Spojrzenie:** dopóki gracz patrzy na niego (jest w kadrze, blisko środka
## ekranu, do GAZE_RANGE m i nic go nie zasłania), gracz zwalnia do ×0,4, a oczy bazyliszka rozbłyskują.
## Z bliska ugryzienie 18. Walczy się bokiem: odwrócić wzrok, strzelać, Snapper go łapie. 90 Kondycji.
## Łup: Toxin Gland (z szansą).

const MODEL := preload("res://art/models/marsh/basilisk.glb")
const SPEED := 6.0
const BITE_DAMAGE := 18.0
const BITE_RANGE := 2.4
const WINDUP := 0.4
const COOLDOWN := 1.5
const GAZE_RANGE := 30.0
const GAZE_CONE := 0.86   # cos kąta od środka kadru (ok. 30°)
const GAZE_SLOW := 0.4
const DROP_CHANCE := 0.4

var bites := 0
var gazing := false

var _t := 0.0
var _windup := -1.0
var _cooldown := 0.0
var _zig := 0.0
var _eyes: Array[ShaderMaterial] = []
var _splash_t := 0.0


func _ready() -> void:
	max_health = 90.0
	super._ready()
	collision_mask = 0  # ruch liczony ręcznie: po wodzie i po lądzie
	_zig = randf() * TAU


func scan_id() -> StringName:
	return &"bog_basilisk"


func scan_name() -> String:
	return "Bog Basilisk"


func _build() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.5
	shape.height = 3.2
	var col := CollisionShape3D.new()
	col.shape = shape
	col.rotation.x = PI * 0.5
	col.position = Vector3(0, 1.1, 0.2)
	add_child(col)
	_model = MODEL.instantiate() as Node3D
	add_child(_model)
	MarshProps.apply(_model, "basilisk")
	for mi in _model.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		for i in m3.mesh.get_surface_count():
			var src := m3.mesh.surface_get_material(i)
			if src and src.resource_name.begins_with("GazeEye"):
				var m := (m3.get_surface_override_material(i) as ShaderMaterial).duplicate() as ShaderMaterial
				m3.set_surface_override_material(i, m)
				_eyes.append(m)


func _drop_entry() -> Dictionary:
	return Pickup.entry_for(&"toxin_gland", 1) if randf() < DROP_CHANCE else {}


func _death_effect() -> void:
	Effects.burst(get_parent(), global_position + Vector3(0, 0.8, 0), Color(0.6, 0.3, 0.9), 26)


## Czy gracz patrzy na bazyliszka (w kadrze blisko środka, w zasięgu, bez zasłony).
func is_watched(player: Player) -> bool:
	var cam := player.camera
	if cam == null:
		return false
	var eye := global_position + Vector3(0, 1.4, 0)
	var to := eye - cam.global_position
	if to.length() > GAZE_RANGE or not cam.is_position_in_frustum(eye):
		return false
	if (-cam.global_basis.z).dot(to.normalized()) < GAZE_CONE:
		return false
	var query := PhysicsRayQueryParameters3D.create(cam.global_position, eye, 1, [player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _physics_process(delta: float) -> void:
	_t += delta
	_tick_status(delta)
	if dead:
		return
	var player := _player()
	if player == null:
		return
	# Spojrzenie: gracz zwalnia, dopóki patrzy.
	gazing = not phantom and not is_stunned() and is_watched(player)
	if gazing:
		player.slow(GAZE_SLOW, 0.15)
		GameState.learn(scan_id(), "gaze")
	for m in _eyes:
		m.set_shader_parameter("strength_in", 6.0 if gazing else 2.0)
		m.set_shader_parameter("strength_out", 6.0 if gazing else 2.0)
	var to := _flat(player.global_position - global_position)
	var dist := to.length()
	var move := Vector3.ZERO
	_cooldown -= delta
	if not is_stunned():
		if _windup >= 0.0:
			_windup -= delta
			if _windup < 0.0:
				if dist < BITE_RANGE + 0.5 and _hurt(player, BITE_DAMAGE):
					bites += 1
					Sfx.play(&"bite", global_position)
				_cooldown = COOLDOWN
		elif dist < BITE_RANGE and _cooldown <= 0.0:
			_windup = WINDUP
		elif dist > BITE_RANGE * 0.8:
			# Zygzak: biegnie skosem, co chwilę zmienia stronę.
			var side := Vector3(-to.z, 0, to.x).normalized() * sin(_t * 1.6 + _zig) * 0.6 * clampf(dist / 12.0, 0.0, 1.0)
			move = (to.normalized() + side).normalized() * SPEED
	global_position += move * delta
	global_position.y = _ground(global_position.x, global_position.z)
	var face := move if move.length() > 0.1 else to
	if face.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(face.x, face.z), minf(delta * 8.0, 1.0))
	_animate(move.length(), delta)


func _animate(speed: float, delta: float) -> void:
	if _model == null or _flash_t > 0.0:
		return
	var run := clampf(speed / SPEED, 0.0, 1.0)
	_model.position.y = absf(sin(_t * 14.0)) * 0.12 * run
	_model.rotation.z = sin(_t * 14.0) * 0.06 * run + (sin(_t * 20.0) * 0.15 if is_stunned() else 0.0)
	_model.rotation.y = sin(_t * 7.0) * 0.12 * run
	if _windup >= 0.0:
		_model.rotation.x = -0.25 * (1.0 - _windup / WINDUP)  # unosi łeb przed ugryzieniem
	else:
		_model.rotation.x = 0.0
	# Bieg po wodzie: rozbryzgi spod łap.
	_splash_t -= delta
	if run > 0.5 and _splash_t <= 0.0 and global_position.y <= MarshTerrain.WATER_Y + 0.05:
		_splash_t = 0.12
		Effects.burst(get_parent(), global_position + global_transform.basis.z * 0.6, Color(0.8, 0.85, 0.8), 4)
