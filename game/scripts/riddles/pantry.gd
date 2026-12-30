class_name Pantry
extends Riddle
## Der Vorratsschrank: ein Fluchtraum. Drei Ecken liefern Zeiger, Kuckuck und Pendel für die Uhr über der Tür.
## Die Tür geht nur um Mitternacht auf. Aber die Zeiger gehen falsch, und nur der Kuckuck kennt die wahre Stunde.

const WALL_HEIGHT := 6.2
const CALL_TIME := 1.6
const BEAT := 0.55
const FLIGHT := 1.5
## So weit stellen die Gewichte. Mit nur einem davon kommt man von keinem Startwert aus auf Mitternacht.
const STEPS := [3, -2]
## So viele Stunden fehlen den Zeigern am Anfang bis Mitternacht.
const NEEDS := [5, 7, 11]
const NAMES := ["Zeiger", "Kuckuck", "Pendel"]

var lens: LensNook
var cups: CupNook
var jar: JarNook
var nooks: Array[Nook] = []
## Was schon in der Uhr steckt: Zeiger, Kuckuck, Pendel.
var fitted: Array[bool] = [false, false, false]
var shown_hour := 5
## So viele Stunden gehen die Zeiger vor.
var ahead := 2
var weights: Array[RiddlePart] = []
var is_shut := false
var _flap: Block
var _behind: Block
var _clock_face: Node3D
var _hand: Node3D
var _bird: Node3D
var _pendulum: Node3D
var _called: Array[float] = [-9.0, -9.0]
var _left := 0
var _next_call := 0.0
var _peek := 0.0
var _turn := 0.0
var _flying: Array[Node3D] = []


func goal() -> Array:
	return ["Die Uhr ist wieder ganz! Nur: Wann ist hier Mitternacht?", "Die Uhr ist wieder ganz! Nur: Wann ist hier Mitternacht?"]


func hints() -> Array:
	var hour := (ahead + 11) % 12 + 1
	return [
		["Der Kuckuck hat einen festen Schlaf. Einer allein weckt ihn nicht.", "Der Kuckuck hat einen festen Schlaf. Einer allein weckt ihn nicht."],
		["Ruft gemeinsam ({ruf}) und zählt mit. Er ruft die wahre Stunde. Was zeigt die Uhr dabei?", "Ruft gemeinsam ({ruf}) und zählt mit. Er ruft die wahre Stunde. Was zeigt die Uhr dabei?"],
		["Stellt die Zeiger auf %d: Funke immer 3 vor, Eiswürfel 2 zurück. Dann ruft zusammen: {ruf}." % hour, "Stellt die Zeiger auf %d: Funke immer 3 vor, Eiswürfel 2 zurück. Dann ruft zusammen: {ruf}." % hour],
	]


func times() -> Array:
	return Nook.SLOW_TIMES


func _has_door() -> bool:
	return false


func _counts() -> bool:
	return is_ready() and _left == 0 and super()


func _sights() -> Array[Vector3]:
	return [Vector3(-5.5, 5.4, 0), Vector3(5.5, 5.4, 0), Vector3(0, WALL_HEIGHT, 0.3)]


func is_ready() -> bool:
	return not false in fitted


func true_hour() -> int:
	return (shown_hour - ahead + 23) % 12 + 1


