class_name DevNotes
extends RefCounted
## Urteile zu Klängen, Welten und Stellen. Liegt im Projekt unter entwickler/ergebnis, nicht im Spielstand.
## Bewertung.md daneben ist dasselbe zum Lesen.

const VERDICTS := {1: "gefällt", -1: "gefällt nicht", 0: "offen"}

static var root := ProjectSettings.globalize_path("res://").path_join("../entwickler").simplify_path()
static var folder := root + "/ergebnis"
static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder + "/notizen.json")) if FileAccess.file_exists(folder + "/notizen.json") else null
		_data = read if read is Dictionary else {}
		_data.merge({"klang": {}, "welten": {}, "stellen": [], "hall": 0.0, "hell": 1.0})
	return _data


## Eintrag zu einem Klang oder einer Welt. Nur zum Lesen, Änderungen über put.
static func about(part: String, key: String) -> Dictionary:
	return data()[part].get(key, {})


static func put(part: String, key: String, what: String, value: Variant) -> void:
	data()[part].get_or_add(key, {})[what] = value
	save()


static func forget(part: String, key: String) -> void:
	data()[part].erase(key)
	save()


static func spots() -> Array:
	return data().stellen


static func add_spot(level: String, point: int, at: Vector3, verdict: int, words: String, picture: Image, blick := []) -> Dictionary:
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", " ")
	var number := 1
	while spots().any(func(s: Dictionary) -> bool: return s.name == "%s %s %d" % [stamp, level, number]):
		number += 1
	var spot := {"name": "%s %s %d" % [stamp, level, number], "welt": level, "punkt": point, "ort": [at.x, at.y, at.z], "urteil": verdict, "notiz": words, "bild": "", "blick": blick}
	if picture != null:
		DirAccess.make_dir_recursive_absolute(folder + "/bilder")
		spot.bild = "bilder/%s.jpg" % spot.name
		picture.save_jpg(folder + "/" + spot.bild, 0.85)
	spots().append(spot)
	save()
	return spot


static func remove_spot(spot: Dictionary) -> void:
	spots().erase(spot)
	if spot.bild != "":
		DirAccess.remove_absolute(folder + "/" + spot.bild)
	save()


static func save() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	_write("notizen.json", JSON.stringify(data(), "\t"))
	_write("Bewertung.md", report())


static func _write(file: String, text: String) -> void:
	var out := FileAccess.open(folder + "/" + file, FileAccess.WRITE)
	if out == null:
		push_error("Nicht speicherbar: %s/%s" % [folder, file])
		return
	out.store_string(text)


static func report() -> String:
	var lines: Array[String] = ["# Bewertung", "", "Geschrieben von der Entwicklerseite. Änderungen hier gehen beim nächsten Speichern verloren.", "", "## Klänge", ""]
	if data().hall > 0.0 or data().hell < 1.0:
		lines.append("- **Alle Geräusche:** Hall %d %%, Helligkeit %d %%" % [roundi(data().hall * 100), roundi(data().hell * 100)])
	for key: String in data().klang:
		var about_it: Dictionary = data().klang[key]
		var parts: Array[String] = []
		if about_it.get("fassung", "") != "":
			parts.append("Fassung %s" % SoundLab.KINDS[about_it.fassung])
		if about_it.get("laut", 0.0) != 0.0:
			parts.append("%+d dB" % about_it.laut)
		if about_it.get("hoch", 0.0) != 0.0:
			parts.append("%+d Halbtöne" % about_it.hoch)
		_add_line(lines, "%s (`%s`)" % [SoundLab.name_of(key), key], about_it, parts)
	lines.append_array(["", "## Welten", ""])
	for key: String in data().welten:
		_add_line(lines, _title(key), data().welten[key], [])
	lines.append_array(["", "## Stellen", ""])
	for spot: Dictionary in spots():
		_add_line(lines, "%s, Punkt %d, Ort (%.1f, %.1f, %.1f)" % [_title(spot.welt), spot.punkt + 1, spot.ort[0], spot.ort[1], spot.ort[2]], spot,
			(["im Flug"] if not spot.get("blick", []).is_empty() else []) + (["![](<%s>)" % spot.bild] if spot.bild != "" else []))
	return "\n".join(lines) + "\n"


static func _add_line(lines: Array[String], title: String, about_it: Dictionary, parts: Array) -> void:
	var verdict: int = int(about_it.get("urteil", 0))
	var words: String = about_it.get("notiz", "")
	if verdict == 0 and words == "" and parts.is_empty():
		return
	lines.append("- **%s:** %s" % [title, ", ".join([VERDICTS[verdict]] + parts + ([words] if words != "" else []))])


static func _title(level: String) -> String:
	var number := Game.LEVELS.find(level)
	return Game.TITLES[number] if number >= 0 else "Übungsraum"
