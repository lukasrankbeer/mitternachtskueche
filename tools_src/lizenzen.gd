extends SceneTree
## Schreibt die Lizenztexte der Godot Engine und aller Teile darin, auch Jolt. Aufruf in bauen.sh, Ziel als Argument.


func _initialize() -> void:
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	file.store_line("Dieses Spiel nutzt die Godot Engine.\n\n%s\n\nEnthaltene Teile\n================\n" % Engine.get_license_text())
	for part: Dictionary in Engine.get_copyright_info():
		file.store_line(part.name)
		for piece: Dictionary in part.parts:
			for who: String in piece.copyright:
				file.store_line("  (c) " + who)
			file.store_line("  Lizenz: " + piece.license)
		file.store_line("")
	file.store_line("Lizenztexte\n===========\n")
	var texts := Engine.get_license_info()
	for title: String in texts:
		file.store_line("%s\n\n%s\n" % [title, texts[title]])
	file.close()
	quit()
