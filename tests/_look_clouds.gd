extends "res://tests/_farm_look_stage.gd"
## Cienie chmur nowego wyglądu na farmie (docs/Wspolny_wyglad_plan.md): zrzuty bez cieni i z cieniami oraz koszt.
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1920x1080 res://tests/_look_clouds.tscn -- look=new out=FOLDER
## Po "--": out=FOLDER (zrzuty), bench (koszt na karcie), strength=0.6 (siła), finer=4 (ile razy mniejsze plamy), at=0.1,0.3 (przesunięcie chmur), only=ref,play, film (10 s ruchu, z --write-movie i --fixed-fps 30).


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await prepare()
	await open_farm(true)
	for key: String in ["strength", "finer"]:
		if args.has(key):
			dn.look.overrides[{"strength": "cloud_shadow", "finer": "cloud_finer"}[key]] = float(args[key])
			dn.look.set_new(true)
	var only: PackedStringArray = String(args.get("only", "ref,play")).split(",")
	for id: String in only:
		for time: String in ["day", "dusk"]:
			if time == "dusk" and args.has("bench"):
				continue
			await show_view(id, time)
			if args.has("bench"):
				var diff: Array[float] = []
				var full: Array[float] = []
				for r in 6:
					var on := await _gpu(true)
					diff.append(on - await _gpu(false))
					full.append(on)
				diff.sort()
				full.sort()
				print("## %s %s: z cieniami %.2f ms, cienie kosztują %.2f ms (%.2f-%.2f)" % [id, time, full[3], (diff[2] + diff[3]) * 0.5, diff[0], diff[5]])
				continue
			if args.has("film"):
				dn.clouds.offset = Vector2(0.31, 0.62)
				dn.clouds.set_process(true)
				print("FILM od klatki ", Engine.get_process_frames())
				await frames(300)
				get_tree().quit()
				return
			dn.clouds.enabled = false
			await frames(5)
			_save("%s_%s_0" % [id, time])
			dn.clouds.enabled = true
			var spots: PackedStringArray = String(args.get("at", "0.13,0.37;0.2,0.45;0.3,0.6;0.42,0.2")).split(";")
			for i in spots.size():
				dn.clouds.offset = Vector2(float(spots[i].get_slice(",", 0)), float(spots[i].get_slice(",", 1)))
				await frames(5)
				_save("%s_%s_%d" % [id, time, i + 1])
	await close()
	get_tree().quit()


func _gpu(on: bool) -> float:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	dn.clouds.enabled = on
	await frames(10)
	var out: Array[float] = []
	for i in 60:
		await get_tree().process_frame
		out.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	out.sort()
	return out[30]


func _save(file: String) -> void:
	DirAccess.make_dir_recursive_absolute(args["out"])
	get_viewport().get_texture().get_image().save_png(String(args["out"]).path_join(file + ".png"))
