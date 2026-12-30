class_name Game
extends RefCounted
## Reihenfolge der Abschnitte und was schon geschafft ist.

const PRACTICE := -1
## Sternenzucker je Abschnitt.
const STARS := 10
const LEVELS: Array[String] = [
	"zuckerdose", "glas", "butterdose", "popcorn", "vorratsschrank", "herdkante", "toaster",
	"tuerfach", "gemuesefach", "eisschale", "eisfach",
]
const TITLES: Array[String] = [
	"Zuckerdose", "Übergelaufenes Glas", "Butterdose", "Popcornschüssel", "Der Vorratsschrank", "Herdkante", "Der Toaster",
	"Das Türfach", "Das Gemüsefach", "Die Eiswürfelschale", "Der Frostbart",
]
## So viele Goldknöpfe stecken in jedem Abschnitt.
const BUTTONS: Array[int] = [9, 9, 10, 10, 9, 0, 0, 9, 9, 12, 0]
## Nummer des Toasters. Danach beginnt der Kühlschrank.
const TOASTER := 6

static var current := 0
## Wohin „Hauptmenü“ führt. Die Entwicklerseite holt damit zu sich zurück.
static var home := "res://scenes/title.tscn"
## Kontrollpunkt, an dem der nächste Abschnitt beginnt.
static var start_point := 0
## Beim nächsten Start beginnt auch das Sammeln von vorn.
static var _fresh := false
## Der Startparameter gilt nur einmal, danach führt das Hauptmenü ins Hauptmenü.
static var jumped := false


## Bringt ältere Spielstände auf den neuen Stand.
static func upgrade_save() -> void:
	var version: int = Settings.value("spiel", "fassung", 1)
	if version >= 3:
		return
	# Der Vorratsschrank kam später dazu: Alles ab Abschnitt 5 rückt eins weiter.
	if version < 2:
		for key: String in ["offen", "aktuell"]:
			var number: int = Settings.value("spiel", key, -1)
			if number >= 4:
				Settings.store("spiel", key, number + 1)
	# Wer den Toaster schon besiegt hat, darf gleich in den Kühlschrank.
	if Settings.value("spiel", "geschafft", false) and Settings.value("spiel", "offen", 0) <= TOASTER:
		Settings.store("spiel", "offen", TOASTER + 1)
	Settings.store("spiel", "fassung", 3)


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


## Goldknöpfe je Abschnitt. Sie liegen in Geheimräumen und an Stellen, an denen man nichts vermutet.
static func has_button(level: int, number: int) -> bool:
	return level != PRACTICE and Settings.value("knoepfe", LEVELS[level], 0) & (1 << number) != 0


static func store_button(level: int, number: int) -> void:
	if level != PRACTICE:
		Settings.store("knoepfe", LEVELS[level], Settings.value("knoepfe", LEVELS[level], 0) | (1 << number))


static func buttons_in(level: int) -> int:
	return range(BUTTONS[level]).filter(func(i: int) -> bool: return has_button(level, i)).size()


static func all_buttons() -> int:
	return range(LEVELS.size()).reduce(func(sum: int, i: int) -> int: return sum + buttons_in(i), 0)


static func most_buttons() -> int:
	return BUTTONS.reduce(func(sum: int, many: int) -> int: return sum + many, 0)


static func stars_in(level: int) -> int:
	return range(STARS).filter(func(i: int) -> bool: return has_star(level, i)).size()


static func all_stars() -> int:
	return range(LEVELS.size()).reduce(func(sum: int, i: int) -> int: return sum + stars_in(i), 0)


## Beste Zeit in Sekunden für den ganzen Abschnitt am Stück. 0: noch keine.
static func best_time(level: int) -> float:
	return Settings.value("zeiten", LEVELS[level], 0.0) if level != PRACTICE else 0.0


## Wahr, wenn die Zeit besser ist als alle davor.
static func store_time(level: int, seconds: float) -> bool:
	if level == PRACTICE or best_time(level) > 0.0 and seconds >= best_time(level):
		return false
	Settings.store("zeiten", LEVELS[level], snappedf(seconds, 0.01))
	return true


static func clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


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
	_go(home)


static func area_name(level: int) -> String:
	return "Übung" if level == PRACTICE else "Gebiet 1  ·  Die Arbeitsplatte" if level <= TOASTER else "Gebiet 2  ·  Der Kühlschrank"


static func _go(path: String) -> void:
	var into_level := path == scene_path()
	Curtain.change(path, area_name(current) if into_level else "",
		("Übungsraum" if current == PRACTICE else TITLES[current]) if into_level else "")
