class_name TitleCard
extends VBoxContainer
## Beginnt ein Abschnitt, steht kurz oben, wo man ist: Gebiet, Linie, Name.

const SHOW_TIME := 2.4


static func show_on(hud: Node, small: String, big: String) -> TitleCard:
	var card := TitleCard.new()
	card.name = "Titelkarte"
	card.set_anchors_preset(Control.PRESET_CENTER_TOP)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.offset_top = 84.0
	card.add_theme_constant_override("separation", 0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := Ui.label(small, 32, Ui.GOLD)
	top.add_theme_color_override("font_outline_color", Palette.NIGHT)
	top.add_theme_constant_override("outline_size", 12)
	card.add_child(top)
	var name_label := Ui.label(big, 92, Palette.MOON, true)
	name_label.add_theme_color_override("font_outline_color", Palette.NIGHT)
	name_label.add_theme_constant_override("outline_size", 26)
	card.add_child(name_label)
	var line := ColorRect.new()
	line.color = Ui.GOLD
	line.custom_minimum_size = Vector2(0, 5)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_child(line)
	hud.add_child(card)
	card.modulate.a = 0.0
	var tween := card.create_tween()
	tween.tween_interval(0.35)
	tween.tween_property(card, "modulate:a", 1.0, 0.3)
	tween.parallel().tween_property(line, "custom_minimum_size:x", 420.0, 0.7).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(card, "offset_top", 64.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_interval(SHOW_TIME)
	tween.tween_property(card, "modulate:a", 0.0, 0.5)
	tween.parallel().tween_property(line, "custom_minimum_size:x", 0.0, 0.5)
	tween.tween_callback(card.queue_free)
	return card
