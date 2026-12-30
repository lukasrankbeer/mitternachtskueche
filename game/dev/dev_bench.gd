class_name DevBench
extends CanvasLayer
## Werkbank nur für Entwickler: Klänge ausprobieren, allein durch alle Welten gehen, alles bewerten.
## Hängt an der Wurzel und überlebt jeden Szenenwechsel. F1 öffnet sie überall.

const START := "res://dev/start.tscn"
const KEYS := "F1 Werkbank   2× Leertaste fliegen/laufen   Tab Figur wechseln   C Begleitung folgt/wartet   Q herholen   L Rätsel lösen   Bild auf/ab Punkt vor/zurück\n1 gefällt   2 gefällt nicht   3 Notiz   F2 gehörte Klänge   H Anzeigen aus   U Gefahren an/aus"
const FLY_KEYS := "2× Leertaste landen   Maus umsehen   WASD fliegen   Leertaste hoch   Umschalt runter   Strg schneller   Mausrad Tempo\n1 gefällt   2 gefällt nicht   3 Notiz   Bild auf/ab Punkt vor/zurück   L Rätsel lösen   H Anzeigen aus   F1 Werkbank   Esc Pause"
## So schnell müssen zwei Tipper aufeinander folgen.
const DOUBLE_TAP := 0.3
const DARK := Color("1c0b09")
const PLAIN := Color("4a241c")
const LIT := Color("ff9a3c")
const GOOD := Color("5fae6e")
const BAD := Color("d2503c")

static var node: DevBench

var walk: SoloWalk
var tab := "Welten"
var _desk: Control
var _body: Control
var _tabs := {}
var _back: Button
var _strip: PanelContainer
var _state: Label
var _keys: Label
## H blendet alles aus, bis man es wieder will.
var _bare := false
var _tapped := -1.0
var _clock := 0.0
var _message: Label
var _heard: PanelContainer
var _heard_list: VBoxContainer
var _heard_seen := ""
var _box: PanelContainer
var _box_text: LineEdit
var _picture: Image
var _sound := "schritt"
var _rows := {}
var _detail: VBoxContainer
var _progress: Label
var _todo: Callable


## Öffnet die Werkbank einmal je Spielstart, mit einer Kopie des Spielstands.
static func start(tree: SceneTree) -> void:
	if is_instance_valid(node):
		return
	MenuPage.add_controls()
	Settings.use_copy("user://entwickler.cfg")
	Game.upgrade_save()
	# Damit überall wieder alles zu sehen ist.
	for part: String in ["sterne", "enten", "knoepfe", "wachstum"]:
		Settings.erase(part)
	Game.home = START
	node = DevBench.new()
	tree.root.add_child.call_deferred(node)
	SoundLab.switch_on()


static func is_open() -> bool:
	return is_instance_valid(node) and node._desk != null and node._desk.visible


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_strip()
	_build_heard()
	_build_box()
	_build_desk()


func _exit_tree() -> void:
	SoundLab.switch_off()
	Game.home = "res://scenes/title.tscn"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	node = null


func level() -> Level:
	return get_tree().current_scene as Level


func _process(delta: float) -> void:
	_clock += delta
	# Eingaben gehen zuerst an den letzten Knoten der Wurzel.
	if get_index() != get_parent().get_child_count() - 1:
		get_parent().move_child(self, -1)
	var here := level()
	if here != null and here.is_node_ready() and walk == null:
		walk = SoloWalk.join(here)
	elif here == null:
		walk = null
	var playing := here != null and walk != null and not get_tree().paused and not Curtain.busy
	var flying := playing and walk.flying
	_hold_mouse(flying)
	_strip.visible = playing and not _bare
	_heard.visible = playing and not flying and not _bare and Settings.value("entwickler", "gehoert", true)
	if playing:
		here.get_node("Hud").visible = not flying and not _bare
		_keys.text = FLY_KEYS if flying else KEYS
		_state.text = "%s   ·   frei fliegen   ·   Tempo %.1f m/s" % [_level_title(Game.current), FreeView.speed] if flying else "%s   Punkt %d von %d   ·   du: %s   ·   Begleitung %s   ·   Gefahren %s" % [_level_title(Game.current), here.checkpoint + 1, here._spots.size(),
			Tips.NAMES[walk.me().kind], "folgt" if walk.follow else "wartet", "aus" if walk.safe else "an"]
		if _todo.is_valid():
			var todo := _todo
			_todo = Callable()
			todo.call()
		_show_heard()


