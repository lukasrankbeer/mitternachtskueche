class_name SecretParlor
extends SecretRoom
## Die neueren Geheimräume. In jedem wohnt jemand, und in jedem gibt es etwas zum Ausprobieren.

## Zwei Plätze, die gleichzeitig besetzt sein müssen, damit etwas Besonderes passiert.
var seats: Array[Vector3] = []
var tiles_lit := 0
var _cast: Diorama
var _moves: Array[Callable] = []
var _bubbles: Array[Vector3] = []
var _tiles: Array[MeshInstance3D] = []
var _tile_on: Array[bool] = []
var _paints: Array[Array] = []
var _dipped: Dictionary[Player, Color] = {}
var _last_print: Dictionary[Player, Vector3] = {}
var _floaty := false
var _film: Node3D
var _bird: Node3D
var _bird_out := 0.0


func _fill_more() -> void:
	_cast = Diorama.troupe(self)
	match kind:
		Kind.BAKERY: _fill_bakery()
		Kind.AQUARIUM: _fill_aquarium()
		Kind.CLOCKWORK: _fill_clockwork()
		Kind.SPACE: _fill_space()
		Kind.CINEMA: _fill_cinema()
		Kind.DISCO: _fill_disco()
		Kind.GARDEN: _fill_garden()
		Kind.STUDIO: _fill_studio()


func _live(delta: float) -> void:
	for move in _moves:
		move.call(_clock)
	for p: Player in get_tree().get_nodes_in_group("players"):
		var at := p.global_position - global_position
		for spot in _bubbles:
			if p.is_on_floor() and at.y < 0.6 and Vector2(at.x - spot.x, at.z - spot.z).length() < 0.85:
				p.launch(2.7)
				Sfx.play("platsch", -14.0)
				Efx.burst(self, "sprudel", global_position + spot, 0.8)
		if _floaty and not p.is_on_floor():
			# Auf dem Mond fällt man langsam.
			p.velocity.y = maxf(p.velocity.y + Player.GRAVITY * 0.45 * delta, -4.0)
		if not _tiles.is_empty():
			_dance_on(p, at)
		if not _paints.is_empty():
			_print_colors(p, at)
	if not seats.is_empty() and not _prizes.is_empty():
		var people := get_tree().get_nodes_in_group("players")
		if seats.all(func(seat: Vector3) -> bool: return people.any(func(p: Player) -> bool: return (p.global_position - global_position - seat).length() < 0.9)):
			_reward(Vector3(0, 2.0, 0))
	if _bird != null:
		_bird_out = maxf(_bird_out - delta, 0.0)
		_bird.position.z = lerpf(_bird.position.z, -3.3 if _bird_out > 0.0 else -4.6, 1.0 - exp(-14.0 * delta))


func hear(p: Player) -> void:
	super(p)
	if visible and _bird != null and _bird_out <= 0.0 and p.global_position.distance_to(global_position) < WIDE:
		_bird_out = 1.6
		Sfx.play("kuckuck", -4.0)


## Versteckte Knöpfe tauchen auf, wenn beide etwas gemeinsam geschafft haben.
func _reward(at: Vector3) -> void:
	for prize in _prizes:
		prize.visible = true
		prize.process_mode = Node.PROCESS_MODE_INHERIT
		Efx.burst(self, "stern", prize.global_position)
	_prizes.clear()
	Sfx.play("raetsel")
	Efx.burst(self, "konfetti", global_position + at, 1.6)


func _hidden_button(at: Vector3) -> void:
	var prize := _button(at)
	prize.visible = false
	prize.process_mode = Node.PROCESS_MODE_DISABLED
	_prizes.append(prize)


func _toy(what: Plaything.What, at: Vector3, number := 0, turn := 0.0) -> void:
	var toy := Plaything.make(what, at, number)
	toy.rotation.y = turn
	add_child(toy)


func _bounce(at: Vector3, look: Pudding.Look, tone: Color) -> void:
	var soft := Pudding.new()
	soft.look = look
	soft.color = tone
	soft.position = at
	add_child(soft)


