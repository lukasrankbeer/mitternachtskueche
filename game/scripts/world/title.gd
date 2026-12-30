extends Control
## Hauptmenü mit Abschnittswahl, Tasten und Lautstärke.

const ACTIONS := {
	&"up": "Hoch", &"down": "Runter", &"left": "Links", &"right": "Rechts",
	&"jump": "Springen", &"power": "Kraft", &"grab": "Greifen", &"call": "Rufen",
}
## Steht statt einer Person für die Tasten aller Controller.
const PAD := 0
## Alte Tastenfolge aus einer anderen Zeit.
const SECRET: Array[StringName] = [&"ui_up", &"ui_up", &"ui_down", &"ui_down", &"ui_left", &"ui_right", &"ui_left", &"ui_right"]

var _page: MenuPage
var _waiting_for: StringName = &""
var _waiting_person := 0
var _back: Callable
var _steps: Array[StringName] = []

@onready var _center: CenterContainer = %Center
@onready var _title: Control = %Title
@onready var _dark: ColorRect = %Dunkel


func _ready() -> void:
	MenuPage.add_controls()
	if _jump_to_level():
		return
	Game.upgrade_save()
	Pace.keep(self)
	Sfx.music("titel", "titel")
	show_main()
	_line_up_ducks.call_deferred()


## Zum Ausprobieren: Mitternachtskueche.exe -- abschnitt=3 startet gleich Abschnitt 3 mit zwei Tastaturhälften.
func _jump_to_level() -> bool:
	for word in OS.get_cmdline_user_args():
		if word == "klangwerkstatt" and not Game.jumped:
			Game.jumped = true
			Game.visit(Game.WORKSHOP)
			return true
		var number := word.trim_prefix("abschnitt=").to_int() if word.begins_with("abschnitt=") else 0
		if number >= 1 and number <= Game.LEVELS.size() and not Game.jumped:
			Game.jumped = true
			# Mit einer Kopie des Spielstands, damit das Ausprobieren den echten nicht verändert.
			Settings.use_copy("user://ausprobieren.cfg")
			Game.upgrade_save()
			Game.current = number - 1
			Game._go(Game.scene_path())
			return true
	return false


func _input(event: InputEvent) -> void:
	if _waiting_for != &"":
		_take_key(event)
		return
	_listen_for_secret(event)
	if _is_back(event) and _back.is_valid():
		get_viewport().set_input_as_handled()
		_back.call()


func _listen_for_secret(event: InputEvent) -> void:
	for step: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right"]:
		if event.is_action_pressed(step):
			_steps.append(step)
			_steps = _steps.slice(-SECRET.size())
			if _steps == SECRET:
				_steps.clear()
				_party()


func _party() -> void:
	Settings.store("spiel", "party", true)
	Hats.wear(Hats.Kind.PARTY)
	Sfx.play("tor")
	for p: Player in get_tree().get_nodes_in_group("players"):
		p.figure.call_out("Party!")
		Efx.burst($Kitchen, "konfetti", p.global_position, 1.6)
	for duck: Duck in get_tree().get_nodes_in_group("ducks"):
		duck.squeak()


## Gefundene Quietscheenten stehen vorn auf der Arbeitsplatte.
func _line_up_ducks() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var view := get_viewport().get_visible_rect().size
	for i in Game.LEVELS.size():
		if not Game.has_duck(i):
			continue
		var at := view * Vector2(0.5 + i * 0.045, 0.86 + (i % 2) * 0.05)
		var from := camera.project_ray_origin(at)
		var way := camera.project_ray_normal(at)
		var duck := Duck.new()
		duck.known = true
		$Kitchen.add_child(duck)
		duck.global_position = from + way * (from.y / -way.y)
		duck.rotation.y = 0.5 - i * 0.18
		duck.scale = Vector3.ONE * 0.7


func _is_back(event: InputEvent) -> bool:
	return event.is_pressed() and (event is InputEventKey and event.physical_keycode == KEY_ESCAPE
		or event is InputEventJoypadButton and event.button_index == JOY_BUTTON_B)


