class_name Crumbs
extends Node3D
## Erbsen, Bohnen und Zuckerkrümel zum Wegkicken. Sie halten niemanden auf.

const REACH := 0.62
const LAYER := 8

var _bodies: Array[RigidBody3D] = []
var _quiet := 0.0


func add(at: Vector3, kind: int) -> void:
	var body := RigidBody3D.new()
	body.collision_layer = LAYER
	body.collision_mask = Block.WORLD_LAYER | Block.INVISIBLE_LAYER | LAYER
	body.mass = 0.05
	body.linear_damp = 0.6
	body.angular_damp = 1.2
	var radius: float = [0.17, 0.14, 0.13][kind]
	var shape := CollisionShape3D.new()
	var drawn: MeshInstance3D
	if kind == 2:
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3.ONE * radius * 1.8
		drawn = Shapes.add(body, Figure._rounded_box(Vector3.ONE * radius * 1.8, 0.03), Stoff.paint(Color("e9e2d6"), "zucker", 0.6))
	else:
		shape.shape = SphereShape3D.new()
		shape.shape.radius = radius
		drawn = Shapes.add(body, Shapes.ball(radius), Stoff.paint(Color("7fb35a") if kind == 0 else Color("5a3324"), "keramik", 0.8))
		if kind == 1:
			drawn.scale = Vector3(1.25, 0.9, 0.9)
	drawn.layers = 2
	body.add_child(shape)
	body.position = at + Vector3.UP * (radius + 0.05)
	add_child(body)
	_bodies.append(body)


func size() -> int:
	return _bodies.size()


func _physics_process(delta: float) -> void:
	_quiet -= delta
	for p: Player in get_tree().get_nodes_in_group("players"):
		if p.fallen:
			continue
		var pace := Vector3(p.velocity.x, 0, p.velocity.z)
		for body in _bodies:
			var way := body.global_position - p.global_position
			if absf(way.y - 0.2) > 0.7:
				continue
			way.y = 0.0
			if way.length() < REACH:
				var push := (way.normalized() + pace * 0.15) * maxf(pace.length() * 0.75, 1.0)
				body.linear_velocity = push + Vector3.UP * pace.length() * 0.35
				body.angular_velocity = Vector3(push.z, 0, -push.x) * 3.0
				if _quiet <= 0.0 and pace.length() > 2.0:
					_quiet = 0.15
					Sfx.play("klick", -20.0)
