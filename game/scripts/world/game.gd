class_name Game
extends RefCounted
## Reihenfolge der Abschnitte und was schon geschafft ist.

const PRACTICE := -1
const LEVELS: Array[String] = [
	"zuckerdose", "glas", "butterdose", "popcorn", "herdkante", "toaster",
]
const TITLES: Array[String] = [
	"Zuckerdose", "Übergelaufenes Glas", "Butterdose", "Popcornschüssel", "Herdkante", "Der Toaster",
]

static var current := 0
## Kontrollpunkt, an dem der nächste Abschnitt beginnt.
static var start_point := 0


static func unlocked() -> int:
	return clampi(Settings.value("spiel", "offen", 0), 0, LEVELS.size() - 1)


static func has_save() -> bool:
	return Settings.value("spiel", "aktuell", -1) >= 0


static func saved_level() -> int:
	return clampi(Settings.value("spiel", "aktuell", 0), 0, LEVELS.size() - 1)


static func saved_point() -> int:
	return maxi(Settings.value("spiel", "punkt", 0), 0)


static func store_point(number: int) -> void:
	if current != PRACTICE:
		Settings.store("spiel", "punkt", number)


static func scene_path() -> String:
	return "res://scenes/test_room.tscn" if current == PRACTICE \
		else "res://scenes/levels/%s.tscn" % LEVELS[current]


static func choose_figures(level: int, point := 0) -> void:
	current = level
	start_point = point
	_go("res://scenes/start_screen.tscn")


## Weiter am letzten Kontrollpunkt.
static func resume() -> void:
	choose_figures(saved_level(), saved_point())


static func start() -> void:
	if current != PRACTICE:
		Settings.store("spiel", "aktuell", current)
		store_point(start_point)
	_go(scene_path())


static func level_done() -> void:
	if current + 1 >= LEVELS.size():
		Settings.store("spiel", "geschafft", true)
		store_point(0)
		_go("res://scenes/ending.tscn")
		return
	current += 1
	start_point = 0
	Settings.store("spiel", "offen", maxi(unlocked(), current))
	start()


static func to_title() -> void:
	_go("res://scenes/title.tscn")


static func _go(path: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	tree.paused = false
	tree.change_scene_to_file.call_deferred(path)
