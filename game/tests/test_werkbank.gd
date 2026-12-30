extends TestCase
## Entwicklerseite: Klänge tauschen, allein laufen, fliegen, bewerten.

const SONGS := ["nacht", "kalt", "titel", "flucht", "boss"]


static var _runs := 0


func _start() -> DevBench:
	_runs += 1
	Settings.use_file("user://test_werkbank_spiel.cfg")
	DevNotes.folder = OS.get_user_data_dir() + "/test_werkbank_%d_%d" % [OS.get_process_id(), _runs]
	DevNotes._data = {}
	SoundLab.heard.clear()
	DevBench.start(get_tree())
	await frames(3)
	return DevBench.node


func _stop() -> void:
	get_tree().paused = false
	DevBench.node.free()
	Settings.use_file("user://test_werkbank_spiel.cfg")
	get_tree().change_scene_to_file("res://scenes/title.tscn")
	await frames(5)


func _enter(bench: DevBench, number: int, point := 0, then := Callable()) -> void:
	bench.visit(number, point, then)
	for i in 300:
		await frames(1)
		if bench.walk != null and bench.level() != null and Game.current == number:
			break
	await frames(10)


func _press(code: Key, down := true) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(code: Key) -> void:
	_press(code)
	await frames(3)
	_press(code, false)
	await frames(2)


func test_every_sound_is_listed() -> void:
	for file in ResourceLoader.list_directory(Sfx.FOLDER):
		var title := file.trim_suffix(".wav")
		if file.ends_with(".wav") and not title in SONGS and not title.right(2) in ["_2", "_3", "_4"]:
			check(SoundLab.group_of(title) in SoundLab.groups(), title + " fehlt in der Liste")
	for group: String in SoundLab.groups():
		var title := group.trim_prefix("lied_").replace("ton", "ton1" if group == "ton" else "ton")
		check(ResourceLoader.exists(Sfx.FOLDER + title + ".wav") or Sfx.own_song(title) != "", group + " gibt es nicht")


func test_a_changed_sound_plays_changed() -> void:
	var bench := await _start()
	DirAccess.make_dir_recursive_absolute(DevNotes.folder + "/fassungen")
	var kept := DevNotes.root
	DevNotes.root = DevNotes.folder
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://sound/miau.wav"), DevNotes.folder + "/fassungen/stern_b.wav")
	check(SoundLab.has("stern", "b") and not SoundLab.has("stern", "a"), "nur vorhandene Fassungen wählbar")
	Sfx.play("stern")
	var usual := _voice()
	check_eq(usual.stream.resource_path, "res://sound/stern.wav")
	SoundLab.choose("stern", "b")
	DevNotes.put("klang", "stern", "laut", -6.0)
	DevNotes.put("klang", "stern", "hoch", 12.0)
	Sfx.play("stern", -2.0)
	check(_voice().stream.resource_path != "res://sound/stern.wav", "andere Fassung")
	check_near(_voice().volume_db, -8.0, 0.01, "leiser")
	check(_voice().pitch_scale > 1.85, "eine Oktave höher")
	SoundLab.listen("stern", true)
	check_eq(_voice().stream.resource_path, "res://sound/stern.wav", "Vergleich mit dem Spiel")
	check("stern" in SoundLab.heard, "steht unter gehört")
	check(DevNotes.report().contains("Fassung Verspielt, -6 dB, +12 Halbtöne"), "im Bericht")
	DevNotes._data = {}
	check_eq(DevNotes.about("klang", "stern").get("fassung"), "b", "gespeichert")
	DevNotes.root = kept
	await _stop()
	Sfx.play("stern")
	check_near(_voice().volume_db, 0.0, 0.01, "ohne Werkbank unverändert")
	check(bench == null or not is_instance_valid(bench), "weg")


func _voice() -> AudioStreamPlayer:
	return Sfx._node._voices[(Sfx._node._next + Sfx.VOICES - 1) % Sfx.VOICES]


