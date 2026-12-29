extends LevelCase
## Denk- und Merkaufgaben: Memory mit Maus, Suchbild, und die Bildrate.


func test_memory_needs_two_and_a_match() -> void:
	await open_level("levels/glas")
	var r: LidMemory = room.memory
	for sign in 5:
		check_eq(r.signs.count(sign), 2, "jedes Bild zweimal")
	var twin := r.signs.find(r.signs[0], 1)
	var other := range(10).filter(func(i: int) -> bool: return r.signs[i] != r.signs[0])[0] as int
	r.lift(0, FUNKE)
	r.lift(twin, FUNKE)
	await frames(60)
	check(not r.done[0] and r.opened[0] == twin, "einer allein hebt nur einen Deckel")
	r.lift(other, EIS)
	await frames(120)
	check(not true in r.done and r.opened == [-1, -1], "falsch: wieder zu")
	r.lift(0, FUNKE)
	r.lift(twin, EIS)
	await frames(60)
	check(r.done[0] and r.done[twin], "Paar bleibt offen")


func test_mouse_swaps_two_lids() -> void:
	await open_level("levels/glas")
	var r: LidMemory = room.memory
	var before := r.lids.map(func(l: RiddlePart) -> Vector3: return l.position)
	var mice := range(10).filter(func(i: int) -> bool: return r.signs[i] == LidMemory.MOUSE)
	r.lift(mice[0], FUNKE)
	r.lift(mice[1], EIS)
	await frames(100)
	var moved := range(10).filter(func(i: int) -> bool: return r.lids[i].position.distance_to(before[i]) > 0.5)
	check_eq(moved.size(), 2, "zwei vertauscht")
	check(r.is_ready(), "geht weiter")
	r.reset()
	check(r.lids[moved[0]].position.is_equal_approx(before[moved[0]]) and not true in r.done, "Neustart räumt auf")


func test_change_is_real_and_fair() -> void:
	await open_level("levels/butterdose")
	var r: SpotChange = room.change
	for number in 3:
		for i in 60:
			r.round_number = number
			r._deal()
			var before := r.things.duplicate()
			r._change()
			var differs := range(before.size()).filter(func(k: int) -> bool: return before[k] != r.things[k])
			differs.sort()
			var told := r.changed.duplicate()
			told.sort()
			check_eq(differs, told, "Runde %d" % number)


func test_change_wrong_pick() -> void:
	await open_level("levels/butterdose")
	var r: SpotChange = room.change
	person(FUNKE).place(r.global_position + Vector3(0, 0.1, 7))
	person(EIS).place(r.global_position + Vector3(1, 0.1, 7))
	for i in 900:
		await frames(1)
		if r.phase == SpotChange.Phase.ASK:
			break
	check_eq(r.phase, SpotChange.Phase.ASK, "fragt")
	r.pick(range(5).filter(func(i: int) -> bool: return not i in r.changed)[0])
	check(r.round_number == 0 and r.phase == SpotChange.Phase.WAIT, "noch einmal")


func test_old_saves_move_on() -> void:
	Settings.use_file("user://test_alt_%d.cfg" % OS.get_process_id())
	Settings.store("spiel", "aktuell", 4)
	Settings.store("spiel", "offen", 5)
	Game.upgrade_save()
	Game.upgrade_save()
	check_eq(Game.LEVELS[Game.saved_level()], "herdkante", "wieder an der Herdkante")
	check_eq(Game.LEVELS[Game.unlocked()], "toaster", "Toaster bleibt offen")


func test_pace() -> void:
	check(Pace.wanted(1.0, 15.0, 15.0) < 0.95, "zu langsam: gröber")
	check(Pace.wanted(1.0, 11.0, 18.0) < 1.0, "auch bei einem einzelnen Ausreißer")
	check_eq(Pace.wanted(0.8, 9.0, 9.0), 0.8, "passt: bleibt")
	check(Pace.wanted(0.8, 7.0, 7.0) > 0.8, "Luft: feiner")
	check(Pace.wanted(0.5, 40.0, 40.0) >= Pace.LOWEST and Pace.wanted(1.0, 2.0, 2.0) <= 1.0, "Grenzen")
