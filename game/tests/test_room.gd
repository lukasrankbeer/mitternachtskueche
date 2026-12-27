extends TestCase

const FUNKE := 0
const EIS := 1

var room: TestRoom


func open_room() -> void:
	Lobby.reset()
	Lobby.join(PlayerInput.joypad(0))
	Lobby.join(PlayerInput.joypad(1))
	room = load("res://scenes/test_room.tscn").instantiate()
	add_child(room)
	await frames(5)


func person(kind: int) -> Player:
	return room.session.players[kind]


func steer_to(kind: int, x: float, z: float) -> bool:
	var p := person(kind)
	var way := Vector2(x - p.position.x, z - p.position.z)
	var near := way.length() < 0.25
	var dir := Vector2.ZERO if near else way.normalized() * clampf(way.length(), 0.3, 1.0)
	var stick := Vector3(dir.x, 0, dir.y).rotated(Vector3.UP, -Player.VIEW_YAW)
	for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var e := InputEventJoypadMotion.new()
		e.device = p.input.device
		e.axis = axis
		e.axis_value = stick.x if axis == JOY_AXIS_LEFT_X else stick.z
		p.input.feed(e)
	return near


func button(kind: int, which: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = person(kind).input.device
	e.button_index = which
	e.pressed = down
	person(kind).input.feed(e)


## Lenkt Figuren zu Zielen {Figur: Vector2(x, z)}. Falsch, wenn es zu lange dauert.
func go(goals: Dictionary, seconds := 12.0) -> bool:
	for i in int(seconds * 60):
		var there := true
		for kind: int in goals:
			there = steer_to(kind, goals[kind].x, goals[kind].y) and there
		if there:
			return true
		await frames(1)
	return false


func use_power(kind: int, thing: Thing, wanted: Reaction.State) -> bool:
	person(kind).facing = Vector3.FORWARD
	button(kind, JOY_BUTTON_B, true)
	for i in 60:
		await frames(1)
		if thing.reaction.state == wanted:
			break
	button(kind, JOY_BUTTON_B, false)
	return thing.reaction.state == wanted


func start_at(checkpoint: int) -> void:
	room.go_to_checkpoint(checkpoint)
	await frames(10)


func solve_1() -> void:
	check(await go({EIS: Vector2(1, -5.2), FUNKE: Vector2(-1, -4)}), "zur Pfütze")
	check(await use_power(EIS, room.puddle, Reaction.State.ICE), "Pfütze gefriert")
	check(await go({EIS: Vector2(1, -16.5), FUNKE: Vector2(-1, -18.2)}), "über das Eis")
	check(await use_power(FUNKE, room.hot_plate, Reaction.State.COOLED), "Platte kühlt ab")
	check(await go({EIS: Vector2(1, -30), FUNKE: Vector2(-1, -30)}), "über die Platte")


func test_puzzle_1_solvable() -> void:
	await open_room()
	await solve_1()
	await frames(5)
	check_eq(room.checkpoint, 1, "Kontrollpunkt")


## Funke hebt Eiswürfel mit Dampf, Eiswürfel hebt Funke mit den Stufen.
func test_puzzle_2_solvable() -> void:
	await open_room()
	await start_at(1)
	check(not room.door.is_open, "Tür zu")
	check(await go({FUNKE: Vector2(-1, -33.2), EIS: Vector2(-1, -35.5)}), "zum Becken")
	check(await use_power(FUNKE, room.steam_pool, Reaction.State.STEAM), "Dampf")
	check(await go({EIS: Vector2(0, -39)}), "Eiswürfel hinauf und auf die Platte")
	await frames(90)
	check(await go({FUNKE: Vector2(2, -33.5)}), "vor die Stufen")
	check(await go({FUNKE: Vector2(2, -38)}), "Funke über die Stufen hinauf")
	check(person(FUNKE).position.y > 2.9, "Funke ist oben")
	check(await go({FUNKE: Vector2(-2, -41), EIS: Vector2(2, -41)}), "auf beide Platten")
	await frames(30)
	check(room.door.is_open, "Tür offen")
	check(await go({FUNKE: Vector2(-1, -47.5), EIS: Vector2(1, -47.5)}), "durch die Tür")
	check_eq(room.checkpoint, 2, "Kontrollpunkt")


func test_steps_need_someone_on_plate() -> void:
	await open_room()
	await start_at(1)
	var steps := room.get_node("World/Steps").get_children()
	check_eq(steps.size(), 2, "zwei Stufen")
	for step: Node3D in steps:
		check(step.position.y < 0.0, "unten")
	person(EIS).place(Vector3(0, 3.05, -39))
	await frames(120)
	check_near(steps[0].position.y, 1.0, 0.01, "erste Stufe")
	check_near(steps[1].position.y, 2.0, 0.01, "zweite Stufe")
	person(EIS).place(Vector3(0, 0.05, -31))
	await frames(120)
	check(steps[1].position.y < 0.0, "wieder unten")


func test_step_lifts_whoever_stands_there() -> void:
	await open_room()
	await start_at(1)
	person(FUNKE).place(Vector3(2, 0.05, -35.1))
	person(EIS).place(Vector3(0, 3.05, -39))
	await frames(120)
	check_near(person(FUNKE).position.y, 1.0, 0.1, "steht auf der Stufe")


func test_tips_say_who_helps_whom() -> void:
	Lobby.reset()
	Lobby.join(PlayerInput.keyboard(1))
	Lobby.join(PlayerInput.keyboard(2))
	room = load("res://scenes/test_room.tscn").instantiate()
	add_child(room)
	await frames(10)
	check("Eiswürfel" in tip(FUNKE), "Funke erfährt, wer hilft: " + tip(FUNKE))
	check("Punkt-Taste" in tip(EIS), "Eiswürfel sieht die eigene Taste: " + tip(EIS))
	await start_at(1)
	check("Taste F" in tip(FUNKE), "Funke macht Dampf: " + tip(FUNKE))
	check("Funke" in tip(EIS), "Eiswürfel braucht Funke: " + tip(EIS))
	person(EIS).place(Vector3(-2, 3.05, -38))
	await frames(5)
	check("Platte" in tip(EIS) and "Funke" in tip(EIS), "hilft zurück: " + tip(EIS))
	await start_at(0)
	person(EIS).place(Vector3(0, 0.05, -20))
	await frames(200)
	check("Eiswürfel" in tip(FUNKE) and "Taste F" in tip(FUNKE), "Rettung: " + tip(FUNKE))
	check("Taste M" in tip(EIS), "Rufen: " + tip(EIS))


func tip(kind: int) -> String:
	return Tips.for_player(room, person(kind))


func test_always_a_tip_on_the_way() -> void:
	await open_room()
	for z in range(-1, -62, -4):
		for kind: int in [FUNKE, EIS]:
			var y := 0.05 if z > -37 else 3.05
			person(kind).position = Vector3(0, y, z)
			check(tip(kind) != "", "Hinweis für %s bei z=%s" % [kind, z])


func test_puzzle_3_solvable() -> void:
	await open_room()
	await start_at(2)
	var seen := [0]
	room.finished.connect(func() -> void: seen[0] += 1)
	check(await go({FUNKE: Vector2(0, -48.2), EIS: Vector2(2, -48)}), "zur Butter")
	check(await use_power(FUNKE, room.butter, Reaction.State.MELTED), "schmilzt")
	check(await go({EIS: Vector2(1, -50.2)}), "zur Kante")
	check(await use_power(EIS, room.butter, Reaction.State.SOLID), "wird fest")
	check(await go({FUNKE: Vector2(-1, -61), EIS: Vector2(1, -61)}), "über die Brücke")
	await frames(10)
	check_eq(seen[0], 1, "geschafft")


## Läuft und springt stur geradeaus und setzt dabei dauernd die eigene Kraft ein.
func force_ahead(kind: int, seconds: float) -> float:
	var farthest := 0.0
	for i in int(seconds * 60):
		steer_to(kind, 0.0 if i % 600 < 300 else 2.0, -200)
		if i % 45 == 0:
			button(kind, JOY_BUTTON_A, true)
			button(kind, JOY_BUTTON_A, false)
		button(kind, JOY_BUTTON_B, i % 40 < 30)
		await frames(1)
		if person(kind).is_on_floor() and not person(kind).fallen:
			farthest = minf(farthest, person(kind).position.z)
	return farthest


func test_no_puzzle_solvable_alone() -> void:
	await open_room()
	unleash()
	check(await force_ahead(FUNKE, 25) > -15.0, "Funke kommt ohne Eis nicht über die Pfütze")
	await open_room_again(0)
	check(await force_ahead(EIS, 25) > -28.0, "Eiswürfel kommt ohne Funke nicht über die Platte")
	for kind: int in [FUNKE, EIS]:
		await open_room_again(1)
		await force_ahead(kind, 15)
		check(person(kind).position.y < 2.5, "%s kommt allein nicht hinauf" % kind)
		check(not room.door.is_open, "Tür bleibt für %s allein zu" % kind)
		await open_room_again(2)
		check(await force_ahead(kind, 15) > -57.0, "%s kommt allein nicht über die Lücke" % kind)


func open_room_again(checkpoint: int) -> void:
	room.queue_free()
	await frames(3)
	await open_room()
	unleash()
	await start_at(checkpoint)


## Ohne die Grenze am Bildrand, sonst hielte sie die Figur auf und nicht das Rätsel.
func unleash() -> void:
	for p in room.session.players:
		p.move_filter = Callable()


func test_swap_keeps_solvable() -> void:
	await open_room()
	var first := person(FUNKE).input
	room.session.swap_kinds()
	check_eq(person(EIS).input, first, "getauscht")
	await solve_1()


func test_door_needs_both_at_once() -> void:
	await open_room()
	await start_at(1)
	person(FUNKE).place(Vector3(-2, 3.05, -41))
	await frames(20)
	check(not room.door.is_open, "einer reicht nicht")
	person(EIS).place(Vector3(2, 3.05, -41))
	await frames(20)
	check(room.door.is_open, "beide zusammen")


func test_no_duplicate_kinds() -> void:
	Lobby.reset()
	var a := PlayerInput.keyboard(1)
	var b := PlayerInput.keyboard(2)
	Lobby.join(a)
	Lobby.toggle_kind(a)
	check_eq(Lobby.kind_of(a), Player.Kind.EIS, "wählt Eiswürfel")
	Lobby.join(b)
	check_eq(Lobby.kind_of(b), Player.Kind.FUNKE, "bekommt die freie Figur")
	Lobby.toggle_kind(b)
	check(Lobby.kind_of(a) != Lobby.kind_of(b), "Tausch statt Doppelung")
	Lobby.join(a)
	Lobby.join(PlayerInput.keyboard(1))
	check_eq(Lobby.size(), 2, "höchstens zwei, niemand doppelt")


func test_pause_on_disconnect() -> void:
	await open_room()
	steer_to(FUNKE, 0, -200)
	await frames(10)
	Input.joy_connection_changed.emit(person(FUNKE).input.device, false)
	await get_tree().process_frame
	check(get_tree().paused, "Pause")
	check(room.pause_menu.visible, "Menü sichtbar")
	check_eq(person(FUNKE).input.move(), Vector2.ZERO, "läuft nicht weiter")
	get_tree().paused = false


func test_pause_menu_with_controller() -> void:
	await open_room()
	button(FUNKE, JOY_BUTTON_START, true)
	await get_tree().process_frame
	await get_tree().process_frame
	check(get_tree().paused and room.pause_menu.visible, "Pause")
	room.pause_menu.choose(&"swap")
	check(not get_tree().paused, "geht weiter")
	check_eq(person(EIS).input.device, 0, "getauscht")
	button(EIS, JOY_BUTTON_START, false)
	button(EIS, JOY_BUTTON_START, true)
	await get_tree().process_frame
	await get_tree().process_frame
	check(get_tree().paused, "wieder Pause")
	room.pause_menu.choose(&"resume")
	check(not get_tree().paused and not room.pause_menu.visible, "weiter")


func pad(device: int, which: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = device
		e.button_index = which
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


## Über das echte Input-System, nicht über choose().
func test_pause_menu_confirm_with_own_buttons() -> void:
	await open_room()
	await pad(0, JOY_BUTTON_START)
	check(get_tree().paused, "Pause")
	await pad(1, JOY_BUTTON_DPAD_DOWN)
	await pad(1, JOY_BUTTON_A)
	check(not get_tree().paused, "A bestätigt")
	check_eq(person(EIS).input.device, 0, "Figuren getauscht")
	check(person(FUNKE).is_on_floor() and person(EIS).is_on_floor(), "niemand springt dabei")
	await pad(0, JOY_BUTTON_START)
	await key(KEY_S)
	await key(KEY_SLASH)
	check(not get_tree().paused, "Taste - bestätigt")
	check_eq(person(EIS).input.device, 1, "mit S gewählt, zurückgetauscht")
	get_tree().paused = false


func test_controller_returns_with_new_number() -> void:
	await open_room()
	Input.joy_connection_changed.emit(1, false)
	Input.joy_connection_changed.emit(5, true)
	check_eq(person(EIS).input.device, 5, "neue Nummer übernommen")
	check_eq(person(FUNKE).input.device, 0, "der andere bleibt")
	Input.joy_connection_changed.emit(6, true)
	check_eq(person(EIS).input.device, 5, "ein drittes Gerät stört nicht")
	get_tree().paused = false


## Eiswürfel läuft voraus auf die Platte, Funke steht noch vor dem Wasser.
func test_unreachable_partner_comes_back() -> void:
	await open_room()
	person(EIS).place(Vector3(0, 0.05, -20))
	await frames(4 * 60)
	check(person(EIS).danger.helpless, "hilflos")
	await frames(7 * 60)
	check(person(EIS).danger.helpless, "Zeit zum Retten bleibt")
	await frames(3 * 60)
	check(person(EIS).can_act, "wieder dabei")
	check(person(EIS).position.distance_to(person(FUNKE).position) < 2.0, "neben Funke")


func test_helpless_can_call() -> void:
	await open_room()
	person(EIS).place(Vector3(0, 0.05, -20))
	await frames(4 * 60)
	var bubble := person(EIS).get_node_or_null("Figure/Ruf") as Label3D
	check(bubble != null and not bubble.visible, "noch still")
	button(EIS, JOY_BUTTON_Y, true)
	await frames(5)
	check(bubble != null and bubble.visible, "ruft")
	await frames(120)
	check(bubble != null and not bubble.visible, "wieder still")
