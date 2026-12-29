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


func person(kind: int) -> Player:
	return room.session.players[kind]


func steer_to(kind: int, x: float, z: float) -> bool:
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
		if absf(hazard.global_position.z - p.global_position.z) > 6.0:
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
	for i in int(seconds * 60):
		var there := true
		for kind: int in goals:
			there = steer_to(kind, goals[kind].x, goals[kind].y) and there
		if there:
			return true
		await frames(1)
	return false


## Eis und Platte ohne Land dazwischen: auf dem ersten Stück stehend das nächste sichern.
func cross_baths(baths: Array) -> void:
	for bath: Thing in baths:
		var edge := bath.position.z + bath.size.z / 2.0
		var water := bath.kind == Reaction.Kind.WATER
		var worker := EIS if water else FUNKE
		check(await go({worker: Vector2(worker * 2 - 1, edge + 0.8), 1 - worker: Vector2(1 - worker * 2, edge + 1.6)}), "an den Rand von %s" % bath.name)
		check(await use_power(worker, bath, S.ICE if water else S.COOLED), "%s sicher" % bath.name)


func use_power(kind: int, thing: Thing, wanted: Reaction.State) -> bool:
	person(kind).facing = Vector3.FORWARD
	button(kind, JOY_BUTTON_B, true)
	for i in 60:
		await frames(1)
		if thing.reaction.state == wanted:
			break
	button(kind, JOY_BUTTON_B, false)
	return thing.reaction.state == wanted


func start_at(checkpoint: int) -> void:
	room.go_to_checkpoint(checkpoint)
	await frames(10)


## Läuft und springt stur geradeaus und setzt dabei dauernd die eigene Kraft ein.
func force_ahead(kind: int, seconds: float) -> float:
	var farthest := 0.0
	for i in int(seconds * 60):
		steer_to(kind, 0.0 if i % 600 < 300 else 2.0, -200)
		if i % 45 == 0:
			button(kind, JOY_BUTTON_A, true)
			button(kind, JOY_BUTTON_A, false)
		button(kind, JOY_BUTTON_B, i % 40 < 30)
		await frames(1)
		if person(kind).is_on_floor() and not person(kind).fallen:
			farthest = minf(farthest, person(kind).position.z)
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
		button(kind, JOY_BUTTON_A, i % 50 < 3)
		await frames(1)
		if person(kind).position.y >= height and person(kind).is_on_floor():
			button(kind, JOY_BUTTON_A, false)
			steer_to(kind, person(kind).position.x, person(kind).position.z)
			return true
	return false


## Eiswürfel nimmt Mais auf.
func take(corn: Corn) -> bool:
	if not await go({EIS: Vector2(corn.position.x + 0.8, corn.position.z)}):
		return false
	await tap_button(EIS, JOY_BUTTON_X)
	return corn.carrier == person(EIS)


## Beide stehen am Mais, Funke lässt ihn ploppen, beide steuern in der Luft nach vorn.
func pop_and_fly(corn: Corn, landing_z: float, height: float) -> bool:
	person(FUNKE).facing = (corn.position - person(FUNKE).position).slide(Vector3.UP).normalized()
	button(FUNKE, JOY_BUTTON_B, true)
	for i in 60:
		await frames(1)
		if corn.reaction.state == Reaction.State.POPPED:
			break
	button(FUNKE, JOY_BUTTON_B, false)
	for i in 300:
		steer_to(FUNKE, -1.0, landing_z)
		steer_to(EIS, 1.0, landing_z)
		await frames(1)
		if [FUNKE, EIS].all(func(k: int) -> bool: return person(k).position.y > height and person(k).is_on_floor()):
			return true
	return false


func is_finished() -> bool:
	await frames(20)
	return room.is_done()


## Eine Figur versucht alles allein, die andere bleibt am Anfang stehen.
func farthest_alone(title: String, checkpoint: int, kind: int, seconds: float) -> float:
	await reopen(title, checkpoint)
	return await force_ahead(kind, seconds)


