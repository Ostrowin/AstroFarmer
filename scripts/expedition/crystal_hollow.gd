class_name CrystalHollow
extends Node3D
## Dolina Kryształowych Golemów (Crystalsong Hollow, mini-biom etapu 2 Szczytów, docs/Mrozne_Szczyty_etap2.md): kotlinka
## ok. 32 m (PeaksTerrain.hollow), w której nie pada śnieg i jest ciepło (+4/s, HeatSource), zamieć tu nie wchodzi.
## Różowo-złota kryształowa trawa i kamyki, złote drobiny w powietrzu, 11 drzew Songglass, krąg siedmiu śpiących
## golemów (arena) z Prism Wardenem w środku, kryształowe skały na krawędzi, odłamki Songglass Shard u stóp drzew.
## Węzeł stoi w środku Doliny.

const TREES := 11
const GOLEMS := 7
const GOLEM_RING := 7.5
const SHARDS := Vector2i(4, 6)
const HEAT := 4.0
const GRASS := 900

var radius := 16.0
var ground: Callable
var level_seed := 0
var trees: Array[SongglassTree] = []
var golems: Array[StaticBody3D] = []
var warden: PrismWarden
var heat: HeatSource

var _rng := RandomNumberGenerator.new()
var _light: OmniLight3D


func _ready() -> void:
	add_to_group("crystal_hollow")
	_rng.seed = Seeds.derive(level_seed, "hollow_props")
	_build_ground()
	_build_rim()
	_build_trees()
	_build_golems()
	_build_motes()
	# Ciepła różowo-złota poświata kryształów (nocą mocniejsza).
	_light = OmniLight3D.new()
	_light.name = "Glow"
	_light.light_color = Color(1.0, 0.72, 0.75)
	_light.omni_range = radius * 1.4
	_light.shadow_enabled = false
	_light.position.y = 5.0
	add_child(_light)
	heat = HeatSource.new()
	heat.radius = radius + 2.0
	heat.heat = HEAT
	heat.scan_id = &"crystalsong_hollow"
	heat.scan_name = "Crystalsong Hollow"
	heat.aim_height = -2.0  # kula do skanu pod ziemią: nie zasłania Wardena w środku
	add_child(heat)
	warden = PrismWarden.new()
	warden.name = "PrismWarden"
	warden.ground_height = ground
	warden.home = global_position
	warden.home_radius = GOLEM_RING + 4.0
	warden.trees = trees
	add_child(warden)
	warden.global_position = _at(Vector2.ZERO)
	warden.rotation.y = _rng.randf() * TAU


func get_scan_info() -> Dictionary:
	return {"id": &"crystalsong_hollow", "name": "Crystalsong Hollow"}


func _at(off: Vector2) -> Vector3:
	var x := global_position.x + off.x
	var z := global_position.z + off.y
	return Vector3(x, float(ground.call(x, z)) if ground.is_valid() else global_position.y, z)


func contains(p: Vector3, margin := 0.0) -> bool:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length() < radius + margin


## Kryształowa trawa i kamyki (dwa kolory: osobne siatki), gęsto na dnie, rzadziej na brzegu.
func _build_ground() -> void:
	for k in 2:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.045
		cone.height = 1.0
		cone.radial_segments = 4
		cone.rings = 1
		cone.material = PeaksProps.material("PkCrystalRose" if k == 0 else "PkCrystalGold")
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = cone
		mm.instance_count = GRASS / 2
		for i in mm.instance_count:
			var a := _rng.randf() * TAU
			var r := radius * 1.05 * sqrt(_rng.randf())
			var p := _at(Vector2(cos(a), sin(a)) * r)
			var h := _rng.randf_range(0.15, 0.5)
			var tilt := Basis(Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)).normalized(), _rng.randf_range(0.0, 0.35))
			mm.set_instance_transform(i, Transform3D(tilt.scaled(Vector3(1.0, h, 1.0)), p + Vector3(0, h * 0.45, 0)))
		var mi := MultiMeshInstance3D.new()
		mi.name = "Grass%d" % k
		mi.multimesh = mm
		mi.top_level = true
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var pebble := SphereMesh.new()
		pebble.radius = 0.15
		pebble.height = 0.22
		pebble.radial_segments = 6
		pebble.rings = 3
		pebble.material = cone.material
		var pm := MultiMesh.new()
		pm.transform_format = MultiMesh.TRANSFORM_3D
		pm.mesh = pebble
		pm.instance_count = 60
		for i in pm.instance_count:
			var a := _rng.randf() * TAU
			var r := radius * sqrt(_rng.randf())
			var s := _rng.randf_range(0.5, 1.4)
			pm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * 0.7, s)),
				_at(Vector2(cos(a), sin(a)) * r) + Vector3(0, 0.03, 0)))
		var pi := MultiMeshInstance3D.new()
		pi.name = "Pebbles%d" % k
		pi.multimesh = pm
		pi.top_level = true
		add_child(pi)


