extends LevelCase
## Wer etwas falsch macht oder noch warten muss, sieht und hört sofort, warum.


func test_charge_shows_until_it_strikes() -> void:
	await open_level("levels/tuerfach")
	unleash()
	var lid: RiddlePart = room.lids.lids[5]
	person(FUNKE).place(lid.global_position + Vector3(0, 0.05, 0))
	await frames(5)
	check_eq(lid.charge, 0.0, "ohne Taste kein Balken")
	button(FUNKE, JOY_BUTTON_B, true)
	await frames(8)
	check(person(FUNKE).power.target == lid and lid.charge > 0.2 and lid.charge < 0.9, "lädt sichtbar: %.2f" % lid.charge)
	await frames(24)
	check_eq(lid.charge, 0.0, "nach dem Wirken kein Flackern, solange gehalten wird")
	button(FUNKE, JOY_BUTTON_B, false)


func test_toaster_takes_turns_and_hurries_for_butter() -> void:
	await open_level("levels/toaster")
	var toaster: Toaster = room.toaster
	toaster.active = false
	person(FUNKE).place(Vector3(-3, 0.05, -3))
	person(EIS).place(Vector3(3, 0.05, -3))
	await frames(5)
	var sides: Array[float] = []
	for i in 4:
		sides.append(signf(toaster.targets()[0].x))
	check(sides[0] != sides[1] and sides[0] == sides[2] and sides[1] == sides[3], "abwechselnd: %s" % [sides])
	toaster.active = true
	toaster._wait = 0.0
	toaster.slots[0].reaction.apply(Reaction.Power.HEAT)
	await frames(60)
	check_eq(toaster.mood, Toaster.Mood.WARNING, "weiche Butter: gleich kommt Toast")


func test_wrong_pick_shows_what_changed() -> void:
	await open_level("levels/butterdose")
	unleash()
	var r: SpotChange = get_tree().get_nodes_in_group("riddles").filter(func(n: Node) -> bool: return n is SpotChange)[0]
	person(FUNKE).place(r.global_position + Vector3(-1, 0.05, 7))
	person(EIS).place(r.global_position + Vector3(1, 0.05, 7))
	for i in 600:
		await frames(1)
		if r.phase == SpotChange.Phase.ASK:
			break
	var wrong := range(5).filter(func(i: int) -> bool: return not i in r.changed)
	r.pick(wrong[0])
	await frames(40)
	check(not r._cloth.visible and r._text.text == "Das war anders!", "Auflösung zu sehen: " + r._text.text)
	check_eq(r.round_number, 0, "zählt nicht")
	await frames(180)
	check_eq(r.phase, SpotChange.Phase.LOOK, "neue Runde")
	check(r.changed.is_empty(), "neue Sachen")


func test_slide_answers_from_the_wrong_side() -> void:
	await open_level("levels/gemuesefach")
	unleash()
	var r: IceSlide = room.slider
	r.stones.clear()
	person(FUNKE).place(r.block.global_position + Vector3(1.3, 0.05, 0))
	person(FUNKE).facing = Vector3.LEFT
	await frames(3)
	person(FUNKE).facing = Vector3.LEFT
	r._shove(0)
	await frames(3)
	check_eq(r.pushes, 0, "von der Seite geht es nicht")
	check(r.refused == 0 and r.refused_left > 0.0, "aber es antwortet")
	await frames(80)
	check(r.refused_left <= 0.0, "und beruhigt sich")


func test_pantry_names_missing_pieces() -> void:
	await open_level("levels/vorratsschrank")
	unleash()
	var r: Pantry = room.pantry
	person(FUNKE).place(r.global_position + Vector3(-4, 0.05, 12))
	person(EIS).place(r.global_position + Vector3(-5, 0.05, 12))
	await frames(5)
	check(r.tip(person(FUNKE)).contains("Zeiger, Kuckuck und Pendel"), r.tip(person(FUNKE)))
	r.nooks[0].solved = true
	check(r.tip(person(FUNKE)).contains("Kuckuck und Pendel") and not r.tip(person(FUNKE)).contains("Zeiger"), r.tip(person(FUNKE)))
	r.nooks[1].solved = true
	check(r.tip(person(FUNKE)).contains("fehlt noch: Pendel"), r.tip(person(FUNKE)))


