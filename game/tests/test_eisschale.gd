extends LevelCase

const LEVEL := "levels/eisschale"


func test_playable_from_start_to_goal() -> void:
	await open_level(LEVEL)
	await play_from(0)


## Spielt ab diesem Kontrollpunkt bis ins Ziel.
func play_from(point: int) -> void:
	if point <= 0:
		check(await go({EIS: Vector2(1, -5), FUNKE: Vector2(-1, -5)}), "los")
		check(await solve(room.steps), "Gleichschritt")
	if point <= 1:
		check(await go({EIS: Vector2(1, -28.5), FUNKE: Vector2(-1, -27.5)}), "an das Tauwasser")
		await cross_baths(room._baths)
		check(await go({EIS: Vector2(0, -50), FUNKE: Vector2(0, -49)}), "hinüber")
	if point <= 2:
		check(await escort(-67.4), "durch den langen Wind")
	if point <= 3:
		check(await go({EIS: Vector2(1, -67.6), FUNKE: Vector2(-1, -67.6)}), "vor den Block")
		check(await solve(room.slider), "Gleitblock")
	check(await go({EIS: Vector2(1, -85), FUNKE: Vector2(-1, -85)}, 20), "Ziel")
	check(await is_finished(), "geschafft")


func test_not_alone() -> void:
	for kind: int in [FUNKE, EIS]:
		check_beyond(await farthest_alone(LEVEL, 0, kind, 10), -20.6, "nicht am Gleichschritt vorbei")
		check_beyond(await farthest_alone(LEVEL, 3, kind, 10), -79.6, "nicht am Gleitblock vorbei")
	check_beyond(await farthest_alone(LEVEL, 1, FUNKE, 9), -38.5, "Funke bleibt am Wasser")
	check_beyond(await farthest_alone(LEVEL, 1, EIS, 12), -47.5, "Eiswürfel bleibt an der Platte")
	check_beyond(await farthest_alone(LEVEL, 2, FUNKE, 14), -66.0, "Funke nicht durch den Wind")
