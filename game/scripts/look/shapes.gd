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
	elif glow <= 0.0:
		# Nichts ist ganz glatt: feine Glasur mit Poren, von drei Seiten aufgetragen.
		material.albedo_color = Color(color.r * 1.35, color.g * 1.35, color.b * 1.35)
		material.albedo_texture = Stoff.ton("keramik")
		material.normal_enabled = true
		material.normal_texture = Stoff.relief("keramik")
		material.normal_scale = 0.7
		material.uv1_triplanar = true
		material.uv1_scale = Vector3.ONE * 0.8
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material


## Kein Ding hat messerscharfe Kanten. In der Rundung fängt sich das Licht, erst das macht die Form sichtbar.
static func box(size: Vector3) -> ArrayMesh:
	return round_box(size, 0.06)


const _BEVEL := 3
static var _boxes: Dictionary[Array, ArrayMesh] = {}


static func let_go() -> void:
	_boxes.clear()


## Quader mit runden Kanten. Die Flächen bleiben eben, nur der Rand ist feiner unterteilt.
static func round_box(size: Vector3, radius: float) -> ArrayMesh:
	var r := minf(radius, minf(size.x, minf(size.y, size.z)) * 0.3)
	var key := [size, r]
	if _boxes.has(key):
		return _boxes[key]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var order := PackedInt32Array()
	var half := size / 2.0
	var core := half - Vector3.ONE * r
	var many := 2 * (_BEVEL + 1)
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for side: float in [-1.0, 1.0]:
			var first := points.size()
			for i in many:
				for j in many:
					var at := Vector3.ZERO
					at[axis] = side * half[axis]
					at[u] = _bevel_step(i, core[u], r)
					at[v] = _bevel_step(j, core[v], r)
					var inside := at.clamp(-core, core)
					var out := (at - inside).normalized()
					points.append(inside + out * r)
					normals.append(out)
			for i in many - 1:
				for j in many - 1:
					var a := first + i * many + j
					var corners := [a, a + many, a + 1, a + 1, a + many, a + many + 1]
					if side > 0.0:
						corners.reverse()
					order.append_array(PackedInt32Array(corners))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_boxes[key] = mesh
	return mesh


## Gleichmäßige Winkel in der Rundung, dazwischen die ebene Fläche.
static func _bevel_step(i: int, core: float, r: float) -> float:
	var out := i - _BEVEL - 1 if i > _BEVEL else _BEVEL - i
	return (1.0 if i > _BEVEL else -1.0) * (core + r * tan(PI / 4.0 * out / _BEVEL))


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
