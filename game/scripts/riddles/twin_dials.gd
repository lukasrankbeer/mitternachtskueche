class_name TwinDials
extends Riddle
## Doppelregler: Ein Riegel aus zwei Metallen biegt sich nur, wenn eine Seite heiß und die andere zugleich kalt ist.

const FILL := 0.9
const DRAIN := 0.45

## Regler vertauscht: heiß rechts, kalt links. Welche Seite es ist, wechselt mit jedem Start.
var swapped := false

var dials: Array[RiddlePart] = []
var charge: Array[float] = [0.0, 0.0]
var _bars: Array[MeshInstance3D] = []
var _knobs: Array[Node3D] = []
var _bolt: Node3D


func goal() -> Array:
	return ["Zwei Regler, ein Riegel. Orange ist deine Seite.", "Zwei Regler, ein Riegel. Blau ist deine Seite."]


func hints() -> Array:
	return [
		["Lässt du los, kühlt dein Balken wieder ab. Allein reicht das nicht.", "Lässt du los, taut dein Balken wieder auf. Allein reicht das nicht."],
		["Beide Balken müssen gleichzeitig voll sein.", "Beide Balken müssen gleichzeitig voll sein."],
		["Zählt zusammen bis drei. Dann halten beide {kraft} und lassen nicht los.", "Zählt zusammen bis drei. Dann halten beide {kraft} und lassen nicht los."],
	]


func _build() -> void:
	swapped = _random.randi() % 2 == 1
	for kind in 2:
		var side := (-1.0 if kind == 0 else 1.0) * (-1.0 if swapped else 1.0)
		var color := Palette.HEAT if kind == 0 else Palette.COLD
		var dial := RiddlePart.make(self, Vector3(side * 4.2, 0.02, 1.7), Vector3(2.2, 0.4, 1.8), [H if kind == 0 else C], 0.7)
		dials.append(dial)
		Shapes.add(dial, Shapes.tube(0.75, 0.85, 0.5), Stoff.paint(Color("945845"), "metall", 1.4, 0.7, 0.6), Vector3(0, 0.25, 0))
		var knob := Node3D.new()
		knob.position.y = 0.55
		dial.add_child(knob)
		Shapes.add(knob, Shapes.tube(0.55, 0.6, 0.3), Shapes.paint(color, 0.3, 0.6))
		Shapes.add(knob, Shapes.box(Vector3(0.14, 0.12, 0.6)), Shapes.paint(Palette.MOON), Vector3(0, 0.2, 0.2))
		_knobs.append(knob)
		Shapes.add(front, Shapes.box(Vector3(4.4, 0.6, 0.1)), Shapes.paint(Color("311611"), 0.6), Vector3(side * 3.4, 0.3, 0.05))
		var pivot := Node3D.new()
		pivot.position = Vector3(side * 5.5, 0.3, 0.13)
		front.add_child(pivot)
		var bar := Shapes.add(pivot, Shapes.box(Vector3(4.2, 0.42, 0.06)), Shapes.paint(color, 0.4, 1.1), Vector3(-side * 2.1, 0, 0))
		_bars.append(bar)
	_bolt = Node3D.new()
	_bolt.position = Vector3(0, 0.3, 0.2)
	front.add_child(_bolt)
	Shapes.add(_bolt, Shapes.box(Vector3(1.5, 0.5, 0.16)), Stoff.paint(Color("d8a95a"), "metall", 1.0, 0.6, 0.6))
	Shapes.add(_bolt, Shapes.tube(0.5, 0.5, 0.14), Stoff.paint(Color("c23b2a"), "metall", 1.0, 0.6, 0.4)).rotation.x = PI / 2.0


func _restart() -> void:
	charge = [0.0, 0.0]


func _work(delta: float) -> void:
	for kind in 2:
		var on := dials[kind].is_worked(H if kind == 0 else C)
		charge[kind] = clampf(charge[kind] + (FILL if on else -DRAIN) * delta, 0.0, 1.0)
		_bars[kind].get_parent().scale.x = maxf(charge[kind], 0.001)
		_knobs[kind].rotation.y = charge[kind] * PI * 1.4
	_bolt.rotation.z = minf(charge[0], charge[1]) * PI / 2.0
	if charge[0] >= 1.0 and charge[1] >= 1.0:
		solve()
