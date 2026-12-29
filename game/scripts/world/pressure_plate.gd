class_name PressurePlate
extends Node3D
## Gedrückt, solange eine Figur daraufsteht.

const HALF := 0.9

@onready var _mesh: MeshInstance3D = $Mesh


func _ready() -> void:
	_mesh.material_override = Stoff.paint(Palette.MOON, "keramik", 1.2)


func _physics_process(delta: float) -> void:
	_mesh.position.y = move_toward(_mesh.position.y, 0.02 if is_pressed() else 0.08, delta)


func is_pressed() -> bool:
	return get_tree().get_nodes_in_group("players").any(func(p: Player) -> bool:
		var way := p.global_position - global_position
		return not p.fallen and absf(way.x) <= HALF and absf(way.z) <= HALF and absf(way.y) < 0.3)