## Die Maus gehört dem Blick, solange man fliegt. Sonst und in anderen Fenstern ist sie frei.
func _hold_mouse(on: bool) -> void:
	var wanted := Input.MOUSE_MODE_CAPTURED if on and get_window().has_focus() else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != wanted:
		Input.mouse_mode = wanted


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if walk != null and walk.flying and not Curtain.busy:
		# Der Abschnitt hört im Flug keine Tasten. Die Pause bekommt er von hier, auf und zu.
		if key != null and key.physical_keycode == KEY_ESCAPE and not _box.visible and not _desk.visible:
			walk._mine.feed(event)
			get_viewport().set_input_as_handled()
			return
		if not get_tree().paused and _look_around(event):
			get_viewport().set_input_as_handled()
			return
	if key == null or not key.pressed or key.echo or Curtain.busy:
		return
	var code := key.physical_keycode
	if _box.visible:
		if code == KEY_ESCAPE:
			_close_box()
			get_viewport().set_input_as_handled()
		return
	if _desk.visible:
		if _desk_key(code):
			get_viewport().set_input_as_handled()
		return
	if walk != null and not get_tree().paused and _walk_key(code):
		get_viewport().set_input_as_handled()


func _look_around(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		walk.view.look(event.screen_relative)
		return true
	if event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			walk.view.change_speed(event.button_index == MOUSE_BUTTON_WHEEL_UP)
		return true
	return false


## Zweimal kurz auf Springen. Danach zählt es wieder von vorn, damit ein dritter Tipper nichts umschaltet.
func _is_double_tap() -> bool:
	var twice := _clock - _tapped <= DOUBLE_TAP
	_tapped = -1.0 if twice else _clock
	return twice


func _walk_key(code: Key) -> bool:
	if code == PlayerInput.key_for(1, &"jump"):
		if not _is_double_tap():
			return false
		say(walk.toggle_flight())
		return true
	if walk.flying and code in [KEY_TAB, KEY_C, KEY_Q, KEY_F2, KEY_U]:
		return true
	match code:
		KEY_F1: open()
		KEY_F2:
			Settings.store("entwickler", "gehoert", not Settings.value("entwickler", "gehoert", true))
		KEY_TAB: walk.swap()
		KEY_V: say(walk.toggle_flight())
		KEY_C: walk.follow = not walk.follow
		KEY_Q:
			walk.follow = true
			walk.fetch()
		KEY_L: say(walk.solve_riddle())
		KEY_U: walk.safe = not walk.safe
		KEY_H: _bare = not _bare
		KEY_PAGEUP: step_point(1)
		KEY_PAGEDOWN: step_point(-1)
		KEY_1, KEY_KP_1: judge(1)
		KEY_2, KEY_KP_2: judge(-1)
		KEY_3, KEY_KP_3: write()
		_: return false
	return true


func _desk_key(code: Key) -> bool:
	if get_viewport().gui_get_focus_owner() is LineEdit:
		if code == KEY_ESCAPE:
			get_viewport().gui_get_focus_owner().release_focus()
			return true
		return false
	if code in [KEY_F1, KEY_ESCAPE]:
		close()
		return true
	if tab != "Klänge":
		return false
	match code:
		KEY_DOWN: _pick_next(1)
		KEY_UP: _pick_next(-1)
		KEY_SPACE: SoundLab.listen(_sound)
		KEY_V: SoundLab.listen(_sound, true)
		KEY_1, KEY_KP_1: _rate_sound(_sound, 1)
		KEY_2, KEY_KP_2: _rate_sound(_sound, -1)
		_: return false
	return true


# ---------------------------------------------------------------- In den Welten

func visit(number: int, point := 0, then := Callable()) -> void:
	if Curtain.busy:
		return
	var here := level()
	if here != null and Game.current == number and walk != null:
		close()
		walk.stop_flying()
		here.go_to_checkpoint(mini(point, here._spots.size() - 1))
		_todo = then
		return
	_shut()
	walk = null
	_todo = then
	Game.current = number
	Game.start_point = point
	Game._go(Game.scene_path())


## Vor oder zurück, am Ende in den nächsten Abschnitt.
func step_point(step: int) -> void:
	var here := level()
	var next := here.checkpoint + step
	if next >= 0 and next < here._spots.size():
		var flew := walk.flying
		walk.stop_flying()
		here.go_to_checkpoint(next)
		if flew:
			walk.take_off()
		say("Punkt %d" % (next + 1))
	elif next >= here._spots.size() and Game.current + 1 < Game.LEVELS.size():
		visit(Game.current + 1)
	elif next < 0 and Game.current > 0:
		visit(Game.current - 1)


func _room(number: int) -> void:
	var doors := level().find_children("*", "Hideout", true, false).filter(func(h: Hideout) -> bool: return h.room >= 0)
	(doors[number] as Hideout).enter()


func judge(verdict: int) -> void:
	_picture = await _photo()
	_keep(verdict, "")


## Erst das Bild, dann das Feld darüber.
func write() -> void:
	_picture = await _photo()
	_hold(true)
	_box.show()
	_box_text.text = ""
	_box_text.grab_focus()


func _keep(verdict: int, words: String) -> void:
	var look := [walk.view.rotation.y, walk.view.rotation.x] if walk.flying else []
	DevNotes.add_spot(Game.LEVELS[Game.current] if Game.current >= 0 else "uebungsraum", level().checkpoint, walk.here(), verdict, words, _picture, look)
	_picture = null
	say("Gemerkt: %s" % (words if words != "" else DevNotes.VERDICTS[verdict]))


func _photo() -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	visible = true
	image.resize(1280, roundi(1280.0 * image.get_height() / image.get_width()))
	return image


func say(words: String) -> void:
	_message.text = words
	_message.modulate.a = 1.0
	var fade := create_tween()
	fade.tween_interval(1.4)
	fade.tween_property(_message, "modulate:a", 0.0, 0.5)


## Hält den Abschnitt an, ohne sein eigenes Pausenmenü.
func _hold(on: bool) -> void:
	var here := level()
	if here == null:
		return
	here._release_inputs()
	here.set_process(not on)
	here.set_process_input(not on and not (walk != null and walk.flying))
	get_tree().paused = on


# ---------------------------------------------------------------- Aufbau

func open() -> void:
	_hold(true)
	_desk.show()
	show_tab(tab)


func close() -> void:
	if level() == null:
		return
	_shut()
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Musik"), false)
	Settings.apply_volume()
	Sfx.music(level().song, level().scene_file_path.get_file().get_basename())


func _shut() -> void:
	_desk.hide()
	_hold(false)


func show_tab(title: String) -> void:
	tab = title
	for each: String in _tabs:
		_dress(_tabs[each], LIT if each == tab else PLAIN)
	_back.visible = level() != null
	for child in _body.get_children():
		child.queue_free()
	_rows.clear()
	match tab:
		"Welten": _show_worlds()
		"Klänge": _show_sounds()
		"Notizen": _show_notes()


func _build_desk() -> void:
	_desk = Control.new()
	_desk.set_anchors_preset(Control.PRESET_FULL_RECT)
	_desk.hide()
	add_child(_desk)
	var back := ColorRect.new()
	back.color = Color(DARK, 0.97)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_desk.add_child(back)
	var page := VBoxContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 36)
	page.add_theme_constant_override("separation", 18)
	_desk.add_child(page)
	var head := _row(page, 12)
	head.add_child(Ui.burn(Ui.label("Werkbank", 46, Palette.MOON, true)))
	_space(head, 30)
	for title: String in ["Welten", "Klänge", "Notizen"]:
		_tabs[title] = _button(head, title, show_tab.bind(title), 28)
	_space(head, 0)
	_back = _button(head, "Weiterlaufen (F1)", close, 24)
	_button(head, "Beenden", get_tree().quit, 24)
	_body = MarginContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(_body)


