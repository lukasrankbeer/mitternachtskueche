class_name PowerUser
extends Node3D
## Findet das Ding vor der Figur und wirkt, solange die Taste gehalten wird.

const RANGE := 1.5
const HOLD_TIME := 0.4
const RESCUE_TIME := 1.5

var target: Thing
var hold_time := 0.0

@onready var player: Player = get_parent()


func _physics_process(delta: float) -> void:
	var able := player.can_act and not player.in_danger and player.input != null
	var found := _find() if able else null
	if found != target:
		_aim_at(found)
	if target == null or not player.input.held(&"power"):
		hold_time = 0.0
		return
	hold_time += delta
	if hold_time >= needed_time():
		hold_time = 0.0
		target.reaction.apply(power())


func _exit_tree() -> void:
	_aim_at(null)


func power() -> Reaction.Power:
	return Reaction.Power.HEAT if player.kind == Player.Kind.FUNKE else Reaction.Power.COLD


func needed_time() -> float:
	return RESCUE_TIME if target != null and target.has_victim() else HOLD_TIME


## Hält die Figur gerade die Kraft auf ein Ziel?
func is_active() -> bool:
	return hold_time > 0.0


func _aim_at(next: Thing) -> void:
	if is_instance_valid(target):
		target.set_highlight(false)
	target = next
	hold_time = 0.0
	if target != null:
		target.set_highlight(true)


## Was vor der Figur liegt, geht vor dem, worauf sie steht. Sonst taut Funke auf dem Eis sein eigenes Eis.
func _find() -> Thing:
	var beneath: Thing
	for step in 7:
		var point := player.global_position + player.facing * RANGE * step / 6.0
		for thing: Thing in get_tree().get_nodes_in_group("things"):
			if thing.covers(point) and thing.reaction.would_change(power()):
				if not thing.touches(player.global_position):
					return thing
				if beneath == null:
					beneath = thing
	return beneath
