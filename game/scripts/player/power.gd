class_name PowerUser
extends Node3D
## Findet das Ding vor der Figur und wirkt, solange die Taste gehalten wird.

var target: Thing
var hold_time := 0.0
## Nur der erste Schlag je Tastendruck zeigt, wie weit er ist. Beim Dauerhalten würde es flackern.
var _struck := false

@onready var player: Player = get_parent()


func _physics_process(delta: float) -> void:
	var able := player.can_act and not player.in_danger and player.input != null
	var found := _find() if able else null
	if found != target:
		_aim_at(found)
	if target == null or not player.input.held(&"power"):
		hold_time = 0.0
		if player.input == null or not player.input.held(&"power"):
			_struck = false
		if target != null:
			target.show_charge(player.kind, 0.0)
		return
	hold_time += delta
	if hold_time >= needed_time():
		hold_time = 0.0
		_struck = true
		target.show_charge(player.kind, 0.0)
		_strike(target)
	elif not _struck:
		target.show_charge(player.kind, hold_time / needed_time())


func _exit_tree() -> void:
	_aim_at(null)


func power() -> Reaction.Power:
	return Reaction.Power.HEAT if player.kind == Player.Kind.FUNKE else Reaction.Power.COLD


func needed_time() -> float:
	return Growth.rescue_time() if target != null and target.has_victim() else Growth.hold_time(_is_near_partner())


func _is_near_partner() -> bool:
	return get_tree().get_nodes_in_group("players").any(func(p: Player) -> bool:
		return p != player and not p.fallen and p.global_position.distance_to(player.global_position) < Growth.BOND)


## Ab Stufe 5 springt die Kraft auf gleiche Dinge in der Nähe über.
func _strike(thing: Thing) -> void:
	var before := thing.reaction.state
	thing.reaction.warn_time = Growth.warn_time()
	thing.reaction.apply(power())
	if not Growth.has_wave() or thing.kind not in [Reaction.Kind.WATER, Reaction.Kind.PLATE, Reaction.Kind.BUTTER] or thing is RiddlePart:
		return
	for other: Thing in get_tree().get_nodes_in_group("things"):
		if other != thing and not other is RiddlePart and other.kind == thing.kind and other.reaction.state == before and other.gap_to(player.global_position) < Growth.WAVE:
			other.reaction.warn_time = Growth.warn_time()
			other.reaction.apply(power())


## Hält die Figur gerade die Kraft auf ein Ziel?
func is_active() -> bool:
	return hold_time > 0.0


func _aim_at(next: Thing) -> void:
	if is_instance_valid(target):
		target.show_charge(player.kind, 0.0)
		target.set_highlight(false)
	target = next
	hold_time = 0.0
	if target != null:
		target.set_highlight(true)


## Was vor der Figur liegt, geht vor dem, worauf sie steht. Sonst taut Funke auf dem Eis sein eigenes Eis.
func _find() -> Thing:
	var beneath: Thing
	for step in 7:
		var point := player.global_position + player.facing * Growth.reach() * step / 6.0
		for thing: Thing in get_tree().get_nodes_in_group("things"):
			if thing.covers(point) and thing.reaction.would_change(power()):
				if not thing.touches(player.global_position):
					return thing
				if beneath == null:
					beneath = thing
	return beneath
