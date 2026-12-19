class_name AvalancheSlope
extends Node3D
## Stok lawinowy pod nawisem (etap 2 Mroźnych Szczytów, docs/Mrozne_Szczyty_etap2.md). Hałas podnosi napięcie śniegu
## (0-100, samo opada 3/s): strzał w promieniu 25 m +6, trafienie w nawis +40, wybuch +25, podmuch Gale Pipera +15.
## Pęknięcie pod nawisem rośnie od 50, od 75 sypie się z niego śnieg. Przy 100 nawis się odrywa (1,5 s dudnienia
## i pył), a fala (pas 16 m, 14 m/s) schodzi linią spadku. Trafienia (farmer: 30 i zasypanie; stwory: małe giną,
## duże ogłuszone) rozstrzyga PeaksStage2. Za skałą (od strony dołu) bezpiecznie. Po lawinie na dole zostają zwały
## do końca wyprawy (spowalniają). Węzeł stoi na nawisie, ścieżka fali w świecie.

enum State { CALM, RUMBLE, WAVE, DONE }

const DECAY := 3.0
const RUMBLE_TIME := 1.5
const SPEED := 14.0
const WIDTH := 16.0
const DAMAGE := 30.0
const NOISE_RADIUS := 25.0
const SHOT_TENSION := 6.0
const HIT_TENSION := 40.0
const BLAST_TENSION := 25.0
const GUST_TENSION := 15.0
## Spowolnienie na zwałach (mnożnik prędkości).
const DEBRIS_SPEED := 0.55

var path := PackedVector3Array()
var path_s := PackedFloat32Array()
## Osłony: Vector4(x, y, z, promień).
var rocks: Array[Vector4] = []
var tension := 0.0
var state := State.CALM
var front := 0.0
## Zwały: Vector3(x, z, promień).
var debris: Array[Vector3] = []
## Rozstrzyga trafienia fali (PeaksStage2.avalanche_front).
var on_front: Callable

var _t := 0.0
var _trickle := 0.0
var _cornice: Node3D
var _body: StaticBody3D
var _crack: Node3D
var _wave: MultiMeshInstance3D
var _powder: GPUParticles3D


func _ready() -> void:
	add_to_group("avalanche_slope")
	var fall := fall_dir(0.0)
	global_basis = Basis.looking_at(-fall, Vector3.UP)  # +Z w dół stoku (przewieszenie nawisu)
	_cornice = PeaksProps.instance("cornice")
	_cornice.name = "Cornice"
	add_child(_cornice)
	_body = StaticBody3D.new()
	_body.name = "CorniceBody"
	_body.collision_layer = 1
	_body.collision_mask = 0
	_body.set_meta("avalanche_slope", self)
	var shape := BoxShape3D.new()
	shape.size = Vector3(14.0, 2.4, 4.5)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(0, 0.5, 1.0)
	_body.add_child(cs)
	add_child(_body)
	# Pęknięcie pod nawisem: zygzak z krótkich odcinków (rośnie z napięciem).
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.24, 0.38)
	mat.roughness = 0.9
	_crack = Node3D.new()
	_crack.name = "Crack"
	_crack.position = Vector3(0, -0.4, 3.4)
	_crack.visible = false
	add_child(_crack)
	var x := -6.0
	var z := 0.0
	var k := 0
	while x < 6.0:
		var step := 0.8 + 0.5 * absf(sin(k * 2.3))
		var nz := 0.35 * sin(k * 1.9 + 0.5)
		var seg := BoxMesh.new()
		seg.size = Vector3(Vector2(step, nz - z).length() + 0.05, 0.08, 0.12 + 0.05 * absf(sin(k * 3.1)))
		var mi := MeshInstance3D.new()
		mi.mesh = seg
		mi.material_override = mat
		mi.position = Vector3(x + step * 0.5, 0, (z + nz) * 0.5)
		mi.rotation.y = -atan2(nz - z, step)
		_crack.add_child(mi)
		x += step
		z = nz
		k += 1
	for r in rocks:
		_add_rock(r)


func get_scan_info() -> Dictionary:
	return {"id": &"avalanche", "name": "Cornice"}


func top() -> Vector3:
	return path[0]


