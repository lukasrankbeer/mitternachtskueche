class_name TipBar
extends HBoxContainer
## Unten im Bild: links Funkes Hinweis, rechts der für Eiswürfel, darüber jeweils die Tasten.
## Lesen beide dasselbe, reicht eine flache Karte in der Mitte. Dann bleibt mehr vom Spielfeld frei.

const TEXT_SIZE := 38
## In den ersten beiden Abschnitten und im Übungsraum stehen die Tasten immer da.
const LEARNING := 2
## Danach nur, bis jemand so lange gelaufen ist, und wieder, wenn er so lange nichts tut.
const WALKED := 4.0
const IDLE := 8.0
## Breite der gemeinsamen Karte ohne Tasten: so breit wie der Text, aber höchstens so.
const SHARED_WIDTH := 1560.0
## Die Tasten sollen auch vom Sofa aus lesbar sein.
const KEY_ZOOM := 1.3

var _keys: Array[KeyCaps] = []
var _texts: Array[Label] = []
var _shown: Array[String] = ["", ""]
var _tops: Array[Control] = []
var _cards: Array[Control] = []
var _shared: PanelContainer
var _shared_text: Label
var _shared_top: HBoxContainer
var _shared_sides: Array[Control] = []
var _shared_keys: Array[KeyCaps] = []
var _walked: Array[float] = [0.0, 0.0]
var _still: Array[float] = [0.0, 0.0]

@onready var room: Level = owner


func _ready() -> void:
	for kind: Player.Kind in [Player.Kind.FUNKE, Player.Kind.EIS]:
		_add_card(Palette.HEAT if kind == Player.Kind.FUNKE else Palette.COLD, Tips.NAMES[kind])
	_add_shared()


func _process(delta: float) -> void:
	for p in room.session.players:
		_keys[p.kind].show_for(p.input)
		_shared_keys[p.kind].show_for(p.input)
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
	_share()
	visible = not room.is_done()


## Wer die Tasten kennt, braucht sie nicht dauernd im Bild. Wer stehen bleibt, sieht sie wieder.
func _show_keys(p: Player, delta: float) -> void:
	var busy := p.input.move().length() > 0.2 or p.power.is_active() or not p.is_on_floor()
	_walked[p.kind] += delta if busy else 0.0
	_still[p.kind] = 0.0 if busy else _still[p.kind] + delta
	_tops[p.kind].visible = Game.LEVELS.find(room.scene_file_path.get_file().get_basename()) < LEARNING \
		or _walked[p.kind] < WALKED or _still[p.kind] >= IDLE


func _share() -> void:
	var same := _shown[0] == _shown[1] and _shown[0] != ""
	for card in _cards:
		card.visible = not same
	_shared.visible = same
	if not same:
		return
	for kind in 2:
		_shared_sides[kind].modulate.a = 1.0 if _tops[kind].visible else 0.0
	_shared_top.visible = _tops[0].visible or _tops[1].visible
	var points := int(TEXT_SIZE * Ui.text_scale())
	_shared_text.text = _shown[0]
	_shared_text.modulate.a = _texts[0].modulate.a
	_shared_text.add_theme_font_size_override("font_size", points)
	_shared_text.add_theme_color_override("font_color", Ui.GOLD if _shown[0].begins_with("Hinweis") else Palette.MOON)
	var wide := _shared_text.get_theme_font("font").get_string_size(_shown[0], HORIZONTAL_ALIGNMENT_LEFT, -1, points).x + 8.0
	_shared_text.custom_minimum_size.x = SHARED_WIDTH if _shared_top.visible else minf(wide, SHARED_WIDTH)


func _add_shared() -> void:
	_shared = PanelContainer.new()
	_shared.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	_shared.size_flags_vertical = Control.SIZE_SHRINK_END
	Ui.frame(_shared, Ui.BOTH, 18, 0.88, 0.5, 18.0)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	_shared_top = HBoxContainer.new()
	_shared_top.add_theme_constant_override("separation", 30)
	list.add_child(_shared_top)
	for kind in 2:
		var side := _key_row([Palette.HEAT, Palette.COLD][kind], Tips.NAMES[kind], [Ui.FIRE, Ui.ICE][kind])
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_shared_top.add_child(side)
		_shared_sides.append(side)
		_shared_keys.append(side.get_child(1))
	_shared_text = Label.new()
	_shared_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shared_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(_shared_text)
	_shared.add_child(list)
	_shared.visible = false
	add_child(_shared)


## Name und Tasten einer Figur nebeneinander.
func _key_row(color: Color, title: String, cold: int) -> HBoxContainer:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	top.add_child(Ui.burn(Ui.label(title, 32, color, true), cold, 10))
	var keys := KeyCaps.new()
	keys.zoom = KEY_ZOOM
	keys.tint = color.lerp(Palette.MOON, 0.55)
	keys.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(keys)
	return top


func _add_card(color: Color, title: String) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_SHRINK_END
	var cold := Ui.FIRE if color == Palette.HEAT else Ui.ICE
	Ui.frame(card, cold, 20, 0.88, 0.5, 18.0)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	var top := _key_row(color, title, cold)
	list.add_child(top)
	var text := Label.new()
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.y = 58
	text.add_theme_font_size_override("font_size", TEXT_SIZE)
	list.add_child(text)
	card.add_child(list)
	add_child(card)
	_tops.append(top)
	_cards.append(card)
	_keys.append(top.get_child(1))
	_texts.append(text)
