class_name Duck
extends Node3D
## Quietscheente. In jedem Abschnitt steckt eine, gefundene Enten stehen später im Titelbild.

signal found

const REACH := 1.1

var _model: Node3D
var _squeeze := 0.0
var _quiet := 0.0
var known := false


func _ready() -> void:
	add_to_group("ducks")
	_model = Node3D.new()
	add_child(_model)
	var skin := Stoff.paint(Color("ffd23f"), "keramik", 1.0, 0.6)
	var beak := Stoff.paint(Color("ff8a3c"), "keramik", 1.0, 0.7)
	var dark := Shapes.paint(Palette.FACE, 0.2)
	Shapes.add(_model, Shapes.ball(0.34), skin, Vector3(0, 0.28, 0)).scale = Vector3(0.95, 0.78, 1.2)
	Shapes.add(_model, Shapes.ball(0.23), skin, Vector3(0, 0.66, 0.16))
	Shapes.add(_model, Shapes.tube(0.0, 0.15, 0.26), skin, Vector3(0, 0.44, -0.4)).rotation.x = -0.9
	Shapes.add(_model, Shapes.ball(0.1), beak, Vector3(0, 0.62, 0.4)).scale = Vector3(1.3, 0.45, 1.1)
	for side: float in [-1.0, 1.0]:
		Shapes.add(_model, Shapes.ball(0.2), skin, Vector3(side * 0.29, 0.32, -0.05)).scale = Vector3(0.35, 0.65, 1.1)
		Shapes.add(_model, Shapes.ball(0.045), dark, Vector3(side * 0.11, 0.73, 0.34))
	Stoff.outline(_model, Color("5a2410"), 2.5)


func _process(delta: float) -> void:
	_quiet -= delta
	_squeeze = move_toward(_squeeze, 0.0, 1.8 * delta)
	var wobble := _squeeze * sin(_squeeze * 26.0)
	_model.scale = Vector3(1.0 + wobble * 0.25, 1.0 - wobble * 0.35, 1.0 + wobble * 0.25)
	for p: Player in get_tree().get_nodes_in_group("players"):
		if _quiet <= 0.0 and not p.fallen and p.can_act and p.global_position.distance_to(global_position) < REACH:
			squeak()
			_model.look_at(global_position * 2.0 - Vector3(p.global_position.x, global_position.y, p.global_position.z))


func squeak() -> void:
	_quiet = 1.2
	_squeeze = 1.0
	Sfx.play("quak", -3.0)
	Efx.burst(self, "noten", global_position + Vector3.UP * 0.4)
	if not known:
		known = true
		found.emit()
