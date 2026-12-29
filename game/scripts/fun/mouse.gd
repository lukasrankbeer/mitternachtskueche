class_name Mouse
extends Node3D
## Maus im Loch in der Wand. Lugt heraus, solange niemand zu nah kommt, und antwortet auf Rufe.

const NEAR := 3.6
const FAR := 13.0

var _mouse: Node3D
var _nose: Node3D
var _out := 0.0


## Der Ursprung liegt am Boden vor der Wand, die Maus schaut nach +x.
func _ready() -> void:
	add_to_group("ears")
	var night := Shapes.paint(Color("0b0616"), 1.0)
	var hole := Shapes.add(self, Shapes.tube(0.42, 0.42, 0.03), night, Vector3(0.02, 0.42, 0))
	hole.rotation.z = PI / 2.0
	Shapes.add(self, Shapes.box(Vector3(0.03, 0.42, 0.84)), night, Vector3(0.02, 0.21, 0))
	var trim := Shapes.add(self, Shapes.ring(0.42, 0.5), Stoff.paint(Color("8a6aa8"), "holz", 0.8), Vector3(0.02, 0.42, 0))
	trim.rotation.z = PI / 2.0
	_mouse = Node3D.new()
	add_child(_mouse)
	var fur := Stoff.paint(Color("9a8fb4"), "papier", 0.8)
	var pink := Shapes.paint(Color("e79ab0"))
	Shapes.add(_mouse, Shapes.ball(0.26), fur, Vector3(0, 0.27, 0)).scale = Vector3(1.3, 0.95, 0.9)
	_nose = Node3D.new()
	_nose.position = Vector3(0.3, 0.34, 0)
	_mouse.add_child(_nose)
	Shapes.add(_nose, Shapes.ball(0.18), fur).scale = Vector3(1.3, 1, 1)
	Shapes.add(_nose, Shapes.ball(0.045), pink, Vector3(0.24, 0, 0))
	for side: float in [-1.0, 1.0]:
		Shapes.add(_nose, Shapes.ball(0.12), pink, Vector3(-0.06, 0.17, side * 0.15)).scale = Vector3(0.35, 1, 1)
		Shapes.add(_nose, Shapes.ball(0.035), Shapes.paint(Color("ffe9b0"), 0.2, 0.8), Vector3(0.13, 0.06, side * 0.1))


func _process(delta: float) -> void:
	var nearest := INF
	for p: Player in get_tree().get_nodes_in_group("players"):
		nearest = minf(nearest, p.global_position.distance_to(global_position))
	var goal := 1.0 if nearest > NEAR and nearest < FAR else 0.0
	_out = move_toward(_out, goal, (0.7 if goal > 0.0 else 5.0) * delta)
	_mouse.position.x = lerpf(-0.75, 0.12, _out)
	_mouse.visible = _out > 0.02
	var time := Time.get_ticks_msec() / 1000.0
	_nose.position.y = 0.34 + sin(time * 14.0) * 0.012
	_nose.rotation.y = sin(time * 0.9) * 0.5 * _out


func is_out() -> bool:
	return _out > 0.8


func hear(p: Player) -> void:
	if p.global_position.distance_to(global_position) < FAR:
		Sfx.play("piep", -4.0)
		Efx.burst(self, "noten", global_position + Vector3(0.6, 0.4, 0), 0.7)
