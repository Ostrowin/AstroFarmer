class_name TrainingDummy
extends ForestCreature
## Nieruchomy cel na arenie walki (na razie głaz ze Szczytów): nie atakuje, odnawia życie i liczy obrażenia na sekundę.

var dps := 0.0
var _log: Array = []
var _idle := 0.0


func _ready() -> void:
	max_health = 200.0
	super()


func scan_id() -> StringName:
	return &"training_dummy"


func scan_name() -> String:
	return "Training Target"


func _build() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.6
	shape.height = 1.8
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)
	_model = Node3D.new()
	add_child(_model)
	var body := PeaksProps.instance("boulder")
	_model.add_child(body)
	var box := HitFx.bounds(HitFx.meshes(body)) if is_inside_tree() else AABB()
	if box.size.y > 0.01:
		body.scale = Vector3.ONE * (1.7 / box.size.y)
		body.position.y = -(box.position.y - global_position.y) * body.scale.y


func take_hit(amount: float, from := Vector3.INF) -> bool:
	_log.append([Time.get_ticks_msec(), amount])
	_idle = 0.0
	super(minf(amount, maxf(health - 1.0, 0.0)), from)
	return false


func _physics_process(delta: float) -> void:
	_tick_status(delta)
	_idle += delta
	var now := Time.get_ticks_msec()
	_log = _log.filter(func(e: Array) -> bool: return now - int(e[0]) < 3000)
	var sum := 0.0
	for e: Array in _log:
		sum += float(e[1])
	dps = sum / clampf((now - int(_log[0][0])) / 1000.0, 1.0, 3.0) if not _log.is_empty() else 0.0
	if _idle > 1.5 or health <= 1.5:
		health = max_health
	if _model:
		_model.rotation.z = sin(now * 0.05) * 0.06 if is_stunned() else 0.0
