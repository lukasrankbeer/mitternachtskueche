class_name HeartDials
extends Node3D
## Abtauregler für den Frostbart: Beide laden zugleich ihren Balken. Danach tauschen die Regler die Seiten.

signal step_done(number: int)

const FILL := 0.42
const DRAIN := 0.13
const ROUNDS := 3
const SIDE := 3.9

var charge: Array[float] = [0.0, 0.0]
var round_number := 0
var dials: Array[RiddlePart] = []
var _bars: Array[Node3D] = []
var _hop := 0.0


func _ready() -> void:
	add_to_group("resettable")
	for kind in 2:
		var color := Palette.HEAT if kind == 0 else Palette.COLD
		var dial := RiddlePart.make(self, Vector3(_side(kind) * SIDE, 0.02, 0), Vector3(2.4, 0.4, 2.0), [Reaction.Power.HEAT if kind == 0 else Reaction.Power.COLD], 0.7)
		Shapes.add(dial, Shapes.tube(0.75, 0.9, 0.5), Stoff.paint(Color("6a7ea8"), "metall", 1.4, 0.7, 0.6), Vector3(0, 0.25, 0))
		Shapes.add(dial, Shapes.tube(0.55, 0.62, 0.3), Shapes.paint(color, 0.3, 0.9), Vector3(0, 0.62, 0))
		var back := Shapes.add(dial, Shapes.box(Vector3(2.4, 0.5, 0.1)), Shapes.paint(Color("143244"), 0.5), Vector3(0, 1.7, -0.4))
		back.rotation.x = -0.4
		var bar := Node3D.new()
		bar.position = Vector3(-1.1, 1.72, -0.32)
		bar.rotation.x = -0.4
		dial.add_child(bar)
		Shapes.add(bar, Shapes.box(Vector3(2.2, 0.32, 0.06)), Shapes.paint(color, 0.4, 1.2), Vector3(1.1, 0, 0))
		_bars.append(bar)
		dials.append(dial)


## Links ist -1, rechts 1. Nach jeder Runde wechseln beide.
func _side(kind: int) -> float:
	return (-1.0 if kind == 0 else 1.0) * (1.0 if round_number % 2 == 0 else -1.0)


func is_done() -> bool:
	return round_number >= ROUNDS


func reset() -> void:
	charge = [0.0, 0.0]
	round_number = 0
	_hop = 0.0


func _physics_process(delta: float) -> void:
	_hop = maxf(_hop - delta, 0.0)
	for kind in 2:
		var dial := dials[kind]
		dial.position.x = move_toward(dial.position.x, _side(kind) * SIDE, 9.0 * delta)
		# Beim Seitenwechsel fahren sie versetzt aneinander vorbei.
		dial.position.z = sin(clampf(_hop, 0.0, 1.0) * PI) * (-1.1 if kind == 0 else 0.0)
		dial.reaction.locked = is_done() or _hop > 0.0
		var on := dial.is_worked(Reaction.Power.HEAT if kind == 0 else Reaction.Power.COLD) and not is_done()
		charge[kind] = clampf(charge[kind] + (FILL if on else -DRAIN) * delta, 0.0, 1.0)
		_bars[kind].scale.x = maxf(charge[kind], 0.001)
	if charge[0] >= 1.0 and charge[1] >= 1.0 and not is_done():
		round_number += 1
		charge = [0.0, 0.0]
		_hop = 1.0
		Sfx.play("kontrollpunkt")
		step_done.emit(round_number)