func _show_worlds() -> void:
	var list := _scroll(_body)
	_text(list, "Such dir eine Stelle aus. Die zweite Figur läuft von selbst mit, Gefahren sind aus, Fortschritt wird nicht gespeichert.", 22)
	for number in Game.LEVELS.size():
		_world(list, number, Game.LEVELS[number])
	_world(list, Game.PRACTICE, "uebungsraum")
	_text(list, "\nIn der Welt:\n" + KEYS + "\n\nIm Flug:\n" + FLY_KEYS, 20, Color(Palette.MOON, 0.75))


func _world(list: Container, number: int, key: String) -> void:
	var about := DevNotes.about("welten", key)
	var row := _row(list, 8)
	var enter := _button(row, ("%d   " % (number + 1) if number >= 0 else "") + _level_title(number), visit.bind(number), 24)
	enter.custom_minimum_size.x = 370
	enter.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var parts := _row(row, 5)
	parts.custom_minimum_size.x = 670
	var plan := _plan(number)
	_text(parts, "Punkt", 18, Color(Palette.MOON, 0.6))
	for i: int in plan.points:
		_button(parts, str(i + 1), visit.bind(number, i), 20)
	for i in plan.rooms.size():
		_button(parts, SecretRoom.NAMES[plan.rooms[i]], visit.bind(number, 0, _room.bind(i)), 18, Color("5a4a1c"))
	_verdicts(row, int(about.get("urteil", 0)), func(verdict: int) -> void: DevNotes.put("welten", key, "urteil", verdict))
	_field(row, about.get("notiz", ""), "Notiz zur Welt", func(words: String) -> void: DevNotes.put("welten", key, "notiz", words))


