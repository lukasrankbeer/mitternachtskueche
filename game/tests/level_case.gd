class_name LevelCase
extends TestCase
## Zwei automatische Spieler, die über dieselben Eingaben spielen wie Menschen am Controller.

const FUNKE := 0
const EIS := 1
const S := Reaction.State
const CALL := JOY_BUTTON_Y

var room: Level
## Spielt im laufenden Spiel weiter, statt den Abschnitt selbst zu laden.
var in_game := false
## Weicht Gefahren aus.
var careful := true
## Holt gerade einen Schlüssel.
var _fetching := false


func open_level(title: String) -> void:
	if in_game:
		for i in 400:
			await frames(1)
			var scene := get_tree().current_scene
			if scene is Level and scene.scene_file_path.ends_with(title + ".tscn"):
				room = scene
				break
		await frames(5)
		return
	Lobby.reset()
	Lobby.join(PlayerInput.joypad(0))
	Lobby.join(PlayerInput.joypad(1))
	room = load("res://scenes/%s.tscn" % title).instantiate()
	add_child(room)
	await frames(5)


func reopen(title: String, checkpoint: int) -> void:
	if room != null:
		room.queue_free()
	await frames(3)
	await open_level(title)
	unleash()
	await start_at(checkpoint)


## Bei einem Fehler steht dabei, wo beide gerade sind.
func check(ok: bool, reason: String) -> void:
	if not ok and is_instance_valid(room) and room.is_inside_tree() and room.route != null:
		reason += " [%s]" % ", ".join(room.session.players.map(func(p: Player) -> String: return "%s: Teil %.1f bei %s, im Raum %s" % [p.name, room.route.station_at(p.global_position) / 2.0, room.plan(p).snappedf(0.1), p.global_position.snappedf(0.1)]))
	super(ok, reason)


func person(kind: int) -> Player:
	return room.session.players[kind]


## Wo eine Figur im Bauplan steht. In einem Gang ist das der Schnitt zwischen zwei Teilen.
func pos(kind: int) -> Vector3:
	return room.plan(person(kind))


func plan(node: Node3D) -> Vector3:
	return room.plan(node)


## Stellt eine Figur an eine Stelle des Bauplans.
func put(kind: int, at: Vector3) -> void:
	person(kind).place(room.world(at))


## Lenkt zu einer Stelle des Bauplans, wenn nötig durch die Gänge dazwischen.
func steer_to(kind: int, x: float, z: float) -> bool:
	var route := room.route
	if route == null:
		return steer_at(kind, x, z)
	var p := person(kind)
	var station := route.station_at(p.global_position)
	var end := route.part_of(z) * 2
	var goal := route.toward(p.global_position, Vector2(x, z))
	if station == end or station == Route.NOWHERE:
		return steer_at(kind, goal.x, goal.z)
	if end > station:
		for lift: Lift in get_tree().get_nodes_in_group("lifts"):
			var way := p.global_position - lift.global_position
			if lift.is_up() or absf(way.x) > lift.size.x / 2.0 + 2.0 or absf(way.z) > lift.size.z / 2.0 + 2.0 or way.y > 1.0:
				continue
			# Oben noch jemand? Dann warten, bis die Schale zurück ist.
			if lift.position.y > lift._low + 0.2 and not lift.carries(p):
				goal = p.global_position
			else:
				goal = lift.global_position + Vector3(kind * 1.8 - 0.9, 0, 0)
	steer_at(kind, goal.x, goal.z)
	return false


## Lenkt zu einer Stelle im Raum.
func steer_at(kind: int, x: float, z: float) -> bool:
	var p := person(kind)
	var way := Vector2(x - p.position.x, z - p.position.z)
	var near := way.length() < 0.25
	var dir := Vector2.ZERO if near else way.normalized() * clampf(way.length(), 0.3, 1.0)
	if _should_wait(p, dir):
		dir = Vector2.ZERO
	var stick := Vector3(dir.x, 0, dir.y).rotated(Vector3.UP, -Player.VIEW_YAW)
	for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var e := InputEventJoypadMotion.new()
		e.device = p.input.device
		e.axis = axis
		e.axis_value = stick.x if axis == JOY_AXIS_LEFT_X else stick.z
		p.input.feed(e)
	return near


