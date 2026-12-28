class_name MountainRange
extends Node3D
## Horyzont z gór z generatora (MountainGen) zamiast ręcznie postawionych modeli.
## Z ziarna systemu "mountains" (Seeds) losuje dwa pasma wokół środka poziomu: bliższe i niższe
## (`near_radius`) oraz dalsze i wyższe (`far_radius`). Każde pasmo ma przerwy, przez które widać dalsze,
## a 1-2 góry są punktami orientacyjnymi (łuk / pierścień, muszla) w wyraźnie różnych kierunkach.
## Każdy świat ma inny horyzont, ale kompozycja jest stała (odstępy, kierunki, skale).
## Ręcznie: dziecko Node3D z metadaną "kind" (np. &"mount_arch") zostaje przypięte w swoim miejscu
## (opcjonalnie "variant", "scale"); losowe góry omijają jego kierunek.
## Góry stawia na terenie `terrain`, zagłębione o `sink`: dowolny węzeł z metodą height_at(x, z) w swoich
## współrzędnych (TerrainRing w bazie i na łące, ForestTerrain, MarshTerrain; poza siatką terenu height_at
## liczy dalej ten sam wzór, więc góry stoją na przedłużeniu wału brzegu mapy).
## Co klatkę przekazuje mgłę środowiska materiałom gór (MountainGen.fog_from), bo góry liczą mgłę same;
## w gęstej mgle (las, bagno) `day_fog` ogranicza ją tak, żeby góry prześwitywały jako sylwetki.

@export var terrain: NodePath
## Gęstość mgły gór w dzień: 0 = jak w środowisku (baza, łąka); > 0 = najwyżej tyle.
@export var day_fog := 0.0
## Gęstość mgły gór nocą (MountainGen.night_fog; w silniku noc ma 0.02, świecenie 300 m dalej by znikło).
@export var night_fog := 0.0024
## Od jakiego udziału mgły (0..1) detal gór gaśnie (tańszy shader; przy +0.13 detalu już nie ma). Domyślnie 0.8;
## na bagnie mniej, bo najbliższe góry mają tam ok. 86% mgły, a detal to różnice odcienia ok. 15%, czyli ok. 2% na ekranie.
@export var detail_fog := 0.8
@export var near_radius := 225.0
@export var far_radius := 320.0
@export var near_count := 7
@export var far_count := 10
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

## Postawione góry: [rodzaj, wariant, pozycja, obrót, skala, pasmo] (testy, zrzuty); pasmo: 0 ręczne i punkty
## orientacyjne, 1 bliższe, 2 dalsze (to samo w metadanej "band" węzła góry).
var placed: Array = []

var _env: Environment
var _band_now := 0
var _home := {}  # góra -> pozycja z układu, gdy open_view() ją odsunął


func _ready() -> void:
	build()


func _process(_delta: float) -> void:
	if _env == null:
		var w := get_viewport().find_world_3d()
		_env = w.environment if w else null
		if _env == null:
			var we := get_tree().root.find_child("WorldEnvironment", true, false) as WorldEnvironment
			_env = we.environment if we else null
	MountainGen.night_fog = night_fog
	MountainGen.detail_fog = detail_fog
	MountainGen.fog_from(_env, day_fog)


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
	_band_now = 1
	_band(near_radius, near_count, near_scale, rng, taken, 0.0)
	_band_now = 2
	_band(far_radius, far_count, far_scale, rng, taken, PI / maxf(far_count, 1))
	_band_now = 0


## Robi miejsce na tarczę na niebie (LandLook): góry, które z punktu `from` stoją bliżej niż `half` stopni od kierunku
## `toward`, przesuwają się po okręgu w bok, każda w swoją stronę. Tylko wygląd: góry są poza mapą i bez kolizji.
func open_view(from: Vector2, toward: Vector2, half: float) -> void:
	close_view()
	for child in get_children():
		var holder := child as Node3D
		if holder == null or holder.has_meta("kind"):
			continue  # przypięta w scenie (np. łuk na łące, w którym stoi tarcza) zostaje na miejscu
		var home := holder.position
		var side := 0.0
		for i in 60:
			var span := _span(holder, from, toward)
			if span.x >= half or span.y <= -half or span.y - span.x > 180.0:
				break
			if side == 0.0:
				side = 1.0 if span.x + span.y >= 0.0 else -1.0
				_home[holder] = home
			var flat := Vector2(home.x, home.z).rotated(deg_to_rad(side * (i + 1)))
			holder.position = Vector3(flat.x, home.y, flat.y)


## Góry orientacyjne (muszla, łuk, pierścień) jako (x, z, promień samej bryły, bez niskiego kopca) widziane z `from`.
func landmark_spots(from: Vector2) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for child in get_children():
		var holder := child as Node3D
		if holder == null or not (String(holder.name).begins_with("shell") or String(holder.name).begins_with("arch")):
			continue
		var at := Vector2(holder.position.x, holder.position.z)
		var span := _span(holder, from, (at - from).normalized())
		out.append(Vector3(at.x, at.y, (at - from).length() * sin(deg_to_rad(clampf((span.y - span.x) * 0.5, 0.0, 60.0))) * 0.45))
	return out


## Góry wracają na miejsca z układu.
func close_view() -> void:
	for holder: Node3D in _home:
		holder.position = _home[holder]
	_home.clear()


## Kąty (stopnie) lewego i prawego brzegu góry względem kierunku `toward`, widziane z `from`.
func _span(holder: Node3D, from: Vector2, toward: Vector2) -> Vector2:
	var out := Vector2(180.0, -180.0)
	for n in holder.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.name in [&"Mist", &"Cloud"]:
			continue
		var box := mi.global_transform * mi.get_aabb()
		for i in 8:
			var p := box.get_endpoint(i)
			var a := rad_to_deg(toward.angle_to(Vector2(p.x, p.z) - from))
			out = Vector2(minf(out.x, a), maxf(out.y, a))
	return out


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
	var ground := get_node_or_null(terrain) as Node3D
	if ground and ground.has_method("height_at"):
		var lp := ground.to_local(to_global(pos))
		var h: float = ground.call("height_at", lp.x, lp.z)
		y = to_local(ground.to_global(Vector3(lp.x, h, lp.z))).y
	if holder == null:
		holder = Node3D.new()
		holder.name = "%s_%d" % [String(kind).trim_prefix("mount_"), placed.size()]
		add_child(holder)
	holder.position = Vector3(pos.x, y - sink * scale, pos.z)
	holder.rotation = Vector3(0, yaw, 0)
	holder.scale = Vector3.ONE * scale
	model.name = "Model"
	holder.add_child(model)
	holder.set_meta("band", _band_now)
	placed.append([kind, variant, holder.position, yaw, scale, _band_now])