func bottom() -> Vector3:
	return path[path.size() - 1]


func length() -> float:
	return path_s[path_s.size() - 1]


## Punkt na ścieżce fali (s w metrach od nawisu).
func point_at(s: float) -> Vector3:
	var n := path.size()
	if s <= 0.0:
		return path[0]
	for i in n - 1:
		if path_s[i + 1] >= s:
			return path[i].lerp(path[i + 1], (s - path_s[i]) / maxf(path_s[i + 1] - path_s[i], 0.001))
	return path[n - 1]


## Kierunek spływu (poziomy) przy s.
func fall_dir(s: float) -> Vector3:
	var a := point_at(s)
	var b := point_at(s + 3.0)
	var d := Vector3(b.x - a.x, 0.0, b.z - a.z)
	if d.length_squared() < 0.0001:
		d = Vector3(path[path.size() - 1].x - path[0].x, 0.0, path[path.size() - 1].z - path[0].z)
	return d.normalized()


## Odległość punktu od ścieżki (w poziomie).
func distance_to_path(p: Vector3) -> float:
	var best := INF
	for i in path.size() - 1:
		var a := Vector2(path[i].x, path[i].z)
		var b := Vector2(path[i + 1].x, path[i + 1].z)
		var ab := b - a
		var t := clampf((Vector2(p.x, p.z) - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		best = minf(best, Vector2(p.x, p.z).distance_to(a + ab * t))
	return best


## Hałas w punkcie: podnosi napięcie, jeśli blisko stoku.
func noise(at: Vector3, amount: float) -> void:
	if state != State.CALM:
		return
	if distance_to_path(at) <= NOISE_RADIUS or at.distance_to(top()) <= NOISE_RADIUS:
		add_tension(amount)


func add_tension(amount: float) -> void:
	if state != State.CALM:
		return
	tension = minf(100.0, tension + amount)
	if tension >= 100.0:
		trigger()


## Nawis się odrywa: dudnienie, potem fala.
func trigger() -> void:
	if state != State.CALM:
		return
	state = State.RUMBLE
	_t = 0.0
	tension = 100.0
	Sfx.play(&"boom", top(), 0.1)
	Effects.burst(get_parent(), top() + Vector3(0, 1.0, 0), Color(0.95, 0.97, 1.0), 40)
	GameState.learn(&"avalanche", "see")


func sheltered(p: Vector3) -> bool:
	var fall := fall_dir(maxf(0.0, _s_near(p)))
	var side := Vector3.UP.cross(fall).normalized()
	for r in rocks:
		var v := p - Vector3(r.x, r.y, r.z)
		var along := v.dot(fall)
		if along > -0.3 and along < r.w + 3.0 and absf(v.dot(side)) < r.w + 0.6 and absf(v.y) < r.w + 3.0:
			return true
	return false


## Najbliższe s na ścieżce dla punktu.
func _s_near(p: Vector3) -> float:
	var best := INF
	var best_s := 0.0
	for i in path.size():
		var d := Vector2(p.x - path[i].x, p.z - path[i].z).length()
		if d < best:
			best = d
			best_s = path_s[i]
	return best_s


## Mnożnik prędkości na zwałach (1 = brak).
func slow_at(p: Vector3) -> float:
	for d in debris:
		if Vector2(p.x - d.x, p.z - d.y).length() < d.z:
			return DEBRIS_SPEED
	return 1.0


func _process(delta: float) -> void:
	_t += delta
	match state:
		State.CALM:
			tension = maxf(0.0, tension - DECAY * delta)
			_crack.visible = tension > 50.0
			if _crack.visible:
				_crack.scale.x = clampf((tension - 40.0) / 60.0, 0.2, 1.0)
			if tension > 75.0:
				_trickle -= delta
				if _trickle <= 0.0:
					_trickle = 0.35
					var at := global_transform * Vector3(randf_range(-6.0, 6.0), 0.0, 3.4)
					Effects.burst(get_parent(), at, Color(0.95, 0.97, 1.0), 5)
		State.RUMBLE:
			_cornice.position = Vector3(sin(_t * 47.0), 0.0, cos(_t * 41.0)) * 0.08
			if _t >= RUMBLE_TIME:
				_start_wave()
		State.WAVE:
			front += SPEED * delta
			var c := point_at(front)
			var dir := fall_dir(front)
			_place_wave(c, dir)
			if on_front.is_valid():
				on_front.call(self, c, dir, WIDTH * 0.5)
			if front >= length():
				_settle()


func _start_wave() -> void:
	state = State.WAVE
	front = 0.0
	_cornice.visible = false
	_body.collision_layer = 0
	_crack.visible = false
	var lump := SphereMesh.new()
	lump.radius = 1.0
	lump.height = 1.4
	lump.radial_segments = 10
	lump.rings = 6
	lump.material = PeaksProps.material("PkSnow")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = lump
	mm.instance_count = 46
	_wave = MultiMeshInstance3D.new()
	_wave.name = "Wave"
	_wave.multimesh = mm
	_wave.top_level = true
	add_child(_wave)
	_powder = PeaksProps.steam(4.0, 60, 4.0, Vector2.ZERO, 2.5)
	_powder.name = "Powder"
	_powder.top_level = true
	add_child(_powder)
	Sfx.play(&"roar", top(), 0.05)


func _place_wave(c: Vector3, dir: Vector3) -> void:
	var side := Vector3.UP.cross(dir).normalized()
	var mm := _wave.multimesh
	for i in mm.instance_count:
		var k := float(i) / mm.instance_count
		var lat := (fmod(k * 7.31, 1.0) - 0.5) * WIDTH
		var back := fmod(k * 3.17, 1.0) * 7.0
		var p := c + side * lat - dir * back
		p.y = c.y + 0.6 + sin(_t * 9.0 + i) * 0.35 + (1.0 - back / 7.0) * 0.8
		var s := 0.7 + fmod(k * 5.3, 1.0) * 1.0
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _t * 3.0 + i).scaled(Vector3(s * 1.3, s, s)), p))
	_powder.global_position = c + Vector3(0, 1.5, 0)


