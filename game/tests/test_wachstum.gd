extends LevelCase
## Stufen: Sternenstaub, Fähigkeiten, Aussehen.


func fresh() -> void:
	Growth.forced = 0
	Settings.use_file("user://test_wachstum_%d.cfg" % OS.get_process_id())
	Settings.erase("sterne")
	Settings.erase("wachstum")


## Ohne einen einzigen Stern oder eine Ente sollen beide vor dem Boss spürbar gewachsen sein.
func test_playing_alone_is_enough() -> void:
	fresh()
	var riddles := 0
	for title: String in Game.LEVELS:
		var scene: Node = load("res://scenes/levels/%s.tscn" % title).instantiate()
		riddles += scene.get_node("World").get_children().filter(func(n: Node) -> bool: return n is Riddle and not n is KeyLock).size()
		scene.free()
	var least := riddles * Growth.RIDDLE + (Game.LEVELS.size() - 1) * Growth.LEVEL
	check(Growth.level_for(least) >= 4, "Stufe %d mit %d" % [Growth.level_for(least), least])
	var most := least + Growth.LEVEL + Game.LEVELS.size() * (Growth.DUCK + Game.STARS * Growth.STAR)
	check_eq(Growth.level_for(most), Growth.TOP, "alles gesammelt: höchste Stufe")


func test_looks_grow() -> void:
	var parts := 0
	for level in range(1, Growth.TOP + 1):
		Growth.forced = level
		await open_level("levels/zuckerdose")
		await frames(5)
		var now := 0
		for kind: int in [FUNKE, EIS]:
			now += person(kind).figure._finery.find_children("*", "MeshInstance3D", true, false).size()
		check(level == 1 or now > parts, "Stufe %d zeigt mehr: %d statt %d" % [level, now, parts])
		parts = now
		room.queue_free()
		await frames(3)
	Growth.forced = 0


func test_powers_grow() -> void:
	Growth.forced = 1
	var weak := [Growth.reach(), Growth.hold_time(false), Growth.rescue_time(), Growth.warn_time()]
	check(not Growth.has_shield() and not Growth.has_wave(), "noch nichts Besonderes")
	Growth.forced = Growth.TOP
	check(Growth.reach() > weak[0] and Growth.hold_time(false) < weak[1] and Growth.rescue_time() < weak[2] and Growth.warn_time() > weak[3], "alles stärker")
	check(Growth.hold_time(true) < Growth.hold_time(false), "zusammen am schnellsten")
	Growth.forced = 0


func test_shield_takes_one_hit() -> void:
	Growth.forced = 3
	await open_level("levels/glas")
	var p := person(FUNKE)
	check(p.blocks_hit(), "erster Treffer abgefangen")
	check(not p.blocks_hit(), "zweiter nicht")
	await frames(int(Growth.SHIELD_TIME * 60) + 10)
	check(p.has_shield(), "wieder geladen")
	Growth.forced = 0


## Auch im Spiel hält das Eis auf jeder Stufe gleich lang.
func test_cold_lasts_the_same() -> void:
	var times := []
	for level: int in [1, 4]:
		Growth.forced = level
		await open_level("levels/zuckerdose")
		unleash()
		put(EIS, Vector3(1, 2.05, -13.2))
		await frames(5)
		check(await use_power(EIS, room.puddle, S.ICE), "gefroren")
		var i := 0
		while room.puddle.reaction.state == S.ICE and i < 3000:
			await frames(1)
			i += 1
		times.append(i)
		room.queue_free()
		await frames(3)
	check(absi(times[1] - times[0]) <= 2, "Eis hält %s Bilder" % str(times))
	Growth.forced = 0


func test_wave_jumps_over() -> void:
	Growth.forced = 5
	await open_level("levels/toaster")
	room.toaster.active = false
	unleash()
	put(FUNKE, Vector3(0, 0.05, -20.2))
	await frames(5)
	look_ahead(FUNKE)
	button(FUNKE, JOY_BUTTON_A, true)
	await frames(40)
	button(FUNKE, JOY_BUTTON_A, false)
	var cooled := room.get_node("%Tiles").get_children().filter(func(t: Thing) -> bool: return t.reaction.state == S.COOLED).size()
	check(cooled >= 3, "%d Felder auf einmal" % cooled)
	Growth.forced = 0


func test_level_up_in_play() -> void:
	fresh()
	await open_level("levels/zuckerdose")
	var before: Finery = person(FUNKE).figure._finery
	Growth.earn("x", Growth.NEEDED[1])
	room._grow(1)
	await frames(5)
	check(person(FUNKE).figure._finery != before and person(FUNKE).figure._finery.level == 2, "neues Aussehen sofort")
	check(is_instance_valid(room._growth_bar._board), "Tafel erklärt die Fähigkeit")


## Eis hält auf jeder Stufe gleich lang. Ab Stufe 4 warnt es nur früher.
func test_levels_never_stretch_time() -> void:
	for level: int in [1, Growth.TOP]:
		Growth.forced = level
		var r := Reaction.new(Reaction.Kind.WATER)
		r.hold_time = 7.0
		r.warn_time = Growth.warn_time()
		r.apply(Reaction.Power.COLD)
		r.tick(4.0)
		check_eq(r.warning(), level >= 4, "Stufe %d warnt nach 4 s" % level)
		r.tick(2.9)
		check_eq(r.state, Reaction.State.ICE, "hält")
		r.tick(0.2)
		check_eq(r.state, Reaction.State.WATER, "taut nach 7 s")
	Growth.forced = 0


## Auch wer alles sammelt, hat im zweiten Gebiet noch etwas vor sich. Wer nichts sammelt, wächst bis dahin mit.
func test_growth_lasts() -> void:
	var dust := 0
	for i in Game.LEVELS.size():
		var scene: Node = load("res://scenes/levels/%s.tscn" % Game.LEVELS[i]).instantiate()
		dust += Growth.LEVEL + Growth.RIDDLE * scene.get_node("World").get_children().filter(func(n: Node) -> bool: return n is Riddle and not n is KeyLock).size()
		scene.free()
		var half := dust + (i + 1) * (Growth.DUCK + Game.STARS * Growth.STAR) / 2
		check(i >= 8 or Growth.level_for(half) < Growth.TOP, "Abschnitt %d, halb gesammelt: %d" % [i + 1, half])
	check(Growth.level_for(dust) >= 5, "am Ende ohne Sterne: %d" % dust)


## Zuletzt, denn es startet das echte Spiel.
func test_dust_counts_once() -> void:
	fresh()
	check_eq(Growth.level(), 1, "Anfang")
	Growth.earn("zuckerdose_Fenster", Growth.RIDDLE)
	Growth.earn("zuckerdose_Fenster", Growth.RIDDLE)
	check_eq(Growth.points(), 30, "nur einmal")
	for i in 9:
		Game.store_star(0, i)
	check_eq(Growth.level(), 2, "120 reichen für Stufe 2")
	Settings._file = null
	check_eq(Growth.level(), 2, "nach dem Neustart auch")
	Game.new_game()
	Game.start()
	check_eq(Growth.level(), 1, "neues Spiel, neue Figuren")
	await frames(5)
