extends TestCase
## Einstellungen, Rückfragen, Ergebnistafel und Übergänge.


func title_page() -> Node:
	Settings.use_file("user://test_politur.cfg")
	Settings.store("spiel", "fassung", 3)
	Game.to_title()
	await frames(8)
	return get_tree().current_scene


func buttons(page: Node) -> Array[Node]:
	return page.find_children("*", "Button", true, false)


func button(page: Node, start: String) -> Button:
	for b: Button in buttons(page):
		if b.text.begins_with(start):
			return b
	return null


func key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await frames(2)


func open_room(title: String, current: int) -> Level:
	Lobby.reset()
	Lobby.join(PlayerInput.joypad(0))
	Lobby.join(PlayerInput.joypad(1))
	Game.current = current
	var room: Level = load("res://scenes/levels/%s.tscn" % title).instantiate()
	add_child(room)
	await frames(5)
	return room


## Gesammeltes darf niemand aus Versehen löschen.
func test_new_game_asks_first() -> void:
	var title := await title_page()
	Settings.store("spiel", "aktuell", 2)
	Settings.store("spiel", "offen", 2)
	Game.store_star(0, 3)
	title.show_main()
	button(title._page, "Neues Spiel").pressed.emit()
	await frames(3)
	check_eq(Game.stars_in(0), 1, "noch nichts gelöscht")
	check(title.get_viewport().gui_get_focus_owner() == button(title._page, "Nein"), "der sichere Knopf ist gewählt")
	button(title._page, "Nein").pressed.emit()
	await frames(3)
	check_eq(Game.stars_in(0), 1, "Zurück ändert nichts")
	button(title._page, "Neues Spiel").pressed.emit()
	await frames(3)
	button(title._page, "Ja").pressed.emit()
	await frames(8)
	check_eq(Game.stars_in(0), 1, "auch bei der Figurenwahl kann man noch zurück")
	Lobby.join(PlayerInput.joypad(0))
	Lobby.join(PlayerInput.joypad(1))
	Game.start()
	await frames(8)
	check_eq(Game.stars_in(0), 0, "erst der Start fängt neu an")


## Mit Pfeiltasten verstellt, bleibt gespeichert, und jeder Knopf hat Text und passt aufs Bild.
func test_settings_pages() -> void:
	var title := await title_page()
	title._show_part(Options.add_help)
	await frames(3)
	var help := button(title._page, "Lösungshinweise")
	check(help.text.contains("normal"), help.text)
	help.grab_focus()
	await key(KEY_RIGHT)
	check(help.text.contains("spät"), help.text)
	await key(KEY_LEFT)
	await key(KEY_LEFT)
	check(help.text.contains("früh"), help.text)
	check(Options.help_factor() < 1.0, "wirkt")
	for fill: Callable in [Options.add_sound, Options.add_help, func(page: MenuPage) -> void: Options.add_picture(page, func() -> void: pass)]:
		title._show_part(fill)
		await frames(3)
		check_fits(title._page)
	title.show_about()
	await frames(3)
	check_fits(title._page)


func check_fits(page: Node) -> void:
	var all := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	for b: Button in buttons(page).filter(func(one: Button) -> bool: return one.is_visible_in_tree()):
		check(b.text != "", "Knopf ohne Text")
		check(all.encloses(b.get_global_rect()), "%s bei %s" % [b.text, b.get_global_rect()])


func test_settings_from_pause() -> void:
	Settings.use_file("user://test_politur.cfg")
	var room := await open_room("zuckerdose", -5)
	room.pause_menu.open()
	check(AudioServer.is_bus_effect_enabled(AudioServer.get_bus_index("Musik"), 0), "Musik klingt gedämpft")
	room.pause_menu.show_options()
	await frames(3)
	check_fits(room.pause_menu)
	check(room.pause_menu._options.is_ancestor_of(room.get_viewport().gui_get_focus_owner()), "mit Tasten erreichbar")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_B
	pad.pressed = true
	Input.parse_input_event(pad)
	await frames(3)
	check(room.pause_menu._options == null and get_tree().paused, "rechte Taste geht zurück in die Pause")
	room.pause_menu.choose(&"resume")
	check(not get_tree().paused, "weiter")
	check(not AudioServer.is_bus_effect_enabled(AudioServer.get_bus_index("Musik"), 0), "Musik wieder klar")
	room.queue_free()


