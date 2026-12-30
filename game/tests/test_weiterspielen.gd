extends ResumeCase


func test_point_is_saved_and_cleared() -> void:
	Settings.use_file(file)
	Game.choose_figures(0)
	await frames(5)
	Lobby.reset()
	Game.start()
	await frames(10)
	var room := get_tree().current_scene as Level
	for p in room.session.players:
		p.move_filter = Callable()
		p.place(room.world(Vector3(p.kind, 2.1, -13)))
	await frames(30)
	check_eq(Game.saved_point(), 1, "erreicht und gespeichert")
	room._on_menu_chosen(&"restart")
	check_eq(Game.saved_point(), 0, "Abschnitt neu starten")
	Game.store_point(2)
	Game.level_done()
	await frames(10)
	check_eq(Game.saved_level(), 1, "nächster Abschnitt")
	check_eq(Game.saved_point(), 0, "von vorn")
	check_eq((get_tree().current_scene as Level).checkpoint, 0, "beginnt vorn")
	Game.choose_figures(Game.PRACTICE)
	Game.start()
	Game.store_point(2)
	check_eq(Game.saved_point(), 0, "Übungsraum speichert nicht")
	await frames(5)
	Game.current = 0


func test_zuckerdose() -> void:
	await finish_from_every_point(0)


func test_glas() -> void:
	await finish_from_every_point(1)


func test_butterdose() -> void:
	await finish_from_every_point(2)
