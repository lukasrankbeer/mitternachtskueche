class_name TipBar
extends HBoxContainer
## Unten im Bild: links Funkes Hinweis, rechts der für Eiswürfel, darüber jeweils die Tasten.

const TEXT_SIZE := 34

var _names: Array[Label] = []
var _keys: Array[KeyCaps] = []
var _texts: Array[Label] = []
var _shown: Array[String] = ["", ""]

@onready var room: Level = owner


func _ready() -> void:
	for kind: Player.Kind in [Player.Kind.FUNKE, Player.Kind.EIS]:
		_add_card(Palette.HEAT if kind == Player.Kind.FUNKE else Palette.COLD, Tips.NAMES[kind])


func _process(_delta: float) -> void:
	for p in room.session.players:
		_keys[p.kind].show_for(p.input)
		var text := Tips.for_player(room, p)
		if text == _shown[p.kind]:
			continue
		_shown[p.kind] = text
		var label := _texts[p.kind]
		label.text = text
		label.add_theme_font_size_override("font_size", int(TEXT_SIZE * Ui.text_scale()))
		label.add_theme_color_override("font_color", Ui.GOLD if text.begins_with("Hinweis") else Palette.MOON)
		label.modulate.a = 0.0
		label.create_tween().tween_property(label, "modulate:a", 1.0, 0.2)
	visible = not room.is_done()


func _add_card(color: Color, title: String) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_SHRINK_END
	var box := Ui.panel(color.darkened(0.25), 0.88, 18)
	box.set_border_width_all(2)
	box.border_width_left = 9
	box.content_margin_left = 26
	box.shadow_size = 10
	card.add_theme_stylebox_override("panel", box)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 22)
	var name_label := Ui.label(title, 30, color.lightened(0.12), true)
	top.add_child(name_label)
	var keys := KeyCaps.new()
	keys.tint = color.lerp(Palette.MOON, 0.55)
	keys.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(keys)
	list.add_child(top)
	var text := Label.new()
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.y = 96
	text.add_theme_font_size_override("font_size", TEXT_SIZE)
	list.add_child(text)
	card.add_child(list)
	add_child(card)
	_names.append(name_label)
	_keys.append(keys)
	_texts.append(text)
