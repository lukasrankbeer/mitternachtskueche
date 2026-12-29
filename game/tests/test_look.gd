extends TestCase



func test_palette_matches_vault() -> void:
	var path := ProjectSettings.globalize_path("res://").path_join("../myVault/Mitternachtsküche/Look und Farben.md")
	var text := FileAccess.get_file_as_string(path)
	check(text != "", "Notiz gefunden")
	var wanted := {
		"Nacht, Hintergrund": Palette.NIGHT, "Küche, Flächen": Palette.KITCHEN, "Funke, Hitze": Palette.HEAT,
		"Eiswürfel, Kälte": Palette.COLD, "Bosse": Palette.BOSS,
	}
	for role: String in wanted:
		var found := RegEx.create_from_string("\\| %s \\| `(#[0-9A-F]{6})` \\|" % role).search(text)
		check(found != null, "%s steht in der Notiz" % role)
		if found != null:
			check_eq(wanted[role], Color(found.get_string(1)), role)


func test_effects_load() -> void:
	var used: Array[String] = ["funken", "frost", "sprudel", "glut"]
	var finder := RegEx.create_from_string("Efx\\.(?:make|steady|burst|sweep)\\([^,\"]+, \"([a-z_]+)\"")
	for folder: String in ["world", "player", "things", "levels", "look", "hazards", "fun", "riddles"]:
		for file in DirAccess.get_files_at("res://scripts/" + folder):
			if file.ends_with(".gd"):
				for hit in finder.search_all(FileAccess.get_file_as_string("res://scripts/%s/%s" % [folder, file])):
					used.append(hit.get_string(1))
	check(used.size() > 18, "%d gefunden" % used.size())
	for title in used:
		var effect: Resource = load("res://effects/%s.efkefc" % title)
		check(effect != null and effect.is_class("EffekseerEffect"), title)


func test_figure_shows_state() -> void:
	var p: Player = load("res://scenes/player.tscn").instantiate()
	p.set_physics_process(false)
	add_child(p)
	await frames(3)
	check_eq(p.figure.mood, Figure.Mood.NORMAL)
	p.danger.tick(9.0, true)
	await frames(3)
	check_eq(p.figure.mood, Figure.Mood.HELPLESS)
	p.danger.rescue()
	p.power.hold_time = 0.2
	p.power.set_physics_process(false)
	await frames(3)
	check_eq(p.figure.mood, Figure.Mood.POWER)
