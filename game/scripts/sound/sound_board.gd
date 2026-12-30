class_name SoundBoard
extends CanvasLayer
## Klangtafel am rechten Rand: Während ihr spielt, zeigt sie die gerade gehörten Geräusche. Mit der Maus wählt ihr eine andere Fassung.
## F2 öffnet und schließt sie in jedem Abschnitt.

const WIDTH := 590.0
const HEARD := 6
const FLASH := 0.6

static var _node: SoundBoard

var _panel: PanelContainer
## Knöpfe je Geräusch, mehrere, weil es oben und in der Liste stehen kann: {Gruppe: [{Kürzel: Knopf}]}
var _all_rows := {}
## Zuletzt gehört: [{group, row, label, buttons, at}]
var _slots: Array[Dictionary] = []
var _music: Button
var _heads := {}


func _ready() -> void:
	_node = self
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()


func _exit_tree() -> void:
	_node = null


static func open(on := true) -> void:
	if is_instance_valid(_node):
		_node._open(on)


static func is_open() -> bool:
	return is_instance_valid(_node) and _node.visible


## Im Spiel erklang ein Geräusch.
static func heard(title: String) -> void:
	if is_open():
		_node._note(SoundChoice.group_of(title))


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F2:
		get_viewport().set_input_as_handled()
		_open(not visible)


func _open(on: bool) -> void:
	if on and _panel == null:
		_build()
	visible = on
	_make_room()
	if on:
		_refresh()
	else:
		# Die Musik ist nur stumm, solange die Tafel offen ist.
		Settings.apply_volume()


func _process(_delta: float) -> void:
	_make_room()
	if not visible:
		return
	var now := Time.get_ticks_msec() / 1000.0
	for slot in _slots:
		slot.row.modulate = Color(1.6, 1.4, 1.0).lerp(Color.WHITE, clampf((now - slot.at) / FLASH, 0.0, 1.0))


## Hinweise, Zähler und Kamera nutzen nur den freien Teil des Bildes.
func _make_room() -> void:
	var level := get_tree().current_scene as Level
	if level == null or not level.is_node_ready():
		return
	var wanted := WIDTH if visible else 0.0
	level.camera.covered_right = wanted / get_viewport().get_visible_rect().size.x
	for part in level.get_node("Hud").get_children():
		var control := part as Control
		if control == null or control.anchor_right <= 0.0:
			continue
		var already: float = control.get_meta("gerückt", 0.0)
		if already == wanted:
			continue
		control.set_meta("gerückt", wanted)
		# Was in der Mitte sitzt, rückt nur halb so weit.
		var by := (wanted - already) * control.anchor_right
		control.offset_right -= by
		if control.anchor_left > 0.0:
			control.offset_left -= by


## Neues ersetzt, was am längsten nicht zu hören war. Die anderen Zeilen bleiben stehen, sonst klickt man daneben.
func _note(group: String) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var oldest: Dictionary = _slots[0]
	for slot in _slots:
		if slot.group == group:
			slot.at = now
			return
		if slot.at < oldest.at:
			oldest = slot
	if _panel.get_global_rect().has_point(_panel.get_global_mouse_position()) and oldest.group != "":
		return
	oldest.group = group
	oldest.at = now
	# Nur diese Zeile. Die ganze Tafel neu zu malen ruckelt mitten im Spiel.
	_show_slot(oldest)


## Auswählen spielt die Fassung gleich vor.
func pick(group: String, kind: String) -> void:
	SoundChoice.choose(group, kind)
	_refresh()
	Sfx.preview(group)


func pick_all(kind: String) -> void:
	SoundChoice.choose_all(kind)
	_refresh()
	Sfx.preview("stern")


func _refresh() -> void:
	for slot in _slots:
		_show_slot(slot)
	for group: String in _all_rows:
		_mark(_all_rows[group], SoundChoice.chosen(group), true)
	var same := SoundChoice.groups().map(SoundChoice.chosen)
	_mark(_heads, same[0] if same.count(same[0]) == same.size() else "?", true)
	_music.text = "Musik: %s" % ("aus" if AudioServer.is_bus_mute(AudioServer.get_bus_index("Musik")) else "an")


func _show_slot(slot: Dictionary) -> void:
	slot.label.text = SoundChoice.name_of(slot.group) if slot.group != "" else "–"
	_mark(slot.buttons, SoundChoice.chosen(slot.group), slot.group != "")


