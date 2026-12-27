class_name IceHall
extends Node3D
## Lodowa hala Matrony (arena bossa etapu 2 Szczytów, docs/Mrozne_Szczyty_etap2.md): lodowa kopuła nad kotłem na
## szczycie z szerokim wylotem od strony szlaku (wejście). Pod sklepieniem sople, na podłodze zaspy, sześć skalnych
## filarów jak klepsydry: cztery między wylotem a areną (osłona przed lawiną), dwa z tyłu. W hali nie ma wiatru.
## Ryk Matrony: przez wylot wpada lawina (wave_from_mouth) i przechodzi przez całą halę; przeżyje, kto stoi za filarem
## (od strony areny). Tupnięcie Matrony: spadają sople, a cień z lodową obwódką rośnie 1,2 s w miejscu upadku.
## Węzeł stoi w środku kotła na wysokości dna.

signal wave_hit(at: Vector3)

const HEIGHT := 22.0
const MOUTH_GAP := deg_to_rad(70.0)
const ICICLES := 90
const ICICLE_TELL := 1.2
const ICICLE_FALL := 0.3
const ICICLE_DAMAGE := 25.0
const ICICLE_RADIUS := 1.3
const ICICLE_STAY := 8.0
const WAVE_SPEED := 12.0
const WAVE_DAMAGE := 30.0

var radius := 27.0
## Kierunek wylotu (poziomo, od środka na zewnątrz).
var mouth := Vector3.FORWARD
var ground: Callable
var pillars: Array[Vector4] = []
## Rozstrzyga trafienia fali w hali (PeaksStage2); dostaje (hala, środek czoła, kierunek, pół szerokości).
var on_front: Callable

var _wave_s := -1.0
var _wave: MultiMeshInstance3D
var _powder: GPUParticles3D
var _falling: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("ice_hall")
	_rng.seed = 41
	_build_dome()
	_build_pillars()
	_build_icicles()
	_build_drifts()
	_build_lights()


func get_scan_info() -> Dictionary:
	return {"id": &"ice_hall", "name": "Ice Hall"}


func _floor_at(x: float, z: float) -> float:
	return float(ground.call(x, z)) if ground.is_valid() else global_position.y


func _mouth_angle() -> float:
	return atan2(mouth.z, mouth.x)


## Punkt kopuły: kąt wokół osi i wysokość (0 = podstawa na terenie, 1 = szczyt).
func _dome_point(a: float, el: float) -> Vector3:
	var c := global_position
	var base := Vector3(c.x + cos(a) * radius, 0.0, c.z + sin(a) * radius)
	base.y = _floor_at(base.x, base.z) - 0.6
	var r := radius * cos(el * PI * 0.5) * (1.0 + 0.04 * sin(a * 5.0 + el * 7.0))
	var y := lerpf(base.y, c.y + HEIGHT, sin(el * PI * 0.5))
	return Vector3(c.x + cos(a) * r, y, c.z + sin(a) * r)


