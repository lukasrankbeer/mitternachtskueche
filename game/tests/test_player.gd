extends Stage


func floor_and_player(at := Vector3.ZERO, kind := Player.Kind.FUNKE) -> Player:
	block(Vector3(40, 1, 40), Vector3.ZERO)
	var p := player(kind, at)
	await frames(10)
	return p


func test_same_speed_both_kinds() -> void:
	var a: Player = await floor_and_player(Vector3(0, 0, 0))
	var b := player(Player.Kind.EIS, Vector3(0, 0, 3))
	await frames(10)
	var start_a := a.position.x
	var start_b := b.position.x
	steer(a, Vector2(1, 0))
	steer(b, Vector2(1, 0))
	await frames(60)
	check_near(a.position.x - start_a, b.position.x - start_b, 0.05, "Weg")
	check_near(a.position.x - start_a, 4.8, 0.3, "Tempo 5")


func test_stick_up_is_into_the_picture() -> void:
	var p: Player = await floor_and_player()
	var e := InputEventJoypadMotion.new()
	e.device = 0
	e.axis = JOY_AXIS_LEFT_Y
	e.axis_value = -1.0
	p.input.feed(e)
	await frames(30)
	check(absf(p.position.x) < 0.05 and p.position.z < -1.5, "läuft nach hinten: %s" % p.position)


func test_jump_height() -> void:
	var p: Player = await floor_and_player()
	press(p, JOY_BUTTON_B)
	var top := 0.0
	for i in 50:
		await frames(1)
		top = maxf(top, p.position.y)
	check_near(top, 1.2, 0.1)
	check(p.is_on_floor(), "wieder gelandet")


func test_pulls_up_one_unit() -> void:
	var p: Player = await floor_and_player()
	block(Vector3(4, 1, 4), Vector3(4, 1.0, 0))
	steer(p, Vector2(1, 0))
	await frames(75)
	steer(p, Vector2.ZERO)
	await frames(10)
	check_near(p.position.y, 1.0, 0.05, "Höhe")


func test_does_not_pull_up_higher() -> void:
	var p: Player = await floor_and_player()
	block(Vector3(4, 1.5, 4), Vector3(4, 1.5, 0))
	steer(p, Vector2(1, 0))
	await frames(75)
	check_near(p.position.y, 0.0, 0.05, "Höhe")


func test_does_not_pull_up_without_room() -> void:
	var p: Player = await floor_and_player()
	block(Vector3(4, 1, 4), Vector3(4, 1.0, 0))
	block(Vector3(4, 1, 4), Vector3(4, 2.5, 0))
	steer(p, Vector2(1, 0))
	await frames(75)
	check_near(p.position.y, 0.0, 0.05, "Höhe")


func test_shadow_below_in_air() -> void:
	var p: Player = await floor_and_player()
	press(p, JOY_BUTTON_B)
	await frames(18)
	check(p.position.y > 0.8, "ist in der Luft")
	check_near(p.shadow.global_position.y, 0.0, 0.05, "Schatten am Boden")


func test_no_move_when_cannot_act() -> void:
	var p: Player = await floor_and_player()
	p.can_act = false
	steer(p, Vector2(1, 0))
	press(p, JOY_BUTTON_B)
	await frames(30)
	check_near(p.position.length(), 0.0, 0.05, "bleibt stehen")
