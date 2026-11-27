class_name Pickup
extends StaticBody3D
## Znajdźka na wyprawie: nasiona, kryształy, rzadka próbka albo ulepszenie wyprawy.

## Rodzaj: "seed", "crystal", "sample", "artifact", "plan" (projekt do warsztatu: E od razu go uczy).
var kind := "seed"
var item_id: StringName
var amount := 1
## Rzadkie znalezisko mocniej podnosi Przebudzenie.
var rare := false
var scan_id: StringName
var scan_name := ""
var color := Color.WHITE
## Dla "artifact": {"id", "name", "desc"}.
var buff: Dictionary = {}
## Wyrzucone z plecaka: ponowne podniesienie nie podnosi Przebudzenia.
var dropped := false
## Widoczne i do podniesienia tylko nocą (nocne znajdźki).
var night_only := false
## Fałszywa znajdźka z halucynacji: znika przy podniesieniu.
var phantom := false
## Dla "plan": ulepszenie-projekt (np. &"plan_waders") i nazwa tego, co się z niego robi.
var plan_id: StringName
var plan_name := ""

## Modele z Blendera. Brak modelu = bryły z kodu.
const MODELS := {
	"seed": preload("res://art/models/pickups/seed.glb"),
	"crystal": preload("res://art/models/pickups/crystal.glb"),
	"artifact": preload("res://art/models/pickups/relic.glb"),
	"plan": preload("res://art/models/marsh/plan_scroll.glb"),
}
## Modele dla konkretnych przedmiotów (ważniejsze niż model rodzaju).
const ITEM_MODELS := {
	&"seed_moonpetal": preload("res://art/models/pickups/moonpetal.glb"),
}
const SAMPLE_MODELS := {
	&"glow_spores": preload("res://art/models/pickups/glowcap.glb"),
	&"mycelium_fiber": preload("res://art/models/forest/mycelium_fiber.glb"),
	&"mushroom_log": preload("res://art/models/forest/mushroom_log.glb"),
	&"mushroom": preload("res://art/models/forest/mushroom_food.glb"),
	&"fungicide": preload("res://art/models/forest/fungicide.glb"),
	&"spore_pod": preload("res://art/models/forest/spore_pod.glb"),
	&"toxin_gland": preload("res://art/models/marsh/toxin_gland.glb"),
	&"bog_iron": preload("res://art/models/marsh/bog_iron.glb"),
	&"old_bones": preload("res://art/models/marsh/old_bones.glb"),
	&"bone_meal": preload("res://art/models/marsh/bone_meal.glb"),
	&"rice": preload("res://art/models/marsh/rice.glb"),
	&"bogmaw_tooth": preload("res://art/models/marsh/bogmaw_tooth.glb"),
	&"starfall_shard": preload("res://art/models/pickups/starfall.glb"),
	&"sample_glowmoss": preload("res://art/models/pickups/glowmoss.glb"),
	&"pollen": preload("res://art/models/pickups/pollen.glb"),
	&"thorn": preload("res://art/models/pickups/thorn.glb"),
	&"fertilizer": preload("res://art/models/pickups/fertilizer.glb"),
	&"water_misty": preload("res://art/models/pickups/misty_water.glb"),
	&"voidberry": preload("res://art/models/pickups/voidberry.glb"),
	&"mist_fruit": preload("res://art/models/pickups/mist_fruit.glb"),
}

## Przedmioty z modelem bagna (kolor z wierzchołków, shader bagna).
const MARSH_ITEMS: Array[StringName] = [&"toxin_gland", &"bog_iron", &"old_bones", &"bone_meal", &"rice", &"bogmaw_tooth"]

var _visual: Node3D
var _time := 0.0
var _from_model := false


func setup(entry: Dictionary) -> void:
	kind = entry.get("kind", "seed")
	item_id = entry.get("item", &"")
	amount = int(entry.get("amount", 1))
	rare = entry.get("rare", false)
	scan_id = entry.get("scan", &"")
	scan_name = entry.get("scan_name", "")
	color = entry.get("color", Color.WHITE)
	buff = entry.get("buff", {})
	dropped = entry.get("dropped", false)
	night_only = entry.get("night_only", false)
	phantom = entry.get("phantom", false)
	plan_id = entry.get("plan", &"")
	plan_name = entry.get("plan_name", "")