## Eine Maus steht am Ofen, der Teig geht auf, und die Lebkuchenleute sind schon wieder vom Blech gehüpft.
func _fill_bakery() -> void:
	_block(Vector3(4.0, 3.3, 1.6), Vector3(3.6, 3.3, -3.5), Color("8f4a34"), 6)
	Shapes.add(self, Shapes.round_box(Vector3(2.6, 1.5, 0.1), 0.2), Shapes.paint(Color("ff9a3a"), 0.5, 1.9), Vector3(3.6, 1.2, -2.68))
	for i in 3:
		Shapes.add(self, Shapes.round_box(Vector3(0.62, 0.42, 0.14), 0.16), Stoff.paint(Color("9a5524"), "toast", 0.8), Vector3(2.8 + i * 0.8, 0.86, -2.6))
	Shapes.add(self, Shapes.box(Vector3(2.7, 0.06, 0.2)), Stoff.paint(Color("5a5450"), "metall", 0.8, 0.6, 0.6), Vector3(3.6, 0.6, -2.6))
	_lamp(Vector3(3.6, 1.2, -1.4), Color("ff8a3a"), 4.0, 6.0)
	Efx.steady(self, "dampf", Vector3(4.8, 3.4, -3.4), 0.4)
	_write("OFENFRISCH\nseit Mitternacht", Vector3(3.6, 2.6, -2.66), 0.3, Color("ffe0a8"))
	# Brote als Treppe zum Regal
	for loaf: Array in [[Vector3(-2.4, 0.9, -1.4), 0.9], [Vector3(-1.4, 1.8, -3.0), 1.8]]:
		_block(Vector3(1.9, loaf[1], 1.4), loaf[0], Color("c98a44"), 5, Vector3(0, 0.12, 0))
	_block(Vector3(2.6, 0.25, 1.2), Vector3(0.4, 2.6, -3.6), Color("8f5543"), 0)
	_bounce(Vector3(0.6, 0, 0.9), Pudding.Look.DOUGH, Color("f0dcae"))
	_block(Vector3(1.3, 1.7, 1.0), Vector3(5.9, 1.7, 1.7), Color("e4dcc8"), 7, Vector3(0, -0.2, 0))
	_write("MEHL", Vector3(5.8, 1.0, 2.24), 0.4, Color("a8402c"), Vector3(0, -0.2, 0))
	_toy(Plaything.What.FLOUR, Vector3(4.6, 0, 2.6))
	_toy(Plaything.What.BELL, Vector3(2.4, 0, 2.9))
	_cast._mouse(Vector3(1.0, 0, -1.8), null, "b08a6a", 0.95, "f4f0e6").rotation.y = 0.5
	var hat := _cast._node(Vector3(1.0, 1.2, -1.8))
	_cast._tube(0.24, 0.2, 0.3, _cast._skin("f8f4ea", "leinen"), Vector3(0, 0.05, 0), hat)
	_cast._ball(0.3, _cast._skin("f8f4ea", "leinen"), Vector3(0, 0.26, 0), hat, Vector3(1, 0.6, 1))
	for i in 3:
		var man := _cast._node(Vector3(-0.8 + i * 0.9, 0, 3.0))
		var cookie := _cast._skin("a8622c", "toast")
		_cast._ball(0.22, cookie, Vector3(0, 0.82, 0), man, Vector3(1, 1, 0.4))
		_cast._ball(0.26, cookie, Vector3(0, 0.44, 0), man, Vector3(1, 1.15, 0.36))
		for side: float in [-1.0, 1.0]:
			_cast._ball(0.11, cookie, Vector3(side * 0.14, 0.12, 0), man, Vector3(1, 1.6, 0.7))
			_cast._ball(0.1, cookie, Vector3(side * 0.3, 0.56, 0), man, Vector3(1.7, 0.8, 0.7))
			_cast._ball(0.032, _cast._skin("fdf6ea"), Vector3(side * 0.08, 0.86, 0.09), man)
		_cast._folk[man] = 0.0
		_moves.append(func(t: float) -> void: man.rotation = Vector3(0, sin(t * 1.4 + i) * 0.9, sin(t * 4.0 + i * 2.0) * 0.16))
	_button(Vector3(0.8, 2.6, -3.6))
	_button(Vector3(6.3, 0, 0.4))
	_button(Vector3(-2.4, 0.9, -1.4))


## Sand, Seegras und Fische. Die Blasensäulen tragen einen hinauf.
func _fill_aquarium() -> void:
	_lamp(Vector3(0, 4.5, 0), Color("5cc8ff"), 6.0, 12.0)
	_block(Vector3(2.2, 0.9, 1.7), Vector3(1.6, 0.9, -1.0), Color("e07a7a"), 6, Vector3(0, 0.2, 0))
	_block(Vector3(2.0, 1.8, 1.7), Vector3(3.4, 1.8, -2.2), Color("d86a8a"), 6, Vector3(0, -0.15, 0))
	_block(Vector3(2.2, 2.7, 1.4), Vector3(1.2, 2.7, -3.1), Color("b85a9a"), 6)
	for i in 9:
		var twig := Shapes.add(self, Shapes.tube(0.05, 0.13, 0.7 + (i % 3) * 0.25), Stoff.paint([Color("f0906a"), Color("f0b0c0"), Color("c87ad0")][i % 3], "stein", 0.6), Vector3(4.2 + (i % 5) * 0.36, 0.35 + (1.8 if i > 6 else 0.0), -1.2 - (i % 4) * 0.35))
		twig.rotation = Vector3(sin(i * 2.0) * 0.3, 0, cos(i * 3.0) * 0.4)
	for i in 7:
		var weed := Node3D.new()
		weed.position = Vector3([-2.6, -1.9, -0.6, 5.9, 6.3, -3.2, 5.3][i], 0, [-2.9, -3.2, -3.4, -0.4, 0.3, 0.8, 0.2][i])
		add_child(weed)
		for k in 4:
			Shapes.add(weed, Shapes.ball(0.3), Stoff.paint(Color("3f9a6a") if i % 2 else Color("7fb84a"), "papier", 0.6), Vector3(sin(k * 1.8) * 0.12, 0.3 + k * 0.45, 0)).scale = Vector3(0.45, 1.1, 0.2)
		_moves.append(func(t: float) -> void: weed.rotation = Vector3(sin(t * 0.9 + i) * 0.12, i * 0.8, sin(t * 1.2 + i * 1.7) * 0.16))
	_bubbles = [Vector3(-0.9, 0, 0.8), Vector3(4.8, 0, 0.9)]
	for spot in _bubbles:
		Shapes.add(self, Shapes.ring(0.5, 0.85), Stoff.paint(Color("8a7a6a"), "stein", 0.8), spot + Vector3.UP * 0.02).scale.y = 0.5
		Sparkle.steady(self, spot + Vector3.UP * 0.2, {"mask": "ring", "color": Color(1.0, 1.4, 1.7, 0.95), "amount": 46, "life": 2.4, "size": 0.42, "speed": 2.0, "spread": 7.0, "area": Vector3(0.4, 0.05, 0.4), "drift": 0.4, "fade_in": 0.1})
	# Schatztruhe mit Goldmünzen. Der Deckel klappert.
	_block(Vector3(1.7, 0.75, 1.0), Vector3(3.0, 0.75, 2.7), Color("8a5230"), 0, Vector3(0, -0.3, 0))
	var lid := Node3D.new()
	lid.position = Vector3(3.14, 0.8, 2.24)
	lid.rotation.y = -0.3
	add_child(lid)
	Shapes.add(lid, Shapes.round_box(Vector3(1.75, 0.3, 1.05), 0.14), Stoff.paint(Color("9a6238"), "holz", 0.8), Vector3(0, 0.15, 0.5))
	Shapes.add(lid, Shapes.ball(0.12), Stoff.paint(Color("ffc93c"), "metall", 0.5, 0.4, 0.8), Vector3(0, 0.1, 1.04))
	_moves.append(func(t: float) -> void: lid.rotation.x = -0.35 - maxf(sin(t * 1.3), 0.0) * 0.5)
	for i in 5:
		var fish := Node3D.new()
		add_child(fish)
		var skin := Shapes.paint([Color("ff8a2a"), Color("ffd34a"), Color("5cb0f0"), Color("f0607a"), Color("9ad84a")][i], 0.3, 0.35)
		Shapes.add(fish, Shapes.ball(0.28), skin, Vector3.ZERO).scale = Vector3(0.5, 0.85, 1.2)
		var tail := Shapes.add(fish, Shapes.ball(0.2), skin, Vector3(0, 0, -0.44))
		tail.scale = Vector3(0.15, 1.1, 0.8)
		for side: float in [-1.0, 1.0]:
			Shapes.add(fish, Shapes.ball(0.05), Shapes.paint(Color("150b09")), Vector3(side * 0.12, 0.07, 0.2))
		_moves.append(func(t: float) -> void:
			var turn := t * (0.35 + i * 0.06) + i * 1.5
			fish.position = Vector3(sin(turn) * (3.2 + i * 0.4) + 0.6, 2.4 + i * 0.36 + sin(t * 0.8 + i) * 0.25, cos(turn) * 2.2 - 0.8)
			fish.rotation.y = turn + PI / 2.0
			tail.rotation.y = sin(t * 9.0 + i) * 0.5)
	_write("Bitte nicht an\ndie Scheibe klopfen", Vector3(-0.8, 3.3, -4.2), 0.3, Color("d8f0ff"))
	_button(Vector3(1.0, 2.7, -3.1))
	_button(Vector3(3.0, 0.8, 2.75))
	_button(Vector3(5.9, 0, -2.0))


