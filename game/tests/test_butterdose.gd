extends LevelCase

const LEVEL := "levels/butterdose"


func test_playable_from_start_to_goal() -> void:
	await open_level(LEVEL)
	await play_from(0)


## Spielt ab diesem Kontrollpunkt bis ins Ziel.
func play_from(point: int) -> void:
	if point <= 0:
		check(await go({FUNKE: Vector2(0, -4.2), EIS: Vector2(2, -4)}), "zur Butter")
		check(await use_power(FUNKE, room.butter, S.MELTED), "schmilzt")
		check(await go({EIS: Vector2(1, -6.2)}), "zur Kante")
		check(await use_power(EIS, room.butter, S.SOLID), "fest")
	if point <= 1:
		check(await go({FUNKE: Vector2(-1.8, -21.4), EIS: Vector2(1.2, -23.6)}), "zum Käse")
		check(await use_power(FUNKE, room.cheese, S.MELTED), "Käse schmilzt")
		check(await use_power(EIS, room.cheese, S.SOLID), "Käsestufe")
		for kind: int in [FUNKE, EIS]:
			check(await hop_to(kind, 1.2, -26, 1.5), "auf die Stufe")
			check(await hop_to(kind, -1 + kind * 2, -29.5, 3.3), "nach oben")
	if point <= 2:
		check(await solve(room.chocolate), "Schokolade")
	for part: Array in [[room.soft_2, -47.2, -49.2, -61.5]] if point <= 3 else []:
		check(await go({FUNKE: Vector2(0, part[1]), EIS: Vector2(1.6, part[2])}), "zur weichen Butter")
		check(await use_power(FUNKE, part[0], S.MELTED), "schmilzt")
		check(await go({FUNKE: Vector2(-1.6, part[2])}), "zur Kante")
		check(await use_power(EIS, part[0], S.SOLID), "fest")
		check(await go({FUNKE: Vector2(-1, part[3]), EIS: Vector2(1, part[3])}), "rechtzeitig hinüber")
	if point <= 4:
		check(await go({FUNKE: Vector2(-1, -63), EIS: Vector2(1, -63)}), "vor die Walnüsse")
		await frames(10)
		check_eq(room.checkpoint, 4, "Kontrollpunkt")
		check(await go({FUNKE: Vector2(-1, -82), EIS: Vector2(1, -82)}, 40), "zwischen den Walnüssen hindurch")
	check(await go({FUNKE: Vector2(-1, -85), EIS: Vector2(1, -85)}), "vor das Tablett")
	await frames(10)
	check_eq(room.checkpoint, 5, "Kontrollpunkt")
	check(await solve(room.change), "Was ist anders?")
	check(await go({FUNKE: Vector2(-1, -99), EIS: Vector2(1, -99)}), "ins Ziel")
	check(await is_finished(), "geschafft")


func test_not_alone() -> void:
	for kind: int in [FUNKE, EIS]:
		check(await farthest_alone(LEVEL, 0, kind, 10) > -13.0, "nicht über die Lücke")
		check(await farthest_alone(LEVEL, 1, kind, 10) > -27.0, "nicht hinauf")
		check(await farthest_alone(LEVEL, 2, kind, 10) > -44.0, "nicht an der Schokolade vorbei")
		check(await farthest_alone(LEVEL, 5, kind, 10) > -96.0, "nicht am Tablett vorbei")
