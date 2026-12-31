extends Node3D
## Wygląd Kokonu Królowej Pająków: czerwony pas na ziemi, kłębek na ramieniu, gruba nić i trzy zwoje na farmerze.
## Kolejność: lay() i wind(k) w zapowiedzi -> shoot(koniec) co klatkę lotu -> wrap(gracz) -> tear() za każdy dash -> clear().
## O tym, kto obrywa, decyduje SpiderQueen; tu są tylko obrazy.

const STRINGS := preload("res://scripts/expedition/queen_strings.gd")
const SILK := Color(0.93, 0.88, 0.97)
const ROWS := 1.0  # co tyle metrów pas dopasowuje się do ziemi
const ROPE := 0.15
## Zwoje od dołu: wysokości obręczy nad stopami (m).
const COILS := [[0.35, 0.54], [0.76, 0.95, 1.14], [1.33, 1.5]]

## Czubek ramienia, z którego wychodzi nić (ustawia Królowa co klatkę).
var tip := Vector3.ZERO

var _lane := MeshInstance3D.new()
var _lane_mesh := ImmediateMesh.new()
var _lane_mat := ShaderMaterial.new()
var _ball := MeshInstance3D.new()
var _rope := MeshInstance3D.new()
var _coils: Array[Node3D] = []
var _end := Vector3.ZERO
var _prey: Node3D

static var _lane_shader: Shader


func _init() -> void:
	top_level = true
	if _lane_shader == null:
		_lane_shader = Shader.new()
		_lane_shader.code = STRINGS.LANE_CODE
	_lane_mat.shader = _lane_shader
	_lane_mat.set_shader_parameter("color", GroundMark.COLOR)
	_lane.mesh = _lane_mesh
	_add(_lane, self, _lane_mat)
	var silk := StandardMaterial3D.new()
	silk.albedo_color = SILK
	silk.emission_enabled = true
	silk.emission = SILK * 0.6
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.5, 0.36, 0.7)
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 20
	sphere.rings = 10
	_ball.mesh = sphere
	_add(_ball, self, silk)
	for k in 4:
		var band := _ring(1.0, 0.1, dark)
		band.rotation = Vector3(k * 0.7, k * 1.3, k * 0.4)
		_ball.add_child(band)
	var tube := CylinderMesh.new()
	tube.top_radius = 1.0
	tube.bottom_radius = 1.0
	tube.height = 1.0
	tube.radial_segments = 8
	tube.rings = 1
	_rope.mesh = tube
	_add(_rope, self, silk)
	for heights: Array in COILS:
		var coil := Node3D.new()
		coil.visible = false
		add_child(coil)
		_coils.append(coil)
		for y: float in heights:
			var ring := _ring(0.4, 0.09, silk)
			ring.position.y = y
			ring.rotation = Vector3(0.2 * (1.0 if coil.get_child_count() % 2 else -1.0), y * 5.0, 0.14)
			coil.add_child(ring)


func _add(mi: MeshInstance3D, parent: Node, mat: Material) -> void:
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta(&"no_outline", true)
	mi.visible = false
	parent.add_child(mi)


func _ring(radius: float, thick: float, mat: Material) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = radius - thick
	torus.outer_radius = radius + thick
	torus.rings = 20
	torus.ring_segments = 6
	var mi := MeshInstance3D.new()
	mi.mesh = torus
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta(&"no_outline", true)
	return mi


## Pas na ziemi od `from` w stronę `dir`, długości `length`.
func lay(from: Vector3, dir: Vector3, length: float, half: float, ground: Callable) -> void:
	_lane_mesh.clear_surfaces()
	_lane.visible = length > 0.5
	if not _lane.visible:
		return
	var side := Vector3(-dir.z, 0, dir.x) * half
	var rows := maxi(ceili(length / ROWS), 1)
	_lane_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in rows + 1:
		var mid := from + dir * length * i / float(rows)
		for k in 2:
			var p := mid + side * (k * 2.0 - 1.0)
			_lane_mesh.surface_set_uv(Vector2(k, 0))
			_lane_mesh.surface_add_vertex(Vector3(p.x, float(ground.call(p.x, p.z)) + 0.12, p.z))
	_lane_mesh.surface_end()


## Zapowiedź, `k` 0..1: kłębek rośnie i się kręci, pas gęstnieje.
func wind(k: float) -> void:
	_lane_mat.set_shader_parameter("k", k)
	_ball.visible = true
	_ball.scale = Vector3.ONE * lerpf(0.3, 0.85, smoothstep(0.0, 0.8, k))
	_ball.rotation.y = k * 9.0


## Nić w locie albo wbita w ziemię: od ramienia do `end`.
func shoot(end: Vector3) -> void:
	_end = end
	_ball.visible = true
	_ball.scale = Vector3.ONE * 0.3
	_rope.visible = true
	_stretch()


func hide_lane() -> void:
	_lane.visible = false


## Trzy zwoje na farmerze, nić trzyma go za pas.
func wrap(prey: Node3D) -> void:
	_prey = prey
	hide_lane()
	for coil in _coils:
		coil.visible = true
	_process(0.0)


## Dash zrywa jeden zwój, od góry.
func tear() -> void:
	for i in range(_coils.size() - 1, -1, -1):
		if _coils[i].visible:
			_coils[i].visible = false
			Effects.burst(get_parent(), _coils[i].global_position + Vector3(0, COILS[i][0], 0), SILK, 22)
			return


func coils_left() -> int:
	return _coils.filter(func(c: Node3D) -> bool: return c.visible).size()


func clear() -> void:
	_prey = null
	for n: Node3D in [_lane, _ball, _rope] + _coils:
		n.visible = false


func _process(_delta: float) -> void:
	if _ball.visible:
		_ball.global_position = tip
	if is_instance_valid(_prey):
		for coil in _coils:
			coil.global_position = _prey.global_position
		_end = _prey.global_position + Vector3(0, 1.05, 0)
	if _rope.visible:
		_stretch()


func _stretch() -> void:
	var along := _end - tip
	if along.length() < 0.05:
		return
	var up := along.normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK).normalized()
	_rope.global_transform = Transform3D(Basis(side * ROPE, along, side.cross(up) * ROPE), tip + along * 0.5)
