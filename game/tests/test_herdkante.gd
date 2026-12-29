extends LevelCase

const LEVEL := "levels/herdkante"


func test_playable_from_start_to_goal() -> void:
	await open_level(LEVEL)
	await play_from(0)


## Spielt ab diesem Kontrollpunkt bis ins Ziel.
func play_from(point: int) -> void:
	var pools: Array[Node] = room.get_node("World/Pools").get_children()
	var burners: Array[Node] = room.get_node("World/Burners").get_children()
	var glasses: Array[Node] = room.get_node("World/Glasses").get_children()
	if point <= 0:
		check(await go({EIS: Vector2(1, -9.2), FUNKE: Vector2(-1, -8)}), "los")
		check(room.front.running, "Hitze kommt")
		check(await use_power(EIS, pools[0], S.ICE), "Pfütze 1")
		check(await go({EIS: Vector2(1, -21), FUNKE: Vector2(-1, -22.2)}), "hinüber")
		check(await solve(room.get_node("%Doppelregler1")), "Regler")
		check(await go({EIS: Vector2(1, -35.8), FUNKE: Vector2(-1, -35.8)}), "ans Glas")
		check(await use_power(FUNKE, glasses[0], S.WARM), "heiß")
		check(await use_power(EIS, glasses[0], S.BROKEN), "springt")
	if point <= 1:
		check(await go({EIS: Vector2(1, -43), FUNKE: Vector2(-1, -43.2)}), "weiter")
		check_eq(room.checkpoint, 1, "Kontrollpunkt")
		check(await solve(room.get_node("%Teekessel")), "Teekessel")
		check(await go({EIS: Vector2(1, -56.2), FUNKE: Vector2(-1, -55)}), "hinüber")
		check(await use_power(EIS, pools[1], S.ICE), "Pfütze 2")
		check(await go({EIS: Vector2(1, -74.8), FUNKE: Vector2(-1, -74.8)}), "ans letzte Glas")
		check(await use_power(EIS, glasses[1], S.CHILLED), "kalt")
		check(await use_power(FUNKE, glasses[1], S.BROKEN), "springt")
		check(await go({EIS: Vector2(1, -86.5), FUNKE: Vector2(-1, -86.5)}, 20), "zwischen den Gasflammen hindurch")
	await frames(5)
	check_eq(room.checkpoint, 2, "Kontrollpunkt")
	await cross_baths([pools[2], burners[0]])
	check(await solve(room.get_node("%Doppelregler2")), "Regler vertauscht")
	check(await go({EIS: Vector2(1, -126), FUNKE: Vector2(-1, -126)}), "Ziel")
	check(await is_finished(), "geschafft")


func test_front_catches_and_resets() -> void:
	await open_level(LEVEL)
	check(await go({EIS: Vector2(1, -6), FUNKE: Vector2(-1, -6)}), "los")
	check(room.front.running, "läuft")
	await frames(60 * 16)
	check(person(EIS).position.z > -3.0 and person(FUNKE).position.z > -3.0, "beide zurück am Anfang")
	check(not room.front.running, "wartet wieder")


func test_not_alone() -> void:
	for kind: int in [FUNKE, EIS]:
		check(await farthest_alone(LEVEL, 0, kind, 8) > -31.9, "nicht an den Reglern vorbei")
		check(await farthest_alone(LEVEL, 1, kind, 8) > -52.9, "nicht am Kessel vorbei")
	check(await farthest_alone(LEVEL, 2, FUNKE, 9) > -99.0, "Funke bleibt am Wasser")
	check(await farthest_alone(LEVEL, 2, EIS, 12) > -108.0, "Eiswürfel bleibt an der Platte")
