extends Control
## Beide machen mit "Springen" mit, wählen mit links/rechts und starten mit "Springen".

## So lange nach dem letzten Mitmachen startet noch nichts, sonst ginge es bei doppeltem Druck sofort los.
const CALM_TIME := 0.4

var _calm := 0.0
var _candidates: Array[PlayerInput] = []
var _stick_rested: Dictionary[PlayerInput, bool] = {}

@onready var _cards: Array[Label] = [%Card1, %Card2]
@onready var _hint: Label = %Hint


func _ready() -> void:
	Lobby.reset()
	_candidates = [PlayerInput.keyboard(1), PlayerInput.keyboard(2)]
	for number in Input.get_connected_joypads():
		_candidates.append(PlayerInput.joypad(number))
	Input.joy_connection_changed.connect(_on_joypad)
	_show()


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
		_cards[kind].text = "%s\n\n%s" % [["Funke", "Eiswürfel"][kind], _device_name(input)]
	_hint.text = "Springen drücken: Los geht's!     Links / rechts: Figuren tauschen" if joined.size() == 2 \
		else "Springen drücken, um mitzumachen\nPerson 1: %s     Person 2:  %s      Controller: %s" % [
			PlayerInput.key_label(PlayerInput.key_for(1, &"jump")), PlayerInput.key_label(PlayerInput.key_for(2, &"jump")),
			PlayerInput.button_label(PlayerInput.button_for(&"jump"))]


func _device_name(input: PlayerInput) -> String:
	if input == null:
		return "frei"
	if input.device >= 0:
		return "Controller %d" % (input.device + 1)
	return "Tastatur: " + input.short_name()


func _on_joypad(number: int, connected: bool) -> void:
	if not connected:
		for input: PlayerInput in _candidates.filter(func(i: PlayerInput) -> bool: return i.device == number):
			Lobby.leave(input)
			_candidates.erase(input)
		_show()
	elif not _candidates.any(func(i: PlayerInput) -> bool: return i.device == number):
		_candidates.append(PlayerInput.joypad(number))
