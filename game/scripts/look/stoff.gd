class_name Stoff
extends RefCounted
## Texturen aus der Texturbäckerei (tools_src/texturen) und Materialien daraus.

const FOLDER := "res://textures/"
const OUTLINE := preload("res://scripts/look/kontur.gdshader")
const FUR := preload("res://scripts/look/fell.gdshader")
const SURFACE := preload("res://scripts/look/stoff.gdshader")


static func ton(title: String) -> Texture2D:
	return load(FOLDER + title + ".png")


static func relief(title: String) -> Texture2D:
	return load(FOLDER + title + "_n.png")


static func mask(title: String) -> Texture2D:
	return load(FOLDER + "maske_" + title + ".png")


## Material für runde oder gedrehte Sachen.
static func paint(color: Color, title: String, tile := 2.0, polish := 1.0, metal := 0.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SURFACE
	material.set_shader_parameter("color", color)
	material.set_shader_parameter("ton", ton(title))
	material.set_shader_parameter("relief", relief(title))
	material.set_shader_parameter("tile", tile)
	material.set_shader_parameter("polish", polish)
	material.set_shader_parameter("metal", metal)
	material.set_shader_parameter("ember", 1.0 if title == "glut" else 0.0)
	return material


## Echtes Fell: die Haut und darüber Schalen aus Haaren. pale: wie hell Bauch und Kinn sind.
static func fur(color: Color, length := 0.09, pale := 0.0, tile := 1.6, shells := 7) -> ShaderMaterial:
	var first: ShaderMaterial
	var last: ShaderMaterial
	for i in shells + 1:
		var material := ShaderMaterial.new()
		material.shader = FUR
		material.set_shader_parameter("color", color)
		material.set_shader_parameter("ton", ton("fell"))
		material.set_shader_parameter("tile", tile)
		material.set_shader_parameter("pale", pale)
		material.set_shader_parameter("long_hair", length)
		material.set_shader_parameter("shell", float(i) / shells)
		if first == null:
			first = material
		else:
			last.next_pass = material
		last = material
	return first


## Kontur um einen Gegenstand: die Rückseite, ein paar Bildpunkte nach außen geschoben. Hebt ab, was man anfassen kann.
static func outline(node: Node3D, color: Color, pixels := 3.0) -> void:
	var line := ShaderMaterial.new()
	line.shader = OUTLINE
	line.set_shader_parameter("color", color)
	line.set_shader_parameter("pixels", pixels)
	for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var paint := part.material_override
		if paint is ShaderMaterial and paint.shader == SURFACE or paint is StandardMaterial3D and paint.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			paint.next_pass = line
