@tool
class_name Step
extends Block
## Steht im Boden und fährt hoch, solange die Platte gedrückt ist. Nimmt mit, wer daraufsteht.

const LOWERED := -0.1
const TRAVEL_SPEED := 2.0

@export var raised_height := 1.0

var raised := false
## Höhe des Bodens, in dem sie steckt.
var _ground := 0.0


func _ready() -> void:
	super()
	_ground = position.y - LOWERED


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var before := position.y
	position.y = move_toward(before, _ground + (raised_height if raised else LOWERED), TRAVEL_SPEED * delta)
	if position.y > before:
		_carry()


func _carry() -> void:
	for p: Player in get_tree().get_nodes_in_group("players"):
		var way := p.global_position - global_position
		if absf(way.x) <= size.x / 2.0 and absf(way.z) <= size.z / 2.0 and way.y < 0.0 and way.y > -0.3:
			p.global_position.y = global_position.y + 0.01
			p.velocity.y = maxf(p.velocity.y, 0.0)
