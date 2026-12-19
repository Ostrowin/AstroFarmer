class_name MimicShell
extends ForestCreature
## Skorupa Mimika (The Mimic Crew, etap 3 Mroźnych Szczytów): kopia kolonisty w skafandrze, cała w szronie, z ciemnym
## wizjerem. Model farmera z tymi samymi klipami. Podchodzi do farmera i powtarza jego ruchy z opóźnieniem: staje, gdy on
## stoi, biegnie, gdy biegnie. Łapie z bliska (2 s, 10 obrażeń, −10 ciepła; dash uwalnia). Skaner mówi prawdę: pusta
## „No life signs”, z rdzeniem „Life signs: ???” (szew świeci 5 s). Trafienia rozdziela MimicCrew: pusta pęka w chmurę
## szronu, rdzeń traci wspólne życie Mimika.

signal struck(shell: MimicShell, amount: float)
signal scanned(shell: MimicShell)
signal burst(shell: MimicShell)

const FARMER := "res://art/models/chars/farmer/farmer_b.glb"
const DELAY := 0.6
const GRAB_RANGE := 1.3
const GRAB_TIME := 2.0
const GRAB_DAMAGE := 10.0
const GRAB_CHILL := 10.0
const GRAB_GAP := 5.0
const REVEAL_TIME := 5.0

var core := false
var revealed := 0.0
var ark: FrozenArk
var hunting := false
var grabbing := false
## Skorupa, która sama idzie i pęka przy farmerze (faza 2).
var bomb := false

var _anim: PlayerAnimator
var _frost: Node3D
var _seam: Node3D
var _seam_light: OmniLight3D
var _speeds: Array[Vector2] = []
var _time := 0.0
var _cool := 2.0
var _grab := 0.0
var _hold := Vector3.ZERO
var _was_dashing := false


func _ready() -> void:
	max_health = 9999.0
	super._ready()
	collision_mask = 1
	add_to_group("mimic_shell")


func scan_id() -> StringName:
	return &"mimic_crew"


func scan_name() -> String:
	return "Survivor?"


## Skaner (ExpeditionInteraction._scan): co widać naprawdę.
func on_scanned() -> String:
	scanned.emit(self)
	if core:
		GameState.learn(&"mimic_crew", "core")
		revealed = REVEAL_TIME
		return "Life signs: ???"
	GameState.learn(&"mimic_crew", "empty")
	return "No life signs"


func _build() -> void:
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.8
	var cs := CollisionShape3D.new()
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	_model = Node3D.new()
	add_child(_model)
	_model.rotation.z = randf_range(-0.07, 0.07)  # stoi trochę krzywo
	var body := (load(FARMER) as PackedScene).instantiate() as Node3D
	_model.add_child(body)
	for n in body.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var m := src.resource_name.to_lower() if src else ""
			var visor := m.contains("visor") or m.contains("glass") or m.contains("bubble") or m.contains("lens")
			mi.set_surface_override_material(i, _visor_material() if visor else _frost_material())
	_anim = PlayerAnimator.new()
	_anim.name = "Animator"
	add_child(_anim)
	if not _anim.setup(body):
		_anim.queue_free()
		_anim = null
	var frost := PeaksProps.instance("mimic_frost")
	frost.scale = Vector3(0.95, 0.88, 0.7)  # szkic był na wyższym modelu farmera
	_model.add_child(frost)
	_frost = frost.find_child("Frost", true, false) as Node3D
	_seam = frost.find_child("Core", true, false) as Node3D
	_seam_light = OmniLight3D.new()
	_seam_light.light_color = Color(0.7, 0.4, 1.0)
	_seam_light.omni_range = 5.0
	_seam_light.light_energy = 0.0
	_seam_light.position = Vector3(0, 1.2, 0.5)
	_model.add_child(_seam_light)


static var _frost_mat: StandardMaterial3D
static var _visor_mat: StandardMaterial3D


static func _frost_material() -> StandardMaterial3D:
	if _frost_mat == null:
		_frost_mat = StandardMaterial3D.new()
		_frost_mat.albedo_color = Color(0.74, 0.82, 0.92)
		_frost_mat.roughness = 0.75
		_frost_mat.rim_enabled = true
		_frost_mat.rim = 0.7
	return _frost_mat