func show_main() -> void:
	_new_page(true)
	# Mit dem Schriftzug darüber passen acht Knöpfe nur dicht beieinander ins Bild.
	_page.add_theme_constant_override("separation", 2)
	_back = Callable()
	if Game.has_save():
		_page.add_button("Weiterspielen: " + Game.TITLES[Game.saved_level()], Game.resume)
	_page.add_button("Neues Spiel", _ask_new_game if Game.has_save() else Game.new_game)
	_page.add_button("Abschnitt wählen", show_levels)
	_page.add_button("Übungsraum", Game.choose_figures.bind(Game.PRACTICE))
	_page.add_button("Klangwerkstatt", Game.choose_figures.bind(Game.WORKSHOP))
	_page.add_button("Einstellungen", show_settings)
	_page.add_button("Über das Spiel", show_about)
	_page.add_button("Beenden", get_tree().quit)
	_page.focus_first()


## Von vorn beginnen löscht Gesammeltes. Das soll niemandem aus Versehen passieren.
func _ask_new_game() -> void:
	_new_page()
	_back = show_main
	_page.add_text("Wirklich von vorn?", 60)
	_page.add_text("Euer Sternenzucker und eure Stufen beginnen dann bei null.\nHüte, Enten, Bestzeiten und offene Abschnitte bleiben.", 30)
	_page.add_button("Nein, zurück", show_main)
	_page.add_button("Ja, von vorn", Game.new_game)
	_page.focus_first()


func show_about() -> void:
	_new_page()
	_back = show_main
	_page.add_text("Über das Spiel", 60)
	_page.add_text("Mitternachtsküche ist ein Abenteuer für zwei\nan einem Bildschirm. Keiner schafft es allein.", 32)
	_page.add_text("Gebaut mit der Godot Engine (MIT-Lizenz),\nEffekte mit Effekseer (MIT-Lizenz), Physik mit Jolt (MIT-Lizenz).\nAlle Lizenztexte liegen im Ordner des Spiels.", 26)
	_page.add_text("Danke an die Katze.", 26)
	_page.add_button("Zurück", show_main)
	_page.focus_first()


func show_levels() -> void:
	_new_page()
	_back = show_main
	_dark.show()
	_page.add_text("Abschnitt wählen", 60)
	_page.add_text("Sternenzucker %d von %d   ·   Quietscheenten %d von %d   ·   Stufe %d:  %s und %s" % [
		Game.all_stars(), Game.STARS * Game.LEVELS.size(), Game.all_ducks(), Game.LEVELS.size(),
		Growth.level(), Growth.title(Player.Kind.FUNKE), Growth.title(Player.Kind.EIS)], 28)
	_page.start_grid(2)
	# Links die Arbeitsplatte, rechts der Kühlschrank
	for area: Array in [["Die Arbeitsplatte", Ui.FIRE], ["Der Kühlschrank", Ui.ICE]]:
		_page._grid.add_child(Ui.burn(Ui.label(area[0], 38, Ui.GOLD, true), area[1]))
	for row in Game.TOASTER + 1:
		for i: int in [row, Game.TOASTER + 1 + row]:
			if i < Game.LEVELS.size():
				_add_level(i)
			else:
				_page._grid.add_child(Control.new())
	_page.end_grid()
	_page.add_button("Zurück", show_main)
	_page.focus_first()


func _add_level(i: int) -> void:
	var best := "   ·   " + Game.clock(Game.best_time(i)) if Game.best_time(i) > 0.0 else ""
	var button := _page.add_button("%d   %s   ·   %d / %d%s" % [i + 1, Game.TITLES[i], Game.stars_in(i), Game.STARS, best], Game.choose_figures.bind(i))
	button.custom_minimum_size.x = 740
	(button.material as ShaderMaterial).set_shader_parameter("cold", Ui.FIRE if i <= Game.TOASTER else Ui.ICE)
	button.disabled = i > Game.unlocked()
	if Game.stars_in(i) == Game.STARS:
		button.add_theme_color_override("font_color", Ui.GOLD)
	if button.disabled:
		button.text = "%d   noch nicht erreicht" % (i + 1)
		button.focus_mode = Control.FOCUS_NONE


