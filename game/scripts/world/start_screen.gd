extends Control
## Beide machen mit "Springen" mit, wählen mit links/rechts und starten mit "Springen".

## So lange nach dem letzten Mitmachen startet noch nichts, sonst ginge es bei doppeltem Druck sofort los.
const CALM_TIME := 0.4

var _calm := 0.0
var _candidates: Array[PlayerInput] = []
var _stick_rested: Dictionary[PlayerInput, bool] = {}

var _devices: Array[Label] = []
var _keys: Array[KeyCaps] = []
var _boxes: Array[ShaderMaterial] = []
## Wer eben eine Figur bekommen hat, dessen Figur freut sich.
var _taken: Array[PlayerInput] = [null, null]

@onready var _figures: Array[Player] = [$Kitchen.get_node("%Funke"), $Kitchen.get_node("%Eis")]
@onready var _hint: Label = %Hint


func _ready() -> void:
	_dress()
	Lobby.reset()
	_candidates = [PlayerInput.keyboard(1), PlayerInput.keyboard(2)]
	for number in Input.get_connected_joypads():
		_candidates.append(PlayerInput.joypad(number))
	Input.joy_connection_changed.connect(_on_joypad)
	_show()


## Beide Figuren stehen groß im Bild, darunter je eine Karte.
func _dress() -> void:
	Pace.keep(self)
	Mood.vignette(self)
	Sfx.music("titel", "titel")
	var camera := $Kitchen/Camera as Camera3D
	camera.fov = 34.0
	camera.look_at_from_position(Vector3(4.0, 2.1, 9.6), Vector3(4.0, 0.15, 1.7))
	for kind in 2:
		_figures[kind].position = Vector3([2.55, 5.45][kind], 0.05, 1.7)
	%Heading.add_theme_font_override("font", Ui.headline())
	%Heading.add_theme_font_size_override("font_size", 84)
	for label: Label in [%Heading, %Hint]:
		label.add_theme_color_override("font_color", Palette.MOON)
		label.add_theme_color_override("font_outline_color", Palette.NIGHT)
		label.add_theme_constant_override("outline_size", 18)
	%Heading.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 40)
	%Heading.grow_horizontal = Control.GROW_DIRECTION_BOTH
	Ui.burn(%Heading)
	for kind in 2:
		_add_card(kind)


func _add_card(kind: int) -> void:
	var color := Palette.HEAT if kind == 0 else Palette.COLD
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Ui.frame(card, kind, 24, 0.9, 0.0, 32.0)
	var list := VBoxContainer.new()
	list.alignment = BoxContainer.ALIGNMENT_CENTER
	list.add_theme_constant_override("separation", 6)
	card.add_child(list)
	list.add_child(Ui.burn(Ui.label(Tips.NAMES[kind], 58, color, true), kind))
	list.add_child(Ui.label(["Macht heiß: schmelzen, dampfen, ploppen", "Macht kalt: gefrieren, kühlen, festmachen"][kind], 28, Color(Palette.MOON, 0.85)))
	var device := Ui.label("", 32)
	list.add_child(device)
	var keys := KeyCaps.new()
	keys.centered = true
	keys.tint = color.lerp(Palette.MOON, 0.55)
	list.add_child(keys)
	%Cards.add_child(card)
	_devices.append(device)
	_keys.append(keys)
	_boxes.append(card.material as ShaderMaterial)


func _input(event: InputEvent) -> void:
	for input in _candidates:
		input.feed(event)


func _process(delta: float) -> void:
	_calm -= delta
	for input in _candidates:
		if input.take_pressed(&"pause"):
			Game.to_title()
			return
		var side := absf(input.move().x) > 0.5
		if side and _stick_rested.get(input, true) and Lobby.has(input):
			Lobby.toggle_kind(input)
			_show()
		_stick_rested[input] = not side
		if input.take_pressed(&"jump"):
			if Lobby.has(input) and Lobby.size() == 2:
				if _calm <= 0.0:
					Game.start()
					return
				continue
			if not Lobby.has(input):
				_calm = CALM_TIME
			Lobby.join(input)
			_show()


func _show() -> void:
	var joined := _candidates.filter(func(input: PlayerInput) -> bool: return Lobby.has(input))
	for kind in 2:
		var input := Lobby.input_for(kind) if not joined.is_empty() else null
		_devices[kind].text = _device_name(input)
		_devices[kind].add_theme_color_override("font_color", Color(Palette.MOON, 0.5) if input == null else Palette.MOON)
		_keys[kind].show_for(input)
		# Wer mitmacht, dessen Karte brennt oder gefriert erst richtig.
		_boxes[kind].set_shader_parameter("heat", 0.0 if input == null else 1.0)
		if input != null and _taken[kind] != input:
			_figures[kind].launch(0.8)
			Sfx.play("ruf_funke" if kind == 0 else "ruf_eis", -4.0)
		_taken[kind] = input
	_hint.text = "Springen drücken: Los geht's!     Links / rechts: Figuren tauschen\nAndere Tasten? Hauptmenü, Einstellungen" if joined.size() == 2 \
		else "Springen drücken, um mitzumachen\nPerson 1: %s     Person 2:  %s      Controller: %s" % [
			PlayerInput.key_label(PlayerInput.key_for(1, &"jump")), PlayerInput.key_label(PlayerInput.key_for(2, &"jump")),
			PlayerInput.button_label(PlayerInput.button_for(&"jump"))]


func _device_name(input: PlayerInput) -> String:
	if input == null:
		return "Noch frei"
	if input.device >= 0:
		return "Controller %d" % (input.device + 1)
	return "Tastatur"


func _on_joypad(number: int, connected: bool) -> void:
	if not connected:
		for input: PlayerInput in _candidates.filter(func(i: PlayerInput) -> bool: return i.device == number):
			Lobby.leave(input)
			_candidates.erase(input)
		_show()
	elif not _candidates.any(func(i: PlayerInput) -> bool: return i.device == number):
		_candidates.append(PlayerInput.joypad(number))
