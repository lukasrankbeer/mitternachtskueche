class_name PauseMenu
extends CanvasLayer
## Weiter, Figuren tauschen, Neu starten, Einstellungen, Hauptmenü, Beenden.

signal chosen(action: StringName)

var _options: MenuPage

@onready var note: Label = %Note
@onready var _list: Control = $Center/List
@onready var _center: Control = $Center
@onready var _buttons: Dictionary[StringName, Button] = {
	&"resume": %Resume, &"swap": %Swap, &"restart": %Restart, &"title": %Title, &"quit": %Quit,
}


func _ready() -> void:
	MenuPage.add_controls()
	visibility_changed.connect(_clear_the_view)
	hide()
	$Center/List/Heading.add_theme_font_override("font", Ui.headline())
	$Center/List/Heading.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	Ui.burn($Center/List/Heading)
	for action in _buttons:
		MenuPage.style(_buttons[action])
		_buttons[action].pressed.connect(choose.bind(action))
	var settings := Button.new()
	settings.name = "Settings"
	settings.text = "Einstellungen"
	MenuPage.style(settings)
	_list.add_child(settings)
	_list.move_child(settings, _buttons[&"title"].get_index())
	settings.pressed.connect(show_options)


## Titel, Hinweise und Zähler des Abschnitts schienen sonst durch das Menü.
func _clear_the_view() -> void:
	var hud := get_parent().get_node_or_null("Hud") as CanvasLayer
	if hud != null:
		hud.visible = not visible


func _input(event: InputEvent) -> void:
	if visible and _options != null and event.is_pressed() and (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_A):
		get_viewport().set_input_as_handled()
		_close_options()


func open(message := "") -> void:
	_close_options()
	note.text = message
	note.visible = message != ""
	show()
	get_tree().paused = true
	Sfx.muffle(true)
	_buttons[&"resume"].grab_focus()


func choose(action: StringName) -> void:
	_close_options()
	hide()
	get_tree().paused = false
	Sfx.muffle(false)
	Sfx.play("klick")
	chosen.emit(action)


## Ton, Bild und Hilfen direkt aus dem laufenden Abschnitt.
func show_options() -> void:
	Sfx.play("klick")
	_list.hide()
	_options = MenuPage.new()
	# Alles auf einer Seite: enger, damit auch bei Full HD der letzte Knopf im Bild bleibt.
	_options.heading = 50
	_options.add_theme_constant_override("separation", 3)
	_center.add_child(_options)
	Options.add_sound(_options)
	Options.add_picture(_options, func() -> void: Mood.switch_all(get_tree()))
	Options.add_help(_options)
	_options.add_button("Zurück", _close_options)
	_options.focus_first()


func _close_options() -> void:
	if _options == null:
		return
	_options.queue_free()
	_options = null
	_list.show()
	_buttons[&"resume"].grab_focus()
