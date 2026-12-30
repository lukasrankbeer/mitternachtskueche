@tool
class_name Gust
extends Hazard
## Eiswind, der über ein Stück Weg fegt. Er weht Funke an den Anfang zurück, außer dicht hinter Eiswürfel ist Windschatten.
## Der Ursprung liegt in der Mitte der Strecke.

const BLOW := 1.7
const WARN := 1.0
## So weit reicht der Windschatten hinter Eiswürfel.
const LEE := 2.6
const LEE_SIDE := 1.0

@export var length := 12.0
@export var width := 13.6
## Der Boss kann den Wind an- und abstellen.
var blowing := true

var _snow: GPUParticles3D
var _lee: MeshInstance3D
var _edges: Array[StandardMaterial3D] = []


func is_on(later := 0.0, margin := 0.0) -> bool:
	var now := age(later)
	return blowing and (now < BLOW + margin or now > every - margin)


func hits(point: Vector3, kind: Player.Kind, later := 0.0, margin := 0.0) -> bool:
	return kind == Player.Kind.FUNKE and is_on(later, margin) and contains(point) and not in_lee(point)


func contains(point: Vector3) -> bool:
	return absf(point.z - global_position.z) < length / 2.0 and absf(point.x - global_position.x) < width / 2.0 + 0.5 \
		and point.y > global_position.y - 0.8 and point.y < global_position.y + 4.0


func in_lee(point: Vector3) -> bool:
	return get_tree().get_nodes_in_group("players").any(func(p: Player) -> bool:
		var way := point - p.global_position
		return p.kind == Player.Kind.EIS and not p.fallen and way.z > 0.1 and way.z < LEE and absf(way.x) < LEE_SIDE and absf(way.y) < 1.6)


func is_ahead_of(p: Player) -> bool:
	var ahead := p.global_position.z - global_position.z
	return blowing and ahead > -length / 2.0 and ahead < length / 2.0 + 3.5 and absf(p.global_position.y - global_position.y) < 2.0 and absf(p.global_position.x - global_position.x) < width / 2.0 + 0.6


func tip(kind: Player.Kind) -> String:
	return "Der Eiswind weht dich weg! Bleib dicht hinter Eiswürfel, dort ist es windstill." if kind == Player.Kind.FUNKE \
		else "Der Wind macht dir nichts. Geh langsam voraus, dicht hinter dir ist Funke geschützt."


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var before := age()
	time += delta
	_show()
	if blowing and age() < before:
		_beat()
	for p: Player in get_tree().get_nodes_in_group("players"):
		if not p.fallen and p.can_act and not p.is_gliding() and hits(p.global_position, p.kind):
			_strike(p)


func _build() -> void:
	for side: float in [-1.0, 1.0]:
		var paint := Shapes.paint(Color(0.75, 0.93, 1.0, 0.5), 0.3, 0.4)
		var line := Shapes.add(self, Shapes.box(Vector3(width, 0.02, 0.12)), paint, Vector3(0, 0.02, side * length / 2.0))
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_edges.append(paint)
	_lee = Shapes.add(self, PlaneMesh.new(), Shapes.paint(Color(1.0, 0.72, 0.35, 0.3), 0.6, 0.5))
	(_lee.mesh as PlaneMesh).size = Vector2(LEE_SIDE * 2.0, LEE)
	_lee.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if Engine.is_editor_hint():
		return
	_snow = Sparkle.steady(self, Vector3(0, 1.3, -length * 0.1), {"mask": "wolke", "color": Color(0.85, 0.95, 1.0, 0.5), "amount": 110, "life": 0.75, "size": 0.9, "speed": 17.0, "spread": 4.0, "dir": Vector3.BACK, "area": Vector3(width / 2.0, 1.1, length / 2.0), "fade_in": 0.15, "grow": true})
	_snow.emitting = false


func _show() -> void:
	var left := every - age()
	var warning := clampf(1.0 - left / WARN, 0.0, 1.0) if blowing else 0.0
	for paint in _edges:
		paint.emission_energy_multiplier = 2.2 if is_on() else 0.3 + warning * (1.0 + 0.6 * sin(time * 30.0))
	if _snow != null:
		_snow.emitting = is_on() or warning > 0.6
	# Der Windschatten hinter Eiswürfel leuchtet warm auf dem Boden.
	_lee.visible = false
	for p: Player in get_tree().get_nodes_in_group("players") if is_inside_tree() else []:
		if p.kind == Player.Kind.EIS and not p.fallen and blowing and contains(p.global_position):
			_lee.visible = true
			_lee.global_position = Vector3(p.global_position.x, global_position.y + 0.05, p.global_position.z + LEE / 2.0)


func _beat() -> void:
	if get_tree().get_nodes_in_group("players").any(func(p: Player) -> bool: return absf(p.global_position.z - global_position.z) < length / 2.0 + 8.0 and absf(p.global_position.x - global_position.x) < 16.0):
		Sfx.play("wind", -9.0)


func _strike(p: Player) -> void:
	p.stun(0.8, Vector3.ZERO)
	p.figure.call_out("Huiii!")
	Sfx.play("weggeweht", -4.0)
	p.glide_to(Vector3(clampf(p.global_position.x, global_position.x - 5.5, global_position.x + 5.5), global_position.y + 0.05, global_position.z + length / 2.0 + 0.7), 0.6)
