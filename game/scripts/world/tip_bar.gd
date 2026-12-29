class_name TipBar
extends HBoxContainer
## Unten im Bild: links Funkes Hinweis, rechts der für Eiswürfel.

var _titles: Array[Label] = []
var _texts: Array[Label] = []

@onready var room: Level = owner


func _ready() -> void:
	for color: Color in [Palette.HEAT, Palette.COLD]:
		_add_card(color)


func _process(_delta: float) -> void:
	for p in room.session.players:
		var text := Tips.for_player(room, p)
		_titles[p.kind].text = "%s  ·  %s" % [Tips.NAMES[p.kind], p.input.short_name()]
		_texts[p.kind].text = text
		_texts[p.kind].add_theme_color_override("font_color", Color("ffd76a") if text.begins_with("Hinweis") else Palette.MOON)


func _add_card(color: Color) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := StyleBoxFlat.new()
	box.bg_color = Color(Palette.NIGHT, 0.88)
	box.border_color = color
	box.border_width_left = 8
	box.set_corner_radius_all(16)
	box.set_content_margin_all(20)
	box.content_margin_left = 28
	card.add_theme_stylebox_override("panel", box)
	var list := VBoxContainer.new()
	var title := Label.new()
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", color)
	var text := Label.new()
	text.add_theme_font_size_override("font_size", 34)
	text.add_theme_color_override("font_color", Palette.MOON)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.y = 96
	list.add_child(title)
	list.add_child(text)
	card.add_child(list)
	add_child(card)
	_titles.append(title)
	_texts.append(text)
