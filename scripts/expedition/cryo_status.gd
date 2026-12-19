class_name CryoStatus
extends Node
## Zamrażanie z Cryo Rifle (nagroda za The Mimic Crew, docs/Mrozne_Szczyty_etap3.md): węzeł przypięty do trafionego stwora.
## 3 trafienia w 4 s zamrażają na 2,5 s (stwory Szczytów, przyzwyczajone do mrozu: 5 trafień): nie rusza się, a pistolet
## bije ×1,5. Bossy (od BOSS_HEALTH życia) tylko zwalniają o 20% na 2 s: co piąta klatka fizyki jest pomijana.

const NAME := "CryoStatus"
const WINDOW := 4.0
const FREEZE := 2.5
const HITS := 3
const HITS_PEAKS := 5
const BOSS_HEALTH := 250.0
const BOSS_SLOW := 2.0
const PISTOL_MULT := 1.5
const PEAKS_IDS: Array[StringName] = [&"shardskipper", &"gale_piper", &"driftroller", &"rimecat", &"frostskater", &"echoveil",
	&"thawborer", &"rimeweaver", &"avalanche_pup", &"puffmite"]

var frozen := 0.0
var slowed := 0.0
var hits := 0

var _left := 0.0
var _ice: MeshInstance3D
var _frame := 0
var _paused := false


## Trafienie mrozem. Zwraca stan stwora.
static func hit(target: Node3D) -> CryoStatus:
	var s := of(target)
	if s == null:
		s = CryoStatus.new()
		s.name = NAME
		target.add_child(s)
	s._add()
	return s


static func of(target: Object) -> CryoStatus:
	return (target as Node).get_node_or_null(NAME) as CryoStatus if target is Node else null


static func is_frozen(target: Object) -> bool:
	var s := of(target)
	return s != null and s.frozen > 0.0


func _needed() -> int:
	var info: Dictionary = get_parent().call("get_scan_info") if get_parent().has_method("get_scan_info") else {}
	return HITS_PEAKS if PEAKS_IDS.has(info.get("id", &"")) else HITS


func _boss() -> bool:
	return float(get_parent().get("max_health")) >= BOSS_HEALTH if get_parent().get("max_health") != null else false


func _add() -> void:
	if _boss():
		slowed = BOSS_SLOW
		GameState.learn(&"cryo_rifle", "slow")
		return
	if frozen > 0.0:
		return
	hits += 1
	_left = WINDOW
	if hits >= _needed():
		hits = 0
		frozen = FREEZE
		if get_parent().has_method("stun"):
			get_parent().call("stun", FREEZE)
		_show(true)
		GameState.learn(&"cryo_rifle", "freeze")


func _show(on: bool) -> void:
	if on and _ice == null:
		_ice = MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.95
		s.height = 1.9
		s.radial_segments = 8
		s.rings = 5
		_ice.mesh = s
		_ice.material_override = PeaksProps.material("PkClearIce")
		_ice.position.y = 0.6
		get_parent().add_child(_ice)
	if _ice:
		_ice.visible = on


func _physics_process(delta: float) -> void:
	var target := get_parent()
	if frozen > 0.0:
		frozen -= delta
		if frozen <= 0.0:
			_show(false)
			Effects.burst(target.get_parent(), (target as Node3D).global_position + Vector3(0, 0.6, 0), Color(0.8, 0.95, 1.0), 14)
	elif hits > 0:
		_left -= delta
		if _left <= 0.0:
			hits = 0
	if slowed > 0.0:
		slowed -= delta
		_frame += 1
		var skip := _frame % 5 == 0 and slowed > 0.0
		if skip != _paused:
			_paused = skip
			target.set_physics_process(not skip)