func _build() -> void:
	add_to_group("ears")
	var plum := Color(0.44, 0.237, 0.186)
	for side: float in [-1.0, 1.0]:
		var wall := Block.make(Vector3(4.9, WALL_HEIGHT, 0.5), Vector3(side * 4.55, WALL_HEIGHT, 0))
		wall.color = plum
		add_child(wall)
	var lintel := Block.make(Vector3(4.2, WALL_HEIGHT - 3.0, 0.5), Vector3(0, WALL_HEIGHT, 0))
	lintel.color = plum
	add_child(lintel)
	var above := Block.make(Vector3(14, 20, 0.5), Vector3(0, WALL_HEIGHT + 20.0, 0))
	above.invisible = true
	add_child(above)
	door = Door.new()
	door.size = Vector3(4.2, 3.0, 0.42)
	door.color = Color(0.55, 0.36, 0.42)
	door.position = Vector3(0, 3.0, 0)
	add_child(door)
	front = Node3D.new()
	front.position = Vector3(0, -1.5, 0.21)
	door.add_child(front)
	for y: float in [-1.25, 1.25]:
		Shapes.add(front, Shapes.box(Vector3(3.9, 0.16, 0.1)), Stoff.paint(Color("d8a95a"), "metall", 1.0, 0.6, 0.6), Vector3(0, y, 0.03))
	sign_text(front, "Auf um Mitternacht.\nDie Zeiger irren,\nder Kuckuck nie.", Vector3(0, -0.64, 0.08), 0.25, Color("ffe9b0"))
	# Klappe hinter euch: niedrig, damit sie nichts verdeckt.
	_flap = Block.make(Vector3(14, 0.9, 0.4), Vector3(0, 0.9, length))
	_flap.color = Color(0.55, 0.36, 0.42)
	add_child(_flap)
	_behind = Block.make(Vector3(14, 24, 0.4), Vector3(0, 24.0, length))
	_behind.invisible = true
	add_child(_behind)
	_build_clock()
	for i in 3:
		var nook: Nook = [LensNook.new(), CupNook.new(), JarNook.new()][i]
		nook.position = [Vector3(-4.5, 0, 0), Vector3(4.5, 0, 0), Vector3(4.2, 0, 8.6)][i]
		nook.name = ["Linse", "Tassen", "Glas"][i]
		add_child(nook)
		nook.solved_now.connect(_fetch.bind(i))
		nooks.append(nook)
	lens = nooks[0]
	cups = nooks[1]
	jar = nooks[2]


func _build_clock() -> void:
	var wood := Stoff.paint(Color("8a5a48"), "holz", 0.9)
	var gold := Stoff.paint(Color("f0c060"), "metall", 1.0, 0.5, 0.6)
	_clock_face = Node3D.new()
	_clock_face.position = Vector3(0, 4.35, 0.3)
	add_child(_clock_face)
	Shapes.add(_clock_face, Shapes.box(Vector3(2.7, 2.7, 0.36)), wood, Vector3(0, 0.1, 0.1))
	for side: float in [-1.0, 1.0]:
		Shapes.add(_clock_face, Shapes.box(Vector3(2.0, 0.24, 0.8)), Stoff.paint(Color("6a3d32"), "holz", 0.9), Vector3(side * 0.8, 1.55, 0.25)).rotation.z = -side * 0.5
		Shapes.add(_clock_face, Shapes.ball(0.16), Stoff.paint(Color("4f9a5c"), "keramik", 0.6), Vector3(side * 1.4, -1.1, 0.35)).scale = Vector3(1.6, 0.6, 0.6)
	Shapes.add(_clock_face, Shapes.tube(1.08, 1.08, 0.1), Stoff.paint(Color("efe6cf"), "papier", 1.0), Vector3(0, -0.1, 0.32)).rotation.x = PI / 2.0
	Shapes.add(_clock_face, Shapes.ring(1.02, 1.16), gold, Vector3(0, -0.1, 0.36)).rotation.x = PI / 2.0
	for i in range(1, 13):
		var turn := -i * TAU / 12.0
		var number := sign_text(_clock_face, str(i), Vector3(-sin(turn) * 0.84, cos(turn) * 0.84 - 0.1, 0.4), 0.32, Color("47211a"))
		number.outline_size = 0
	_hand = hand_model()
	_hand.position = Vector3(0, -0.1, 0.45)
	_clock_face.add_child(_hand)
	Shapes.add(_clock_face, Shapes.ball(0.1), gold, Vector3(0, -0.1, 0.46))
	Shapes.add(_clock_face, Shapes.box(Vector3(0.7, 0.62, 0.04)), Shapes.paint(Color("22100d"), 1.0), Vector3(0, 1.36, 0.3))
	_bird = CupNook.bird_model()
	_bird.position = Vector3(0, 1.02, 0.1)
	_bird.scale = Vector3.ONE * 0.85
	_clock_face.add_child(_bird)
	_pendulum = Node3D.new()
	_pendulum.position = Vector3(0, -1.2, 0.34)
	_clock_face.add_child(_pendulum)
	var rod := JarNook.pendulum_model()
	rod.position.y = -0.5
	rod.scale = Vector3.ONE * 0.8
	_pendulum.add_child(rod)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var weight := RiddlePart.make(self, Vector3(side * 1.85, 0.02, 1.3), Vector3(1.5, 0.4, 1.7), [H if i == 0 else C])
		weight.hit.connect(func(_power: Reaction.Power) -> void: turn_hands(STEPS[i]))
		Shapes.add(weight, Shapes.tube(0.03, 0.03, 2.4), gold, Vector3(0, 2.2, -0.5)).rotation.x = -0.12
		var cone := Shapes.add(weight, Shapes.ball(0.34), Shapes.paint(Palette.HEAT if i == 0 else Palette.COLD, 0.4, 0.5), Vector3(0, 0.75, -0.3))
		cone.scale.y = 1.6
		sign_text(weight, "%+d" % STEPS[i], Vector3(0, 0.95, 0.25), 0.58, Palette.MOON).outline_size = 44
		weights.append(weight)


