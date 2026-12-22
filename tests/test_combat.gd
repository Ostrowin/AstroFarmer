extends Node
## Arena walki: warianty dasha i skoku, bronie, zasady, błysk i rozpad. Zwykły ruch gracza ma zostać bez zmian.
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_combat.tscn

const LAB := preload("res://scenes/levels/combat_lab.tscn")

var _failures := 0
var lab: Node3D
var player: CombatPlayer
var weapons: CombatWeapons


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_tuning()
	_test_dissolve_code()
	# Ustawienia z areny autora zostają: test odkłada je i oddaje.
	var saved := FileAccess.get_file_as_string(CombatTuning.SAVE) if FileAccess.file_exists(CombatTuning.SAVE) else ""
	var save_before := GameState.save_path
	lab = LAB.instantiate()
	add_child(lab)
	player = lab.get("player")
	weapons = lab.get("weapons")
	player.tuning.from_dict({})
	_use("dash", &"roll")
	_use("jump", &"single")
	weapons.select(&"pistol")
	await _frames(20)
	_check(GameState.save_path != save_before, "arena ma własny plik zapisu")
	_test_stock()
	await _test_dash()
	await _test_jump()
	await _test_weapons()
	await _test_scope()
	await _test_rules()
	await _test_fx()
	await _test_queue()
	await _test_tells()
	await _test_wave()
	lab.queue_free()
	await _frames(3)
	_check(GameState.save_path == save_before and Engine.time_scale == 1.0, "po wyjściu wraca zapis gry i czas")
	if saved != "":
		var f := FileAccess.open(CombatTuning.SAVE, FileAccess.WRITE)
		f.store_string(saved)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CombatTuning.SAVE))
	if _failures == 0:
		print("TESTY OK")
	else:
		printerr("TESTY: %d błędów" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _test_tuning() -> void:
	var missing := []
	for group: String in CombatTuning.GROUPS:
		for id: StringName in CombatTuning.GROUPS[group]:
			for param in CombatTuning.params(group, id):
				var limits: Variant = CombatTuning.RANGES.get(param)
				var v: float = CombatTuning.GROUPS[group][id][param]
				if limits == null or v < limits[0] or v > limits[1]:
					missing.append("%s.%s.%s" % [group, id, param])
	_check(missing.is_empty(), "każdy parametr ma zakres suwaka %s" % [missing])
	var t := CombatTuning.new()
	t.dash = &"slide"
	t.rules[&"flow"] = true
	t.set_value("dash", &"slide", "speed", 22.0)
	var path := CombatTuning.SAVE + ".test"
	t.save(path)
	var u := CombatTuning.new()
	u.load_saved(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(u.dash == &"slide" and u.rule_on(&"flow") and u.dash_value("speed") == 22.0, "zapis i odczyt strojenia")
	u.from_dict({"dash": "nope", "changed": {"dash.nope.speed": 1, "x": 2}})
	_check(u.dash == &"slide" and u.changed.is_empty(), "nieznane wartości z pliku są pomijane")


func _test_dissolve_code() -> void:
	var code := HitFx.with_dissolve("shader_type spatial;\nvoid fragment() {\n\t// } w komentarzu\n\tif (true) { ALBEDO = vec3(1.0); }\n}\nvoid light() {}\n")
	var own := code.find("ALBEDO = vec3(1.0)")
	_check(code.find("dissolve.gdshaderinc") < code.find("void fragment") and code.find("discard") < own and code.find("dis_rim") > own
		and code.find("EMISSION +=") < code.find("void light"), "rozpad doklejony do fragment()")
	var plain := StandardMaterial3D.new()
	plain.albedo_color = Color(0.2, 0.4, 0.6)
	_check(HitFx.dissolving(plain).get_shader_parameter(&"albedo_color") == plain.albedo_color, "rozpad zachowuje kolor zwykłego materiału")


func _test_stock() -> void:
	var stock := (load("res://scenes/player/player_expedition.tscn") as PackedScene).instantiate() as Player
	_check(not stock is CombatPlayer, "zwykła wyprawa używa zwykłego gracza")
	_check(is_equal_approx(player.dash_speed, stock.dash_speed) and is_equal_approx(player.dash_time, stock.dash_time)
		and is_equal_approx(player.dash_cooldown, stock.dash_cooldown) and is_equal_approx(player.jump_velocity, stock.jump_velocity),
		"warianty Roll i Single = liczby z gry")
	stock.free()


func _test_dash() -> void:
	var lengths := {}
	for id: StringName in CombatTuning.DASHES:
		_use("dash", id)
		await _place(Vector3(0, 0.05, 10))
		var start := player.global_position
		_check(player.dash(Vector3.RIGHT), "%s: dash rusza" % id)
		await _frames(14)
		lengths[id] = start.distance_to(player.global_position)
		_check(not player.is_dashing() and player.get_node("Visual").visible, "%s: kończy się, farmer widoczny" % id)
		await _frames(8)
		_check(player.dash(Vector3.LEFT) == (player.max_charges() >= 2.0), "%s: drugi dash tylko z drugim ładunkiem" % id)
	_check(lengths[&"blink"] > lengths[&"roll"] + 1.0, "Blink dalej niż Roll (%.1f / %.1f m)" % [lengths[&"blink"], lengths[&"roll"]])
	_use("dash", &"double")
	await _place(Vector3(0, 0.05, 10))
	player.heal(100.0)
	var health := player.health
	player.dash(Vector3.RIGHT)
	player.take_damage(10.0, Vector3.ZERO)
	_check(player.health == health, "Double Roll: unik przez atak bez obrażeń")
	await _frames(20)
	player.take_damage(10.0, Vector3.ZERO)
	_check(player.health < health, "po uniku obrażenia wracają")


func _test_jump() -> void:
	_use("jump", &"single")
	await _place(Vector3(0, 3.0, 10))
	_check(not player.try_air_jump(), "Single: brak skoku w powietrzu")
	_use("jump", &"double")
	await _place(Vector3(0, 0.05, 10))
	player.velocity.y = player.jump_velocity
	player.set("_jumping", true)
	await _frames(10)
	_check(player.try_air_jump() and player.velocity.y > 4.0, "Double Jump: drugi skok")
	_check(not player.try_air_jump(), "Double Jump: trzeciego nie ma")
	var top := 0.0
	for i in 90:
		await get_tree().physics_frame
		top = maxf(top, player.global_position.y)
	_check(top > 2.2 and top < 4.0, "Double Jump: wysokość %.1f m" % top)
	_use("jump", &"slam")
	var dummy := _dummy()
	await _place(dummy.global_position + Vector3(1.6, 4.0, 0))
	dummy.health = dummy.max_health
	_check(player.slam(), "Slam rusza w powietrzu")
	var lowest := dummy.max_health
	for i in 25:
		await get_tree().physics_frame
		lowest = minf(lowest, dummy.health)
	_check(player.is_on_floor() and lowest < dummy.max_health, "Slam rani wokół lądowania")


func _test_weapons() -> void:
	_use("jump", &"single")
	for id: StringName in CombatTuning.WEAPONS:
		lab.call("clear")
		await _frames(2)
		weapons.select(id)
		var rot := await _frozen(&"rotling", Vector3(0, 0, 7.6))
		rot.max_health = 500.0
		rot.health = 500.0
		await _place(Vector3(0, 0.05, 10))
		if id == &"longshot":
			await _scope_on()
		await _aim(rot.global_position + Vector3(0, 0.6, 0))
		weapons.charge = 1.0
		weapons.fire()
		weapons.hold_scope = false
		await _frames(25)
		_check(rot.health < 500.0, "%s trafia (%.0f obrażeń)" % [id, 500.0 - rot.health])
	for id: StringName in [&"lance", &"arc"]:
		lab.call("clear")
		await _frames(2)
		weapons.select(id)
		var a := await _frozen(&"rotling", Vector3(0, 0, 6))
		var b := await _frozen(&"rotling", Vector3(0, 0, 3))
		for r: ForestCreature in [a, b]:
			r.health = 500.0
		await _place(Vector3(0, 0.05, 10))
		await _aim(b.global_position + Vector3(0, 0.6, 0))
		weapons.charge = 1.0
		weapons.fire()
		await _frames(3)
		_check(a.health < 500.0 and b.health < 500.0, "%s trafia dwa cele" % id)


## Czułe punkty: ma je każdy wróg areny; zwykła broń ×2, snajperka ×3 i tylko z lunety.
func _test_scope() -> void:
	var kinds: Dictionary = lab.get("ENEMIES")
	for kind: StringName in kinds:
		if kind == &"mixed":
			continue
		lab.call("clear")
		await _frames(2)
		var e := await _frozen(kind, Vector3(0, 0, -2))
		if kind == &"sporebat":
			e.global_position.y = 1.2
		e.max_health = 900.0
		e.health = 900.0
		var spot := HeadSpot.of(e)
		_check(spot != null and spot.radius <= 0.25, "%s: ma mały czuły punkt" % kind)
		if spot == null:
			continue
		# Od przodu: w grze stworzenia idą przodem (+Z) do gracza.
		e.rotation.y = 0.0
		await _place(Vector3(0, 0.05, 8))
		weapons.select(&"pistol")
		await _aim(spot.global_position)
		weapons.fire()
		_check(is_equal_approx(e.health, 880.0), "%s: pistolet w czuły punkt ×2 (%.0f)" % [kind, 900.0 - e.health])
		e.health = 900.0
		weapons.select(&"longshot")
		await _scope_on()
		await _aim(spot.global_position)
		_check(weapons.head_target == e and spot.visible, "%s: punkt świeci w lunecie i łapie celownik" % kind)
		weapons.fire()
		_check(is_equal_approx(e.health, 780.0), "%s: snajperka w czuły punkt ×3 (%.0f)" % [kind, 900.0 - e.health])
		weapons.hold_scope = false
		player.set_scoping(false)
		await _real(0.4)
		await _frames(2)
		_check(not spot.visible and player.get_node("Visual").visible, "%s: po lunecie punkt gaśnie, farmer wraca" % kind)
	# Ciało bez premii, bez lunety brak strzału, ściana zasłania.
	lab.call("clear")
	await _frames(2)
	var rot := await _frozen(&"rotling", Vector3(0, 0, -2))
	rot.max_health = 900.0
	rot.health = 900.0
	await _place(Vector3(0, 0.05, 8))
	await _aim(rot.global_position + Vector3(0, 0.15, 0))
	weapons.fire()
	_check(rot.health == 900.0, "Longshot: bez lunety nie strzela")
	await _scope_on()
	await _aim(rot.global_position + Vector3(0, 0.15, 0))
	weapons.fire()
	_check(is_equal_approx(rot.health, 860.0), "Longshot: w ciało zwykłe obrażenia (%.0f)" % (900.0 - rot.health))
	_check(player.camera.fov < 20.0 and player.mouse_sensitivity < 0.001, "luneta: przybliżenie (%.0f°) i wolniejsza mysz" % player.camera.fov)
	rot.global_position = Vector3(8, 0, -20)
	await _place(Vector3(8, 0.05, 0))
	await _aim(Vector3(8, 0.7, -20))
	var spot := HeadSpot.of(rot)
	_check(weapons.head_target == null and not spot.visible, "luneta: ściana zasłania czuły punkt")
	_check(player.dash(Vector3.RIGHT), "dash z lunety")
	player.set_scoping(true)
	_check(not player.scoping, "dash przerywa lunetę")
	weapons.hold_scope = false
	player.set_scoping(false)
	await _real(0.4)
	_check(is_equal_approx(player.mouse_sensitivity, 0.0025) and is_equal_approx(player.speed_multiplier, 1.0), "po lunecie wraca czułość i prędkość")


## Luneta bez myszy: w teście nikt nie trzyma PPM, więc broń nie może jej sama wyłączać.
func _scope_on() -> void:
	weapons.hold_scope = true
	await _real(0.35)
	await _frames(2)


func _test_rules() -> void:
	var t := player.tuning
	weapons.select(&"pistol")
	lab.call("clear")
	await _frames(2)
	t.rules = {&"stagger": true}
	var rot := await _frozen(&"rotling", Vector3(0, 0, 4))
	weapons.hit(rot, 16.0, rot.global_position, Vector3(0, 0, 10))
	_check(rot.is_stunned(), "Stagger: seria obrażeń ogłusza")
	t.rules = {&"harvest": true}
	await _place(rot.global_position + Vector3(0, 0.05, 2.0))
	rot.health = 8.0
	player.health = 50.0
	await _frames(2)
	var mesh := HitFx.meshes(rot.get("_model"))[0]
	_check(weapons.ripe_target() == rot and mesh.material_overlay == HitFx.flash_material(), "Harvest: osłabiony wróg świeci")
	_check(weapons.harvest() and rot.dead and player.health > 50.0, "Harvest: E dobija i leczy")
	t.rules = {&"flow": true}
	rot = await _frozen(&"rotling", Vector3(0, 0, 4))
	player.charges = 0.0
	weapons.hit(rot, 100.0, rot.global_position, Vector3(0, 0, 10))
	_check(player.charges >= 1.0 and weapons.flow == 1, "Flow: zabicie oddaje dasha")
	t.rules = {&"perfect": true}
	_use("dash", &"double")
	player.dash(Vector3.RIGHT)
	player.take_damage(5.0, Vector3.ZERO)
	_check(weapons.is_empowered() and (lab.get("feel") as CombatFeel).time_scale() < 1.0, "Perfect Dodge: czas zwalnia, strzał wzmocniony")
	t.rules = {}
	await _real(1.2)
	_check(Engine.time_scale == 1.0, "czas wraca do normy")


func _test_fx() -> void:
	for kind: StringName in [&"rotling", &"shardskipper"]:
		lab.call("clear")
		await _frames(2)
		var e := await _frozen(kind, Vector3(0, 0, 4))
		e.max_health = 50.0
		e.health = 50.0
		var model := e.get("_model") as Node3D
		var parts := HitFx.meshes(model)
		var before := _materials(parts)
		weapons.hit(e, 5.0, e.global_position, Vector3(0, 0, 10))
		_check(_overlay(parts, HitFx.flash_material()) and _materials(parts) == before, "%s: błysk nie zmienia materiałów" % kind)
		await _real(0.5)
		_check(_overlay(parts, null), "%s: błysk znika" % kind)
		# Obwódka interakcji ma pierwszeństwo.
		Outline.apply(model, true)
		HitFx.flash(model)
		_check(_overlay(parts, Outline.material()), "%s: błysk nie zdejmuje obwódki" % kind)
		Outline.apply(model, false)
		HitFx.flash(model)
		Outline.apply(model, true)
		await _real(0.5)
		_check(_overlay(parts, Outline.material()), "%s: obwódka założona w czasie błysku zostaje" % kind)
		Outline.apply(model, false)
		weapons.hit(e, 500.0, e.global_position, Vector3(0, 0, 10))
		_check(is_instance_valid(model) and model.get_parent() == lab, "%s: ciało zostaje w świecie na czas rozpadu" % kind)
		await _real(HitFx.DISSOLVE_TIME + 0.8)
		_check(not is_instance_valid(model) and not is_instance_valid(e), "%s: po rozpadzie nic nie zostaje" % kind)


## Ilu wrogów naraz zapowiada atak albo atakuje i ile ataków się zaczęło w ciągu `frames` kroków.
func _watch_attacks(frames: int) -> Dictionary:
	var most := 0
	var starts := {}
	var was := {}
	for i in frames:
		await get_tree().physics_frame
		var now := 0
		for e: ForestCreature in lab.call("spawned"):
			var on := e.attack_tell() >= 0.0
			now += int(on)
			if on and not was.get(e, false):
				starts[e] = int(starts.get(e, 0)) + 1
			was[e] = on
		most = maxi(most, now)
	return {"most": most, "starts": starts}


func _pack(kind: StringName, count: int, radius: float) -> void:
	lab.call("clear")
	await _frames(2)
	for i in count:
		var a := TAU * i / count
		lab.call("spawn", kind, player.global_position + Vector3(cos(a), 0, sin(a)) * radius)


func _test_queue() -> void:
	weapons.select(&"pistol")
	_use("dash", &"roll")
	await _place(Vector3(0, 0.05, 14))
	player.tuning.rules = {}
	await _pack(&"rotling", 6, 4.0)
	var free := await _watch_attacks(240)
	_check(free["most"] >= 4, "bez kolejki Rotlingi gryzą naraz (%d)" % free["most"])
	for kind: StringName in [&"rotling", &"shardskipper", &"rimecat", &"sporebat"]:
		player.tuning.rules = {&"queue": true}
		await _pack(kind, 6, 5.0)
		var got := await _watch_attacks(1080 if kind == &"shardskipper" else 720)
		_check(got["most"] >= 1 and got["most"] <= 2, "kolejka: %s atakuje najwyżej po dwóch (%d)" % [kind, got["most"]])
		_check((got["starts"] as Dictionary).size() >= 3, "kolejka: %s atakują na zmianę (%d z 6)" % [kind, (got["starts"] as Dictionary).size()])
	player.tuning.set_value("rule", &"queue", "attackers", 1.0)
	await _pack(&"rotling", 5, 4.0)
	var one := await _watch_attacks(360)
	_check(one["most"] == 1, "kolejka: suwak na 1 działa (%d)" % one["most"])
	# Czekający trzymają dystans, a śmierć albo ogłuszenie wybranego zwalnia miejsce.
	var queue := lab.get("queue") as AttackQueue
	for i in 120:
		if not queue.holders().is_empty():
			break
		await _frames(1)
	var chosen := queue.holders()[0] as ForestCreature
	var far := 0
	for e: ForestCreature in lab.call("spawned"):
		if e != chosen and e.global_position.distance_to(player.global_position) > 2.2:
			far += 1
	_check(far >= 3, "kolejka: reszta krąży w odległości (%d z 4)" % far)
	chosen.stun(3.0)
	await _frames(3)
	_check(not chosen in queue.holders(), "kolejka: ogłuszony oddaje miejsce")
	player.tuning.reset_values()
	player.tuning.rules = {}
	await _frames(2)
	_check(queue.holders().is_empty() and not (lab.call("spawned")[0] as ForestCreature).attack_gate.is_valid(), "kolejka wyłączona: wrogowie atakują jak w grze")


func _test_tells() -> void:
	var tells := lab.get("tells") as AttackTells
	for rules: Dictionary in [{}, {&"tells": true}]:
		player.tuning.rules = rules
		for kind: StringName in [&"rotling", &"shardskipper", &"rimecat", &"sporebat"]:
			await _pack(kind, 1, 1.3 if kind == &"rotling" else 4.5)
			var e := lab.call("spawned")[0] as ForestCreature
			if e is Sporebat:
				e.set("_timer", 0.2)
			var warned := 0
			var ringed := false
			for i in 900:
				await get_tree().physics_frame
				var k := e.attack_tell()
				if k >= 0.0 and k < 1.0:
					warned += 1
					ringed = ringed or tells.ring_of(e) != null
				elif warned > 0:
					break
			var own: float = {&"rotling": 0.35, &"shardskipper": 0.55, &"rimecat": 0.8, &"sporebat": 0.5}[kind]
			var want := own if rules.is_empty() else maxf(own, 0.7)
			_check(absf(warned / 60.0 - want) < 0.07, "%s: zapowiedź %.2f s (ma być %.2f)" % [kind, warned / 60.0, want])
			_check(ringed != rules.is_empty(), "%s: koło na ziemi %s" % [kind, "jest" if ringed else "wyłączone"])
			if not rules.is_empty():
				for i in 120:
					await get_tree().physics_frame
					if e.attack_tell() < 0.0:
						break
				await _frames(2)
				var parts := HitFx.meshes(e.get("_model"))
				_check(tells.ring_of(e) == null and parts.all(func(m: MeshInstance3D) -> bool: return not m.has_meta(&"hit_tell")), "%s: po ataku koło i żar znikają" % kind)
	# Zabity w trakcie zapowiedzi: koło znika, ciało rozpada się bez żaru.
	await _pack(&"rotling", 1, 1.3)
	var rot := lab.call("spawned")[0] as ForestCreature
	for i in 120:
		await get_tree().physics_frame
		if rot.attack_tell() > 0.3:
			break
	weapons.hit(rot, 500.0, rot.global_position, player.global_position)
	await _frames(3)
	_check((tells.get("_rings") as Dictionary).is_empty(), "zabity w czasie zapowiedzi: koło znika")
	player.tuning.rules = {}
	lab.call("clear")
	await _frames(2)


## Prawdziwa walka: mieszana fala atakuje gracza przez kilka sekund, a on strzela i robi uniki.
func _test_wave() -> void:
	lab.call("clear")
	_use("dash", &"blink")
	_use("jump", &"glide")
	weapons.select(&"arc")
	player.tuning.rules = {&"stagger": true, &"harvest": true, &"perfect": true, &"flow": true, &"queue": true, &"tells": true}
	await _place(Vector3(0, 0.05, 10))
	lab.set("enemy_kind", &"mixed")
	lab.call("spawn_wave")
	await _frames(2)
	_check((lab.call("spawned") as Array).size() == 8, "fala: 8 wrogów")
	var kills: int = lab.get("kills")
	for i in 300:
		if i % 12 == 0:
			var near := weapons.enemies().filter(func(e: Node3D) -> bool: return not e is TrainingDummy)
			near.sort_custom(func(a: Node3D, b: Node3D) -> bool:
				return a.global_position.distance_squared_to(player.global_position) < b.global_position.distance_squared_to(player.global_position))
			if not near.is_empty():
				await _aim(near[0].global_position + Vector3(0, 0.5, 0), 1)
			weapons.fire()
		if i % 60 == 0:
			player.dash(Vector3.RIGHT if i % 120 == 0 else Vector3.LEFT)
		if i % 45 == 0:
			weapons.harvest()
		await get_tree().physics_frame
	_check(int(lab.get("kills")) > kills, "fala: da się zabijać (%d)" % (int(lab.get("kills")) - kills))
	_check(player.health >= 1.0, "arena: gracz nie ginie")
	for id: StringName in CombatTuning.RULES:
		player.tuning.rules[id] = false
	(lab.get("hud") as CombatLabHud).toggle_panel()
	await _frames(2)
	_check((lab.get_node("HUD").get("_list") as Control).get_child_count() > 20, "panel strojenia ma suwaki")


# --- Pomocnicze ------------------------------------------------------------------

func _materials(parts: Array[MeshInstance3D]) -> Array:
	return parts.map(func(m: MeshInstance3D) -> Material: return m.get_active_material(0))


func _overlay(parts: Array[MeshInstance3D], material: Material) -> bool:
	return not parts.is_empty() and parts.all(func(m: MeshInstance3D) -> bool: return m.material_overlay == material)


func _use(group: String, id: StringName) -> void:
	player.tuning.set(group, id)
	player.apply_tuning()
	player.charges = player.max_charges()


func _place(at: Vector3) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.push_velocity = Vector3.ZERO
	player.slamming = false
	player.set("_dash_left", 0.0)
	player.charges = player.max_charges()
	player.set("_hurt_cooldown", 0.0)
	await _frames(4 if at.y > 1.0 else 12)


func _frozen(kind: StringName, at: Vector3) -> ForestCreature:
	var e: ForestCreature = lab.call("spawn", kind, at)
	e.set_physics_process(false)
	await _frames(2)
	return e


func _dummy() -> TrainingDummy:
	return lab.get_node("Level").get_children().filter(func(n: Node) -> bool: return n is TrainingDummy)[0]


## Kamera gracza patrzy na punkt.
func _aim(at: Vector3, rounds := 5) -> void:
	var pivot := player.get_node("CameraPivot") as Node3D
	var pitch := pivot.get_node("CameraPitch") as Node3D
	for i in rounds:
		var d := at - player.camera.global_position
		pivot.rotation.y = atan2(-d.x, -d.z)
		pitch.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
		await _frames(2)


func _real(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		printerr("  FAIL ", label)
