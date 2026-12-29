class_name StarCount
extends HBoxContainer
## Zähler oben rechts: gesammelter Sternenzucker in diesem Abschnitt.

var _label: Label


func _init() -> void:
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_right = -44.0
	offset_top = 28.0
	add_theme_constant_override("separation", 4)
	var icon := TextureRect.new()
	icon.texture = Stoff.mask("glitzer")
	icon.modulate = Color(1.0, 0.86, 0.45)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(72, 72)
	icon.pivot_offset = Vector2(36, 36)
	add_child(icon)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 44)
	_label.add_theme_font_override("font", Ui.headline())
	_label.add_theme_color_override("font_color", Palette.MOON)
	_label.add_theme_color_override("font_outline_color", Palette.NIGHT)
	_label.add_theme_constant_override("outline_size", 14)
	add_child(_label)


func show_count(have: int, all: int, jump: bool) -> void:
	_label.text = "%d / %d" % [have, all]
	if jump and is_inside_tree():
		pivot_offset = size / 2.0
		var hop := create_tween()
		hop.tween_property(self, "scale", Vector2.ONE * 1.35, 0.09)
		hop.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Kurze Meldung statt des Zählers.
func shout(text: String) -> void:
	var before := _label.text
	_label.text = text
	var time := create_tween()
	time.tween_interval(2.6)
	time.tween_callback(func() -> void:
		if _label.text == text:
			_label.text = before)
