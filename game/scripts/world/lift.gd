class_name Lift
extends Block
## Waagschale als Aufzug: Sie steigt nur, wenn beide daraufstehen. Ist oben niemand mehr darauf, kommt sie zurück.

const SPEED := 1.9
const PATIENCE := 1.4

@export var rise := 3.0

var going_up := false
var _low := 0.0
var _empty := 0.0
var _glow: Array[StandardMaterial3D] = []
var _chains: Array[MeshInstance3D] = []


func _ready() -> void:
	super()
	add_to_group("resettable")
	add_to_group("lifts")
	_low = position.y
	for i in 2:
		var paint := Shapes.paint(Palette.HEAT if i == 0 else Palette.COLD, 0.5, 0.4)
		var ring := Shapes.add(self, Shapes.ring(0.5, 0.66), paint, Vector3(i * 1.8 - 0.9, 0.02, 0))
		ring.scale.y = 0.15
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_glow.append(paint)
	var brass := Stoff.paint(Color("d8a95a"), "metall", 1.0, 0.7, 0.6)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var at := Vector3(x * (size.x / 2.0 - 0.18), 0, z * (size.z / 2.0 - 0.18))
			Shapes.add(self, Shapes.ball(0.17), brass, at + Vector3.UP * 0.08)
			var chain := Shapes.add(self, Shapes.tube(0.035, 0.035, 7.0), brass, at + Vector3.UP * 3.5)
			chain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_chains.append(chain)


func reset() -> void:
	going_up = false
	_empty = 0.0
	position.y = _low


func carries(p: Player) -> bool:
	var way := p.global_position - global_position
	return not p.fallen and absf(way.x) <= size.x / 2.0 and absf(way.z) <= size.z / 2.0 and absf(way.y) < 0.35


func is_up() -> bool:
	return position.y >= _low + rise - 0.01


func _physics_process(delta: float) -> void:
	var on := get_tree().get_nodes_in_group("players").filter(carries)
	for p: Player in on:
		_glow[p.kind].emission_energy_multiplier = 2.4
	for i in 2:
		if not on.any(func(p: Player) -> bool: return p.kind == i):
			_glow[i].emission_energy_multiplier = 0.4 + 0.3 * sin(Time.get_ticks_msec() * 0.004)
	if on.size() == 2 and not going_up:
		going_up = true
		Sfx.play("einrasten")
	_empty = 0.0 if not on.is_empty() else _empty + delta
	if going_up and _empty > PATIENCE:
		going_up = false
	var before := position.y
	position.y = move_toward(before, _low + (rise if going_up else 0.0), SPEED * delta)
	if position.y > before:
		for p: Player in on:
			p.global_position.y += position.y - before
			p.velocity.y = maxf(p.velocity.y, 0.0)
		if is_up():
			Sfx.play("einrasten", -4.0)
	elif position.y < before and _someone_below():
		position.y = before


## Niemand wird unter der Schale eingeklemmt.
func _someone_below() -> bool:
	return get_tree().get_nodes_in_group("players").any(func(p: Player) -> bool:
		var way := p.global_position - global_position
		return absf(way.x) <= size.x / 2.0 + 0.3 and absf(way.z) <= size.z / 2.0 + 0.3 and way.y < 0.0 and way.y > -size.y - 1.3)


## Hinweis für jemanden, der schon wartet.
static func tip_for(p: Player) -> String:
	for lift: Lift in p.get_tree().get_nodes_in_group("lifts"):
		if lift.carries(p) and not lift.going_up:
			return "Allein ist die Waagschale zu leicht. %s muss auch darauf." % Tips.NAMES[1 - p.kind]
	return ""
