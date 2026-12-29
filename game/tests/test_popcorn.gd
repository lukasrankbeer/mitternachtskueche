extends LevelCase

const LEVEL := "levels/popcorn"


func test_playable_from_start_to_goal() -> void:
	await open_level(LEVEL)
	await play_from(0)


## Spielt ab diesem Kontrollpunkt bis ins Ziel.
func play_from(point: int) -> void:
	var corns: Array[Node] = room.corns
	if point <= 0:
		check(await take(corns[0]), "nimmt Mais 1")
		check(await go({EIS: Vector2(0, -11), FUNKE: Vector2(-1.2, -10.8)}), "zur Kante")
		await tap_button(EIS, JOY_BUTTON_X)
		check(await pop_and_fly(corns[0], -14.5, 3.1), "beide oben")
	if point <= 1:
		check(await take(corns[1]), "nimmt Mais 2")
		check(await go({FUNKE: Vector2(-1, -17.2), EIS: Vector2(1, -17)}), "zum Blech")
		check(await use_power(FUNKE, room.tray, S.COOLED), "Blech kühl")
		check(await go({EIS: Vector2(0, -31), FUNKE: Vector2(-1.2, -30.8)}), "hinüber")
		check_eq(corns[1].carrier, person(EIS), "Mais dabei")
		await tap_button(EIS, JOY_BUTTON_X)
		check(await pop_and_fly(corns[1], -34.5, 6.3), "beide oben")
	if point <= 2:
		check(await go({FUNKE: Vector2(-2, -34)}), "Funke wartet")
		check(await take(corns[2]), "nimmt Mais 3")
		check(await go({EIS: Vector2(1, -37.2)}), "ans Wasser")
		check(await use_power(EIS, room.spill, S.ICE), "Wasser fest")
		check(await go({EIS: Vector2(0, -51.4), FUNKE: Vector2(-1.2, -51.2)}), "hinüber")
		await tap_button(EIS, JOY_BUTTON_X)
		await frames(5)
		check(await pop_and_fly(corns[2], -60, 8.1), "über die Lücke")
	check(await go({FUNKE: Vector2(-1, -63.5), EIS: Vector2(1, -63.5)}), "vor das Wechselbad")
	await frames(10)
	check_eq(room.checkpoint, 3, "Kontrollpunkt")
	await cross_baths([room.get_node("%Bad1"), room.get_node("%Bad2")])
	check(await go({FUNKE: Vector2(-1, -96.5), EIS: Vector2(1, -96.5)}, 30), "an den Murmeln vorbei ins Ziel")
	check(await is_finished(), "geschafft")


func test_not_alone() -> void:
	for kind: int in [FUNKE, EIS]:
		check(await farthest_alone(LEVEL, 0, kind, 10) > -12.0, "nicht auf Ebene 1")
		check(await farthest_alone(LEVEL, 1, kind, 12) > -32.0, "nicht auf Ebene 2")
		check(await farthest_alone(LEVEL, 2, kind, 14) > -57.0, "nicht auf Ebene 3")
	check(await farthest_alone(LEVEL, 3, FUNKE, 12) > -77.0, "Funke bleibt am Wasser")
	check(await farthest_alone(LEVEL, 3, EIS, 16) > -86.0, "Eiswürfel bleibt an der Platte")
