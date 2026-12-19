extends Node
## Test przenoszenia animacji (plan postaci, etap 3): Quaternius UAL -> farmer przez SkeletonProfileHumanoid Godota.
## Konfiguracja: mapy kości (BoneMap) do profilu humanoida, kopia farmera do testu (gra dalej używa
## art/models/player.glb bez zmian: przemianowane kości zepsułyby PlayerAnimator) i opcje importu w plikach .import
## (wspólne z modelami postaci: tests/char_import.gd).
## Uruchom dwa razy z importem pomiędzy (kopia farmera dostaje swój .import dopiero przy pierwszym imporcie):
##   Godot_console --headless --path . res://tests/retarget/_setup_retarget.tscn
##   Godot_console --headless --path . --import
##   Godot_console --headless --path . res://tests/retarget/_setup_retarget.tscn
##   Godot_console --headless --path . --import

const UAL_GLB := "res://art/third_party/quaternius_ual1/UAL1_Standard.glb"
const UAL_MAP := "res://art/third_party/quaternius_ual1/ual_bone_map.tres"
const UAL_SKELETON := "PATH:Armature/Skeleton3D"
const FARMER_SRC := "res://art/models/player.glb"
const FARMER_GLB := "res://tests/retarget/farmer_retarget.glb"
const FARMER_MAP := "res://tests/retarget/farmer_bone_map.tres"
const FARMER_SKELETON := "PATH:PlayerRig/Skeleton3D"

## Profil humanoida -> nazwy kości w UAL (nazewnictwo jak Unreal Mannequin).
const UAL_BONES := {
	"Root": "root", "Hips": "pelvis", "Spine": "spine_01", "Chest": "spine_02", "UpperChest": "spine_03",
	"Neck": "neck_01", "Head": "Head",
	"LeftShoulder": "clavicle_l", "LeftUpperArm": "upperarm_l", "LeftLowerArm": "lowerarm_l", "LeftHand": "hand_l",
	"RightShoulder": "clavicle_r", "RightUpperArm": "upperarm_r", "RightLowerArm": "lowerarm_r", "RightHand": "hand_r",
	"LeftUpperLeg": "thigh_l", "LeftLowerLeg": "calf_l", "LeftFoot": "foot_l", "LeftToes": "ball_l",
	"RightUpperLeg": "thigh_r", "RightLowerLeg": "calf_r", "RightFoot": "foot_r", "RightToes": "ball_r",
}
## Palce UAL: profil Thumb/Index/Middle/Ring/Little x Metacarpal|Proximal/Intermediate/Distal.
const UAL_FINGERS := {"Thumb": "thumb", "Index": "index", "Middle": "middle", "Ring": "ring", "Little": "pinky"}

## Profil humanoida -> kości farmera v1: ta sama mapa, której używa gra (jedno źródło).
const FARMER_BONES := PlayerAnimatorV1.BONES


## Scena, nie --script: mapa farmera pochodzi z PlayerAnimator, a ten potrzebuje autoloadów gry.
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/retarget"))
	var ual_bones := UAL_BONES.duplicate()
	for side in ["Left", "Right"]:
		var s: String = "l" if side == "Left" else "r"
		for f: String in UAL_FINGERS:
			var base: String = UAL_FINGERS[f]
			var parts := ["Metacarpal", "Proximal", "Distal"] if f == "Thumb" else ["Proximal", "Intermediate", "Distal"]
			for k in 3:
				ual_bones["%s%s%s" % [side, f, parts[k]]] = "%s_0%d_%s" % [base, k + 1, s]
	CharImport.save_bone_map(UAL_MAP, ual_bones)
	CharImport.save_bone_map(FARMER_MAP, FARMER_BONES)
	if not FileAccess.file_exists(FARMER_GLB) or FileAccess.get_modified_time(FARMER_SRC) > FileAccess.get_modified_time(FARMER_GLB):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(FARMER_SRC), ProjectSettings.globalize_path(FARMER_GLB))
		print("kopia farmera: ", FARMER_GLB)
	# UAL w pozie T: bez poprawki sylwetki. Farmer w pozie A: z poprawką (stopy bez, nie mają palców).
	CharImport.configure(UAL_GLB, UAL_SKELETON, UAL_MAP, false)
	CharImport.configure(FARMER_GLB, FARMER_SKELETON, FARMER_MAP, true)
	get_tree().quit()
