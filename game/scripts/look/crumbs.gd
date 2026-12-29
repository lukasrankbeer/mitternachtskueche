class_name Crumbs
extends Node3D
## Loses Zeug zum Wegkicken: Erbsen, Bohnen, Zucker, Nüsse und Korken. Jedes hat sein Gewicht, rollt, prallt ab und klackert.
## Es hält niemanden auf. Wer hart landet, lässt alles in der Nähe hüpfen.

enum Kind { PEA, BEAN, SUGAR, NUT, CORK }

const LAYER := 8
## Halbe Größe, Masse, Sprungkraft, Rollreibung.
const NATURE := {
	Kind.PEA: [0.17, 0.05, 0.45, 0.5], Kind.BEAN: [0.14, 0.05, 0.3, 0.8], Kind.SUGAR: [0.13, 0.06, 0.1, 1.2],
	Kind.NUT: [0.25, 0.22, 0.3, 0.7], Kind.CORK: [0.2, 0.1, 0.55, 0.9],
}
## So viel wiegen die Füße im Stoß. Schweres bekommt dadurch weniger Tempo ab.
const FOOT := 0.25
const HEARD := 9.0

var _bodies: Array[RigidBody3D] = []
var _quiet := 0.0


func _ready() -> void:
	add_to_group("crumbs")


func add(at: Vector3, kind: int) -> void:
	var nature: Array = NATURE[kind]
	var radius: float = nature[0]
	var body := RigidBody3D.new()
	body.collision_layer = LAYER
	body.collision_mask = Block.WORLD_LAYER | Block.INVISIBLE_LAYER | LAYER
	body.mass = nature[1]
	body.linear_damp = 0.25
	body.angular_damp = nature[3]
	var touch := PhysicsMaterial.new()
	touch.bounce = nature[2]
	touch.friction = 0.6
	body.physics_material_override = touch
	body.contact_monitor = true
	body.max_contacts_reported = 1
	body.body_entered.connect(_clack.bind(body))
	var shape := CollisionShape3D.new()
	var drawn: MeshInstance3D
	match kind:
		Kind.SUGAR:
			shape.shape = BoxShape3D.new()
			shape.shape.size = Vector3.ONE * radius * 1.8
			drawn = Shapes.add(body, Figure._rounded_box(Vector3.ONE * radius * 1.8, 0.03), Stoff.paint(Color("e9e2d6"), "zucker", 0.6))
		Kind.CORK:
			shape.shape = CylinderShape3D.new()
			shape.shape.radius = radius
			shape.shape.height = radius * 2.6
			drawn = Shapes.add(body, Shapes.tube(radius, radius * 0.86, radius * 2.6), Stoff.paint(Color("b98a5c"), "toast", 0.9))
		_:
			shape.shape = SphereShape3D.new()
			shape.shape.radius = radius
			var skin: Array = {Kind.PEA: ["7fb35a", "keramik"], Kind.BEAN: ["5a3324", "keramik"], Kind.NUT: ["9a6238", "holz"]}[kind]
			drawn = Shapes.add(body, Shapes.ball(radius), Stoff.paint(Color(skin[0]), skin[1], 0.8))
			if kind == Kind.BEAN:
				drawn.scale = Vector3(1.25, 0.9, 0.9)
			elif kind == Kind.NUT:
				Shapes.add(body, Shapes.ball(radius * 0.72), Stoff.paint(Color("d9b483"), "papier", 0.7), Vector3.UP * radius * 0.36)
	drawn.layers = 2
	body.add_child(shape)
	body.position = at + Vector3.UP * (radius + 0.05)
	body.rotation = Vector3(0, at.x * 3.0, PI / 2.0 if kind == Kind.CORK else 0.0)
	add_child(body)
	_bodies.append(body)


func size() -> int:
	return _bodies.size()


func _physics_process(delta: float) -> void:
	_quiet -= delta
	for p: Player in get_tree().get_nodes_in_group("players"):
		if p.fallen:
			continue
		var pace := p.velocity.slide(Vector3.UP)
		for body in _bodies:
			var way := body.global_position - p.global_position
			if absf(way.y - 0.2) > 0.7:
				continue
			way.y = 0.0
			if way.length() >= Player.RADIUS + 0.27:
				continue
			var out := way.normalized() if way.length() > 0.01 else p.facing
			# Stoß zweier Körper: nur das Tempo, mit dem sie aufeinander zulaufen, geteilt nach Gewicht.
			var closing := maxf((pace - body.linear_velocity).dot(out), 0.0)
			var heft := body.mass / (body.mass + FOOT)
			var kick := out * closing * (1.75 - heft) + Vector3.UP * closing * lerpf(0.42, 0.1, heft)
			if closing > 0.3:
				body.apply_impulse(kick * body.mass, Vector3.UP * 0.05)
			elif way.length() < Player.RADIUS + 0.1:
				body.apply_central_impulse(out * body.mass * 0.6)
			if _quiet <= 0.0 and closing > 2.0:
				_quiet = 0.12
				Sfx.play("klick", -20.0)


## Erschütterung: Was nah liegt, hüpft hoch und ein Stück weg.
func quake(at: Vector3, force: float, reach := 2.6) -> void:
	for body in _bodies:
		var way := body.global_position - at
		if way.length() > reach:
			continue
		var part := force * (1.0 - way.length() / reach)
		body.apply_impulse((Vector3.UP * part + way.slide(Vector3.UP).normalized() * part * 0.45) * body.mass, Vector3(0.03, 0, 0.02))


## Beim Aufprall klackert es, je härter, desto lauter. Nur in Hörweite.
func _clack(_other: Node, body: RigidBody3D) -> void:
	var hard := body.linear_velocity.length()
	if _quiet > 0.0 or hard < 1.6 or not get_tree().get_nodes_in_group("players").any(
			func(p: Player) -> bool: return p.global_position.distance_to(body.global_position) < HEARD):
		return
	_quiet = 0.07
	Sfx.play("klick", clampf(-34.0 + hard * 2.4, -34.0, -20.0))
