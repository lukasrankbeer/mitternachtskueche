extends TestCase


func press(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func scene_is(path: String) -> bool:
	await frames(8)
	return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == path


## Mit echten Tasten: neues Spiel, beide machen mit, der erste Abschnitt startet.
func test_new_game_with_keyboard() -> void:
	Settings.use_file("user://test_menu.cfg")
	Game.to_title()
	check(await scene_is("res://scenes/title.tscn"), "Hauptmenü")
	await press(KEY_SPACE)
	check(await scene_is("res://scenes/start_screen.tscn"), "Figurenwahl")
	await press(KEY_SPACE)
	await press(KEY_SLASH)
	await press(KEY_SLASH)
	check(await scene_is("res://scenes/start_screen.tscn"), "doppelter Druck startet nicht")
	await frames(30)
	await press(KEY_SPACE)
	check(await scene_is("res://scenes/levels/zuckerdose.tscn"), "Abschnitt 1")
	check_eq(Game.saved_level(), 0)
	check(Game.has_save(), "gespeichert")


func test_every_level_leads_to_the_next() -> void:
	Settings.use_file("user://test_menu.cfg")
	Lobby.reset()
	Game.current = 0
	Game.start()
	for i in Game.LEVELS.size():
		check(await scene_is("res://scenes/levels/%s.tscn" % Game.LEVELS[i]), "Abschnitt %d" % (i + 1))
		check_eq(Game.saved_level(), i, "Spielstand")
		Game.level_done()
	check(await scene_is("res://scenes/ending.tscn"), "Abspann")
	check_eq(Game.unlocked(), Game.LEVELS.size() - 1, "alles offen")
	await frames(200)
	await press(KEY_SPACE)
	check(await scene_is("res://scenes/title.tscn"), "zurück im Hauptmenü")


func test_keys_can_be_changed_and_swap() -> void:
	Settings.use_file("user://test_menu.cfg")
	PlayerInput.set_key(1, &"power", KEY_E)
	check_eq(PlayerInput.key_for(1, &"power"), KEY_E)
	PlayerInput.set_key(1, &"power", KEY_SPACE)
	check_eq(PlayerInput.key_for(1, &"power"), KEY_SPACE)
	check_eq(PlayerInput.key_for(1, &"jump"), KEY_E, "getauscht statt doppelt")
	PlayerInput.set_key(1, &"call", KEY_PERIOD)
	check_eq(PlayerInput.key_for(2, &"power"), KEY_R, "auch zwischen den Personen")
	var input := PlayerInput.keyboard(1)
	var e := InputEventKey.new()
	e.physical_keycode = KEY_E
	e.pressed = true
	input.feed(e)
	check(input.take_pressed(&"jump"), "neue Taste wirkt")
	PlayerInput.reset_keys()
	check_eq(PlayerInput.key_for(2, &"power"), KEY_PERIOD)
	check_eq(PlayerInput.key_for(1, &"jump"), KEY_SPACE)


func test_save_survives_restart() -> void:
	Settings.use_file("user://test_menu.cfg")
	Settings.store("spiel", "aktuell", 3)
	Settings.set_volume("Musik", 0.3)
	Settings._file = null
	check_eq(Game.saved_level(), 3)
	check_near(Settings.volume("Musik"), 0.3, 0.001)
