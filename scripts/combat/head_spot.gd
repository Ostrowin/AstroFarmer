class_name HeadSpot
extends MeshInstance3D
## Czuły punkt wroga (zwykle głowa): mała kula, trafienie w nią to cios krytyczny, i jej podświetlenie w lunecie snajperki.
## Zasady dla nowych wrogów: docs/Wrogowie_zasady.md. Nowy wróg podaje swój punkt metodą `crit_spot()`.
## Przypięta do ruchomej części modelu, więc chodzi razem z animacją. Widać ją tylko w lunecie i gdy nie zasłania jej ściana.

const NAME := "HeadSpot"
## Stworzenia sprzed tej zasady. Gatunek -> [pole stworzenia z węzłem, środek głowy w tym węźle (m), promień (m)]; środki z pozycji oczu w modelach.
const SPOTS := {
	&"rotling": [&"_model", Vector3(0, 0.6, -0.3), 0.24],
	&"sporebat": [&"_model", Vector3(0, 0.0, 0.06), 0.19],
	&"shardskipper": [&"_spin", Vector3(0, 0.27, 0), 0.2],
	&"rimecat": [&"_body", Vector3(0, 0.6, 1.0), 0.23],
	&"training_dummy": [&"_model", Vector3(0, 1.4, 0), 0.22],
}

const CODE := """
shader_type spatial;
// Bez testu głębi: głowa świeci przez własne ciało (kolce, grzyby). Ściany sprawdza skrypt.
render_mode blend_mix, unshaded, cull_back, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
instance uniform float hot = 0.0;
uniform vec3 color : source_color = vec3(1.0, 0.25, 0.12);
uniform vec3 hot_color : source_color = vec3(1.0, 0.85, 0.35);
void fragment() {
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float ring = smoothstep(0.35, 0.95, f);
	float pulse = 0.8 + 0.2 * sin(TIME * 5.0);
	ALBEDO = mix(color, hot_color, hot) * mix(1.3, 2.2, hot);
	// Krycie zamiast dodawania: widać też na białym futrze i śniegu.
	ALPHA = clamp((0.2 + ring * 0.75) * mix(pulse, 1.15, hot), 0.0, 1.0);
}
"""

static var _shader: Shader
var radius := 0.2


## Głowa wroga (zakładana przy pierwszym użyciu); null, gdy gatunek jej nie ma.
static func of(enemy: Node3D) -> HeadSpot:
	if enemy.has_meta(&"head_spot"):
		var old: Variant = enemy.get_meta(&"head_spot")
		if is_instance_valid(old):
			return old
	var spec := spec_of(enemy)
	if spec.is_empty():
		return null
	var holder := (spec[0] if spec[0] is Node3D else enemy.get(spec[0])) as Node3D
	if holder == null:
		return null
	var spot := HeadSpot.new()
	spot.name = NAME
	spot.radius = spec[2]
	spot.position = spec[1]
	holder.add_child(spot)
	enemy.set_meta(&"head_spot", spot)
	return spot


## [węzeł albo nazwa pola stworzenia, środek, promień]; puste = brak czułego punktu.
static func spec_of(enemy: Node3D) -> Array:
	if enemy.has_method("crit_spot"):
		return enemy.call("crit_spot")
	return SPOTS.get(enemy.call("scan_id"), []) if enemy.has_method("scan_id") else []


## Czy strzał w ciało (`at`) przeszedł przez czuły punkt: prosta z kamery gracza przez miejsce trafienia.
static func struck(enemy: Node3D, at: Vector3, player: Player) -> bool:
	if at == Vector3.INF or player == null or player.camera == null:
		return false
	var spot := of(enemy)
	var eye := player.camera.global_position
	return spot != null and spot.ray_hit(eye, (at - eye).normalized()) > 0.0


func _init() -> void:
	set_meta(&"no_outline", true)  # obwódka, błysk i rozpad pomijają tę siatkę
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


func _ready() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = 24
	ball.rings = 12
	mesh = ball
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.render_priority = 5
	material_override = mat


func set_hot(on: bool) -> void:
	set_instance_shader_parameter(&"hot", 1.0 if on else 0.0)


## Odległość wzdłuż promienia, w której celownik przechodzi przez głowę; -1 = pudło.
func ray_hit(from: Vector3, dir: Vector3) -> float:
	var to := global_position - from
	var along := to.dot(dir)
	if along <= 0.0 or (to - dir * along).length() > radius:
		return -1.0
	return along
