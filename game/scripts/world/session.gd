class_name Session
extends Node
## Regeln für beide zusammen: hilflos, gerettet, abgestürzt, Neustart am Kontrollpunkt.

signal restarted

const FALL_DEPTH := -5.0
const FALL_TIME := 2.0
## Kommt so lange keine Rettung, geht es neben dem Partner weiter. Sonst säße fest,
## wer hinter einem Hindernis liegt, das der Partner allein nicht überwindet.
const GIVE_UP_TIME := 10.0
const SIDE_STEP := 0.8

var players: Array[Player] = []
var checkpoint := Vector3.ZERO
var _fall_age: Dictionary[Player, float] = {}
var _helpless_age: Dictionary[Player, float] = {}
var _entered_at: Dictionary[Player, Vector3] = {}
var _last_safe: Dictionary[Player, Vector3] = {}


func _physics_process(delta: float) -> void:
	for p in players:
		if p.fallen:
			_fall_age[p] += delta
		elif p.global_position.y < FALL_DEPTH:
			_start_fall(p)
		else:
			_watch_danger(p, delta)
		_helpless_age[p] = _helpless_age.get(p, 0.0) + delta if p.danger.helpless else 0.0
		p.can_act = not p.fallen and not p.danger.helpless and p.stunned <= 0.0
	if players.all(func(p: Player) -> bool: return p.danger.helpless) \
			or players.all(func(p: Player) -> bool: return p.fallen):
		restart()
		return
	for p in players:
		if (p.fallen and _fall_age[p] >= FALL_TIME) or _helpless_age[p] >= GIVE_UP_TIME:
			_end_fall(p, _spot_beside(_partner(p)))


func set_checkpoint(pos: Vector3) -> void:
	checkpoint = pos
	for p in players:
		_last_safe[p] = pos


func restart() -> void:
	for thing: Thing in get_tree().get_nodes_in_group("things"):
		thing.reset()
	get_tree().call_group("resettable", "reset")
	for i in players.size():
		_end_fall(players[i], checkpoint + Vector3((i - 0.5) * SIDE_STEP * 2.0, 0.05, 0))
		_last_safe[players[i]] = checkpoint
	restarted.emit()


## Die Personen tauschen ihre Figuren.
func swap_kinds() -> void:
	var first := players[0].input
	players[0].input = players[1].input
	players[1].input = first
	for p in players:
		p.input.release_all()


func _watch_danger(p: Player, delta: float) -> void:
	if p.in_danger and not _entered_at.has(p):
		_entered_at[p] = p.global_position
	elif not p.in_danger and not p.danger.helpless:
		_entered_at.erase(p)
	var was_helpless := p.danger.helpless
	p.danger.tick(delta, p.in_danger)
	if p.danger.helpless and not was_helpless:
		p.drop()
		Sfx.play("hilflos")
		_slide_to_edge(p)
	elif was_helpless and not p.in_danger and not p.is_gliding():
		Sfx.play("gerettet")
		Efx.burst(p, "rettung", p.global_position)
		p.danger.rescue()
	if p.is_on_floor() and not p.in_danger and not p.on_ice and not _on_any_thing(p):
		_last_safe[p] = p.global_position


## Zurück an den Rand, an dem die Figur hineinging, damit der Partner sie erreicht.
func _slide_to_edge(p: Player) -> void:
	for thing: Thing in get_tree().get_nodes_in_group("things"):
		if thing.touches(p.global_position) and thing.hurts(p.kind):
			var edge := thing.edge_near(_entered_at[p])
			edge.y = p.global_position.y
			p.glide_to(edge, 0.6)
			return


func _start_fall(p: Player) -> void:
	p.fallen = true
	p.drop()
	Sfx.play("sturz")
	p.in_danger = false
	p.visible = false
	p.set_physics_process(false)
	p.shadow.visible = false
	_fall_age[p] = 0.0


func _end_fall(p: Player, at: Vector3) -> void:
	p.fallen = false
	p.visible = true
	p.set_physics_process(true)
	p.in_danger = false
	p.can_act = true
	p.danger.rescue()
	if p.input != null:
		p.input.forget_presses()
	_helpless_age[p] = 0.0
	_entered_at.erase(p)
	p.place(at)


func _partner(p: Player) -> Player:
	return players[1] if p == players[0] else players[0]


## Fester Boden neben der letzten sicheren Stelle des Partners.
func _spot_beside(partner: Player) -> Vector3:
	var safe: Vector3 = _last_safe.get(partner, checkpoint)
	var space := partner.get_world_3d().direct_space_state
	for side: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var spot := safe + side * SIDE_STEP
		var down := PhysicsRayQueryParameters3D.create(
			spot + Vector3.UP * 0.5, spot + Vector3.DOWN * 0.3, Block.WORLD_LAYER)
		var across := PhysicsRayQueryParameters3D.create(
			safe + Vector3.UP * 0.5, spot + Vector3.UP * 0.5 + side * Player.RADIUS, partner.collision_mask)
		if not space.intersect_ray(down).is_empty() and space.intersect_ray(across).is_empty() \
				and not _covered(spot):
			return spot + Vector3.UP * 0.05
	return safe + Vector3.UP * 0.05


func _on_any_thing(p: Player) -> bool:
	return _covered(p.global_position)


func _covered(point: Vector3) -> bool:
	return get_tree().get_nodes_in_group("things").any(
		func(thing: Thing) -> bool: return thing.covers(point))
