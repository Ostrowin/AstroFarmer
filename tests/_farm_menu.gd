extends Node
## Kadry, czas startu i pomiar karty menu głównego (kadr A). Prawdziwa scena menu, zapis testowy.
##   Godot ... res://tests/_farm_menu.tscn -- out=FOLDER

const TEST_SAVE := "user://test_menu_shot_save.json"

var _out := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	_run.call_deferred()


func _run() -> void:
	GameState.save_path = TEST_SAVE
	GameState.new_game(9)
	GameState.save_game()
	var start := Time.get_ticks_msec()
	var menu := (load("res://scenes/menu.tscn") as PackedScene).instantiate()
	add_child(menu)
	print("menu: scena gotowa po %d ms" % (Time.get_ticks_msec() - start))
	var longest := 0
	var last := Time.get_ticks_msec()
	while menu.has_node("Curtain"):
		await get_tree().process_frame
		longest = maxi(longest, Time.get_ticks_msec() - last)
		last = Time.get_ticks_msec()
	print("menu: całe tło widać po %d ms, najdłuższa klatka %d ms" % [last - start, longest])
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for shot: Array in [["m0", 0.0], ["m1", 10.0], ["m2", 30.0]]:
		menu.set("_time", shot[1])
		for i in 60:
			await get_tree().process_frame
		var times: Array[float] = []
		for i in 60:
			await get_tree().process_frame
			times.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		times.sort()
		await RenderingServer.frame_post_draw
		if _out != "":
			get_viewport().get_texture().get_image().save_png(_out.path_join(shot[0] + ".png"))
		print("Mesh menu %s: karta %.2f ms" % [shot[0], times[30]])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	get_tree().quit()
