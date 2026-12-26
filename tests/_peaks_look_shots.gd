extends "res://tests/_peaks_look_stage.gd"
## Krok 0 Szczytów: zrzuty stanu obecnego (docs/Szczyty_nowy_styl_plan.md). Kadr "ref" jest ustawiony jak PE_M.jpg.
## Uruchom (stały krok zegara, więc zrzuty przed i po są porównywalne przy tym samym "only"):
##   ./tests/_peaks_look_run.ps1 shots
## Wynik: user://peaks_look/<kadr>_<pora>.png, obok "_grey" (wersja szara) i ref_vs_PE_M.png (gra po lewej, wzór po prawej).
## Po "--": out=FOLDER, only=ref,robot (kadry), look=old|new, tag=nazwa, fresh (kadry od nowa), limit=sekundy.

const PATTERN := "res://art/source/look_frames/img/PE_M.jpg"

var _out := "user://peaks_look"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await prepare(840.0)
	_out = ProjectSettings.globalize_path(args.get("out", _out))
	DirAccess.make_dir_recursive_absolute(_out)
	var levels := wanted_levels()
	if levels.is_empty():
		return
	for number in levels:
		if not await open_peaks(number):
			return
		for id: String in wanted(number):
			for time: String in views[id]["times"]:
				await show_view(id, time, 4.0)
				var image := _shot("%s_%s" % [id, time])
				if image == null:
					return
				if id == "ref" and time == "day":
					_beside_pattern(image)
	print("Zrzuty: ", _out)
	finish()


func _shot(shot_name: String) -> Image:
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	var path := _out.path_join(shot_name + _tag())
	var error := image.save_png(path + ".png")
	if error != OK:
		fail("Nie zapisano %s.png: %s" % [path, error_string(error)])
		return null
	var grey := image.duplicate() as Image
	grey.convert(Image.FORMAT_L8)
	grey.save_png(path + "_grey.png")
	print("zrzut ", shot_name)
	return image


func _beside_pattern(image: Image) -> void:
	var pattern := Image.load_from_file(ProjectSettings.globalize_path(PATTERN))
	if pattern == null:
		push_warning("Nie ma wzoru " + PATTERN)
		return
	var size := image.get_size()
	pattern.convert(Image.FORMAT_RGB8)
	pattern.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	var both := Image.create_empty(size.x * 2, size.y, false, Image.FORMAT_RGB8)
	both.blit_rect(image, Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
	both.blit_rect(pattern, Rect2i(Vector2i.ZERO, size), Vector2i(size.x, 0))
	both.save_png(_out.path_join("ref_vs_PE_M%s.png" % _tag()))


func _tag() -> String:
	return ("_" + args["tag"]) if args.has("tag") else ""
