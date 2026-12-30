class_name TipBar
extends HBoxContainer
## Unten im Bild: links Funkes Hinweis, rechts der für Eiswürfel, darüber jeweils die Tasten.

const TEXT_SIZE := 38
## In den ersten beiden Abschnitten und im Übungsraum stehen die Tasten immer da.
const LEARNING := 2
## Danach nur, bis jemand so lange gelaufen ist, und wieder, wenn er so lange nichts tut.
const WALKED := 4.0
const IDLE := 8.0
## Die Tasten sollen auch vom Sofa aus lesbar sein.
const KEY_ZOOM := 1.3

var _names: Array[Label] = []
var _keys: Array[KeyCaps] = []
var _texts: Array[Label] = []
var _shown: Array[String] = ["", ""]
var _tops: Array[Control] = []
var _walked: Array[float] = [0.0, 0.0]
var _still: Array[float] = [0.0, 0.0]

@onready var room: Level = owner


func _ready() -> void:
	for kind: Player.Kind in [Player.Kind.FUNKE, Player.Kind.EIS]:
		_add_card(Palette.HEAT if kind == Player.Kind.FUNKE else Palette.COLD, Tips.NAMES[kind])


func _process(delta: float) -> void:
	for p in room.session.players:
		_keys[p.kind].show_for(p.input)
		_show_keys(p, delta)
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


## Wer die Tasten kennt, braucht sie nicht dauernd im Bild. Wer stehen bleibt, sieht sie wieder.
func _show_keys(p: Player, delta: float) -> void:
	var busy := p.input.move().length() > 0.2 or p.power.is_active() or not p.is_on_floor()
	_walked[p.kind] += delta if busy else 0.0
	_still[p.kind] = 0.0 if busy else _still[p.kind] + delta
	_tops[p.kind].visible = Game.LEVELS.find(room.scene_file_path.get_file().get_basename()) < LEARNING \
		or _walked[p.kind] < WALKED or _still[p.kind] >= IDLE


func _add_card(color: Color, title: String) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_SHRINK_END
	var cold := Ui.FIRE if color == Palette.HEAT else Ui.ICE
	Ui.frame(card, cold, 20, 0.88, 0.5, 18.0)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	var name_label := Ui.burn(Ui.label(title, 32, color, true), cold, 10)
	top.add_child(name_label)
	var keys := KeyCaps.new()
	keys.zoom = KEY_ZOOM
	keys.tint = color.lerp(Palette.MOON, 0.55)
	keys.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(keys)
	list.add_child(top)
	var text := Label.new()
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.y = 58
	text.add_theme_font_size_override("font_size", TEXT_SIZE)
	list.add_child(text)
	card.add_child(list)
	add_child(card)
	_tops.append(top)
	_names.append(name_label)
	_keys.append(keys)
	_texts.append(text)