func _mark(buttons: Dictionary, chosen: String, usable: bool) -> void:
	for kind: String in buttons:
		var button: Button = buttons[kind]
		var on := usable and kind == chosen
		# Nur anfassen, was sich ändert.
		if button.disabled == not usable and str(button.get_meta("an", "")) == str(on):
			continue
		button.disabled = not usable
		button.set_meta("an", on)
		button.add_theme_stylebox_override("normal", _box(Color("ff9a3c") if on else Color("4a241c")))
		button.add_theme_color_override("font_color", Color("2a0f0a") if on else Palette.MOON)


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", _box(Color(0.09, 0.035, 0.03, 0.93), 16, 0))
	_panel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	_panel.offset_left = -WIDTH
	add_child(_panel)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 5)
	_panel.add_child(page)
	page.add_child(Ui.label("Klangwerkstatt", 34, Ui.GOLD, true))
	page.add_child(Ui.label("Mit der Maus wählen, daneben weiterspielen.  F2 schließt.", 19, Color(Palette.MOON, 0.8)))
	_heads = _add_row(page, "Alles auf einmal", pick_all)[1]
	_add_heading(page, "Gerade gehört")
	for i in HEARD:
		var slot := {"group": "", "at": -10.0 + i * 0.01}
		var made := _add_row(page, "–", func(kind: String) -> void: pick(slot.group, kind), func() -> void:
			if slot.group != "":
				Sfx.preview(slot.group))
		slot.merge({"row": made[0], "buttons": made[1], "label": made[2]})
		_slots.append(slot)
	_add_heading(page, "Alle Geräusche  (Name anklicken: anhören)")
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 5)
	scroll.add_child(list)
	for part: String in SoundChoice.LISTS:
		_add_heading(list, part)
		for group: String in SoundChoice.LISTS[part]:
			_all_rows[group] = _add_row(list, SoundChoice.name_of(group), func(kind: String) -> void: pick(group, kind),
				func() -> void: Sfx.preview(group))[1]
	var foot := HBoxContainer.new()
	page.add_child(foot)
	_music = _add_button(foot, "Musik: an", func() -> void:
		var bus := AudioServer.get_bus_index("Musik")
		AudioServer.set_bus_mute(bus, not AudioServer.is_bus_mute(bus))
		_refresh())
	var places := OptionButton.new()
	_dress(places)
	places.add_item("Ausprobieren in ...")
	places.add_item("Klangwiese")
	for i in Game.LEVELS.size():
		places.add_item("%d  %s" % [i + 1, Game.TITLES[i]])
	places.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	places.item_selected.connect(func(number: int) -> void:
		places.select(0)
		if number > 0:
			Game.visit(Game.WORKSHOP if number == 1 else number - 2))
	foot.add_child(places)


## Name links, die vier Fassungen rechts. Gibt [Zeile, Knöpfe, Namensknopf] zurück.
func _add_row(to: Container, text: String, picked: Callable, listen := Callable()) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var label := _add_button(row, text, listen if listen.is_valid() else func() -> void: pass)
	label.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	label.alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.clip_text = true
	var buttons := {}
	for kind: String in SoundChoice.KINDS:
		buttons[kind] = _add_button(row, SoundChoice.KINDS[kind], picked.bind(kind))
		buttons[kind].custom_minimum_size.x = [82, 66, 98, 82][buttons.size() - 1]
	to.add_child(row)
	return [row, buttons, label]


func _add_heading(to: Container, text: String) -> void:
	var made := Ui.label(text, 21, Palette.COLD)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	to.add_child(made)


func _add_button(to: Container, text: String, pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	_dress(button)
	button.pressed.connect(pressed)
	to.add_child(button)
	return button


## Ohne Tastaturfokus: Leertaste und Pfeile gehören den Figuren.
func _dress(button: Button) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_disabled_color", Color(Palette.MOON, 0.3))
	button.add_theme_stylebox_override("normal", _box(Color("4a241c")))
	button.add_theme_stylebox_override("hover", _box(Color("2f7fa6")))
	button.add_theme_stylebox_override("pressed", _box(Color("8fe3ff")))
	button.add_theme_stylebox_override("disabled", _box(Color(0.2, 0.1, 0.08, 0.5)))
	button.add_theme_color_override("font_hover_color", Color.WHITE)


static func _box(color: Color, padding := 5, rounding := 7) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(rounding)
	box.set_content_margin_all(padding)
	return box
