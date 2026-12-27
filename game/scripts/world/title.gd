extends Control
## Hauptmenü mit Abschnittswahl, Tasten und Lautstärke.

const ACTIONS := {
	&"up": "Hoch", &"down": "Runter", &"left": "Links", &"right": "Rechts",
	&"jump": "Springen", &"power": "Kraft", &"grab": "Greifen", &"call": "Rufen",
}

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
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE and _back.is_valid():
		get_viewport().set_input_as_handled()
		_back.call()


func show_main() -> void:
	_new_page(true)
	_back = Callable()
	if Game.has_save():
		_page.add_button("Weiterspielen: " + Game.TITLES[Game.saved_level()], Game.choose_figures.bind(Game.saved_level()))
	_page.add_button("Neues Spiel", Game.choose_figures.bind(0))
	_page.add_button("Abschnitt wählen", show_levels)
	_page.add_button("Übungsraum", Game.choose_figures.bind(Game.PRACTICE))
	_page.add_button("Einstellungen", show_settings)
	_page.add_button("Beenden", get_tree().quit)
	_page.focus_first()


func show_levels() -> void:
	_new_page()
	_back = show_main
	_page.add_text("Abschnitt wählen", 56)
	for i in Game.LEVELS.size():
		var button := _page.add_button("%d   %s" % [i + 1, Game.TITLES[i]], Game.choose_figures.bind(i))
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
	_page.add_button("Tasten Person 1", show_keys.bind(1))
	_page.add_button("Tasten Person 2", show_keys.bind(2))
	_page.add_button("Zurück", show_main)
	_page.focus_first()


func show_keys(person: int, focus: StringName = &"") -> void:
	_new_page()
	_back = show_settings
	_page.add_theme_constant_override("separation", 8)
	_page.add_text("Tasten Person %d" % person, 56)
	for action: StringName in ACTIONS:
		var button := _page.add_button("%s:   %s" % [ACTIONS[action], PlayerInput.key_label(PlayerInput.key_for(person, action))],
			_wait_for_key.bind(person, action))
		if action == focus:
			button.grab_focus.call_deferred()
	_page.add_button("Tasten beider zurücksetzen", func() -> void:
		PlayerInput.reset_keys()
		show_keys(person))
	_page.add_button("Zurück", show_settings)
	if focus == &"":
		_page.focus_first()


func _wait_for_key(person: int, action: StringName) -> void:
	_waiting_person = person
	var focused := get_viewport().gui_get_focus_owner() as Button
	focused.text = "%s:   Taste drücken ... (Esc bricht ab)" % ACTIONS[action]
	_waiting_for = action


func _take_key(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	get_viewport().set_input_as_handled()
	var action := _waiting_for
	_waiting_for = &""
	if event.physical_keycode != KEY_ESCAPE:
		PlayerInput.set_key(_waiting_person, action, event.physical_keycode)
	show_keys(_waiting_person, action)


func _new_page(with_title := false) -> void:
	if _page != null:
		_page.queue_free()
	_title.visible = with_title
	_page = MenuPage.new()
	_center.add_child(_page)