static func hand_model() -> Node3D:
	var model := Node3D.new()
	var iron := Shapes.paint(Color("722f1e"), 0.4, 0.15)
	Shapes.add(model, Shapes.box(Vector3(0.1, 0.62, 0.04)), iron, Vector3(0, 0.3, 0))
	Shapes.add(model, Shapes.slab(Shapes.heart(0.16), 0.05), iron, Vector3(0, 0.62, -0.02)).rotation = Vector3(PI / 2.0, 0, PI)
	return model


func _restart() -> void:
	fitted = [false, false, false]
	ahead = _random.randi_range(2, 5)
	shown_hour = (ahead - NEEDS[_random.randi() % NEEDS.size()] + 23) % 12 + 1
	_turn = shown_hour
	_left = 0
	_peek = 0.0
	is_shut = false
	for thing in _flying:
		if is_instance_valid(thing):
			thing.queue_free()
	_flying.clear()
	_flap.position.y = -0.05
	_behind.collision_layer = 0
	for nook in nooks:
		nook.reset()
	_dress()


func _dress() -> void:
	_hand.visible = fitted[0]
	_bird.visible = fitted[1]
	_pendulum.visible = fitted[2]
	for weight in weights:
		weight.reaction.locked = not is_ready()


## Das Fundstück fliegt in die Uhr.
func _fetch(number: int) -> void:
	var piece: Node3D = [hand_model(), CupNook.bird_model(), JarNook.pendulum_model()][number]
	_flying.append(piece)
	piece.top_level = true
	add_child(piece)
	var from := nooks[number].prize_spot()
	var to: Vector3 = _clock_face.global_position + [Vector3(0, 0.2, 0.6), Vector3(0, 1.2, 0.6), Vector3(0, -1.6, 0.6)][number]
	piece.global_position = from
	var fly := piece.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	fly.tween_property(piece, "global_position", from + Vector3.UP * 1.2, 0.5).set_trans(Tween.TRANS_BACK)
	fly.parallel().tween_property(piece, "rotation:y", TAU, 0.5)
	fly.tween_property(piece, "global_position", to, FLIGHT - 0.5).set_trans(Tween.TRANS_SINE)
	fly.tween_callback(func() -> void:
		piece.queue_free()
		_flying.erase(piece)
		_fit(number))


