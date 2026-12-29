class_name RiddlePart
extends Thing
## Etwas in einem Rätsel, auf das eine Kraft wirken kann. Meldet nur den Treffer, die Regeln stehen im Rätsel.

signal hit(power: Reaction.Power)


class Pulse extends Reaction:
	var accepts: Array = []
	var on_hit: Callable

	func _init() -> void:
		super(Reaction.Kind.CORN)

	func would_change(power: Reaction.Power) -> bool:
		return not locked and power in accepts

	func apply(power: Reaction.Power) -> bool:
		if not would_change(power):
			return false
		on_hit.call(power)
		return true

	func tick(_delta: float) -> void:
		pass

	func warning() -> bool:
		return false

	func reset() -> void:
		pass


## solid: hält Figuren auf, ohne dass sie hinaufklettern können. 0: durchlässig.
static func make(parent: Node3D, at: Vector3, area: Vector3, accepts: Array, solid := 0.0) -> RiddlePart:
	var part := RiddlePart.new()
	part.kind = Reaction.Kind.CORN
	part.size = area
	part.position = at
	(part.reaction as Pulse).accepts = accepts
	(part.reaction as Pulse).on_hit = part.hit.emit
	parent.add_child(part)
	if solid > 0.0:
		wall(part, solid)
	return part


## Unsichtbare Säule, die Figuren aufhält.
static func wall(parent: Node3D, radius: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Block.INVISIBLE_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = radius
	shape.shape.height = 4.0
	shape.position.y = 2.0
	body.add_child(shape)
	parent.add_child(body)


func _init() -> void:
	reaction = Pulse.new()


func _ready() -> void:
	add_to_group("things")
	_rim = Node3D.new()
	_rim.visible = false
	add_child(_rim)
	_build_rim(size, Vector3.ZERO)


func _physics_process(_delta: float) -> void:
	pass


func _process(_delta: float) -> void:
	pass


func _setup() -> void:
	pass


func reset() -> void:
	pass


func touches(_feet: Vector3) -> bool:
	return false


func hurts(_kind: Player.Kind) -> bool:
	return false


func lifts(_feet: Vector3, _kind: Player.Kind) -> bool:
	return false


## Hält gerade jemand diese Kraft darauf?
func is_worked(power: Reaction.Power) -> bool:
	return get_tree().get_nodes_in_group("players").any(func(p: Player) -> bool:
		return p.power.target == self and p.power.power() == power and p.input != null and p.input.held(&"power"))


## Liegt nicht im Boden, sondern steht darauf.
func _stands() -> bool:
	return false
