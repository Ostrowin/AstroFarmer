extends "res://tests/_farm_look_stage.gd"
## Krok 0 farmy: zrzuty stanu obecnego (docs/Farma_nowy_styl_plan.md). Kadr "ref" stoi jak FA_M.jpg,
## "play" i "home" to kamera gracza z interfejsem. Każdy kadr w dzień, o zmierzchu i w nocy, do tego menu główne.
## Uruchom (z oknem; stały krok zegara, więc zrzuty przed i po są porównywalne):
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1920x1080 --fixed-fps 60 res://tests/_farm_look_shots.tscn
## Wynik: user://farm_look/<pusta|pelna>_<kadr>_<pora>.png i menu.png. Obok "_grey" (wersja szara)
## oraz ref_vs_FA_M.png (gra po lewej, wzór po prawej).
## Po "--": out=FOLDER, only=ref,play,home,menu (kadry), state=empty|full (jedna farma), look=old|new, tag=nazwa.

const MENU := preload("res://scenes/menu.tscn")
const PATTERN := "res://art/source/look_frames/img/FA_M.jpg"

var _out := "user://farm_look"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await prepare()
	_out = ProjectSettings.globalize_path(args.get("out", _out))
	DirAccess.make_dir_recursive_absolute(_out)
	var only: PackedStringArray = String(args.get("only", "ref,play,home,menu")).split(",")
	for full: bool in [false, true]:
		if args.get("state", "full" if full else "empty") != ("full" if full else "empty"):
			continue
		if not only.has("ref") and not only.has("play") and not only.has("home"):
			continue
		await open_farm(full)
		for id: String in VIEWS:
			if not only.has(id):
				continue
			for time: String in TIMES:
				await show_view(id, time)
				var image := _shot("%s_%s_%s" % ["pelna" if full else "pusta", id, time])
				if full and id == "ref" and time == "day":
					_beside_pattern(image)
	if only.has("menu"):
		await _menu()
	await close()
	print("Gotowe: ", _out)
	get_tree().quit()


## Menu główne: ta sama dolina nocą, przelot kamery zatrzymany w stałym miejscu.
func _menu() -> void:
	await close()
	_write_save(true)
	seed(SEED)
	level = MENU.instantiate()
	add_child(level)
	level.set_process(false)
	level.set("_time", 0.6)
	level.call("_process", 0.0)
	await frames(180)
	_shot("menu")


func _shot(shot_name: String) -> Image:
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	if args.has("tag"):
		shot_name += "_" + args["tag"]
	image.save_png(_out.path_join(shot_name + ".png"))
	var grey := image.duplicate() as Image
	grey.convert(Image.FORMAT_L8)
	grey.save_png(_out.path_join(shot_name + "_grey.png"))
	print("zrzut ", shot_name)
	return image


func _beside_pattern(image: Image) -> void:
	var pattern := Image.load_from_file(ProjectSettings.globalize_path(PATTERN))
	var size := image.get_size()
	pattern.convert(Image.FORMAT_RGB8)
	pattern.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	var both := Image.create_empty(size.x * 2, size.y, false, Image.FORMAT_RGB8)
	both.blit_rect(image, Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
	both.blit_rect(pattern, Rect2i(Vector2i.ZERO, size), Vector2i(size.x, 0))
	both.save_png(_out.path_join("ref_vs_FA_M%s.png" % (("_" + args["tag"]) if args.has("tag") else "")))
