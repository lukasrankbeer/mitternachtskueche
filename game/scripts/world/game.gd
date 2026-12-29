class_name Game
extends RefCounted
## Reihenfolge der Abschnitte und was schon geschafft ist.

const PRACTICE := -1
## Sternenzucker je Abschnitt.
const STARS := 10
const LEVELS: Array[String] = [
	"zuckerdose", "glas", "butterdose", "popcorn", "vorratsschrank", "herdkante", "toaster",
]
const TITLES: Array[String] = [
	"Zuckerdose", "Übergelaufenes Glas", "Butterdose", "Popcornschüssel", "Der Vorratsschrank", "Herdkante", "Der Toaster",
]

static var current := 0
## Kontrollpunkt, an dem der nächste Abschnitt beginnt.
static var start_point := 0
## Beim nächsten Start beginnt auch das Sammeln von vorn.
static var _fresh := false


## Der Vorratsschrank kam später dazu. In älteren Spielständen rückt alles ab Abschnitt 5 eins weiter.
static func upgrade_save() -> void:
	if Settings.value("spiel", "fassung", 1) >= 2:
		return
	for key: String in ["offen", "aktuell"]:
		var number: int = Settings.value("spiel", key, -1)
		if number >= 4:
			Settings.store("spiel", key, number + 1)
	Settings.store("spiel", "fassung", 2)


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


static func has_star(level: int, number: int) -> bool:
	return Settings.value("sterne", LEVELS[level], 0) & (1 << number) != 0 if level != PRACTICE else false


static func store_star(level: int, number: int) -> void:
	if level != PRACTICE:
		Settings.store("sterne", LEVELS[level], Settings.value("sterne", LEVELS[level], 0) | (1 << number))


static func has_duck(level: int) -> bool:
	return level != PRACTICE and Settings.value("enten", LEVELS[level], false)


static func store_duck(level: int) -> void:
	if level != PRACTICE:
		Settings.store("enten", LEVELS[level], true)


static func all_ducks() -> int:
	return range(LEVELS.size()).filter(has_duck).size()


static func stars_in(level: int) -> int:
	return range(STARS).filter(func(i: int) -> bool: return has_star(level, i)).size()


static func all_stars() -> int:
	return range(LEVELS.size()).reduce(func(sum: int, i: int) -> int: return sum + stars_in(i), 0)


static func scene_path() -> String:
	return "res://scenes/test_room.tscn" if current == PRACTICE \
		else "res://scenes/levels/%s.tscn" % LEVELS[current]


static func choose_figures(level: int, point := 0) -> void:
	_fresh = false
	current = level
	start_point = point
	_go("res://scenes/start_screen.tscn")


## Von vorn, auch mit dem Sammeln. Gelöscht wird erst, wenn es wirklich losgeht.
static func new_game() -> void:
	choose_figures(0)
	_fresh = true


## Weiter am letzten Kontrollpunkt.
static func resume() -> void:
	choose_figures(saved_level(), saved_point())


static func start() -> void:
	if _fresh:
		_fresh = false
		# Verdiente Hüte und gefundene Enten bleiben.
		Settings.store("spiel", "rekord", maxi(all_stars(), Settings.value("spiel", "rekord", 0)))
		Settings.erase("sterne")
		Settings.erase("wachstum")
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
