class_name TestRoom
extends Node3D
## Drei Rätsel hintereinander. Der Raum läuft in Richtung -z.

signal finished

## Ab dieser Tiefe (z) gilt der nächste Kontrollpunkt, sobald beide dort stehen.
const CHECKPOINT_LINES: Array[float] = [INF, -29.0, -46.5]
const DONE_TIME := 3.0

var checkpoint := 0
var _done_age := -1.0

@onready var session: Session = %Session
@onready var camera: SharedCamera = %Camera
@onready var puddle: Thing = %Puddle
@onready var hot_plate: Thing = %HotPlate
@onready var steam_pool: Thing = %SteamPool
@onready var butter: Thing = %Butter
@onready var door: Door = %Door
@onready var pause_menu: PauseMenu = %PauseMenu
@onready var _spots: Array[Node] = %Checkpoints.get_children()
@onready var _plates: Array[Node] = %Plates.get_children()
@onready var _step_plate: PressurePlate = %StepPlate
@onready var _steps: Array[Node] = %Steps.get_children()
@onready var _goal: Node3D = %Goal
@onready var _done_label: Label = %Done


func _ready() -> void:
	if Lobby.size() < 2:
		Lobby.reset()
		Lobby.join(PlayerInput.keyboard(1))
		Lobby.join(PlayerInput.keyboard(2))
	var players: Array[Player] = [%Funke, %Eis]
	for p in players:
		p.input = Lobby.input_for(p.kind)
		p.input.release_all()
		p.input.disconnected.connect(_on_disconnected)
		p.move_filter = camera.clamp_move
	session.players = players
	camera.players = players
	session.restarted.connect(camera.snap)
	Input.joy_connection_changed.connect(_on_joypad)
	pause_menu.chosen.connect(_on_menu_chosen)
	go_to_checkpoint(0)


func _input(event: InputEvent) -> void:
	for p in session.players:
		p.input.feed(event)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		_release_inputs()


func _process(_delta: float) -> void:
	var pressed := false
	for p in session.players:
		pressed = p.input.take_pressed(&"pause") or pressed
	if not pressed:
		return
	if get_tree().paused:
		pause_menu.choose(&"resume")
	else:
		_release_inputs()
		pause_menu.open()


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	for step: Step in _steps:
		step.raised = _step_plate.is_pressed()
	if _plates.all(func(plate: PressurePlate) -> bool: return plate.is_pressed()):
		door.open()
	if checkpoint + 1 < CHECKPOINT_LINES.size() and _both_stand_past(CHECKPOINT_LINES[checkpoint + 1]):
		checkpoint += 1
		session.set_checkpoint(_spots[checkpoint].global_position)
	if _done_age >= 0.0:
		_done_age += delta
		if _done_age >= DONE_TIME:
			session.swap_kinds()
			go_to_checkpoint(0)
	elif _both_stand_past(_goal.global_position.z + 1.5):
		_done_age = 0.0
		_done_label.show()
		finished.emit()


func go_to_checkpoint(number: int) -> void:
	checkpoint = number
	_done_age = -1.0
	_done_label.hide()
	if number < 2:
		door.close()
	session.set_checkpoint(_spots[number].global_position)
	session.restart()


func is_done() -> bool:
	return _done_age >= 0.0


func steps_raised() -> bool:
	return _step_plate.is_pressed()


func _both_stand_past(z: float) -> bool:
	return session.players.all(func(p: Player) -> bool:
		return p.can_act and p.is_on_floor() and p.global_position.z <= z)


func _release_inputs() -> void:
	for p in session.players:
		p.input.release_all()


func _on_disconnected() -> void:
	if is_inside_tree():
		_release_inputs()
		pause_menu.open("Ein Controller ist getrennt.")


## Nach dem Verbinden kann ein Controller eine andere Nummer haben. Dann übernimmt er den freien Platz.
func _on_joypad(number: int, connected: bool) -> void:
	if not connected or session.players.any(func(p: Player) -> bool: return p.input.device == number):
		return
	for p in session.players:
		if p.input.lost:
			p.input.device = number
			p.input.lost = false
			return


func _on_menu_chosen(action: StringName) -> void:
	_release_inputs()
	match action:
		&"swap":
			session.swap_kinds()
		&"restart":
			go_to_checkpoint(0)
		&"quit":
			get_tree().quit()
