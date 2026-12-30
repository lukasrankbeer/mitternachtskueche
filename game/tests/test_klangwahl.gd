extends LevelCase
## Klangwerkstatt: Fassungen, Klangtafel und Klangwiese.

const SONGS := ["nacht", "kalt", "titel", "flucht", "boss"]


func _fresh() -> void:
	SoundChoice.use_file("user://test_klangwahl.cfg")
	Settings.use_file("user://test_klang_spielstand.cfg")


func test_every_sound_has_three_new_versions() -> void:
	_fresh()
	var seen := 0
	for file in ResourceLoader.list_directory(Sfx.FOLDER):
		var title := file.trim_suffix(".wav")
		if not file.ends_with(".wav") or title in SONGS:
			continue
		seen += 1
		check(SoundChoice.group_of(title) in SoundChoice.groups(), title + " steht in der Tafel")
		for kind: String in ["a", "b", "c"]:
			check(ResourceLoader.exists("%s%s_%s.wav" % [SoundChoice.FOLDER, title, kind]), "%s %s" % [title, kind])
	check_eq(seen, 64, "Geräusche")
	check_eq(SoundChoice.groups().size(), 60, "Zeilen")


func test_choice_decides_what_is_played_and_stays() -> void:
	_fresh()
	check_eq(SoundChoice.files("stern"), ["res://sound/stern.wav"] as Array[String], "bisher")
	SoundChoice.choose("stern", "c")
	Sfx.warm_up()
	await frames(2)
	Sfx.play("stern")
	var node := Sfx._node
	var voice := node._voices[(node._next + Sfx.VOICES - 1) % Sfx.VOICES]
	check_eq(voice.stream.resource_path, "res://sound/auswahl/stern_c.wav")
	SoundChoice.choose("ton", "b")
	check_eq(SoundChoice.files("ton4"), ["res://sound/auswahl/ton4_b.wav"] as Array[String], "alle Töne")
	SoundChoice.choose("schritt", "a")
	check_eq(SoundChoice.files("schritt").size(), 4, "vier Aufnahmen")
	SoundChoice._file = null
	check_eq(SoundChoice.chosen("stern"), "c", "gespeichert")
	SoundChoice.choose_all("")
	check_eq(SoundChoice.files("stern"), ["res://sound/stern.wav"] as Array[String], "zurück")


func test_board_shows_what_was_heard() -> void:
	_fresh()
	SoundBoard.open()
	var board := SoundBoard._node
	check(board.visible, "offen")
	Sfx.play("miau")
	Sfx.play("ton3")
	var groups := board._slots.map(func(s: Dictionary) -> String: return s.group)
	check("miau" in groups and "ton" in groups, "gehört: %s" % [groups])
	for button: Button in board.find_children("*", "Button", true, false):
		if button.focus_mode != Control.FOCUS_NONE:
			check(false, "%s nimmt Tasten weg" % button.text)
	var slot: Dictionary = board._slots.filter(func(s: Dictionary) -> bool: return s.group == "miau")[0]
	slot.buttons["b"].pressed.emit()
	check_eq(SoundChoice.chosen("miau"), "b", "oben gewählt")
	board._all_rows["quak"]["c"].pressed.emit()
	check_eq(SoundChoice.chosen("quak"), "c", "in der Liste gewählt")
	board._heads["a"].pressed.emit()
	check(SoundChoice.groups().all(func(g: String) -> bool: return SoundChoice.chosen(g) == "a"), "alles auf einmal")
	SoundBoard.open(false)
	check(not SoundBoard.is_open(), "zu")


## Mit echten Mausklicks: Der Klick landet auf dem Knopf und nirgends sonst.
func test_mouse_reaches_the_buttons() -> void:
	_fresh()
	SoundBoard.open()
	var board := SoundBoard._node
	await frames(5)
	await _click(board._all_rows["schritt"]["a"])
	check_eq(SoundChoice.chosen("schritt"), "a", "Liste")
	await _click(board._heads["b"])
	check_eq(SoundChoice.chosen("wind"), "b", "alles auf einmal")
	SoundBoard.open(false)


func _click(button: Button) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = button.get_global_rect().get_center()
		e.global_position = e.position
		get_viewport().push_input(e, true)
		await get_tree().process_frame


## Die Tafel verdeckt nichts: Hinweise und Zähler rücken nach links und nach dem Schließen zurück.
func test_board_makes_room() -> void:
	_fresh()
	Game.current = Game.WORKSHOP
	get_tree().change_scene_to_file(Game.scene_path())
	await frames(20)
	var level := get_tree().current_scene as Level
	var tips := level.get_node("Hud/Tips") as Control
	var left := get_viewport().get_visible_rect().size.x - SoundBoard.WIDTH
	check(tips.get_global_rect().end.x <= left, "Hinweise neben der Tafel: %s" % tips.get_global_rect())
	check(level.camera.covered_right > 0.2, "Kamera weiß Bescheid")
	SoundBoard.open(false)
	await frames(5)
	check(tips.get_global_rect().end.x > left + 400.0, "wieder breit")
	check_eq(level.camera.covered_right, 0.0)