func _build_dome() -> void:
	var nu := 48
	var nv := 14
	var a0 := _mouth_angle() + MOUTH_GAP * 0.5
	var span := TAU - MOUTH_GAP
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	var cols := PackedColorArray()
	# Dwie powłoki (shader lodu rysuje tylko przód): zewnętrzna i wewnętrzna 0,4 m bliżej środka, odwrócona.
	for shell in 2:
		var first := verts.size()
		for i in nu + 1:
			for j in nv + 1:
				var p := _dome_point(a0 + span * i / nu, float(j) / nv)
				if shell == 1:
					p += (Vector3(global_position.x, global_position.y + 4.0, global_position.z) - p).normalized() * 0.4
				verts.append(to_local(p))
				var n := sin(i * 1.7 + j * 0.9)
				cols.append(Color(0.62, 0.8, 0.95, 0.4) if n > 0.0 else Color(0.5, 0.7, 0.9, 0.2))
		for i in nu:
			for j in nv:
				var a := first + i * (nv + 1) + j
				var b := first + (i + 1) * (nv + 1) + j
				if shell == 0:
					idx.append_array([a, b, a + 1, b, b + 1, a + 1])
				else:
					idx.append_array([a, a + 1, b, b, a + 1, b + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = idx
	arrays[Mesh.ARRAY_COLOR] = cols
	var st := SurfaceTool.new()
	st.create_from_arrays(arrays)
	st.generate_normals()
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.name = "Dome"
	mi.mesh = mesh
	var mat := PeaksProps.material("HallIce")
	mi.material_override = mat
	add_child(mi)
	var body := StaticBody3D.new()
	body.name = "DomeBody"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(mesh.get_faces())
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)


## Filary: cztery między wylotem a środkiem (osłona przed lawiną z wylotu), dwa z tyłu.
func _build_pillars() -> void:
	var ma := _mouth_angle()
	var spots := [[ma + 0.42, 0.5], [ma - 0.42, 0.5], [ma + 1.0, 0.58], [ma - 1.0, 0.58], [ma + PI + 0.7, 0.62], [ma + PI - 0.7, 0.62]]
	for k in spots.size():
		var a: float = spots[k][0]
		var r: float = radius * float(spots[k][1])
		var x := global_position.x + cos(a) * r
		var z := global_position.z + sin(a) * r
		var y := _floor_at(x, z)
		var top := _dome_top(x, z)
		var h := maxf(top - y + 0.6, 6.0)
		var body := StaticBody3D.new()
		body.name = "Pillar%d" % k
		body.collision_layer = 1
		body.collision_mask = 0
		body.set_meta("pillar", true)
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.85
		cyl.height = h
		var cs := CollisionShape3D.new()
		cs.shape = cyl
		cs.position.y = h * 0.5
		body.add_child(cs)
		var model := PeaksProps.instance("hall_pillar")
		model.scale = Vector3(1.0, h / 10.5, 1.0)
		body.add_child(model)
		add_child(body)
		body.global_position = Vector3(x, y - 0.2, z)
		# Lodowy naciek (+Z modelu) od strony wylotu.
		body.rotation.y = atan2(mouth.x, mouth.z)
		pillars.append(Vector4(x, y, z, 1.1))


## Wysokość sklepienia nad punktem (od środka do brzegu).
func _dome_top(x: float, z: float) -> float:
	var d := Vector2(x - global_position.x, z - global_position.z).length() / radius
	var el := acos(clampf(d, 0.0, 1.0)) / (PI * 0.5)
	return lerpf(_floor_at(x, z), global_position.y + HEIGHT, sin(el * PI * 0.5)) - 0.4


func _build_icicles() -> void:
	var cone := ice_cone(0.32, 1.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cone
	mm.instance_count = ICICLES
	for i in ICICLES:
		var a := _rng.randf() * TAU
		var r := radius * sqrt(_rng.randf()) * 0.85
		var x := global_position.x + cos(a) * r
		var z := global_position.z + sin(a) * r
		var top := _dome_top(x, z)
		var ln := _rng.randf_range(1.2, 3.8)
		var w := _rng.randf_range(0.7, 1.6)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(w, ln, w)), to_local(Vector3(x, top - ln * 0.5 + 0.3, z))))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Icicles"
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_drifts() -> void:
	var lump := SphereMesh.new()
	lump.radius = 1.0
	lump.height = 0.7
	lump.material = PeaksProps.material("PkSnow")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = lump
	mm.instance_count = 14
	for i in mm.instance_count:
		var a := _rng.randf() * TAU
		var r := radius * _rng.randf_range(0.3, 0.85)
		var x := global_position.x + cos(a) * r
		var z := global_position.z + sin(a) * r
		var s := _rng.randf_range(1.2, 2.6)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a).scaled(Vector3(s * 1.4, s * 0.5, s)), to_local(Vector3(x, _floor_at(x, z) - 0.2, z))))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Drifts"
	mi.multimesh = mm
	add_child(mi)


## Światło w hali: chłodna poświata spod sklepienia i jasny wylot (słońce nie wpada przez kopułę).
func _build_lights() -> void:
	for k in 3:
		var a := _mouth_angle() + PI + (k - 1) * 1.6
		var light := OmniLight3D.new()
		light.name = "Glow%d" % k
		light.light_color = Color(0.55, 0.78, 1.0)
		light.light_energy = 1.6
		light.omni_range = 22.0
		light.shadow_enabled = false
		add_child(light)
		light.global_position = global_position + Vector3(cos(a) * radius * 0.45, HEIGHT * 0.55, sin(a) * radius * 0.45)
	var lm := OmniLight3D.new()
	lm.name = "MouthLight"
	lm.light_color = Color(0.9, 0.95, 1.0)
	lm.light_energy = 2.2
	lm.omni_range = 26.0
	add_child(lm)
	lm.global_position = global_position + mouth * radius * 0.8 + Vector3(0, 6.0, 0)


