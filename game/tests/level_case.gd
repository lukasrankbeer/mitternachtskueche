class_name LevelCase
extends TestCase
## Zwei automatische Spieler, die über dieselben Eingaben spielen wie Menschen am Controller.

const FUNKE := 0
const EIS := 1
const S := Reaction.State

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
