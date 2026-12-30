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


## Jedes Lied im Musikordner gehört zu einem Abschnitt und wiederholt sich ohne Lücke.
func test_own_songs_repeat_without_gap() -> void:
	for song: String in Game.LEVELS + ["titel", "abspann"]:
		var path := Sfx.own_song(song)
		if path == "":
			continue
		Sfx.music("nacht", song)
		await frames(3)
		var node := Sfx._node
		check(Sfx.current_song() == path and node._music.playing, song + " läuft")
		check(node._music.stream.get_length() > 30.0, song + " lesbar")
		var first := node._music
		first.seek(first.stream.get_length() - Sfx.OVERLAP + 0.05)
		for i in 60:
			await frames(1)
			if node._music != first:
				break
		check(node._music != first and node._music.playing, song + " beginnt neu, während das Ende ausklingt")
	Sfx.music("nacht")
	await frames(2)
	check(not Sfx._node._tail.playing, "altes Lied ist weg")
	check(Sfx._node._music.playing, "eingebautes Lied läuft")


## Schritte haben mehrere Aufnahmen oder eine, aber jede gefundene Datei muss es geben.
func test_takes_are_found() -> void:
	var node := Sfx._get_node()
	for title: String in ["landen", "tropfen", "tick", "stern"]:
		node._pick(title)
		for path: String in node._takes[title]:
			check(ResourceLoader.exists(path), path)
	check_eq(node._takes["landen"].size(), 3, "landen")
	check_eq(node._takes["stern"].size(), 1, "stern")
