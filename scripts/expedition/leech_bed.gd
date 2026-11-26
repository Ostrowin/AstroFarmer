class_name LeechBed
extends Node3D
## Łęg pijawek: płat płycizny w trzcinie (MarshTerrain.leech_beds, trzciny dookoła sadzi MarshDetails).
## Trzyma 5-7 pijawek (Leech); zjedzone (przyssane) albo zabite odnawiają się co RESPAWN sekund.
## Boomshroom w pobliżu zabija pijawki w wodzie (grupa "leeches": on_boom).

const RESPAWN := 40.0

var center := Vector3.ZERO
var radius := 5.0
var count := 6
var terrain: MarshTerrain
var swarm: LeechSwarm
var leeches: Array[Leech] = []

var _respawn := 0.0


func _ready() -> void:
	add_to_group("leeches")
	for i in count:
		_spawn()


func _spawn() -> void:
	var leech := Leech.new()
	leech.bed_center = center
	leech.bed_radius = radius
	leech.terrain = terrain
	leech.swarm = swarm
	add_child(leech)
	var at := center
	for attempt in 12:  # tylko w wodzie (brzeg łęgu bywa suchy)
		var a := randf() * TAU
		var d := radius * sqrt(randf()) * 0.8
		var q := Vector3(center.x + cos(a) * d, MarshTerrain.WATER_Y, center.z + sin(a) * d)
		if terrain == null or terrain.water_depth(q.x, q.z) > 0.08:
			at = q
			break
	leech.global_position = at
	leeches.append(leech)


func _process(delta: float) -> void:
	for i in range(leeches.size() - 1, -1, -1):
		if not is_instance_valid(leeches[i]) or leeches[i].dead:
			leeches.remove_at(i)
	if leeches.size() >= count:
		_respawn = 0.0
		return
	_respawn += delta
	if _respawn >= RESPAWN:
		_respawn = 0.0
		_spawn()


## Boomshroom: pijawki w zasięgu giną.
func on_boom(at: Vector3, boom_radius: float) -> int:
	var killed := 0
	for l in leeches:
		if is_instance_valid(l) and not l.dead and Vector2(l.global_position.x - at.x, l.global_position.z - at.z).length() <= boom_radius:
			l.kill()
			killed += 1
	if killed > 0:
		GameState.learn(&"leech", "boom")
	return killed