func _gear(home: Node3D, radius: float, teeth: int, tone: Color, thick := 0.3) -> Node3D:
	var wheel := Node3D.new()
	home.add_child(wheel)
	var skin := Stoff.paint(tone, "metall", 1.2, 0.5, 0.75)
	Shapes.add(wheel, Shapes.tube(radius * 0.88, radius * 0.88, thick), skin, Vector3.ZERO)
	Shapes.add(wheel, Shapes.ring(radius * 0.5, radius * 0.66), Stoff.paint(tone.darkened(0.3), "metall", 1.0, 0.5, 0.7), Vector3(0, thick / 2.0, 0)).scale.y = 0.4
	Shapes.add(wheel, Shapes.tube(radius * 0.16, radius * 0.2, thick * 1.5), Stoff.paint(Color("c23b2a"), "metall", 0.6, 0.4, 0.5), Vector3.ZERO)
	for i in teeth:
		var turn := i * TAU / teeth
		Shapes.add(wheel, Shapes.round_box(Vector3(radius * 2.6 / teeth, thick * 0.96, radius * 0.26), 0.04), skin, Vector3(sin(turn), 0, cos(turn)) * radius * 0.94).rotation.y = turn
	return wheel


## Zahnräder drehen sich, das Pendel schwingt. Wer ruft, weckt den Kuckuck.
func _fill_clockwork() -> void:
	for spec: Array in [[Vector3(-0.4, 3.0, -4.0), 1.5, 14, 0.5, "d8a95a"], [Vector3(2.3, 3.5, -4.0), 1.15, 11, -0.64, "b4c6d0"], [Vector3(5.2, 2.9, -4.0), 1.5, 14, 0.5, "c98a4a"]]:
		var frame := Node3D.new()
		frame.position = spec[0]
		frame.rotation.x = PI / 2.0
		add_child(frame)
		var wheel := _gear(frame, spec[1], spec[2], Color(spec[4]))
		_moves.append(func(t: float) -> void: wheel.rotation.y = floorf(t * 2.0) * 0.12 * signf(spec[3]) / spec[1] + smoothstep(0.0, 0.2, fmod(t * 2.0, 1.0)) * 0.12 * signf(spec[3]) / spec[1])
	for spec: Array in [[Vector3(0.2, 0.85, -1.4), 1.35, 13, "c98a4a", 1.0], [Vector3(2.9, 1.7, -2.0), 1.35, 13, "d8a95a", -1.0], [Vector3(5.2, 2.55, -1.2), 1.35, 13, "b4c6d0", 1.0]]:
		var at: Vector3 = spec[0]
		_pillar(Vector3(at.x, 0, at.z), 1.25, at.y)
		var hub := Node3D.new()
		hub.position = at - Vector3.UP * 0.16
		add_child(hub)
		var wheel := _gear(hub, spec[1], spec[2], Color(spec[3]), 0.32)
		Shapes.add(self, Shapes.tube(0.3, 0.42, at.y - 0.3), Stoff.paint(Color("6e4a30"), "metall", 0.8, 0.6, 0.6), Vector3(at.x, (at.y - 0.3) / 2.0, at.z))
		_moves.append(func(t: float) -> void: wheel.rotation.y = t * 0.35 * spec[4])
	var swing := Node3D.new()
	swing.position = Vector3(-2.7, 4.3, -3.4)
	add_child(swing)
	var gold := Stoff.paint(Color("ffc93c"), "metall", 0.6, 0.35, 0.85)
	Shapes.add(swing, Shapes.tube(0.04, 0.04, 2.6), gold, Vector3(0, -1.3, 0))
	Shapes.add(swing, Shapes.tube(0.5, 0.5, 0.12), gold, Vector3(0, -2.6, 0)).rotation.x = PI / 2.0
	_moves.append(func(t: float) -> void: swing.rotation.z = sin(t * PI) * 0.28)
	# Das Türchen des Kuckucks
	Shapes.add(self, Shapes.round_box(Vector3(1.2, 1.2, 0.2), 0.1), Stoff.paint(Color("5a3a24"), "holz", 0.8), Vector3(2.4, 1.6, -4.05))
	_bird = Node3D.new()
	_bird.position = Vector3(2.4, 1.6, -4.6)
	add_child(_bird)
	Shapes.add(_bird, Shapes.ball(0.34), Stoff.paint(Color("5cb0f0"), "papier", 0.6), Vector3.ZERO)
	Shapes.add(_bird, Shapes.tube(0.0, 0.1, 0.3), Shapes.paint(Color("ffb03a")), Vector3(0, 0, 0.42)).rotation.x = PI / 2.0
	for side: float in [-1.0, 1.0]:
		Shapes.add(_bird, Shapes.ball(0.06), Shapes.paint(Color("150b09")), Vector3(side * 0.13, 0.12, 0.28))
	_write("Zu spät? Nie.", Vector3(-0.6, 0.9, -4.05), 0.3, Color("ffdf9a"))
	_toy(Plaything.What.TOP, Vector3(1.6, 0, 2.2), 1)
	_toy(Plaything.What.COIN, Vector3(-1.4, 0, 2.8), 1)
	_cast._mouse(Vector3(3.6, 0, 1.4), null, "a5a0a8", 0.9, "3f6a8c").rotation.y = -0.5
	_button(Vector3(5.2, 2.55, -1.2))
	_button(Vector3(0.2, 0.85, -1.4))
	_button(Vector3(6.2, 0, 3.2))


