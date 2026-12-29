class_name MenuPage
extends VBoxContainer
## Eine Liste von Knöpfen im Stil des Spiels, bedienbar mit Maus, beiden Tastaturseiten und Controller.

const EXTRA_KEYS := { KEY_W: &"ui_up", KEY_S: &"ui_down", KEY_A: &"ui_left", KEY_D: &"ui_right", KEY_SLASH: &"ui_accept" }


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
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Palette.MOON)
	label.add_theme_color_override("font_outline_color", Palette.NIGHT)
	label.add_theme_constant_override("outline_size", 12)
	add_child(label)
	return label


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
		bar.bg_color = Palette.KITCHEN if part == "slider" else Palette.MOON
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
	button.add_theme_font_size_override("font_size", 38)
	button.custom_minimum_size.x = 620
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("6b599e") if state in ["hover", "pressed", "focus"] else Palette.KITCHEN
		if state == "disabled":
			box.bg_color = Color(Palette.KITCHEN, 0.35)
		if state == "focus":
			box.border_color = Palette.MOON
			box.set_border_width_all(3)
		box.set_corner_radius_all(24)
		box.set_content_margin_all(16)
		button.add_theme_stylebox_override(state, box)


## Godot kennt für Menüs nur Pfeile, Eingabe und Steuerkreuz. Hier kommen die Spieltasten dazu.
static func add_controls() -> void:
	var pad := InputEventJoypadButton.new()
	pad.device = -1
	pad.button_index = JOY_BUTTON_A
	_bind(&"ui_accept", pad)
	for code: Key in EXTRA_KEYS:
		var key := InputEventKey.new()
		key.physical_keycode = code
		_bind(EXTRA_KEYS[code], key)


static func _bind(action: StringName, event: InputEvent) -> void:
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)
