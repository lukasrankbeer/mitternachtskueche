extends Stage

const K := Reaction.Kind
const S := Reaction.State


func thing(kind: Reaction.Kind, at: Vector3) -> Thing:
	var t := Thing.new()
	t.kind = kind
	t.size = Vector3(2, 0.4, 2)
	t.position = at
	add_child(t)
	return t


func ready_player(kind := Player.Kind.EIS) -> Player:
	block(Vector3(30, 1, 30), Vector3(0, -0.4, 0))
	block(Vector3(1, 0.4, 1), Vector3.ZERO)
	var p := player(kind, Vector3.ZERO)
	p.facing = Vector3.RIGHT
	await frames(5)
	return p


func test_hits_in_front_only() -> void:
	var p: Player = await ready_player()
	var front := thing(K.WATER, Vector3(2, 0, 0))
	var back := thing(K.WATER, Vector3(-2, 0, 0))
	press(p, JOY_BUTTON_B)
	await frames(40)
	check_eq(front.reaction.state, S.ICE, "vorn")
	check_eq(back.reaction.state, S.WATER, "hinten")


func test_nothing_beyond_range() -> void:
	var p: Player = await ready_player()
	var far := thing(K.WATER, Vector3(3.0, 0, 0))
	press(p, JOY_BUTTON_B)
	await frames(40)
	check_eq(p.power.target, null, "Ziel")
	check_eq(far.reaction.state, S.WATER)


func test_release_resets() -> void:
	var p: Player = await ready_player()
	var front := thing(K.WATER, Vector3(2, 0, 0))
	press(p, JOY_BUTTON_B)
	await frames(18)
	press(p, JOY_BUTTON_B, false)
	await frames(2)
	press(p, JOY_BUTTON_B)
	await frames(18)
	check_eq(front.reaction.state, S.WATER)
	await frames(12)
	check_eq(front.reaction.state, S.ICE, "nach 0,4 s am Stück")


func test_only_useful_targets() -> void:
	var p: Player = await ready_player()
	var plate := thing(K.PLATE, Vector3(2, 0, 0))
	await frames(5)
	check_eq(p.power.target, null, "Eiswürfel kann Platte nicht kühlen")
	check(not plate.highlighted(), "kein Rand")
	p.kind = Player.Kind.FUNKE
	await frames(5)
	check_eq(p.power.target, plate, "Funke schon")
	check(plate.highlighted(), "Rand")


func test_does_not_affect_partner() -> void:
	var p: Player = await ready_player()
	var other := player(Player.Kind.FUNKE, Vector3(0.4, 0, 0))
	press(p, JOY_BUTTON_B)
	await frames(60)
	check(other.can_act, "Partner bleibt handlungsfähig")
	check_near(other.velocity.length(), 0.0, 0.5, "Partner wird nicht bewegt")


func test_no_power_while_in_danger() -> void:
	block(Vector3(30, 1, 30), Vector3(0, -0.4, 0))
	var water := thing(K.WATER, Vector3.ZERO)
	var p := player(Player.Kind.FUNKE, Vector3(0, -0.4, 0))
	press(p, JOY_BUTTON_B)
	await frames(60)
	check_eq(water.reaction.state, S.WATER, "nasser Funke macht keinen Dampf")