## Kryształowe skały na krawędzi kotlinki (głaz z czapą śniegu i pęczek kryształów).
func _build_rim() -> void:
	var crystals := MultiMesh.new()
	crystals.transform_format = MultiMesh.TRANSFORM_3D
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.14
	cone.height = 1.0
	cone.radial_segments = 6
	cone.material = PeaksProps.material("PkCrystalRose")
	crystals.mesh = cone
	crystals.instance_count = 16 * 4
	var idx := 0
	for k in 16:
		var a := TAU * k / 16.0 + _rng.randf_range(-0.1, 0.1)
		var r := radius * _rng.randf_range(1.0, 1.12)
		var p := _at(Vector2(cos(a), sin(a)) * r)
		var rock := PeaksProps.instance("boulder")
		rock.name = "RimRock%d" % k
		rock.scale = Vector3.ONE * _rng.randf_range(1.1, 1.8)
		rock.rotation.y = _rng.randf() * TAU
		rock.top_level = true
		add_child(rock)
		rock.global_position = p + Vector3(0, 0.3, 0)
		for j in 4:
			var q := p + Vector3(_rng.randf_range(-0.7, 0.7), 0.8, _rng.randf_range(-0.7, 0.7))
			var h := _rng.randf_range(0.6, 1.3)
			var tilt := Basis(Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)).normalized(), _rng.randf_range(0.0, 0.4))
			crystals.set_instance_transform(idx, Transform3D(tilt.scaled(Vector3(1.0, h, 1.0)), q + Vector3(0, h * 0.4, 0)))
			idx += 1
	var mi := MultiMeshInstance3D.new()
	mi.name = "RimCrystals"
	mi.multimesh = crystals
	mi.top_level = true
	add_child(mi)


func _build_trees() -> void:
	for k in TREES:
		var a := TAU * k / TREES + 0.3 + _rng.randf_range(-0.15, 0.15)
		var r := _rng.randf_range(10.5, 14.0)
		var tree := SongglassTree.new()
		tree.name = "Songglass%d" % k
		tree.height = _rng.randf_range(4.0, 8.5)
		tree.top_level = true
		add_child(tree)
		tree.global_position = _at(Vector2(cos(a), sin(a)) * r)
		tree.rotation.y = _rng.randf() * TAU
		trees.append(tree)
	# Odłamki Songglass Shard u stóp drzew.
	var want := _rng.randi_range(SHARDS.x, SHARDS.y)
	for k in want:
		var tree := trees[(k * 2) % trees.size()]
		var a := _rng.randf() * TAU
		var p := tree.global_position + Vector3(cos(a), 0, sin(a)) * 1.3
		p.y = float(ground.call(p.x, p.z)) + 0.05 if ground.is_valid() else p.y
		var pickup := Pickup.new()
		pickup.setup(Pickup.entry_for(&"songglass_shard", 1))
		pickup.top_level = true
		add_child(pickup)
		pickup.global_position = p


## Krąg śpiących golemów (twarzą na zewnątrz): granica areny Wardena; strzał w golema go budzi.
func _build_golems() -> void:
	for k in GOLEMS:
		var a := TAU * k / GOLEMS
		var body := StaticBody3D.new()
		body.name = "Golem%d" % k
		body.collision_layer = 1
		body.collision_mask = 0
		body.top_level = true
		body.set_meta("golem", true)
		var shape := SphereShape3D.new()
		shape.radius = 1.1
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position.y = 0.8
		body.add_child(cs)
		body.add_child(PeaksProps.instance("golem"))
		add_child(body)
		body.global_position = _at(Vector2(cos(a), sin(a)) * GOLEM_RING) - Vector3(0, 0.1, 0)
		body.rotation.y = atan2(cos(a), sin(a))
		golems.append(body)


func _build_motes() -> void:
	var p := GPUParticles3D.new()
	p.name = "Motes"
	p.amount = 90
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.visibility_aabb = AABB(Vector3(-radius, -1, -radius), Vector3(radius * 2, 8, radius * 2))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(radius * 0.85, 2.5, radius * 0.85)
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.25
	pm.gravity = Vector3(0, 0.03, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.0
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.07, 0.07)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.85, 0.55, 0.85)
	quad.material = mat
	p.draw_pass_1 = quad
	p.position.y = 2.8
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


func _process(_delta: float) -> void:
	_light.light_energy = lerpf(0.25, 1.4, ShaderGlobals.night)
