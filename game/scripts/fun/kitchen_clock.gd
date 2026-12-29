class_name KitchenClock
extends Node3D
## Wanduhr, die die echte Uhrzeit zeigt. Schaut nach +z.

var _hands: Array[Node3D] = []


func _ready() -> void:
	Shapes.add(self, Shapes.tube(0.62, 0.62, 0.12), Stoff.paint(Color("b8b0a4"), "keramik", 1.2)).rotation.x = PI / 2.0
	Shapes.add(self, Shapes.ring(0.58, 0.72), Stoff.paint(Color("c9506b"), "keramik", 1.2)).rotation.x = PI / 2.0
	var dark := Shapes.paint(Color("2a1a40"))
	for i in 12:
		var turn := i * TAU / 12.0
		var mark := Shapes.add(self, Shapes.box(Vector3(0.035, 0.12 if i % 3 == 0 else 0.06, 0.02)), dark, Vector3(sin(turn), cos(turn), 0) * 0.48 + Vector3(0, 0, 0.07))
		mark.rotation.z = -turn
	for look: Array in [[0.3, 0.06], [0.44, 0.04]]:
		var hand := Node3D.new()
		hand.position.z = 0.09
		add_child(hand)
		Shapes.add(hand, Shapes.box(Vector3(look[1], look[0], 0.02)), dark, Vector3(0, look[0] / 2.0, 0))
		_hands.append(hand)
	Shapes.add(self, Shapes.ball(0.05), dark, Vector3(0, 0, 0.09))


func _process(_delta: float) -> void:
	var now := Time.get_time_dict_from_system()
	_hands[0].rotation.z = -(now.hour % 12 + now.minute / 60.0) * TAU / 12.0
	_hands[1].rotation.z = -(now.minute + now.second / 60.0) * TAU / 60.0
