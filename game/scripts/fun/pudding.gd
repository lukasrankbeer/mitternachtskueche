class_name Pudding
extends Node3D
## Wackelpudding. Wer daraufhüpft, fliegt hoch. Zu zweit noch höher.

const RADIUS := 1.05
const TOP := 0.75

@export var color := Color("c23b4a")
var _body: Node3D
var _squash := Feder.new(3.2, 0.14)
var _push := 0.0


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	var jelly := Shapes.paint(Color(color, 0.86), 0.06, 0.12)
	Shapes.add(_body, Shapes.tube(0.78, 1.12, TOP), jelly, Vector3(0, TOP / 2.0, 0))
	Shapes.add(_body, Shapes.ring(0.6, 0.88), jelly, Vector3(0, TOP - 0.04, 0)).scale.y = 0.6
	for i in 10:
		Shapes.add(_body, Shapes.tube(0.1, 0.16, TOP), jelly, Vector3(cos(i * TAU / 10.0) * 0.95, TOP / 2.0, sin(i * TAU / 10.0) * 0.95))
	Shapes.add(_body, Shapes.ball(0.17), Shapes.paint(Color("d8203a"), 0.15), Vector3(0, TOP + 0.1, 0))
	Shapes.add(self, Shapes.tube(1.5, 1.2, 0.08), Stoff.paint(Color("a9c6d8"), "keramik", 1.4), Vector3(0, 0.04, 0))
	var solid := StaticBody3D.new()
	solid.collision_layer = Block.WORLD_LAYER
	solid.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = 0.95
	shape.shape.height = TOP
	shape.position.y = TOP / 2.0
	solid.add_child(shape)
	add_child(solid)


func _physics_process(delta: float) -> void:
	_push = move_toward(_push, 0.0, 4.0 * delta)
	var now := _squash.follow(Vector3(_push, 0, 0), delta).x
	_body.scale = Vector3(1.0 + now * 0.3, 1.0 - now * 0.45, 1.0 + now * 0.3)
	for p: Player in get_tree().get_nodes_in_group("players"):
		var at := to_local(p.global_position)
		if not p.fallen and p.is_on_floor() and absf(at.y - TOP) < 0.3 and Vector2(at.x, at.z).length() < RADIUS:
			var others := get_tree().get_nodes_in_group("players").filter(func(o: Player) -> bool: return o != p and o.global_position.distance_to(p.global_position) < 2.0)
			p.launch(2.4 if others.is_empty() else 3.0)
			_push = 1.0
			Sfx.play("plopp", -6.0)
