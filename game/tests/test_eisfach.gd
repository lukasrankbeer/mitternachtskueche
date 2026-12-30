extends LevelCase

const LEVEL := "levels/eisfach"


func test_playable_from_start_to_goal() -> void:
	await open_level(LEVEL)
	await play_from(0)


## Spielt ab diesem Kontrollpunkt bis ins Ziel.
func play_from(point: int) -> void:
	if point <= 0:
		await solve_wind()
		check_eq(room.phase, 1, "Phase 2")
	if point <= 1:
		await solve_floes()
		check_eq(room.phase, 2, "Phase 3")
	await solve_heart()
	check(await is_finished(), "Frostbart schläft")
	check_eq(room.boss.mood, Frostbart.Mood.SLEEPING)


func solve_wind() -> void:
	check(await go({EIS: Vector2(0, -1), FUNKE: Vector2(0, 0.2)}), "los")
	check(await escort(-12.6), "durch den ersten Wind")
	check(await both_at(0.0, -13.0, func() -> bool: return room.wall.reaction.state == S.BROKEN), "Eiswand springt")
	check(await escort(-25.0), "durch den zweiten Wind")
	check(await go({FUNKE: Vector2(-0.9, -24.8), EIS: Vector2(0.9, -24.8)}), "zum Hebel")
	for i in 400:
		for kind: int in [FUNKE, EIS]:
			button(kind, JOY_BUTTON_X, person(kind).can_act)
		await frames(1)
		if room.lever.is_pulled:
			break
	for kind: int in [FUNKE, EIS]:
		button(kind, JOY_BUTTON_X, false)
	check(room.lever.is_pulled, "gezogen")


## Eiswürfel lockt die Schneebälle Reihe für Reihe aufs Wasser, Funke folgt über die Schollen.
func solve_floes() -> void:
	check(await go({EIS: Vector2(0, -30.4), FUNKE: Vector2(0, -29.4)}), "ans Salzwasser")
	await frames(5)
	check_eq(room.checkpoint, 1, "Kontrollpunkt")
	var floes: Array[Node] = room.get_node("World/Floes").get_children()
	for row in 5:
		var floe: Floe = floes[row * 3 + 1]
		var before := Vector2(0, -29.8 if row == 0 else plan(floes[row * 3 - 2]).z)
		for i in 900:
			steer_to(EIS, 0.8, plan(floe).z)
			steer_to(FUNKE, -0.6, before.y)
			await frames(1)
			if floe.reaction.state == S.ICE:
				break
		check(floe.reaction.state == S.ICE, "Scholle %d" % row)
		check(await go({FUNKE: Vector2(-0.6, plan(floe).z)}), "Funke folgt")
	check(await go({FUNKE: Vector2(-0.6, -46), EIS: Vector2(0.6, -46)}), "drüben")
	for attempt in 6:
		if await both_at(0.0, -46.4, func() -> bool: return room.dome.reaction.state == S.BROKEN):
			break
	check_eq(room.dome.reaction.state, S.BROKEN, "Glasregler springt")


func solve_heart() -> void:
	check(await go({FUNKE: Vector2(-1.6, -53.5), EIS: Vector2(1.6, -53.5)}), "durchs Tor")
	for i in 60 * 60:
		for kind: int in [FUNKE, EIS]:
			var dial: RiddlePart = room.heart.dials[kind]
			var spot := Vector2(plan(dial).x, plan(dial).z + 1.35)
			for ball: Snowball in get_tree().get_nodes_in_group("resettable").filter(func(n: Node) -> bool: return n is Snowball and not n._landed):
				if Vector2(plan(ball).x - pos(kind).x, plan(ball).z - pos(kind).z).length() < 1.5:
					spot.x = plan(ball).x + 1.7 * (1.0 if plan(ball).x < 0.0 else -1.0)
			var near := steer_to(kind, spot.x, spot.y)
			if near:
				person(kind).facing = Vector3.FORWARD
			button(kind, JOY_BUTTON_A, true)
		await frames(1)
		if room.heart.is_done():
			break
	for kind: int in [FUNKE, EIS]:
		button(kind, JOY_BUTTON_A, false)
	check(room.heart.is_done(), "aufgetaut: Runde %d" % room.heart.round_number)


func test_salt_water_freezes_only_by_snowball() -> void:
	await open_level(LEVEL)
	unleash()
	await start_at(1)
	room.boss.active = false
	var floe: Floe = room.get_node("World/Floes").get_child(1)
	put(EIS, Vector3(0, 0.05, -30.4))
	check(not await use_power(EIS, floe, S.ICE), "Eiswürfel allein kann es nicht")
	var ball := Snowball.new()
	ball.from = room.boss.mouth()
	ball.floes = room.boss.floes
	ball.position = floe.position
	room.get_node("World").add_child(ball)
	await frames(100)
	check_eq(floe.reaction.state, S.ICE, "Schneeball macht eine Scholle")
	await frames(60 * 12)
	check_eq(floe.reaction.state, S.WATER, "taut wieder")


func test_restart_keeps_phase() -> void:
	await open_level(LEVEL)
	for number in 3:
		await start_at(number)
		check_eq(room.phase, number)
		var z: float = room.boss.position.z - room.route.offsets[number].z
		check(absf(z - (room.TRACK[number].x + room.TRACK[number].y) / 2.0) < (room.TRACK[number].x - room.TRACK[number].y) / 2.0 + 0.1, "Platz")


func test_not_alone() -> void:
	for kind: int in [FUNKE, EIS]:
		check(await farthest_alone(LEVEL, 0, kind, 10) > -14.4, "nicht durch die Eiswand")
		check(await farthest_alone(LEVEL, 1, kind, 14) > -50.8, "nicht durchs zweite Tor")
		await reopen(LEVEL, 2)
		var away := person(1 - kind)
		for i in 60 * 10:
			var dial: RiddlePart = room.heart.dials[kind]
			steer_to(kind, plan(dial).x, plan(dial).z + 1.35)
			person(kind).facing = Vector3.FORWARD
			button(kind, JOY_BUTTON_A, true)
			away.position = room.world(Vector3(0, 0.05, -53))
			await frames(1)
		check_eq(room.heart.round_number, 0, "ein Regler allein reicht nicht")
