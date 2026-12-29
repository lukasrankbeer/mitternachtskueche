class_name ResumeCase
extends TestCase
## Spiel an jedem Kontrollpunkt beenden, neu starten, "Weiterspielen" wählen und den Abschnitt zu Ende spielen.

static var file := "user://test_weiter_%d.cfg" % OS.get_process_id()


func pad(device: int, which: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = device
		e.button_index = which
		e.pressed = down
		Input.parse_input_event(e)
		await frames(3)


## Wie nach einem Neustart des Programms: nur die Datei auf der Platte zählt.
func resume_from_disk() -> Level:
	Settings._file = null
	Game.current = 0
	Game.start_point = 0
	Lobby.reset()
	Game.to_title()
	await frames(10)
	await pad(0, JOY_BUTTON_A)
	await frames(10)
	for number in 2:
		Input.joy_connection_changed.emit(number, true)
	await pad(0, JOY_BUTTON_A)
	await pad(1, JOY_BUTTON_A)
	await frames(40)
	await pad(0, JOY_BUTTON_A)
	await frames(10)
	return get_tree().current_scene as Level


func finish_from_every_point(number: int) -> void:
	var points := 2
	var point := 1
	while point < points:
		var place := "%s Punkt %d" % [Game.LEVELS[number], point]
		Settings.use_file(file)
		Settings.store("spiel", "fassung", 2)
		Settings.store("spiel", "aktuell", number)
		Settings.store("spiel", "offen", number)
		Settings.store("spiel", "punkt", point)
		var room := await resume_from_disk()
		check(room != null, place + ": geöffnet")
		if room == null:
			return
		points = room.get_node("%Checkpoints").get_child_count()
		check_eq(room.checkpoint, point, place)
		var bots: LevelCase = load("res://tests/test_%s.gd" % Game.LEVELS[number]).new()
		add_child(bots)
		bots.room = room
		await bots.play_from(point)
		check(bots.failures.is_empty(), "%s: %s" % [place, bots.failures])
		bots.queue_free()
		point += 1
