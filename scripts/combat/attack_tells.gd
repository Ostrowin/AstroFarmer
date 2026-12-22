class_name AttackTells
extends Node3D
## Wyraźne zapowiedzi (zasada „tells” na arenie): atakujący wróg rozgrzewa się na czerwono i błyska tuż przed ciosem,
## a na ziemi widać koło, w które uderzy. Koło wypełnia się od środka: pełne = cios. Dłuższą zapowiedź ustawia
## AttackQueue (tell_min), kierunek ataku spoza ekranu rysuje CombatLabHud.

const RING_CODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
instance uniform float fill = 0.0;
uniform vec3 color : source_color = vec3(1.0, 0.22, 0.16);
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float aa = fwidth(d) * 1.5;
	float inside = 1.0 - smoothstep(1.0 - aa, 1.0, d);
	float edge = smoothstep(0.9 - aa, 0.9, d) * inside;
	float body = (1.0 - smoothstep(fill * 0.9 - aa, fill * 0.9 + aa, d)) * step(0.001, fill);
	ALBEDO = mix(color, vec3(1.0, 0.85, 0.6), edge * smoothstep(0.8, 1.0, fill));
	ALPHA = max(edge * 0.95, max(body * 0.42, inside * 0.1));
}
"""

var lab: Node3D
var player: CombatPlayer

## Wróg -> koło na ziemi.
var _rings := {}
var _material: ShaderMaterial


func setup(target: Node3D) -> void:
	lab = target
	player = lab.get("player")
	process_physics_priority = 10  # po wrogach
	var shader := Shader.new()
	shader.code = RING_CODE
	_material = ShaderMaterial.new()
	_material.shader = shader
	_material.render_priority = 1


## Koło pod ziemią, przed kamerą: shader kompiluje się przy wczytywaniu.
func warm_up(at: Vector3) -> void:
	var ring := _make_ring()
	ring.global_position = at
	get_tree().create_timer(0.5).timeout.connect(ring.queue_free)


func ring_of(enemy: ForestCreature) -> MeshInstance3D:
	return _rings.get(enemy)


func _physics_process(_delta: float) -> void:
	var on := player.tuning.rule_on(&"tells")
	var active := {}
	if on:
		for e: ForestCreature in lab.call("spawned"):
			var k := e.attack_tell()
			if k >= 0.0:
				active[e] = k
	for e: Variant in _rings.keys():
		if not is_instance_valid(e) or not active.has(e):
			(_rings[e] as Node).queue_free()
			_rings.erase(e)
			if is_instance_valid(e) and not (e as ForestCreature).dead:
				HitFx.set_tell(e.get("_model"), 0.0)
	for e: ForestCreature in active:
		var k: float = active[e]
		HitFx.set_tell(e.get("_model"), k if k < 1.0 else 0.6)
		var zone := e.attack_zone()
		if zone.is_empty():
			continue
		if not _rings.has(e):
			_rings[e] = _make_ring()
		var ring := _rings[e] as MeshInstance3D
		ring.global_position = _floor(zone[0])
		ring.scale = Vector3.ONE * float(zone[1]) * 2.0
		ring.set_instance_shader_parameter(&"fill", k)


func _make_ring() -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	ring.mesh = plane
	ring.material_override = _material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	return ring


## Ziemia albo platforma pod punktem.
func _floor(at: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.0, 0), at - Vector3(0, 20, 0), 1)
	query.exclude = [player.get_rid()]
	var found := get_world_3d().direct_space_state.intersect_ray(query)
	return (found["position"] if found else at) + Vector3(0, 0.05, 0)
