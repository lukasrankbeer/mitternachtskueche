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
	if is_equal_approx(position.y, goal):
		return
	position.y = move_toward(position.y, goal, (OPEN_SPEED if is_open else CLOSE_SPEED) * delta)
	if is_equal_approx(position.y, goal) and not is_open:
		_thud()


## Sie fällt mit ihrem ganzen Gewicht zu.
func _thud() -> void:
	SharedCamera.shake(self, 0.2)
	get_tree().call_group("crumbs", "quake", global_position + Vector3.DOWN * size.y, 2.4, 4.0)
	Sparkle.burst(get_parent(), global_position + Vector3.DOWN * (size.y - 0.1), {"mask": "wolke", "color": Color(0.8, 0.74, 0.7, 0.4), "amount": 16, "life": 0.8, "size": 0.8, "speed": 2.0, "spread": 85.0, "drag": 3.0, "area": Vector3(size.x * 0.45, 0.05, 0.3), "grow": true})


## Solange jemand in der Öffnung steht, bleibt die Tür unten.
func _someone_above() -> bool:
	return get_tree().get_nodes_in_group("players").any(func(p: Player) -> bool:
		var way := p.global_position - global_position
		return absf(way.x) <= size.x / 2.0 + 0.35 and absf(way.z) <= size.z / 2.0 + 0.35)
