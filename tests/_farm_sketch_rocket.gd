extends "res://tests/_farm_sketch_hut.gd"
## SZKIC (krok 4b farmy): rakieta na lądowisku obok chatki, dzień i noc. Przyjęta, więc zrzuty biorą model z gry.
##   Godot ... --fixed-fps 60 res://tests/_farm_sketch_rocket.tscn -- look=new out=FOLDER
## Po "--": only=ref,front,back,night,... (kadry), measure (czas karty: stara i nowa rakieta).

var _pod: LandingPod


func _run() -> void:
	SHOT_LIST.merge({
		"front": [Vector3(3.6, 2.3, 14.8), Vector3(-4.6, 2.9, 6.6), Vector2(-0.4, 10.0), 54.0, "day"],
		"back": [Vector3(-11.2, 2.4, 15.2), Vector3(-4.2, 3.0, 7.6), Vector2(-7.0, 9.4), 54.0, "day"],
		"night": [Vector3(3.6, 2.3, 14.8), Vector3(-4.6, 2.9, 6.6), Vector2(-0.4, 10.0), 54.0, "night"],
		"land": [Vector3(3, 4.5, 16.5), Vector3(-2.41, 2.18, 11.09), Vector2(0, 6), 60.0, "day"],  # kamera lądowania z gry
	}, true)
	await super()


func _build() -> void:
	super()
	_pod = level.get_node("Valley/LandingPod") as LandingPod  # rakieta jest już w grze (FarmLook)
	_swap(true)


func _swap(new: bool) -> void:
	super(true)  # chatka zawsze nowa
	if _pod:
		_pod.show_rocket(new)


func _models() -> Array[Node]:
	return [_pod, player]
