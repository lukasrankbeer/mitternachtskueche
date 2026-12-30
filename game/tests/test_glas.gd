extends LevelCase

const LEVEL := "levels/glas"


func test_playable_from_start_to_goal() -> void:
	await open_level(LEVEL)
	await play_from(0)


## Spielt ab diesem Kontrollpunkt bis ins Ziel.
func play_from(point: int) -> void:
	if point >= 4:
		await memory_part()
		return
	if point >= 3:
		await last_part()
		return
	if point <= 0:
		check(await solve(room.song_room), "Melodie")
	if point <= 1:
		check(await go({EIS: Vector2(-1, -21.5), FUNKE: Vector2(-1, -19.2)}), "ans Becken")
		check(await use_power(FUNKE, room.steam_pool, S.STEAM), "Dampf")
		check(await go({EIS: Vector2(0, -25)}), "Eiswürfel oben auf der Platte")
		await frames(90)
		check(await go({FUNKE: Vector2(2, -19.5)}), "vor die Stufen")
		check(await go({FUNKE: Vector2(2, -25)}), "Funke hinauf")
	check(await go({FUNKE: Vector2(-1, -32), EIS: Vector2(1, -33.2)}), "zu den Reglern")
	check_eq(room.checkpoint, 2, "Kontrollpunkt")
	check(await solve(room.dials), "Doppelregler")
	check(await go({FUNKE: Vector2(0, -47.4), EIS: Vector2(1.5, -49.3)}), "Insel")
	await frames(60)
	check(room.gate.is_open, "Tor offen")
	check(await go({EIS: Vector2(0, -61)}, 25), "durchs Wasser auf die Platte")
	person(EIS).facing = Vector3.BACK
	button(EIS, JOY_BUTTON_A, true)
	await frames(40)
	button(EIS, JOY_BUTTON_A, false)
	check_eq(room.last_pool.reaction.state, S.ICE, "von drüben gefroren")
	check(await go({FUNKE: Vector2(-1, -62)}), "Funke kommt nach")
	await last_part()


func last_part() -> void:
	check(await go({FUNKE: Vector2(-1, -63.6), EIS: Vector2(1, -63.6)}), "vor die Tropfen")
	await frames(10)
	check_eq(room.checkpoint, 3, "Kontrollpunkt")
	check(await go({FUNKE: Vector2(-1, -79), EIS: Vector2(1, -79)}, 30), "zwischen den Tropfen hindurch")
	await memory_part()


func memory_part() -> void:
	check(await go({FUNKE: Vector2(-1, -81.6), EIS: Vector2(1, -81.6)}), "vor das Memory")
	await frames(10)
	check_eq(room.checkpoint, 4, "Kontrollpunkt")
	check(await solve(room.memory), "Memory")
	check(await go({FUNKE: Vector2(-1, -96), EIS: Vector2(1, -96)}), "ins Ziel")
	check(await is_finished(), "geschafft")


func test_not_alone() -> void:
	check(await farthest_alone(LEVEL, 0, FUNKE, 14) > -15.0, "Funke an der Melodie")
	check(await farthest_alone(LEVEL, 0, EIS, 14) > -15.0, "Eiswürfel an der Melodie")
	check(await farthest_alone(LEVEL, 2, FUNKE, 14) > -43.0, "Funke an den Reglern")
	check(await farthest_alone(LEVEL, 2, EIS, 20) > -43.0, "Eiswürfel an den Reglern")
	for kind: int in [FUNKE, EIS]:
		check(await farthest_alone(LEVEL, 4, kind, 10) > -93.0, "nicht am Memory vorbei")
