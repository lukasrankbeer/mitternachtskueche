class_name PauseMenu
extends CanvasLayer
## Weiter, Figuren tauschen, Neu starten, Hauptmenü, Beenden.

signal chosen(action: StringName)

@onready var note: Label = %Note
@onready var _buttons: Dictionary[StringName, Button] = {
	&"resume": %Resume, &"swap": %Swap, &"restart": %Restart, &"title": %Title, &"quit": %Quit,
}


func _ready() -> void:
	MenuPage.add_controls()
	hide()
	for action in _buttons:
		MenuPage.style(_buttons[action])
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
	Sfx.play("klick")
	chosen.emit(action)
