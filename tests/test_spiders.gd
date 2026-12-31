extends Node
## Pająki lasu na sztucznym terenie: Królowa (kokon, otwarcie, trzy ataki, czuły punkt, powrót na nici, zwycięstwo i zapis)
## i Spindler (sen, zamach, unik, grzęźnięcie, śmierć). Do tego nogi na równym i na pochyłości.
## Cały pajęczy obszar w grze sprawdza test_forest z "-- look=new".
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_spiders.tscn

const TEST_SAVE := "user://test_spiders_save.json"

var _failures := 0
var _player: Player
var _slope := 0.0
var _bumps := 0.0


func _ready() -> void:
	_run.call_deferred()


func _height(x: float, z: float) -> float:
	return x * _slope + _bumps * (sin(x * 0.5) + cos(z * 0.37))


func _run() -> void:
	GameState.save_path = TEST_SAVE
	GameState.new_game(77)
	GameState.start_run({}, {"biome": &"mushroom"})
	_player = (load("res://scenes/player/player_expedition.tscn") as PackedScene).instantiate() as Player
	add_child(_player)
	_player.input_enabled = false
	_player.set_physics_process(false)
	_stand(Vector3(0, 0, 60))
	await _wait(0.2)
	await _legs()
	await _spindler()
	await _queen()
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	GameState.run = null
	if _failures == 0:
		print("TESTY OK")
	else:
		printerr("TESTY: %d błędów" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


## Chód za graczem po równym, po zboczu 30 stopni i po pagórkach: stopy mają stać na ziemi, ciało nad ziemią.
func _legs() -> void:
	for ground: Array in [["po równym", 0.0, 0.0], ["na zboczu 30 stopni", 0.577, 0.0], ["po pagórkach", 0.15, 0.9]]:
		_slope = ground[1]
		_bumps = ground[2]
		for big: bool in [false, true]:
			var s: GiantSpider = _make_queen() if big else _make_spindler()
			s.home_radius = 60.0
			if big:
				(s as SpiderQueen)._dress_for_sleep(false)
				(s as SpiderQueen)._set_closed(0.0)
			s.set_physics_process(false)
			var rig := s.rig
			var worst := 0.0  # stopa stojąca a ziemia
			var under := INF  # najniższy punkt brzegu bioder nad ziemią
			var slide := 0.0  # o ile przesuwa się stopa, która ma stać
			var knee := [INF, -INF]
			var before := {}
			var from := s.global_position
			for f in 420:
				var way := Vector3.FORWARD.rotated(Vector3.UP, f * 0.012)
				s._yaw = atan2(way.x, way.z)
				s._walk(way * (3.0 if big else 3.4), 1.0 / 60.0)
				for k in rig.legs.size():
					var leg := rig.legs[k]
					if leg["arm"]:
						continue
					var tip: Vector3 = leg["tip"]
					if leg["t"] >= 1.0 and f > 30:
						worst = maxf(worst, absf(tip.y - _height(tip.x, tip.z)))
						if before.has(k):
							slide = maxf(slide, (before[k] as Vector3).distance_to(tip))
						before[k] = tip
					else:
						before.erase(k)
				if big:  # kąt drugiego stawu się zmienia, więc naprawdę pracuje
					var leg := rig.legs[0]
					var at: float = leg["bend"]
					knee = [minf(knee[0], at), maxf(knee[1], at)]
				for k in 8:
					var rim := rig.body * Vector3(cos(k * TAU / 8.0) * (2.2 if big else 0.8), 2.4 if big else 1.4, sin(k * TAU / 8.0) * (2.2 if big else 0.8))
					under = minf(under, rim.y - _height(rim.x, rim.z))
			var who := "Królowa" if big else "Spindler"
			_check(worst < 0.35, "%s %s: stojące stopy na ziemi (najgorzej %.2f m)" % [who, ground[0], worst])
			_check(slide < 0.3, "%s %s: stopy się nie ślizgają (%.2f m)" % [who, ground[0], slide])
			_check(under > 0.3, "%s %s: ciało nad ziemią (najniżej %.2f m)" % [who, ground[0], under])
			_check(rig.steps > 12 and s.global_position.distance_to(from) > 3.0, "%s %s: idzie (%d kroków)" % [who, ground[0], rig.steps])
			if big:
				_check(knee[1] - knee[0] > 0.8, "Królowa %s: drugi staw pracuje w kroku" % ground[0])
			s.free()
	_slope = 0.0
	_bumps = 0.0


func _spindler() -> void:
	_stand(Vector3(300, 0, 0))
	var far := _make_spindler()
	far.settle(Vector3(40, 0, 25))
	await _wait(0.1)
	var skeleton := far.rig.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var shin := skeleton.global_transform * skeleton.get_bone_global_pose(1)
	_check(shin.origin.distance_to(far.global_position) < 6.0, "stojący Spindler ma nogi przy ciele")
	far.free()
	_stand(Vector3(0, 0, 60))
	var s := _make_spindler()
	await _wait(0.3)
	_check(s.state == Spindler.State.STILL, "Spindler stoi, dopóki nikt nie podejdzie")
	var spot := HeadSpot.of(s)
	_check(spot != null and spot.radius < 0.45, "Spindler ma mały czuły punkt")
	s.hush = true
	_stand(Vector3(0, 0, 8))
	await _wait(0.3)
	_check(not s.awake(), "gdy walczy Królowa, śpiący Spindler się nie dołącza")
	s.hush = false
	_check(await _until(func() -> bool: return s.state == Spindler.State.WINDUP, 8.0), "podchodzi i bierze zamach")
	await _wait(0.1)
	_check(s.attack_zone().size() == 2 and (s._mark as MeshInstance3D).visible, "krąg pokazuje, gdzie uderzy")
	var hp := _player.health
	_check(await _until(func() -> bool: return s.state == Spindler.State.STUCK, 3.0) and _player.health < hp, "kto stoi w kręgu, obrywa (%.0f -> %.0f)" % [hp, _player.health])
	# Biegnący po prostej: krąg wyprzedza go w kierunku biegu.
	_player.heal(500)
	_check(await _until(func() -> bool: return s.state == Spindler.State.WINDUP, 8.0), "bije dalej z zapowiedzią")
	_player.velocity = Vector3(5, 0, 0)
	await _until(func() -> bool: return s.attack_tell() > 0.6, 2.0)
	_check(s._aim.x > _player.global_position.x + 0.8, "krąg wyprzedza biegnącego (o %.1f m)" % (s._aim.x - _player.global_position.x))
	_player.velocity = Vector3.ZERO
	await _until(func() -> bool: return s.state == Spindler.State.STUCK, 3.0)
	# Unik: ucieczka z kręgu tuż przed ciosem.
	_player.heal(500)
	_check(await _until(func() -> bool: return s.state == Spindler.State.WINDUP and s.attack_tell() > 0.7, 8.0), "bije dalej")
	hp = _player.health
	_stand(_player.global_position + Vector3(4, 0, 0))
	await _until(func() -> bool: return s.state == Spindler.State.STUCK, 3.0)
	_check(is_equal_approx(_player.health, hp), "unik z kręgu chroni")
	s.hush = true
	s._angry = 0.0
	_check(await _until(func() -> bool: return s.state == Spindler.State.BACK or s.state == Spindler.State.STILL, 5.0), "gdy Królowa zaczyna walkę, Spindler odchodzi na swoje miejsce")
	s.hush = false
	_crit(s, "Spindler")
	var kills := [0]
	s.killed.connect(func(_c: ForestCreature) -> void: kills[0] += 1)
	s.take_hit(9999.0)
	_check(s.dead and kills[0] == 1 and GameState.knows(&"spindler", "kill"), "Spindler ginie i odkrywa fakt")
	var gone: WeakRef = weakref(s)
	await _until(func() -> bool: return not gone.get_ref() != null, 6.0)
	_check(not gone.get_ref() != null, "martwy Spindler znika")
	_clear_drops()
	# Trójka: obudzony alarmuje resztę, a zamachy nie zaczynają się w tej samej chwili.
	_stand(Vector3(0, 0, 60))
	var trio: Array[Spindler] = [_make_spindler(), _make_spindler(), _make_spindler()]
	trio[1].settle(Vector3(12, 0, -4))
	trio[2].settle(Vector3(-12, 0, -4))
	await _wait(0.2)
	_check(not trio.any(func(x: Spindler) -> bool: return x.awake()), "trójka śpi")
	trio[0].take_hit(1.0)
	_check(trio.all(func(x: Spindler) -> bool: return x.awake()), "strzał w jednego budzi wszystkie trzy")
	_stand(Vector3(0, 0, 7))
	var starts: Array[float] = []
	var was := [false, false, false]
	var most := 0
	for f in 60 * 12:
		await get_tree().physics_frame
		_player.heal(500)
		var now := 0
		for k in 3:
			var up := trio[k].state == Spindler.State.WINDUP
			now += 1 if up else 0
			if up and not was[k]:
				starts.append(f / 60.0)
			was[k] = up
		most = maxi(most, now)
	var gap := INF
	for k in range(1, starts.size()):
		gap = minf(gap, starts[k] - starts[k - 1])
	_check(starts.size() >= 6 and most <= 2 and gap >= 0.4, "zamachy: %d w 12 s, najwyżej %d naraz, najkrótszy odstęp %.2f s" % [starts.size(), most, gap])
	for x in trio:
		x.free()


func _queen() -> void:
	_stand(Vector3(0, 0, 40))
	var q := _make_queen()
	await _wait(0.3)
	_check(not q.awake() and q._hang.visible and not q._model.visible, "Królowa wisi jako kokon")
	_check(HeadSpot.of(q) == null, "kokon nie ma czułego punktu")
	_stand(Vector3(0, 0, 11))
	await _wait(0.2)
	_check(q.awake(), "podejście ją budzi")
	_check(await _until(func() -> bool: return q.state == SpiderQueen.State.WALK, 6.0), "spada i rozchyla fałdy")
	_check(q._closed < 0.05 and q._model.visible and not q._hang.visible, "fałdy otwarte")
	var spot := HeadSpot.of(q)
	_check(spot != null and spot.radius < 1.0, "po otwarciu widać mały czuły punkt")
	_crit(q, "Królowa")
	await _strings(q)
	await _scythe(q)
	# Szczudło: trafia stojącego, potem grzęźnie.
	_stand(q.global_position + Vector3(0, 0, 6))
	_player.heal(500)
	var hp := _player.health
	_check(await _until(func() -> bool: return q.landed["stab"] > 0, 14.0) and _player.health < hp, "uderzenie szczudłem rani")
	_check(await _until(func() -> bool:
		_player.heal(500)
		return q.state == SpiderQueen.State.STUCK, 8.0), "po trzech uderzeniach grzęźnie")
	_check(q.stabs % int(SpiderQueen.TUNE["stab_count"]) == 0, "uderza trzy razy z rzędu (%d)" % q.stabs)
	# Nici: ślad jest widoczny przed trafieniem, jedwab spowalnia, skok ponad nim nie.
	_check(await _until(func() -> bool:
		_player.heal(500)
		return q.state == SpiderQueen.State.THREADS, 20.0), "rozciąga nici")
	_check(q._lines.visible and not q._lines_live, "najpierw czerwony ślad")
	await _until(func() -> bool: return q._lines_live, 3.0)
	var mid: Vector3 = q._paths[2][6]
	_player.global_position = mid
	await _wait(0.1)
	_check(_player.slow_multiplier < 1.0, "jedwab spowalnia")
	_check(not q.on_lines(mid + Vector3(0, 1.0, 0)), "skok nad nicią wystarczy")
	# Spadek od połowy zdrowia.
	_check(q.drops == 0, "powyżej połowy zdrowia nie skacze")
	q.health = q.max_health * 0.45
	_check(await _until(func() -> bool:
		_player.heal(500)
		return q.state == SpiderQueen.State.HOVER, 40.0), "poniżej połowy zdrowia wciąga się w górę")
	_check(q._closed > 0.95 and HeadSpot.of(q) == null, "w górze fałdy zasłaniają czuły punkt")
	_check(q._inside.get_surface_override_material(1) != null, "zasłonięty worek jest przygaszony")
	_check(q.global_position.y > 7.0, "wisi wysoko (%.1f m)" % q.global_position.y)
	_check(await _until(func() -> bool: return q.drops > 0, 5.0) and q.landed["drop"] > 0, "spada na gracza, który nie ucieka")
	await _wait(0.8)
	_check(q._closed < 0.1 and absf(q.global_position.y) < 0.5, "po spadku stoi otwarta na ziemi")
	# Ucieczka: wraca na nici ze zdrowiem.
	_player.heal(500)
	_stand(Vector3(0, 0, 80))
	_check(await _until(func() -> bool: return q.state == SpiderQueen.State.ASLEEP, 25.0), "gdy gracz ucieknie, wraca na nici")
	_check(q.health == q.max_health and q._hang.visible, "znowu wisi, ze zdrowiem")
	# Zwycięstwo i zapis.
	var won := [0]
	q.defeated.connect(func() -> void: won[0] += 1)
	_check(not GameState.has_upgrade(&"sporekin_ally"), "przed zwycięstwem Sporekin nie jest odblokowany")
	q.take_hit(50.0)
	_check(q.awake(), "strzał w kokon ją budzi")
	await _until(func() -> bool: return q.state == SpiderQueen.State.WALK, 6.0)
	q.take_hit(9999.0)
	_check(q.dead and won[0] == 1 and GameState.has_upgrade(&"sporekin_ally"), "zwycięstwo odblokowuje Sporekina")
	_check(q._model.visible, "ciało osiada na ziemi")
	_check(get_children().filter(func(n: Node) -> bool: return n is Pickup).size() >= 2, "zostawia łup")
	GameState.save_game()
	GameState.new_game(5)
	_check(not GameState.has_upgrade(&"sporekin_ally"), "nowa gra zaczyna bez odblokowania")
	GameState.save_path = TEST_SAVE
	var data := GameState.to_dict()
	data["upgrades"] = ["sporekin_ally"]
	GameState.from_dict(data)
	_check(GameState.has_upgrade(&"sporekin_ally"), "odblokowanie przechodzi przez zapis i wczytanie")
	var gone: WeakRef = weakref(q)
	await _until(func() -> bool: return not gone.get_ref() != null, 7.0)
	_check(not gone.get_ref() != null, "martwa Królowa znika")


## Struny: pas zawsze pod graczem, unik między pasami, zastygnięcie przed ciosem, druga fala w poprzek i krata.
func _strings(q: SpiderQueen) -> void:
	var full := q.health
	var angles := {}
	for part: Array in [["jedna fala", 1.0, 1], ["dwie fale", 0.6, 2], ["krata", 0.3, 2]]:
		var who: String = part[0]
		for dodge: bool in [false, true]:
			q._drop_strings()
			q.health = q.max_health * float(part[1])
			q.landed["strings"] = 0
			q.plucks = 0
			_player.heal(500)
			_stand(Vector3(3, 0, 9))
			q._start_strings(_player)
			angles[snappedf(q._strings[0].angle, 0.01)] = true
			var hp := _player.health
			var froze := 0
			var worst := 0.0
			var waited := {}
			for f in 60 * 5:
				if q.state == SpiderQueen.State.STRINGS:
					waited[q.plucks] = int(waited.get(q.plucks, 0)) + 1
					if q._held_still:
						froze += 1
					if f % 10 == 0:
						_check_once(q._falling.any(func(w: Node3D) -> bool: return w.covers(_player.global_position)) or dodge, who + ": pas jest pod graczem")
					if dodge:
						var spot := _free_spot(q)
						if spot == Vector3.INF:
							worst = INF
						else:
							worst = maxf(worst, spot.distance_to(_player.global_position))
							_stand(spot)
				await get_tree().physics_frame
				if q.state == SpiderQueen.State.WALK:
					break
			_check(q.state == SpiderQueen.State.WALK and q.plucks == int(part[2]), "%s: spada %d fal" % [who, q.plucks])
			_check(waited.values().min() >= 60, "%s: każda zapowiedź trwa co najmniej sekundę" % who)
			_check(froze >= 7, "%s: Królowa zastyga przed ciosem (%d klatek)" % [who, froze])
			if dodge:
				_check(worst < 4.0 and is_equal_approx(_player.health, hp), "%s: między pasami jest bezpiecznie, do wolnego miejsca najwyżej %.1f m" % [who, worst])
			else:
				_check(q.landed["strings"] > 0 and _player.health < hp, "%s: kto stoi w pasie, obrywa (%.0f -> %.0f)" % [who, hp, _player.health])
	_check(angles.size() >= 5, "struny idą za każdym razem pod innym kątem")
	var gaps_ok := true
	for i in 300:
		q._falling.clear()
		q._spread(q._strings[0], _player, randf() * PI, SpiderQueen.TUNE["strings_gap"])
		var row := Array(q._strings[0].lanes)
		row.sort()
		for k in range(1, row.size()):
			gaps_ok = gaps_ok and float(row[k]) - float(row[k - 1]) > 2.0 * q._strings[0].half + 2.0
	_check(gaps_ok, "300 losowań: między pasami zawsze co najmniej 2 m")
	q._drop_strings()
	_check(not q._strings.any(func(w: Node3D) -> bool: return w.get_children().any(func(c: Node3D) -> bool: return c.visible)), "po ataku nic nie zostaje")
	q.health = full
	q._to(SpiderQueen.State.WALK, 0.5)


## Kosa: rani stojącego, przepuszcza skaczącego i tego za kołem, ranna wraca w drugą stronę, a między przejściami starcza czasu na skok.
func _scythe(q: SpiderQueen) -> void:
	var full := q.health
	var ways := {}
	for part: Array in [["zdrowa", 1.0, 1], ["ranna", 0.6, 2], ["mocno ranna", 0.3, 2]]:
		var who: String = part[0]
		for how: String in ["stoi", "skacze", "wybiega"]:
			for spot: float in [0.0, 100.0, 220.0]:
				if how == "wybiega" and spot > 0.0:
					continue
				q._free_arm()
				q.health = q.max_health * float(part[1])
				q.landed["scythe"] = 0
				q.sweeps = 0
				_player.heal(500)
				_player.velocity = Vector3.ZERO
				var c := q.rig.body.origin
				_stand(c + Vector3(0, 0, 6))
				q._start_scythe(_player)
				ways[q._scythe.way] = true
				_stand(c + Vector3(0, 0, 9.0 if how == "wybiega" else 6.0).rotated(Vector3.UP, deg_to_rad(spot)))
				var feet := _player.global_position
				var hp := _player.health
				var passes := []
				var tell := 0
				var up := -1.0  # czas od wybicia, jak u gracza: 5,5 m/s i 9,8 m/s2
				var jumps := []
				for f in 60 * 8:
					if q.state == SpiderQueen.State.STUCK:
						break
					if q.state == SpiderQueen.State.SCYTHE and q.sweeps == 0:
						tell += 1
					var before := q._swept if q.state == SpiderQueen.State.SWEEP else 0.0
					if how == "skacze":
						# Skok 0,5 s przed ramieniem.
						if up < 0.0 and _arm_in(q, feet) < 0.5:
							up = 0.0
							jumps.append(f / 60.0)
						if up >= 0.0:
							up += 1.0 / 60.0
							var high := 5.5 * up - 4.9 * up * up
							if high <= 0.0:
								up = -1.0
							_player.global_position = feet + Vector3(0, maxf(high, 0.0), 0)
					await get_tree().physics_frame
					if how != "skacze":
						_player.global_position = feet
					var where := q._scythe.progress_of(feet)
					if q._swept >= where and before < where and q.state == SpiderQueen.State.SWEEP:
						passes.append(f / 60.0)
				var label := "Kosa, %s, gracz %s (%d stopni)" % [who, how, spot]
				_check(q.state == SpiderQueen.State.STUCK and q.sweeps == int(part[2]) and tell >= 60, "%s: %d obrotów, zapowiedź %.1f s, potem grzęźnie" % [label, q.sweeps, tell / 60.0])
				if how == "stoi":
					_check(q.landed["scythe"] == int(part[2]) and _player.health < hp, "%s: obrywa za każdym przejściem (%.0f -> %.0f)" % [label, hp, _player.health])
				else:
					_check(q.landed["scythe"] == 0 and is_equal_approx(_player.health, hp), "%s: unik działa" % label)
				if passes.size() == 2:
					_check(passes[1] - passes[0] >= 1.25, "%s: %.2f s między przejściami" % [label, passes[1] - passes[0]])
	_check(ways.size() == 2, "Kosa rusza raz w lewo, raz w prawo")
	_check(not q._scythe.visible, "po Kosie koło znika")
	q._free_arm()
	q.health = full
	_player.velocity = Vector3.ZERO
	_player.heal(500)
	q._to(SpiderQueen.State.WALK, 0.5)


## Za ile sekund ramię dojdzie do tego miejsca (INF, gdy już przeszło).
func _arm_in(q: SpiderQueen, at: Vector3) -> float:
	var share := pow(q._scythe.progress_of(at) / TAU, 1.0 / float(SpiderQueen.TUNE["scythe_ease"]))
	if q.state == SpiderQueen.State.SCYTHE:
		return q._timer + share * q._scythe_time
	if q.state == SpiderQueen.State.SWEEP and q._scythe.progress_of(at) > q._swept:
		return q._timer - (1.0 - share) * q._scythe_time
	return INF


## Najbliższe miejsce poza wszystkimi pasami, z zapasem na szerokość gracza.
func _free_spot(q: SpiderQueen) -> Vector3:
	for r in 30:
		for a in 16:
			var p := _player.global_position + Vector3(cos(a * TAU / 16.0), 0, sin(a * TAU / 16.0)) * r * 0.3
			if p.length() < 20.0 and not q._falling.any(func(w: Node3D) -> bool: return w.covers(p, 0.4)):
				return p
	return Vector3.INF


func _check_once(ok: bool, text: String) -> void:
	if not ok:
		_check(false, text)


## Strzał z kamery: w worek dwa razy mocniej, obok zwyczajnie.
func _crit(s: GiantSpider, who: String) -> void:
	var spot := HeadSpot.of(s)
	var eye := _player.camera.global_position
	var full := s.health
	s.last_hit_point = eye.lerp(spot.global_position, 0.8)
	s.take_hit(10.0)
	_check(is_equal_approx(full - s.health, 20.0), "%s: trafienie w worek liczy się podwójnie" % who)
	full = s.health
	s.last_hit_point = eye.lerp(spot.global_position + Vector3(0, 2.0, 0), 0.8)
	s.take_hit(10.0)
	_check(is_equal_approx(full - s.health, 10.0), "%s: obok worka zwykłe obrażenia" % who)


# --- Pomocnicze ----------------------------------------------------------------------------------------------

func _make_queen() -> SpiderQueen:
	var q := SpiderQueen.new()
	q.ground_height = _height
	add_child(q)
	q.hang_at(Vector3(0, _height(0, 0), 0), 0.0)
	return q


func _make_spindler() -> Spindler:
	var s := Spindler.new()
	s.ground_height = _height
	add_child(s)
	s.settle(Vector3(0, _height(0, 0), 0))
	return s


func _stand(at: Vector3) -> void:
	_player.set("_hurt_cooldown", 0.0)  # gracz ma wyłączoną fizykę, więc sam by nie minął
	_player.global_position = Vector3(at.x, _height(at.x, at.z), at.z)


func _clear_drops() -> void:
	for n in get_children():
		if n is Pickup:
			n.free()


func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await get_tree().physics_frame


func _until(done: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if done.call():
			return true
		await get_tree().physics_frame
	return bool(done.call())


func _check(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	if not ok:
		_failures += 1
