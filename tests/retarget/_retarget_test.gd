extends Node3D
## Test przenoszenia animacji Quaternius UAL na farmera (plan postaci, etap 3). Najpierw _setup_retarget.gd i --import.
## Obok siebie: farmer z własną animacją (jeśli ma odpowiednik), farmer z animacją UAL, manekin UAL z tą samą animacją.
## Animacje UAL trafiają do AnimationPlayera farmera jako biblioteka "ual": ścieżki ścieżek to %GeneralSkeleton:<kość
## z profilu humanoida>, więc działają na każdym szkielecie przemianowanym na ten profil.
## Wynik: art/source/sketches/retarget_<ruch>.gif (15 kl./s), klatki w `out=`.
## Uruchom (z oknem, stały czas gry):
##   Godot_v4.7.2-stable_win64.exe --path . --windowed --resolution 960x540 --fixed-fps 30 res://tests/retarget/_retarget_test.tscn -- out=<katalog>
## Po "--": only=idle,jog (tylko te ruchy).

const FARMER := "res://tests/retarget/farmer_retarget.glb"
const UAL := "res://art/third_party/quaternius_ual1/UAL1_Standard.glb"
const GIF := "res://art/source/sketches/retarget_%s.gif"
## [nazwa, klipy UAL po kolei, własny klip farmera albo "", czas nagrania w s]. Import obcina przyrostek „_Loop”
## i sam zapętla takie klipy (Idle_Loop -> Idle); po zapętlonym klipie kolejka by stanęła, więc skok bez Jump.
const CLIPS := [
	["idle", ["Idle"], "Idle", 3.0],
	["walk", ["Walk"], "", 2.4],
	["jog", ["Jog_Fwd"], "Run", 2.0],
	["sprint", ["Sprint"], "Sprint", 2.0],
	["jump", ["Jump_Start", "Jump_Land"], "Jump", 2.2],
	["roll", ["Roll"], "Dash", 1.6],
	["pistol", ["Pistol_Aim_Neutral", "Pistol_Shoot", "Pistol_Shoot"], "Shoot", 2.4],
	["fixing", ["Fixing_Kneeling"], "", 3.0],
	["pickup", ["PickUp_Table"], "", 2.6],
	["driving", ["Driving"], "", 2.0],
]

var _out := ""
var _only: PackedStringArray = []
var _actors: Array[AnimationPlayer] = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.trim_prefix("out=")
		elif a.begins_with("only="):
			_only = a.trim_prefix("only=").split(",")
	if _out == "":
		_out = OS.get_user_data_dir().path_join("retarget_frames")
	DirAccess.make_dir_recursive_absolute(_out)
	_stage()
	var ual_scene := load(UAL) as PackedScene
	var farmer_scene := load(FARMER) as PackedScene
	var ual_lib: AnimationLibrary = null
	var specs := [["farmer: own", farmer_scene, -1.5], ["farmer: UAL", farmer_scene, 0.0], ["UAL mannequin", ual_scene, 1.5]]
	for s: Array in specs:
		var actor := (s[1] as PackedScene).instantiate() as Node3D
		add_child(actor)
		actor.position = Vector3(float(s[2]), 0, 0)
		actor.rotation.y = deg_to_rad(-20.0)
		var ap := actor.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		if s[1] == ual_scene and ual_lib == null:
			ual_lib = ap.get_animation_library(&"")
		_actors.append(ap)
		var label := Label3D.new()
		label.text = s[0]
		label.font_size = 40
		label.pixel_size = 0.004
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color(0.1, 0.1, 0.12)
		label.outline_modulate = Color(1, 1, 1, 0.7)
		label.position = Vector3(float(s[2]), 2.25, 0)
		add_child(label)
	# Farmerowi z UAL (i manekinowi) biblioteka UAL; własny farmer gra swoje animacje.
	_actors[1].add_animation_library(&"ual", ual_lib)
	_record.call_deferred()


func _stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.58, 0.63, 0.68)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.82, 0.9)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-45), deg_to_rad(-30), 0)
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.45, 0.52, 0.48)
	ground.material_override = gm
	add_child(ground)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.position = Vector3(1.1, 1.35, 4.3)
	cam.look_at(Vector3(0, 0.92, 0), Vector3.UP)
	cam.make_current()


func _record() -> void:
	for c: Array in CLIPS:
		if not _only.is_empty() and not _only.has(c[0]):
			continue
		var ual_clips: Array = c[1]
		var own: String = c[2]
		# Start wszystkich naraz.
		var own_ap := _actors[0]
		if own != "" and own_ap.has_animation(own):
			own_ap.play(own)
			own_ap.get_animation(own).loop_mode = Animation.LOOP_LINEAR
		else:
			own_ap.play(&"Idle")
		_play_chain(_actors[1], ual_clips, "ual/")
		_play_chain(_actors[2], ual_clips, "")
		var frames := int(float(c[3]) * 30.0)
		for k in frames:
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			if img.get_width() > 1280:
				img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_BILINEAR)
			img.save_png(_out.path_join("%s_%03d.png" % [c[0], k]))
		_encode(c[0])
	get_tree().quit()


func _play_chain(ap: AnimationPlayer, clips: Array, prefix: String) -> void:
	ap.clear_queue()
	ap.play(StringName(prefix + clips[0]))
	ap.seek(0.0, true)
	for i in range(1, clips.size()):
		ap.queue(StringName(prefix + clips[i]))


func _encode(clip: String) -> void:
	var gif := ProjectSettings.globalize_path(GIF % clip)
	var args := ["-y", "-loglevel", "error", "-framerate", "30", "-i", _out.path_join(clip + "_%03d.png"),
		"-vf", "fps=15,scale=720:-1:flags=lanczos,split[s0][s1];[s0]palettegen=max_colors=192[p];[s1][p]paletteuse=dither=bayer:bayer_scale=4", gif]
	var output := []
	var code := OS.execute("ffmpeg", args, output, true)
	print("gif %s (%s)" % [gif, "ok" if code == 0 else str(output)])
