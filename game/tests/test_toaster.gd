extends LevelCase

const LEVEL := "levels/toaster"


## Wartet, bis die Figuren nicht mehr benommen sind, und läuft dann weiter. Toast trifft auch Bots.
func reach(goals: Dictionary, seconds := 20.0) -> bool:
	return await go(goals, seconds)


func solve_stairs() -> void:
	var slots: Array[Node] = room.get_node("World/Slots").get_children()
	for slot: ToastSlot in slots:
		var z := slot.position.z
		check(await reach({FUNKE: Vector2(0.7, z), EIS: Vector2(-3, z)}), "neben die Butter")
		person(FUNKE).facing = Vector3.RIGHT
		button(FUNKE, JOY_BUTTON_B, true)
		for i in 240:
			await frames(1)
			person(FUNKE).facing = Vector3.RIGHT
			if slot.reaction.state == S.MELTED:
				break
		button(FUNKE, JOY_BUTTON_B, false)
		check(await reach({FUNKE: Vector2(-3, z)}), "zur Seite")
		for i in 600:
			await frames(1)
			if slot.has_toast:
				break
		check(slot.has_toast, "Toast klebt")
		check(await reach({EIS: Vector2(0.7, z)}), "Eiswürfel hin")
		button(EIS, JOY_BUTTON_B, true)
		for i in 240:
			person(EIS).facing = Vector3.RIGHT
			await frames(1)
			if slot.is_fixed():
				break
		button(EIS, JOY_BUTTON_B, false)
		check(slot.is_fixed(), "Stufe fest")
	await frames(140)
	for kind: int in [FUNKE, EIS]:
		check(await reach({kind: Vector2(2.4, -3.8)}), "vor die Treppe")
		for part: Array in [[-6.8, 1.4], [-9.6, 2.9], [-12.4, 4.4], [-15.2, 5.9]]:
			check(await hop_to(kind, 2.6 if part[1] < 5.0 else 0.0, part[0], part[1]), "Stufe %s" % [part])
		check(await reach({kind: Vector2(-1.4 - kind, -15.8)}), "weg von der Kante")


func pull(handle: Handle) -> void:
	for i in 400:
		for kind: int in [FUNKE, EIS]:
			button(kind, JOY_BUTTON_X, person(kind).can_act)
		await frames(1)
		if handle.is_pulled:
			break
	for kind: int in [FUNKE, EIS]:
		button(kind, JOY_BUTTON_X, false)
	check(handle.is_pulled, "gezogen")


func test_playable_from_start_to_goal() -> void:
	await open_level(LEVEL)
	await play_from(0)


## Spielt ab diesem Kontrollpunkt bis ins Ziel.
func play_from(point: int) -> void:
	if point <= 0:
		await solve_stairs()
		check(await reach({FUNKE: Vector2(-2, -14.6), EIS: Vector2(-1.4, -15.6)}), "zum Hebel")
		await pull(room.lever)
		check_eq(room.phase, 1, "Phase 2")
	if point <= 1:
		await solve_floor()
		check_eq(room.phase, 2, "Phase 3")
	await solve_plug()
	check(await is_finished(), "Toaster schläft")
	check_eq(room.toaster.mood, Toaster.Mood.SLEEPING)


func solve_floor() -> void:
	check(await reach({FUNKE: Vector2(0, -20.3), EIS: Vector2(0, -19.4)}), "hinunter")
	await frames(40)
	check_eq(room.checkpoint, 1, "Kontrollpunkt")
	var tiles: Array[Node] = room.get_node("World/Tiles").get_children()
	for row in 5:
		var tile: Thing = tiles[row * 3 + 1]
		check(await reach({FUNKE: Vector2(0, tile.position.z + 2.0)}), "vor Reihe %d" % row)
		for i in 240:
			person(FUNKE).facing = Vector3.FORWARD
			button(FUNKE, JOY_BUTTON_B, true)
			await frames(1)
			if tile.reaction.state == S.COOLED:
				break
		button(FUNKE, JOY_BUTTON_B, false)
		check(await reach({EIS: Vector2(0, tile.position.z)}), "Eiswürfel folgt")
	check(await reach({FUNKE: Vector2(-0.4, -36.2), EIS: Vector2(0.4, -36.2)}), "zum Regler")
	for i in 600:
		for kind: int in [FUNKE, EIS]:
			person(kind).facing = Vector3.FORWARD
			button(kind, JOY_BUTTON_B, true)
			steer_to(kind, -0.4 + kind * 0.8, -36.2)
		await frames(1)
		if room.dome.reaction.state == S.BROKEN:
			break
	for kind: int in [FUNKE, EIS]:
		button(kind, JOY_BUTTON_B, false)


func solve_plug() -> void:
	check(await reach({FUNKE: Vector2(2, -44), EIS: Vector2(1, -43)}), "durchs Tor")
	for attempt in 4:
		var corn: Corn = room.corn
		await reach({EIS: Vector2(corn.position.x + 0.8, corn.position.z)})
		if corn.carrier == null:
			await tap_button(EIS, JOY_BUTTON_X)
		await reach({EIS: Vector2(1, -44.2)})
		await use_power(EIS, room.spill, S.ICE)
		await reach({FUNKE: Vector2(-1.2, -58.3), EIS: Vector2(0, -58.5)})
		await tap_button(EIS, JOY_BUTTON_X)
		await frames(4)
		if await pop_and_fly(corn, -62.5, 3.3):
			break
		await reach({FUNKE: Vector2(-2, -57), EIS: Vector2(1, -43)})
	check(person(FUNKE).position.y > 3.3 and person(EIS).position.y > 3.3, "beide oben")
	check(await reach({FUNKE: Vector2(-1, -62.8), EIS: Vector2(1, -62.8)}), "zum Stecker")
	await pull(room.plug)


func test_toast_stuns_and_shadow_warns() -> void:
	await open_level(LEVEL)
	room.toaster.active = false
	person(FUNKE).place(Vector3(-2, 0.05, -4))
	var toast := Toast.new()
	toast.position = Vector3(-2, 0, -4)
	room.get_node("World").add_child(toast)
	await frames(60)
	check(person(FUNKE).can_act, "Zeit zum Ausweichen")
	await frames(35)
	check(not person(FUNKE).can_act and person(FUNKE).stunned > 0.0, "benommen")
	await frames(80)
	check(person(FUNKE).can_act, "nach 1 s wieder da")


func test_restart_keeps_phase() -> void:
	await open_level(LEVEL)
	for number in 3:
		await start_at(number)
		check_eq(room.phase, number)
		check_near(room.toaster.position.z, room.PLACES[number], 0.1, "Platz")


func test_not_alone() -> void:
	for kind: int in [FUNKE, EIS]:
		check(await farthest_alone(LEVEL, 0, kind, 10) > -13.8, "nicht hinauf")
		check(await farthest_alone(LEVEL, 1, kind, 10) > -40.6, "nicht durchs zweite Tor")
		check(await farthest_alone(LEVEL, 2, kind, 12) > -59.5, "nicht zum Stecker")


func test_deck_hides_only_while_both_are_below() -> void:
	await open_level(LEVEL)
	check(room.lever.visible, "am Anfang sichtbar")
	await start_at(1)
	check(not room.lever.visible, "unten ist die Sicht frei")
	await start_at(0)
	check(room.lever.visible, "nach dem Neustart wieder da")