## Eine leere Dose, innen voller Sterne. Auf dem Mond springt man höher und fällt langsamer.
func _fill_space() -> void:
	_floaty = true
	var star := Shapes.paint(Color("fff4d0"), 0.4, 2.6)
	for i in 60:
		var side := i % 5
		var at := Vector3(sin(i * 12.9) * 6.8, 0.6 + absf(sin(i * 7.3)) * 3.6, -4.24) if side < 3 else Vector3(6.94 * (1.0 if side == 3 else -1.0), 0.6 + absf(sin(i * 5.1)) * 3.6, sin(i * 3.7) * 4.0)
		var dot := Shapes.add(self, Shapes.ball(0.03 + (i % 4) * 0.013), star, at)
		_moves.append(func(t: float) -> void: dot.scale = Vector3.ONE * (0.7 + 0.5 * sin(t * 2.0 + i)))
	for crater: Vector4 in [Vector4(-1.2, 0, 1.6, 0.9), Vector4(2.6, 0, 2.6, 0.6), Vector4(5.4, 0, 0.9, 0.75), Vector4(0.8, 0, -0.4, 0.45)]:
		Shapes.add(self, Shapes.ring(crater.w * 0.72, crater.w), Stoff.paint(Color("8f919c"), "stein", 1.0), Vector3(crater.x, 0, crater.z)).scale.y = 0.45
	# Planeten, auf denen man stehen kann
	for world: Array in [[Vector3(0.0, 1.5, -2.6), 0.95, "e08a4a"], [Vector3(2.9, 2.8, -2.9), 0.85, "5cb0c8"]]:
		var at: Vector3 = world[0]
		var ball := Shapes.add(self, Shapes.ball(world[1]), Stoff.paint(Color(world[2]), "eis", 1.6), Vector3(at.x, at.y - world[1], at.z))
		_moves.append(func(t: float) -> void: ball.rotation.y = t * 0.3)
		_pillar(Vector3(at.x, 0, at.z), 0.7, at.y - 0.03)
	var ring := Shapes.add(self, Shapes.ring(1.05, 1.5), Stoff.paint(Color("e8c88a"), "papier", 0.8), Vector3(2.9, 1.95, -2.9))
	ring.scale.y = 0.08
	ring.rotation = Vector3(0.3, 0, 0.25)
	Shapes.add(self, Shapes.ball(1.1), Shapes.paint(Color("4b8fc8"), 0.6, 0.5), Vector3(5.6, 3.4, -4.4))
	# Rakete aus einer Tomatendose, die Astronautin winkt.
	var red := Stoff.paint(Color("d23a2c"), "metall", 0.8, 0.5, 0.4)
	Shapes.add(self, Shapes.tube(0.7, 0.7, 1.9), Stoff.paint(Color("c8d4dc"), "metall", 1.0, 0.5, 0.6), Vector3(5.5, 1.3, -2.5))
	Shapes.add(self, Shapes.tube(0.0, 0.76, 1.1), red, Vector3(5.5, 2.8, -2.5))
	Shapes.add(self, Shapes.tube(0.74, 0.74, 0.7), red, Vector3(5.5, 1.3, -2.5))
	for i in 3:
		Shapes.add(self, Shapes.box(Vector3(0.1, 0.9, 0.7)), red, Vector3(5.5 + sin(i * TAU / 3.0) * 0.8, 0.45, -2.5 + cos(i * TAU / 3.0) * 0.8)).rotation.y = i * TAU / 3.0
	_pillar(Vector3(5.5, 0, -2.5), 0.8, 4.0)
	var pilot := _cast._mouse(Vector3(3.9, 0, 0.6), null, "c0b0a0", 1.0, "f4f0e6")
	_cast._ball(0.5, _cast._clear("d8f0ff", 0.25), Vector3(0, 1.05, 0.03), pilot)
	_moves.append(func(t: float) -> void: pilot.rotation.z = sin(t * 2.0) * 0.1)
	Shapes.add(self, Shapes.tube(0.03, 0.03, 1.6), Stoff.paint(Color("c8d4dc"), "metall", 0.6, 0.5, 0.7), Vector3(-1.9, 0.8, 2.9))
	Shapes.add(self, Shapes.box(Vector3(0.9, 0.55, 0.03)), Stoff.paint(Color("ffc22e"), "kaese", 0.8), Vector3(-1.45, 1.3, 2.9))
	_write("Der Mond ist doch aus Käse.", Vector3(-0.6, 3.7, -4.18), 0.27, Color("ffe6b0"))
	_button(Vector3(2.9, 2.8, -2.9))
	_button(Vector3(-1.2, 0, 1.6))
	_button(Vector3(6.3, 0, 2.4))


