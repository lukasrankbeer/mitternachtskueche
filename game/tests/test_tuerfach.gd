extends LevelCase

const LEVEL := "levels/tuerfach"


func test_playable_from_start_to_goal() -> void:
	await open_level(LEVEL)
	await play_from(0)


## Spielt ab diesem Kontrollpunkt bis ins Ziel.
func play_from(point: int) -> void:
	if point <= 0:
		check(await go({EIS: Vector2(0, -2), FUNKE: Vector2(0, -0.8)}), "los")
		check(await escort(-18.0), "durch den Wind")
	if point <= 1:
		check(await go({EIS: Vector2(1, -23), FUNKE: Vector2(-1, -21.8)}), "an die Milch")
		await frames(5)
		check_eq(room.checkpoint, 1, "Kontrollpunkt")
		check(await use_power(EIS, room.milk, S.ICE), "Milch gefroren")
		check(await escort(-35.8), "über die Milch")
	if point <= 2:
		check(await go({EIS: Vector2(1, -36.5), FUNKE: Vector2(-1, -36.5)}), "vor die Deckel")
		check(await solve(room.lids), "Leuchtdeckel")
	check(await go({EIS: Vector2(1, -63), FUNKE: Vector2(-1, -63)}, 25), "Ziel")
	check(await is_finished(), "geschafft")


func test_wind_blows_only_funke_back() -> void:
	await open_level(LEVEL)
	unleash()
	careful = false
	var wind: Gust = room.get_node("World/Wind1")
	person(EIS).place(Vector3(3, 0.05, -10))
	person(FUNKE).place(Vector3(-3, 0.05, -10))
	await frames(60 * 4)
	check_near(person(EIS).position.z, -10.0, 0.3, "Eiswürfel steht fest")
	check(person(FUNKE).position.z > wind.position.z + wind.length / 2.0, "Funke zurückgeweht: %s" % person(FUNKE).position)
	person(FUNKE).place(Vector3(3, 0.05, -8.8))
	await frames(60 * 4)
	check_near(person(FUNKE).position.z, -8.8, 0.4, "im Windschatten sicher")


func test_not_alone() -> void:
	check_beyond(await farthest_alone(LEVEL, 0, FUNKE, 14), -16.0, "Funke nicht durch den Wind")
	check_beyond(await farthest_alone(LEVEL, 1, FUNKE, 10), -32.5, "Funke nicht über die Milch")
	for kind: int in [FUNKE, EIS]:
		check_beyond(await farthest_alone(LEVEL, 2, kind, 12), -50.6, "nicht an den Deckeln vorbei")
