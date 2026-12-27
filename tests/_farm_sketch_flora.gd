extends "res://tests/_farm_sketch_hut.gd"
## Kadry i pomiar drzew, skał i flory farmy (krok 7, już w grze: FarmFlora i LandFlora).
##   Godot ... --fixed-fps 60 res://tests/_farm_sketch_flora.tscn -- look=new out=FOLDER
## Po "--": only=ref,ref_old,field,field_old,field_night,grove,grove_old,high,meadow (kadry),
## measure (czas karty: stare i nowe drzewa, pole i dom). "meadow" = te same kształty w palecie łąki.

## Próba palety miodowej łąki (docs/Laka_nowy_styl_plan.md, punkt 3): LandFlora bierze kolory z zewnątrz.
const MEADOW := {
	"coral": [["22405c", "22789c"], ["22789c", "58c8c0"], ["e0a040", "ffe08a"]],
	"cap": [["44488c", "8a86c0"], ["442c84", "8a5ad0"], ["2a2868", "5a50b0"], ["a088e0", "d8c8ff"]],
	"curl": [["1c4870", "3c8ca0"], ["3c8ca0", "70e0d8"]],
	"boulder": [["38325c", "746c9c"], [], [], [], [], ["b46c30", "f8c044"]],
	"pillar": [["38325c", "746c9c"], [], [], [], [], ["b46c30", "f8c044"]],
	"crystal": [["2a30b0", "6a80ff"], ["38325c", "746c9c"]],
}
const GLADE := Vector2(60, 76)

var _meadow: Node3D


func _build() -> void:
	super()
	GameState.structures = []
	var tools := player.find_children("*", "PlayerInteraction", true, false)[0]
	(tools.get("_grid") as Node3D).visible = false
	(tools.get("_ghost") as Node3D).visible = false
	SHOT_LIST["ref_old"] = SHOT_LIST["ref"]
	SHOT_LIST["grove"] = [Vector3(6.0, 2.6, 23.0), Vector3(-6.0, 3.0, 60.0), Vector2(4.2, 28.0), 60.0, "day"]
	SHOT_LIST["grove_old"] = SHOT_LIST["grove"]
	SHOT_LIST["field"] = [Vector3(1.5, 2.9, 8.5), Vector3(8.5, 1.6, -12.0), Vector2(3.4, 2.6), 60.0, "day"]
	SHOT_LIST["field_old"] = SHOT_LIST["field"]
	SHOT_LIST["field_night"] = SHOT_LIST["field"].slice(0, 4) + ["night"]
	SHOT_LIST["high"] = [Vector3(30.0, 34.0, 62.0), Vector3(0.0, 0.0, -10.0), Vector2(0.0, 5.0), 60.0, "day"]
	SHOT_LIST["rocks"] = [Vector3(5.0, 1.9, -1.0), Vector3(12.5, 0.9, -6.5), Vector2(8.6, -3.4), 50.0, "day"]
	SHOT_LIST["meadow"] = [Vector3(GLADE.x, 2.8, GLADE.y + 13.0), Vector3(GLADE.x, 2.2, GLADE.y), GLADE + Vector2(1.0, 2.4), 50.0, "day"]
	print("na płaskim: %d, wzgórza: %d" % [_flora().items.size(), _flora().hill_count])


func _flora() -> FarmFlora:
	return level.get_node("Valley/FarmFlora") as FarmFlora


func _swap(new: bool) -> void:
	super(true)
	for part: String in FarmLook.OLD_NATURE:
		if part != "ShrubScatter":
			(level.get_node("Valley/" + part) as Node3D).visible = not new
	_flora().visible = new


func _view(id: String) -> void:
	_swap(not id.ends_with("old"))
	if id == "meadow" and _meadow == null:
		_meadow = Node3D.new()
		level.add_child(_meadow)
		for e: Array in [["coral", 0, -5.4, 0.0], ["curl", 0, -2.6, 0.0], ["boulder", 0, -1.0, -3.2], ["pillar", 0, 3.4, -2.6], ["crystal", 0, 4.6, 1.2], ["cap", 1, 8.0, -1.0]]:
			LandFlora.place(_meadow, e[0], e[1], LandFlora.material(e[0], MEADOW[e[0]]), LandFlora.material(e[0], MEADOW[e[0]], true), Transform3D(Basis(), Vector3(GLADE.x + e[2], 0, GLADE.y + e[3])))
	if _meadow:
		_meadow.visible = id == "meadow"
	await super(id)


## Pełna farma, pole i dom, stare i nowe na przemian.
func _measure() -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for view: Array in [["play", "day"], ["play", "night"], ["home", "day"], ["home", "night"]]:
		await show_view(view[0], view[1])
		var sums := {}
		for lap in 3:
			for v: Array in [["stare", false], ["nowe", true]]:
				_swap(v[1])
				await frames(15)
				var times: Array[float] = []
				for i in 60:
					await get_tree().process_frame
					times.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
				times.sort()
				(sums.get_or_add(v[0], []) as Array).append(snappedf(times[30], 0.01))
		for key: String in sums:
			print("%s %s, %s: %s ms" % [view[0], view[1], key, sums[key]])
