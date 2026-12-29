extends LevelCase

const LEVEL := "levels/gemuesefach"


func test_playable_from_start_to_goal() -> void:
	await open_level(LEVEL)
	await play_from(0)


## Spielt ab diesem Kontrollpunkt bis ins Ziel.
func play_from(point: int) -> void:
	if point <= 0:
		check(await take(room.corn), "Mais in der Hand")
		check(await go({EIS: Vector2(1.2, -18.2), FUNKE: Vector2(-1.2, -16.5)}, 20), "zur Wand")
		await tap_button(EIS, JOY_BUTTON_X)
		await frames(5)
		var corn: Corn = room.corn
		check(corn.carrier == null, "abgelegt")
		check(await go({FUNKE: Vector2(corn.position.x - 1.1, corn.position.z + 0.1)}), "daneben")
		check(await pop_and_fly(corn, -22.5, 3.0), "beide oben")
	if point <= 1:
		check(await go({EIS: Vector2(1, -26), FUNKE: Vector2(-1, -26)}), "weiter")
		check(await solve(room.slider), "Gleitblock")
	if point <= 2:
		check(await go({EIS: Vector2(1.6, -46.2), FUNKE: Vector2(0, -44.2)}), "an die Butter")
		await frames(5)
		check_eq(room.checkpoint, 2, "Kontrollpunkt")
		check(await use_power(FUNKE, room.soft, S.MELTED), "geschmolzen")
		check(await go({FUNKE: Vector2(-1.6, -46.2)}), "Platz tauschen")
		check(await use_power(EIS, room.soft, S.SOLID), "fest")
		check(await go({FUNKE: Vector2(-1, -59), EIS: Vector2(1, -59)}, 6), "hinüber")
	check(await go({EIS: Vector2(1, -79), FUNKE: Vector2(-1, -79)}, 30), "Ziel")
	check(await is_finished(), "geschafft")


func test_not_alone() -> void:
	for kind: int in [FUNKE, EIS]:
		check_beyond(await farthest_alone(LEVEL, 0, kind, 10), -20.0, "nicht auf die Wand")
		check_beyond(await farthest_alone(LEVEL, 1, kind, 12), -40.6, "nicht am Gleitblock vorbei")
		check_beyond(await farthest_alone(LEVEL, 2, kind, 9), -50.0, "nicht über die Lücke")
