@tool
class_name GasJet
extends Hazard
## Gasflamme im Herd. Trifft nur Eiswürfel. Funke kann sich daraufstellen und erstickt sie.

const RADIUS := 1.05
const BURN := 1.15
const WARN := 0.8

var _glow: StandardMaterial3D
var _light: OmniLight3D


func hits(point: Vector3, kind: Player.Kind, later := 0.0, margin := 0.0) -> bool:
	var now := age(later)
	return kind == Player.Kind.EIS and (now < BURN + margin or now > every - margin) \
		and _away(point) < RADIUS + margin and point.y - global_position.y > -0.8 and point.y - global_position.y < 2.6


func tip(kind: Player.Kind) -> String:
	return "Die Gasflammen tun dir nichts. Stell dich auf einen Brenner, dann kommt Eiswürfel heil vorbei." if kind == Player.Kind.FUNKE \
		else "Stichflammen! Warte, bis ein Brenner dunkel ist. Oder lass Funke sich daraufstellen."


func _build() -> void:
	_glow = Shapes.paint(Color("ff7a1f"), 0.4, 0.3)
	Shapes.add(self, Shapes.tube(0.85, 0.95, 0.08), Stoff.paint(Color("4a4460"), "metall", 1.4, 0.7, 0.6), Vector3(0, 0.03, 0))
	var ring := Shapes.add(self, Shapes.ring(0.5, 0.66), _glow, Vector3(0, 0.07, 0))
	ring.scale.y = 0.5
	_light = OmniLight3D.new()
	_light.light_color = Palette.HEAT
	_light.omni_range = 5.0
	_light.position.y = 1.4
	add_child(_light)


func _show() -> void:
	var now := age()
	var burning := now < BURN and not _shielded()
	var warning := clampf(1.0 - (every - now) / WARN, 0.0, 1.0)
	_glow.emission_energy_multiplier = 3.0 if burning else 0.25 + warning * (1.6 + 0.8 * sin(time * 40.0))
	_light.light_energy = 3.0 if burning else warning * 0.8


func _beat() -> void:
	if _shielded():
		return
	Efx.burst(self, "stichflamme", global_position)
	_sound("gas", -13.0)


func _shielded() -> bool:
	return _stands_here(Player.Kind.FUNKE, RADIUS)


func _strike(p: Player) -> void:
	super(p)
	p.danger.exposure = minf(p.danger.exposure + 1.2, Danger.LIMIT - 0.2)
	Efx.burst(p, "verpuffen", p.global_position, 0.45)
	Sfx.play("zischen", -6.0)
