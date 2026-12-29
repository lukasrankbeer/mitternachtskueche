extends TestCase


## Jedes Geräusch, das irgendwo im Code vorkommt, gibt es auch als Datei.
func test_every_sound_exists() -> void:
	var finder := RegEx.create_from_string("Sfx\\.play(?:\\.bind)?\\((?:\"([a-z_]+)\")?(?:.*else \"([a-z_]+)\")?|: \"([a-z]+)\",? ?(?=.*Reaction|$)")
	var found := 0
	for folder: String in ["world", "player", "things", "levels", "look", "hazards", "fun"]:
		for file in DirAccess.get_files_at("res://scripts/" + folder):
			if not file.ends_with(".gd"):
				continue
			for hit in finder.search_all(FileAccess.get_file_as_string("res://scripts/%s/%s" % [folder, file])):
				for i in [1, 2]:
					if hit.get_string(i) != "":
						found += 1
						check(ResourceLoader.exists("res://sound/%s.wav" % hit.get_string(i)), hit.get_string(i))
	check(found > 20, "%d gefunden" % found)
	for title: String in ["frieren", "dampf", "schmelzen", "fest", "stern", "schritt", "landen", "zischen", "plopp", "knacken", "glas", "nacht", "titel", "flucht", "boss"]:
		check(ResourceLoader.exists("res://sound/%s.wav" % title), title)


func test_music_loops_and_volume() -> void:
	Sfx.music("nacht")
	await frames(3)
	check(Sfx._node._music.playing, "spielt")
	check_eq((Sfx._node._music.stream as AudioStreamWAV).loop_mode, AudioStreamWAV.LOOP_FORWARD)
	Settings.set_volume("Musik", 0.0)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Musik")), "stumm")
	Settings.set_volume("Musik", 0.8)
