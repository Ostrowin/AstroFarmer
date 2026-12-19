class_name CombatAnimator
extends PlayerAnimator
## Farmer na arenie walki: zwykłe animacje plus dwa cięcia na górze ciała (nogi dalej biegną). Klip UAL „Sword_Attack”
## ma długi zamach, więc wycinamy z niego samo cięcie i zamach powrotny: ręka idzie równo z ciosem.

## Nazwa -> [początek, koniec] w klipie UAL (s).
const CUTS := {&"Slash_1": [0.31, 0.70], &"Slash_2": [0.78, 1.14]}
const SOURCE := &"Sword_Attack"
const FPS := 30.0


func _init() -> void:
	super()
	for cut: StringName in CUTS:
		actions[StringName(String(cut).to_lower())] = {"clip": StringName("combat/%s" % cut), "bones": UPPER_BODY, "fadein": 0.03, "fadeout": 0.16}


func setup(target: Node) -> bool:
	if libraries.is_empty():
		var ual := ual_library()
		var own := AnimationLibrary.new()
		for cut: StringName in CUTS:
			own.add_animation(cut, trim(ual.get_animation(SOURCE), CUTS[cut][0], CUTS[cut][1]))
		libraries = {&"": ual, &"own": own_library(), &"combat": own}
	return super(target)


## Cięcie nr 1-3 serii: w przód, powrotne, w przód.
func slash(combo: int) -> void:
	fire(&"slash_2" if combo == 2 else &"slash_1")


## Kawałek animacji szkieletu od `from` do `to` s.
static func trim(source: Animation, from: float, to: float) -> Animation:
	var out := Animation.new()
	out.length = to - from
	var steps := ceili(out.length * FPS)
	for i in source.get_track_count():
		var type := source.track_get_type(i)
		if type != Animation.TYPE_ROTATION_3D and type != Animation.TYPE_POSITION_3D:
			continue
		var track := out.add_track(type)
		out.track_set_path(track, source.track_get_path(i))
		for k in steps + 1:
			var t := out.length * k / steps
			if type == Animation.TYPE_ROTATION_3D:
				out.rotation_track_insert_key(track, t, source.rotation_track_interpolate(i, from + t))
			else:
				out.position_track_insert_key(track, t, source.position_track_interpolate(i, from + t))
	return out
