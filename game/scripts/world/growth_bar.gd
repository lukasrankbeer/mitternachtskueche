class_name GrowthBar
extends VBoxContainer
## Oben links: Stufe und Weg zur nächsten. Beim Aufstieg zeigt eine Tafel, was beide jetzt können.

const SHOW_TIME := 7.0
const BOARD_WIDTH := 500.0

var _label := Label.new()
var _bar := ProgressBar.new()
var _board: PanelContainer


func _init() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	offset_left = 44.0
	offset_top = 30.0
	custom_minimum_size.x = 300.0
	_label.add_theme_font_size_override("font_size", 34)
	_label.add_theme_font_override("font", Ui.headline())
	_label.add_theme_color_override("font_color", Palette.MOON)
	_label.add_theme_color_override("font_outline_color", Palette.NIGHT)
	_label.add_theme_constant_override("outline_size", 12)
	add_child(_label)
	_bar.max_value = 1.0
	_bar.step = 0.001
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 16.0
	var trough := StyleBoxFlat.new()
	trough.bg_color = Color(Palette.NIGHT, 0.85)
	trough.border_color = Color("5a2418")
	trough.set_border_width_all(2)
	trough.set_corner_radius_all(8)
	_bar.add_theme_stylebox_override("background", trough)
	# Von Glut zu Eis: Beide wachsen gemeinsam.
	var colors := Gradient.new()
	colors.offsets = PackedFloat32Array([0.0, 0.45, 0.55, 1.0])
	colors.colors = PackedColorArray([Color("e0330c"), Color("ffb23a"), Color("bfeeff"), Color("3f9fe0")])
	var fill := StyleBoxTexture.new()
	fill.texture = GradientTexture1D.new()
	fill.texture.gradient = colors
	fill.set_expand_margin_all(-3.0)
	_bar.add_theme_stylebox_override("fill", fill)
	add_child(_bar)


func refresh() -> void:
	_label.text = "Stufe %d" % Growth.level()
	if is_inside_tree():
		create_tween().tween_property(_bar, "value", Growth.progress(), 0.4)
	else:
		_bar.value = Growth.progress()


## Tafel links unter dem Balken: Die Figuren in der Mitte und die Ergebnistafel bleiben frei.
func announce(level: int) -> void:
	if is_instance_valid(_board):
		_board.queue_free()
	_board = PanelContainer.new()
	Ui.frame(_board, Ui.BOTH, 26, 0.94, 0.9, 34.0)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	_board.add_child(list)
	list.add_child(Ui.burn(Ui.label("Stufe %d!" % level, 60, Ui.GOLD, true)))
	for kind: Player.Kind in [Player.Kind.FUNKE, Player.Kind.EIS]:
		_line(list, "%s ist jetzt %s" % [Tips.NAMES[kind], Growth.NAMES[kind][level - 1]], 34, Palette.HEAT if kind == Player.Kind.FUNKE else Palette.COLD)
		_line(list, Growth.GIFTS[level - 1][kind], 30, Palette.MOON)
	get_parent().add_child(_board)
	_board.position = Vector2(offset_left, 120.0)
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
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = BOARD_WIDTH
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	list.add_child(label)