## Kontrollpunkte und Geheimräume stehen im Text der Szene. Laden wäre viel langsamer.
static func _plan(number: int) -> Dictionary:
	var text := FileAccess.get_file_as_string("res://scenes/test_room.tscn" if number < 0 else "res://scenes/levels/%s.tscn" % Game.LEVELS[number])
	var rooms: Array[int] = []
	for line in text.split("\n"):
		if line.begins_with("room = "):
			rooms.append(line.trim_prefix("room = ").to_int())
	return {"points": maxi(text.count('parent="World/Checkpoints"'), 1), "rooms": rooms}


func _show_sounds() -> void:
	var halves := _row(_body, 30)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 620
	halves.add_child(left)
	_progress = _text(left, "", 20)
	var list := _scroll(left)
	for part: String in SoundLab.LISTS:
		_text(list, part, 22, Palette.COLD)
		for group: String in SoundLab.LISTS[part]:
			var button := _button(list, "", func() -> void:
				pick(group)
				SoundLab.listen(group), 21)
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			_rows[group] = button
	_detail = VBoxContainer.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_theme_constant_override("separation", 14)
	halves.add_child(_detail)
	pick(_sound)


func pick(group: String) -> void:
	_sound = group
	_mark_rows()
	for child in _detail.get_children():
		child.queue_free()
	var about := DevNotes.about("klang", group)
	var song := SoundLab.is_song(group)
	var title := Ui.label(SoundLab.name_of(group), 44, Ui.GOLD, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_detail.add_child(title)
	_text(_detail, "Name der Datei: " + group.trim_prefix("lied_"), 18, Color(Palette.MOON, 0.6))
	var play := _row(_detail, 10)
	_button(play, "Anhören (Leertaste)", func() -> void: SoundLab.listen(group), 26, Color("2f7fa6"))
	if song:
		_button(play, "Stopp", func() -> void: Sfx.music(""), 26)
	else:
		_button(play, "Wie heute im Spiel (V)", func() -> void: SoundLab.listen(group, true), 22)
		_button(play, "Fünfmal schnell", _five_times.bind(group), 22)
		_text(_detail, "Fassung", 22, Palette.COLD)
		var kinds := _row(_detail, 8)
		for kind: String in SoundLab.KINDS:
			var button := _button(kinds, SoundLab.KINDS[kind], func() -> void:
				SoundLab.choose(group, kind)
				pick(group)
				SoundLab.listen(group), 24, LIT if about.get("fassung", "") == kind else PLAIN)
			button.disabled = not SoundLab.has(group, kind)
		_text(_detail, "„Eigene“: Datei mit diesem Namen nach entwickler/eigene legen (wav, mp3 oder ogg).", 18, Color(Palette.MOON, 0.6))
		_slider(_detail, "Lautstärke", about.get("laut", 0.0), -18, 12, 1, "%+d dB", func(value: float) -> void: DevNotes.put("klang", group, "laut", value), func() -> void: SoundLab.listen(group))
		_slider(_detail, "Tonhöhe", about.get("hoch", 0.0), -12, 12, 1, "%+d Halbtöne", func(value: float) -> void: DevNotes.put("klang", group, "hoch", value), func() -> void: SoundLab.listen(group))
	_text(_detail, "Dein Urteil  (1 gefällt, 2 gefällt nicht)", 22, Palette.COLD)
	var judged := _row(_detail, 8)
	_verdicts(judged, int(about.get("urteil", 0)), func(verdict: int) -> void:
		DevNotes.put("klang", group, "urteil", verdict)
		_mark_rows())
	_field(judged, about.get("notiz", ""), "Was stört, was fehlt?", func(words: String) -> void: DevNotes.put("klang", group, "notiz", words))
	_button(_detail, "Alles zu diesem Klang zurücksetzen", func() -> void:
		DevNotes.forget("klang", group)
		pick(group), 18).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_space_down(_detail)
	_text(_detail, "Für alle Geräusche zusammen", 22, Palette.COLD)
	_slider(_detail, "Hall", DevNotes.data().hall * 100.0, 0, 100, 5, "%d %%", _set_room.bind("hall"), func() -> void: SoundLab.listen(_sound))
	_slider(_detail, "Helligkeit", DevNotes.data().hell * 100.0, 0, 100, 5, "%d %%", _set_room.bind("hell"), func() -> void: SoundLab.listen(_sound))
	var music := AudioServer.get_bus_index("Musik")
	_button(_detail, "Musik: %s" % ("aus" if AudioServer.is_bus_mute(music) else "an"), func() -> void:
		AudioServer.set_bus_mute(music, not AudioServer.is_bus_mute(music))
		pick(group), 20).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


func _set_room(value: float, what: String) -> void:
	DevNotes.data()[what] = value / 100.0
	DevNotes.save()
	SoundLab.apply_room()


func _five_times(group: String) -> void:
	for i in 5:
		SoundLab.listen(group)
		await get_tree().create_timer(0.28).timeout


func _pick_next(step: int) -> void:
	var all := SoundLab.groups()
	pick(all[posmod(all.find(_sound) + step, all.size())])
	SoundLab.listen(_sound)
	var row: Button = _rows[_sound]
	(row.get_parent().get_parent() as ScrollContainer).ensure_control_visible(row)


func _rate_sound(group: String, verdict: int) -> void:
	DevNotes.put("klang", group, "urteil", verdict)
	pick(group)


func _mark_rows() -> void:
	var done := 0
	for group: String in _rows:
		var about := DevNotes.about("klang", group)
		var verdict := int(about.get("urteil", 0))
		done += int(verdict != 0)
		var kind: String = about.get("fassung", "")
		_rows[group].text = "  %s%s" % [SoundLab.name_of(group), "   ·   " + SoundLab.KINDS[kind] if kind != "" else ""]
		_dress(_rows[group], LIT if group == _sound else [BAD, PLAIN, GOOD][verdict + 1])
	_progress.text = "%d von %d beurteilt. Pfeile hoch/runter: nächster Klang" % [done, _rows.size()]


func _show_notes() -> void:
	var list := _scroll(_body)
	var head := _row(list, 12)
	_text(head, "Gemerkte Stellen: %d. Alles steht auch in entwickler/ergebnis/Bewertung.md." % DevNotes.spots().size(), 22)
	_button(head, "Ordner öffnen", func() -> void:
		DevNotes.save()
		OS.shell_open(DevNotes.folder), 20)
	var spots := DevNotes.spots().duplicate()
	spots.reverse()
	for spot: Dictionary in spots:
		var row := _row(list, 14)
		var view := TextureRect.new()
		view.custom_minimum_size = Vector2(256, 144)
		view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if spot.bild != "" and FileAccess.file_exists(DevNotes.folder + "/" + spot.bild):
			view.texture = ImageTexture.create_from_image(Image.load_from_file(DevNotes.folder + "/" + spot.bild))
		row.add_child(view)
		var side := VBoxContainer.new()
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(side)
		var number := Game.LEVELS.find(spot.welt)
		_text(side, "%s, Punkt %d" % [_level_title(number), spot.punkt + 1], 24)
		var tools := _row(side, 8)
		_verdicts(tools, int(spot.urteil), func(verdict: int) -> void:
			spot.urteil = verdict
			DevNotes.save())
		_field(tools, spot.notiz, "Notiz", func(words: String) -> void:
			spot.notiz = words
			DevNotes.save())
		var more := _row(side, 8)
		_button(more, "Dorthin", func() -> void:
			visit(number, int(spot.punkt), _return_to.bind(spot)), 20, Color("2f7fa6"))
		_button(more, "Löschen", func() -> void:
			DevNotes.remove_spot(spot)
			show_tab("Notizen"), 20)


func _return_to(spot: Dictionary) -> void:
	var at := Vector3(spot.ort[0], spot.ort[1], spot.ort[2])
	var look: Array = spot.get("blick", [])
	if look.is_empty():
		walk.go_to(at)
	else:
		walk.fly_at(at, look[0], look[1])


func _build_strip() -> void:
	_strip = PanelContainer.new()
	_strip.add_theme_stylebox_override("panel", _fill(Color(DARK, 0.72), 8))
	_strip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_strip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_strip.offset_top = 6
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_strip)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 0)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.add_child(lines)
	_state = Ui.label("", 18, Ui.GOLD)
	lines.add_child(_state)
	_keys = Ui.label(KEYS, 15, Color(Palette.MOON, 0.85))
	lines.add_child(_keys)
	_message = Ui.label("", 40, Palette.MOON, true)
	_message.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message.offset_top = -260
	_message.add_theme_constant_override("outline_size", 14)
	_message.add_theme_color_override("font_outline_color", Palette.NIGHT)
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_message)