## Czy punkt jest w hali (pod kopułą).
func inside(p: Vector3) -> bool:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length() < radius * 0.92 and p.y < global_position.y + HEIGHT


## Za filarem od strony areny (fala z wylotu przechodzi obok).
func sheltered(p: Vector3) -> bool:
	for pl in pillars:
		var c := Vector3(pl.x, pl.y, pl.z)
		var v := Vector3(p.x - c.x, 0, p.z - c.z)
		var along := v.dot(-mouth)
		var side := Vector3.UP.cross(mouth).normalized()
		if along > -0.2 and along < 4.5 and absf(v.dot(side)) < pl.w + 0.7:
			return true
	return false


## Ryk Matrony: lawina wpada przez wylot i przechodzi przez całą halę (pas w poprzek, od wylotu w głąb).
func wave_from_mouth() -> void:
	if _wave_s >= 0.0:
		return
	_wave_s = 0.0
	var lump := SphereMesh.new()
	lump.radius = 1.0
	lump.height = 1.4
	lump.radial_segments = 10
	lump.rings = 6
	lump.material = PeaksProps.material("PkSnow")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = lump
	mm.instance_count = 60
	_wave = MultiMeshInstance3D.new()
	_wave.name = "HallWave"
	_wave.multimesh = mm
	_wave.top_level = true
	add_child(_wave)
	_powder = PeaksProps.steam(6.0, 70, 5.0, Vector2.ZERO, 2.0)
	_powder.top_level = true
	add_child(_powder)
	Sfx.play(&"roar", global_position + mouth * radius, 0.05)
	GameState.learn(&"avalanche", "hall")


func wave_active() -> bool:
	return _wave_s >= 0.0


## Tupnięcie Matrony: `count` sopli spada w pobliżu punktu (pierwszy prosto na niego).
func drop_icicles(near: Vector3, count: int) -> void:
	for k in count:
		var at := near + (Vector3(_rng.randf_range(-4.0, 4.0), 0, _rng.randf_range(-4.0, 4.0)) if k > 0 else Vector3.ZERO)
		var off := Vector2(at.x - global_position.x, at.z - global_position.z)
		if off.length() > radius * 0.85:
			off = off.normalized() * radius * 0.85
			at = Vector3(global_position.x + off.x, 0, global_position.z + off.y)
		at.y = _floor_at(at.x, at.z)
		_falling.append({"at": at, "t": -_rng.randf_range(0.0, 0.4), "tell": _tell(at), "spike": null, "body": null})


func _tell(at: Vector3) -> MeshInstance3D:
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = ICICLE_RADIUS
	cyl.bottom_radius = ICICLE_RADIUS
	cyl.height = 0.04
	disc.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.08, 0.14, 0.26, 0.6)
	disc.material_override = mat
	disc.top_level = true
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = ICICLE_RADIUS - 0.06
	torus.outer_radius = ICICLE_RADIUS
	rim.mesh = torus
	rim.material_override = PeaksProps.material("PkGlowIce")
	disc.add_child(rim)
	add_child(disc)
	disc.global_position = at + Vector3(0, 0.08, 0)
	disc.scale = Vector3(0.2, 1.0, 0.2)
	return disc


func _process(delta: float) -> void:
	_update_wave(delta)
	_update_icicles(delta)


func _update_wave(delta: float) -> void:
	if _wave_s < 0.0:
		return
	_wave_s += WAVE_SPEED * delta
	var length := radius * 2.0
	var c := global_position + mouth * (radius - _wave_s)
	c.y = _floor_at(c.x, c.z)
	var side := Vector3.UP.cross(mouth).normalized()
	var half := radius * 0.95
	var mm := _wave.multimesh
	for i in mm.instance_count:
		var k := float(i) / mm.instance_count
		var lat := (fmod(k * 7.31, 1.0) - 0.5) * half * 2.0
		var back := fmod(k * 3.17, 1.0) * 5.0
		var p := c + side * lat + mouth * back
		p.y = _floor_at(p.x, p.z) + 0.5 + sin(_wave_s * 0.8 + i) * 0.3 + (1.0 - back / 5.0) * 0.9
		var s := 0.8 + fmod(k * 5.3, 1.0) * 0.9
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _wave_s + i).scaled(Vector3(s * 1.3, s, s)), p))
	_powder.global_position = c + Vector3(0, 2.0, 0)
	if on_front.is_valid():
		on_front.call(self, c, -mouth, half)
	if _wave_s >= length:
		_wave_s = -1.0
		_wave.queue_free()
		_powder.emitting = false
		var pw := _powder
		get_tree().create_timer(4.0).timeout.connect(func() -> void:
			if is_instance_valid(pw):
				pw.queue_free())


