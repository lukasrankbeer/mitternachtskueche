class_name Star
extends Node3D
## Sternenzucker zum Sammeln. Liegt abseits des Wegs und belohnt das Umsehen.

signal collected

const REACH := 0.95

var taken := false


func _physics_process(_delta: float) -> void:
	if taken:
		return
	for p: Player in get_tree().get_nodes_in_group("players"):
		if not p.fallen and p.can_act and p.global_position.distance_to(global_position + Vector3.UP * 0.2) <= REACH:
			taken = true
			visible = false
			collected.emit()
			return
