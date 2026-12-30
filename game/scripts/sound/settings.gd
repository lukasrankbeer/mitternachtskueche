class_name Settings
extends RefCounted
## Fortschritt, Lautstärke und Tasten. Liegt im Benutzerordner von Godot.

static var path := "user://spielstand.cfg"
static var _file: ConfigFile
## Der echte Spielstand, solange in eine Kopie geschrieben wird.
static var _original := ""
## Was beim Verlassen der Kopie verfällt. Alles andere sind Einstellungen und bleibt.
const PROGRESS := ["spiel", "sterne", "enten", "zeiten", "wachstum"]
## Steigt bei jeder Änderung, damit Abgeleitetes neu gerechnet wird.
static var version := 0


static func value(section: String, key: String, fallback: Variant) -> Variant:
	return _open().get_value(section, key, fallback)


static func store(section: String, key: String, new_value: Variant) -> void:
	version += 1
	_open().set_value(section, key, new_value)
	_file.save(path)


static func keys(section: String) -> PackedStringArray:
	return _open().get_section_keys(section) if _open().has_section(section) else PackedStringArray()


static func erase(section: String) -> void:
	version += 1
	if _open().has_section(section):
		_file.erase_section(section)
		_file.save(path)


## Für Tests: ein eigener, leerer Spielstand.
static func use_file(new_path: String) -> void:
	version += 1
	path = new_path
	_original = ""
	_file = ConfigFile.new()


## Ab hier wird in eine Kopie geschrieben, das Original bleibt, wie es ist.
static func use_copy(new_path: String) -> void:
	_open()
	version += 1
	_original = path
	path = new_path


static func is_copy() -> bool:
	return _original != ""


## Zurück zum echten Spielstand. Lautstärke, Tasten und Hilfen nimmt er mit.
static func leave_copy() -> void:
	if not is_copy():
		return
	var copy := _file
	path = _original
	_original = ""
	_file = null
	version += 1
	for section in copy.get_sections():
		if not section in PROGRESS:
			for key in copy.get_section_keys(section):
				_open().set_value(section, key, copy.get_value(section, key))
	_open().save(path)


static func volume(bus: String) -> float:
	return value("lautstärke", bus, 0.8)


static func set_volume(bus: String, amount: float) -> void:
	store("lautstärke", bus, clampf(amount, 0.0, 1.0))
	apply_volume()


static func apply_volume() -> void:
	for bus: String in ["Musik", "Geräusche"]:
		var index := AudioServer.get_bus_index(bus)
		if index >= 0:
			AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume(bus), 0.0001)))
			AudioServer.set_bus_mute(index, volume(bus) <= 0.0)


static func _open() -> ConfigFile:
	if _file == null:
		_file = ConfigFile.new()
		_file.load(path)
	return _file
