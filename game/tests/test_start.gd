extends TestCase


func tap(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


## Der ganze Weg mit echter Tastatur: mitmachen, Figur tauschen, starten, laufen, Pause.
func test_from_start_screen_into_room() -> void:
	Game.choose_figures(Game.PRACTICE)
	await frames(5)
	await tap(KEY_SPACE)
	check_eq(Lobby.size(), 1, "Person 1 macht mit")
	await tap(KEY_D)
	await tap(KEY_SLASH)
	check_eq(Lobby.size(), 2, "Person 2 macht mit")
	await frames(30)
	await tap(KEY_SPACE)
	await frames(10)
	var room := get_tree().current_scene as TestRoom
	check(room != null, "Raum offen")
	if room == null:
		return
	var eis := room.session.players[1]
	check(eis.input.same_source(PlayerInput.keyboard(1)), "Person 1 spielt Eiswürfel")
	var before := eis.position
	var e := InputEventKey.new()
	e.physical_keycode = KEY_W
	e.pressed = true
	Input.parse_input_event(e)
	await frames(20)
	check(eis.position.distance_to(before) > 0.8, "läuft mit W")
	await tap(KEY_ESCAPE)
	check(get_tree().paused, "Esc macht Pause, genau einmal")
	before = eis.position
	await tap(KEY_ESCAPE)
	check(not get_tree().paused, "Esc geht weiter")
	await frames(20)
	check(eis.position.distance_to(before) > 0.8, "gehaltenes W wirkt nach der Pause weiter")
	room.queue_free()


func test_lost_controller_frees_its_place() -> void:
	Lobby.reset()
	var screen: Node = load("res://scenes/start_screen.tscn").instantiate()
	add_child(screen)
	Input.joy_connection_changed.emit(0, true)
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = 0
		e.button_index = JOY_BUTTON_A
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame
	check_eq(Lobby.size(), 1, "Controller macht mit")
	await tap(KEY_SPACE)
	check_eq(Lobby.size(), 2, "Tastatur macht mit")
	var keyboard := PlayerInput.keyboard(1)
	Input.joy_connection_changed.emit(0, false)
	check_eq(Lobby.size(), 1, "Platz wieder frei")
	var rest := Lobby.input_for(Player.Kind.EIS)
	check(rest != null and rest.same_source(keyboard), "der andere behält seine Figur")
	await tap(KEY_SLASH)
	check_eq(Lobby.size(), 2, "jemand anderes kann mitmachen")
	screen.queue_free()
