class_name SoloWalk
extends Node
## Allein durch einen Abschnitt: Eine Figur steuert man selbst, die andere läuft hinterher. Dazu freies Fliegen und Schutz vor allen Gefahren.

## Tiefer liegt kein Boden mehr, auf dem man stehen darf. Bei -5 gilt eine Figur als abgestürzt.
const LOWEST := -4.0
const START_AT := 2.4
const STOP_AT := 1.5
## Kommt die Begleitung so lange nicht nach, steht sie plötzlich wieder da.
const PATIENCE := 1.2

var level: Level
var flying := false
## Der freie Blick, solange man fliegt.
var view: FreeView
var follow := true
var safe := true
var _mine: PlayerInput
var _other := FollowInput.new()
var _took_off := Vector3.ZERO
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


## Doppeltipp: abheben oder dort landen, wo man gerade ist. Gibt zurück, was dazu zu sagen ist.
func toggle_flight() -> String:
	if not flying:
		take_off()
		return "Fliegen"
	return "Laufen" if land() else "Hier ist kein Boden. Zurück zur Figur."


## Die Figuren bleiben stehen, nur der Blick löst sich. So gibt es keine Grenzen und der Abschnitt läuft normal weiter.
func take_off() -> void:
	if flying:
		return
	flying = true
	level.set_process_input(false)
	_let_go_of_keys()
	level.camera.set_physics_process(false)
	# Was die Spielkamera durchsichtig gemacht hat, wieder fest zeigen.
	for mesh: MeshInstance3D in level.camera._covers:
		if is_instance_valid(mesh):
			mesh.transparency = 0.0
	level.camera._covers.clear()
	view = FreeView.new()
	level.add_child(view)
	view.start_from(level.camera)
	_took_off = view.global_position
	view.make_current()


## Falsch, wenn unter dem Blick kein Boden ist. Dann bleibt die Figur, wo sie war.
func land() -> bool:
	var from := view.global_position
	stop_flying()
	# Gleich wieder gelandet: Niemand will dafür versetzt werden.
	if from.distance_to(_took_off) < 1.0 or me().fallen:
		return true
	var ground := _ground_below(from)
	if ground.is_finite():
		go_to(ground)
	return ground.is_finite()


## Zurück zur Spielkamera, ohne die Figuren zu versetzen.
func stop_flying() -> void:
	if not flying:
		return
	flying = false
	view.queue_free()
	view = null
	level.camera.set_physics_process(true)
	level.camera.make_current()
	level.camera.snap()
	level.set_process_input(true)
	_mine.refresh()
	_other.refresh()


## Fliegt an einer gemerkten Stelle weiter, mit demselben Blick.
func fly_at(at: Vector3, turn: float, tilt: float) -> void:
	take_off()
	view.aim(at, turn, tilt)


## Wo man gerade ist: im Flug der Blick, sonst die Figur.
func here() -> Vector3:
	return view.global_position if flying else me().global_position


## Boden genau unter der Stelle, sonst knapp daneben. INF, wenn da keiner ist.
func _ground_below(from: Vector3) -> Vector3:
	for ring: float in [0.0, 1.0, 2.0, 3.0]:
		for i in 1 if ring == 0.0 else 8:
			var found := _stand_under(from + Vector3(ring, 0, 0).rotated(Vector3.UP, i * TAU / 8.0))
			if found.is_finite():
				return found
	return Vector3.INF


## Oberster Boden darunter, auf dem eine Figur Platz hat.
func _stand_under(from: Vector3) -> Vector3:
	var space := me().get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(from, Vector3(from.x, LOWEST, from.z), Block.WORLD_LAYER)
	if from.y <= LOWEST:
		return Vector3.INF
	var seen: Array[RID] = []
	for i in 8:
		ray.exclude = seen
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			return Vector3.INF
		seen.append(hit.rid)
		if hit.normal.y < 0.7:
			continue
		var at: Vector3 = hit.position
		var room := PhysicsShapeQueryParameters3D.new()
		room.shape = me().get_node("Shape").shape
		room.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.05 + me().get_node("Shape").position)
		room.collision_mask = Block.WORLD_LAYER
		if space.intersect_shape(room, 1).is_empty():
			return at
	return Vector3.INF


## Im Flug hören die Figuren auf keine Taste. Nur die Pause bleibt.
func _let_go_of_keys() -> void:
	for input: PlayerInput in [_mine, _other]:
		var pause := input._pressed.has(&"pause")
		input.release_all()
		if pause:
			input._pressed[&"pause"] = true
	_other.way = Vector2.ZERO


func fetch() -> void:
	_behind = 0.0
	partner().drop()
	partner().place(me().global_position + Vector3(0, 0.05, 0))


## Löst das Rätsel, in dem man steht, sonst das nächste auf dem Weg.
func solve_riddle() -> String:
	var z := level.route.plan(here()).z if level.route != null else here().z
	var open := get_tree().get_nodes_in_group("riddles").filter(func(r: Riddle) -> bool: return not r.solved and level.plan(r).z - 1.0 < z)
	if open.is_empty():
		return "Hier kommt kein Rätsel mehr."
	open.sort_custom(func(a: Riddle, b: Riddle) -> bool: return level.plan(a).z > level.plan(b).z)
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
		_let_go_of_keys()
	else:
		_walk_along(delta)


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
