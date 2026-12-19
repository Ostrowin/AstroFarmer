class_name IceTomb
extends ForestCreature
## Lodowy grób z oddechu Hjaltara (faza 2): zamyka ciepłą szczelinę (przestaje grzać) albo Lantern Moth (gaśnie).
## Rozbijają go 3 strzały albo rzucony Thermal Pepper od razu (grupa "ice_tomb", EmberBurst).

signal shattered

const SHOTS := 3

var hits := 0
## Uwięziona szczelina i jej ciepło sprzed zamrożenia.
var vent: HeatSource
var moth: LanternMoth
var _heat := 0.0


func _ready() -> void:
	max_health = 100.0
	super._ready()
	add_to_group("ice_tomb")
	collision_mask = 0
	if vent:
		_heat = vent.heat
		vent.heat = 0.0
	if moth:
		moth.frozen = true


func scan_id() -> StringName:
	return &"ice_tomb"


func scan_name() -> String:
	return "Ice Tomb"


func _build() -> void:
	var s := SphereShape3D.new()
	s.radius = 1.5
	var cs := CollisionShape3D.new()
	cs.shape = s
	cs.position.y = 0.9
	add_child(cs)
	_model = PeaksProps.instance("ice_tomb")
	add_child(_model)
	_model.rotation.y = randf() * TAU


func take_hit(_amount: float, _from := Vector3.INF) -> bool:
	if dead:
		return false
	hits += 1
	_flash_t = 0.12
	_model.scale = Vector3.ONE * 1.1
	Sfx.play(&"snap", global_position, 0.2)
	if hits >= SHOTS:
		shatter()
	return dead


func shatter() -> void:
	if dead:
		return
	dead = true
	collision_layer = 0
	if vent and is_instance_valid(vent):
		vent.heat = _heat
	if moth and is_instance_valid(moth):
		moth.frozen = false
	GameState.learn(&"ice_tomb", "break")
	Effects.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Color(0.75, 0.92, 1.0), 34)
	shattered.emit()
	queue_free()


func _physics_process(delta: float) -> void:
	_tick_status(delta)


## Żar rzuconego Thermal Peppera topi grób od razu.
func ember(_at: Vector3) -> void:
	GameState.learn(&"ice_tomb", "pepper")
	shatter()
