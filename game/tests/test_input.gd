extends TestCase


func key(code: Key, down := true, echo := false) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = down
	e.echo = echo
	return e


func stick(device: int, axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.device = device
	e.axis = axis
	e.axis_value = value
	return e


func test_keys_do_not_mix() -> void:
	var a := PlayerInput.keyboard(1)
	var b := PlayerInput.keyboard(2)
	for code: Key in [KEY_W, KEY_F, KEY_RIGHT, KEY_PERIOD]:
		a.feed(key(code))
		b.feed(key(code))
	check_eq(a.move(), Vector2(0, -1), "Person 1")
	check_eq(b.move(), Vector2(1, 0), "Person 2")
	check(a.held(&"power") and b.held(&"power"), "beide halten Kraft")
	a.feed(key(KEY_F, false))
	check(not a.held(&"power"), "Loslassen beendet Kraft")


func test_diagonal_not_faster() -> void:
	var a := PlayerInput.keyboard(1)
	a.feed(key(KEY_W))
	a.feed(key(KEY_D))
	check_near(a.move().length(), 1.0, 0.001)


func test_press_counts_once() -> void:
	var a := PlayerInput.keyboard(1)
	a.feed(key(KEY_SPACE))
	check(a.take_pressed(&"jump"), "erster Druck")
	a.feed(key(KEY_SPACE, true, true))
	check(not a.take_pressed(&"jump"), "Wiederholung zählt nicht")


func test_joypad_ignores_other_device() -> void:
	var a := PlayerInput.joypad(0)
	a.feed(stick(1, JOY_AXIS_LEFT_X, 1.0))
	check_eq(a.move(), Vector2.ZERO)
	a.feed(stick(0, JOY_AXIS_LEFT_X, 0.1))
	check_eq(a.move(), Vector2.ZERO, "Totzone")
	a.feed(stick(0, JOY_AXIS_LEFT_X, 1.0))
	check_eq(a.move(), Vector2(1, 0))


func test_disconnect_releases() -> void:
	var a := PlayerInput.joypad(0)
	var seen := [0]
	a.disconnected.connect(func() -> void: seen[0] += 1)
	a.feed(stick(0, JOY_AXIS_LEFT_X, 1.0))
	Input.joy_connection_changed.emit(1, false)
	check_eq(a.move(), Vector2(1, 0), "anderes Gerät")
	Input.joy_connection_changed.emit(0, false)
	check_eq(a.move(), Vector2.ZERO)
	check_eq(seen[0], 1, "Signal")