func test_every_world_opens_at_every_point() -> void:
	var bench := await _start()
	for number: int in range(Game.LEVELS.size()) + [Game.PRACTICE]:
		await _enter(bench, number)
		check(bench.level() != null and bench.walk != null, "Welt %d" % number)
		var plan := DevBench._plan(number)
		check_eq(plan.points, bench.level()._spots.size(), "Punkte in Welt %d" % number)
		check_eq(plan.rooms.size(), bench.level().find_children("*", "Hideout", true, false).filter(func(h: Hideout) -> bool: return h.room >= 0).size(), "Räume in Welt %d" % number)
		for point: int in plan.points:
			bench.visit(number, point)
			await frames(3)
			check_eq(bench.level().checkpoint, point, "Welt %d Punkt" % number)
	await _stop()


func test_alone_through_a_world() -> void:
	var bench := await _start()
	await _enter(bench, 0)
	var walk := bench.walk
	var me := walk.me()
	check_eq(me.kind, Player.Kind.FUNKE)
	# Laufen: Die Begleitung kommt nach.
	_press(KEY_D)
	await frames(50)
	_press(KEY_D, false)
	await frames(60)
	check(walk.partner().global_position.distance_to(me.global_position) < 3.0, "bleibt in der Nähe")
	# Tauschen
	await _tap(KEY_TAB)
	check_eq(walk.me().kind, Player.Kind.EIS, "getauscht")
	var at := walk.me().position
	_press(KEY_A)
	await frames(30)
	_press(KEY_A, false)
	check(walk.me().position.x < at.x - 0.8, "A lenkt jetzt Eiswürfel")
	# Warten
	await _tap(KEY_C)
	await frames(30)
	var stays := walk.partner().position
	_press(KEY_D)
	await frames(80)
	_press(KEY_D, false)
	check(walk.partner().position.distance_to(stays) < 0.6, "wartet")
	await _tap(KEY_Q)
	check(walk.partner().global_position.distance_to(walk.me().global_position) < 1.5, "geholt")
	# Rätsel
	var riddles := bench.level().find_children("*", "Riddle", true, false)
	var open := riddles.filter(func(r: Riddle) -> bool: return not r.solved).size()
	await _tap(KEY_L)
	check_eq(riddles.filter(func(r: Riddle) -> bool: return not r.solved).size(), maxi(open - 1, 0), "gelöst")
	await _stop()


## Zwei kurze Tipper auf die Leertaste.
func _double_tap() -> void:
	for i in 2:
		_press(KEY_SPACE)
		await frames(2)
		_press(KEY_SPACE, false)
		await frames(2)


