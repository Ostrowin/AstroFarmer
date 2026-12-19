class_name SongglassTree
extends StaticBody3D
## Drzewo Songglass (Dolina Kryształowych Golemów, etap 2 Szczytów): skręcony pień z kryształowych słupów, korona
## zwisających kryształowych dzwonków. Na wietrze kołysze się, a dzwonki rozbłyskują. Strzał w drzewo: dźwięczy,
## a Prism Warden w promieniu 8 m wpada w rezonans (PeaksStage2). Promień Wardena w fazie 2 kruszy drzewa: zostaje
## odłamek Songglass Shard.

signal chimed(tree: SongglassTree)

const MODEL := "songglass_tree"
const MODEL_H := 6.0

var height := 6.0
var broken := false

var _t := 0.0
var _ring := 0.0
var _model: Node3D
var _shape: CollisionShape3D


func _ready() -> void:
	add_to_group("songglass_tree")
	collision_layer = 1
	collision_mask = 0
	_t = randf() * 10.0
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.5 * height / MODEL_H
	cyl.height = height * 0.75
	_shape = CollisionShape3D.new()
	_shape.shape = cyl
	_shape.position.y = cyl.height * 0.5
	add_child(_shape)
	_model = PeaksProps.instance(MODEL)
	_model.scale = Vector3.ONE * (height / MODEL_H)
	add_child(_model)


func get_scan_info() -> Dictionary:
	return {"id": &"songglass", "name": "Songglass"}


## Trafienie: drzewo dźwięczy (dzwonki rozbłyskują, kołyszą się mocniej).
func chime() -> void:
	if broken:
		return
	_ring = 1.0
	Sfx.play(&"chime", global_position + Vector3(0, height * 0.6, 0), 0.15)
	Effects.burst(get_parent(), global_position + Vector3(0, height * 0.7, 0), Color(1.0, 0.82, 0.6), 14)
	GameState.learn(&"songglass", "chime")
	chimed.emit(self)


## Promień Wardena kruszy drzewo: odłamki, zostaje Songglass Shard.
func shatter() -> void:
	if broken:
		return
	broken = true
	_shape.disabled = true
	_model.visible = false
	for k in 4:
		Effects.burst(get_parent(), global_position + Vector3(0, height * (0.2 + 0.2 * k), 0), Color(1.0, 0.72, 0.82), 12)
	Sfx.play(&"snap", global_position)
	var pickup := Pickup.new()
	pickup.setup(Pickup.entry_for(&"songglass_shard", 1))
	get_parent().add_child(pickup)
	pickup.global_position = global_position + Vector3(0.6, 0.05, 0.4)


func _process(delta: float) -> void:
	if broken:
		return
	_t += delta
	_ring = maxf(0.0, _ring - delta * 0.8)
	var sway := 0.012 + _ring * 0.05
	_model.rotation = Vector3(sin(_t * 0.9) * sway, sin(_t * 0.37) * 0.02, cos(_t * 0.7) * sway)
	_model.scale = Vector3.ONE * (height / MODEL_H) * (1.0 + _ring * 0.03 * sin(_t * 40.0))
