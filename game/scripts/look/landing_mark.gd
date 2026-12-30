class_name LandingMark
extends Node3D
## Zeigt am Boden, wo gleich etwas einschlägt: rote Fläche, dunkler Rand, und ein heller Ring, der sich zuzieht.
## Rot allein geht auf glühendem oder blauem Boden unter, und nicht jeder sieht es.

const WIDE := 1.6

var ring: MeshInstance3D
var _shade: MeshInstance3D


static func make(parent: Node3D, radius: float) -> LandingMark:
	var mark := LandingMark.new()
	parent.add_child(mark)
	mark.position.y = 0.05
	mark._shade = Shapes.add(mark, Shapes.tube(radius, radius, 0.02), Shapes.paint(Color(0.78, 0.2, 0.12, 0.55)))
	var edge := Shapes.add(mark, Shapes.ring(radius - 0.06, radius + 0.1), Shapes.paint(Palette.NIGHT, 0.9, 0.01))
	mark.ring = Shapes.add(mark, Shapes.ring(radius - 0.12, radius), Shapes.paint(Color("fff3c4"), 0.4, 1.8), Vector3(0, 0.03, 0))
	for flat: MeshInstance3D in [edge, mark.ring]:
		flat.scale.y = 0.2
	for part: MeshInstance3D in [mark._shade, edge, mark.ring]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.close_in(0.0)
	return mark


## part: 0 beim Abwurf, 1 beim Aufschlag. Dann liegt der helle Ring genau auf dem Rand.
func close_in(part: float) -> void:
	var wide := lerpf(WIDE, 1.0, part)
	ring.scale = Vector3(wide, 0.2, wide)
	_shade.scale = Vector3(0.25 + 0.75 * part, 1, 0.25 + 0.75 * part)
