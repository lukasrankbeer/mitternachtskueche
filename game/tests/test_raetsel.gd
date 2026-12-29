extends LevelCase
## Rätselräume: nicht zu erraten, nicht allein lösbar, Hinweise erst nach einer Weile.


## Setzt eine Figur vor ein Rätselteil und hält die Kraft.
func press(kind: int, x: float, z: float, count: int) -> void:
	person(kind).place(Vector3(x, person(kind).position.y + 0.05, z))
	await frames(5)
	look_ahead(kind)
	button(kind, JOY_BUTTON_B, true)
	await frames(count)
	button(kind, JOY_BUTTON_B, false)


func text(kind: int) -> String:
	return Tips.for_player(room, person(kind))


func test_hints_come_late_and_step_by_step() -> void:
	await open_level("levels/zuckerdose")
	person(FUNKE).place(Vector3(-1, 2.05, -26))
	person(EIS).place(Vector3(1, 2.05, -26))
	await frames(60)
	for kind: int in [FUNKE, EIS]:
		check(not text(kind).contains("Hinweis"), "zuerst nur das Ziel: " + text(kind))
	var seen: Array[String] = [text(FUNKE)]
	for i in 3:
		room.window.waiting = Riddle.HINT_TIMES[i] - 0.2
		await frames(3)
		check(not text(FUNKE).contains("Hinweis %d" % (i + 1)), "Hinweis %d noch nicht" % (i + 1))
		await frames(20)
		check(text(FUNKE).contains("Hinweis %d von 3" % (i + 1)) and text(EIS).contains("Hinweis %d von 3" % (i + 1)), "Hinweis %d" % (i + 1))
		check(not text(FUNKE) in seen, "jedes Mal etwas Neues")
		seen.append(text(FUNKE))
	check(not text(FUNKE).contains("{"), "Taste eingesetzt: " + text(FUNKE))


func test_every_riddle_has_hints_for_both() -> void:
	for title: String in ["zuckerdose", "glas", "butterdose", "popcorn", "vorratsschrank", "herdkante", "tuerfach", "gemuesefach", "eisschale"]:
		await open_level("levels/" + title)
		var riddles := get_tree().get_nodes_in_group("riddles")
		check(not riddles.is_empty(), title + " hat ein Rätsel")
		for riddle: Riddle in riddles:
			check_eq(riddle.hints().size(), 3, riddle.name)
			for pair: Array in [riddle.goal()] + riddle.hints():
				check(pair.size() == 2 and pair[0] != "" and pair[1] != "", "%s: für beide" % riddle.name)
		room.queue_free()
		await frames(3)


func test_old_obstacles_help_late_too() -> void:
	await open_level("levels/butterdose")
	await frames(30)
	check(not text(FUNKE).contains("schmilzt in die Lücke"), "Lösung nicht sofort: " + text(FUNKE))
	room._stuck = room.help_after
	await frames(3)
	check(text(FUNKE).begins_with("Hinweis") and text(FUNKE).contains("schmilzt in die Lücke"), "später schon: " + text(FUNKE))


func test_window_wrong_order_puts_candles_out() -> void:
	await open_level("levels/zuckerdose")
	var r: FrostWindow = room.window
	for sprite: Sprite3D in r._drawn:
		check(sprite.texture.get_size()[sprite.texture.get_size().max_axis_index()] * sprite.pixel_size < 1.4, "Zeichen passt in die Scheibe")
	var wrong := r.order.duplicate()
	wrong.reverse()
	for number: int in wrong:
		r.light_up(number)
	check(r.lit.is_empty() and not r.solved, "alle wieder aus")
	for number: int in r.order.duplicate():
		r.light_up(number)
	check(r.solved and r.door.is_open, "richtig herum geht die Tür auf")
	for kind: int in [FUNKE, EIS]:
		person(kind).place(Vector3(kind * 2 - 1, 2.05, -28))
	await frames(3)
	check(text(FUNKE).contains("Tür ist offen"), text(FUNKE))


func test_song_wrong_note_starts_over() -> void:
	await open_level("levels/glas")
	var r: GlassSong = room.song_room
	person(FUNKE).place(Vector3(0, 0.05, -4))
	for i in 600:
		await frames(1)
		if r.is_listening():
			break
	check(r.is_listening(), "hört zu")
	r.strike(r.song[0])
	check_eq(r.played, 1, "erster Ton")
	r.strike(r.song[0])
	check_eq(r.played, 1, "weiter halten schadet nicht")
	r.strike(range(5).filter(func(n: int) -> bool: return n != r.song[0] and n != r.song[1])[0])
	check_eq(r.played, 0, "falscher Ton, von vorn")
	await frames(60 * 8)
	check(r.is_listening(), "spielt noch einmal vor")


func test_scale_needs_the_right_two() -> void:
	await open_level("levels/popcorn")
	var r: SpongeScale = room.scales
	for i in 4:
		r.change(i, SpongeScale.Sponge.FROZEN)
	await frames(120)
	check(not r.solved, "alle gefroren ist zu schwer")
	for i in 4:
		if not i in r.solution():
			r.change(i, SpongeScale.Sponge.DRY)
	await frames(120)
	check(r.solved, "nur die passenden zwei gefroren")


func test_kettle_alone() -> void:
	await open_level("levels/herdkante")
	var r: Kettle = room.get_node("%Teekessel")
	unleash()
	room.front.set_physics_process(false)
	for kind: int in [FUNKE, EIS]:
		room.session.restart()
		var z := r.global_position.z + 6.8
		person(kind).place(Vector3(r.pot_x, 0.05, z))
		await frames(5)
		look_ahead(kind)
		for i in 60 * 15:
			button(kind, JOY_BUTTON_B, r.heat < 42.0 if kind == FUNKE else true)
			await frames(1)
		button(kind, JOY_BUTTON_B, false)
		check(r.heat > 34.0 if kind == FUNKE else r.heat < 20.0, "wirkt: %.0f" % r.heat)
		check(not r.solved, "allein kocht er über oder bleibt kalt")


