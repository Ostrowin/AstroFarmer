extends Node
## Pomiar wydajności Mroźnych Szczytów: czas GPU i CPU klatki w kilku ujęciach, z wyłączaniem po kolei składników
## (mgła wolumetryczna i śnieżyca, cienie, detale po rodzajach, robot i źródła, pogoda, shader ziemi).
## Uruchom (z oknem):
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1600x900 res://tests/_peaks_bench.tscn
## Po "--": quick (tylko całość w każdym ujęciu).

const PEAKS := preload("res://scenes/levels/expedition_peaks.tscn")
const SEED := 4242
const WARMUP := 40
const FRAMES := 60

var _peaks: Node3D
var _terrain: PeaksTerrain
var _player: Player
var _vp: RID
var _quick := false


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_quick = OS.get_cmdline_user_args().has("quick")
	GameState.save_path = "user://test_peaks_bench.json"
	GameState.new_game()
	GameState.time_of_day = 0.42
	GameState.start_run({}, {"biome": &"peaks"})
	_peaks = PEAKS.instantiate()
	_peaks.set("return_scene", "")
	(_peaks.get_node("Level/Terrain") as PeaksTerrain).terrain_seed = SEED
	add_child(_peaks)
	await _frames(5)
	_peaks.day_night.drive_clock = false
	_terrain = _peaks.get_node("Level/Terrain") as PeaksTerrain
	_player = _peaks.get_node("Player") as Player
	_player.input_enabled = false
	_player.fall_damage = false
	_vp = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	var t := _terrain
	var to_summit := (t.summit - t.pad_center).normalized()
	var views := [
		["lądowisko", t.pad_center - to_summit * 2.0, t.summit],
		["zagajnik", t.grove + (t.pad_center - t.grove).normalized() * 25.0, t.grove],
		["robot", t.robot + t.robot_facing * 40.0, t.robot],
		["źródła", t.springs_center + (t.pad_center - t.springs_center).normalized() * 30.0, t.springs_center],
		["kocioł", t.summit + (t.pad_center - t.summit).normalized() * 14.0, t.summit],
	]
	for v: Array in views:
		_place(v[1], v[2])
		print("== %s" % v[0])
		await _measure("całość")
		if _quick:
			continue
		var env := (_peaks.get_node("WorldEnvironment") as WorldEnvironment).environment
		env.volumetric_fog_enabled = false
		await _measure("bez mgły wolumetrycznej")
		env.volumetric_fog_enabled = true
		var sun := _peaks.get_node("Sun") as DirectionalLight3D
		sun.shadow_enabled = false
		await _measure("bez cieni")
		sun.shadow_enabled = true
		for node_name in ["Details", "Landmarks", "Weather", "Mountains"]:
			var n := _peaks.get_node("Level/" + node_name) as Node3D
			n.visible = false
			await _measure("bez " + node_name)
			n.visible = true
		var details := _peaks.get_node("Level/Details")
		for kind in ["frost_grass", "frostspire", "chimeglass", "snow_rock", "frost_thistle", "icicles", "heater_bloom"]:
			var hidden: Array[Node3D] = []
			for c in details.get_children():
				if c is MultiMeshInstance3D and String(c.name).begins_with(kind):
					(c as Node3D).visible = false
					hidden.append(c)
			await _measure("bez %s (%d)" % [kind, hidden.size()])
			for c in hidden:
				c.visible = true
		var mesh := _terrain.get_node("Mesh") as MeshInstance3D
		var saved := mesh.material_override
		var plain := StandardMaterial3D.new()
		plain.albedo_color = Color(0.8, 0.8, 0.85)
		mesh.material_override = plain
		await _measure("ziemia prostym materiałem")
		mesh.material_override = saved
	get_tree().quit()


func _place(at: Vector2, look: Vector2) -> void:
	_player.global_position = _terrain.surface_point(at.x, at.y) + Vector3(0, 0.4, 0)
	_player.velocity = Vector3.ZERO
	var dir := (look - at).normalized()
	var yaw := atan2(-dir.x, -dir.y)
	(_player.get_node("CameraPivot") as Node3D).rotation.y = yaw
	(_player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(-4.0)
	(_player.get_node("Visual") as Node3D).rotation.y = yaw


func _measure(label: String) -> Vector3:
	await _frames(WARMUP)
	var gpu := 0.0
	var cpu := 0.0
	for i in FRAMES:
		await get_tree().process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(_vp)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(_vp) + RenderingServer.get_frame_setup_time_cpu()
	gpu /= FRAMES
	cpu /= FRAMES
	var prims := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var calls := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	print("  %-28s GPU %6.2f ms  CPU %5.2f ms  %5d kl./s  %6.2f mln trójk.  %5d wywołań" % [label, gpu, cpu,
		Engine.get_frames_per_second(), prims / 1e6, calls])
	return Vector3(gpu, cpu, prims)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
