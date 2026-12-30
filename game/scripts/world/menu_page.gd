class_name MenuPage
extends VBoxContainer
## Eine Liste von Knöpfen im Stil des Spiels, bedienbar mit Maus, beiden Tastaturseiten und Controller.

const EXTRA_KEYS := { KEY_W: &"ui_up", KEY_S: &"ui_down", KEY_A: &"ui_left", KEY_D: &"ui_right", KEY_SLASH: &"ui_accept" }


## Größe der Überschriften zwischen den Knöpfen.
var heading := 60
## Hier landen neue Knöpfe, solange ein Raster offen ist.
var _grid: GridContainer


func _init() -> void:
	add_theme_constant_override("separation", 16)
	alignment = BoxContainer.ALIGNMENT_CENTER


func add_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	style(button)
	button.pressed.connect(func() -> void:
		Sfx.play("klick")
		action.call())
	(_grid if _grid != null else self as Container).add_child(button)
	return button


func add_text(text: String, font_size := 32) -> Label:
	var label := Ui.label(text, font_size, Palette.MOON, font_size >= 50)
	label.add_theme_color_override("font_outline_color", Palette.NIGHT)
	label.add_theme_constant_override("outline_size", 12)
	if font_size >= 50:
		Ui.burn(label)
		label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(label)
	return label


## Knopf mit fester Auswahl: Drücken oder rechts blättert weiter, links zurück.
func add_choice(text: String, options: Array, chosen: int, changed: Callable) -> Button:
	var state := [clampi(chosen, 0, options.size() - 1)]
	var button := Button.new()
	var words := func() -> String: return "%s:   ‹  %s  ›" % [text, options[state[0]]]
	var turn := func(step: int) -> void:
		state[0] = posmod(state[0] + step, options.size())
		button.text = words.call()
		changed.call(state[0])
	button.text = words.call()
	style(button)
	button.pressed.connect(func() -> void:
		Sfx.play("klick")
		turn.call(1))
	add_child(button)
	button.gui_input.connect(func(event: InputEvent) -> void:
		for way: Array in [[&"ui_left", -1], [&"ui_right", 1]]:
			if event.is_action_pressed(way[0]):
				button.accept_event()
				Sfx.play("klick")
				turn.call(way[1]))
	return button


func add_slider(text: String, amount: float, changed: Callable) -> HSlider:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = text
	label.custom_minimum_size.x = 260
	label.add_theme_font_size_override("font_size", 34)
	label.add_theme_color_override("font_color", Palette.MOON)
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.1
	slider.value = amount
	slider.custom_minimum_size = Vector2(380, 56)
	for part: String in ["slider", "grabber_area", "grabber_area_highlight"]:
		var bar := StyleBoxFlat.new()
		bar.bg_color = Color("3a1812") if part == "slider" else Color("ff8a2c") if part == "grabber_area" else Color("8fe3ff")
		bar.set_corner_radius_all(10)
		bar.content_margin_top = 10
		bar.content_margin_bottom = 10
		slider.add_theme_stylebox_override(part, bar)
	slider.value_changed.connect(changed)
	slider.focus_entered.connect(func() -> void: label.add_theme_color_override("font_color", Palette.COLD))
	slider.focus_exited.connect(func() -> void: label.add_theme_color_override("font_color", Palette.MOON))
	row.add_child(label)
	row.add_child(slider)
	add_child(row)
	return slider


func start_grid(columns: int) -> void:
	_grid = GridContainer.new()
	_grid.columns = columns
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_grid.add_theme_constant_override("h_separation", 20)
	_grid.add_theme_constant_override("v_separation", 14)
	add_child(_grid)


func end_grid() -> void:
	_grid = null


func focus_first() -> void:
	for child in find_children("*", "Button", true, false):
		if child is Button and not child.disabled:
			child.grab_focus()
			return


static func style(button: Button) -> void:
	button.add_theme_font_size_override("font_size", 36)
	button.custom_minimum_size.x = 640
	# Links Kohle mit Glut, rechts Eis mit Reif. Der gewählte Knopf brennt und klirrt am Rand.
	Ui._shade(button, Ui.BOARD, {"cold": Ui.BOTH, "tooth": 20.0, "round": 16.0})
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new() if state == "focus" else Ui.board(15.0, 20.0))
	_light(button, 0.0)
	for part: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		button.add_theme_color_override(part, Palette.MOON if part == "font_color" else Color("fffbe8"))
	button.add_theme_color_override("font_disabled_color", Color(Palette.MOON, 0.4))
	button.focus_entered.connect(_swell.bind(button, 1.035))
	button.focus_entered.connect(_light.bind(button, 1.0))
	button.focus_exited.connect(_swell.bind(button, 1.0))
	button.focus_exited.connect(_light.bind(button, 0.0))
	button.mouse_entered.connect(func() -> void:
		if not button.disabled and button.focus_mode != Control.FOCUS_NONE:
			button.grab_focus())


static func _light(button: Button, heat: float) -> void:
	(button.material as ShaderMaterial).set_shader_parameter("heat", heat)
	(button.material as ShaderMaterial).set_shader_parameter("opacity", 0.95 if heat > 0.0 else 0.82)


## Der gewählte Knopf wächst ein wenig und tickt leise.
static func _swell(button: Button, wanted: float) -> void:
	if not button.is_inside_tree():
		return
	button.pivot_offset = button.size / 2.0
	button.create_tween().tween_property(button, "scale", Vector2.ONE * wanted, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if wanted > 1.0:
		Sfx.play("tick", -14.0)


## Godot kennt für Menüs nur Pfeile, Eingabe und Steuerkreuz. Hier kommen die Spieltasten dazu.
## Wie im Spiel bestätigt die rechte Taste des Controllers, die untere geht zurück.
static func add_controls() -> void:
	for event in InputMap.action_get_events(&"ui_accept"):
		if event is InputEventJoypadButton and event.button_index == JOY_BUTTON_A:
			InputMap.action_erase_event(&"ui_accept", event)
	var pad := InputEventJoypadButton.new()
	pad.device = -1
	pad.button_index = JOY_BUTTON_B
	_bind(&"ui_accept", pad)
	for code: Key in EXTRA_KEYS:
		var key := InputEventKey.new()
		key.physical_keycode = code
		_bind(EXTRA_KEYS[code], key)


static func _bind(action: StringName, event: InputEvent) -> void:
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)
