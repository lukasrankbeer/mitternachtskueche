@tool
class_name Block
extends StaticBody3D
## Fester Quader zum Bauen der Räume. Der Ursprung liegt in der Mitte der Oberseite.

const WORLD_LAYER := 1
const INVISIBLE_LAYER := 4
## Textur und wie viele Meter eine Kachel deckt.
const SURFACES := [["holz", 4.0], ["fliese", 4.0], ["zucker", 2.6], ["keramik", 3.0], ["metall", 3.5], ["toast", 2.2], ["stein", 4.0], ["papier", 2.4],
	["kohle", 4.0], ["glut", 3.2], ["reif", 3.4]]
## Wie rund die Kanten je Oberfläche sind.
const EDGES := [0.1, 0.08, 0.17, 0.15, 0.09, 0.2, 0.08, 0.05, 0.1, 0.1, 0.12]
const SURFACE := preload("res://scripts/look/block.gdshader")

@export var size := Vector3.ONE:
	set(value):
		size = value
		_build()
@export var color := Color("764538"):
	set(value):
		color = value
		_build()
@export_enum("Holz", "Fliesen", "Zucker", "Keramik", "Metall", "Toast", "Stein", "Papier", "Kohle", "Glut", "Reif") var pattern := 0:
	set(value):
		pattern = value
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
	mesh_instance.visible = not invisible
	mesh_instance.position.y = -size.y / 2.0
	if invisible:
		mesh_instance.mesh = null
		return
	mesh_instance.mesh = Shapes.round_box(size, EDGES[pattern])
	var material := ShaderMaterial.new()
	material.shader = SURFACE
	material.set_shader_parameter("color", color)
	material.set_shader_parameter("size", size)
	material.set_shader_parameter("ton", Stoff.ton(SURFACES[pattern][0]))
	material.set_shader_parameter("relief", Stoff.relief(SURFACES[pattern][0]))
	material.set_shader_parameter("tile", SURFACES[pattern][1])
	material.set_shader_parameter("ember", 0.9 if SURFACES[pattern][0] == "glut" else 0.0)
	material.set_shader_parameter("reif", Stoff.ton("reif"))
	material.set_shader_parameter("rauschen", Stoff.mask("rauschen"))
	mesh_instance.material_override = material