## Fala doszła na dół: zwały zostają do końca wyprawy (spowalniają), nawis już nie wróci.
func _settle() -> void:
	state = State.DONE
	if _wave:
		_wave.queue_free()
	if _powder:
		_powder.emitting = false
	add_debris(0.55)


## Zwały na dolnej części ścieżki (od ułamka `from` długości do końca): strefy spowolnienia i grudy.
func add_debris(from := 0.6) -> void:
	var lump := SphereMesh.new()
	lump.radius = 1.0
	lump.height = 1.2
	lump.radial_segments = 10
	lump.rings = 6
	lump.material = PeaksProps.material("PkSnow")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = lump
	var count := 70
	mm.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name) + debris.size()
	var len_ := length()
	for i in count:
		var s := lerpf(from, 1.0, rng.randf()) * len_
		var c := point_at(s)
		var side := Vector3.UP.cross(fall_dir(s)).normalized()
		var p := c + side * rng.randf_range(-WIDTH * 0.5, WIDTH * 0.5)
		p.y = _ground_y(p) + rng.randf_range(-0.2, 0.3)
		var sc := rng.randf_range(0.4, 1.1)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc * 1.4, sc * 0.8, sc)), p))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Debris"
	mi.multimesh = mm
	mi.top_level = true
	add_child(mi)
	for k in 4:
		var s := lerpf(from, 1.0, (k + 0.5) / 4.0) * len_
		var c := point_at(s)
		debris.append(Vector3(c.x, c.z, WIDTH * 0.45))


var ground: Callable


func _ground_y(p: Vector3) -> float:
	return float(ground.call(p.x, p.z)) if ground.is_valid() else p.y


func _add_rock(r: Vector4) -> void:
	var body := StaticBody3D.new()
	body.name = "Cover"
	body.collision_layer = 1
	body.collision_mask = 0
	body.top_level = true
	var shape := SphereShape3D.new()
	shape.radius = r.w
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	var model := PeaksProps.instance("boulder")
	model.scale = Vector3.ONE * (r.w / 0.8)
	body.add_child(model)
	add_child(body)
	body.global_position = Vector3(r.x, r.y, r.z)
	body.rotation.y = r.x * 0.37