## Kino. Der Film beginnt richtig, wenn beide auf ihren Plätzen sitzen.
func _fill_cinema() -> void:
	Shapes.add(self, Shapes.round_box(Vector3(6.4, 3.0, 0.16), 0.06), Stoff.paint(Color("2a1414"), "holz", 1.0), Vector3(1.0, 2.6, -4.06))
	Shapes.add(self, Shapes.box(Vector3(5.9, 2.55, 0.05)), Shapes.paint(Color("e8dcc0"), 0.9, 0.75), Vector3(1.0, 2.6, -3.96))
	_film = Node3D.new()
	_film.position = Vector3(1.0, 1.5, -3.92)
	add_child(_film)
	var ink := Shapes.paint(Color("2a1a18"), 1.0)
	Shapes.add(_film, Shapes.box(Vector3(5.8, 0.06, 0.02)), ink, Vector3(0, 0.1, 0))
	# Schattenspiel: Die Katze jagt die Maus. Manchmal ist es umgekehrt.
	var cat := Node3D.new()
	_film.add_child(cat)
	Shapes.add(cat, Shapes.ball(0.42), ink, Vector3(0, 0.5, 0)).scale = Vector3(1.4, 0.7, 0.05)
	Shapes.add(cat, Shapes.ball(0.28), ink, Vector3(0.6, 0.85, 0)).scale.z = 0.05
	for x: float in [0.46, 0.74]:
		Shapes.add(cat, Shapes.tube(0.0, 0.1, 0.24), ink, Vector3(x, 1.12, 0)).scale.z = 0.1
	Shapes.add(cat, Shapes.tube(0.05, 0.05, 0.8), ink, Vector3(-0.75, 0.85, 0)).rotation.z = 0.6
	var mouse := Node3D.new()
	_film.add_child(mouse)
	Shapes.add(mouse, Shapes.ball(0.18), ink, Vector3(0, 0.27, 0)).scale = Vector3(1.4, 0.8, 0.05)
	Shapes.add(mouse, Shapes.ball(0.1), ink, Vector3(0.1, 0.46, 0)).scale.z = 0.05
	_moves.append(func(t: float) -> void:
		var side := 1.0 if fmod(t, 16.0) < 8.0 else -1.0
		var along := (fmod(t, 8.0) / 8.0 * 5.6 - 2.8) * side
		cat.position = Vector3(clampf(along - 0.9, -2.0, 2.0), absf(sin(t * 7.0)) * 0.16, 0)
		mouse.position = Vector3(clampf(along + 0.9, -2.7, 2.7), absf(sin(t * 10.0)) * 0.12, 0)
		cat.scale.x = side
		mouse.scale.x = side)
	var beam := _lamp(Vector3(1.0, 2.6, -2.6), Color("fff0c8"), 3.4, 7.0)
	_moves.append(func(t: float) -> void: beam.light_energy = 3.2 + sin(t * 31.0) * 0.4 + sin(t * 47.0) * 0.3)
	for side: float in [-1.0, 1.0]:
		var drape := Shapes.add(self, Prop._curtain_mesh(Vector2(1.5, 4.0)), Stoff.paint(Color("a8202c"), "leinen", 0.8), Vector3(1.0 + side * 3.9, 2.2, -3.8))
		drape.rotation.y = 0.0
	var velvet := Color("b0303a")
	var rows := [Vector3(-1.4, 0, 0.0), Vector3(0.2, 0, 0.0), Vector3(1.8, 0, 0.0), Vector3(3.4, 0, 0.0), Vector3(0.2, 0, 2.2), Vector3(1.8, 0, 2.2)]
	for i in rows.size():
		_block(Vector3(1.15, 0.45, 0.95), rows[i] + Vector3.UP * 0.45, velvet, 7)
		Shapes.add(self, Shapes.round_box(Vector3(1.15, 0.6, 0.2), 0.09), Stoff.paint(velvet, "leinen", 0.7), rows[i] + Vector3(0, 0.6, 0.5))
	seats = [rows[4] + Vector3.UP * 0.45, rows[5] + Vector3.UP * 0.45]
	for seat in seats:
		_write("frei", seat + Vector3(0, 0.2, 0.62), 0.24, Color("ffdf9a"))
	for i in 4:
		_cast._mouse(rows[i] + Vector3(0, 0.45, -0.1), null, ["91a6b2", "b08a6a", "c0b0a0", "8a7466"][i], 0.85, ["", "c23b2a", "ffcf45", "3f6a8c"][i]).rotation.y = PI
	# Popcorneimer
	Shapes.add(self, Hideout._open_tube(1.0, 0.78, 1.5), Stoff.paint(Color("e8e0d0"), "papier", 0.9), Vector3(5.6, 0.75, 1.4))
	for i in 10:
		Shapes.add(self, Shapes.box(Vector3(0.26, 1.46, 0.03)), Stoff.paint(Color("c22a24"), "papier", 0.9), Vector3(5.6 + sin(i * TAU / 10.0) * 0.92, 0.75, 1.4 + cos(i * TAU / 10.0) * 0.92)).rotation = Vector3(0.14, i * TAU / 10.0, 0)
	for i in 14:
		Shapes.add(self, Shapes.ball(0.24), Stoff.paint(Color("f8e8b8"), "zucker", 0.8), Vector3(5.6 + sin(i * 2.4) * (i % 4) * 0.24, 1.42 + (i % 3) * 0.07, 1.4 + cos(i * 2.4) * (i % 4) * 0.24))
	_pillar(Vector3(5.6, 0, 1.4), 0.95, 1.55)
	_block(Vector3(1.2, 0.8, 1.2), Vector3(5.4, 0.8, -0.6), Color("8f5543"), 0)
	_write("»Miau, sagte die Maus«", Vector3(1.0, 3.6, -3.9), 0.26, Color("4a1420"))
	_button(Vector3(5.6, 1.6, 1.4))
	for side: float in [-1.0, 1.0]:
		_hidden_button(Vector3(1.0 + side * 1.1, 0, -2.3))


