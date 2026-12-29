@tool
class_name Prop
extends Node3D
## Küchenkulisse aus einfachen Formen. Nur zum Anschauen, ohne Kollision.

enum Shape { CUP, BOWL, GLASS, WINDOW, SPOON, JAR, PAN, PLUG, SHELF, CUBES, MILK, BOTTLE, EGGS, CARROT, RACK }

const CERAMIC := Color("6fa6c9")

@export var shape := Shape.CUP:
	set(value):
		shape = value
		_build()
@export var size := 1.0:
	set(value):
		size = value
		_build()
@export var color := CERAMIC:
	set(value):
		color = value
		_build()


func _ready() -> void:
	_build()


func _build() -> void:
	if not is_inside_tree():
		return
	for old in get_children():
		old.free()
	var skin := Stoff.paint(color, "keramik", 2.0)
	match shape:
		Shape.CUP:
			_add(Shapes.tube(1.0, 0.8, 1.9), skin, Vector3(0, 0.95, 0))
			_add(Shapes.ring(0.88, 1.08), Shapes.paint(color.lightened(0.25)), Vector3(0, 1.9, 0))
			_add(Shapes.tube(0.88, 0.88, 0.02), Shapes.paint(Color("3b211c")), Vector3(0, 1.88, 0))
			_add(Shapes.ring(0.38, 0.58), skin, Vector3(0.95, 1.0, 0)).rotation.x = PI / 2.0
		Shape.BOWL:
			_add(Shapes.tube(1.25, 0.7, 1.3), skin, Vector3(0, 0.65, 0))
			_add(Shapes.ring(1.12, 1.34), Shapes.paint(color.lightened(0.25)), Vector3(0, 1.3, 0))
			_add(Shapes.ball(1.1), Shapes.paint(Color("f7efe6")), Vector3(0, 1.0, 0)).scale.y = 0.55
		Shape.GLASS:
			_add(Shapes.tube(0.85, 0.65, 2.4), Shapes.paint(Color(0.62, 0.71, 0.9, 0.22), 0.05), Vector3(0, 1.2, 0))
			_add(Shapes.tube(0.74, 0.62, 1.2), Shapes.paint(Color(0.25, 0.62, 0.85, 0.6), 0.1), Vector3(0, 0.65, 0))
			_add(Shapes.ring(0.79, 0.9), Shapes.paint(Color(0.8, 0.88, 1.0, 0.6), 0.05), Vector3(0, 2.4, 0))
		Shape.WINDOW:
			var frame := Stoff.paint(Color("aa6650"), "holz", 1.5)
			_add(Shapes.box(Vector3(3.0, 2.4, 0.05)), Shapes.paint(Color("26506a"), 0.9, 0.5), Vector3.ZERO)
			_add(Shapes.tube(0.42, 0.42, 0.04), Shapes.paint(Color("f4efcf"), 0.9, 0.9), Vector3(0.7, 0.5, 0.05)).rotation.x = PI / 2.0
			for star: Vector2 in [Vector2(-1.1, 0.8), Vector2(-0.5, 0.3), Vector2(-0.9, -0.4), Vector2(0.4, -0.5), Vector2(1.2, -0.2), Vector2(0.1, 0.9)]:
				_add(Shapes.ball(0.035), Shapes.paint(Color("f4efcf"), 0.9, 1.0), Vector3(star.x, star.y, 0.05))
			for side: float in [-1.0, 1.0]:
				_add(_curtain_mesh(Vector2(0.95, 2.5)), _curtain(), Vector3(side * 1.25, 0.1, 0.42))
			_add(Shapes.tube(0.05, 0.05, 3.9), Stoff.paint(Color("a4b7c2"), "metall", 1.0, 0.8, 0.5), Vector3(0, 1.38, 0.42)).rotation.z = PI / 2.0
			for y: float in [-1.25, 0.0, 1.25]:
				_add(Shapes.box(Vector3(3.3, 0.14 if y == 0.0 else 0.24, 0.24)), frame, Vector3(0, y, 0.08))
			for x: float in [-1.6, 0.0, 1.6]:
				_add(Shapes.box(Vector3(0.14 if x == 0.0 else 0.24, 2.7, 0.24)), frame, Vector3(x, 0, 0.08))
		Shape.SPOON:
			var metal := Stoff.paint(Color("a4b7c2"), "metall", 1.5, 0.8, 0.5)
			_add(Shapes.box(Vector3(0.22, 0.1, 4.0)), metal, Vector3(0, 0.1, 1.0))
			_add(Shapes.ball(0.6), metal, Vector3(0, 0.12, -1.5)).scale = Vector3(1, 0.25, 1.4)
		Shape.JAR:
			_add(Shapes.tube(0.9, 1.0, 2.0), skin, Vector3(0, 1.0, 0))
			_add(Shapes.tube(0.6, 0.9, 0.4), skin, Vector3(0, 2.2, 0))
			_add(Shapes.tube(0.7, 0.7, 0.3), Stoff.paint(Color("a06a50"), "holz", 1.0), Vector3(0, 2.5, 0))
		Shape.PAN:
			_add(Shapes.tube(1.5, 1.35, 1.1), Stoff.paint(color.darkened(0.35), "metall", 2.0), Vector3(0, 0.55, 0))
			_add(Shapes.ring(1.4, 1.56), Stoff.paint(Color("a4b7c2"), "metall", 1.5, 0.8, 0.5), Vector3(0, 1.1, 0))
			_add(Shapes.box(Vector3(0.3, 0.18, 2.2)), Shapes.paint(Color("3b211c")), Vector3(0, 0.95, 2.4))
		Shape.SHELF:
			_add(Shapes.box(Vector3(5.0, 0.2, 1.4)), Stoff.paint(Color("935744"), "holz", 2.0), Vector3.ZERO)
			for i in 4:
				var tone := [CERAMIC, Color("c23b2a"), Color("b57862"), Color("e0a860")][i] as Color
				_add(Shapes.tube(0.38, 0.42, 0.9), Stoff.paint(tone, "keramik", 1.0), Vector3(-1.8 + i * 1.2, 0.55, 0))
		Shape.CUBES:
			var sugar := Stoff.paint(Color("e4dcd2"), "zucker", 1.2)
			for at: Vector3 in [Vector3(0, 0.45, 0), Vector3(0.95, 0.45, 0.1), Vector3(0.45, 1.35, 0.05)]:
				_add(Figure._rounded_box(Vector3.ONE * 0.88, 0.08), sugar, at).rotation.y = at.x * 0.4
		Shape.MILK:
			_add(Figure._rounded_box(Vector3(1.5, 2.4, 1.5), 0.08), Stoff.paint(Color("dfe6f2"), "papier", 1.6), Vector3(0, 1.2, 0))
			_add(Shapes.box(Vector3(1.53, 0.8, 1.53)), Stoff.paint(Color("4b6fb8"), "papier", 1.2), Vector3(0, 0.95, 0))
			var roof := PrismMesh.new()
			roof.size = Vector3(1.5, 0.8, 1.5)
			_add(roof, Stoff.paint(Color("dfe6f2"), "papier", 1.6), Vector3(0, 2.8, 0))
			_add(Shapes.box(Vector3(0.1, 0.35, 1.5)), Stoff.paint(Color("4b6fb8"), "papier", 1.2), Vector3(0, 3.3, 0))
		Shape.BOTTLE:
			_add(Shapes.tube(0.55, 0.6, 2.2), Shapes.paint(Color(color, 0.75), 0.05, 0.08), Vector3(0, 1.1, 0))
			_add(Shapes.tube(0.2, 0.55, 0.8), Shapes.paint(Color(color, 0.75), 0.05, 0.08), Vector3(0, 2.6, 0))
			_add(Shapes.tube(0.22, 0.22, 0.35), Stoff.paint(Color("c23b2a"), "metall", 0.8, 0.7, 0.4), Vector3(0, 3.1, 0))
			_add(Shapes.tube(0.61, 0.63, 0.9), Stoff.paint(Color("e4dcd2"), "papier", 1.2), Vector3(0, 1.1, 0))
		Shape.EGGS:
			_add(Figure._rounded_box(Vector3(4.2, 0.6, 1.6), 0.15), Stoff.paint(Color("749bb4"), "papier", 1.4), Vector3(0, 0.3, 0))
			for i in 8:
				_add(Shapes.ball(0.4), Stoff.paint(Color("e8d2b8") if i % 3 else Color("f4efe6"), "keramik", 1.0), Vector3((i % 4 - 1.5) * 1.0, 0.75, 0.38 if i < 4 else -0.38)).scale.y = 1.25
		Shape.CARROT:
			_add(Shapes.tube(0.5, 0.06, 3.4), Stoff.paint(Color("e8813a"), "stein", 1.4), Vector3(0, 0.45, 0)).rotation.x = PI / 2.0
			for i in 5:
				_add(Shapes.tube(0.02, 0.09, 1.3), Shapes.paint(Color("4f9a5c")), Vector3((i - 2) * 0.16, 0.7, 2.2)).rotation = Vector3(1.1, 0, (i - 2) * -0.2)
		Shape.RACK:
			var wire := Stoff.paint(Color("a9b8d4"), "metall", 1.5, 0.8, 0.6)
			for i in 9:
				_add(Shapes.box(Vector3(0.07, 0.07, 3.0)), wire, Vector3((i - 4) * 0.7, 0, 0))
			for z: float in [-1.5, 1.5]:
				_add(Shapes.box(Vector3(5.8, 0.1, 0.1)), wire, Vector3(0, 0, z))
		Shape.PLUG:
			_add(Shapes.box(Vector3(2, 2, 0.2)), skin, Vector3.ZERO)
	scale = Vector3.ONE * size


static func _curtain_mesh(extent: Vector2) -> PlaneMesh:
	var mesh := PlaneMesh.new()
	mesh.orientation = PlaneMesh.FACE_Z
	mesh.size = extent
	mesh.subdivide_width = 16
	mesh.subdivide_depth = 16
	return mesh


static func _curtain(check := Color.TRANSPARENT) -> ShaderMaterial:
	var cloth := ShaderMaterial.new()
	cloth.shader = load("res://scripts/look/vorhang.gdshader")
	cloth.set_shader_parameter("leinen", Stoff.ton("leinen"))
	cloth.set_shader_parameter("leinen_n", Stoff.relief("leinen"))
	cloth.set_shader_parameter("maske", Stoff.mask("spitze"))
	if check.a > 0.0:
		cloth.set_shader_parameter("karo", true)
		cloth.set_shader_parameter("color", check)
	return cloth


func _add(mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	return Shapes.add(self, mesh, material, at)
