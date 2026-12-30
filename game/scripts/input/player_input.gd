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
	JOY_BUTTON_B: &"jump", JOY_BUTTON_A: &"power", JOY_BUTTON_X: &"grab",
	JOY_BUTTON_Y: &"call", JOY_BUTTON_START: &"pause", JOY_BUTTON_BACK: &"pause",
}
## Diese Tasten lassen sich belegen. Ein einzelner Joy-Con quer meldet SL und SR als Schultertasten.
const BUTTON_NAMES := {
	JOY_BUTTON_A: "die untere Taste", JOY_BUTTON_B: "die rechte Taste",
	JOY_BUTTON_X: "die linke Taste", JOY_BUTTON_Y: "die obere Taste",
	JOY_BUTTON_LEFT_SHOULDER: "die linke Schultertaste", JOY_BUTTON_RIGHT_SHOULDER: "die rechte Schultertaste",
	JOY_BUTTON_LEFT_STICK: "den linken Stick", JOY_BUTTON_RIGHT_STICK: "den rechten Stick",
}

## -1 bei Tastatur, sonst die Gerätenummer.
var device := -1
## Der Controller ist gerade getrennt.
var lost := false
var _keys: Dictionary = {}
var _buttons: Dictionary = {}
var _held: Dictionary[StringName, bool] = {}
var _pressed: Dictionary[StringName, bool] = {}
var _stick := Vector2.ZERO


static func keyboard(person: int) -> PlayerInput:
	var input := PlayerInput.new()
	input._keys = _keys_of(person)
	return input


static func joypad(number: int) -> PlayerInput:
	var input := PlayerInput.new()
	input.device = number
	input._buttons = _buttons_now()
	Input.joy_connection_changed.connect(input._on_connection_changed)
	return input


