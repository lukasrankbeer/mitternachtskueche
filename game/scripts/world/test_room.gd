class_name TestRoom
extends Level
## Übungsraum mit drei Rätseln. Nach dem Ziel tauschen die Figuren, und es geht von vorn los.

@onready var puddle: Thing = %Puddle
@onready var hot_plate: Thing = %HotPlate
@onready var steam_pool: Thing = %SteamPool
@onready var butter: Thing = %Butter
@onready var door: Door = %Door
@onready var _plates: Array[Node] = %Plates.get_children()
@onready var _step_plate: PressurePlate = %StepPlate
@onready var _steps: Array[Node] = %Steps.get_children()


func go_to_checkpoint(number: int) -> void:
	if number < 2:
		door.close()
	super(number)


func steps_raised() -> bool:
	return _step_plate.is_pressed()


func tip(p: Player, partner: Player, power: String) -> String:
	return Tips.practice(self, p, partner, power)


func _rules(_delta: float) -> void:
	for step: Step in _steps:
		step.raised = _step_plate.is_pressed()
	if _plates.all(func(plate: PressurePlate) -> bool: return plate.is_pressed()):
		door.open()


func _leave() -> void:
	session.swap_kinds()
	go_to_checkpoint(0)
