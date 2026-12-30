class_name SoloWalk
extends Node
## Allein durch einen Abschnitt: Eine Figur steuert man selbst, die andere läuft hinterher. Dazu Fliegen und Schutz vor allen Gefahren.

const FLY_SPEED := 11.0
const START_AT := 2.4
const STOP_AT := 1.5
## Kommt die Begleitung so lange nicht nach, steht sie plötzlich wieder da.
const PATIENCE := 1.2

var level: Level
var flying := false
var follow := true
var safe := true
var _mine: PlayerInput
var _other := FollowInput.new()
var _behind := 0.0
var _walking := false


static func join(to: Level) -> SoloWalk:
	var walk := SoloWalk.new()
	walk.level = to
	to.add_child(walk)
	return walk


func _ready() -> void:
	_mine = PlayerInput.keyboard(1)
	level.session.players[0].input = _mine
	level.session.players[1].input = _other
	# Nach den Figuren und nach den Gefahren
	process_physics_priority = 10


func me() -> Player:
	return level.session.players[0] if level.session.players[0].input == _mine else level.session.players[1]


func partner() -> Player:
	return level.session.players[1] if me() == level.session.players[0] else level.session.players[0]


func swap() -> void:
	level.session.swap_kinds()
	_mine.refresh()
	me().figure.call_out("Ich!")


func fly(on: bool) -> void:
	flying = on
	for p in level.session.players:
		p.set_physics_process(not on and not p.fallen)
		p.velocity = Vector3.ZERO
		p.input.forget_presses()


func fetch() -> void:
	_behind = 0.0
	partner().drop()
	partner().place(me().global_position + Vector3(0, 0.05, 0))


## Löst das Rätsel, in dem man steht, sonst das nächste auf dem Weg.
func solve_riddle() -> String:
	var here := me().global_position.z
	var open := get_tree().get_nodes_in_group("riddles").filter(func(r: Riddle) -> bool: return not r.solved and r.global_position.z - 1.0 < here)
	if open.is_empty():
		return "Hier kommt kein Rätsel mehr."
	open.sort_custom(func(a: Riddle, b: Riddle) -> bool: return a.global_position.z > b.global_position.z)
	open[0].solve()
	return "Rätsel gelöst."


## Bringt beide an eine Stelle.
func go_to(at: Vector3) -> void:
	me().place(at + Vector3(0, 0.05, 0))
	fetch()
	level.session.settle()
	level.camera.snap()


func _physics_process(delta: float) -> void:
	for front: HeatFront in level.find_children("*", "HeatFront", true, false):
		front.set_physics_process(not safe)
	if safe:
		for p in level.session.players:
			p.guarded = 0.5
			p.danger.rescue()
	if me().fallen or partner().fallen:
		_other.way = Vector2.ZERO
		return
	if flying:
		_fly(delta)
	else:
		_walk_along(delta)


func _fly(delta: float) -> void:
	var p := me()
	var up := float(_mine.held(&"jump")) - float(Input.is_physical_key_pressed(KEY_SHIFT))
	var way := p.wish_direction() + Vector3.UP * up * 0.7
	p.global_position += way * FLY_SPEED * delta
	p.global_position.y = clampf(p.global_position.y, -3.0, 22.0)
	if p.wish_direction().length() > 0.1:
		p.facing = p.wish_direction().normalized()
	if follow:
		partner().global_position = p.global_position + Vector3(0.9, 0, 0.25)
	for each in level.session.players:
		each.velocity = Vector3.ZERO
		each.input.forget_presses()
		each._place_shadow()


func _walk_along(delta: float) -> void:
	_other.way = Vector2.ZERO
	# Wer die Begleitung selbst lenkt, will sie dort stehen haben.
	if _other.is_steered():
		follow = false
	if not follow:
		return
	var gap := me().global_position - partner().global_position
	var flat := Vector2(gap.x, gap.z)
	_walking = flat.length() > (STOP_AT if _walking else START_AT)
	if _walking:
		_other.way = flat.normalized()
	var lost := flat.length() > 4.0 or absf(gap.y) > 0.7
	_behind = _behind + delta if lost and me().is_on_floor() else 0.0
	if _behind > PATIENCE or flat.length() > 9.0 and me().is_on_floor():
		fetch()
