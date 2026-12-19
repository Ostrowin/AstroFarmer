class_name GlacierShift
extends Node3D
## Trzeszczący lodowiec (zasada etapu 3 Mroźnych Szczytów, docs/Mrozne_Szczyty_etap3.md). Pierwsze przesunięcie po
## 90-150 s, kolejne co 2,5-4 min, najwyżej 4 na wyprawę. Przesunięcie: 4 s zapowiedzi (wzdłuż 1-2 linii świecą pęknięcia
## z odgałęzieniami, lód trzeszczy), potem otwiera się szczelina (GlacierIce.open_line), kto stoi na linii, wpada
## (5 obrażeń), a 1-2 najbliższe seraki się przewracają (FallingSerac). Linie: najpierw te bliżej gracza, żeby zmianę
## było widać. PeaksStage3 tworzy ten węzeł i słucha sygnałów (nowa szczelina: żyły, Rimeweaver).

signal cued(lines: Array[int])
signal opened(line: int)

const FIRST := Vector2(90.0, 150.0)
const GAP := Vector2(150.0, 240.0)
const CUE := 4.0
const MAX_SHIFTS := 4
const FALL_DAMAGE := 5.0

var ice: GlacierIce
var ground: Callable
var player: Player
var seracs: Array[FallingSerac] = []
var left := 0.0
var shifts := 0
## Linie w zapowiedzi i jej postęp 0..1 (-1 = cisza).
var pending: Array[int] = []
var cue := -1.0
var enabled := true

var _rng := RandomNumberGenerator.new()
var _cracks: Array[MeshInstance3D] = []
var _creak := 0.0


func setup(i: GlacierIce, g: Callable, p: Player, seed_value: int) -> void:
	ice = i
	ground = g
	player = p
	_rng.seed = seed_value
	left = _rng.randf_range(FIRST.x, FIRST.y)


func closed_lines() -> Array[int]:
	var out: Array[int] = []
	for k in ice.lines.size():
		if not ice.lines[k].opened and not pending.has(k):
			out.append(k)
	return out


## Zaczyna zapowiedź: 1-2 linie najbliżej gracza (druga losowo).
func begin() -> void:
	var free := closed_lines()
	if free.is_empty():
		return
	var p := Vector2(player.global_position.x, player.global_position.z)
	free.sort_custom(func(a: int, b: int) -> bool: return ice.lines[a].near(p).x < ice.lines[b].near(p).x)
	pending = [free[0]]
	if free.size() > 1 and _rng.randf() < 0.5:
		pending.append(free[1])
	shifts += 1
	cue = 0.0
	for k in pending:
		_cracks.append(_crack_mesh(ice.lines[k]))
	cued.emit(pending.duplicate())


func _process(delta: float) -> void:
	if ice == null or not enabled:
		return
	if cue < 0.0:
		if shifts >= MAX_SHIFTS:
			return
		left -= delta
		if left <= 0.0:
			begin()
		return
	cue += delta / CUE
	for c in _cracks:
		var m := c.material_override as ShaderMaterial
		m.set_shader_parameter("grow", clampf(cue * 1.6, 0.0, 1.0))
		m.set_shader_parameter("heat", cue)
	_creak -= delta
	if _creak <= 0.0:
		_creak = lerpf(0.7, 0.2, cue)
		Sfx.play(&"snap", _cracks[0].get_meta("at"), 0.35)
	if cue >= 1.0:
		_open()


func _open() -> void:
	var p := player.global_position
	for c in _cracks:
		c.queue_free()
	_cracks.clear()
	var done := pending.duplicate()
	pending.clear()
	cue = -1.0
	left = _rng.randf_range(GAP.x, GAP.y)
	for k: int in done:
		var ln := ice.lines[k]
		var on_line := ln.near(Vector2(p.x, p.z)).x < 2.6 and absf(p.y - float(ground.call(p.x, p.z))) < 1.2
		ice.open_line(k)
		for j in 7:
			var q := ln.a.lerp(ln.b, (j + 0.5) / 7.0)
			Effects.burst(get_parent(), Vector3(q.x, float(ground.call(q.x, q.y)) + 3.6, q.y), Color(0.75, 0.9, 1.0), 14)
		Sfx.play(&"boom", Vector3(ln.a.x, p.y, ln.a.y))
		if on_line:
			player.take_damage(FALL_DAMAGE, Vector3.INF, true)
			player.reset_fall()
			GameState.learn(&"glacier_shift", "fall")
		_topple_near(ln)
		opened.emit(k)


