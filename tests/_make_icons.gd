extends Node
## Narzędzie: renderuje ikony przedmiotów (art/ui/icons/<id>.png) z modeli znajdziek.
## Uruchamiać w oknie (nie headless): godot --path . res://tests/_make_icons.tscn
## Po "--": only=id1,id2 renderuje tylko te ikony (reszta zostaje bez zmian).

const IDS := [
	&"seed_voidberry", &"seed_crystal_bloom", &"seed_snapper", &"seed_boomshroom", &"seed_mistbloom", &"seed_moonpetal",
	&"crystal", &"sample_glowmoss", &"pollen", &"thorn", &"fertilizer", &"water_misty", &"voidberry", &"mist_fruit",
	&"glow_spores", &"starfall_shard", &"lumen_dust", &"moon_petal",
	&"mycelium_fiber", &"mushroom_log", &"mushroom", &"fungicide", &"spore_mask", &"seed_glade_bloom", &"seed_cluster_shroom", &"spore_pod",
	&"toxin_gland", &"bog_iron", &"waders", &"honey_tea",
	&"seed_honeybell", &"honey", &"old_bones", &"bone_meal",
	&"rice", &"bogmaw_tooth", &"marsh_map",
	&"thermal_pepper", &"frost_core", &"rimecat_pelt", &"seed_heater_bloom", &"seed_thermal_pepper",
	&"warm_bulb", &"ice_pick",
	&"seed_snowglass_lily", &"snowglass_petal", &"songglass_shard", &"matron_crest", &"resonance_harp",
	&"ark_alloy", &"ark_log", &"wyrm_core", &"cryo_rifle", &"cryo_pylon", &"hjaltar_tusk",
]
## Przedmioty bez modelu znajdźki: model zastępczy.
const EXTRA := {
	&"fence_post": "res://art/models/buildings/fence_post_painted.glb",
	&"moon_petal": "res://art/models/pickups/moonpetal.glb",
	&"lumen_dust": "res://art/models/pickups/pollen.glb",
	# Grzybowy Las (materiały z ForestProps).
	&"mycelium_fiber": "res://art/models/forest/mycelium_fiber.glb",
	&"mushroom_log": "res://art/models/forest/mushroom_log.glb",
	&"mushroom": "res://art/models/forest/mushroom_food.glb",
	&"fungicide": "res://art/models/forest/fungicide.glb",
	&"spore_mask": "res://art/models/forest/spore_mask.glb",
	&"spore_pod": "res://art/models/forest/spore_pod.glb",
	# Bagna Mgieł (materiały z MarshProps).
	&"waders": "res://art/models/marsh/waders.glb",
	&"honey_tea": "res://art/models/marsh/honey_tea.glb",
	&"honey": "res://art/models/marsh/honey.glb",
	&"marsh_map": "res://art/models/marsh/plan_scroll.glb",
	# Mroźne Szczyty (materiały z PeaksProps).
	&"ice_pick": "res://art/models/peaks/ice_pick.glb",
	&"cryo_rifle": "res://art/models/peaks/cryo_rifle.glb",
}
const SIZE := 128

var _vp: SubViewport
var _holder: Node3D
var _cam: Camera3D


func _ready() -> void:
	Stylize.enabled = true
	_vp = SubViewport.new()
	_vp.size = Vector2i(SIZE, SIZE)
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.85, 0.95)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 0.85
	_vp.add_child(sun)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_vp.add_child(_cam)
	_holder = Node3D.new()
	_vp.add_child(_holder)
	var only: PackedStringArray = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			only = arg.trim_prefix("only=").split(",")
	for id in IDS + [&"fence_post"]:
		if only.is_empty() or only.has(String(id)):
			await _render(id)
	get_tree().quit()


func _render(id: StringName) -> void:
	for c in _holder.get_children():
		c.free()
	var node: Node3D
	if EXTRA.has(id):
		node = (load(EXTRA[id]) as PackedScene).instantiate()
		if String(EXTRA[id]).contains("/forest/"):
			ForestProps.apply(node, String(id))
		elif String(EXTRA[id]).contains("/marsh/"):
			MarshProps.apply(node, "")
		elif String(EXTRA[id]).contains("/peaks/"):
			PeaksProps.apply(node)
		if id == &"lumen_dust":
			for mi in node.find_children("*", "MeshInstance3D", true, false):
				var m := StandardMaterial3D.new()
				m.albedo_color = Color(0.45, 0.85, 1.0)
				m.emission_enabled = true
				m.emission = Color(0.45, 0.85, 1.0)
				m.emission_energy_multiplier = 0.6
				(mi as MeshInstance3D).material_override = m
	else:
		var p := Pickup.new()
		p.setup(Pickup.entry_for(id))
		p.set_process(false)
		node = p
	_holder.add_child(node)
	for l in node.find_children("*", "Light3D", true, false):
		(l as Light3D).visible = false
	await get_tree().process_frame
	var aabb := _bounds(node)
	var center := aabb.get_center()
	var radius := aabb.size.length() * 0.5
	_cam.size = radius * 2.1
	var dir := Vector3(0.55, 0.45, 1.0).normalized()
	_cam.position = center + dir * (radius * 4.0)
	_cam.look_at(center)
	_cam.near = 0.01
	_cam.far = radius * 10.0
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	img.save_png("res://art/ui/icons/%s.png" % id)
	print("icon ", id)


static func _bounds(node: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if not m.visible:
			continue
		var box := m.global_transform * m.get_aabb()
		result = box if first else result.merge(box)
		first = false
	return result
