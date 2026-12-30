class_name SoundChoice
extends RefCounted
## Welche Fassung eines Geräuschs gespielt wird. Zum Aussuchen in der Klangwerkstatt.
## Liegt in einer eigenen Datei, damit die Wahl in jedem Abschnitt und unabhängig vom Spielstand gilt.

const FOLDER := "res://sound/auswahl/"
## Kürzel und Name jeder Fassung. Leer: das bisherige Geräusch.
const KINDS := {"": "Bisher", "a": "Echt", "b": "Verspielt", "c": "Zauber"}
const LISTS := {
	"Figuren": {
		"schritt": "Schritte", "sprung": "Springen", "landen": "Landen", "ruf_funke": "Funke ruft", "ruf_eis": "Eiswürfel ruft",
		"greifen": "Aufheben", "ablegen": "Ablegen", "hilflos": "Hilflos", "gerettet": "Gerettet", "sturz": "Abstürzen",
		"schild": "Schutzschild", "klatsch": "Abklatschen", "schnarchen": "Schnarchen",
	},
	"Hitze und Kälte": {
		"frieren": "Zufrieren", "dampf": "Verdampfen", "zischen": "Zischen", "schmelzen": "Schmelzen", "fest": "Fest werden",
		"plopp": "Popcorn ploppt", "knacken": "Glas knackt", "glas": "Glas zerbricht", "platsch": "Platschen", "tropfen": "Tropfen", "gas": "Gasflamme",
	},
	"Fortschritt": {
		"stern": "Sternenzucker", "kontrollpunkt": "Kontrollpunkt", "geschafft": "Abschnitt geschafft", "raetsel": "Rätsel gelöst",
		"stufe": "Stufe gestiegen", "zaehlen": "Punkte zählen", "hinweis": "Hinweis", "falsch": "Falsch", "tor": "Tor und Feier",
	},
	"Mechanik": {
		"einrasten": "Einrasten", "hebel": "Hebel", "schalter": "Schalter", "gleiten": "Block gleitet", "rollen": "Rollen", "ton": "Töne im Rätsel",
	},
	"Tiere und Uhr": {
		"quak": "Quietscheente", "piep": "Maus", "schnurren": "Katze schnurrt", "miau": "Katze miaut", "fauchen": "Katze faucht", "kuckuck": "Kuckuck",
	},
	"Toaster": {
		"toaster_warnt": "Warnt", "toaster_schiesst": "Schießt", "toaster_huepft": "Hüpft", "toaster_schlaeft": "Schläft ein", "toast": "Toast landet",
	},
	"Kühlschrank und Frostbart": {
		"wind": "Windstoß", "weggeweht": "Weggeweht", "schneeball": "Schneeball", "frostbart_holt_luft": "Holt Luft",
		"frostbart_wirft": "Wirft", "frostbart_brummt": "Brummt", "frostbart_gaehnt": "Gähnt",
	},
	"Menü": {"klick": "Klick", "tick": "Auswahl wandert", "wusch": "Szenenwechsel"},
}

static var path := "user://klangwahl.cfg"
static var _file: ConfigFile
static var _names := {}


## Die fünf Rätseltöne gehören zusammen.
static func group_of(title: String) -> String:
	return "ton" if title.length() == 4 and title.begins_with("ton") else title


static func chosen(group: String) -> String:
	var kind: String = _open().get_value("klang", group, "")
	return kind if kind in KINDS else ""


static func choose(group: String, kind: String) -> void:
	_open().set_value("klang", group, kind)
	_file.save(path)


static func choose_all(kind: String) -> void:
	for group in groups():
		_open().set_value("klang", group, kind)
	_file.save(path)


static func groups() -> Array:
	_collect()
	return _names.keys()


static func name_of(group: String) -> String:
	_collect()
	return _names.get(group, group)


## Alle Aufnahmen der gewählten Fassung. Fehlt sie, gilt das bisherige Geräusch.
static func files(title: String) -> Array[String]:
	var found: Array[String] = []
	var kind := chosen(group_of(title))
	if kind != "":
		for take: String in ["", "2", "3", "4"]:
			var file := "%s%s_%s%s.wav" % [FOLDER, title, kind, take]
			if not ResourceLoader.exists(file):
				break
			found.append(file)
	if found.is_empty() and ResourceLoader.exists(Sfx.FOLDER + title + ".wav"):
		found.append(Sfx.FOLDER + title + ".wav")
	return found


## Für Tests: eine eigene, leere Auswahl.
static func use_file(new_path: String) -> void:
	path = new_path
	_file = ConfigFile.new()


static func _open() -> ConfigFile:
	if _file == null:
		_file = ConfigFile.new()
		_file.load(path)
	return _file


static func _collect() -> void:
	if _names.is_empty():
		for list: Dictionary in LISTS.values():
			_names.merge(list)
