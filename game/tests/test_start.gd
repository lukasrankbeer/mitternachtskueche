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
	get_tree().change_scene_to_file("res://scenes/start_screen.tscn")
	await frames(5)
	await tap(KEY_SPACE)
	check_eq(Lobby.size(), 1, "Person 1 macht mit")
	await tap(KEY_D)
	await tap(KEY_SLASH)
	check_eq(Lobby.size(), 2, "Person 2 macht mit")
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
	await tap(KEY_ESCAPE)
	check(not get_tree().paused, "Esc geht weiter")
	room.queue_free()
