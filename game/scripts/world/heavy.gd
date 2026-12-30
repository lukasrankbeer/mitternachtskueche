@tool
class_name Heavy
extends Block
## Zu schwer für einen allein: Bewegt sich nur, wenn beide Greifen halten und in dieselbe Richtung laufen.

const REACH := 1.1
const PUSH_SPEED := 1.8

## Weg vom Anfang bis zum Ende.
@export var travel := Vector3(0, 0, -4)

var part := 0.0
var _pace := 0.0
var _tilt := Feder.new(2.2, 0.3)
var _dust := 0.0
## Bis sie beim nächsten Versuch wieder wackelt.
var _shrug := 0.0
var _home := Vector3.ZERO


func _ready() -> void:
	super()
	_home = position
	add_to_group("resettable")
	var lid := Stoff.paint(color.lightened(0.3), "keramik", 2.0)
	Shapes.add(mesh_instance, Shapes.box(Vector3(size.x + 0.12, 0.28, size.z + 0.12)), lid, Vector3(0, size.y / 2.0 - 0.15, 0))
	Shapes.add(mesh_instance, Shapes.box(Vector3(size.x + 0.08, 0.12, size.z + 0.08)), lid, Vector3(0, -size.y / 2.0 + 0.08, 0))
	Stoff.outline(self, Color("3a0f0a"), 3.0)
	for turned: bool in [false, true]:
		var label := Label3D.new()
		label.text = "ZUCKER"
		label.font_size = 80
		label.pixel_size = 0.0055
		label.modulate = Palette.MOON
		label.outline_size = 0
		label.position = Vector3(size.x / 2.0 + 0.02, -size.y * 0.05, 0) if turned else Vector3(0, -size.y * 0.05, size.z / 2.0 + 0.02)
		label.rotation.y = PI / 2.0 if turned else 0.0
		mesh_instance.add_child(label)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var holders := _holders()
	for p in holders:
		p.anchored = true
	_rock(delta)
	if holders.size() < 2 or is_done():
		_pace = 0.0
		_answer(delta)
		return
	var dir := travel.normalized()
	if holders.any(func(p: Player) -> bool: return p.wish_direction().dot(dir) < 0.4):
		_pace = move_toward(_pace, 0.0, PUSH_SPEED * 5.0 * delta)
		return
	# Träge Masse: Sie braucht einen Moment, bis sie rutscht.
	_pace = move_toward(_pace, PUSH_SPEED, PUSH_SPEED * 2.5 * delta)
	_dust -= delta
	if _dust <= 0.0:
		_dust = 0.28
		Sfx.play("rollen", -20.0)
		Sparkle.burst(self, global_position + Vector3(0, -size.y + 0.1, 0) - dir * size.z * 0.5, {"mask": "wolke", "color": Color(0.8, 0.72, 0.66, 0.4), "amount": 6, "life": 0.7, "size": 0.6, "speed": 1.2, "spread": 80.0, "drag": 3.0, "area": Vector3(size.x * 0.45, 0.02, 0.1), "grow": true})
	var before := position
	part = minf(part + _pace * delta, travel.length())
	position = _home + dir * part
	for p in holders:
		p.move_and_collide(position - before)
	if is_done():
		Sfx.play("einrasten")
		_tilt.nudge(dir * 2.4)
		SharedCamera.shake(self, 0.25)


## Drückt jemand vergeblich dagegen, wackelt sie: Sie lässt sich bewegen, nur nicht so.
func _answer(delta: float) -> void:
	_shrug -= delta
	var dir := travel.normalized()
	if is_done() or _shrug > 0.0 or not get_tree().get_nodes_in_group("players").any(func(p: Player) -> bool:
			return p.can_act and p.input != null and is_near(p) and p.wish_direction().dot(dir) > 0.4):
		return
	_shrug = 0.7
	_tilt.nudge(dir * 1.2)
	Sfx.play("landen", -14.0)


## Beim Anschieben kippelt sie leicht gegen die Bewegung und fängt sich wieder. Nur das Aussehen, nicht der Körper.
func _rock(delta: float) -> void:
	var tilt := _tilt.follow(travel.normalized() * -_pace * 0.022, delta)
	mesh_instance.rotation = Vector3(tilt.z, 0, -tilt.x)


func reset() -> void:
	_pace = 0.0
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