## Was gerade zu hören war, gleich daneben zum Beurteilen.
func _build_heard() -> void:
	_heard = PanelContainer.new()
	_heard.add_theme_stylebox_override("panel", _fill(Color(DARK, 0.72), 10))
	_heard.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_heard.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_heard.grow_vertical = Control.GROW_DIRECTION_BOTH
	_heard.offset_right = -10
	add_child(_heard)
	_heard_list = VBoxContainer.new()
	_heard_list.add_theme_constant_override("separation", 4)
	_heard.add_child(_heard_list)


func _show_heard() -> void:
	# Unter der Maus bleibt alles stehen, sonst klickt man daneben.
	if _heard.get_global_rect().has_point(_heard.get_global_mouse_position()) and _heard_seen != "":
		return
	var now := ",".join(SoundLab.heard)
	if now == _heard_seen:
		return
	_heard_seen = now
	for child in _heard_list.get_children():
		child.queue_free()
	_text(_heard_list, "Gerade gehört", 18, Palette.COLD)
	for group: String in SoundLab.heard:
		var row := _row(_heard_list, 4)
		var name_button := _button(row, SoundLab.name_of(group), func() -> void:
			tab = "Klänge"
			_sound = group
			open(), 17)
		name_button.custom_minimum_size.x = 170
		name_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_verdicts(row, int(DevNotes.about("klang", group).get("urteil", 0)), func(verdict: int) -> void: DevNotes.put("klang", group, "urteil", verdict), 15)


