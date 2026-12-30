extends Stage

const K := Reaction.Kind
const S := Reaction.State
const HEAT := Reaction.Power.HEAT
const COLD := Reaction.Power.COLD


func test_glass_breaks_only_with_both_in_time() -> void:
	var r := Reaction.new(K.GLASS)
	r.apply(HEAT)
	check(not r.apply(HEAT), "zweimal heiß reicht nicht")
	r.tick(3.1)
	check_eq(r.state, S.GLASS, "nach 3 s wieder kalt")
	r.apply(COLD)
	r.tick(2.5)
	r.apply(HEAT)
	check_eq(r.state, S.BROKEN, "gesprungen")
	r.tick(100.0)
	check_eq(r.state, S.BROKEN, "bleibt kaputt")


func test_soft_butter_melts_again() -> void:
	var r := Reaction.new(K.BUTTER)
	r.remelt_time = 6.0
	r.tick(100.0)
	check_eq(r.state, S.SOLID, "am Anfang bleibt sie fest")
	r.apply(HEAT)
	r.apply(COLD)
	r.tick(5.0)
	check(r.state == S.SOLID and r.warning(), "Vorwarnung")
	r.tick(1.1)
	check_eq(r.state, S.MELTED)


func corn_scene() -> Array:
	block(Vector3(40, 1, 40), Vector3.ZERO)
	var corn := Corn.new()
	corn.position = Vector3(5, 0, 0)
	add_child(corn)
	var f := player(Player.Kind.FUNKE, Vector3(0, 0, 0))
	var e := player(Player.Kind.EIS, Vector3(5, 0, 1))
	await frames(5)
	return [corn, f, e]


func test_only_ice_cube_carries_corn() -> void:
	var all := await corn_scene()
	var corn: Corn = all[0]
	var f: Player = all[1]
	var e: Player = all[2]
	f.place(Vector3(5, 0, -1))
	press(f, JOY_BUTTON_X)
	await frames(3)
	check(corn.carrier == null, "Funke nicht")
	press(e, JOY_BUTTON_X)
	await frames(3)
	check_eq(corn.carrier, e, "Eiswürfel")
	e.place(Vector3(-3, 0, 0))
	await frames(3)
	press(e, JOY_BUTTON_X, false)
	press(e, JOY_BUTTON_X)
	await frames(3)
	check(corn.carrier == null and corn.position.distance_to(Vector3(-3, 0, 0)) < 0.2, "abgelegt %s" % corn.position)


func test_corn_launches_both_and_comes_back() -> void:
	var all := await corn_scene()
	var corn: Corn = all[0]
	all[1].place(Vector3(4, 0, 0))
	await frames(5)
	corn.reaction.apply(HEAT)
	var top := [0.0, 0.0]
	for i in 60:
		await frames(1)
		top[0] = maxf(top[0], all[1].position.y)
		top[1] = maxf(top[1], all[2].position.y)
	check(top[0] > 4.0 and top[1] > 4.0, "beide fliegen: %s" % [top])
	await frames(120)
	check_eq(corn.reaction.state, S.RAW, "neues Korn")
	check(corn.position.distance_to(Vector3(5, 0, 0)) < 0.1, "am Anfang")


func test_heavy_needs_two() -> void:
	block(Vector3(40, 1, 40), Vector3.ZERO)
	var heavy := Heavy.new()
	heavy.size = Vector3(2, 1.6, 2)
	heavy.position = Vector3(0, 1.6, 0)
	heavy.travel = Vector3(0, 0, -4)
	add_child(heavy)
	var f := player(Player.Kind.FUNKE, Vector3(-0.6, 0, 1.6))
	var e := player(Player.Kind.EIS, Vector3(0.6, 0, 1.6))
	await frames(5)
	press(f, JOY_BUTTON_X)
	steer(f, Vector2(0, -1))
	await frames(60)
	check_near(heavy.position.z, 0.0, 0.01, "einer allein nicht")
	press(e, JOY_BUTTON_X)
	steer(e, Vector2(0, -1))
	await frames(200)
	check_near(heavy.position.z, -4.0, 0.01, "zusammen")
	check(f.position.z < -2.0 and e.position.z < -2.0, "beide laufen mit")
	heavy.reset()
	check_near(heavy.position.z, 0.0, 0.01, "zurückgesetzt")


func test_handle_needs_two() -> void:
	block(Vector3(20, 1, 20), Vector3.ZERO)
	var handle := Handle.new()
	add_child(handle)
	var f := player(Player.Kind.FUNKE, Vector3(-1, 0, 0))
	var e := player(Player.Kind.EIS, Vector3(1, 0, 0))
	await frames(5)
	press(f, JOY_BUTTON_X)
	await frames(100)
	check(not handle.is_pulled, "einer allein nicht")
	press(e, JOY_BUTTON_X)
	await frames(80)
	check(handle.is_pulled, "zusammen")


func test_melted_cheese_becomes_step() -> void:
	block(Vector3(20, 1, 20), Vector3.ZERO)
	var c := Thing.new()
	c.kind = K.BUTTER
	c.cheese = true
	c.size = Vector3(2, 3, 2)
	c.flow_size = Vector3(3, 1.6, 2)
	c.flow_offset = Vector3(3, 1.6, 0)
	add_child(c)
	var e := player(Player.Kind.EIS, Vector3(3, 0, 1.8))
	c.reaction.apply(HEAT)
	await frames(5)
	e.facing = Vector3.FORWARD
	press(e, JOY_BUTTON_A)
	await frames(40)
	check_eq(c.reaction.state, S.SOLID, "vom Boden aus erreichbar")
	e.place(Vector3(3, 1.7, 0))
	await frames(20)
	check_near(e.position.y, 1.6, 0.05, "Stufe trägt")
