class_name ThinIce
extends StaticBody3D
## Cienki lód nad szczeliną lodowca (etap 2 Mroźnych Szczytów, docs/Mrozne_Szczyty_etap2.md): ciemniejszy od lodowca,
## z widocznymi pęknięciami. Pęka 1,5 s po wejściu (trzeszczy i bieleje), choćby farmer zdążył zejść: przebiec się da,
## zatrzymać nie. Pęknięty: farmer wpada do szczeliny (3,5 m, mało obrażeń) na ukrytą pod lodem lodową rampę i nią
## wychodzi. Frostskater w pobliżu kruszy lód szybciej. Oś X węzła wzdłuż szczeliny, Z w poprzek.

const BREAK_TIME := 1.5
const FALL_DAMAGE := 5.0
## Lodowa rampa pod lodem: z dna szczeliny na wysokość brzegu, poza płytę (wzdłuż X).
const RAMP_WIDTH := 1.6

var size := Vector2(7.0, 3.0)
var depth := 3.5
## 0..1: postęp pękania.
var crack := 0.0
var broken := false
## Przyspieszenie pękania (Frostskater w pobliżu), zeruje się co klatkę.
var boost := 0.0

var _stepped := false
var _mat: ShaderMaterial
var _mesh: MeshInstance3D
var _shape: CollisionShape3D
var _creak := 0.0


func _ready() -> void:
	add_to_group("thin_ice")
	collision_layer = 1
	collision_mask = 0
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, 0.3, size.y)
	_shape = CollisionShape3D.new()
	_shape.shape = box
	_shape.position.y = -0.15
	add_child(_shape)
	var plane := PlaneMesh.new()
	plane.size = size
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://art/materials/thin_ice.gdshader")
	_mat.set_shader_parameter("noise_tex", preload("res://art/materials/ground_noise.tres"))
	_mat.set_shader_parameter("size", size)
	_mesh = MeshInstance3D.new()
	_mesh.name = "Ice"
	_mesh.mesh = plane
	_mesh.material_override = _mat
	_mesh.position.y = 0.04
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	_build_ramp()


func get_scan_info() -> Dictionary:
	return {"id": &"thin_ice", "name": "Thin Ice"}


## Rampa pod lodem: od dna na końcu +X do brzegu przy końcu -X (po pęknięciu jedyne wyjście ze szczeliny);
## przed pęknięciem cała schowana pod płytą.
func _build_ramp() -> void:
	var length := size.x - 0.4
	var pitch := atan2(depth, length)
	var mid := Vector3(0.0, -depth * 0.5 - 0.3, 0.0)
	var b := Basis(Vector3.BACK, -pitch)  # wznosi się ku -X
	var body := StaticBody3D.new()
	body.name = "Ramp"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(sqrt(length * length + depth * depth), 0.5, RAMP_WIDTH)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = Transform3D(b, mid)
	body.add_child(cs)
	add_child(body)
	var mesh := BoxMesh.new()
	mesh.size = shape.size + Vector3(0.0, 0.05, 0.2)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 0.74, 0.92)
	mat.roughness = 0.12
	mat.rim_enabled = true
	mat.rim = 0.4
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = cs.transform
	add_child(mi)


## Czy punkt stoi na lodzie (w obrysie płyty, na jej wysokości).
func supports(p: Vector3) -> bool:
	if broken:
		return false
	var q := to_local(p)
	return absf(q.x) < size.x * 0.5 + 0.2 and absf(q.z) < size.y * 0.5 + 0.2 and q.y > -0.35 and q.y < 0.7


## Zaczyna pękać (wejście farmera albo Frostskater).
func step_on() -> void:
	if not broken and not _stepped:
		_stepped = true
		GameState.learn(&"thin_ice", "crack")


func _physics_process(delta: float) -> void:
	if broken:
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	var on := player != null and player.is_on_floor() and supports(player.global_position)
	if on:
		step_on()
	if _stepped:
		crack = minf(1.0, crack + delta / BREAK_TIME * (1.0 + boost))
		_mat.set_shader_parameter("crack", crack)
		_creak -= delta
		if _creak <= 0.0:
			_creak = 0.5
			Sfx.play(&"snap", global_position, 0.3)
		if crack >= 1.0:
			shatter(player if player != null and supports(player.global_position) else null)
	boost = 0.0


## Lód pęka: kolizja znika, odłamki, farmer na płycie wpada (mało obrażeń).
func shatter(victim: Player = null) -> void:
	if broken:
		return
	broken = true
	_shape.disabled = true
	_mesh.visible = false
	for k in 5:
		var at := global_transform * Vector3(randf_range(-size.x, size.x) * 0.4, 0.1, randf_range(-size.y, size.y) * 0.4)
		Effects.burst(get_parent(), at, Color(0.7, 0.88, 1.0), 10)
	Sfx.play(&"snap", global_position)
	if victim:
		GameState.learn(&"thin_ice", "fall")
		victim.take_damage(FALL_DAMAGE, global_position, true)
	else:
		GameState.learn(&"thin_ice", "break")
