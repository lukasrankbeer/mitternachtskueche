extends TestCase


func test_restarts_only_when_needed() -> void:
	check(JoyCons.needs_restart(true, false, ""), "fertiges Spiel ohne Einstellung startet neu")
	check(not JoyCons.needs_restart(true, false, "0"), "nach dem Neustart nicht noch einmal")
	check(not JoyCons.needs_restart(true, false, "1"), "eine eigene Einstellung bleibt")
	check(not JoyCons.needs_restart(false, false, ""), "nicht aus Godot heraus")
	check(not JoyCons.needs_restart(true, true, ""), "nicht ohne Bild")


func test_keeps_arguments() -> void:
	check_eq(JoyCons.arguments(["--quit-after", "9"], ["abschnitt=3"]),
		PackedStringArray(["--quit-after", "9", "--", "abschnitt=3"]))
	check_eq(JoyCons.arguments([], []), PackedStringArray())


func test_runs_before_everything_else() -> void:
	var file := ConfigFile.new()
	file.load("res://project.godot")
	check_eq(file.get_section_keys("autoload")[0], "Joycons", "erster Autoload")


## Zwei Hälften sind zwei Geräte: jede steuert nur ihre Person.
func test_two_halves_two_people() -> void:
	var left := PlayerInput.joypad(0)
	var right := PlayerInput.joypad(1)
	var press := InputEventJoypadButton.new()
	press.device = 1
	press.button_index = JOY_BUTTON_A
	press.pressed = true
	left.feed(press)
	right.feed(press)
	check(not left.held(&"jump") and right.held(&"jump"), "nur die rechte Hälfte springt")