func feed(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.physical_keycode in _keys and not event.echo:
			_set_action(_keys[event.physical_keycode], event.pressed)
	elif device < 0 or event.device != device:
		return
	elif event is InputEventJoypadButton:
		if event.button_index in _buttons:
			_set_action(_buttons[event.button_index], event.pressed)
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


## Der Controller brummt. Tastaturen merken davon nichts.
func rumble(strength: float, seconds: float) -> void:
	if device >= 0 and not lost and Options.rumbles():
		Input.start_joy_vibration(device, strength, strength * 0.6, seconds)


func held(action: StringName) -> bool:
	return _held.get(action, false)


## Einmal wahr pro Tastendruck.
func take_pressed(action: StringName) -> bool:
	return _pressed.erase(action)


## Die Taste, wie sie auf dieser Tastatur beschriftet ist.
static func key_label(code: Key) -> String:
	var names := {
		KEY_SPACE: "Leertaste", KEY_UP: "Pfeil hoch", KEY_DOWN: "Pfeil runter", KEY_LEFT: "Pfeil links",
		KEY_RIGHT: "Pfeil rechts", KEY_SLASH: "-", KEY_PERIOD: ".", KEY_COMMA: ",", KEY_SHIFT: "Umschalt",
		KEY_CTRL: "Strg", KEY_ENTER: "Eingabe",
	}
	if code in names:
		return names[code]
	var printed := DisplayServer.keyboard_get_label_from_physical(code) if DisplayServer.get_name() != "headless" else code
	return OS.get_keycode_string(printed if printed != KEY_NONE else code)


static func key_for(person: int, action: StringName) -> Key:
	return _keys_of(person).find_key(action)


## Belegt eine Taste neu. Hatte sie schon eine Aufgabe, egal bei wem, tauschen die beiden Aufgaben ihre Tasten.
static func set_key(person: int, action: StringName, code: Key) -> void:
	var old := key_for(person, action)
	for other: int in KEYS:
		var keys := _keys_of(other)
		if code in keys and keys[code] != &"pause":
			_store_key(other, keys[code], old)
	_store_key(person, action, code)


## Immer für beide, sonst läge eine getauschte Taste danach doppelt.
static func reset_keys() -> void:
	for person: int in KEYS:
		Settings.erase("tasten%d" % person)


static func _store_key(person: int, action: StringName, code: Key) -> void:
	Settings.store("tasten%d" % person, action, code)


static func _keys_of(person: int) -> Dictionary:
	var keys := {}
	for code: Key in KEYS[person]:
		var action: StringName = KEYS[person][code]
		keys[int(Settings.value("tasten%d" % person, action, code)) as Key] = action
	return keys


## Wie die Taste im Menü heißt, zum Beispiel "untere Taste".
static func button_label(which: JoyButton) -> String:
	return BUTTON_NAMES[which].trim_prefix("die ").trim_prefix("den ").replace("en Stick", "er Stick")


static func button_for(action: StringName) -> JoyButton:
	return _buttons_now().find_key(action)


## Belegt eine Controller-Taste neu, für alle Controller. War sie schon vergeben, tauschen die beiden Aufgaben.
static func set_button(action: StringName, which: JoyButton) -> void:
	var now := _buttons_now()
	var old: JoyButton = now.find_key(action)
	if which in now:
		now[old] = now[which]
	else:
		now.erase(old)
	now[which] = action
	for button: JoyButton in now:
		if now[button] != &"pause":
			Settings.store("controller", now[button], button)


static func reset_buttons() -> void:
	Settings.erase("controller")


static func _buttons_now() -> Dictionary:
	var buttons := {}
	# Früher sprang die untere Taste. Ältere eigene Belegungen kennen nur, was damals geändert wurde.
	var own := Settings.keys("controller")
	var before := { &"jump": JOY_BUTTON_A, &"power": JOY_BUTTON_B }
	for which: JoyButton in BUTTONS:
		var action: StringName = BUTTONS[which]
		var usual: JoyButton = before[action] if not own.is_empty() and action in before else which
		buttons[which if action == &"pause" else int(Settings.value("controller", action, usual)) as JoyButton] = action
	return buttons


func same_source(other: PlayerInput) -> bool:
	return device == other.device and _keys == other._keys


## So heißt die Taste für Menschen, zum Beispiel "Taste F".
func key_name(action: StringName) -> String:
	if device >= 0:
		return BUTTON_NAMES[_buttons.find_key(action)]
	var code: Key = _keys.find_key(action)
	return { KEY_SPACE: "die Leertaste", KEY_SLASH: "die Minus-Taste", KEY_PERIOD: "die Punkt-Taste", KEY_COMMA: "die Komma-Taste" }.get(
		code, "Taste " + key_label(code))


## Kurze Beschriftung für die Tastenkappen im Bild.
func label_of(action: StringName) -> String:
	var code: Key = _keys.find_key(action)
	return { KEY_SPACE: "Leer", KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→" }.get(code, key_label(code))


func button_of(action: StringName) -> JoyButton:
	return _buttons.find_key(action)


func short_name() -> String:
	if device >= 0:
		return "Controller %d" % (device + 1)
	var ways: Array = [&"up", &"left", &"down", &"right"].map(func(a: StringName) -> String: return key_label(_keys.find_key(a)))
	var move_keys := "Pfeiltasten" if ways == ["Pfeil hoch", "Pfeil links", "Pfeil runter", "Pfeil rechts"] else " ".join(ways)
	return "%s,  %s springt" % [move_keys, key_label(_keys.find_key(&"jump"))]


func release_all() -> void:
	_held.clear()
	_pressed.clear()
	_stick = Vector2.ZERO


## Vergisst Tastendrücke, die niemand mehr ausführen soll, zum Beispiel aus einem Absturz.
func forget_presses() -> void:
	_pressed.clear()


## Übernimmt nach der Pause, was immer noch gehalten wird.
func refresh() -> void:
	release_all()
	if device < 0:
		for code: Key in _keys:
			_held[_keys[code]] = Input.is_physical_key_pressed(code)
	else:
		for which: JoyButton in _buttons:
			_held[_buttons[which]] = held(_buttons[which]) or Input.is_joy_button_pressed(device, which)
		_stick = Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))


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
