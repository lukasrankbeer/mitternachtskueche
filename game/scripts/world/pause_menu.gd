class_name PauseMenu
extends CanvasLayer
## Weiter, Figuren tauschen, Neu starten, Beenden.

signal chosen(action: StringName)

@onready var note: Label = %Note
@onready var _buttons: Dictionary[StringName, Button] = {
	&"resume": %Resume, &"swap": %Swap, &"restart": %Restart, &"quit": %Quit,
}


func _ready() -> void:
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