## Tanzfläche aus Eis. Leuchten alle Felder, gibt es eine Zugabe.
func _fill_disco() -> void:
	for x in 5:
		for z in 3:
			var tile := Shapes.add(self, Shapes.round_box(Vector3(1.42, 0.06, 1.42), 0.03), Stoff.paint(Color("8fc4e0"), "eis", 1.0, 0.4), Vector3(-1.6 + x * 1.5, 0.03, -0.9 + z * 1.5))
			_tiles.append(tile)
			_tile_on.append(false)
	var ball := Node3D.new()
	ball.position = Vector3(1.4, 4.4, -0.6)
	add_child(ball)
	Shapes.add(ball, Shapes.ball(0.62), Stoff.paint(Color("dfe8f0"), "metall", 0.4, 0.2, 1.0), Vector3.ZERO)
	for i in 40:
		var up := 1.0 - 2.0 * (i + 0.5) / 40.0
		var wide := sqrt(1.0 - up * up)
		var chip := Shapes.add(ball, Shapes.box(Vector3(0.13, 0.13, 0.03)), Shapes.paint(Color("f4fbff"), 0.05, 0.8 if i % 5 else 2.6), Vector3(sin(i * 2.4) * wide, up, cos(i * 2.4) * wide) * 0.62)
		chip.look_at_from_position(chip.position, chip.position * 2.0, Vector3(0.1, 1, 0.2))
	Shapes.add(self, Shapes.tube(0.02, 0.02, 1.4), Stoff.paint(Color("b4c6d0"), "metall"), Vector3(1.4, 5.6, -0.6))
	for i in 3:
		var beam := _lamp(Vector3(0, 2.2, 0), [Color("ff5a8a"), Color("5affd0"), Color("ffd04a")][i], 5.0, 5.5)
		_moves.append(func(t: float) -> void: beam.position = Vector3(1.4 + sin(t * 1.3 + i * TAU / 3.0) * 3.4, 2.0, cos(t * 1.3 + i * TAU / 3.0) * 2.0))
	_moves.append(func(t: float) -> void: ball.rotation.y = t * 0.7)
	# Das Pult mit der DJane und Schallplatten
	_block(Vector3(3.4, 1.0, 1.1), Vector3(1.4, 1.0, -3.4), Color("3f5a8c"), 4)
	for side: float in [-1.0, 1.0]:
		var record := Shapes.add(self, Shapes.tube(0.42, 0.42, 0.05), Stoff.paint(Color("16141c"), "keramik", 0.6, 0.3), Vector3(1.4 + side * 1.0, 1.05, -3.35))
		Shapes.add(record, Shapes.tube(0.14, 0.14, 0.06), Shapes.paint(Color("f0607a") if side < 0.0 else Color("ffd04a"), 0.5, 0.4), Vector3(0.02, 0.005, 0))
		_moves.append(func(t: float) -> void: record.rotation.y = t * 3.0)
		_block(Vector3(1.1, 2.3, 1.0), Vector3(1.4 + side * 3.3, 2.3, -3.5), Color("26334e"), 4)
		for y: float in [0.7, 1.6]:
			var cone := Shapes.add(self, Shapes.tube(0.36, 0.14, 0.12), Stoff.paint(Color("8fa8c8"), "metall", 0.6), Vector3(1.4 + side * 3.3, y, -2.96))
			cone.rotation.x = PI / 2.0
			_moves.append(func(t: float) -> void: cone.scale = Vector3.ONE * (1.0 + maxf(sin(t * 12.0), 0.0) * 0.14))
	_cast.voice = "quak"
	var lead := _cast._penguin(Vector3(1.4, 0.55, -3.95), null, "ffcf45", 0.95)
	_moves.append(func(t: float) -> void: lead.rotation = Vector3(maxf(sin(t * 6.0), 0.0) * 0.2, sin(t * 1.5) * 0.4, 0))
	for i in 4:
		var guest := _cast._penguin([Vector3(-3.3, 0, 1.2), Vector3(6.2, 0, 1.0), Vector3(5.9, 0, 3.0), Vector3(-1.6, 0, 3.6)][i], null, ["d23a2c", "5fae6e", "b46ad0", "e8813a"][i], 0.85)
		_moves.append(func(t: float) -> void:
			guest.rotation = Vector3(0, sin(t * 3.0 + i) * 0.7, sin(t * 6.0 + i * PI) * 0.22)
			_cast._folk[guest] = absf(sin(t * 6.0 + i)) * 0.22)
	Efx.steady(self, "noten", Vector3(1.4, 2.2, -3.0), 0.8)
	_block(Vector3(1.1, 1.0, 1.0), Vector3(6.2, 1.0, -1.6), Color("6f9cc8"), 10)
	_write("Alle Felder an!", Vector3(-1.9, 2.9, -4.05), 0.42, Color("ffd0e8"))
	_button(Vector3(6.2, 1.0, -1.6))
	for side: float in [-1.0, 1.0]:
		_hidden_button(Vector3(1.4 + side * 1.5, 0.05, 0.6))


