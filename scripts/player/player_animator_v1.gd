class_name PlayerAnimatorV1
extends PlayerAnimator
## Farmer v1 (art/models/player.glb): własne klipy i nazwy kości (wyjątek w kontrakcie, mapa BONES).
## Tylko do porównania z farmerem v2 w grze (przełącznik F7, Player.farmer_v1). Znika w etapie 4d razem
## z modelem, jego klipami i wyjątkiem w walidatorze.
##   Ruch: Idle / Run / Sprint / Jump / Dash (przejścia z krótkim przenikaniem), strzał Shoot na górze ciała,
##   poza siedząca z kości (bez klipu).

const V1_STATES: Array[StringName] = [&"Idle", &"Run", &"Sprint", &"Jump", &"Dash"]
const V1_LOOPED: Array[StringName] = [&"Idle", &"Run", &"Sprint"]
## Nazwa kości z profilu humanoida -> kość farmera v1.
const BONES := {
	&"Root": &"root", &"Hips": &"hips", &"Spine": &"spine", &"Chest": &"chest", &"Neck": &"neck", &"Head": &"head",
	&"LeftShoulder": &"clavicle.L", &"LeftUpperArm": &"upper_arm.L", &"LeftLowerArm": &"forearm.L", &"LeftHand": &"hand.L",
	&"RightShoulder": &"clavicle.R", &"RightUpperArm": &"upper_arm.R", &"RightLowerArm": &"forearm.R", &"RightHand": &"hand.R",
	&"LeftUpperLeg": &"thigh.L", &"LeftLowerLeg": &"shin.L", &"LeftFoot": &"foot.L",
	&"RightUpperLeg": &"thigh.R", &"RightLowerLeg": &"shin.R", &"RightFoot": &"foot.R",
}
## Poza siedząca w pojeździe (nazwy z profilu): [kość, kość-dziecko, kąt w stopniach, cel].
const SEAT_POSE := [
	[&"LeftUpperLeg", &"LeftLowerLeg", 85.0, "forward"], [&"RightUpperLeg", &"RightLowerLeg", 85.0, "forward"],
	[&"LeftLowerLeg", &"LeftFoot", 80.0, "down"], [&"RightLowerLeg", &"RightFoot", 80.0, "down"],
	[&"LeftUpperArm", &"LeftLowerArm", 50.0, "forward"], [&"RightUpperArm", &"RightLowerArm", 50.0, "forward"],
	[&"LeftLowerArm", &"LeftHand", 30.0, "forward"], [&"RightLowerArm", &"RightHand", 30.0, "forward"],
]
## Prędkości, przy których animacje biegu grają z normalną szybkością.
const RUN_REFERENCE_SPEED := 5.0
const SPRINT_REFERENCE_SPEED := 8.5


func _init() -> void:
	ual = false
	states = V1_STATES
	clips = {}
	spaces = {}
	looped = V1_LOOPED
	xfade = 0.15
	xfade_to = {}
	sync = {}
	seat_state = &""
	bones = BONES
	seat_pose = SEAT_POSE
	actions = {&"shoot": {"clip": &"Shoot", "bones": UPPER_BODY, "fadein": 0.03, "fadeout": 0.12}}
	foot_ik = null
	layers = null
	look = null
	springs = []


func tick(delta: float, on_floor: bool) -> void:
	_air_time = 0.0 if on_floor else _air_time + delta


func update(player: Player) -> void:
	if tree == null or seated:
		return
	var horizontal := Vector2(player.velocity.x, player.velocity.z).length()
	var next := &"Idle"
	var playback := 1.0
	if player.is_dashing():
		next = &"Dash"
	elif not player.is_on_floor() and player.velocity.y > -20.0 and (_air_time > 0.12 or player.velocity.y > 1.0):
		next = &"Jump"
	elif horizontal > 0.6:
		if player.sprinting:
			next = &"Sprint"
			playback = clampf(horizontal / SPRINT_REFERENCE_SPEED, 0.7, 1.5)
		else:
			next = &"Run"
			playback = clampf(horizontal / RUN_REFERENCE_SPEED, 0.6, 1.6)
	set_state(next, playback)
