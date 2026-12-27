@tool
class_name ToastSlot
extends Thing
## Butterfleck vor dem Toaster. Geschmolzen hält er eine Scheibe fest, eingefroren wird daraus eine Stufe.

@export var step_path: NodePath

var has_toast := false
var _slab: Node3D


func _ready() -> void:
	super()
	if not Engine.is_editor_hint():
		_slab = Toast.slab(self)
		_slab.position.y = 0.4
		_slab.rotation = Vector3(0.12, 0.2, 0.1)
		_slab.hide()


func catch_toast() -> bool:
	if reaction.state != Reaction.State.MELTED or has_toast:
		return false
	has_toast = true
	_slab.show()
	Sfx.play("platsch")
	return true


func is_fixed() -> bool:
	return has_toast and reaction.state == Reaction.State.SOLID


func wants_toast() -> bool:
	return reaction.state == Reaction.State.MELTED and not has_toast


func reset() -> void:
	has_toast = false
	if _slab != null:
		_slab.hide()
	_step().raised = false
	super()


func _on_changed(state: Reaction.State) -> void:
	super(state)
	if state == Reaction.State.SOLID and has_toast:
		reaction.locked = true
		_step().raised = true
		Sfx.play("einrasten")


func _step() -> Step:
	return get_node(step_path)