func _dance_on(p: Player, at: Vector3) -> void:
	if at.y > 0.5 or not p.is_on_floor():
		return
	for i in _tiles.size():
		var way := at - _tiles[i].position
		if _tile_on[i] or absf(way.x) > 0.72 or absf(way.z) > 0.72:
			continue
		_tile_on[i] = true
		tiles_lit += 1
		_tiles[i].material_override = Shapes.paint([Color("ff6a9a"), Color("5ae0ff"), Color("ffd84a"), Color("8af07a"), Color("c88aff")][(i * 2) % 5], 0.3, 0.9)
		Sfx.tune("ton%d" % (i % 5 + 1), -9.0)
		if tiles_lit == _tiles.size():
			_reward(Vector3(1.4, 1.0, 0.6))


## Ein Garten, den jemand in einem alten Krug vergessen hat.
func _fill_garden() -> void:
	_lamp(Vector3(3.0, 5.0, 1.0), Color("fff0b8"), 6.0, 12.0)
	var sun := Shapes.add(self, Shapes.ball(0.8), Shapes.paint(Color("ffd84a"), 0.6, 2.2), Vector3(4.6, 4.2, -4.0))
	for i in 10:
		Shapes.add(sun, Shapes.tube(0.0, 0.12, 0.5), Shapes.paint(Color("ffc22e"), 0.6, 1.6), Vector3(sin(i * TAU / 10.0), cos(i * TAU / 10.0), 0) * 1.15).rotation.z = -i * TAU / 10.0
	_moves.append(func(t: float) -> void: sun.rotation.z = t * 0.2)
	_block(Vector3(2.0, 0.9, 1.8), Vector3(-0.9, 0.9, -2.6), Color("8a6a4a"), 6, Vector3(0, 0.2, 0))
	_block(Vector3(2.0, 1.8, 1.8), Vector3(1.0, 1.8, -3.0), Color("9a7a5a"), 6, Vector3(0, -0.1, 0))
	_block(Vector3(2.4, 2.7, 1.8), Vector3(3.3, 2.7, -2.8), Color("7a5a3e"), 6)
	for at: Vector3 in [Vector3(-0.9, 0.9, -2.6), Vector3(1.0, 1.8, -3.0), Vector3(3.3, 2.7, -2.8)]:
		Shapes.add(self, Shapes.ball(1.0), Stoff.paint(Color("6fae4a"), "fell", 1.0, 1.3), at + Vector3(0, -0.14, 0)).scale = Vector3(1.05, 0.16, 0.92)
	_bounce(Vector3(0.6, 0, 0.8), Pudding.Look.MUSHROOM, Color("d8303a"))
	_bounce(Vector3(4.4, 0, 0.2), Pudding.Look.MUSHROOM, Color("e8a03a"))
	for i in 7:
		_toy(Plaything.What.FLOWER, [Vector3(-2.4, 0, 2.6), Vector3(-1.2, 0, 3.3), Vector3(2.3, 0, 2.7), Vector3(3.4, 0, 3.4), Vector3(5.9, 0, 2.0), Vector3(2.2, 0, -0.9), Vector3(-3.0, 0, 0.6)][i], i)
	for i in 26:
		var blade := Shapes.add(self, Shapes.tube(0.0, 0.05, 0.5 + (i % 3) * 0.2), Stoff.paint(Color("5fae4a") if i % 2 else Color("8fc85a"), "papier", 0.5), Vector3(sin(i * 5.3) * 6.2, 0.25, cos(i * 3.1) * 3.6))
		blade.rotation.z = sin(i * 2.0) * 0.3
		_moves.append(func(t: float) -> void: blade.rotation.x = sin(t * 1.4 + i) * 0.14)
	for i in 3:
		var fly := Node3D.new()
		add_child(fly)
		var wings: Array[Node3D] = []
		for side: float in [-1.0, 1.0]:
			var wing := Node3D.new()
			fly.add_child(wing)
			Shapes.add(wing, Shapes.ball(0.17), Shapes.paint([Color("f0a03a"), Color("5cb0f0"), Color("f0607a")][i], 0.5, 0.4), Vector3(side * 0.15, 0, 0)).scale = Vector3(1, 0.08, 1.25)
			wings.append(wing)
		_moves.append(func(t: float) -> void:
			fly.position = Vector3(sin(t * 0.5 + i * 2.0) * 4.0 + 1.0, 1.7 + sin(t * 1.3 + i) * 0.6, cos(t * 0.7 + i * 2.0) * 2.4)
			fly.rotation.y = t * 0.5 + i * 2.0 + PI / 2.0
			wings[0].rotation.z = sin(t * 14.0) * 0.9
			wings[1].rotation.z = -sin(t * 14.0) * 0.9)
	var snail := _cast._node(Vector3(5.6, 0, -1.4))
	_cast._ball(0.4, _cast._skin("c98a5a", "holz"), Vector3(0, 0.45, 0), snail, Vector3(1, 1, 0.55))
	_cast._ball(0.22, _cast._skin("e8c8a0"), Vector3(0.3, 0.13, 0), snail, Vector3(2.6, 0.6, 0.9))
	for side: float in [-1.0, 1.0]:
		_cast._tube(0.02, 0.02, 0.32, _cast._skin("e8c8a0"), Vector3(0.78, 0.36, side * 0.08), snail)
		_cast._ball(0.05, _cast._glow("150b09", 0.02), Vector3(0.78, 0.54, side * 0.08), snail)
	_cast._folk[snail] = 0.0
	_moves.append(func(t: float) -> void:
		snail.position.x = 5.2 + sin(t * 0.15) * 0.8
		snail.rotation.y = 0.0 if cos(t * 0.15) > 0.0 else PI)
	_write("Bitte gießen.\n(Mai)", Vector3(-1.0, 3.0, -4.2), 0.32, Color("33566c"))
	_button(Vector3(3.3, 2.75, -2.8))
	_button(Vector3(-0.9, 0.95, -2.6))
	_button(Vector3(6.2, 0, 0.6))


