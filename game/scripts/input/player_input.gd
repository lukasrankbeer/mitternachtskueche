class_name PlayerInput
extends RefCounted
## Eingaben einer Person, egal ob Tastatur oder Controller.

signal disconnected

const DEADZONE := 0.2
## Physische Tasten: KEY_SLASH ist auf deutscher Tastatur die Taste "-".
const KEYS := {
	1: {
		KEY_A: &"left", KEY_D: &"right", KEY_W: &"up", KEY_S: &"down", KEY_SPACE: &"jump",
		KEY_F: &"power", KEY_G: &"grab", KEY_R: &"call", KEY_ESCAPE: &"pause",
	},
	2: {
		KEY_LEFT: &"left", KEY_RIGHT: &"right", KEY_UP: &"up", KEY_DOWN: &"down", KEY_SLASH: &"jump",
		KEY_PERIOD: &"power", KEY_COMMA: &"grab", KEY_M: &"call", KEY_ESCAPE: &"pause",
	},
}
const BUTTONS := {
	JOY_BUTTON_A: &"jump", JOY_BUTTON_B: &"power", JOY_BUTTON_X: &"grab",
	JOY_BUTTON_Y: &"call", JOY_BUTTON_START: &"pause", JOY_BUTTON_BACK: &"pause",
}

## -1 bei Tastatur, sonst die Gerätenummer.
var device := -1
## Der Controller ist gerade getrennt.
var lost := false
var _keys: Dictionary = {}
var _held: Dictionary[StringName, bool] = {}
var _pressed: Dictionary[StringName, bool] = {}
var _stick := Vector2.ZERO


static func keyboard(person: int) -> PlayerInput:
	var input := PlayerInput.new()
	input._keys = KEYS[person]
	return input


static func joypad(number: int) -> PlayerInput:
	var input := PlayerInput.new()
	input.device = number
	Input.joy_connection_changed.connect(input._on_connection_changed)
	return input


func feed(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.physical_keycode in _keys and not event.echo:
			_set_action(_keys[event.physical_keycode], event.pressed)
	elif device < 0 or event.device != device:
		return
	elif event is InputEventJoypadButton:
		if event.button_index in BUTTONS:
			_set_action(BUTTONS[event.button_index], event.pressed)
	elif event is InputEventJoypadMotion:
		if event.axis == JOY_AXIS_LEFT_X:
			_stick.x = event.axis_value
		elif event.axis == JOY_AXIS_LEFT_Y:
			_stick.y = event.axis_value


func move() -> Vector2:
	if device >= 0:
		return _stick.limit_length() if _stick.length() >= DEADZONE else Vector2.ZERO
	return Vector2(
		int(held(&"right")) - int(held(&"left")),
		int(held(&"down")) - int(held(&"up"))).normalized()


func held(action: StringName) -> bool:
	return _held.get(action, false)


## Einmal wahr pro Tastendruck.
func take_pressed(action: StringName) -> bool:
	return _pressed.erase(action)


func same_source(other: PlayerInput) -> bool:
	return device == other.device and _keys == other._keys


## So heißt die Taste für Menschen, zum Beispiel "Taste F".
func key_name(action: StringName) -> String:
	if device >= 0:
		return { &"jump": "die untere Taste", &"power": "die rechte Taste", &"call": "der oberen Taste", &"grab": "die linke Taste" }[action]
	var code: Key = _keys.find_key(action)
	return { KEY_SPACE: "die Leertaste", KEY_SLASH: "die Minus-Taste", KEY_PERIOD: "die Punkt-Taste", KEY_COMMA: "die Komma-Taste" }.get(
		code, "Taste " + OS.get_keycode_string(code))


func short_name() -> String:
	if device >= 0:
		return "Controller %d" % (device + 1)
	return "W A S D, Leertaste springt" if KEY_W in _keys else "Pfeiltasten,  -  springt"


func release_all() -> void:
	_held.clear()
	_pressed.clear()
	_stick = Vector2.ZERO


func _set_action(action: StringName, down: bool) -> void:
	if down and not held(action):
		_pressed[action] = true
	_held[action] = down


func _on_connection_changed(number: int, connected: bool) -> void:
	if number != device:
		return
	lost = not connected
	if lost:
		release_all()
		disconnected.emit()
