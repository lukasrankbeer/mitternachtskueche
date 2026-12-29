class_name Handle
extends Node3D
## Hebel oder Stecker: Beide halten gleichzeitig Greifen, dann gibt er nach.

signal pulled

const REACH := 2.2
const PULL_TIME := 1.2

## Sieht aus wie ein Stecker statt wie ein Hebel.
@export var plug := false

var progress := 0.0
var is_pulled := false
var _arm: Node3D
var _knob: StandardMaterial3D


func _ready() -> void:
	add_to_group("resettable")
	_build()


func _physics_process(delta: float) -> void:
	if is_pulled:
		return
	var holders := get_tree().get_nodes_in_group("players").filter(func(p: Player) -> bool:
		return p.can_act and p.input != null and p.input.held(&"grab") and is_near(p))
	for p: Player in holders:
		p.anchored = true
	progress = move_toward(progress, PULL_TIME if holders.size() == 2 else 0.0, delta)
	if progress >= PULL_TIME:
		is_pulled = true
		Sfx.play("hebel")
		SharedCamera.shake(self, 0.5)
		Sparkle.burst(self, global_position + Vector3.UP * 1.5, {"mask": "glitzer", "color": Color(2.0, 1.7, 1.0), "amount": 40, "life": 1.0, "size": 0.6, "speed": 5.0, "spread": 90.0, "gravity": -4.0, "add": true})
		pulled.emit()


func reset() -> void:
	progress = 0.0
	is_pulled = false


func is_near(p: Player) -> bool:
	return p.global_position.distance_to(global_position) <= REACH


func _process(_delta: float) -> void:
	var part := 1.0 if is_pulled else progress / PULL_TIME
	if plug:
		_arm.position.z = part * 0.9
	else:
		_arm.rotation.x = lerpf(-0.6, 0.9, part)
	_knob.emission_energy_multiplier = 0.25 + part * 0.8 + 0.12 * sin(Time.get_ticks_msec() * 0.005)


func _build() -> void:
	var metal := Stoff.paint(Color("a9a2c4"), "metall", 1.2, 0.8, 0.5)
	_knob = Shapes.paint(Palette.BOSS, 0.4, 0.3)
	_arm = Node3D.new()
	if plug:
		Shapes.add(self, Shapes.box(Vector3(2.6, 2.6, 0.3)), Shapes.paint(Color("d8d2ea")), Vector3(0, 1.4, -1.0))
		Shapes.add(_arm, Shapes.tube(0.65, 0.8, 0.9), _knob, Vector3(0, 1.4, -0.4)).rotation.x = PI / 2.0
		Shapes.add(_arm, Shapes.tube(0.14, 0.14, 2.4), _knob, Vector3(0, 0.6, 0.35)).rotation.x = 0.9
	else:
		Shapes.add(self, Shapes.box(Vector3(1.2, 0.4, 1.2)), metal, Vector3(0, 0.2, 0))
		Shapes.add(_arm, Shapes.tube(0.12, 0.12, 2.0), metal, Vector3(0, 1.0, 0))
		Shapes.add(_arm, Shapes.ball(0.42), _knob, Vector3(0, 2.1, 0))
	add_child(_arm)
