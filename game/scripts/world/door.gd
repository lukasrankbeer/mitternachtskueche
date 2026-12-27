@tool
class_name Door
extends Block
## Versinkt im Boden, wenn sie aufgeht.

const OPEN_SPEED := 5.0
## Schneller zu als auf, sonst huscht einer allein hindurch.
const CLOSE_SPEED := 14.0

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
	if not is_open and position.y < _closed_y and _someone_above():
		return
	var goal := _closed_y - (size.y + 0.1 if is_open else 0.0)
	position.y = move_toward(position.y, goal, (OPEN_SPEED if is_open else CLOSE_SPEED) * delta)


## Solange jemand in der Öffnung steht, bleibt die Tür unten.
func _someone_above() -> bool:
	return get_tree().get_nodes_in_group("players").any(func(p: Player) -> bool:
		var way := p.global_position - global_position
		return absf(way.x) <= size.x / 2.0 + 0.35 and absf(way.z) <= size.z / 2.0 + 0.35)