func test_dials_need_both_at_once() -> void:
	await open_level("levels/glas")
	var r: TwinDials = room.dials
	unleash()
	for kind: int in [FUNKE, EIS]:
		person(kind).place(Vector3(0, 3.05, -36))
	for kind: int in [FUNKE, EIS]:
		await press(kind, r.dials[kind].position.x, -40.05, 150)
		check(r.charge[kind] > 0.9, "eigener Balken voll")
	check(not r.solved and not r.door.is_open, "nacheinander reicht nicht")


func test_cat_sees_tiny_steps() -> void:
	await open_level("levels/popcorn")
	unleash()
	await start_at(3)
	person(EIS).place(Vector3(4, 8.25, -68))
	person(FUNKE).place(Vector3(0, 8.25, -70))
	var farthest := 0.0
	for i in 60 * 14:
		steer_to(FUNKE, 0, -200 if i % 40 < 16 else person(FUNKE).position.z)
		await frames(1)
		farthest = minf(farthest, person(FUNKE).position.z)
	check(farthest > -82.0, "Trippeln hilft nicht: %.1f" % farthest)
	check(not room.watch.solved, "nicht gelöst")


## Tür, Anzeige und beide Figuren gehören ins Bild, wo auch immer sie im Raum stehen.
func test_camera_shows_the_riddle() -> void:
	for title: String in ["zuckerdose", "glas", "butterdose", "popcorn", "vorratsschrank", "herdkante", "tuerfach", "gemuesefach", "eisschale"]:
		await open_level("levels/" + title)
		unleash()
		if room.get("front") != null:
			room.front.set_physics_process(false)
		for riddle: Riddle in get_tree().get_nodes_in_group("riddles"):
			for z: float in [riddle.length - 0.5, 3.0]:
				person(FUNKE).place(riddle.global_position + Vector3(-5, 0.05, z))
				person(EIS).place(riddle.global_position + Vector3(-3, 0.05, riddle.length - 0.5))
				room.camera.snap()
				await frames(3)
				room.camera.snap()
				var size := room.get_viewport().get_visible_rect().size
				for point: Vector3 in Riddle.points_to_show(room) + [person(FUNKE).position, person(EIS).position]:
					var at := room.camera.unproject_position(point) / size
					check(at.y > 0.0 and at.y < 0.8 and at.x > 0.0 and at.x < 1.0, "%s: %s bei %s" % [riddle.name, point, at])
		room.queue_free()
		await frames(3)


func test_lids_always_need_both() -> void:
	await open_level("levels/tuerfach")
	var r: LightLids = room.lids
	for i in 200:
		r._random.seed = i
		r._restart()
		var next := r.next_presses()
		check(not next[0].is_empty() and not next[1].is_empty(), "Muster %d braucht beide" % i)
		for row: int in next[0]:
			r._spent[0] = false
			r.press(0, row * LightLids.COLUMNS)
		for column: int in next[1]:
			r._spent[1] = false
			r.press(1, column)
		check_eq(r.round_number, 1, "Muster %d gelöst" % i)
		if not failures.is_empty():
			return


## Hundert Felder: immer lösbar, nie zu kurz, immer beide nötig.
func test_slide_is_always_solvable() -> void:
	await open_level("levels/gemuesefach")
	var r: IceSlide = room.slider
	var spare := 0
	for i in 100:
		r._random.seed = i
		r._lay_out()
		r.at = r.start
		var way := r.solution()
		check(way.size() >= r.least, "Feld %d: %d Schübe" % [i, way.size()])
		check(way.any(func(w: Vector2i) -> bool: return w.x != 0) and way.any(func(w: Vector2i) -> bool: return w.y != 0), "Feld %d braucht beide" % i)
		spare += int(r.stones.size() == 2)
		for step in way:
			r.at = r.slide(r.at, step)
		check_eq(r.at, r.hole, "Feld %d" % i)
	check(spare < 5, "Ersatzfeld nur selten: %d" % spare)


func test_steps_wrong_tile_sends_both_back() -> void:
	await open_level("levels/eisschale")
	unleash()
	var r: StepPath = room.steps
	for kind: int in [FUNKE, EIS]:
		person(kind).place(r.global_position + r.spot(kind, 0, r.paths[kind][0]))
	await frames(30)
	check_eq(r.done[0], 1, "erste Reihe Funke")
	check_eq(r.done[1], 1, "erste Reihe Eiswürfel")
	person(FUNKE).place(r.global_position + r.spot(0, 1, (r.paths[0][1] + 1) % 3))
	await frames(80)
	check_eq(r.done[0], 0, "von vorn")
	for kind: int in [FUNKE, EIS]:
		check(r.tile_under(kind, person(kind).position).y < 0, "beide zurück am Start")
	person(FUNKE).place(r.global_position + r.spot(0, 0, r.paths[0][0]))
	await frames(30)
	person(FUNKE).place(r.global_position + r.spot(0, 1, r.paths[0][1]))
	await frames(80)
	check_eq(r.done[0], 0, "vorauseilen gilt nicht")


## Dieselben Rätsel haben bei jedem Besuch eine andere Lösung.
func test_solutions_change() -> void:
	var seen := {}
	for i in 6:
		await open_level("levels/popcorn")
		var r: SpongeScale = room.scales
		check_eq(r.solution().size(), 2, "lösbar")
		seen["%s %d" % [r.weights, r.wanted]] = true
		room.queue_free()
		await frames(3)
	check(seen.size() > 1, "wechselnde Gewichte")
