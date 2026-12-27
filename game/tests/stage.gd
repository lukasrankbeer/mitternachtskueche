class_name Stage
extends TestCase
## Kleine Bühne für Tests mit echter Physik.


func block(size: Vector3, top_center: Vector3) -> Block:
	var b := Block.make(size, top_center)
	add_child(b)
	return b


func player(kind: Player.Kind, at: Vector3) -> Player:
	var p: Player = load("res://scenes/player.tscn").instantiate()
	p.kind = kind
	p.input = PlayerInput.joypad(kind)
	p.position = at
	add_child(p)
	return p


## Lenkt eine Figur in eine Richtung der Welt (x, z), wie es der Stick täte.
func steer(p: Player, world_dir: Vector2) -> void:
	var stick := Vector3(world_dir.x, 0, world_dir.y).rotated(Vector3.UP, -Player.VIEW_YAW)
	for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var e := InputEventJoypadMotion.new()
		e.device = p.input.device
		e.axis = axis
		e.axis_value = stick.x if axis == JOY_AXIS_LEFT_X else stick.z
		p.input.feed(e)


func press(p: Player, button: JoyButton, down := true) -> void:
	var e := InputEventJoypadButton.new()
	e.device = p.input.device
	e.button_index = button
	e.pressed = down
	p.input.feed(e)
