extends Control
## Hauptmenü mit Abschnittswahl, Tasten und Lautstärke.

const ACTIONS := {
	&"up": "Hoch", &"down": "Runter", &"left": "Links", &"right": "Rechts",
	&"jump": "Springen", &"power": "Kraft", &"grab": "Greifen", &"call": "Rufen",
}
## Steht statt einer Person für die Tasten aller Controller.
const PAD := 0

var _page: MenuPage
var _waiting_for: StringName = &""
var _waiting_person := 0
var _back: Callable

@onready var _center: CenterContainer = %Center
@onready var _title: Label = %Title


func _ready() -> void:
	MenuPage.add_controls()
	Sfx.music("titel")
	show_main()


func _input(event: InputEvent) -> void:
	if _waiting_for != &"":
		_take_key(event)
	elif _is_back(event) and _back.is_valid():
		get_viewport().set_input_as_handled()
		_back.call()


func _is_back(event: InputEvent) -> bool:
	return event.is_pressed() and (event is InputEventKey and event.physical_keycode == KEY_ESCAPE
		or event is InputEventJoypadButton and event.button_index == JOY_BUTTON_B)


func show_main() -> void:
	_new_page(true)
	_back = Callable()
	if Game.has_save():
		_page.add_button("Weiterspielen: " + Game.TITLES[Game.saved_level()], Game.resume)
	_page.add_button("Neues Spiel", Game.new_game)
	_page.add_button("Abschnitt wählen", show_levels)
	_page.add_button("Übungsraum", Game.choose_figures.bind(Game.PRACTICE))
	_page.add_button("Einstellungen", show_settings)
	_page.add_button("Beenden", get_tree().quit)
	_page.focus_first()


func show_levels() -> void:
	_new_page()
	_back = show_main
	_page.add_text("Abschnitt wählen", 56)
	_page.add_text("Sternenzucker: %d von %d" % [Game.all_stars(), Game.STARS * Game.LEVELS.size()])
	for i in Game.LEVELS.size():
		var button := _page.add_button("%d   %s   ·   %d / %d" % [i + 1, Game.TITLES[i], Game.stars_in(i), Game.STARS], Game.choose_figures.bind(i))
		button.disabled = i > Game.unlocked()
		if button.disabled:
			button.text = "%d   noch nicht erreicht" % (i + 1)
			button.focus_mode = Control.FOCUS_NONE
	_page.add_button("Zurück", show_main)
	_page.focus_first()


func show_settings() -> void:
	_new_page()
	_back = show_main
	_page.add_text("Einstellungen", 56)
	for bus: String in ["Musik", "Geräusche"]:
		_page.add_slider(bus, Settings.volume(bus), func(amount: float) -> void:
			Settings.set_volume(bus, amount)
			Sfx.play("klick"))
	_page.add_button("Grafik:   %s" % ("schön" if Mood.is_rich() else "schnell"), _toggle_graphics)
	_page.add_button("Tasten Person 1", show_keys.bind(1))
	_page.add_button("Tasten Person 2", show_keys.bind(2))
	_page.add_button("Tasten Controller", show_keys.bind(PAD))
	_page.add_button("Zurück", show_main)
	_page.focus_first()


func _toggle_graphics() -> void:
	Mood.set_rich(not Mood.is_rich())
	Mood.light(($Kitchen.get_node("%Night") as WorldEnvironment).environment)
	show_settings()


func show_keys(person: int, focus: StringName = &"") -> void:
	_new_page()
	_back = show_settings
	_page.add_theme_constant_override("separation", 8)
	_page.add_text("Tasten Controller" if person == PAD else "Tasten Person %d" % person, 56)
	for action: StringName in ACTIONS:
		if person == PAD and not action in PlayerInput.BUTTONS.values():
			continue
		var button := _page.add_button("%s:   %s" % [ACTIONS[action], _key_text(person, action)],
			_wait_for_key.bind(person, action))
		if action == focus:
			button.grab_focus.call_deferred()
	_page.add_button("Tasten zurücksetzen" if person == PAD else "Tasten beider zurücksetzen", func() -> void:
		if person == PAD:
			PlayerInput.reset_buttons()
		else:
			PlayerInput.reset_keys()
		show_keys(person))
	_page.add_button("Zurück", show_settings)
	if focus == &"":
		_page.focus_first()


func _key_text(person: int, action: StringName) -> String:
	return PlayerInput.button_label(PlayerInput.button_for(action)) if person == PAD \
		else PlayerInput.key_label(PlayerInput.key_for(person, action))


func _wait_for_key(person: int, action: StringName) -> void:
	_waiting_person = person
	var focused := get_viewport().gui_get_focus_owner() as Button
	focused.text = "%s:   Taste drücken ... (%s bricht ab)" % [ACTIONS[action], "Plus / Minus" if person == PAD else "Esc"]
	_waiting_for = action


func _take_key(event: InputEvent) -> void:
	if event is InputEventMouse:
		return
	get_viewport().set_input_as_handled()
	if not (event is InputEventKey or event is InputEventJoypadButton) or not event.is_pressed() or event.is_echo():
		return
	var pad_event := event as InputEventJoypadButton
	var stop: bool = event is InputEventKey and event.physical_keycode == KEY_ESCAPE \
		or pad_event != null and pad_event.button_index in [JOY_BUTTON_START, JOY_BUTTON_BACK]
	if not stop and (pad_event != null) != (_waiting_person == PAD):
		return
	if not stop and pad_event != null and not pad_event.button_index in PlayerInput.BUTTON_NAMES:
		return
	var action := _waiting_for
	_waiting_for = &""
	if stop:
		pass
	elif pad_event != null:
		PlayerInput.set_button(action, pad_event.button_index)
	else:
		PlayerInput.set_key(_waiting_person, action, event.physical_keycode)
	show_keys(_waiting_person, action)


func _new_page(with_title := false) -> void:
	if _page != null:
		_page.queue_free()
	_title.visible = with_title
	_page = MenuPage.new()
	_center.add_child(_page)