## Hier entstehen Funke und Eiswürfel. Wer in die Farbe tritt, hinterlässt bunte Tapser.
func _fill_studio() -> void:
	_picture(Vector3(-2.2, 3.1, -4.02), "Nr. 1\nPfanne\n(schwer)")
	_picture(Vector3(-0.7, 3.1, -4.02), "Nr. 2\nTee\n(nass)")
	# Die Staffelei mit dem fertigen Bild
	var wood := Stoff.paint(Color("b98a5c"), "holz", 0.8)
	for x: float in [-0.7, 0.7]:
		Shapes.add(self, Shapes.tube(0.06, 0.07, 3.4), wood, Vector3(2.4 + x, 1.65, -3.3)).rotation.z = x * -0.14
	Shapes.add(self, Shapes.round_box(Vector3(2.5, 1.9, 0.1), 0.03), Stoff.paint(Color("f0e8d4"), "leinen", 0.9), Vector3(2.4, 2.2, -3.15))
	for part: Array in [[Shapes.ball(0.34), "ff8a2a", Vector3(1.9, 2.0, -3.08), Vector3(0.9, 1.0, 0.1)], [Shapes.tube(0.0, 0.28, 0.6), "ff8a2a", Vector3(1.9, 2.42, -3.08), Vector3(1, 1, 0.1)], [Shapes.round_box(Vector3(0.62, 0.62, 0.05), 0.02), "7fd0f4", Vector3(2.9, 1.98, -3.08), Vector3.ONE]]:
		Shapes.add(self, part[0], Shapes.paint(Color(part[1]), 0.9, 0.25), part[2]).scale = part[3]
	for x: float in [1.8, 2.0, 2.8, 3.0]:
		Shapes.add(self, Shapes.ball(0.04), Shapes.paint(Color("2a1410")), Vector3(x, 2.02, -3.03))
	_write("Die beiden!", Vector3(2.4, 2.9, -3.08), 0.24, Color("7a3f10"))
	_border(Vector3(2.4, 4, 0.8), Vector3(2.4, 4, -3.4))
	var artist := _cast._mouse(Vector3(3.9, 0, -2.0), null, "c0b0a0", 1.0, "3f7ea8")
	artist.rotation.y = -2.4
	_cast._tube(0.32, 0.36, 0.1, _cast._skin("c23b2a", "leinen"), Vector3(0.05, 1.3, 0), artist).rotation.z = -0.2
	var brush := _cast._tube(0.03, 0.03, 0.9, _cast._skin("d9b483", "holz"), Vector3(0.3, 0.75, 0.55), artist)
	brush.rotation.x = 1.2
	_moves.append(func(t: float) -> void: brush.rotation.z = sin(t * 5.0) * 0.4)
	# Farbpfützen und Tuben
	_paints = [[Vector3(-1.4, 0, 1.6), Color("e8404a")], [Vector3(0.9, 0, 2.6), Color("4b9fe0")], [Vector3(2.6, 0, 0.6), Color("ffcf3a")], [Vector3(5.6, 0, 2.6), Color("6fc05a")]]
	for paint: Array in _paints:
		var blob := Shapes.add(self, Dressing._quad(2.2), Dressing._cutout("spritzer", paint[1]), paint[0] + Vector3.UP * 0.02)
		blob.rotation = Vector3(-PI / 2.0, paint[0].x, 0)
		Shapes.add(self, Shapes.tube(0.62, 0.62, 0.02), Shapes.paint(paint[1], 0.08), paint[0] + Vector3.UP * 0.015)
	for tube: Array in [[Vector3(5.3, 0.9, 0.7), "4b9fe0"], [Vector3(5.6, 1.8, -0.9), "e8404a"], [Vector3(5.6, 2.7, -2.7), "ffcf3a"]]:
		var top: Vector3 = tube[0]
		_block(Vector3(1.7, top.y, 1.4), top, Color(tube[1]), 4)
		Shapes.add(self, Shapes.tube(0.2, 0.2, 0.3), Stoff.paint(Color("f4f0e6"), "keramik", 0.6, 0.5), top + Vector3(-1.0, -0.4, 0)).rotation.z = PI / 2.0
	for i in 4:
		var pen := Shapes.add(self, Shapes.tube(0.11, 0.11, 2.4), Stoff.paint([Color("e8813a"), Color("5fae6e"), Color("b46ad0"), Color("c23b2a")][i], "holz", 0.8), Vector3(-2.4 + i * 0.3, 0.12, 3.6))
		pen.rotation = Vector3(0, 0.2 * i, PI / 2.0)
	_write("Achtung, frisch gestrichen", Vector3(-1.4, 2.0, -4.05), 0.24, Color("a8402c"))
	_button(Vector3(5.6, 2.7, -2.7))
	_button(Vector3(-0.8, 0, -3.3))
	_button(Vector3(5.9, 0, 3.6))


func _print_colors(p: Player, at: Vector3) -> void:
	if at.y > 0.3 or not p.is_on_floor():
		return
	for paint: Array in _paints:
		if Vector2(at.x - paint[0].x, at.z - paint[0].z).length() < 0.7:
			if _dipped.get(p, Color.BLACK) != paint[1]:
				Sfx.play("platsch", -16.0)
			_dipped[p] = paint[1]
			_last_print[p] = at
			return
	if not _dipped.has(p) or at.distance_to(_last_print[p]) < 0.55:
		return
	_last_print[p] = at
	var mark := Shapes.add(self, Dressing._quad(0.5), Dressing._cutout("tapser", Color(_dipped[p], 0.9)), Vector3(at.x, 0.025, at.z))
	mark.rotation = Vector3(-PI / 2.0, atan2(-p.facing.x, -p.facing.z), 0)
	mark.add_to_group("tapser")
	var all := get_tree().get_nodes_in_group("tapser")
	if all.size() > 70:
		all[0].queue_free()
