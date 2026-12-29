@tool
class_name Heavy
extends Block
## Zu schwer für einen allein: Bewegt sich nur, wenn beide Greifen halten und in dieselbe Richtung laufen.

const REACH := 1.1
const PUSH_SPEED := 1.8

## Weg vom Anfang bis zum Ende.
@export var travel := Vector3(0, 0, -4)

var part := 0.0
var _home := Vector3.ZERO


func _ready() -> void:
	super()
	_home = position
	add_to_group("resettable")
	var lid := Stoff.paint(color.lightened(0.3), "keramik", 2.0)
	Shapes.add(self, Shapes.box(Vector3(size.x + 0.12, 0.28, size.z + 0.12)), lid, Vector3(0, -0.15, 0))
	Shapes.add(self, Shapes.box(Vector3(size.x + 0.08, 0.12, size.z + 0.08)), lid, Vector3(0, -size.y + 0.08, 0))
	for turned: bool in [false, true]:
		var label := Label3D.new()
		label.text = "ZUCKER"
		label.font_size = 80
		label.pixel_size = 0.0055
		label.modulate = Palette.MOON
		label.outline_size = 0
		label.position = Vector3(size.x / 2.0 + 0.02, -size.y * 0.55, 0) if turned else Vector3(0, -size.y * 0.55, size.z / 2.0 + 0.02)
		label.rotation.y = PI / 2.0 if turned else 0.0
		add_child(label)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var holders := _holders()
	for p in holders:
		p.anchored = true
	if holders.size() < 2 or is_done():
		return
	var dir := travel.normalized()
	if holders.any(func(p: Player) -> bool: return p.wish_direction().dot(dir) < 0.4):
		return
	var before := position
	part = minf(part + PUSH_SPEED * delta, travel.length())
	position = _home + dir * part
	for p in holders:
		p.move_and_collide(position - before)
	if is_done():
		Sfx.play("einrasten")


func reset() -> void:
	part = 0.0
	position = _home


func is_done() -> bool:
	return part >= travel.length()


## Wer hält es gerade fest? Vor der Kiste steht man im Weg und zählt nicht.
func _holders() -> Array[Player]:
	var found: Array[Player] = []
	for p: Player in get_tree().get_nodes_in_group("players"):
		if p.can_act and p.input != null and p.input.held(&"grab") and is_near(p):
			found.append(p)
	return found


func is_near(p: Player) -> bool:
	var way := p.global_position - global_position
	var beside := maxf(absf(way.x) - size.x / 2.0, absf(way.z) - size.z / 2.0)
	var ahead := way.dot(travel.normalized()) > (size * travel.normalized().abs()).length() / 2.0
	return beside <= REACH and way.y > -size.y - 0.2 and way.y < -0.2 and not ahead
