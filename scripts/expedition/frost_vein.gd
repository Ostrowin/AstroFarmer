class_name FrostVein
extends Node3D
## Żyła Frost Core w szczelinie lodowca (Mroźne Szczyty, etap 1): kępa błękitnych kryształów w ścianie szczeliny,
## świeci (nocą mocniej). Przytrzymane E przez 2 s daje 1-2 Frost Core (jak kożuch z Bog Iron na bagnie; ten sam
## interfejs "deep_spot", ale na sucho). Ze szczeliny wyprowadza lodowa pochylnia (kolizja + bryła lodu).

signal dug(spot: FrostVein)

var kind := "vein"
## Wydobycie na sucho (bez sprawdzania poziomu wody, jak na bagnie).
var dry := true
var item: StringName = &"frost_core"
var radius := 2.2
var dig_time := 2.0
var amount := 1
var used := false
var progress := 0.0
## Kierunek do ściany z kryształami (poziomy) i wysokość krawędzi szczeliny nad dnem (pochylnia).
var wall_dir := Vector3.FORWARD
var rim_height := 3.5
## Pochylnia na krawędź (w tunelach i nowych szczelinach etapu 3 niepotrzebna).
var ramp := true

var _crystals: Node3D
var _light: OmniLight3D
var _t := 0.0


func _ready() -> void:
	add_to_group("deep_spot")
	_crystals = Node3D.new()
	add_child(_crystals)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(roundi(global_position.x * 3.0), roundi(global_position.z * 3.0)))
	var side := Vector3.UP.cross(wall_dir).normalized()
	for k in 6:
		var c := PeaksProps.instance("frost_core")
		var at := wall_dir * rng.randf_range(0.7, 1.1) + side * rng.randf_range(-0.9, 0.9) + Vector3.UP * rng.randf_range(0.3, 1.8)
		c.position = at
		var out := (-wall_dir + Vector3.UP * rng.randf_range(-0.2, 0.6) + side * rng.randf_range(-0.4, 0.4)).normalized()
		c.basis = Basis.looking_at(out, Vector3.UP if absf(out.y) < 0.95 else Vector3.RIGHT).rotated(out, rng.randf() * TAU) \
			* Basis(Vector3.RIGHT, -PI / 2.0)
		c.scale = Vector3.ONE * rng.randf_range(0.8, 1.5)
		_crystals.add_child(c)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.5, 0.9, 1.0)
	_light.light_energy = 1.4
	_light.omni_range = 5.0
	_light.position = wall_dir * 0.5 + Vector3.UP * 1.2
	add_child(_light)
	if ramp:
		_build_ramp()


## Lodowa pochylnia od dna szczeliny na krawędź (w stronę przeciwną do ściany z kryształami).
func _build_ramp() -> void:
	var length := rim_height / tan(deg_to_rad(33.0)) + 1.5
	var dir := -wall_dir
	var mid := dir * (length * 0.5 + 0.3) + Vector3.UP * (rim_height * 0.5 - 0.3)
	var pitch := atan2(rim_height, length)
	var b := Basis.looking_at(-dir, Vector3.UP) * Basis(Vector3.RIGHT, pitch)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.8, 0.6, sqrt(length * length + rim_height * rim_height))
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = Transform3D(b, mid)
	body.add_child(cs)
	add_child(body)
	var mesh := BoxMesh.new()
	mesh.size = shape.size + Vector3(0.3, 0.1, 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = PeaksProps.material("Serac")
	mi.transform = cs.transform
	add_child(mi)


func contains(p: Vector3) -> bool:
	return not used and Vector2(p.x - global_position.x, p.z - global_position.z).length() < radius \
		and absf(p.y - global_position.y) < 2.5


func label() -> String:
	return "Frost Core"


## Krok wydobycia (przytrzymane E). Zwraca true, gdy skończone (nagrodę daje wywołujący).
func dig(delta: float) -> bool:
	if used:
		return false
	progress += delta
	_t += delta
	_crystals.position = Vector3(sin(_t * 40.0), 0, cos(_t * 37.0)) * 0.02
	if fmod(_t, 0.4) < delta:
		Sfx.play(&"step_soil", global_position)  # zastępczo: stukanie w lód
		Effects.burst(get_parent(), global_position + wall_dir * 0.8 + Vector3.UP, Color(0.7, 0.95, 1.0), 4)
	if progress >= dig_time:
		used = true
		progress = dig_time
		_finish()
		dug.emit(self)
		return true
	return false


func relax(delta: float) -> void:
	progress = maxf(0.0, progress - delta * 2.0)


func set_night(night: float) -> void:
	if not used:
		_light.light_energy = lerpf(1.0, 2.2, night)


func _finish() -> void:
	Effects.burst(get_parent(), global_position + wall_dir * 0.8 + Vector3.UP, Color(0.55, 0.92, 1.0), 26)
	var tween := create_tween()
	tween.tween_property(_crystals, "scale", Vector3(0.3, 0.3, 0.3), 0.5)
	tween.parallel().tween_property(_light, "light_energy", 0.0, 0.8)
	tween.tween_callback(func() -> void: _crystals.visible = false)
