class_name PauseMenu
extends CanvasLayer
## Weiter, Figuren tauschen, Neu starten, Beenden.

signal chosen(action: StringName)

## Im Menü gelten auch die Tasten, mit denen beide spielen. Pfeile und Leertaste kann Godot schon.
const EXTRA_KEYS := { KEY_W: &"ui_up", KEY_S: &"ui_down", KEY_SLASH: &"ui_accept" }

@onready var note: Label = %Note
@onready var _buttons: Dictionary[StringName, Button] = {
	&"resume": %Resume, &"swap": %Swap, &"restart": %Restart, &"quit": %Quit,
}


func _ready() -> void:
	_add_menu_controls()
	hide()
	for action in _buttons:
		_buttons[action].pressed.connect(choose.bind(action))


func open(message := "") -> void:
	note.text = message
	note.visible = message != ""
	show()
	get_tree().paused = true
	_buttons[&"resume"].grab_focus()


func choose(action: StringName) -> void:
	hide()
	get_tree().paused = false
	chosen.emit(action)


static func _add_menu_controls() -> void:
	var button := InputEventJoypadButton.new()
	button.device = -1
	button.button_index = JOY_BUTTON_A
	_bind(&"ui_accept", button)
	for code: Key in EXTRA_KEYS:
		var key := InputEventKey.new()
		key.physical_keycode = code
		_bind(EXTRA_KEYS[code], key)


static func _bind(action: StringName, event: InputEvent) -> void:
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)