## Projekt do warsztatu leżący na wyprawie (np. Waders w dziupli olbrzyma na bagnach).
static func plan_entry(id: StringName, name: String) -> Dictionary:
	return {"kind": "plan", "plan": id, "plan_name": name, "color": Color(1.0, 0.85, 0.5), "rare": true}


## Opis znajdźki dla dowolnego przedmiotu z plecaka (np. wyrzuconego).
static func entry_for(id: StringName, amount := 1) -> Dictionary:
	var entry := {"item": id, "amount": amount, "kind": "sample", "color": Color(0.8, 0.8, 0.9)}
	var text := String(id)
	if text.begins_with("seed_"):
		var plant := PlantCatalog.get_plant(StringName(text.trim_prefix("seed_")))
		if plant:
			entry.merge({"kind": "seed", "color": plant.accent_color, "scan": plant.id, "scan_name": plant.display_name}, true)
		return entry
	match id:
		&"crystal":
			entry.merge({"kind": "crystal", "color": Color(0.45, 0.95, 1.0), "scan": &"crystal_vein", "scan_name": "Crystal Vein"}, true)
		&"sample_glowmoss":
			entry.merge({"rare": true, "color": Color(0.85, 1.0, 0.4), "scan": &"glowmoss", "scan_name": "Glowmoss"}, true)
		&"pollen":
			entry.merge({"color": Color(1.0, 0.85, 0.25), "scan": &"pollenbug", "scan_name": "Pollenbug"}, true)
		&"thorn":
			entry["color"] = Creature.THORN_COLOR
		&"fertilizer":
			entry["color"] = RaidMarks.FERTILIZER_COLOR.lightened(0.3)
		&"water_misty":
			entry.merge({"color": MistySpring.WATER, "scan": &"misty_spring", "scan_name": "Misty Spring"}, true)
		&"voidberry":
			entry["color"] = Color(0.62, 0.3, 0.95)
		&"mist_fruit":
			entry["color"] = Color(0.6, 0.85, 1.0)
		&"glow_spores":
			entry.merge({"color": Color(0.35, 1.0, 0.65), "scan": &"glowcap", "scan_name": "Glowcap"}, true)
		&"starfall_shard":
			entry.merge({"rare": true, "color": Color(1.0, 0.6, 0.3), "scan": &"starfall", "scan_name": "Starfall Shard"}, true)
		&"lumen_dust":
			entry.merge({"color": Color(0.45, 0.85, 1.0), "scan": &"lumimoth", "scan_name": "Lumimoth"}, true)
		&"moon_petal":
			entry["color"] = Color(0.82, 0.72, 1.0)
		&"mycelium_fiber":
			entry.merge({"color": Color(0.6, 0.95, 1.0), "scan": &"mycelium_fiber", "scan_name": "Mycelium Fiber"}, true)
		&"spore_pod":
			entry.merge({"rare": true, "color": Color(0.75, 0.45, 1.0), "scan": &"spore_pod", "scan_name": "Spore Pod"}, true)
		&"toxin_gland":
			entry.merge({"color": Color(0.75, 1.0, 0.25), "scan": &"toxin_gland", "scan_name": "Toxin Gland"}, true)
		&"bog_iron":
			entry.merge({"color": Color(0.75, 0.4, 0.2), "scan": &"bog_iron", "scan_name": "Bog Iron"}, true)
		&"old_bones":
			entry.merge({"color": Color(0.9, 0.86, 0.72), "scan": &"old_bones", "scan_name": "Old Bones"}, true)
		&"bone_meal":
			entry["color"] = Color(0.92, 0.9, 0.82)
		&"rice":
			entry.merge({"color": Color(0.95, 0.78, 0.35), "scan": &"rice", "scan_name": "Rice"}, true)
		&"bogmaw_tooth":
			entry.merge({"rare": true, "color": Color(1.0, 0.75, 0.3), "scan": &"bogmaw_tooth", "scan_name": "Bogmaw Tooth"}, true)
	return entry


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	var shape := SphereShape3D.new()
	shape.radius = 0.55
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.45
	add_child(collision)
	_visual = Node3D.new()
	add_child(_visual)
	_build_visual()
	_time = randf() * TAU


func _process(delta: float) -> void:
	_time += delta
	if night_only:
		var awake := GameState.night_amount(GameState.time_of_day) > 0.5
		if awake != visible:
			visible = awake
			collision_layer = 4 if awake else 0
	match kind:
		"artifact", "plan":
			_visual.rotation.y += delta * 1.5
			_visual.position.y = (0.0 if _from_model else 0.25) + sin(_time * 2.0) * 0.1
		"seed":
			if ITEM_MODELS.has(item_id):
				return
			_visual.position.y = sin(_time * 2.5) * 0.05
			_visual.rotation.y += delta * 0.6


