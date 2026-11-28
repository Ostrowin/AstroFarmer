class_name MountainRange
extends Node3D
## Horyzont z gór z generatora (MountainGen) zamiast ręcznie postawionych modeli.
## Z ziarna systemu "mountains" (Seeds) losuje dwa pasma wokół środka poziomu: bliższe i niższe
## (`near_radius`) oraz dalsze i wyższe (`far_radius`). Każde pasmo ma przerwy, przez które widać dalsze,
## a 1-2 góry są punktami orientacyjnymi (łuk / pierścień, muszla) w wyraźnie różnych kierunkach.
## Każdy świat ma inny horyzont, ale kompozycja jest stała (odstępy, kierunki, skale).
## Ręcznie: dziecko Node3D z metadaną "kind" (np. &"mount_arch") zostaje przypięte w swoim miejscu
## (opcjonalnie "variant", "scale"); losowe góry omijają jego kierunek.
## Góry stawia na terenie `terrain` (TerrainRing.height_at), zagłębione o `sink`.
## Co klatkę przekazuje mgłę środowiska materiałom gór (MountainGen.fog_from), bo góry liczą mgłę same.

@export var terrain: NodePath
@export var near_radius := 225.0
@export var far_radius := 320.0
@export var near_count := 7
@export var far_count := 9
## Skale pasm (min, max); gór bazowo ok. 80-170 m wysokości.
@export var near_scale := Vector2(0.7, 0.95)
@export var far_scale := Vector2(1.0, 1.35)
## Ile punktów orientacyjnych (łuk / pierścień, muszla).
@export var landmarks := 2
## Przerwy w każdym paśmie (szerokość w stopniach).
@export var gaps := 2
@export var gap_width := 34.0
@export var sink := 6.0
## Ile kształtów każdego gatunku (pula wspólna dla wszystkich światów).
@export var variants := 8
## Wagi gatunków w pasmach (punkty orientacyjne mają swoje).
@export var weights := {&"mount_terrace": 3.0, &"mount_ridge": 2.0, &"mount_shell": 0.6}
## Dodatkowy klucz ziarna (dwa pasma w jednej scenie).
@export var layout_key := "mountains"

## Postawione góry: [rodzaj, wariant, pozycja, obrót, skala] (testy, zrzuty).
var placed: Array = []

var _env: Environment


func _ready() -> void:
	build()


func _process(_delta: float) -> void:
	if _env == null:
		var w := get_viewport().find_world_3d()
		_env = w.environment if w else null
		if _env == null:
			var we := get_tree().root.find_child("WorldEnvironment", true, false) as WorldEnvironment
			_env = we.environment if we else null
	MountainGen.fog_from(_env)


func build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.system(layout_key)
	var taken: Array[float] = []
	for child in get_children():
		if child is Node3D and child.has_meta("kind"):
			var p := (child as Node3D).position
			taken.append(atan2(p.z, p.x))
			_spawn(child.get_meta("kind"), int(child.get_meta("variant", rng.randi() % variants)), p,
				float(child.get_meta("scale", 1.0)), rng, child as Node3D)
	# punkty orientacyjne: kierunki odległe o co najmniej 100°
	var lm_kinds := [&"mount_arch", &"mount_shell"]
	if rng.randf() < 0.5:
		lm_kinds.reverse()
	var base_a := rng.randf() * TAU
	for i in landmarks:
		var a := base_a + i * TAU / maxf(landmarks, 1) + rng.randf_range(-0.4, 0.4)
		if _near_taken(a, taken, deg_to_rad(40.0)):
			continue
		taken.append(a)
		var r := lerpf(near_radius, far_radius, rng.randf_range(0.35, 0.6))
		_spawn(lm_kinds[i % lm_kinds.size()], rng.randi() % variants, Vector3(cos(a) * r, 0, sin(a) * r),
			rng.randf_range(1.0, 1.15), rng)
	_band(near_radius, near_count, near_scale, rng, taken, 0.0)
	_band(far_radius, far_count, far_scale, rng, taken, PI / far_count)


## Pasmo: równe kąty z drganiem, przerwy, wolne kierunki punktów orientacyjnych.
func _band(radius: float, count: int, scale: Vector2, rng: RandomNumberGenerator, taken: Array[float], shift: float) -> void:
	var gap_at: Array[float] = []
	for i in gaps:
		gap_at.append(rng.randf() * TAU)
	var a0 := rng.randf() * TAU + shift
	var mine: Array[float] = []
	for i in count:
		var a := a0 + i * TAU / count + rng.randf_range(-0.3, 0.3) * TAU / count
		if _near_taken(a, gap_at, deg_to_rad(gap_width * 0.5)) or _near_taken(a, taken, deg_to_rad(18.0)):
			continue
		mine.append(a)
		var r := radius * rng.randf_range(0.92, 1.08)
		_spawn(_pick(rng), rng.randi() % variants, Vector3(cos(a) * r, 0, sin(a) * r), rng.randf_range(scale.x, scale.y), rng)
	taken.append_array(mine)


func _pick(rng: RandomNumberGenerator) -> StringName:
	var total := 0.0
	for k: StringName in weights:
		total += float(weights[k])
	var x := rng.randf() * total
	for k: StringName in weights:
		x -= float(weights[k])
		if x <= 0.0:
			return k
	return &"mount_terrace"


func _near_taken(a: float, list: Array[float], width: float) -> bool:
	for b in list:
		if absf(angle_difference(a, b)) < width:
			return true
	return false


func _spawn(kind: StringName, variant: int, pos: Vector3, scale: float, rng: RandomNumberGenerator, holder: Node3D = null) -> void:
	var gen := ProcGen.cached_meshes(kind, Seeds.derive(1, String(kind), variant))
	var model := gen.instantiate()
	for c in model.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(c as GeometryInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	# łuk, pierścień i amonit stoją w płaszczyźnie XY: przodem (oś Z) do środka poziomu;
	# grań w poprzek promienia (wzdłuż horyzontu), reszta dowolnie
	var to_center := atan2(-pos.x, -pos.z)
	var yaw := rng.randf() * TAU
	match kind:
		&"mount_arch", &"mount_shell":
			yaw = to_center + rng.randf_range(-0.25, 0.25)
		&"mount_ridge":
			yaw = to_center + PI * 0.5 + rng.randf_range(-0.35, 0.35)
	var y := 0.0
	var ring := get_node_or_null(terrain) as TerrainRing
	if ring:
		var lp := ring.to_local(to_global(pos))
		y = to_local(ring.to_global(Vector3(lp.x, ring.height_at(lp.x, lp.z), lp.z))).y
	if holder == null:
		holder = Node3D.new()
		holder.name = "%s_%d" % [String(kind).trim_prefix("mount_"), placed.size()]
		add_child(holder)
	holder.position = Vector3(pos.x, y - sink * scale, pos.z)
	holder.rotation = Vector3(0, yaw, 0)
	holder.scale = Vector3.ONE * scale
	model.name = "Model"
	holder.add_child(model)
	placed.append([kind, variant, holder.position, yaw, scale])