func _build_box() -> void:
	_box = PanelContainer.new()
	_box.add_theme_stylebox_override("panel", _fill(DARK, 26))
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	_box.hide()
	add_child(_box)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 14)
	_box.add_child(lines)
	_text(lines, "Notiz zu dieser Stelle", 28)
	_box_text = LineEdit.new()
	_box_text.custom_minimum_size = Vector2(900, 56)
	_box_text.add_theme_font_size_override("font_size", 26)
	_box_text.text_submitted.connect(func(_words: String) -> void: _finish_box(0))
	lines.add_child(_box_text)
	var row := _row(lines, 10)
	_button(row, "Gefällt", _finish_box.bind(1), 24, GOOD)
	_button(row, "Gefällt nicht", _finish_box.bind(-1), 24, BAD)
	_button(row, "Nur Notiz (Eingabe)", _finish_box.bind(0), 24)
	_button(row, "Abbrechen (Esc)", _close_box, 24)


func _finish_box(verdict: int) -> void:
	var words := _box_text.text.strip_edges()
	if words != "" or verdict != 0:
		_keep(verdict, words)
	_close_box()


func _close_box() -> void:
	_box_text.release_focus()
	_box.hide()
	_hold(false)


# ---------------------------------------------------------------- Bausteine

static func _level_title(number: int) -> String:
	return Game.TITLES[number] if number >= 0 else "Übungsraum"


