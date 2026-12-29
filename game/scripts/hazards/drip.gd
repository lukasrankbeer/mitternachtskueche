@tool
class_name Drip
extends Hazard
## Ein tropfender Hahn hoch oben. Trifft nur Funke. Eiswürfel kann sich darunterstellen und fängt den Tropfen auf.

const RADIUS := 1.05
const FALL := 0.75
const WARN := 1.3
const HEIGHT := 11.0

var _drop: Node3D
var _shadow: MeshInstance3D


func hits(point: Vector3, kind: Player.Kind, later := 0.0, margin := 0.0) -> bool:
	var now := age(later)
	return kind == Player.Kind.FUNKE and (now < 0.1 + margin or now > every - 0.05 - margin) \
		and _away(point) < RADIUS + margin and absf(point.y - global_position.y) < 1.5


func tip(kind: Player.Kind) -> String:
	return "Tropfen löschen dich! Achte auf die Schatten. Eiswürfel kann sie für dich auffangen." if kind == Player.Kind.FUNKE \
		else "Tropfen tun dir nichts. Stell dich auf einen Schatten, dann kommt Funke trocken vorbei."


func _build() -> void:
	_shadow = Shapes.add(self, Dressing._quad(RADIUS * 2.3), Dressing._cutout("punkt", Color(0.027, 0.129, 0.193, 0.85)), Vector3(0, 0.035, 0))
	_shadow.rotation.x = -PI / 2.0
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring := Shapes.add(self, Shapes.ring(RADIUS - 0.07, RADIUS), Shapes.paint(Color(0.45, 0.8, 1.0, 0.5), 0.2, 0.4), Vector3(0, 0.02, 0))
	ring.scale.y = 0.2
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drop = Node3D.new()
	add_child(_drop)
	var water := Shapes.paint(Color(0.45, 0.8, 1.0), 0.05, 0.5)
	Shapes.add(_drop, Shapes.ball(0.34), water)
	Shapes.add(_drop, Shapes.tube(0.0, 0.29, 0.6), water, Vector3(0, 0.42, 0))


func _show() -> void:
	var left := every - age()
	var near := clampf(1.0 - left / WARN, 0.0, 1.0)
	_shadow.visible = near > 0.0
	_shadow.scale = Vector3.ONE * (0.25 + 0.75 * near)
	var part := 1.0 - left / FALL
	_drop.visible = part > 0.0
	_drop.position.y = 0.3 + HEIGHT * (1.0 - part * part)


func _beat() -> void:
	if _shielded():
		Efx.burst(self, "gefrieren", global_position + Vector3.UP * 0.6, 0.4)
		_sound("frieren", -14.0)
	else:
		Efx.burst(self, "spritzer", global_position, 1.1)
		_sound("tropfen", -10.0)


func _shielded() -> bool:
	return _stands_here(Player.Kind.EIS, RADIUS)


func _strike(p: Player) -> void:
	super(p)
	p.danger.exposure = minf(p.danger.exposure + 1.2, Danger.LIMIT - 0.2)
	Efx.burst(p, "verpuffen", p.global_position, 0.45)
	Sfx.play("zischen", -6.0)
