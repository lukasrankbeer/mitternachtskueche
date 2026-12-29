extends SceneTree
## Rechnet die Bildfolgen und Einzelbilder für Effekseer: tools/godot/Godot_v4.8-stable_win64_console.exe --path game --windowed --resolution 320x200 -s <ganzer Pfad>/tools_src/texturen/bildfolgen.gd

const BILDER := ["flammen", "rauch", "platsch", "flocke", "splitter", "tropfen", "herz", "strich", "popcorn", "blase", "schnipsel", "welle", "strahlen", "note"]


func _initialize() -> void:
	_run()


func _run() -> void:
	var here := (get_script() as Script).resource_path.get_base_dir()
	var view := SubViewport.new()
	view.size = Vector2i(2048, 2048)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var sheet := ColorRect.new()
	sheet.size = view.size
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = FileAccess.get_file_as_string(here.path_join("bildfolgen.gdshader"))
	sheet.material = paint
	view.add_child(sheet)
	root.add_child(view)
	for i in BILDER.size():
		paint.set_shader_parameter("art", i)
		for wait in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		var size := 1024 if i < 3 else 256
		image.resize(size, size, Image.INTERPOLATE_LANCZOS)
		image.fix_alpha_edges()
		image.save_png(ProjectSettings.globalize_path("res://effects/Texture/") + BILDER[i] + ".png")
	quit()