func _update_icicles(delta: float) -> void:
	for f: Dictionary in _falling.duplicate():
		f["t"] = float(f["t"]) + delta
		var t: float = f["t"]
		var at: Vector3 = f["at"]
		var tell: MeshInstance3D = f["tell"] if is_instance_valid(f["tell"]) else null
		if t < 0.0:
			continue
		if t < ICICLE_TELL:
			var k := t / ICICLE_TELL
			if tell:
				tell.scale = Vector3(0.2 + 0.8 * k, 1.0, 0.2 + 0.8 * k)
			continue
		if f["spike"] == null:
			var spike := MeshInstance3D.new()
			spike.mesh = ice_cone(0.45, 2.6)
			spike.top_level = true
			add_child(spike)
			f["spike"] = spike
			f["top"] = _dome_top(at.x, at.z)
		var spike := f["spike"] as MeshInstance3D
		var k2 := clampf((t - ICICLE_TELL) / ICICLE_FALL, 0.0, 1.0)
		spike.global_position = Vector3(at.x, lerpf(float(f["top"]) - 1.3, at.y + 1.0, k2 * k2), at.z)
		if k2 >= 1.0 and f["body"] == null:
			_impact(at)
			if tell:
				tell.queue_free()
			f["tell"] = null
			var body := StaticBody3D.new()
			body.collision_layer = 1
			body.collision_mask = 0
			var cyl := CylinderShape3D.new()
			cyl.radius = 0.45
			cyl.height = 2.4
			var cs := CollisionShape3D.new()
			cs.shape = cyl
			body.add_child(cs)
			body.top_level = true
			add_child(body)
			body.global_position = at + Vector3(0, 1.1, 0)
			f["body"] = body
		if t >= ICICLE_TELL + ICICLE_FALL + ICICLE_STAY:
			Effects.burst(get_parent(), at + Vector3(0, 0.8, 0), Color(0.7, 0.88, 1.0), 12)
			spike.queue_free()
			if f["body"]:
				(f["body"] as Node).queue_free()
			_falling.erase(f)


func _impact(at: Vector3) -> void:
	Effects.burst(get_parent(), at + Vector3(0, 0.3, 0), Color(0.75, 0.9, 1.0), 22)
	Sfx.play(&"snap", at)
	var player := get_tree().get_first_node_in_group("player") as Player
	if player and Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() < ICICLE_RADIUS \
			and absf(player.global_position.y - at.y) < 3.0:
		player.take_enemy_damage(ICICLE_DAMAGE, at)
		GameState.learn(&"avalanche_matron", "icicle")
	for n in get_tree().get_nodes_in_group("forest_creature"):
		var c := n as ForestCreature
		if c and not c.dead and c is MatronPup and c.global_position.distance_to(at) < ICICLE_RADIUS + 0.4:
			c.take_hit(999.0, at)


## Sopel: stożek ostrzem w dół z kolorem wierzchołków (shader lodu bierze z niego odcień; biały znaczyłby śnieg).
static func ice_cone(r: float, h: float, color := Color(0.78, 0.92, 1.0, 0.3)) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(color)
	var seg := 6
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var p0 := Vector3(cos(a0) * r, h * 0.5, sin(a0) * r)
		var p1 := Vector3(cos(a1) * r, h * 0.5, sin(a1) * r)
		st.add_vertex(p0)
		st.add_vertex(Vector3(0, -h * 0.5, 0))
		st.add_vertex(p1)
		st.add_vertex(p0)
		st.add_vertex(p1)
		st.add_vertex(Vector3(0, h * 0.5, 0))
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, PeaksProps.material("PkIce"))
	return mesh


func icicles_falling() -> int:
	return _falling.size()
