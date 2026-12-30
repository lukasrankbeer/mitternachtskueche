@tool
class_name Landscape
extends StaticBody3D
## Hügeliger Boden aus Mehl, Zucker, Schnee oder Krümeln. Der Ursprung liegt in der Mitte auf Höhe der Fläche darunter.

const STEP := 0.3

@export var area := Vector2(10, 8)
## Hügel: x, z, Radius, Höhe. Eine negative Höhe drückt eine Mulde hinein.
@export var bumps: Array[Vector4] = []
@export var color := Color("e9e2d6")
@export var texture := "zucker"


func _ready() -> void:
	collision_layer = Block.WORLD_LAYER
	collision_mask = 0
	var across := ceili(area.x / STEP)
	var along := ceili(area.y / STEP)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for j in along + 1:
		for i in across + 1:
			var x := (float(i) / across - 0.5) * area.x
			var z := (float(j) / along - 0.5) * area.y
			tool.add_vertex(Vector3(x, height_at(x, z), z))
	var wide := across + 1
	for j in along:
		for i in across:
			var a := j * wide + i
			for corner: int in [a, a + 1, a + wide, a + 1, a + wide + 1, a + wide]:
				tool.add_index(corner)
	tool.generate_normals()
	var mesh := tool.commit()
	Shapes.add(self, mesh, Stoff.paint(color, texture, 1.5, 1.3))
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	add_child(shape)


## Zwischen den Hügeln liegt das Gelände knapp unter der festen Fläche und ist nicht zu sehen.
func height_at(x: float, z: float) -> float:
	var sum := 0.0
	for b in bumps:
		var part := clampf(1.0 - Vector2(x - b.x, z - b.y).length() / b.z, 0.0, 1.0)
		sum += b.w * part * part * (3.0 - 2.0 * part)
	var edge := minf(area.x / 2.0 - absf(x), area.y / 2.0 - absf(z))
	sum *= clampf(edge / 0.6, 0.0, 1.0)
	return sum + sin(x * 3.1 + z * 1.7) * sin(z * 2.6 - x) * 0.035 * clampf(sum * 3.0, 0.0, 1.0) - 0.06
