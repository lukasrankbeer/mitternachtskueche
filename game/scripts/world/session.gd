class_name Session
extends Node
## Regeln für beide zusammen: hilflos, gerettet, abgestürzt, Neustart am Kontrollpunkt.

signal restarted

## So tief unter der letzten sicheren Stelle gilt man als abgestürzt, wenn unten kein Boden mehr kommt.
const FALL_DEPTH := 5.0
const FALL_TIME := 2.0
## Kommt so lange keine Rettung, steht die Figur wieder dort, wo sie zuletzt sicher war.
const GIVE_UP_TIME := 10.0
const SIDE_STEP := 0.8
## So lange muss eine Figur sicher stehen oder laufen, bis die Stelle gilt.
const SAFE_TIME := 0.3
## So nah beieinander gelten beide als zusammen, ab FAR als getrennt.
const NEAR := 4.0
const FAR := 6.0
const RECALL_TIME := 1.0

var players: Array[Player] = []
var checkpoint := Vector3.ZERO
var _fall_age: Dictionary[Player, float] = {}
var _helpless_age: Dictionary[Player, float] = {}
var _entered_at: Dictionary[Player, Vector3] = {}
var _last_safe: Dictionary[Player, Vector3] = {}
var _candidate: Dictionary[Player, Vector3] = {}
var _safe_age: Dictionary[Player, float] = {}
## Wo jede Figur stand, als beide zuletzt sicher beieinander waren.
var _together: Dictionary[Player, Vector3] = {}
var _recall_age := 0.0


func _physics_process(delta: float) -> void:
	for p in players:
		if p.fallen:
			_fall_age[p] += delta
		elif _is_falling(p):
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
			_end_fall(p, _own_spot(p))
	_watch_recall(delta)


func _is_falling(p: Player) -> bool:
	var safe := _last_safe.get(p, checkpoint).y as float
	if p.is_on_floor() or p.global_position.y > safe - FALL_DEPTH:
		return false
	var down := PhysicsRayQueryParameters3D.create(p.global_position, p.global_position + Vector3.DOWN * 40.0, Block.WORLD_LAYER)
	return p.get_world_3d().direct_space_state.intersect_ray(down).is_empty()


func set_checkpoint(pos: Vector3) -> void:
	checkpoint = pos
	_candidate.clear()
	for p in players:
		_last_safe[p] = _checkpoint_spot(p)
		_together[p] = _last_safe[p]


## Beide wurden an eine andere Stelle gebracht: Ab hier gilt sie als sicher.
func settle() -> void:
	_candidate.clear()
	_entered_at.clear()
	for p in players:
		_last_safe[p] = p.global_position
		_together[p] = p.global_position
		_safe_age[p] = 0.0
		# Ein Schlüssel darf mit in den Geheimraum.
		if p.carrying is Corn:
			p.drop()


func restart() -> void:
	for thing: Thing in get_tree().get_nodes_in_group("things"):
		thing.reset()
	get_tree().call_group("resettable", "reset")
	for i in players.size():
		_end_fall(players[i], _checkpoint_spot(players[i]))
		_last_safe[players[i]] = _checkpoint_spot(players[i])
		_together[players[i]] = _last_safe[players[i]]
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
	_remember(p, delta)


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
	_candidate.erase(p)
	_safe_age[p] = 0.0
	p.place(at)


## Dort weiter, wo die Figur selbst zuletzt sicher stand. Neben dem Partner wäre Abstürzen eine Abkürzung über jedes Hindernis.
func _own_spot(p: Player) -> Vector3:
	for spot: Vector3 in [_last_safe.get(p, checkpoint), _together.get(p, checkpoint)]:
		if _has_floor(p, spot):
			return spot + Vector3.UP * 0.05
	return _checkpoint_spot(p)


## Fester Boden, in dem nicht inzwischen eine Stufe oder Tür steckt.
func _has_floor(p: Player, spot: Vector3) -> bool:
	var down := PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 0.5, spot + Vector3.DOWN * 0.3, Block.WORLD_LAYER)
	return not p.get_world_3d().direct_space_state.intersect_ray(down).is_empty() and not _covered(spot)


func _checkpoint_spot(p: Player) -> Vector3:
	return checkpoint + Vector3((players.find(p) - 0.5) * SIDE_STEP * 2.0, 0.05, 0)


## Merkt sich Stellen erst, wenn die Figur danach noch eine Weile sicher war. So liegt keine direkt an einer Kante.
func _remember(p: Player, delta: float) -> void:
	if not p.is_on_floor() or p.in_danger or p.danger.helpless or p.on_ice or p.is_gliding() or _on_any_thing(p):
		_safe_age[p] = 0.0
		_candidate.erase(p)
		return
	_safe_age[p] = _safe_age.get(p, 0.0) + delta
	if not _candidate.has(p):
		_candidate[p] = p.global_position
	elif _safe_age[p] >= SAFE_TIME:
		_last_safe[p] = _candidate[p]
		_candidate[p] = p.global_position
		_safe_age[p] = 0.0


## Halten beide "Rufen", obwohl sie weit getrennt sind, stehen sie wieder dort, wo sie zuletzt zusammen waren. Es geht nie nach vorn.
func _watch_recall(delta: float) -> void:
	if players.size() < 2 or players.any(func(p: Player) -> bool: return p.fallen):
		_recall_age = 0.0
		return
	var apart := players[0].global_position.distance_to(players[1].global_position)
	if apart < NEAR and players.all(func(p: Player) -> bool: return _candidate.has(p) and _last_safe.has(p)):
		for p in players:
			_together[p] = _last_safe[p]
	var wanted := apart > FAR and players.all(func(p: Player) -> bool: return p.input != null and p.input.held(&"call"))
	_recall_age = _recall_age + delta if wanted else 0.0
	if _recall_age >= RECALL_TIME:
		_recall_age = 0.0
		for p in players:
			var spot: Vector3 = _together.get(p, checkpoint)
			_end_fall(p, spot + Vector3.UP * 0.05 if _together.has(p) and _has_floor(p, spot) else _checkpoint_spot(p))
			_last_safe[p] = p.global_position
			Efx.burst(p, "rettung", p.global_position)
		Sfx.play("gerettet")


func _on_any_thing(p: Player) -> bool:
	return _covered(p.global_position)


func _covered(point: Vector3) -> bool:
	return get_tree().get_nodes_in_group("things").any(
		func(thing: Thing) -> bool: return thing.covers(point))