func _turn_mouse(by: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = by
	event.screen_relative = by
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func test_free_flight() -> void:
	var bench := await _start()
	await _enter(bench, 0)
	var walk := bench.walk
	# Zwei langsame Sprünge heben nicht ab
	await _tap(KEY_SPACE)
	await get_tree().create_timer(0.45).timeout
	await _tap(KEY_SPACE)
	check(not walk.flying, "langsam getippt: nur Sprünge")
	await get_tree().create_timer(0.45).timeout
	await _double_tap()
	check(walk.flying, "fliegt nach Doppeltipp")
	await frames(40)
	var stood := walk.me().global_position
	var begin := walk.view.global_position
	check(get_viewport().get_camera_3d() == walk.view, "eigener Blick")
	# Umsehen
	walk.view.aim(begin, 0.0, 0.0)
	_turn_mouse(Vector2(-PI / 2.0 / FreeView.TURN, 0))
	check_near(walk.view.rotation.y, PI / 2.0, 0.01, "nach links geschaut")
	_turn_mouse(Vector2(0, 99999))
	check_near(walk.view.rotation.x, -FreeView.STEEP, 0.01, "senkrecht nach unten, kein Überschlag")
	# W fliegt dahin, wohin man schaut, auch weit durch die Wand
	FreeView.speed = 40.0
	_press(KEY_W)
	await frames(70)
	_press(KEY_W, false)
	check(walk.view.global_position.x < begin.x - 25.0, "weit außerhalb: %s" % walk.view.global_position)
	check(walk.me().global_position.distance_to(stood) < 0.3, "die Figur bleibt stehen")
	check(not walk.me().fallen, "und stürzt nicht")
	# Tief unter die Welt und wieder hoch
	_press(KEY_SHIFT)
	await frames(60)
	_press(KEY_SHIFT, false)
	check(walk.view.global_position.y < -10.0, "unter der Welt")
	# Dort draußen ist kein Boden
	await _double_tap()
	await frames(5)
	check(not walk.flying and walk.me().global_position.distance_to(stood) < 0.5, "zurück zur Figur")
	check(get_viewport().get_camera_3d() == bench.level().camera, "Spielkamera")
	# Über dem Weg landen und weiterlaufen
	await get_tree().create_timer(0.45).timeout
	await _double_tap()
	var goal: Vector3 = bench.level()._spots[1].global_position
	walk.view.aim(goal + Vector3(0, 9, 0), 0.0, -1.0)
	await _double_tap()
	await frames(20)
	check(walk.me().global_position.distance_to(goal) < 1.5, "gelandet: %s statt %s" % [walk.me().global_position, goal])
	var at := walk.me().position
	_press(KEY_D)
	await frames(30)
	_press(KEY_D, false)
	check(walk.me().position.x > at.x + 0.8, "läuft wieder normal")
	FreeView.speed = 9.0
	await _stop()


func test_flight_survives_menus() -> void:
	var bench := await _start()
	await _enter(bench, 1)
	var walk := bench.walk
	await _double_tap()
	await frames(50)
	walk.view.aim(Vector3(30, 12, -40), 0.5, -0.4)
	# Notiz aus der Luft
	await _tap(KEY_1)
	await frames(5)
	var spot: Dictionary = DevNotes.spots()[0]
	check(Vector3(spot.ort[0], spot.ort[1], spot.ort[2]).distance_to(Vector3(30, 12, -40)) < 0.5, "Ort des Blicks gemerkt")
	# Pause auf und zu
	var stood := walk.me().global_position
	await _tap(KEY_ESCAPE)
	check(get_tree().paused and bench.level().pause_menu.visible, "Pause")
	_turn_mouse(Vector2(300, 0))
	check_near(walk.view.rotation.y, 0.5, 0.01, "in der Pause dreht sich nichts")
	await _tap(KEY_ESCAPE)
	check(not get_tree().paused and walk.flying, "fliegt weiter")
	# Werkbank auf und zu
	await _tap(KEY_F1)
	check(DevBench.is_open(), "offen")
	await _tap(KEY_F1)
	_press(KEY_S)
	await frames(30)
	_press(KEY_S, false)
	check(walk.flying and walk.me().global_position.distance_to(stood) < 0.3, "die Figur hört im Flug keine Tasten")
	# Nächster Punkt, immer noch im Flug
	await _tap(KEY_PAGEUP)
	check(walk.flying and bench.level().checkpoint == 1, "Punkt 2 im Flug")
	# Aus einer anderen Welt zurück in die Luft
	await _enter(bench, 0)
	check(not bench.walk.flying, "neue Welt beginnt am Boden")
	bench.visit(1, 0, bench._return_to.bind(spot))
	await _enter_wait(bench, 1)
	check(bench.walk.flying and absf(bench.walk.view.rotation.y - 0.5) < 0.05 and bench.walk.view.global_position.distance_to(Vector3(30, 12, -40)) < 0.5, "derselbe Blick wie beim Merken")
	await _stop()


func test_dangers_do_nothing() -> void:
	var bench := await _start()
	await _enter(bench, Game.LEVELS.find("herdkante"), 0)
	var level := bench.level()
	var front: HeatFront = level.find_children("*", "HeatFront", true, false)[0]
	bench.walk.go_to(Vector3(0, 0.1, -20))
	await frames(120)
	check(bench.walk.me().global_position.z < -15.0, "die Glut holt niemanden: %s" % bench.walk.me().global_position)
	check(not front.is_physics_processing(), "steht")
	await _tap(KEY_U)
	check(front.is_physics_processing(), "auf Wunsch wieder gefährlich")
	await _tap(KEY_U)
	# Funke im Wasser
	await _enter(bench, Game.LEVELS.find("glas"))
	var water: Array = get_tree().get_nodes_in_group("things").filter(func(t: Thing) -> bool: return t.hurts(Player.Kind.FUNKE) and t.size.x > 5.0)
	bench.walk.go_to(water[0].global_position + Vector3.UP * 0.2)
	await frames(60 * 5)
	check(level == null or not is_instance_valid(level), "alte Welt ist weg")
	check(not bench.walk.me().danger.helpless and not bench.walk.partner().danger.helpless, "niemand hilflos")
	await _stop()


func test_secret_room_and_notes() -> void:
	var bench := await _start()
	await _enter(bench, 0, 0, bench._room.bind(0))
	await frames(10)
	check(bench.level().camera.stage.is_finite(), "im Geheimraum")
	await _enter(bench, 1)
	bench.walk.go_to(Vector3(2, 0.1, -3))
	await _tap(KEY_1)
	await frames(5)
	check_eq(DevNotes.spots().size(), 1, "gemerkt")
	await _tap(KEY_3)
	await frames(3)
	check(bench._box.visible and get_tree().paused, "Notizfeld, Spiel steht")
	bench._box_text.text = "zu dunkel"
	bench._finish_box(-1)
	check(not get_tree().paused and DevNotes.spots().size() == 2, "Notiz gespeichert")
	check(DevNotes.report().contains("gefällt nicht, zu dunkel"), "im Bericht")
	# Von woanders zurück an die Stelle
	await _enter(bench, 2)
	bench.tab = "Notizen"
	await _tap(KEY_F1)
	check(DevBench.is_open() and get_tree().paused, "offen")
	var spot: Dictionary = DevNotes.spots()[0]
	for button: Button in bench._body.find_children("*", "Button", true, false):
		check_eq(button.focus_mode, Control.FOCUS_NONE, button.text)
	var there: Array = bench._body.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Dorthin")
	there[-1].pressed.emit()
	await _enter_wait(bench, 1)
	check(bench.walk.me().global_position.distance_to(Vector3(spot.ort[0], spot.ort[1], spot.ort[2])) < 1.5, "wieder dort: %s" % bench.walk.me().global_position)
	DevNotes.remove_spot(spot)
	check_eq(DevNotes.spots().size(), 1, "gelöscht")
	await _stop()


func _enter_wait(bench: DevBench, number: int) -> void:
	for i in 300:
		await frames(1)
		if bench.walk != null and bench.level() != null and Game.current == number and not bench._todo.is_valid():
			break
	await frames(10)


## Weder die Seite noch ihre Klänge dürfen ins fertige Spiel, und kein Spielcode darf sie kennen.
func test_only_for_developers() -> void:
	check(FileAccess.get_file_as_string("res://export_presets.cfg").contains("dev/*"), "beim Bauen ausgeschlossen")
	var words := RegEx.create_from_string("\\b(DevBench|DevNotes|SoundLab|SoloWalk|FreeView|FollowInput|res://dev)\\b")
	for folder in DirAccess.get_directories_at("res://scripts"):
		for file in DirAccess.get_files_at("res://scripts/" + folder):
			if file.ends_with(".gd"):
				check(words.search(FileAccess.get_file_as_string("res://scripts/%s/%s" % [folder, file])) == null, file + " kennt die Entwicklerseite")
