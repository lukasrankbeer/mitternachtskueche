@tool
class_name Block
extends StaticBody3D
## Fester Quader zum Bauen der Räume. Der Ursprung liegt in der Mitte der Oberseite.

const WORLD_LAYER := 1
const INVISIBLE_LAYER := 4

@export var size := Vector3.ONE:
	set(value):
		size = value
		_build()
@export var color := Color("574479"):
	set(value):
		color = value
		_build()
## Unsichtbare Wand: hält Figuren auf, wird aber nicht gezeichnet.
@export var invisible := false:
	set(value):
		invisible = value
		_build()

var mesh_instance: MeshInstance3D
var _shape: CollisionShape3D


static func make(block_size: Vector3, top_center: Vector3) -> Block:
	var block := Block.new()
	block.size = block_size
	block.position = top_center
	return block


func _ready() -> void:
	_build()


func _build() -> void:
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = CollisionShape3D.new()
		mesh_instance = MeshInstance3D.new()
		add_child(_shape)
		add_child(mesh_instance)
	collision_layer = INVISIBLE_LAYER if invisible else WORLD_LAYER
	collision_mask = 0
	var box := BoxShape3D.new()
	box.size = size
	_shape.shape = box
	_shape.position.y = -size.y / 2.0
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	mesh.material = material
	mesh_instance.mesh = mesh
	mesh_instance.position.y = -size.y / 2.0
	mesh_instance.visible = not invisible
