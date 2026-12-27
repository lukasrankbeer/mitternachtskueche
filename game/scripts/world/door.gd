@tool
class_name Door
extends Block
## Versinkt im Boden, wenn sie aufgeht.

var is_open := false
var _closed_y := 0.0


func _ready() -> void:
	super()
	_closed_y = position.y


func open() -> void:
	is_open = true


func close() -> void:
	is_open = false


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var goal := _closed_y - (size.y + 0.1 if is_open else 0.0)
	position.y = move_toward(position.y, goal, 5.0 * delta)
