class_name Handle
extends Node3D
## Hebel oder Stecker: Beide halten gleichzeitig Greifen, dann gibt er nach.

signal pulled

const REACH := 2.2
const PULL_TIME := 1.2

var progress := 0.0
var is_pulled := false


func _ready() -> void:
	add_to_group("resettable")


func _physics_process(delta: float) -> void:
	if is_pulled:
		return
	var holders := get_tree().get_nodes_in_group("players").filter(func(p: Player) -> bool:
		return p.can_act and p.input != null and p.input.held(&"grab") and is_near(p))
	for p: Player in holders:
		p.anchored = true
	progress = move_toward(progress, PULL_TIME if holders.size() == 2 else 0.0, delta)
	if progress >= PULL_TIME:
		is_pulled = true
		Sfx.play("hebel")
		pulled.emit()


func reset() -> void:
	progress = 0.0
	is_pulled = false


func is_near(p: Player) -> bool:
	return p.global_position.distance_to(global_position) <= REACH
