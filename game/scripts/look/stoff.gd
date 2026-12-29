class_name Stoff
extends RefCounted
## Texturen aus der Texturbäckerei (tools_src/texturen) und Materialien daraus.

const FOLDER := "res://textures/"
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
	return material
