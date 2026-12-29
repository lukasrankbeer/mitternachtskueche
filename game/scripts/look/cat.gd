class_name Cat
extends Node3D
## Die Küchenkatze. Schaut den Figuren nach, blinzelt und wedelt.

## Wache im Rätsel: schaut nur dorthin, wohin man sie lenkt, und schnurrt nicht.
var guard := false
var target: Player

var _head: Node3D
var _tail: Array[Node3D] = []
var _eyes: Array[MeshInstance3D] = []
var _blink := 2.0


## Ruft jemand in der Nähe, schnurrt sie.
func hear(p: Player) -> void:
	if not guard and p.global_position.distance_to(global_position) < 7.0:
		Sfx.play("schnurren")
		Efx.burst(self, "herzen", global_position + Vector3.UP * 2.6, 1.6)
		_blink = 0.0


func _ready() -> void:
	add_to_group("ears")
	var fur := Stoff.paint(Color("2b2140"), "papier", 1.4)
	var glow := Shapes.paint(Color("ffd35a"), 0.4, 1.6)
	Shapes.add(self, Shapes.ball(1.0), fur, Vector3(0, 0.85, 0)).scale = Vector3(0.95, 1.05, 0.8)
	for side: float in [-1.0, 1.0]:
		Shapes.add(self, Shapes.ball(0.28), fur, Vector3(side * 0.42, 0.18, 0.6)).scale = Vector3(0.9, 0.7, 1.4)
	_head = Node3D.new()
	_head.position = Vector3(0, 2.0, 0.25)
	add_child(_head)
	Shapes.add(_head, Shapes.ball(0.68), fur).scale = Vector3(1.1, 0.92, 0.9)
	for side: float in [-1.0, 1.0]:
		var ear := Shapes.add(_head, Shapes.tube(0.0, 0.3, 0.55), fur, Vector3(side * 0.42, 0.62, 0))
		ear.rotation.z = side * -0.25
		var eye := Shapes.add(_head, Shapes.ball(0.16), glow, Vector3(side * 0.28, 0.08, 0.55))
		eye.scale = Vector3(1.0, 1.0, 0.4)
		Shapes.add(eye, Shapes.ball(0.09), Shapes.paint(Color("160d20")), Vector3(0, 0, 0.14)).scale = Vector3(0.45, 1.5, 0.5)
		_eyes.append(eye)
	Shapes.add(_head, Shapes.ball(0.07), Shapes.paint(Color("d98a9a")), Vector3(0, -0.12, 0.62))
	var from: Node3D = self
	for i in 6:
		var part := Node3D.new()
		part.position = Vector3(0.85, 0.25, 0.1) if i == 0 else Vector3(0.36, 0, 0)
		from.add_child(part)
		Shapes.add(part, Shapes.ball(0.2 - i * 0.012), fur, Vector3(0.18, 0, 0)).scale = Vector3(1.6, 1, 1)
		_tail.append(part)
		from = part


func _process(delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	for i in _tail.size():
		_tail[i].rotation = Vector3(0, sin(time * 1.4 - i * 0.6) * 0.25, 0.05 - i * 0.05 + sin(time * 0.9 - i * 0.5) * 0.14)
	_blink -= delta
	if _blink < -0.16:
		_blink = randf_range(1.5, 5.0)
	for eye in _eyes:
		eye.scale.y = 0.08 if _blink < 0.0 else 1.0
	var nearest: Player
	for p: Player in get_tree().get_nodes_in_group("players"):
		if not p.fallen and (nearest == null or p.global_position.distance_to(global_position) < nearest.global_position.distance_to(global_position)):
			nearest = p
	if guard:
		nearest = target
	if nearest != null:
		var way := to_local(nearest.global_position) - _head.position
		var goal := Vector3(clampf(-atan2(way.y, Vector2(way.x, way.z).length()), -0.3, 0.6), clampf(atan2(way.x, way.z), -0.9, 0.9), 0)
		_head.rotation = _head.rotation.lerp(goal, 1.0 - exp((-7.0 if guard else -2.5) * delta))
