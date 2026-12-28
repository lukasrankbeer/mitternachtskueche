extends LevelCase

const LEVEL := "levels/zuckerdose"


func test_playable_from_start_to_goal() -> void:
	await open_level(LEVEL)
	await play_from(0)


## Spielt ab diesem Kontrollpunkt bis ins Ziel.
func play_from(point: int) -> void:
	if point <= 1:
		check(await go({EIS: Vector2(1, -13.2), FUNKE: Vector2(-1, -12)}), "Treppe hinauf")
		check(await use_power(EIS, room.puddle, S.ICE), "Pfütze")
		check(await go({EIS: Vector2(1, -24), FUNKE: Vector2(-1, -25.2)}), "übers Eis")
		check(await use_power(FUNKE, room.saucer, S.COOLED), "Untertasse")
	check(await go({EIS: Vector2(0.6, -38.6), FUNKE: Vector2(-0.6, -38.6)}), "hinter die Dose")
	check_eq(room.checkpoint, 2, "Kontrollpunkt")
	for kind: int in [FUNKE, EIS]:
		button(kind, JOY_BUTTON_X, true)
	for i in 400:
		steer_to(FUNKE, -0.6, -60)
		steer_to(EIS, 0.6, -60)
		await frames(1)
		if room.tin.is_done():
			break
	check(room.tin.is_done(), "Dose steht")
	for kind: int in [FUNKE, EIS]:
		button(kind, JOY_BUTTON_X, false)
		check(await hop_to(kind, 0, -46, 3.5), "auf die Dose")
		check(await hop_to(kind, -1 + kind * 2, -50, 5.1), "nach oben")
	check(await go({FUNKE: Vector2(-1, -55), EIS: Vector2(1, -55)}), "zum Ziel")
	check(await is_finished(), "geschafft")


func test_not_alone() -> void:
	check(await farthest_alone(LEVEL, 0, FUNKE, 14) > -23.0, "Funke bleibt an der Pfütze")
	check(await farthest_alone(LEVEL, 0, EIS, 20) > -35.0, "Eiswürfel bleibt an der Untertasse")
	for kind: int in [FUNKE, EIS]:
		await reopen(LEVEL, 2)
		button(kind, JOY_BUTTON_X, true)
		await frames(200)
		check(not room.tin.is_done(), "Dose bleibt stehen")
		check(await farthest_alone(LEVEL, 2, kind, 12) > -47.0, "nicht hinauf")