func display_name() -> String:
	if kind == "artifact":
		return buff.get("name", "Upgrade")
	if kind == "plan":
		return "%s (plan)" % plan_name
	return PlantCatalog.item_name(item_id)


func get_scan_info() -> Dictionary:
	if scan_id == &"":
		return {}
	return {"id": scan_id, "name": scan_name}


func _build_visual() -> void:
	var scene: PackedScene = ITEM_MODELS.get(item_id)
	if scene == null:
		scene = SAMPLE_MODELS.get(item_id) if kind == "sample" else MODELS.get(kind)
	if scene:
		_build_model(scene)
		return
	match kind:
		"seed":
			_mesh(_sphere(0.17), Vector3(0, 0.35, 0), color, 1.0)
			_mesh(_sphere(0.12, 0.04), Vector3(0.12, 0.5, 0), Color(0.35, 0.75, 0.4), 0.0, Vector3(0, 0, -0.6))
			_mesh(_cylinder(0.02, 0.2), Vector3(0, 0.12, 0), Color(0.35, 0.6, 0.35))
		"crystal":
			for i in 4:
				var angle := TAU * i / 4.0
				var tilt := Vector3(cos(angle) * 0.4, 0, sin(angle) * 0.4)
				var pos := Vector3(cos(angle) * 0.15, 0.25, sin(angle) * 0.15)
				_mesh(_cone(0.1, 0.5 + 0.12 * i), pos, color, 1.3, tilt)
		"sample":
			for i in 7:
				var angle := TAU * i / 7.0
				var r := 0.18 + 0.12 * (i % 2)
				_mesh(_sphere(0.13 + 0.03 * (i % 3)), Vector3(cos(angle) * r, 0.1, sin(angle) * r), color, 1.6)
			var light := OmniLight3D.new()
			light.light_color = color
			light.light_energy = 0.6 if night_only else 1.2
			light.omni_range = 3.0
			light.position.y = 0.6
			add_child(light)
		"artifact":
			var box := BoxMesh.new()
			box.size = Vector3(0.35, 0.35, 0.35)
			_mesh(box, Vector3(0, 0.35, 0), color, 1.4, Vector3(0.6, 0, 0.6))
			_mesh(_cylinder(0.35, 0.12), Vector3(0, -0.2, 0), Color(0.5, 0.48, 0.6))
			var glow := OmniLight3D.new()
			glow.light_color = color
			glow.light_energy = 1.5
			glow.omni_range = 4.0
			glow.position.y = 0.6
			add_child(glow)


func _build_model(scene: PackedScene) -> void:
	_from_model = true
	var model := scene.instantiate() as Node3D
	if kind == "artifact":
		# Cokół stoi, klejnot z pierścieniem unosi się i obraca.
		add_child(model)
		var gem := model.get_node_or_null("Gem") as Node3D
		if gem:
			model.remove_child(gem)
			_visual.add_child(gem)
	else:
		_visual.add_child(model)
	if item_id in MARSH_ITEMS or kind == "plan":
		MarshProps.apply(model, "")  # modele bagna: kolor z wierzchołków, shader bagna
	if kind == "seed" and not ITEM_MODELS.has(item_id):
		# Jeden model nasiona dla wszystkich roślin; kolor z rośliny.
		var body := model.get_node_or_null("Body") as MeshInstance3D
		if body:
			body.material_override = PlantVisuals.material(color, 0.4)
	if rare or kind == "artifact" or item_id == &"water_misty" or night_only:
		var light := OmniLight3D.new()
		light.light_color = color
		light.light_energy = 0.6 if night_only else 1.2
		light.omni_range = 3.0
		light.position.y = 0.6
		add_child(light)


func _mesh(mesh: Mesh, pos: Vector3, mesh_color: Color, glow := 0.0, rot := Vector3.ZERO) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.rotation = rot
	instance.material_override = PlantVisuals.material(mesh_color, glow)
	_visual.add_child(instance)


static func _sphere(radius: float, height := -1.0) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0 if height < 0.0 else height
	mesh.radial_segments = 8
	mesh.rings = 4
	return mesh


static func _cylinder(radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	return mesh


static func _cone(radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 5
	return mesh
