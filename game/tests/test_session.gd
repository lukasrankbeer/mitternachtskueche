extends "res://tests/test_danger.gd"


func test_both_helpless_restart() -> void:
	await scene(K.WATER)
	var plate := Thing.new()
	plate.kind = K.PLATE
	plate.size = Vector3(3, 0.4, 3)
	plate.position = Vector3(-4, 0, 3)
	add_child(plate)
	var butter := Thing.new()
	butter.kind = K.BUTTER
	butter.position = Vector3(40, 0, 0)
	add_child(butter)
	butter.reaction.apply(Reaction.Power.HEAT)
	var seen := [0]
	session.restarted.connect(func() -> void: seen[0] += 1)
	funke.place(Vector3(4, -0.3, 0))
	eis.place(Vector3(-4, 0.05, 3))
	await frames(200)
	check_eq(seen[0], 1, "ein Neustart")
	for p: Player in [funke, eis]:
		check(p.can_act and not p.danger.helpless, "wieder da")
		check(p.position.distance_to(Vector3(-4, 0, 0)) < 1.5, "am Kontrollpunkt: %s" % p.position)
	check_eq(butter.reaction.state, S.SOLID, "Dinge zurückgesetzt")


func test_fall_returns_beside_partner() -> void:
	await scene(K.PLATE)
	await frames(10)
	funke.place(Vector3(0, -6, 30))
	await frames(100)
	check(not funke.can_act, "nach 1,7 s noch weg")
	await frames(40)
	check(funke.can_act, "zurück")
	check(funke.position.distance_to(eis.position) < 1.6, "neben dem Partner: %s" % funke.position)
	check(funke.is_on_floor(), "auf festem Boden")


func test_fall_while_partner_in_air() -> void:
	await scene(K.PLATE)
	await frames(10)
	funke.place(Vector3(0, -6, 30))
	await frames(100)
	eis.place(Vector3(0, 0, 40))
	await frames(25)
	check(funke.position.z < 5.0, "nicht über dem Abgrund: %s" % funke.position)


func test_both_fall_restart() -> void:
	await scene(K.PLATE)
	funke.place(Vector3(0, -6, 30))
	eis.place(Vector3(0, -6, 30))
	await frames(30)
	for p: Player in [funke, eis]:
		check(p.can_act and p.visible, "wieder da")
		check(p.position.distance_to(Vector3(-4, 0, 0)) < 1.5, "am Kontrollpunkt")


func test_fallen_can_rescue_helpless() -> void:
	await scene(K.PLATE)
	await wade_until_helpless(eis)
	funke.place(Vector3(0, -6, 30))
	await frames(140)
	check(funke.can_act and eis.danger.helpless, "kein Neustart, Rettung bleibt möglich")


func test_swap_kinds() -> void:
	await scene(K.PLATE)
	var before := funke.input
	session.swap_kinds()
	check_eq(eis.input, before, "Person 1 spielt jetzt Eiswürfel")
	check(funke.input != before, "und Person 2 Funke")


func test_jump_pressed_while_falling_is_forgotten() -> void:
	var input := PlayerInput.joypad(0)
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = JOY_BUTTON_A
	e.pressed = true
	input.feed(e)
	input.forget_presses()
	check(not input.take_pressed(&"jump"), "vergessen")
