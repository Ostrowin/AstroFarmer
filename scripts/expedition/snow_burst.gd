class_name SnowBurst
extends Node3D
## Śnieg pęka (Mroźne Szczyty, odpowiednik kokonu z grzybni w lesie i wynurzenia z wody na bagnie): zaspa
## wybrzusza się, po niej biegną pęknięcia, sypie się puch, coraz szybciej; po `hatch_time` trzask i obłok
## śniegu, a reżyser wypuszcza stworzenia (sygnał `hatched`). Słychać to z kierunku, więc gracz może się odwrócić.

signal hatched(burst: SnowBurst)

const CRACKS := 7
const PUFFS := 12
const SNOW := Color(0.93, 0.96, 1.0)

@export var hatch_time := 1.5
## Promień zaspy (większe stworzenia = szerzej).
@export var radius := 1.3
## Wysokość terenu (x, z) -> y; pęknięcia biegną po zboczu. Puste = płasko.
var ground: Callable

var done := false

var _t := 0.0
var _mound: MeshInstance3D
var _mound_mat: StandardMaterial3D
var _cracks: Array[MeshInstance3D] = []
var _crack_mat: StandardMaterial3D
var _puffs: Array[MeshInstance3D] = []


func _ready() -> void:
	_mound_mat = StandardMaterial3D.new()
	_mound_mat.albedo_color = SNOW
	_mound_mat.roughness = 0.7
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 1.0
	sphere.is_hemisphere = true
	sphere.radial_segments = 20
	sphere.rings = 8
	_mound = MeshInstance3D.new()
	_mound.mesh = sphere
	_mound.material_override = _mound_mat
	_mound.scale = Vector3(radius * 0.3, 0.01, radius * 0.3)
	add_child(_mound)
	_crack_mat = StandardMaterial3D.new()
	_crack_mat.albedo_color = Color(0.32, 0.4, 0.55)
	_crack_mat.roughness = 0.9
	var crack_mesh := BoxMesh.new()
	crack_mesh.size = Vector3(1.0, 0.03, 0.05)
	for i in CRACKS:
		var c := MeshInstance3D.new()
		c.mesh = crack_mesh
		c.material_override = _crack_mat
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := TAU * i / CRACKS + randf_range(-0.25, 0.25)
		c.rotation.y = -a
		c.set_meta("dir", Vector3(cos(a), 0, sin(a)))
		c.visible = false
		add_child(c)
		_cracks.append(c)
	var puff := SphereMesh.new()
	puff.radius = 0.09
	puff.height = 0.16
	puff.radial_segments = 8
	puff.rings = 4
	for i in PUFFS:
		var p := MeshInstance3D.new()
		p.mesh = puff
		p.material_override = _mound_mat
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.visible = false
		add_child(p)
		_puffs.append(p)
	Sfx.play(&"step_soil", global_position)  # zastępczo: chrzęst śniegu (dźwięki robi autor)


func _process(delta: float) -> void:
	_t += delta
	var k := clampf(_t / hatch_time, 0.0, 1.0)
	if not done:
		# Zaspa rośnie i drży, pęknięcia wydłużają się od środka.
		var shake := sin(_t * lerpf(14.0, 40.0, k)) * 0.04 * k
		_mound.scale = Vector3(radius * (0.3 + 0.6 * k) + shake, radius * 0.45 * k * k + 0.01, radius * (0.3 + 0.6 * k) - shake)
		for i in CRACKS:
			var start := float(i) / CRACKS * 0.5
			var c := _cracks[i]
			var len := clampf((k - start) / (1.0 - start), 0.0, 1.0) * radius * 1.6
			c.visible = len > 0.05
			if c.visible:
				var dir: Vector3 = c.get_meta("dir")
				var mid := dir * (radius * 0.35 + len * 0.5)
				c.position = Vector3(mid.x, _h(mid) + 0.02, mid.z)
				c.scale = Vector3(len, 1.0, 1.0 + k)
		# Puch sypie się z wierzchu (gęściej pod koniec).
		for p in _puffs:
			if not p.visible:
				if randf() < delta * lerpf(2.0, 12.0, k):
					var a := randf() * TAU
					var d := sqrt(randf()) * radius * 0.7
					p.position = Vector3(cos(a) * d, radius * 0.3 * k, sin(a) * d)
					p.scale = Vector3.ONE * randf_range(0.6, 1.3)
					p.visible = true
			else:
				p.position += Vector3(0, delta * 0.6, 0)
				p.scale *= 1.0 + delta * 1.5
				if p.scale.x > 2.2:
					p.visible = false
		if _t >= hatch_time:
			_burst()
	else:
		var fade := clampf(1.0 - (_t - hatch_time) / 1.0, 0.0, 1.0)
		_mound.scale = Vector3(radius * 1.1, radius * 0.08 * fade + 0.01, radius * 1.1)
		for c in _cracks:
			c.visible = fade > 0.05
		if fade <= 0.0:
			queue_free()


func _h(local: Vector3) -> float:
	if not ground.is_valid():
		return 0.0
	var o := global_position
	return float(ground.call(o.x + local.x, o.z + local.z)) - o.y


func _burst() -> void:
	done = true
	for p in _puffs:
		p.visible = false
	Sfx.play(&"stun", global_position)  # zastępczo: trzask
	Effects.burst(get_parent(), global_position + Vector3(0, 0.3, 0), SNOW, 34)
	hatched.emit(self)
