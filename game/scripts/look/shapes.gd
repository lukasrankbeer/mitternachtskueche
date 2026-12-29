class_name Shapes
extends RefCounted
## Einfache Formen aus Code, damit alles zusammenpasst.


static func add(parent: Node3D, mesh: Mesh, material: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)
	return instance


static func paint(color: Color, roughness := 0.7, glow := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material


static func box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func tube(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 32
	return mesh


static func ring(inner: float, outer: float) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	return mesh


static func ball(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return mesh


## Flache Scheibe mit beliebigem Umriss, zum Beispiel ein Stern. Der Umriss liegt in x und z.
static func slab(outline: PackedVector2Array, height: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var corners := Geometry2D.triangulate_polygon(outline)
	for i in corners:
		tool.add_vertex(Vector3(outline[i].x, height, outline[i].y))
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		for at: Vector3 in [Vector3(a.x, 0, a.y), Vector3(a.x, height, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, 0, b.y), Vector3(a.x, height, a.y), Vector3(b.x, height, b.y)]:
			tool.add_vertex(at)
	tool.generate_normals()
	return tool.commit()


static func star(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 10:
		points.append(Vector2.UP.rotated(i * TAU / 10.0) * radius * (1.0 if i % 2 == 0 else 0.52))
	return points


static func heart(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 28:
		var t := i * TAU / 28.0
		points.append(Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))) * radius / 16.0)
	return points