func show_settings() -> void:
	_new_page()
	_back = show_main
	_page.add_text("Einstellungen", 60)
	_page.add_button("Ton", _show_part.bind(Options.add_sound))
	_page.add_button("Bild", _show_part.bind(func(page: MenuPage) -> void: Options.add_picture(page, _toggle_graphics)))
	_page.add_button("Spielhilfen", _show_part.bind(Options.add_help))
	_page.add_button("Hüte:   %s" % Hats.NAMES[Hats.worn()], func() -> void:
		Hats.wear(Hats.next())
		show_settings())
	_page.add_button("Tasten Person 1", show_keys.bind(1))
	_page.add_button("Tasten Person 2", show_keys.bind(2))
	_page.add_button("Tasten Controller", show_keys.bind(PAD))
	_page.add_button("Zurück", show_main)
	_page.focus_first()


## Eine Unterseite der Einstellungen.
func _show_part(fill: Callable) -> void:
	_new_page()
	_back = show_settings
	fill.call(_page)
	_page.add_button("Zurück", show_settings)
	_page.focus_first()


func _toggle_graphics() -> void:
	Mood.switch_all(get_tree())


func show_keys(person: int, focus: StringName = &"") -> void:
	_new_page()
	_back = show_settings
	_page.add_theme_constant_override("separation", 8)
	_page.add_text("Tasten Controller" if person == PAD else "Tasten Person %d" % person, 56)
	for action: StringName in ACTIONS:
		if person == PAD and not action in PlayerInput.BUTTONS.values():
			continue
		var button := _page.add_button("%s:   %s" % [ACTIONS[action], _key_text(person, action)],
			_wait_for_key.bind(person, action))
		if action == focus:
			button.grab_focus.call_deferred()
	_page.add_button("Tasten zurücksetzen" if person == PAD else "Tasten beider zurücksetzen", func() -> void:
		if person == PAD:
			PlayerInput.reset_buttons()
		else:
			PlayerInput.reset_keys()
		show_keys(person))
	_page.add_button("Zurück", show_settings)
	if focus == &"":
		_page.focus_first()


func _key_text(person: int, action: StringName) -> String:
	return PlayerInput.button_label(PlayerInput.button_for(action)) if person == PAD \
		else PlayerInput.key_label(PlayerInput.key_for(person, action))


func _wait_for_key(person: int, action: StringName) -> void:
	_waiting_person = person
	var focused := get_viewport().gui_get_focus_owner() as Button
	focused.text = "%s:   Taste drücken ... (%s bricht ab)" % [ACTIONS[action], "Plus / Minus" if person == PAD else "Esc"]
	_waiting_for = action


func _take_key(event: InputEvent) -> void:
	if event is InputEventMouse:
		return
	get_viewport().set_input_as_handled()
	if not (event is InputEventKey or event is InputEventJoypadButton) or not event.is_pressed() or event.is_echo():
		return
	var pad_event := event as InputEventJoypadButton
	var stop: bool = event is InputEventKey and event.physical_keycode == KEY_ESCAPE \
		or pad_event != null and pad_event.button_index in [JOY_BUTTON_START, JOY_BUTTON_BACK]
	if not stop and (pad_event != null) != (_waiting_person == PAD):
		return
	if not stop and pad_event != null and not pad_event.button_index in PlayerInput.BUTTON_NAMES:
		return
	var action := _waiting_for
	_waiting_for = &""
	if stop:
		pass
	elif pad_event != null:
		PlayerInput.set_button(action, pad_event.button_index)
	else:
		PlayerInput.set_key(_waiting_person, action, event.physical_keycode)
	show_keys(_waiting_person, action)


func _new_page(with_title := false) -> void:
	if _page != null:
		_page.queue_free()
	_title.visible = with_title
	_dark.hide()
	_page = MenuPage.new()
	_center.add_child(_page)
	if is_inside_tree() and DisplayServer.get_name() != "headless":
		_page.modulate.a = 0.0
		_page.create_tween().tween_property(_page, "modulate:a", 1.0, 0.16)
