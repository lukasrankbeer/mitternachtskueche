class_name Options
extends RefCounted
## Einstellungen, die Hauptmenü und Pause gemeinsam haben. Jede Seite baut sich in eine MenuPage.

## Mal so lange dauert es, bis ein Hinweis verrät, wie es geht.
const HELP := [0.4, 1.0, 2.0, INF]
const HELP_NAMES := ["früh", "normal", "spät", "nie"]
const SHAKES := [0.0, 0.5, 1.0]
const SHAKE_NAMES := ["aus", "wenig", "normal"]
const ON_OFF := ["aus", "an"]


static func help_factor() -> float:
	return HELP[clampi(Settings.value("hilfe", "hinweise", 1), 0, HELP.size() - 1)]


static func shake() -> float:
	return SHAKES[clampi(Settings.value("anzeige", "wackeln", 2), 0, SHAKES.size() - 1)]


static func rumbles() -> bool:
	return Settings.value("hilfe", "vibration", true)


static func is_fullscreen() -> bool:
	return (Engine.get_main_loop() as SceneTree).root.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]


## Nur wer das Fenster einmal umgestellt hat, bekommt es beim Start wieder so.
static func apply_window() -> void:
	if Settings.value("anzeige", "vollbild", true) == false:
		_set_fullscreen(false)


static func _set_fullscreen(on: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var window := (Engine.get_main_loop() as SceneTree).root
	window.mode = Window.MODE_FULLSCREEN if on else Window.MODE_WINDOWED
	if not on:
		var screen := DisplayServer.screen_get_usable_rect(window.current_screen)
		window.size = Vector2i(screen.size * 0.8)
		window.position = screen.position + (screen.size - window.size) / 2


static func add_sound(page: MenuPage) -> void:
	page.add_text("Ton", page.heading)
	for bus: String in ["Musik", "Geräusche"]:
		page.add_slider(bus, Settings.volume(bus), func(amount: float) -> void:
			Settings.set_volume(bus, amount)
			Sfx.play("klick"))


static func add_picture(page: MenuPage, on_graphics: Callable) -> void:
	page.add_text("Bild", page.heading)
	page.add_choice("Grafik", ["schnell", "schön"], int(Mood.is_rich()), func(_number: int) -> void: on_graphics.call())
	page.add_choice("Vollbild", ON_OFF, int(is_fullscreen()), func(number: int) -> void:
		Settings.store("anzeige", "vollbild", number == 1)
		_set_fullscreen(number == 1))
	page.add_choice("Bildwackeln", SHAKE_NAMES, Settings.value("anzeige", "wackeln", 2), func(number: int) -> void:
		Settings.store("anzeige", "wackeln", number))
	page.add_choice("Bildrate anzeigen", ON_OFF, int(Settings.value("anzeige", "bildrate", false)), func(number: int) -> void:
		Settings.store("anzeige", "bildrate", number == 1))


static func add_help(page: MenuPage) -> void:
	page.add_text("Spielhilfen", page.heading)
	page.add_choice("Lösungshinweise", HELP_NAMES, Settings.value("hilfe", "hinweise", 1), func(number: int) -> void:
		Settings.store("hilfe", "hinweise", number))
	page.add_choice("Schrift der Hinweise", Ui.TEXT_NAMES, Settings.value("anzeige", "schrift", 0), func(number: int) -> void:
		Settings.store("anzeige", "schrift", number))
	page.add_choice("Controller vibriert", ON_OFF, int(rumbles()), func(number: int) -> void:
		Settings.store("hilfe", "vibration", number == 1))