## Wie ein aufmerksamer Mensch: stehen bleiben, wenn der nächste Schritt in eine Gefahr führt.
func _should_wait(p: Player, dir: Vector2) -> bool:
	if not careful or dir == Vector2.ZERO:
		return false
	var step := Vector3(dir.x, 0, dir.y) * Player.SPEED
	var ahead := false
	for hazard: Hazard in get_tree().get_nodes_in_group("hazards"):
		if absf(hazard.global_position.z - p.global_position.z) > 6.0 or absf(hazard.global_position.x - p.global_position.x) > 12.0:
			continue
		for i in 9:
			if hazard.hits(p.global_position, p.kind, i * 0.09, 0.2):
				return false
			ahead = ahead or hazard.hits(p.global_position + step * i * 0.09, p.kind, i * 0.09, 0.3)
	return ahead


func button(kind: int, which: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = person(kind).input.device
	e.button_index = which
	e.pressed = down
	person(kind).input.feed(e)


## Lenkt Figuren zu Zielen {Figur: Vector2(x, z)}. Falsch, wenn es zu lange dauert.
func go(goals: Dictionary, seconds := 12.0) -> bool:
	if not _fetching:
		await _bring_keys(goals)
	if room.route != null:
		var gangs := 0
		for kind: int in goals:
			gangs = maxi(gangs, absi(room.route.part_of(goals[kind].y) - room.route.part_of(pos(kind).z)))
			if room.route.is_between(person(kind).global_position):
				gangs = maxi(gangs, 1)
		seconds += gangs * 16.0
		_bring_along(goals)
	for i in int(seconds * 60):
		var there := true
		for kind: int in goals:
			there = steer_to(kind, goals[kind].x, goals[kind].y) and there
		if there:
			return true
		await frames(1)
	return false


## Wie zwei Menschen: Schlüssel mitnehmen, bevor es zu weit weggeht, und am Schloss warten, bis es offen ist.
func _bring_keys(goals: Dictionary, open := true) -> void:
	var title := room.scene_file_path.get_file().get_basename()
	var far: float = goals.values().map(func(at: Vector2) -> float: return at.y).min()
	for riddle: Riddle in get_tree().get_nodes_in_group("riddles"):
		if not riddle is KeyLock or riddle.solved or not room.is_ancestor_of(riddle):
			continue
		var z := plan(riddle).z
		if z > minf(pos(FUNKE).z, pos(EIS).z):
			continue
		_fetching = true
		for key: LostKey in riddle.missing():
			if key.carrier == null and (far < plan(key).z - EARLY.get(title, 2.0) or room.route.part_of(far) > room.route.part_of(plan(key).z)):
				check(await fetch(key), "%s geholt" % key.name)
		if open and far < z:
			check(await go({FUNKE: Vector2(-1, z + 1.2), EIS: Vector2(1, z + 1.2)}, 25), "ans Schloss")
			for i in 240:
				await frames(1)
				if riddle.door.is_open and i > 90:
					break
			check(riddle.solved, "Schloss offen")
		_fetching = false


## So weit darf es am Schlüssel vorbeigehen, bevor ihn jemand holt. Hinter dem im Türfach taut gleich das Eis.
const EARLY := {"tuerfach": 0.5}
## Um große Sachen herum: Zwischenziele zu einem Schlüssel, der nicht frei liegt.
const DETOURS := {
	"zuckerdose": {0: [Vector2(8.0, -1.6), Vector2(14.4, -1.8)]},
	"butterdose": {0: [Vector2(10.9, -63.2)]},
	"popcorn": {2: [Vector2(7.0, -66.0), Vector2(7.3, -68.6)]},
	"vorratsschrank": {1: [Vector2(7.8, -14.9), Vector2(14.0, -14.9)]},
	"tuerfach": {3: [Vector2(10.4, -18.4), Vector2(15.6, -18.4)]},
	"gemuesefach": {1: [Vector2(8.0, -26.4)], 0: [Vector2(11.6, -58.4)]},
	"eisschale": {2: [Vector2(7.6, -27.4)]},
}


## Eine Figur holt den Schlüssel, die andere kommt mit und hilft, wenn er festsitzt.
func fetch(key: LostKey) -> bool:
	var taker := FUNKE if person(FUNKE).carrying == null else EIS
	var at := plan(key)
	var way: Array = DETOURS.get(room.scene_file_path.get_file().get_basename(), {}).get(key.form, []) if at.x > 7.0 else []
	if not await go({taker: Vector2(5.5, way[0].y if not way.is_empty() else at.z), 1 - taker: Vector2(3.5, at.z + 1.5)}, 15):
		return false
	for step: Vector2 in way:
		if not await _climb_to(taker, step, 8.0):
			return false
	if key.is_wrapped():
		var helper := FUNKE if key.wrap == LostKey.Wrap.ICE else EIS
		if helper != taker:
			for step: Vector2 in way:
				await _climb_to(helper, step, 8.0)
		await _climb_to(helper, Vector2(at.x - 1.6, at.z), 8.0)
		person(helper).facing = Vector3.RIGHT
		button(helper, JOY_BUTTON_A, true)
		for i in 90:
			await frames(1)
			if not key.is_wrapped():
				break
		button(helper, JOY_BUTTON_A, false)
		if key.is_wrapped():
			return false
	await _climb_to(taker, Vector2(at.x - 0.8, at.z), 8.0)
	steer_at(taker, person(taker).position.x, person(taker).position.z)
	await tap_button(taker, JOY_BUTTON_X)
	if key.carrier != person(taker):
		return false
	way = way.duplicate()
	way.reverse()
	for step: Vector2 in way:
		await _climb_to(taker, step, 8.0)
	return await go({taker: Vector2(5.0, way[-1].y if not way.is_empty() else at.z)}, 10)


## Läuft hin und springt, wenn etwas im Weg liegt.
func _climb_to(kind: int, at: Vector2, seconds: float) -> bool:
	for i in int(seconds * 60):
		if steer_to(kind, at.x, at.y):
			button(kind, JOY_BUTTON_B, false)
			return true
		button(kind, JOY_BUTTON_B, i > 120 and i % 50 < 25)
		await frames(1)
	button(kind, JOY_BUTTON_B, false)
	return false


## Alle Schlösser auf, damit andere Hindernisse für sich geprüft werden.
func open_locks() -> void:
	for riddle: Riddle in get_tree().get_nodes_in_group("riddles"):
		if riddle is KeyLock:
			riddle.solve()


## Durch einen Gang gehen immer beide, wie im Spiel: Sonst hielte der Bildrand die erste Figur auf, und kein Aufzug führe.
func _bring_along(goals: Dictionary) -> void:
	if goals.size() != 1:
		return
	var kind: int = goals.keys()[0]
	var part := room.route.part_of(goals[kind].y)
	if part > room.route.part_of(pos(1 - kind).z) or room.route.is_between(person(1 - kind).global_position):
		goals[1 - kind] = Vector2(1 - kind * 2, room.route.from_of(part) - 0.9)


## Eis und Platte ohne Land dazwischen: auf dem ersten Stück stehend das nächste sichern.
func cross_baths(baths: Array) -> void:
	for bath: Thing in baths:
		var edge := plan(bath).z + bath.size.z / 2.0
		var water := bath.kind == Reaction.Kind.WATER
		var worker := EIS if water else FUNKE
		check(await go({worker: Vector2(worker * 2 - 1, edge + 0.8), 1 - worker: Vector2(1 - worker * 2, edge + 1.6)}), "an den Rand von %s" % bath.name)
		check(await use_power(worker, bath, S.ICE if water else S.COOLED), "%s sicher" % bath.name)


func use_power(kind: int, thing: Thing, wanted: Reaction.State) -> bool:
	person(kind).facing = Vector3.FORWARD
	button(kind, JOY_BUTTON_A, true)
	for i in 60:
		await frames(1)
		if thing.reaction.state == wanted:
			break
	button(kind, JOY_BUTTON_A, false)
	return thing.reaction.state == wanted


func start_at(checkpoint: int) -> void:
	room.go_to_checkpoint(checkpoint)
	await frames(10)


## Läuft und springt stur geradeaus und setzt dabei dauernd die eigene Kraft ein.
func force_ahead(kind: int, seconds: float) -> float:
	var farthest := 0.0
	for i in int(seconds * 60):
		steer_to(kind, 0.0 if i % 600 < 300 else 2.0, -200)
		button(kind, JOY_BUTTON_B, i % 45 < 25)
		button(kind, JOY_BUTTON_A, i % 40 < 30)
		await frames(1)
		if person(kind).is_on_floor() and not person(kind).fallen:
			farthest = minf(farthest, pos(kind).z)
	return farthest


## Ohne die Grenze am Bildrand, sonst hielte sie die Figur auf und nicht das Rätsel.
func unleash() -> void:
	for p in room.session.players:
		p.move_filter = Callable()


func hold(kind: int, which: JoyButton, seconds: float) -> void:
	button(kind, which, true)
	await frames(int(seconds * 60))
	button(kind, which, false)


func tap_button(kind: int, which: JoyButton) -> void:
	button(kind, which, true)
	await frames(3)
	button(kind, which, false)


## Beide steuern gleichzeitig irgendwohin und springen dabei immer wieder, bis sie hoch genug sind.
func hop_to(kind: int, x: float, z: float, height: float, seconds := 10.0) -> bool:
	for i in int(seconds * 60):
		steer_to(kind, x, z)
		button(kind, JOY_BUTTON_B, i % 50 < 25)
		await frames(1)
		if pos(kind).y >= height and person(kind).is_on_floor():
			button(kind, JOY_BUTTON_B, false)
			steer_at(kind, person(kind).position.x, person(kind).position.z)
			return true
	return false


## Dasselbe mit Raumkoordinaten.
func hop_at(kind: int, x: float, z: float, height: float, seconds := 10.0) -> bool:
	for i in int(seconds * 60):
		steer_at(kind, x, z)
		button(kind, JOY_BUTTON_B, i % 50 < 25)
		await frames(1)
		if person(kind).position.y >= height and person(kind).is_on_floor():
			button(kind, JOY_BUTTON_B, false)
			steer_at(kind, person(kind).position.x, person(kind).position.z)
			return true
	return false


func go_at(kind: int, at: Vector3, seconds: float) -> bool:
	for i in int(seconds * 60):
		if steer_at(kind, at.x, at.z):
			return true
		await frames(1)
	return false


## Eiswürfel nimmt Mais auf.
func take(corn: Corn) -> bool:
	if not await go({EIS: Vector2(plan(corn).x + 0.8, plan(corn).z)}):
		return false
	await tap_button(EIS, JOY_BUTTON_X)
	return corn.carrier == person(EIS)


## Beide stehen am Mais, Funke lässt ihn ploppen, beide steuern in der Luft nach vorn.
func pop_and_fly(corn: Corn, landing_z: float, height: float) -> bool:
	person(FUNKE).facing = (corn.global_position - person(FUNKE).global_position).slide(Vector3.UP).normalized()
	button(FUNKE, JOY_BUTTON_A, true)
	for i in 60:
		await frames(1)
		if corn.reaction.state == Reaction.State.POPPED:
			break
	button(FUNKE, JOY_BUTTON_A, false)
	for i in 300:
		steer_to(FUNKE, -1.0, landing_z)
		steer_to(EIS, 1.0, landing_z)
		await frames(1)
		if [FUNKE, EIS].all(func(k: int) -> bool: return pos(k).y > height and person(k).is_on_floor()):
			return true
	return false


func is_finished() -> bool:
	await frames(20)
	return room.is_done()


## Eine Figur versucht alles allein, die andere bleibt am Anfang stehen.
func farthest_alone(title: String, checkpoint: int, kind: int, seconds: float) -> float:
	await reopen(title, checkpoint)
	open_locks()
	return await force_ahead(kind, seconds)


## Eiswürfel geht voraus, Funke bleibt dicht dahinter im Windschatten.
func escort(to_z: float, x := 0.0, seconds := 25.0) -> bool:
	await _bring_keys({FUNKE: Vector2(0, to_z)}, false)
	careful = false
	var there := false
	for i in int(seconds * 60):
		var eis := pos(EIS)
		var funke := pos(FUNKE)
		var close := funke.z - eis.z < 1.9 and absf(funke.x - eis.x) < 0.7 and funke.z > eis.z
		var target := Vector2(eis.x, eis.z)
		if close:
			target = Vector2(x, maxf(to_z, eis.z - 0.55))
		elif funke.z < eis.z + 0.3:
			target = Vector2(x, funke.z - 1.2)
		steer_to(EIS, target.x, target.y)
		steer_to(FUNKE, eis.x, eis.z + 1.15)
		await frames(1)
		if eis.z < to_z + 0.3 and close:
			there = true
			break
	careful = true
	return there


## Allein kam die Figur nicht weiter als bis hier.
func check_beyond(z: float, limit: float, what: String) -> void:
	check(z > limit, "%s: %.1f, erlaubt %.1f" % [what, z, limit])


## Löst einen Rätselraum so, wie zwei Menschen es täten, und wartet auf die Tür.
func solve(riddle: Riddle) -> bool:
	var z := plan(riddle).z
	if riddle is FrostWindow:
		await _solve_window(riddle, z)
	elif riddle is GlassSong:
		await _solve_song(riddle, z)
	elif riddle is SpongeScale:
		await _solve_sponges(riddle, z)
	elif riddle is Kettle:
		await _solve_kettle(riddle, z)
	elif riddle is TwinDials:
		await _solve_dials(riddle, z)
	elif riddle is CatWatch:
		await _solve_cat(riddle, z)
	elif riddle is LidMemory:
		await _solve_memory(riddle, z)
	elif riddle is SpotChange:
		await _solve_change(riddle, z)
	elif riddle is Pantry:
		await _solve_pantry(riddle, z)
	elif riddle is LightLids:
		await _solve_lights(riddle, z)
	elif riddle is IceSlide:
		await _solve_slide(riddle, z)
	elif riddle is StepPath:
		await _solve_steps(riddle, z)
	if riddle is FrostWindow:
		await _walk_out(z, 8.0, 0.0, 2.0)
	elif riddle is Kettle:
		await _walk_out(z, 7.2, 1.0, 2.6)
	elif riddle is GlassSong:
		await _walk_out(z, 5.8, -1.3, 1.3)
	elif not riddle is CatWatch:
		await frames(50)
	return riddle.solved


## Zwischen den Rätselsachen hindurch bis vor die offene Tür.
func _walk_out(z: float, lane: float, left: float, right: float) -> void:
	for kind: int in [FUNKE, EIS]:
		if pos(kind).z > z + 3.0:
			await go({kind: Vector2(pos(kind).x, z + lane)}, 3.0)
	await go({EIS: Vector2(right if pos(EIS).z > z + 3.0 else pos(EIS).x, z + lane) if pos(EIS).z > z + 3.0 else Vector2(right, z + 1.8), FUNKE: Vector2(left, z + lane)}, 4.0)
	await go({EIS: Vector2(right, z + 1.8), FUNKE: Vector2(left, z + 1.8)}, 4.0)


func look_ahead(kind: int) -> void:
	person(kind).facing = Vector3.FORWARD


## Läuft auf der eigenen Bahn vor ein Ding und wirkt, bis die Bedingung stimmt.
func work_at(kind: int, x: float, lane: float, stand: float, done: Callable) -> bool:
	if not await go({kind: Vector2(pos(kind).x, lane)}) or not await go({kind: Vector2(x, lane)}) or not await go({kind: Vector2(x, stand)}):
		return false
	look_ahead(kind)
	button(kind, JOY_BUTTON_A, true)
	for i in 120:
		await frames(1)
		if done.call():
			break
	button(kind, JOY_BUTTON_A, false)
	return done.call()


func _solve_window(r: FrostWindow, z: float) -> void:
	check(await go({EIS: Vector2(0, z + 2.0), FUNKE: Vector2(0, z + 8.0)}), "vor Fenster und Kerzen")
	look_ahead(EIS)
	button(EIS, JOY_BUTTON_A, true)
	for i in 90:
		await frames(1)
		if r.is_frosted():
			break
	check(r.is_frosted(), "Zeichnung zu sehen")
	for number: int in r.order.duplicate():
		check(await work_at(FUNKE, FrostWindow.PLACES[number], z + 8.0, z + 7.1, func() -> bool: return number in r.lit or r.solved), "Kerze %d brennt" % number)
	button(EIS, JOY_BUTTON_A, false)


func _solve_song(r: GlassSong, z: float) -> void:
	check(await go({FUNKE: Vector2(0, z + 5.8), EIS: Vector2(2, z + 7.0)}), "vor die Gläser")
	for i in 6000:
		await frames(1)
		if r.solved:
			return
		if not r.is_listening():
			continue
		var number := r.song[r.played]
		var kind := GlassSong.owner_of(number)
		var level := r.level
		var played := r.played
		check(await work_at(kind, GlassSong.PLACES[number], z + 5.8 + kind * 1.2, z + 4.75, func() -> bool: return r.played > played or r.level > level or r.solved), "Glas %d klingt" % number)
		if failures.size() > 3:
			return
		await go({kind: Vector2(GlassSong.PLACES[number], z + 5.8 + kind * 1.2)})


func _solve_sponges(r: SpongeScale, z: float) -> void:
	var frozen := r.solution()
	check_eq(frozen.size(), 2, "lösbar mit zwei Schwämmen")
	for i in 4:
		var job := [EIS, i, SpongeScale.Sponge.FROZEN] if i in frozen else [FUNKE, i, SpongeScale.Sponge.DRY]
		check(await work_at(job[0], SpongeScale.PLACES[job[1]], z + 7.4 + job[0], z + 6.3, func() -> bool: return r.states[job[1]] == job[2]), "Schwamm %d" % job[1])
	await frames(120)
	# Durch die Lücken zwischen den Schwämmen
	await go({FUNKE: Vector2(-3, z + 7.4), EIS: Vector2(0, z + 7.4)})
	await go({FUNKE: Vector2(-3, z + 2.4), EIS: Vector2(0, z + 2.4)})


func _solve_kettle(r: Kettle, z: float) -> void:
	check(await go({FUNKE: Vector2(r.pot_x - 0.6, z + 6.8), EIS: Vector2(r.pot_x + 0.6, z + 6.8)}), "an den Topf")
	look_ahead(FUNKE)
	look_ahead(EIS)
	for i in 60 * 40:
		var goal := float(r.zones[r.step])
		button(FUNKE, JOY_BUTTON_A, r.heat < goal - 2.0)
		button(EIS, JOY_BUTTON_A, r.heat > goal + 2.0)
		await frames(1)
		if r.solved:
			break
	button(FUNKE, JOY_BUTTON_A, false)
	button(EIS, JOY_BUTTON_A, false)


func _solve_dials(r: TwinDials, z: float) -> void:
	check(await go({FUNKE: Vector2(r.dials[0].position.x, z + 2.95), EIS: Vector2(r.dials[1].position.x, z + 2.95)}), "an die Regler")
	for kind: int in [FUNKE, EIS]:
		look_ahead(kind)
		button(kind, JOY_BUTTON_A, true)
	for i in 240:
		await frames(1)
		if r.solved:
			break
	for kind: int in [FUNKE, EIS]:
		button(kind, JOY_BUTTON_A, false)


## Beide wirken zugleich auf dasselbe Ding, links Funke, rechts Eiswürfel.
func both_at(x: float, stand: float, done: Callable, gap := 0.42) -> bool:
	if not await go({FUNKE: Vector2(x - gap, stand), EIS: Vector2(x + gap, stand)}):
		return false
	for kind: int in [FUNKE, EIS]:
		look_ahead(kind)
		button(kind, JOY_BUTTON_A, true)
	for i in 90:
		await frames(1)
		if done.call():
			break
	for kind: int in [FUNKE, EIS]:
		button(kind, JOY_BUTTON_A, false)
	return done.call()


## Kennt die Bilder schon. Menschen brauchen ein paar Fehlversuche mehr.
func _solve_memory(r: LidMemory, z: float) -> void:
	for sign: int in [4, 0, 1, 2, 3]:
		var pair := range(10).filter(func(i: int) -> bool: return r.signs[i] == sign)
		for i in 200:
			await frames(1)
			if r.is_ready():
				break
		var at := pair.map(func(i: int) -> Vector3: return plan(r.lids[i]))
		check(await go({FUNKE: Vector2(at[0].x, at[0].z + 1.35), EIS: Vector2(at[1].x + 0.1, at[1].z + 1.35)}), "vor Paar %d" % sign)
		for kind: int in [FUNKE, EIS]:
			look_ahead(kind)
			button(kind, JOY_BUTTON_A, true)
		for i in 120:
			await frames(1)
			if r.done[pair[0]]:
				break
		for kind: int in [FUNKE, EIS]:
			button(kind, JOY_BUTTON_A, false)
		check(r.done[pair[0]], "Paar %d offen" % sign)
	check(r.solved, "alle Paare")


func _solve_change(r: SpotChange, z: float) -> void:
	for round_number in 3:
		await go({FUNKE: Vector2(-1, z + 7.0), EIS: Vector2(1, z + 7.0)})
		for i in 900:
			await frames(1)
			if r.phase == SpotChange.Phase.ASK:
				break
		var spot := plan(r.spots[r.changed[0]])
		check(await both_at(spot.x, z + SpotChange.Z + 1.25, func() -> bool: return r.round_number > round_number), "Runde %d" % (round_number + 1))
	await go({FUNKE: Vector2(-0.88, z + 5.3), EIS: Vector2(0.88, z + 5.3)})
	await go({FUNKE: Vector2(-0.88, z + 1.8), EIS: Vector2(0.88, z + 1.8)})


func _solve_pantry(r: Pantry, z: float) -> void:
	await _solve_lens(r.lens, z)
	await _solve_cups(r.cups, z)
	await _solve_jar(r.jar, z)
	await frames(120)
	check(r.is_ready(), "Uhr vollständig")
	check(await go({FUNKE: Vector2(0, z + 5.5), EIS: Vector2(1.2, z + 5.5)}), "vor die Uhr")
	check(await go({FUNKE: Vector2(-1.85, z + 2.6), EIS: Vector2(1.85, z + 2.6)}), "an die Gewichte")
	# So oft muss jeder ziehen. Mit nur einem Gewicht geht es nie auf.
	var pulls := [0, 0]
	while (r.true_hour() + pulls[0] * 3 - pulls[1] * 2) % 12 != 0:
		pulls[0 if pulls[0] <= pulls[1] else 1] += 1
		check(pulls[0] < 13, "Uhr lösbar")
		if pulls[0] >= 13:
			break
	for kind: int in [FUNKE, EIS]:
		look_ahead(kind)
		var goal := posmod(r.shown_hour + pulls[kind] * Pantry.STEPS[kind] - 1, 12) + 1
		button(kind, JOY_BUTTON_A, pulls[kind] > 0)
		for i in 900:
			if r.shown_hour == goal:
				break
			await frames(1)
		button(kind, JOY_BUTTON_A, false)
		await frames(3)
	check_eq(r.true_hour(), 12, "auf Mitternacht gestellt")
	for kind: int in [FUNKE, EIS]:
		await tap_button(kind, CALL)
	for i in 700:
		await frames(1)
		if r.solved:
			break


func _solve_lens(r: LensNook, z: float) -> void:
	var x := plan(r).x
	check(await go({EIS: Vector2(x + 1.7, z + 6.6), FUNKE: Vector2(x, z + 6.3)}), "zur Linse")
	check(await go({EIS: Vector2(x + 0.3, z + 4.0), FUNKE: Vector2(x, z + 5.6)}), "an die Linse")
	look_ahead(EIS)
	button(EIS, JOY_BUTTON_A, true)
	await frames(50)
	check(r.is_frosted(), "Linse aus Eis")
	for i in 3:
		check(await go({FUNKE: Vector2(x + LensNook.STANDS[i], z + 5.6)}), "Platz %d" % i)
		await frames(45)
		check(r._clear[i] > 0.6, "Bild %d scharf: %.2f" % [i, r._clear[i]])
	button(EIS, JOY_BUTTON_A, false)
	var number := r.cookies.find(r.wanted)
	var plate := plan(r.plates[number])
	check(await both_at(plate.x, plate.z + 0.9, func() -> bool: return r.solved, 0.35), "Keks %d" % number)


func _solve_cups(r: CupNook, z: float) -> void:
	check(await go({FUNKE: Vector2(0, z + 5.8), EIS: Vector2(1.2, z + 5.8)}), "zu den Tassen")
	for time in CupNook.NEEDED:
		var cup := plan(r.cups[r.hidden])
		check(await both_at(cup.x, cup.z + 1.2, func() -> bool: return r.found > time), "Kuckuck %d gefunden" % (time + 1))
		await frames(130)
	check(r.solved, "Kuckuck gefangen")


func _solve_jar(r: JarNook, z: float) -> void:
	var at := plan(r)
	check(await go({FUNKE: Vector2(at.x + 1.9, at.z - 2.4), EIS: Vector2(at.x - 1.7, at.z - 1.6)}), "zum Glas")
	check(await go({FUNKE: Vector2(at.x + 1.9, at.z + 0.6), EIS: Vector2(at.x - 1.75, at.z)}), "Hahn und Leck")
	look_ahead(FUNKE)
	button(FUNKE, JOY_BUTTON_A, true)
	var goal := 0
	for i in 60 * 40:
		if r.frozen[goal] > 4.0 and r.frozen[1 - goal] < 3.4:
			goal = 1 - goal
		var spot := at + (Vector3(-1.75, 0, 0) if goal == 0 else Vector3(-0.2, 0, 1.75))
		if goal == 1 and pos(EIS).z < at.z + 1.3 and pos(EIS).x < at.x - 1.0 or goal == 0 and pos(EIS).x > at.x - 1.3 and pos(EIS).z > at.z + 1.0:
			var corner := at + Vector3(-1.75, 0, 1.75)
			if Vector2(pos(EIS).x - corner.x, pos(EIS).z - corner.z).length() > 0.5:
				spot = corner
		steer_to(EIS, spot.x, spot.z)
		button(EIS, JOY_BUTTON_A, true)
		await frames(1)
		if r.solved:
			break
	for kind: int in [FUNKE, EIS]:
		button(kind, JOY_BUTTON_A, false)
	steer_to(EIS, pos(EIS).x, pos(EIS).z)
	check(r.solved, "Korken oben: %.2f" % r.level)


func _solve_cat(r: CatWatch, z: float) -> void:
	check(await go({FUNKE: Vector2(1.5, z + r.length + 0.6), EIS: Vector2(3.5, z + r.length + 0.6)}), "vor die Linie")
	await tap_button(EIS, CALL)
	check(await go({FUNKE: Vector2(1.5, z - 1.5)}, 3.4), "Funke schleicht vorbei")
	await tap_button(FUNKE, CALL)
	check(await go({EIS: Vector2(3.5, z - 1.5)}, 3.4), "Eiswürfel schleicht vorbei")
	await frames(10)


func press_until(kind: int, done: Callable) -> void:
	button(kind, JOY_BUTTON_A, true)
	for i in 90:
		await frames(1)
		if done.call():
			break
	button(kind, JOY_BUTTON_A, false)


func _solve_lights(r: LightLids, z: float) -> void:
	for step in 30:
		if r.solved:
			break
		var next := r.next_presses()
		var kind := FUNKE if not next[0].is_empty() else EIS
		if next[kind].is_empty():
			await frames(20)
			continue
		var at := r.spot(next[0][0], 0 if pos(FUNKE).x < 0.0 else 3) if kind == FUNKE else r.spot(2, next[1][0])
		var before := r.lit.duplicate()
		check(await go({kind: Vector2(at.x, z + at.z)}), "auf den Deckel")
		await press_until(kind, func() -> bool: return r.lit != before)
		check(r.lit != before, "umgeschaltet")
		await frames(4)
		if failures.size() > 3:
			return
	await go({FUNKE: Vector2(-1, z + 2.0), EIS: Vector2(1, z + 2.0)})


func _solve_slide(r: IceSlide, z: float) -> void:
	# Außen herum ist immer Platz.
	for step in 14:
		if r.solved:
			break
		var way: Vector2i = r.solution()[0]
		var kind := EIS if way.x != 0 else FUNKE
		var block := plan(r) + r.spot(r.at)
		var stand := block - Vector3(way.x, 0, way.y) * 1.15
		check(await _walk_around(r, kind, r.at - way, stand), "neben den Block: %s nach %s" % [r.at, way])
		person(kind).facing = Vector3(way.x, 0, way.y)
		var pushes := r.pushes
		await press_until(kind, func() -> bool: return r.pushes > pushes)
		check(r.pushes > pushes, "rutscht")
		for i in 120:
			await frames(1)
			if not r.is_moving():
				break
		if failures.size() > 3:
			return
	for kind: int in [FUNKE, EIS]:
		await _walk_around(r, kind, Vector2i(2 + kind, -1), Vector3(kind * 2 - 1, 0, z + 1.3))


## Kürzester Weg über freie Felder, auch am Rand entlang.
func _walk_around(r: IceSlide, kind: int, goal: Vector2i, stand: Vector3) -> bool:
	var here := pos(kind) - plan(r)
	var from := Vector2i(clampi(roundi(here.x / IceSlide.GAP + 2.5), -1, 6), clampi(roundi((here.z - IceSlide.FIRST) / IceSlide.GAP), -1, 4))
	var before := {from: from}
	var open: Array[Vector2i] = [from]
	while not open.is_empty() and not goal in before:
		var cell: Vector2i = open.pop_front()
		for way: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + way
			if next.x < -1 or next.x > 6 or next.y < -1 or next.y > 4 or next in before or next in r.stones or next == r.at and not r.solved:
				continue
			before[next] = cell
			open.append(next)
	if not goal in before:
		return false
	var path: Array[Vector2i] = [goal]
	while path[0] != from:
		path.push_front(before[path[0]])
	for cell in path:
		var at := plan(r) + r.spot(cell)
		if not await go({kind: Vector2(clampf(at.x, -6.2, 6.2), maxf(at.z, plan(r).z + 1.1))}, 4.0):
			return false
	return await go({kind: Vector2(clampf(stand.x, -6.2, 6.2), stand.z)}, 4.0)


func _solve_steps(r: StepPath, z: float) -> void:
	var lamp := plan(r.lamp)
	check(await both_at(lamp.x, lamp.z + 1.2, func() -> bool: return r.showing >= 0.0), "Lampe an")
	await frames(300)
	check(r.showing < 0.0, "wieder dunkel")
	for row in StepPath.ROWS:
		var goals := {}
		for kind: int in [FUNKE, EIS]:
			var at := plan(r) + r.spot(kind, row, r.paths[kind][row])
			goals[kind] = Vector2(at.x, at.z)
			# Vor der ersten Reihe erst seitlich aufstellen.
			if row == 0:
				check(await go({kind: Vector2(at.x, lamp.z)}), "vor die erste Fliese")
		check(await go(goals), "Reihe %d" % (row + 1))
		await frames(20)
		check(r.done[0] == row + 1 and r.done[1] == row + 1, "Reihe %d stimmt: %s" % [row + 1, r.done])
		if failures.size() > 3:
			return
	await go({FUNKE: Vector2(-1.5, z + 1.2), EIS: Vector2(1.5, z + 1.2)})
