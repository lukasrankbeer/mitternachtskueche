class_name HeatFront
extends Node3D
## Glühende Luft, die von hinten nachrückt. Wen sie erreicht, der bringt beide zum Kontrollpunkt zurück.

signal caught

const SPEED := 1.3
const FAST := 5.0
## Weiter fällt sie nicht zurück, sonst wäre die Flucht keine.
const MAX_LEAD := 22.0

var running := false


func place(z: float) -> void:
	position.z = z
	running = false


func _physics_process(delta: float) -> void:
	var players := get_tree().get_nodes_in_group("players").filter(func(p: Player) -> bool: return not p.fallen)
	if not running or players.is_empty():
		return
	var last: float = players.map(func(p: Player) -> float: return p.position.z).max()
	position.z -= (FAST if position.z - last > MAX_LEAD else SPEED) * delta
	if last > position.z:
		running = false
		caught.emit()
