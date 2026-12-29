class_name FairyLights
extends Node3D
## Lichterkette an der Wand: durchhängendes Kabel, blassgelbe Birnchen, alle paar Meter wirft eine echte Lampe Licht.
## Blassgelb, nicht orange, denn Orange heißt im Spiel heiß.

const HOOK := 3.4
const BULBS := 7
const COLORS := [Color("ffd27a"), Color("ffc465"), Color("ffe09a")]
const SIGHT := 30.0

var length := 10.0
var _angle := 0.0
var _speed := 0.0
var _phase := randf() * TAU
var _paint: ShaderMaterial


static func make(at: Vector3, long: float) -> FairyLights:
	var chain := FairyLights.new()
	chain.position = at
	chain.length = long
	return chain


func _ready() -> void:
	var parts := maxi(roundi(length / HOOK), 1)
	var wide := length / parts
	var bulbs := MultiMesh.new()
	bulbs.transform_format = MultiMesh.TRANSFORM_3D
	bulbs.use_colors = true
	bulbs.mesh = Shapes.ball(0.075)
	(bulbs.mesh as SphereMesh).radial_segments = 12
	(bulbs.mesh as SphereMesh).rings = 6
	bulbs.instance_count = parts * BULBS
	var cable := MultiMesh.new()
	cable.transform_format = MultiMesh.TRANSFORM_3D
	cable.mesh = Shapes.tube(0.016, 0.016, 1.0)
	(cable.mesh as CylinderMesh).radial_segments = 5
	cable.instance_count = parts * BULBS
	for i in parts:
		for b in BULBS:
			var here := _sag(i, float(b) / BULBS, wide)
			var next := _sag(i, float(b + 1) / BULBS, wide)
			var way := next - here
			var turn := Quaternion(Vector3.UP, way.normalized())
			cable.set_instance_transform(i * BULBS + b, Transform3D(Basis(turn) * Basis.from_scale(Vector3(1, way.length(), 1)), (here + next) / 2.0))
			var number := i * BULBS + b
			bulbs.set_instance_transform(number, Transform3D(Basis.from_scale(Vector3(1, 1.35, 1)), (here + next) / 2.0 + Vector3(0.03, -0.1, 0)))
			bulbs.set_instance_color(number, COLORS[number % 3])
		if i % 2 == 0:
			var lamp := OmniLight3D.new()
			lamp.position = _sag(i, 0.5, wide) + Vector3(0.7, 0.0, 0)
			lamp.light_color = Color("ffd59a")
			lamp.light_energy = 1.1
			lamp.omni_range = 5.5
			lamp.light_specular = 0.4
			add_child(lamp)
	var row := MultiMeshInstance3D.new()
	row.multimesh = bulbs
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://scripts/look/birnchen.gdshader")
	row.material_override = _paint
	var line := MultiMeshInstance3D.new()
	line.multimesh = cable
	line.material_override = Shapes.paint(Color("361b16"), 0.8)
	for part: MultiMeshInstance3D in [row, line]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)


## Die ganze Kette pendelt um ihre Haken. Wer unten vorbeirennt oder hart landet, bringt sie in Schwung.
func _process(delta: float) -> void:
	for p: Player in get_tree().get_nodes_in_group("players"):
		var way := p.global_position - global_position
		if not p.fallen and way.x < 2.2 and absf(way.z) < length / 2.0:
			_speed += clampf(p.velocity.x + p.velocity.y * 0.4, -6.0, 6.0) * 0.5 * delta
	_speed += (-_angle * 16.0 - _speed * 0.9 + sin(Time.get_ticks_msec() * 0.0011 + _phase) * 0.35) * delta
	_angle = clampf(_angle + _speed * delta, -0.12, 0.6)
	rotation.z = _angle


## Zwischen zwei Haken hängt das Kabel durch.
func _sag(part: int, along: float, wide: float) -> Vector3:
	return Vector3(0.0, -0.5 * (1.0 - pow(along * 2.0 - 1.0, 2.0)), length / 2.0 - (part + along) * wide)
