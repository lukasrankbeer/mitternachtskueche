@tool
class_name Floe
extends Thing
## Salzwasser: Eiswürfels Kälte reicht dafür nicht. Nur ein Schneeball vom Frostbart macht daraus eine Scholle.

const SALT := Color("2f8f8a")


func _ready() -> void:
	tint = SALT
	super()
	reaction.locked = true


func reset() -> void:
	super()
	reaction.locked = true


func freeze() -> void:
	reaction.locked = false
	reaction.lasting = 1.0
	if reaction.state == Reaction.State.ICE:
		reaction._age = 0.0
	else:
		reaction.apply(Reaction.Power.COLD)
	reaction.locked = true