func test_result_board() -> void:
	Settings.use_file("user://test_politur.cfg")
	Lobby.reset()
	Lobby.join(PlayerInput.joypad(0))
	Lobby.join(PlayerInput.joypad(1))
	Game.current = 0
	Game.start()
	await frames(8)
	var room := get_tree().current_scene as Level
	Game.store_time(0, 90.0)
	room.play_time = 60.0
	room._timed = true
	room.stars[0].take()
	room._show_result()
	await frames(3)
	var text := " ".join(room._board.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
	for part: String in ["Geschafft!", "1 von %d" % room.stars.size(), "1:00", "Neue Bestzeit", "Vorher 1:30"]:
		check(text.contains(part), "%s fehlt in: %s" % [part, text])
	check(get_viewport().get_visible_rect().encloses(room._board.get_global_rect()), "passt ins Bild")
	check_eq(Game.best_time(0), 60.0)


func test_shaking_can_be_switched_off() -> void:
	Settings.use_file("user://test_politur.cfg")
	var room := await open_room("zuckerdose", -5)
	Settings.store("anzeige", "wackeln", 0)
	SharedCamera.shake(room, 1.0)
	check_eq(room.camera._shaking, 0.0, "aus")
	Settings.store("anzeige", "wackeln", 2)
	SharedCamera.shake(room, 0.3)
	check(room.camera._shaking > 0.2, "an")
	room.queue_free()


## Auch mit größter Schrift läuft kein Hinweis aus dem Bild.
func test_big_tips_fit() -> void:
	Settings.use_file("user://test_politur.cfg")
	Settings.store("anzeige", "schrift", 2)
	var room := await open_room("glas", -5)
	await frames(10)
	for card: Control in room.find_children("*", "PanelContainer", true, false):
		if card.get_parent() is TipBar:
			check(get_viewport().get_visible_rect().encloses(card.get_global_rect()), "%s" % card.get_global_rect())
	room.queue_free()


## Während die Blende schließt, läuft der alte Abschnitt noch. Er darf nicht noch einmal zählen.
func test_leaving_does_not_count_for_the_next_level() -> void:
	Settings.use_file("user://test_politur.cfg")
	Lobby.reset()
	Lobby.join(PlayerInput.joypad(0))
	Lobby.join(PlayerInput.joypad(1))
	Game.current = 0
	Game.start()
	await frames(8)
	var room := get_tree().current_scene as Level
	for i in 2:
		room.session.players[i].place(room._goal.global_position + Vector3(i * 1.6 - 0.8, 0.1, 0.4))
	for i in 60:
		await frames(1)
		if room.is_done():
			break
	check(room.is_done(), "am Ziel")
	check(Game.best_time(0) > 0.0, "die Zeit zählt hier")
	check(room._is_solved(), "beide stehen noch am Ziel")
	room._leave()
	for i in 5:
		room._physics_process(1.0 / 60.0)
	check_eq(Game.current, 1, "es geht genau einen Abschnitt weiter")
	check_eq(Game.best_time(1), 0.0, "keine Zeit für den nächsten")
	check_eq(Settings.value("wachstum", "%s_abschnitt" % Game.LEVELS[1], 0), 0, "kein Sternenstaub für den nächsten")
	await frames(8)


## Bei Full HD ist weniger Höhe da als auf einem 16:10-Bildschirm.
func test_pause_settings_fit_on_full_hd() -> void:
	Settings.use_file("user://test_politur.cfg")
	var room := await open_room("zuckerdose", -5)
	room.pause_menu.open("Stufe 1:  Fünkchen und Eiswürfel")
	room.pause_menu.show_options()
	await get_tree().process_frame
	await get_tree().process_frame
	var needed: float = room.pause_menu._options.get_combined_minimum_size().y
	check(needed <= 1060.0, "braucht %d von 1080" % needed)
	room.pause_menu.choose(&"resume")


## Wer die Tasten kennt, sieht nur noch den Hinweis. Wer ratlos stehen bleibt, sieht sie wieder.
func test_keys_hide_after_learning() -> void:
	var room := await open_room("popcorn", 0)
	var bar: TipBar = room.find_children("*", "TipBar", true, false)[0]
	var p := room.session.players[0]
	await frames(40)
	check(p.is_on_floor(), "steht")
	check(bar._tops[0].visible, "am Anfang da")
	bar._walked[0] = TipBar.WALKED
	bar._still[0] = 0.0
	bar._show_keys(p, 0.0)
	check(not bar._tops[0].visible, "nach dem Laufen weg")
	bar._still[0] = TipBar.IDLE
	bar._show_keys(p, 0.0)
	check(bar._tops[0].visible, "nach langem Stehen wieder da")
	room.queue_free()
	room = await open_room("zuckerdose", 0)
	bar = room.find_children("*", "TipBar", true, false)[0]
	bar._walked[0] = 99.0
	bar._show_keys(room.session.players[0], 0.0)
	check(bar._tops[0].visible, "im ersten Abschnitt immer da")
	room.queue_free()


## Gleicher Text steht nur einmal da, verschiedener auf zwei Karten.
func test_same_tip_shares_a_card() -> void:
	var room := await open_room("popcorn", 0)
	var bar: TipBar = room.find_children("*", "TipBar", true, false)[0]
	bar._shown.assign(["Gleich", "Gleich"])
	bar._share()
	check(bar._shared.visible and not bar._cards[0].visible and not bar._cards[1].visible, "eine Karte")
	bar._shown.assign(["Links", "Rechts"])
	bar._share()
	check(not bar._shared.visible and bar._cards[0].visible and bar._cards[1].visible, "zwei Karten")
	room.queue_free()
