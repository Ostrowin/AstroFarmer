extends MeshInstance3D
## Czerwone koło pod Kosą Królowej Pająków: pokazuje zasięg, miejsce startu ramienia, kierunek i to, gdzie ramię już przeszło.
## Jedna siatka ułożona na ziemi, resztę rysuje shader. Kąty liczą się od osi X w stronę Z (jak Vector2.angle() dla x, z).

const CODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 color : source_color;
uniform vec3 pale : source_color = vec3(1.0, 0.86, 0.84);
uniform float k = 0.0;       // zapowiedź 0..1
uniform float start = 0.0;   // kąt, z którego rusza ramię
uniform float way = 1.0;     // kierunek: 1 albo -1
uniform float swept = 0.0;   // ile już przeszło (rad)
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = mod((atan(p.y, p.x) - start) * way, TAU);
	bool moving = swept > 0.001;
	float behind = swept - a;
	float fill = mix(0.16, 0.36, k);
	if (moving && behind > 0.0) fill = 0.06;  // tu już bezpiecznie
	vec3 c = color;
	float alpha = max(fill, step(0.97, r) * mix(0.7, 1.0, k));
	float light = 0.0;
	if (moving) {
		light = step(0.35, r) * step(0.0, behind) * 0.55 * clamp(1.0 - behind / 1.1, 0.0, 1.0);
	} else {
		float line = step(min(a, TAU - a) * r, 0.02) * step(0.3, r);
		// Strzałki biegną w stronę, w którą ruszy ramię.
		float s = fract(a * 2.6 - TIME * 1.8 + abs(r - 0.82) * 4.0);
		float arrows = step(s, 0.4) * step(abs(r - 0.82), 0.09) * step(a, 6.1) * step(0.08, a);
		light = max(line, arrows * mix(0.6, 0.95, step(a, 2.2)));
	}
	ALBEDO = mix(c, pale, light / max(max(alpha, light), 0.001));
	ALPHA = max(alpha, light);
}
"""
const RINGS := 7
const SIDES := 48

static var _shader: Shader

var start := 0.0
var way := 1.0
var center := Vector3.ZERO

var _mat := ShaderMaterial.new()


func _init() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	_mat.shader = _shader
	_mat.set_shader_parameter("color", GroundMark.COLOR)
	material_override = _mat
	top_level = true
	visible = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_meta(&"no_outline", true)


func lay(at: Vector3, radius: float, ground: Callable) -> void:
	center = at
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for j in RINGS + 1:
		for i in SIDES + 1:
			var p := Vector2.from_angle(i * TAU / SIDES) * j / float(RINGS)
			var q := Vector2(at.x, at.z) + p * radius
			v.append(Vector3(q.x, float(ground.call(q.x, q.y)) + 0.12, q.y) - at)
			uv.append(p * 0.5 + Vector2(0.5, 0.5))
			if j > 0 and i > 0:
				var n := j * (SIDES + 1) + i
				var m := n - SIDES - 1
				ix.append_array([m - 1, m, n - 1, n - 1, m, n])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = m
	global_transform = Transform3D(Basis.IDENTITY, at)
	visible = true


func aim(from_angle: float, turn_way: float) -> void:
	start = from_angle
	way = turn_way
	_mat.set_shader_parameter("start", start)
	_mat.set_shader_parameter("way", way)
	_mat.set_shader_parameter("swept", 0.0)


func tell(k: float) -> void:
	_mat.set_shader_parameter("k", k)


func sweep(angle: float) -> void:
	_mat.set_shader_parameter("swept", angle)


## Ile radianów od startu, w kierunku ruchu, leży ten punkt (0..TAU).
func progress_of(at: Vector3) -> float:
	return fposmod((Vector2(at.x - center.x, at.z - center.z).angle() - start) * way, TAU)