func _fit(number: int) -> void:
	if fitted[number]:
		return
	fitted[number] = true
	waiting = 0.0
	_told = 0
	_dress()
	Sfx.play("einrasten")
	Efx.burst(self, "stern", _clock_face.global_position + Vector3(0, 0, 0.6), 1.2)
	SharedCamera.shake(self, 0.25)
	if is_ready():
		Sfx.play("kontrollpunkt")


func turn_hands(step: int) -> void:
	if solved or not is_ready() or _left > 0:
		return
	shown_hour = (shown_hour + step + 11) % 12 + 1
	_turn += step
	Sfx.play("klick")


## Nur wenn beide fast gleichzeitig rufen, wacht der Kuckuck auf.
func hear(p: Player) -> void:
	if solved or not is_ready() or _left > 0 or not _is_inside(p):
		return
	_called[p.kind] = _clock
	if _clock - _called[1 - p.kind] > CALL_TIME:
		Sfx.play("schnarchen", -4.0)
		Efx.burst(self, "zzz", _clock_face.global_position + Vector3(0.3, 1.4, 0.6), 0.9)
		return
	_called = [-9.0, -9.0]
	_left = true_hour()
	_next_call = 0.7
	_progress()


func is_calling() -> bool:
	return _left > 0


func _work(delta: float) -> void:
	if not is_shut and _players().size() == 2 and _players().all(func(p: Player) -> bool:
			return p.global_position.z < global_position.z + length - 1.2 and _is_inside(p)):
		is_shut = true
		_behind.collision_layer = Block.INVISIBLE_LAYER
		Sfx.play("hebel")
		Sfx.play("miau", -6.0)
		SharedCamera.shake(self, 0.6)
	if is_shut:
		_flap.position.y = move_toward(_flap.position.y, 0.9, delta * 6.0)
	if _left > 0:
		_next_call -= delta
		if _next_call <= 0.0:
			_next_call = BEAT
			_left -= 1
			_peek = 1.0
			Sfx.tune("kuckuck")
			if _left == 0 and true_hour() == 12:
				_open_up()
	_move_clock(delta)


func _after(delta: float) -> void:
	_move_clock(delta)


func _open_up() -> void:
	solve()
	for x: float in [-3.0, 0.0, 3.0]:
		Efx.burst(self, "konfetti", global_position + Vector3(x, 1.0, 2.0), 1.4)
	for p: Player in _players():
		p.launch(0.8)
		p.figure.call_out("Mitternacht!")


func _move_clock(delta: float) -> void:
	_peek = move_toward(_peek, 0.0, delta * 2.4)
	_hand.rotation.z = lerp_angle(_hand.rotation.z, -_turn * TAU / 12.0, 1.0 - exp(-12.0 * delta))
	_bird.position.z = 0.1 + smoothstep(0.0, 0.5, _peek) * 0.75
	_pendulum.rotation.z = sin(_clock * 3.2) * 0.35 if is_ready() else 0.0


## Solange etwas fehlt, gehört der Hinweis zu der Ecke, vor der man steht.
func tip(p: Player) -> String:
	if is_ready():
		return super(p)
	var near := nooks.filter(func(n: Nook) -> bool: return not n.solved and n.is_near(p))
	near.sort_custom(func(a: Nook, b: Nook) -> bool: return a.distance(p) < b.distance(p))
	if not near.is_empty():
		return near[0].tip(p)
	var missing := range(3).filter(func(i: int) -> bool: return not nooks[i].solved).map(func(i: int) -> String: return NAMES[i])
	if missing.is_empty():
		return "Da fliegt das letzte Teil in die Uhr!"
	var list := " und ".join(missing) if missing.size() < 3 else "%s, %s und %s" % missing
	return "Eingesperrt! Der Kuckucksuhr %s noch: %s. Schaut euch um." % ["fehlt" if missing.size() == 1 else "fehlen", list]