static func _visor_material() -> StandardMaterial3D:
	if _visor_mat == null:
		_visor_mat = StandardMaterial3D.new()
		_visor_mat.albedo_color = Color(0.015, 0.02, 0.03)
		_visor_mat.roughness = 0.06
	return _visor_mat


func take_hit(amount: float, _from := Vector3.INF) -> bool:
	if dead:
		return false
	_flash_t = 0.12
	_model.scale = Vector3.ONE * 1.1
	_release()
	struck.emit(self, amount)
	return false


## Pusta skorupa pęka w chmurę szronu.
func shatter() -> void:
	if dead:
		return
	dead = true
	_release()
	collision_layer = 0
	Effects.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Color(0.86, 0.93, 1.0), 40)
	Sfx.play(&"snap", global_position)
	burst.emit(self)
	queue_free()


func _drop_entry() -> Dictionary:
	return {}


func _physics_process(delta: float) -> void:
	_tick_status(delta)
	if dead:
		return
	_time += delta
	revealed = maxf(0.0, revealed - delta)
	_seam.visible = core and revealed > 0.0
	_seam_light.light_energy = 2.5 * minf(revealed, 1.0) * (0.8 + 0.2 * sin(_time * 8.0)) if core else 0.0
	var player := _player()
	if player == null:
		return
	# Prędkość farmera sprzed DELAY sekund: idzie tak, jak on wtedy.
	_speeds.append(Vector2(_time, Vector2(player.velocity.x, player.velocity.z).length()))
	while _speeds.size() > 2 and _speeds[1].x < _time - DELAY:
		_speeds.pop_front()
	_cool -= delta
	var to := _flat(player.global_position - global_position)
	if grabbing:
		_update_grab(player, delta)
	var speed := 0.0
	if hunting and not grabbing and not is_stunned():
		speed = 2.6 if bomb else minf(_speeds[0].y * 0.92, 5.2)
		if to.length() < 1.0:
			speed = 0.0
		if bomb and to.length() < 1.5:
			shatter()
			return
		if not bomb and _cool <= 0.0 and to.length() < GRAB_RANGE and absf(player.global_position.y - global_position.y) < 1.2 and not player.is_dashing():
			_start_grab(player)
	var dir := to.normalized()
	if ark and speed > 0.0:
		var goal := FrozenArk.steer(ark.to_inside(global_position), ark.to_inside(player.global_position))
		dir = _flat(ark.from_inside(goal) - global_position).normalized()
	velocity.x = move_toward(velocity.x, dir.x * speed, 14.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, 14.0 * delta)
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	move_and_slide()
	var face := dir if speed > 0.3 else to.normalized()
	if hunting and face.length_squared() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(face.x, face.z), clampf(5.0 * delta, 0.0, 1.0))
	if _anim:
		var v := Vector2(velocity.x, velocity.z).length()
		_anim.tick(delta, true)
		if v < 0.4:
			_anim.set_state(&"Idle")
		elif v < 2.0:
			_anim.set_state(&"Walk", clampf(v / 1.45, 0.6, 1.4))
		else:
			_anim.set_state(&"Run", clampf(v / 4.95, 0.6, 1.4))


func _start_grab(player: Player) -> void:
	grabbing = true
	_grab = GRAB_TIME
	_hold = player.global_position
	_was_dashing = true
	if _hurt(player, GRAB_DAMAGE):
		get_tree().call_group(&"peaks_world", &"chill", GRAB_CHILL)
	GameState.learn(&"mimic_crew", "grab")


func _update_grab(player: Player, delta: float) -> void:
	_grab -= delta
	player.global_position = Vector3(_hold.x, player.global_position.y, _hold.z)
	player.velocity.x = 0.0
	player.velocity.z = 0.0
	var dashing := player.is_dashing()
	if _grab <= 0.0 or (dashing and not _was_dashing):
		_release()
	_was_dashing = dashing


func _release() -> void:
	if grabbing:
		grabbing = false
		_cool = GRAB_GAP

## Czuły punkt (docs/Wrogowie_zasady.md): wizjer.
func crit_spot() -> Array:
	return [_model, Vector3(0, 1.5, 0.12), 0.2]
