class_name ToxicCloud
extends Node3D
## Chmura toksyny Puffer Froga: półprzezroczyste, świecące na zielono kłęby, które rozlewają się nisko
## (promień `radius`), wiszą `life` sekund i bledną. Gracz w środku traci `damage_per_second` Kondycji
## (bez odrzutu, jak burza). Zostaje jako pułapka na miejscu, gdzie żaba pękła.

const PUFFS := 12

@export var radius := 3.5
@export var life := 4.0
@export var damage_per_second := 5.0

var _t := 0.0
var _puffs: Array[MeshInstance3D] = []
var _base: Array[Vector3] = []
var _mat: StandardMaterial3D


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_color = Color(0.6, 0.85, 0.25, 0.0)
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.proximity_fade_enabled = true
	_mat.proximity_fade_distance = 0.8
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 12
	sphere.rings = 6
	for i in PUFFS:
		var p := MeshInstance3D.new()
		p.mesh = sphere
		p.material_override = _mat
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := TAU * i / PUFFS + randf() * 0.5
		var d := sqrt(randf()) * radius * 0.7
		var off := Vector3(cos(a) * d, randf_range(0.2, 1.1), sin(a) * d)
		p.position = off * 0.3
		p.scale = Vector3.ONE * 0.2
		add_child(p)
		_puffs.append(p)
		_base.append(off)
	Sfx.play(&"boom", global_position)  # zastępczo: syk chmury


func _process(delta: float) -> void:
	_t += delta
	var grow := clampf(_t / 0.5, 0.0, 1.0)
	var fade := clampf((life - _t) / 1.0, 0.0, 1.0)
	_mat.albedo_color.a = 0.28 * fade * grow
	for i in _puffs.size():
		var b := _base[i]
		var drift := Vector3(sin(_t * 0.7 + i), sin(_t * 0.9 + i * 1.7) * 0.2, cos(_t * 0.6 + i * 1.3)) * 0.25
		_puffs[i].position = b * (0.3 + 0.7 * grow) + drift
		var s := radius * (0.32 + 0.06 * sin(_t * 1.3 + i)) * (0.4 + 0.6 * grow)
		_puffs[i].scale = Vector3(s, s * 0.6, s)
	if not is_inside_tree():
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player and contains(player.global_position):
		player.take_enemy_damage(damage_per_second * delta, global_position, true)
	if _t >= life:
		queue_free()


## Czy punkt jest w chmurze (chmura leży nisko, do ok. 2,5 m).
func contains(p: Vector3) -> bool:
	if _t >= life:
		return false
	var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	return d < radius and p.y - global_position.y < 2.5 and p.y - global_position.y > -1.5
