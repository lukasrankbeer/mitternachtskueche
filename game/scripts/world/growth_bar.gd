class_name GrowthBar
extends VBoxContainer
## Oben links: Stufe und Weg zur nächsten. Beim Aufstieg zeigt eine Tafel, was beide jetzt können.

const SHOW_TIME := 7.0

var _label := Label.new()
var _bar := ProgressBar.new()
var _board: PanelContainer


func _init() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	offset_left = 44.0
	offset_top = 30.0
	custom_minimum_size.x = 300.0
	_label.add_theme_font_size_override("font_size", 34)
	_label.add_theme_color_override("font_color", Palette.MOON)
	_label.add_theme_color_override("font_outline_color", Palette.NIGHT)
	_label.add_theme_constant_override("outline_size", 12)
	add_child(_label)
	_bar.max_value = 1.0
	_bar.step = 0.001
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 16.0
	for part: Array in [["background", Color(Palette.NIGHT, 0.85)], ["fill", Color("ffd76a")]]:
		var box := StyleBoxFlat.new()
		box.bg_color = part[1]
		box.set_corner_radius_all(8)
		_bar.add_theme_stylebox_override(part[0], box)
	add_child(_bar)


func refresh() -> void:
	_label.text = "Stufe %d" % Growth.level()
	if is_inside_tree():
		create_tween().tween_property(_bar, "value", Growth.progress(), 0.4)
	else:
		_bar.value = Growth.progress()


## Tafel in der Bildmitte oben, das Spiel läuft weiter.
func announce(level: int) -> void:
	if is_instance_valid(_board):
		_board.queue_free()
	_board = PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(Palette.NIGHT, 0.93)
	box.border_color = Color("ffd76a")
	box.set_border_width_all(4)
	box.set_corner_radius_all(24)
	box.set_content_margin_all(26)
	_board.add_theme_stylebox_override("panel", box)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	_board.add_child(list)
	_line(list, "Stufe %d!" % level, 54, Color("ffd76a"))
	for kind: Player.Kind in [Player.Kind.FUNKE, Player.Kind.EIS]:
		_line(list, "%s ist jetzt %s" % [Tips.NAMES[kind], Growth.NAMES[kind][level - 1]], 34, Palette.HEAT if kind == Player.Kind.FUNKE else Palette.COLD)
		_line(list, Growth.GIFTS[level - 1][kind], 30, Palette.MOON)
	get_parent().add_child(_board)
	_board.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	_board.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_board.offset_top = 110.0
	_board.modulate.a = 0.0
	var show_up := _board.create_tween()
	show_up.tween_property(_board, "modulate:a", 1.0, 0.25)
	show_up.tween_interval(SHOW_TIME)
	show_up.tween_property(_board, "modulate:a", 0.0, 0.6)
	show_up.tween_callback(_board.queue_free)


func _line(list: VBoxContainer, text: String, font_size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	list.add_child(label)
