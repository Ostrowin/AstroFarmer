class_name Geyser
extends HeatSource
## Gejzer w Parujących Źródłach (faza 2 Steamtuska): na wodzie / tarasie rośnie krąg bąbli (1,2 s zapowiedzi), potem
## słup wrzątku i pary: parzy w promieniu 1,5 m (15 obrażeń, podrzut). Para po nim chwilę grzeje (ryzyko i nagroda).

const WARN_TIME := 1.2
const BURST_TIME := 0.9
const STEAM_TIME := 3.0
const HIT_RADIUS := 1.5
const DAMAGE := 15.0

var hit_player := false

var _t := 0.0
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _column: GPUParticles3D
var _done := false


func _init() -> void:
	scan_id = &"steam_springs"
	scan_name = "Geyser"
	radius = 2.5
	heat = Warmth.HEAT_SPRING
	aim_height = 0.3


func _ready() -> void:
	super()
	collision_layer = 0
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.albedo_color = Color(1, 1, 1, 0.0)
	_ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var torus := TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.0
	torus.rings = 32
	torus.ring_segments = 3
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.material_override = _ring_mat
	_ring.position.y = 0.05
	add_child(_ring)
	Sfx.play(&"fill", global_position)  # zastępczo: bulgot


func _process(delta: float) -> void:
	_t += delta
	if _t < WARN_TIME:  # krąg bąbli rośnie i jaśnieje
		var k := _t / WARN_TIME
		_ring_mat.albedo_color.a = 0.25 + 0.55 * k
		var r := HIT_RADIUS * (0.4 + 0.6 * k) + sin(_t * 30.0) * 0.05
		_ring.scale = Vector3(r, 0.03, r)
		if randf() < delta * 18.0:
			Effects.burst(get_parent(), global_position + Vector3(randf_range(-r, r) * 0.6, 0.1, randf_range(-r, r) * 0.6), Color(0.85, 0.95, 1.0), 2)
		return
	if not _done:
		_done = true
		_burst()
	var fade := 1.0 - clampf((_t - WARN_TIME) / (BURST_TIME + STEAM_TIME), 0.0, 1.0)
	_ring_mat.albedo_color.a = 0.6 * fade
	if _t > WARN_TIME + BURST_TIME + STEAM_TIME:
		queue_free()


func _burst() -> void:
	Sfx.play(&"boom", global_position)  # zastępczo: syk i plusk
	Effects.burst(get_parent(), global_position + Vector3(0, 0.5, 0), Color(0.92, 0.97, 1.0), 40)
	_column = PeaksProps.steam(0.6, 26, 2.2, Vector2.ZERO, 6.0)
	_column.one_shot = false
	_column.lifetime = 2.5
	_column.preprocess = 0.0
	add_child(_column)
	var player := get_tree().get_first_node_in_group("player") as Player
	if player and Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length() < HIT_RADIUS \
			and absf(player.global_position.y - global_position.y) < 2.5:
		hit_player = true
		player.take_enemy_damage(DAMAGE, global_position)
		player.velocity.y = maxf(player.velocity.y, 7.0)
		GameState.learn(&"steamtusk", "geyser")


## Grzeje dopiero para po wybuchu.
func warms(p: Vector3) -> bool:
	return _done and super.warms(p)
