class_name Swing
extends Node3D
## Pendelt sacht. Läuft eine Figur vorbei, schwingt es stärker.

@export var axis := Vector3.RIGHT
var _speed := 0.0
var _angle := 0.0
var _phase := randf() * TAU


func _process(delta: float) -> void:
	for p: Player in get_tree().get_nodes_in_group("players"):
		if not p.fallen and Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length() < 1.3:
			_speed += p.velocity.length() * 0.35 * delta * signf(p.velocity.dot(axis.cross(Vector3.DOWN)) + 0.01)
	_speed += (-_angle * 14.0 - _speed * 0.7) * delta + sin(Time.get_ticks_msec() * 0.0009 + _phase) * 0.06 * delta
	_angle = clampf(_angle + _speed * delta, -0.6, 0.6)
	basis = Basis(axis, _angle)
