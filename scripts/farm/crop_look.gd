class_name CropLook
extends RefCounted
## Nowy wygląd upraw (docs/Farma_nowy_styl_plan.md, krok 6). Gotowe siatki z tools/farm_models/build.gd.
## Włącza go FarmLook; roślina (Plant) pyta tylko, czy jej gatunek ma już nowy model. Stare modele zostają pod przełącznikiem.

const LIBRARY := "res://art/models/plants/farm_crops.scn"
const IDS: Array[StringName] = [&"voidberry", &"crystal_bloom", &"snapper", &"boomshroom", &"mistbloom", &"moonpetal", &"glade_bloom", &"cluster_shroom",
	&"honeybell", &"heater_bloom", &"thermal_pepper", &"snowglass_lily"]
const OUTLINE := preload("res://art/materials/farm_crop_outline.gdshader")
## Mutacja Giant: cała roślina trochę większa, a sam owoc dużo większy (osobny model).
const GIANT_SCALE := 1.2
const NIGHT_LIGHT := 0.9

static var active := false

## Klucz -> lista [nazwa, siatka, ustawienie], np. "voidberry_2", "voidberry_2g" (Giant), "soil", "motes".
static var _parts := {}
static var _outline: ShaderMaterial


static func has(id: StringName) -> bool:
	return active and id in IDS


## Model jak z PlantVisuals.build: węzeł Model, w nim Stage, a u dojrzałych Head (Snapper) albo Cap (Boomshroom).
static func build(data: PlantData, stage: int, mutation: StringName, phase: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Model"
	var body := Node3D.new()
	body.name = "Stage"
	root.add_child(body)
	var look := roundi(float(stage) / float(maxi(1, data.last_stage())) * 2.0)
	for mi in _make("%s_%d%s" % [data.id, look, "g" if mutation == &"giant" else ""]):
		body.add_child(mi)
		mi.set_meta(&"outline", _outline_material())
		mi.set_instance_shader_parameter(&"phase", phase)
		mi.set_instance_shader_parameter(&"ripe", 1.0 if stage >= data.last_stage() else 0.0)
		mi.set_instance_shader_parameter(&"golden", 1.0 if mutation == &"golden" else 0.0)
		mi.set_instance_shader_parameter(&"glowing", 1.0 if mutation == &"glowing" else 0.0)
		mi.set_instance_shader_parameter(&"claw_open", PlantVisuals.CLAW_OPEN)
	if mutation == &"giant":
		body.scale = Vector3.ONE * GIANT_SCALE
	elif mutation == &"glowing":
		var motes := _make("motes")[0]
		motes.set_meta(&"no_outline", true)
		motes.set_instance_shader_parameter(&"tint", data.accent_color)
		root.add_child(motes)
		var light := OmniLight3D.new()
		light.name = "NightLight"
		light.light_color = data.accent_color.lightened(0.3)
		light.omni_range = 2.4
		light.position.y = 0.8
		light.visible = false
		root.add_child(light)
	return root


## Po wyjściu z farmy: rośliny na wyprawach i w menu mają stary wygląd, siatki nie zostają w pamięci.
static func close() -> void:
	active = false
	_parts.clear()
	_outline = null


static func soil_mesh() -> Mesh:
	_load()
	return _parts["soil"][0][1]


static func _make(key: String) -> Array[MeshInstance3D]:
	_load()
	var out: Array[MeshInstance3D] = []
	for part: Array in _parts[key]:
		var mi := MeshInstance3D.new()
		mi.name = part[0]
		mi.mesh = part[1]
		mi.transform = part[2]
		mi.custom_aabb = part[3]
		out.append(mi)
	return out


static func _load() -> void:
	if not _parts.is_empty():
		return
	var scene := (load(LIBRARY) as PackedScene).instantiate()
	for entry in scene.get_children():
		_parts[String(entry.name)] = entry.get_children().map(func(mi: MeshInstance3D) -> Array: return [String(mi.name), mi.mesh, mi.transform, mi.custom_aabb])
	scene.free()


static func _outline_material() -> ShaderMaterial:
	if _outline == null:
		_outline = ShaderMaterial.new()
		_outline.shader = OUTLINE
		_outline.set_shader_parameter("color", Outline.COLOR)
		_outline.set_shader_parameter("width", Outline.WIDTH)
	return _outline