## Löst einen Rätselraum so, wie zwei Menschen es täten, und wartet auf die Tür.
func solve(riddle: Riddle) -> bool:
	var z := riddle.global_position.z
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
		if person(kind).position.z > z + 3.0:
			await go({kind: Vector2(person(kind).position.x, z + lane)}, 3.0)
	await go({EIS: Vector2(right if person(EIS).position.z > z + 3.0 else person(EIS).position.x, z + lane) if person(EIS).position.z > z + 3.0 else Vector2(right, z + 1.8), FUNKE: Vector2(left, z + lane)}, 4.0)
	await go({EIS: Vector2(right, z + 1.8), FUNKE: Vector2(left, z + 1.8)}, 4.0)


func look_ahead(kind: int) -> void:
	person(kind).facing = Vector3.FORWARD


## Läuft auf der eigenen Bahn vor ein Ding und wirkt, bis die Bedingung stimmt.
func work_at(kind: int, x: float, lane: float, stand: float, done: Callable) -> bool:
	var p := person(kind)
	if not await go({kind: Vector2(p.position.x, lane)}) or not await go({kind: Vector2(x, lane)}) or not await go({kind: Vector2(x, stand)}):
		return false
	look_ahead(kind)
	button(kind, JOY_BUTTON_B, true)
	for i in 120:
		await frames(1)
		if done.call():
			break
	button(kind, JOY_BUTTON_B, false)
	return done.call()


func _solve_window(r: FrostWindow, z: float) -> void:
	check(await go({EIS: Vector2(0, z + 2.0), FUNKE: Vector2(0, z + 8.0)}), "vor Fenster und Kerzen")
	look_ahead(EIS)
	button(EIS, JOY_BUTTON_B, true)
	for i in 90:
		await frames(1)
		if r.is_frosted():
			break
	check(r.is_frosted(), "Zeichnung zu sehen")
	for number: int in r.order.duplicate():
		check(await work_at(FUNKE, FrostWindow.PLACES[number], z + 8.0, z + 7.1, func() -> bool: return number in r.lit or r.solved), "Kerze %d brennt" % number)
	button(EIS, JOY_BUTTON_B, false)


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
	for job: Array in [[EIS, 0, SpongeScale.Sponge.FROZEN], [FUNKE, 1, SpongeScale.Sponge.DRY], [FUNKE, 2, SpongeScale.Sponge.DRY], [EIS, 3, SpongeScale.Sponge.FROZEN]]:
		check(await work_at(job[0], SpongeScale.PLACES[job[1]], z + 7.4 + job[0], z + 6.3, func() -> bool: return r.states[job[1]] == job[2]), "Schwamm %d" % job[1])
	await frames(120)


func _solve_kettle(r: Kettle, z: float) -> void:
	check(await go({FUNKE: Vector2(r.pot_x - 0.6, z + 6.8), EIS: Vector2(r.pot_x + 0.6, z + 6.8)}), "an den Topf")
	look_ahead(FUNKE)
	look_ahead(EIS)
	for i in 60 * 40:
		var goal := float(r.steps[r.step])
		button(FUNKE, JOY_BUTTON_B, r.heat < goal - 2.0)
		button(EIS, JOY_BUTTON_B, r.heat > goal + 2.0)
		await frames(1)
		if r.solved:
			break
	button(FUNKE, JOY_BUTTON_B, false)
	button(EIS, JOY_BUTTON_B, false)


func _solve_dials(r: TwinDials, z: float) -> void:
	check(await go({FUNKE: Vector2(r.dials[0].position.x, z + 2.95), EIS: Vector2(r.dials[1].position.x, z + 2.95)}), "an die Regler")
	for kind: int in [FUNKE, EIS]:
		look_ahead(kind)
		button(kind, JOY_BUTTON_B, true)
	for i in 240:
		await frames(1)
		if r.solved:
			break
	for kind: int in [FUNKE, EIS]:
		button(kind, JOY_BUTTON_B, false)


func _solve_cat(r: CatWatch, z: float) -> void:
	check(await go({FUNKE: Vector2(1.5, z + r.length + 1.0), EIS: Vector2(3.5, z + r.length + 1.0)}), "vor die Linie")
	await tap_button(EIS, CALL)
	check(await go({FUNKE: Vector2(1.5, z - 1.5)}, 3.4), "Funke schleicht vorbei")
	await tap_button(FUNKE, CALL)
	check(await go({EIS: Vector2(3.5, z - 1.5)}, 3.4), "Eiswürfel schleicht vorbei")
	await frames(10)
