class_name EmberVent
extends HeatSource
## Ciepła szczelina na obrzeżu kotła na szczycie (etap 1 Mroźnych Szczytów): rozgałęzione pęknięcia w skale
## żarzące się na pomarańczowo, ciemne bryły bazaltu dookoła, para i migoczące światło. Grzeje w śnieżycy
## (oddech w walce z bossem); kocury omijają ją w skoku, a żar kruszy lodowy pancerz Hoarfrost.

## Wysokość terenu (x, z) -> y; ustawia wyprawa przed dodaniem do sceny.
var ground: Callable
var _light: OmniLight3D
var _time := 0.0


func _init() -> void:
	scan_id = &"ember_vent"
	scan_name = "Ember Vent"
	radius = Warmth.VENT_RADIUS
	heat = Warmth.HEAT_VENT
	aim_height = 0.3


func _ready() -> void:
	super()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(roundi(global_position.x), roundi(global_position.z)))
	_build_cracks(rng)
	for k in 5:  # bazaltowe bryły na brzegu
		var a := TAU * k / 5.0 + rng.randf_range(-0.3, 0.3)
		var d := rng.randf_range(1.2, 2.2)
		var rock := MeshInstance3D.new()
		rock.mesh = PeaksProps.mesh("snow_rock_a" if k % 2 else "snow_rock_b", rng.randi() % 6)
		var at := Vector3(cos(a) * d, 0, sin(a) * d)
		rock.position = at + Vector3(0, _h(at) - 0.1, 0)
		rock.rotation.y = rng.randf() * TAU
		rock.scale = Vector3.ONE * rng.randf_range(0.35, 0.6)
		add_child(rock)
	var steam := PeaksProps.steam(0.9, 10, 1.3, Vector2.ZERO, 1.0)
	steam.position = Vector3(0, 0.2, 0)
	add_child(steam)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.5, 0.2)
	_light.light_energy = 2.2
	_light.omni_range = 6.0
	_light.position = Vector3(0, 0.6, 0)
	_light.shadow_enabled = false
	add_child(_light)


func _process(delta: float) -> void:
	_time += delta
	_light.light_energy = 2.0 + 0.4 * sin(_time * 7.0) * sin(_time * 2.3) + 0.2 * sin(_time * 17.0)


## Wysokość terenu w lokalnym punkcie (względem środka szczeliny).
func _h(local: Vector3) -> float:
	if not ground.is_valid():
		return 0.0
	var o := global_position
	return float(ground.call(o.x + local.x, o.z + local.z)) - o.y


## Trzy rozgałęzione pęknięcia: ciemna warga (szersza) i żarzący się środek, tuż nad terenem.
func _build_cracks(rng: RandomNumberGenerator) -> void:
	var lip := SurfaceTool.new()
	lip.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glow := SurfaceTool.new()
	glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var a := TAU * k / 3.0 + rng.randf_range(-0.4, 0.4)
		var pts: Array[Vector3] = [Vector3.ZERO]
		var dir := Vector2(cos(a), sin(a))
		for i in 6:
			dir = dir.rotated(rng.randf_range(-0.5, 0.5))
			var last := pts[pts.size() - 1]
			pts.append(last + Vector3(dir.x, 0, dir.y) * rng.randf_range(0.3, 0.45))
		_ribbon(lip, pts, 0.28, 0.025)
		_ribbon(glow, pts, 0.12, 0.04)
		var mid := pts[3]  # odgałęzienie
		var bd := dir.rotated(1.2 if rng.randf() < 0.5 else -1.2)
		var branch: Array[Vector3] = [mid, mid + Vector3(bd.x, 0, bd.y) * 0.4, mid + Vector3(bd.x, 0, bd.y) * 0.75]
		_ribbon(lip, branch, 0.18, 0.025)
		_ribbon(glow, branch, 0.07, 0.04)
	var lip_mat := StandardMaterial3D.new()
	lip_mat.albedo_color = Color(0.12, 0.09, 0.09)
	lip_mat.roughness = 0.9
	lip_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = Color(1.0, 0.45, 0.15)
	glow_mat.emission_enabled = true
	glow_mat.emission = Color(1.0, 0.35, 0.08)
	glow_mat.emission_energy_multiplier = 3.5
	glow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for pair: Array in [[lip, lip_mat], [glow, glow_mat]]:
		var st: SurfaceTool = pair[0]
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = pair[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


## Wstęga wzdłuż łamanej (zwęża się ku końcowi), przyklejona do terenu na wysokości `lift`.
func _ribbon(st: SurfaceTool, pts: Array[Vector3], width: float, lift: float) -> void:
	var n := pts.size()
	for i in n - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var d := (b - a).normalized()
		var side := Vector3(-d.z, 0, d.x)
		var wa := width * (1.0 - float(i) / n)
		var wb := width * (1.0 - float(i + 1) / n)
		var a0 := a - side * wa
		var a1 := a + side * wa
		var b0 := b - side * wb
		var b1 := b + side * wb
		for v: Vector3 in [a0, b0, b1, a0, b1, a1]:
			st.add_vertex(Vector3(v.x, _h(v) + lift, v.z))
