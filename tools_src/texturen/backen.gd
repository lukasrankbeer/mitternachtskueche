extends SceneTree
## Rechnet alle Texturen neu: tools/godot/Godot_v4.8-stable_win64_console.exe --path game -s ../tools_src/texturen/backen.gd
## Mit -- name name nur diese.
## Danach im Editor oder mit test.sh importieren.

const OBERFLAECHEN := {
	"holz": 9.0, "fliese": 12.0, "zucker": 7.0, "keramik": 8.0, "metall": 5.0, "toast": 9.0,
	"stein": 6.0, "papier": 7.0, "kaese": 16.0, "butter": 14.0, "wellen": 26.0, "eis": 8.0,
	"glut": 14.0, "reif": 9.0, "kohle": 10.0, "leinen": 7.0, "fell": 8.0,
}
const MASKEN := ["kaffeerand", "spritzer", "kruemel", "mehl", "risse", "wolke", "glitzer", "punkt", "blatt", "spitze",
	"fensterlicht", "spinnennetz", "ring", "tapser", "rauschen", "flocke", "flammen", "zapfen"]

var _view: SubViewport
var _paint: ShaderMaterial


func _initialize() -> void:
	_run()


func _run() -> void:
	var here := (get_script() as Script).resource_path.get_base_dir()
	var out := ProjectSettings.globalize_path("res://textures/")
	_view = SubViewport.new()
	_view.size = Vector2i(2048, 2048)
	_view.transparent_bg = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var sheet := ColorRect.new()
	sheet.size = _view.size
	_paint = ShaderMaterial.new()
	_paint.shader = Shader.new()
	_paint.shader.code = FileAccess.get_file_as_string(here.path_join("backen.gdshader"))
	sheet.material = _paint
	_view.add_child(sheet)
	root.add_child(_view)
	for i in OBERFLAECHEN.size():
		var title: String = OBERFLAECHEN.keys()[i]
		await _bake(i, 0, 1.0, 1024, out + title + ".png")
		await _bake(i, 1, OBERFLAECHEN[title], 1024, out + title + "_n.png")
	for i in MASKEN.size():
		await _bake(i, 2, 1.0, 512, out + "maske_" + MASKEN[i] + ".png")
	quit()


func _bake(kind: int, output: int, relief: float, size: int, path: String) -> void:
	var only := OS.get_cmdline_user_args()
	if not only.is_empty() and not path.get_file().get_basename().trim_suffix("_n").trim_prefix("maske_") in only:
		return
	_paint.set_shader_parameter("art", kind)
	_paint.set_shader_parameter("ausgabe", output)
	_paint.set_shader_parameter("relief", relief)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := _view.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(size, size, Image.INTERPOLATE_BILINEAR)
	image.save_png(path)
	print(path.get_file())