func test_step_path_tells_why() -> void:
	await open_level("levels/eisschale")
	unleash()
	var r: StepPath = room.steps
	person(FUNKE).place(r.global_position + r.spot(0, 0, (r.paths[0][0] + 1) % 3))
	await frames(24)
	check_eq(r.marks.size(), 1, "die falsche Fliese leuchtet")
	check(not person(EIS).figure._call.visible, "niemand ruft Warte")
	await frames(140)
	check(r.marks.is_empty(), "wieder dunkel")
	person(FUNKE).place(r.global_position + r.spot(0, 0, r.paths[0][0]))
	await frames(30)
	check_eq(r.done[0], 1, "erste Reihe")
	person(FUNKE).place(r.global_position + r.spot(0, 1, r.paths[0][1]))
	await frames(6)
	check_eq(r.marks.size(), 3, "die Reihe, die noch fehlt")
	check(r.marks.keys().all(func(m: Vector3i) -> bool: return m.x == 1 and m.y == 0), "auf Eiswürfels Seite")
	check(person(EIS).figure._call.visible and person(EIS).figure._call.text == "Warte!", "Eiswürfel ruft")


func test_heavy_rocks_when_one_pushes_alone() -> void:
	await open_level("levels/zuckerdose")
	unleash()
	var tin: Heavy = room.find_children("*", "Heavy", true, false)[0]
	var before := tin.position
	person(EIS).place(tin.global_position + Vector3(0, 0.05 - tin.size.y, tin.size.z / 2.0 + 6.0))
	person(FUNKE).place(tin.global_position + Vector3(0, 0.05 - tin.size.y, tin.size.z / 2.0 + 0.7))
	var most := 0.0
	for i in 90:
		steer_to(FUNKE, person(FUNKE).position.x, tin.position.z - 10.0)
		await frames(1)
		most = maxf(most, tin.mesh_instance.rotation.length())
	check(most > 0.01, "wackelt: %.4f" % most)
	check(tin.position.is_equal_approx(before), "bewegt sich nicht")


func test_ice_cracks_under_feet_before_it_melts() -> void:
	await open_level("levels/zuckerdose")
	var pool: Thing = get_tree().get_nodes_in_group("things").filter(func(t: Thing) -> bool: return t.kind == Reaction.Kind.WATER and not t is RiddlePart)[0]
	pool.reaction.apply(Reaction.Power.COLD)
	person(EIS).place(pool.global_position + Vector3(0, 0.05, 0))
	person(FUNKE).place(pool.global_position + Vector3(0, 0.05, 0.8))
	await frames(5)
	check(not pool.warned, "noch still")
	pool.reaction._age = pool.reaction._fade()[0] - Reaction.WARNING_TIME
	await frames(3)
	check(pool.warned, "knackt")


func test_cup_notes_have_pictures_and_fit() -> void:
	await open_level("levels/vorratsschrank")
	var r: CupNook = room.pantry.cups
	for i in 40:
		r._random.seed = i
		r._restart()
		for n in 3:
			check(r.icons[n].get_child_count() > 1, "Bild am Zettel")
			var box := r._lines[n].get_aabb()
			check(r._lines[n].position.x + box.end.x < r.icons[n].position.x - 0.25, "%s ragt ins Bild: %.2f" % [r._lines[n].text, box.end.x])
		if not failures.is_empty():
			return


func test_cat_light_shows_grace() -> void:
	await open_level("levels/popcorn")
	unleash()
	await start_at(3)
	var w: CatWatch = room.watch
	person(EIS).place(w.global_position + Vector3(4, 0.05, w.length - 2))
	person(FUNKE).place(w.global_position + Vector3(0, 0.05, w.length - 2))
	await frames(90)
	var calm := w._spots[0].light_color
	w.hear(person(FUNKE))
	await frames(4)
	check(not w._spots[0].light_color.is_equal_approx(calm), "Schonzeit sieht anders aus")
	await frames(60)
	check(w._spots[0].light_color.is_equal_approx(calm), "danach wieder gelb")