## Alle Knöpfe des Hauptmenüs passen ins Bild.
func test_main_menu_fits() -> void:
	_fresh()
	Settings.store("spiel", "aktuell", 1)
	Game.to_title()
	await frames(30)
	var page: MenuPage = get_tree().current_scene._page
	await _click(page.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Einstellungen")[0])
	await frames(3)
	check(get_tree().current_scene._page != page, "Mausklick wirkt auch im Hauptmenü")
	page = get_tree().current_scene._page
	get_tree().current_scene.show_main()
	await frames(5)
	page = get_tree().current_scene._page
	check(page.get_global_rect().end.y <= get_viewport().get_visible_rect().size.y, "unten: %s" % page.get_global_rect())


func test_visit_keeps_the_real_save() -> void:
	_fresh()
	Settings.store("spiel", "offen", 1)
	Game.visit(Game.TOASTER)
	await frames(8)
	check_eq(get_tree().current_scene.scene_file_path, "res://scenes/levels/toaster.tscn")
	Game.visit(Game.WORKSHOP)
	await frames(8)
	check_eq(get_tree().current_scene.scene_file_path, "res://scenes/levels/klangwiese.tscn")
	check(SoundBoard.is_open(), "Tafel offen")
	Settings.store("spiel", "offen", 9)
	Settings.set_volume("Musik", 0.3)
	Game.to_title()
	await frames(8)
	check_eq(Game.unlocked(), 1, "Spielstand unberührt")
	check_near(Settings.volume("Musik"), 0.3, 0.01, "Lautstärke bleibt")
	check(not SoundBoard.is_open(), "Tafel im Menü zu")
	Settings.set_volume("Musik", 0.8)


## Die Klangwiese wird wirklich gespielt: Jede Station klingt, und Benutztes steht danach wieder da.
func test_meadow_sounds_and_restores_itself() -> void:
	_fresh()
	# Vom Test davor steht sonst noch die Küche des Hauptmenüs im Weg.
	get_tree().unload_current_scene()
	await open_level("levels/klangwiese")
	unleash()
	careful = false
	var heard := {}
	var listen := func() -> void:
		for slot in SoundBoard._node._slots:
			heard[slot.group] = true
	SoundBoard.open()
	var water: Thing = room.get_node("%Wasser")
	var plate: Thing = room.get_node("%Platte")
	check(await go({EIS: Vector2(-3.9, -2.0), FUNKE: Vector2(3.9, -2.0)}), "vor Wasser und Platte")
	check(await use_power(EIS, water, S.ICE), "Eis")
	check(await use_power(FUNKE, plate, S.COOLED), "abgekühlt")
	listen.call()
	check(await go({FUNKE: Vector2(0, -8.5), EIS: Vector2(0, -2)}), "Mitte ist frei: %s %s" % [person(FUNKE).position, person(EIS).position])
	var butter: Thing = room.get_node("%Butter")
	check(await go({FUNKE: Vector2(-4, -8.9), EIS: Vector2(0, -8)}), "zur Butter")
	check(await use_power(FUNKE, butter, S.MELTED), "geschmolzen")
	check(await go({FUNKE: Vector2(0, -8), EIS: Vector2(-4, -11.5)}), "Eiswürfel zur Butter")
	check(await use_power(EIS, butter, S.SOLID), "fest")
	listen.call()
	var corn: Corn = room.get_node("%Mais")
	check(await go({EIS: Vector2(1, -12)}) and await take(corn), "Mais genommen")
	await tap_button(EIS, JOY_BUTTON_X)
	check(await go({FUNKE: Vector2(corn.position.x, corn.position.z + 1.4)}), "Funke zum Mais")
	check(await use_power(FUNKE, corn, S.POPPED), "geploppt")
	listen.call()
	var glass: Thing = room.get_node("%Glas")
	await go({FUNKE: Vector2(0, -15), EIS: Vector2(1, -16)})
	check(await go({FUNKE: Vector2(-4.6, -19.0), EIS: Vector2(-3.4, -19.0)}), "vors Glas")
	check(await use_power(FUNKE, glass, S.WARM), "warm")
	check(await use_power(EIS, glass, S.BROKEN), "zerbrochen")
	listen.call()
	check(await go({FUNKE: Vector2(0, -26), EIS: Vector2(1, -27)}), "weiter")
	await frames(400)
	check_eq(glass.reaction.state, S.GLASS, "Glas steht wieder")
	check(not butter.has_flowed(), "Butter liegt wieder da")
	for group: String in ["frieren", "zischen", "schmelzen", "fest", "plopp", "greifen", "knacken", "glas", "schritt"]:
		check(group in heard, group + " war zu hören")
	await start_at(2)
	await go({FUNKE: Vector2(-1, -61), EIS: Vector2(1, -61)}, 20.0)
	check(room.checkpoint == 2, "letzter Punkt")
	room.session.players[0].global_position = Vector3(-1, 0.1, -71)
	room.session.players[1].global_position = Vector3(1, 0.1, -71)
	check(await is_finished(), "Ziel")
	await frames(400)
	check(person(FUNKE).position.z > -5.0 and not room.is_done(), "beginnt wieder vorn")
	SoundBoard.open(false)