func _verdicts(to: Container, chosen: int, changed: Callable, font_size := 20) -> void:
	var state := [chosen]
	var buttons := {}
	var paint := func() -> void:
		_dress(buttons[1], GOOD if state[0] == 1 else PLAIN)
		_dress(buttons[-1], BAD if state[0] == -1 else PLAIN)
	for verdict: int in [1, -1]:
		buttons[verdict] = _button(to, "gefällt" if verdict == 1 else "gefällt nicht", func() -> void:
			state[0] = 0 if state[0] == verdict else verdict
			changed.call(state[0])
			paint.call(), font_size)
	paint.call()


func _field(to: Container, words: String, hint: String, changed: Callable) -> LineEdit:
	var field := LineEdit.new()
	field.text = words
	field.placeholder_text = hint
	field.add_theme_font_size_override("font_size", 20)
	field.custom_minimum_size.x = 260
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.text_changed.connect(changed)
	field.text_submitted.connect(func(_w: String) -> void: field.release_focus())
	to.add_child(field)
	return field


func _slider(to: Container, title: String, value: float, low: float, high: float, step: float, unit: String, changed: Callable, released: Callable) -> void:
	var row := _row(to, 14)
	_text(row, title, 22).custom_minimum_size.x = 150
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.value = value
	slider.focus_mode = Control.FOCUS_NONE
	slider.custom_minimum_size = Vector2(460, 34)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var number := _text(row, unit % value, 22)
	slider.value_changed.connect(func(now: float) -> void:
		number.text = unit % now
		changed.call(now))
	slider.drag_ended.connect(func(moved: bool) -> void:
		if moved:
			released.call())


func _scroll(to: Container) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	to.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 7)
	scroll.add_child(list)
	return list


func _row(to: Container, gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", gap)
	to.add_child(row)
	return row


func _text(to: Container, words: String, font_size: int, color := Palette.MOON) -> Label:
	var made := Ui.label(words, font_size, color)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	to.add_child(made)
	return made


func _space(to: Container, wide: float) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.x = wide
	if wide <= 0.0:
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	to.add_child(gap)


func _space_down(to: Container) -> void:
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	to.add_child(gap)


## Ohne Tastaturfokus: Leertaste und Pfeile haben eigene Aufgaben.
func _button(to: Container, words: String, pressed: Callable, font_size: int, color := PLAIN) -> Button:
	var button := Button.new()
	button.text = words
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Palette.MOON)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color(Palette.MOON, 0.3))
	button.add_theme_stylebox_override("disabled", _fill(Color(PLAIN, 0.4), 8))
	_dress(button, color)
	button.pressed.connect(pressed)
	to.add_child(button)
	return button


static func _dress(button: Button, color: Color) -> void:
	button.add_theme_stylebox_override("normal", _fill(color, 8))
	button.add_theme_stylebox_override("hover", _fill(color.lightened(0.18), 8))
	button.add_theme_stylebox_override("pressed", _fill(color.darkened(0.2), 8))
	button.add_theme_color_override("font_color", Color("2a0f0a") if color == LIT else Palette.MOON)


static func _fill(color: Color, padding: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(8)
	box.set_content_margin_all(padding)
	return box
