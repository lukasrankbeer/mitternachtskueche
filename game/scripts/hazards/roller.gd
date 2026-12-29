@tool
class_name Roller
extends Hazard
## Murmel oder Walnuss, die quer über den Weg hin und her rollt. Trifft beide. Man kann darüberspringen.

const RADIUS := 0.6
## So weit rollt sie nach jeder Seite.
const REACH := 6.2

@export var nut := false
@export var tomato := false

var _ball: Node3D
var _was := 0.0


func hits(point: Vector3, _kind: Player.Kind, later := 0.0, margin := 0.0) -> bool:
	var way := Vector2(point.x - global_position.x - place(later), point.z - global_position.z)
	var up := point.y - global_position.y
	return way.length() < RADIUS + 0.25 + margin and up > -0.8 and up < RADIUS * 1.5


## Wo sie quer zum Weg gerade ist.
func place(later := 0.0) -> float:
	var way := absf(age(later) / every * 4.0 - 2.0) - 1.0
	# Am Rand läuft sie aus und kehrt um, statt auf der Stelle zu wenden.
	return lerpf(way, sin(way * PI / 2.0), 0.55) * REACH


func tip(_kind: Player.Kind) -> String:
	return "Vorsicht, da rollt etwas! Warte, bis es vorbei ist, oder spring im richtigen Moment darüber."


func _build() -> void:
	var lane := Shapes.add(self, PlaneMesh.new(), Dressing._cutout("punkt", Color(0.065, 0.024, 0.017, 0.55)), Vector3(0, 0.03, 0))
	(lane.mesh as PlaneMesh).size = Vector2(REACH * 2.9, 1.1)
	lane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ball = Node3D.new()
	add_child(_ball)
	if nut:
		var shell := Stoff.paint(Color("a8744a"), "stein", 0.8, 1.2)
		Shapes.add(_ball, Shapes.ball(RADIUS), shell).scale = Vector3(1.0, 1.0, 0.92)
		var seam := Shapes.add(_ball, Shapes.ring(RADIUS - 0.03, RADIUS + 0.05), Stoff.paint(Color("6f4529"), "holz", 0.8))
		seam.rotation.x = PI / 2.0
	elif tomato:
		Shapes.add(_ball, Shapes.ball(RADIUS), Stoff.paint(Color("d8402f"), "keramik", 1.2, 0.35))
		for i in 5:
			var leaf := Shapes.add(_ball, Shapes.box(Vector3(0.12, 0.04, 0.42)), Shapes.paint(Color("4f9a5c")), Vector3(sin(i * TAU / 5.0) * 0.2, RADIUS - 0.02, cos(i * TAU / 5.0) * 0.2))
			leaf.rotation.y = i * TAU / 5.0
	else:
		Shapes.add(_ball, Shapes.ball(RADIUS), Stoff.paint(Color("6aaed8"), "keramik", 1.2, 0.35))
		for i in 3:
			var band := Shapes.add(_ball, Shapes.ring(RADIUS - 0.05, RADIUS + 0.015), Shapes.paint([Color("f2ead8"), Color("c23b2a"), Color("e0a860")][i], 0.15))
			band.rotation = Vector3(0.5 + i * 0.5, i * 0.7, 0.2)
	Stoff.outline(_ball, Color("3a0a0a"), 3.0)


func _show() -> void:
	var x := place()
	_ball.position = Vector3(x, RADIUS, 0)
	_ball.rotate_z(-(x - _was) / RADIUS)
	_was = x


func _beat() -> void:
	_sound("rollen", -12.0)


func _strike(p: Player) -> void:
	p.stun(STUN, Vector3(signf(place(0.05) - place()) * 6.0, 0, 4.0))
	SharedCamera.shake(self, 0.35)
	Efx.burst(p, "aufschlag", p.global_position, 0.6)
	Sfx.play("toast", -4.0)