func _topple_near(ln: GlacierIce.ShiftLine) -> void:
	var list := seracs.filter(func(s: FallingSerac) -> bool: return is_instance_valid(s) and s.state == FallingSerac.State.STAND)
	list.sort_custom(func(a: FallingSerac, b: FallingSerac) -> bool:
		return ln.near(Vector2(a.global_position.x, a.global_position.z)).x < ln.near(Vector2(b.global_position.x, b.global_position.z)).x)
	for k in mini(_rng.randi_range(1, 2), list.size()):
		var s: FallingSerac = list[k]
		if ln.near(Vector2(s.global_position.x, s.global_position.z)).x < 22.0:
			s.topple(player.global_position)


const CRACK_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
uniform float grow = 0.0;
uniform float heat = 0.0;
void fragment() {
	if (UV.x > grow) { discard; }
	float edge = 1.0 - abs(UV.y * 2.0 - 1.0);
	float pulse = 0.75 + 0.25 * sin(TIME * 14.0 + UV.x * 20.0);
	ALBEDO = mix(vec3(0.2, 0.75, 1.0), vec3(0.8, 0.97, 1.0), edge) * (0.8 + 1.8 * heat) * pulse;
	ALPHA = smoothstep(0.0, 0.5, edge);
}
"""
static var _crack_shader: Shader


## Świecące pęknięcie wzdłuż linii: łamana wstęga z odgałęzieniami, rośnie od środka (UV.x = odległość od środka).
func _crack_mesh(ln: GlacierIce.ShiftLine) -> MeshInstance3D:
	if _crack_shader == null:
		_crack_shader = Shader.new()
		_crack_shader.code = CRACK_SHADER
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dir := (ln.b - ln.a).normalized()
	var side := Vector2(-dir.y, dir.x)
	var total := ln.a.distance_to(ln.b)
	var pts := PackedVector2Array()
	for i in 26:
		pts.append(ln.a + dir * total * i / 25.0 + side * _rng.randf_range(-0.45, 0.45))
	var u := PackedFloat32Array()
	for i in pts.size():
		u.append(absf(i / 25.0 - 0.5) * 2.0)
	_ribbon(st, pts, u, 0.34)
	for k in 14:
		var at := _rng.randi_range(1, pts.size() - 2)
		var a := side.angle() + (0.0 if _rng.randf() < 0.5 else PI) + _rng.randf_range(-0.9, 0.9)
		var br := PackedVector2Array([pts[at]])
		var bu := PackedFloat32Array([u[at]])
		for j in _rng.randi_range(3, 6):
			a += _rng.randf_range(-0.5, 0.5)
			br.append(br[j] + Vector2.from_angle(a) * _rng.randf_range(0.5, 1.1))
			bu.append(minf(u[at] + 0.08 * (j + 1), 1.0))
		_ribbon(st, br, bu, 0.16)
	var mi := MeshInstance3D.new()
	mi.name = "Crack"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = _crack_shader
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mid := (ln.a + ln.b) * 0.5
	mi.set_meta("at", Vector3(mid.x, float(ground.call(mid.x, mid.y)), mid.y))
	mi.set_meta("no_outline", true)
	add_child(mi)
	return mi


func _ribbon(st: SurfaceTool, pts: PackedVector2Array, u: PackedFloat32Array, width: float) -> void:
	var n := pts.size()
	for i in n - 1:
		var d := (pts[i + 1] - pts[i]).normalized()
		var s := Vector2(-d.y, d.x) * width * 0.5
		var w0 := 1.0 - 0.75 * float(i) / n if width < 0.3 else 1.0
		var quad := [pts[i] - s * w0, pts[i] + s * w0, pts[i + 1] - s * w0, pts[i + 1] + s * w0]
		for q: int in [0, 1, 2, 1, 3, 2]:
			var p: Vector2 = quad[q]
			st.set_uv(Vector2(u[i] if q < 2 else u[i + 1], float(q % 2)))
			st.add_vertex(Vector3(p.x, float(ground.call(p.x, p.y)) + 0.07, p.y))
