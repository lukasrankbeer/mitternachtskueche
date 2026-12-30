class_name FridgeScene
extends Diorama
## Szenen auf dem untersten Glasboden des Kühlschranks. Hier wohnen Pinguine aus Zuckerguss.

const SIZES := {
	"torte": Vector2(5.8, 9.0), "eislauf": Vector2(6.2, 3.0), "dorf": Vector2(6.8, 6.5), "reste": Vector2(5.0, 6.0), "sardinen": Vector2(4.4, 4.0),
	"paar": Vector2(3.8, 9.5), "iglu": Vector2(5.2, 5.0), "eier": Vector2(5.0, 4.5), "goetterspeise": Vector2(4.4, 9.0), "gondel": Vector2(8.6, 13.0),
	"obst": Vector2(5.6, 6.0), "milchsee": Vector2(5.8, 4.0), "burg": Vector2(5.4, 9.0),
}


func _tree(at: Vector3, size := 1.0) -> void:
	for i in 3:
		_tube(0.0, 0.95 - i * 0.22, 1.1, _skin("3f7a62", "papier"), at + Vector3(0, 0.75 + i * 0.6, 0) * size).scale = Vector3.ONE * size
		_tube(0.0, 0.55 - i * 0.13, 0.55, _skin("e8f2f8", "zucker"), at + Vector3(0, 1.08 + i * 0.6, 0) * size).scale = Vector3.ONE * size


func _snow(at: Vector3, wide: float, high := 0.25) -> void:
	_ball(1.0, _skin("e4f0f8", "zucker"), at, null, Vector3(wide, high, wide * 0.8))


## Geburtstagstorte. Ein Stück fehlt, und die Schlange davor ist lang.
func _torte() -> void:
	_tube(4.6, 4.6, 0.25, _skin("c8dce8", "keramik", 0.5), Vector3(0, 0.12, -0.8))
	_tube(3.8, 3.8, 2.4, _skin("f2d8c8", "zucker"), Vector3(0, 1.45, -0.8))
	_tube(3.9, 3.86, 0.4, _skin("f7b8c8", "zucker"), Vector3(0, 2.75, -0.8))
	_tube(2.4, 2.4, 1.8, _skin("f2e8dc", "zucker"), Vector3(0, 3.8, -0.8))
	_tube(2.5, 2.46, 0.35, _skin("f7b8c8", "zucker"), Vector3(0, 4.8, -0.8))
	for i in 12:
		_ball(0.34, _skin("fdf6ea", "zucker"), Vector3(sin(i * TAU / 12.0) * 3.5, 3.05, -0.8 + cos(i * TAU / 12.0) * 3.5))
	for i in 5:
		var at := Vector3(sin(i * TAU / 5.0) * 1.5, 4.95, -0.8 + cos(i * TAU / 5.0) * 1.5)
		_candle_on(at, 1.1, null, 0.13, ["6fc4f0", "f7b8c8", "ffe09a", "a8e0b0", "e0b8f0"][i])
	# Das fehlende Stück
	var cut := _box(Vector3(1.9, 2.2, 2.4), _skin("7a3c1c", "toast"), Vector3(1.4, 1.5, 2.0), null, 0.05)
	cut.rotation.y = 0.6
	var board := _node(Vector3(-3.6, 0, 3.4))
	board.rotation.y = 0.3
	_tube(0.08, 0.08, 1.8, _skin("d9b483", "holz"), Vector3(0, 0.9, 0), board)
	_box(Vector3(2.4, 1.1, 0.1), _skin("e6d6b4", "papier"), Vector3(0, 2.0, 0), board, 0.03)
	_say("Erst am\nSonntag!", Vector3(0, 2.0, 0.08), 0.34, "4a2418", board)
	for i in 5:
		var who := _penguin(Vector3(1.4 - i * 0.2 + (i % 2) * 0.3, 0, 4.2 + i * 0.05) + Vector3(i * 0.95, 0, 0), null, ["d23a2c", "ffcf45", "5fae6e", "e8813a", "b46ad0"][i], 0.9 if i < 4 else 0.6)
		who.rotation.y = -1.4
		_moves.append(func(t: float) -> void: who.rotation.z = sin(t * 2.4 + i) * 0.09)
	_mouse(Vector3(0.9, 5.0, 0.2), null, "91a6b2", 0.9, "d23a2c")
	_lamp(Vector3(0, 7.2, 2.0), "ffc890", 8.0, 13.0)


## Zugefrorene Suppe. Einer kann es, einer lernt es noch.
func _eislauf() -> void:
	_tube(5.8, 4.4, 1.0, _skin("b8ccd8", "keramik", 0.4), Vector3(0, 0.5, 0))
	_ring(5.5, 6.0, _skin("5d8fb5"), Vector3(0, 1.0, 0)).scale.y = 0.6
	_tube(5.4, 5.4, 0.1, _skin("a8dcf0", "eis", 0.3), Vector3(0, 0.98, 0))
	var team: Array[Node3D] = []
	for i in 4:
		team.append(_penguin(Vector3(0, 1.04, 0), null, ["d23a2c", "ffcf45", "5fae6e", "e8813a"][i], 1.0))
	var learner := _penguin(Vector3(1.0, 1.04, 0.6), null, "b46ad0", 0.8)
	_moves.append(func(t: float) -> void:
		for i in 4:
			var turn := t * (0.8 if i < 3 else 1.1) + i * 0.7
			var far := 4.1 if i < 3 else 2.4
			team[i].position.x = sin(turn) * far
			team[i].position.z = cos(turn) * far
			team[i].rotation = Vector3(0.12, turn + PI / 2.0, -0.2)
		team[3].rotation.y = t * 5.0
		var part := fmod(t * 0.3, 1.0)
		learner.rotation = Vector3(-1.4 * smoothstep(0.45, 0.55, part) * (1.0 - smoothstep(0.85, 0.95, part)), t * 0.2, sin(t * 9.0) * 0.15))
	for i in 5:
		_tree(Vector3(sin(i * 1.26 + 2.2) * 6.0, 0, cos(i * 1.26 + 2.2) * 5.2 - 0.6), 1.0 + (i % 2) * 0.3)
	Sparkle.steady(self, Vector3(0, 1.4, 0), {"mask": "glitzer", "color": Color(1.2, 1.7, 2.0, 0.8), "amount": 14, "life": 2.2, "size": 0.4, "area": Vector3(4.4, 0.2, 4.4), "fade_in": 0.4, "add": true})
	_lamp(Vector3(0, 5.5, 3.0), "c8ecff", 7.0, 14.0)


## Das Joghurtdorf: Aus Bechern werden Häuser, und aus jedem Schornstein raucht es.
func _dorf() -> void:
	_snow(Vector3(0, 0.0, 0), 6.6, 0.35)
	var homes := [[Vector3(-3.6, 0, -1.6), 1.0, "f2b8c0", "ERDBEER"], [Vector3(0.2, 0, -2.6), 1.25, "a8c8f0", "HEIDEL"], [Vector3(3.8, 0, -1.2), 0.95, "ffe09a", "VANILLE"]]
	for i in homes.size():
		var home := _node(homes[i][0])
		home.scale = Vector3.ONE * homes[i][1]
		home.rotation.y = -homes[i][0].x * 0.08
		_tube(1.7, 1.3, 3.0, _skin("eef2f4", "keramik", 0.7), Vector3(0, 1.5, 0), home)
		_tube(1.62, 1.44, 1.2, _skin(homes[i][2], "papier"), Vector3(0, 1.9, 0), home).scale = Vector3(1.03, 1, 1.03)
		_say(homes[i][3], Vector3(0, 2.05, 1.68), 0.42, "4a2438", home)
		_tube(0.0, 2.1, 1.5, _skin("e8f2f8", "zucker"), Vector3(0, 3.7, 0), home)
		_tube(0.24, 0.24, 1.0, _skin("a8604a", "stein"), Vector3(0.9, 4.0, 0), home)
		_steam(Vector3(0.9, 4.6, 0), 0.55, home)
		_box(Vector3(0.7, 1.1, 0.12), _skin("7a4228", "holz"), Vector3(0, 0.6, 1.42), home, 0.05)
		for side: float in [-1.0, 1.0]:
			_box(Vector3(0.45, 0.5, 0.1), _glow("ffd070", 2.4), Vector3(side * 0.82, 0.95, 1.18), home, 0.04).rotation.y = side * 0.6
	var man := Snowman.new()
	man.position = Vector3(2.2, 0.2, 2.6)
	man.scale = Vector3.ONE * 0.75
	add_child(man)
	_tree(Vector3(-5.4, 0, 0.8), 1.2)
	_tree(Vector3(5.8, 0, 1.2), 1.0)
	_tube(0.08, 0.1, 3.0, _skin("33424e", "metall"), Vector3(-1.6, 1.5, 1.6))
	_ball(0.34, _glow("ffe09a", 3.0), Vector3(-1.6, 3.2, 1.6))
	for i in 3:
		var child := _penguin(Vector3.ZERO, null, ["d23a2c", "ffcf45", "5fae6e"][i], 0.75)
		_moves.append(func(t: float) -> void:
			var turn := t * 0.7 + i * 0.5
			child.position.x = -1.6 + sin(turn) * 1.9
			child.position.z = 2.8 + cos(turn) * 1.2
			_folk[child] = 0.25 + absf(sin(t * 6.0 + i)) * 0.2
			child.rotation.y = turn + PI / 2.0)
	_lamp(Vector3(-1.0, 4.2, 3.6), "ffd08a", 7.0, 13.0)


## Reste von neulich. In einer Dose hat etwas zu leben begonnen.
func _reste() -> void:
	voice = "plopp"
	for i in 3:
		var at: Vector3 = [Vector3(-2.4, 0, -0.8), Vector3(2.4, 0, -1.4), Vector3(-0.6, 0, 2.7)][i]
		var tub := _node(at)
		tub.rotation.y = [0.2, -0.25, 0.05][i]
		var size: Vector3 = [Vector3(4.0, 2.2, 3.0), Vector3(3.6, 3.0, 3.0), Vector3(3.2, 1.3, 2.4)][i]
		_box(size, _clear("c8e4f0", 0.35), Vector3(0, size.y / 2.0, 0), tub, 0.3)
		_box(size * Vector3(0.86, 0.6, 0.84), _glow(["b86a3a", "6fd04a", "d8b04a"][i], [0.05, 0.7, 0.05][i]), Vector3(0, size.y * 0.36, 0), tub, 0.3)
		var lid := _box(Vector3(size.x + 0.3, 0.3, size.z + 0.3), _skin(["3f7ea8", "4f8f5a", "c23b2a"][i], "keramik", 0.7), Vector3(0, size.y + 0.1, 0), tub, 0.1)
		_box(Vector3(2.0, 0.9, 0.05), _skin("efe6cc", "papier"), Vector3(0, size.y * 0.42, size.z / 2.0 + 0.04), tub, 0.02)
		_say(["Auflauf (Mai)", "???", "Omas Suppe"][i], Vector3(0, size.y * 0.42, size.z / 2.0 + 0.09), [0.3, 0.6, 0.3][i], "36140e", tub)
		if i == 1:
			var eyes := _node(Vector3(0, size.y - 0.1, 1.2), tub)
			for k in 3:
				_ball(0.32, _glow("f4ffd0", 1.4), Vector3((k - 1) * 0.75, 0.2 + (k % 2) * 0.25, 0), eyes)
				_ball(0.14, _glow("0c1206", 0.01), Vector3((k - 1) * 0.75, 0.22 + (k % 2) * 0.25, 0.25), eyes)
			_folk[eyes] = size.y - 0.1
			_moves.append(func(t: float) -> void:
				var open := smoothstep(0.0, 0.6, sin(t * 0.8))
				lid.position.y = size.y + 0.1 + open * 0.9
				lid.rotation.x = -open * 0.22
				_folk[eyes] = size.y - 0.9 + open * 0.85
				eyes.scale.y = 0.1 if fmod(t, 3.1) < 0.13 else 1.0
				eyes.rotation.y = sin(t * 1.1) * 0.4)
	Sparkle.steady(self, Vector3(2.4, 3.6, -1.0), {"mask": "wolke", "color": Color(0.5, 1.0, 0.35, 0.18), "amount": 8, "life": 3.6, "size": 1.8, "speed": 0.8, "spread": 25.0, "area": Vector3(1.2, 0.1, 0.8), "grow": true, "fade_in": 0.3})
	_lamp(Vector3(2.4, 4.6, 2.0), "9af07a", 6.0, 11.0)


## Sardinen schlafen zu viert in einem Bett.
func _sardinen() -> void:
	voice = "schnarchen"
	var tin := _skin("c8b060", "metall", 0.45, 0.7)
	_box(Vector3(7.0, 1.5, 5.0), tin, Vector3(0, 0.75, 0), null, 0.6)
	_box(Vector3(6.4, 0.2, 4.4), _skin("4a3a24", "metall"), Vector3(0, 1.45, 0), null, 0.5)
	var roll := _tube(0.5, 0.5, 6.6, tin, Vector3(0, 1.7, -3.0))
	roll.rotation.z = PI / 2.0
	_box(Vector3(2.0, 0.2, 0.2), _skin("aebcc8", "metall", 0.4, 0.8), Vector3(3.9, 1.7, -3.0))
	for i in 4:
		var fish := _node(Vector3(-2.3 + i * 1.5, 1.7, -0.2))
		_ball(0.7, _skin(["8fb4c8", "a0c4d4"][i % 2], "metall", 0.4, 0.5), Vector3(0, 0, -0.6), fish, Vector3(0.75, 0.6, 1.5))
		var head := _node(Vector3(0, 0.36, -0.85), fish)
		head.rotation.x = -1.0
		_face(head, Vector3.ZERO, 0.75, true)
		_ball(0.5, _skin("f4f0e6", "leinen"), Vector3(0, -0.2, -1.5), fish, Vector3(1.3, 0.4, 0.8))
		_folk[fish] = 1.7
		_moves.append(func(t: float) -> void: fish.scale.y = 1.0 + sin(t * 1.6 + i * 0.9) * 0.08)
	var cover := _box(Vector3(6.2, 0.6, 2.2), _skin("a8402c", "leinen"), Vector3(0, 1.85, 1.2), null, 0.28)
	_box(Vector3(6.3, 0.2, 0.6), _skin("e8dcc8", "leinen"), Vector3(0, 2.1, 0.15), null, 0.1)
	_moves.append(func(t: float) -> void: cover.scale.y = 1.0 + sin(t * 1.6) * 0.09)
	_say("GUTE NACHT", Vector3(0, 0.75, 2.56), 0.6, "5a3a14")
	Efx.steady(self, "zzz", Vector3(-1.6, 2.8, -0.8), 1.8)
	_lamp(Vector3(0, 5.0, 3.0), "bfe4ff", 6.0, 11.0)


## Ketchup und Senf. Sie sind schon lange zusammen.
func _paar() -> void:
	voice = "schnurren"
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var who := _node(Vector3(side * 1.7, 0, 0))
		var body := _skin(["c8281e", "f0b81e"][i], "keramik", 0.4)
		_tube(1.0, 1.35, 5.0, body, Vector3(0, 2.5, 0), who)
		_ball(1.0, body, Vector3(0, 5.0, 0), who, Vector3(1, 0.6, 1))
		_tube(0.12, 0.6, 1.6, _skin(["f4efe6", "c8281e"][i]), Vector3(0, 6.2, 0), who)
		_box(Vector3(1.9, 1.0, 0.1), _skin("f4efe6", "papier"), Vector3(0, 1.9, 1.3), who, 0.05).rotation.x = -0.07
		_say(["KETCHUP", "SENF"][i], Vector3(0, 1.9, 1.38), 0.42, "4a1810", who)
		_face(who, Vector3(0, 3.75, 1.16), 1.25)
		_tube(0.12, 0.12, 1.5, body, Vector3(side * -1.35, 2.9, 0.3), who).rotation.z = side * 1.0
		_folk[who] = 0.0
		_moves.append(func(t: float) -> void: who.rotation = Vector3(0, side * -0.35, sin(t * 1.5) * 0.09))
	var heart := _put(Shapes.slab(Shapes.heart(0.6), 0.2), _glow("ff5a6a", 1.4), Vector3(0, 7.8, 0.3), null)
	_moves.append(func(t: float) -> void:
		heart.basis = Basis(Vector3.UP, sin(t) * 0.5) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * (1.0 + maxf(sin(t * 4.0), 0.0) * 0.16))
		heart.position.y = 7.8 + sin(t * 1.3) * 0.2)
	_lamp(Vector3(0, 6.0, 4.5), "ffc8b8", 7.0, 12.0)


## Iglu aus Eiswürfeln, davor wird geangelt.
func _iglu() -> void:
	var ice := _skin("a8d8ee", "eis", 0.4)
	for row in 4:
		var many: int = [11, 10, 7, 4][row]
		var wide: float = [2.6, 2.35, 1.75, 0.85][row]
		for i in many:
			var turn := (i + row * 0.5) * TAU / many
			if row < 2 and absf(wrapf(turn, -PI, PI)) < 0.42:
				continue
			_box(Vector3(1.45 - row * 0.06, 0.95, 0.8), ice, Vector3(-1.4 + sin(turn) * wide, 0.48 + row * 0.9, -1.2 + cos(turn) * wide), null, 0.12).rotation = Vector3(-row * 0.26, turn, 0)
	_ball(1.0, _glow("ffb050", 1.4), Vector3(-1.4, 1.0, -1.0), null, Vector3(1.3, 1.0, 1.3))
	_tube(1.1, 1.1, 0.06, _glow("123a52", 0.1), Vector3(2.8, 0.05, 1.8))
	_ring(1.0, 1.35, _skin("e4f0f8", "zucker"), Vector3(2.8, 0.06, 1.8)).scale.y = 0.5
	var angler := _penguin(Vector3(1.0, 0, 2.6), null, "ffcf45", 1.1)
	angler.rotation.y = 1.8
	var rod := _tube(0.03, 0.06, 2.4, _skin("d9b483", "holz"), Vector3(0.3, 1.3, 1.1), angler)
	rod.rotation.x = 1.0
	var fish := _node(Vector3(2.8, -1.0, 1.8))
	_ball(0.4, _skin("6fc4f0", "metall", 0.4, 0.4), Vector3.ZERO, fish, Vector3(0.6, 1.4, 0.9))
	_ball(0.3, _skin("6fc4f0", "metall", 0.4, 0.4), Vector3(0, -0.65, 0), fish, Vector3(0.3, 0.8, 1.2))
	_moves.append(func(t: float) -> void:
		var part := fmod(t, 5.0)
		fish.visible = part < 1.1
		fish.position = Vector3(2.4 + part * 0.75, -0.8 + part * (1.1 - part) * 10.0, 1.8)
		fish.rotation.z = -part * 2.6 + 0.4
		rod.rotation.x = 1.0 - maxf(0.0, 1.0 - part) * 0.4)
	_penguin(Vector3(-2.6, 0, 2.4), null, "d23a2c", 0.8).rotation.y = 0.8
	_penguin(Vector3(-3.6, 0, 1.6), null, "5fae6e", 0.6).rotation.y = 1.2
	_snow(Vector3(-1.4, 0, -1.2), 4.4, 0.2)
	_lamp(Vector3(-1.4, 1.8, 2.4), "ffb868", 6.0, 9.0)
	_lamp(Vector3(2.0, 5.0, 3.0), "bfe8ff", 4.0, 11.0)


## Im Eierkarton ist heute jemand geschlüpft.
func _eier() -> void:
	voice = "quak"
	_box(Vector3(8.6, 1.3, 4.0), _skin("7a94a4", "papier"), Vector3(0, 0.65, 0), null, 0.3)
	var back := _box(Vector3(8.6, 4.0, 0.3), _skin("7a94a4", "papier"), Vector3(0, 3.0, -2.4), null, 0.12)
	back.rotation.x = -0.25
	_say("6 STÜCK\n(waren es)", Vector3(0, 3.2, -2.1), 0.75, "2c4250").rotation.x = -0.25
	for i in 6:
		var at := Vector3((i % 3 - 1) * 2.6, 1.2, -0.95 + (i / 3) * 1.9)
		if i == 4:
			continue
		_ball(0.95, _skin("ecd8c0" if i % 2 else "f6f0e6"), at + Vector3(0, 0.75, 0), null, Vector3(0.95, 1.25, 0.95))
	# Eine Schale mit Zacken, darin das Küken
	_tube(0.95, 0.75, 1.1, _skin("f6f0e6"), Vector3(0, 1.5, 0.95))
	for i in 8:
		_tube(0.0, 0.32, 0.5, _skin("f6f0e6"), Vector3(sin(i * TAU / 8.0) * 0.8, 2.2, 0.95 + cos(i * TAU / 8.0) * 0.8))
	var chick := _node(Vector3(0, 1.6, 0.95))
	_ball(0.75, _skin("ffd84a", "fell"), Vector3(0, 0.7, 0), chick)
	_ball(0.55, _skin("ffd84a", "fell"), Vector3(0, 1.55, 0.1), chick)
	_tube(0.0, 0.14, 0.32, _skin("f0803a"), Vector3(0, 1.5, 0.72), chick).rotation.x = PI / 2.0
	for side: float in [-1.0, 1.0]:
		_ball(0.08, _glow("150b09", 0.02), Vector3(side * 0.22, 1.68, 0.55), chick)
	var cap := _ball(0.62, _skin("f6f0e6"), Vector3(0, 1.95, 0), chick, Vector3(1, 0.6, 1))
	cap.rotation.z = 0.25
	_folk[chick] = 1.6
	_moves.append(func(t: float) -> void:
		var up := smoothstep(-0.4, 0.4, sin(t * 0.9))
		_folk[chick] = 0.7 + up * 0.95
		chick.rotation.y = sin(t * 1.7) * 0.7 * up)
	_lamp(Vector3(0, 5.5, 4.0), "ffe8b8", 6.5, 12.0)


## Götterspeise in drei Etagen. Oben üben die Gummibären.
func _goetterspeise() -> void:
	voice = "plopp"
	_tube(3.8, 3.2, 0.3, _skin("c8dce8", "keramik", 0.5), Vector3(0, 0.15, 0))
	var tower := _node(Vector3(0, 0.3, 0))
	var tiers: Array[Node3D] = []
	for i in 3:
		var tier := _node(Vector3(0, [0.0, 2.2, 1.9][i], 0), tower if i == 0 else tiers[i - 1])
		var wide: float = [3.0, 2.2, 1.45][i]
		var high: float = [2.2, 1.9, 1.6][i]
		_tube(wide * 0.86, wide, high, _clear(["3fae5a", "e8a02a", "d8304a"][i], 0.82), Vector3(0, high / 2.0, 0), tier)
		_ring(wide * 0.62, wide * 0.92, _clear(["3fae5a", "e8a02a", "d8304a"][i], 0.82), Vector3(0, high, 0), tier).scale.y = 0.5
		tiers.append(tier)
	for i in 3:
		var bear := _node(Vector3((i - 1) * 0.9, 1.7, 0.2 * (i % 2)), tiers[2])
		var gum := _clear(["6fd04a", "ffcf3a", "f05a3a"][i], 0.88)
		_ball(0.36, gum, Vector3(0, 0.42, 0), bear, Vector3(1, 1.2, 0.8))
		_ball(0.27, gum, Vector3(0, 1.0, 0), bear)
		for side: float in [-1.0, 1.0]:
			_ball(0.11, gum, Vector3(side * 0.19, 1.24, 0), bear)
			_ball(0.13, gum, Vector3(side * 0.36, 0.55, 0.12), bear)
			_ball(0.15, gum, Vector3(side * 0.2, 0.08, 0.12), bear)
		_moves.append(func(t: float) -> void:
			bear.position.y = 1.7 + absf(sin(t * 2.4 + i * 1.05)) * 1.7
			bear.rotation.x = (t * 2.4 + i * 1.05) * 2.0 if i == 1 else 0.0)
	_folk[tower] = 0.3
	_moves.append(func(t: float) -> void:
		for i in 3:
			tiers[i].rotation = Vector3(sin(t * 4.8 - i * 0.7), 0, cos(t * 4.1 - i * 0.7)) * 0.035 * (i + 1)
			tiers[i].scale = Vector3(1.0, 1.0 + sin(t * 4.8 - i) * 0.03, 1.0))
	_lamp(Vector3(0, 6.0, 4.0), "d8f0ff", 7.0, 12.0)


## Seilbahn zwischen zwei Flaschen, die Gondeln sind Streichholzschachteln.
func _gondel() -> void:
	voice = "klick"
	for side: float in [-1.0, 1.0]:
		var glass := _clear("5fae6e" if side < 0.0 else "c9803a", 0.78)
		_tube(1.3, 1.4, 7.0, glass, Vector3(side * 7.0, 3.5, 0))
		_tube(0.45, 1.3, 2.4, glass, Vector3(side * 7.0, 8.2, 0))
		_tube(0.5, 0.5, 0.9, _skin("c23b2a", "metall", 0.5, 0.4), Vector3(side * 7.0, 9.8, 0))
		_tube(1.44, 1.46, 2.6, _skin("e4dcd2", "papier"), Vector3(side * 7.0, 3.4, 0))
		_say(["TAL", "GIPFEL"][0 if side < 0.0 else 1], Vector3(side * 7.0, 3.4, 1.5), 0.6, "2c4250")
		_snow(Vector3(side * 7.0, 0.1, 0.4), 2.4, 0.5)
		_ring(0.5, 0.75, _skin("aebcc8", "metall", 0.4, 0.8), Vector3(side * 6.4, 10.4, 0)).scale.y = 0.6
	for z: float in [-0.6, 0.6]:
		_tube(0.05, 0.05, 13.0, _skin("33424e", "metall"), Vector3(0, 10.4, z)).rotation.z = PI / 2.0
	for i in 2:
		var car := _node(Vector3.ZERO)
		_tube(0.05, 0.05, 1.8, _skin("33424e", "metall"), Vector3(0, -0.9, 0), car)
		_box(Vector3(2.6, 1.3, 1.5), _skin(["c8412c", "3f7ea8"][i], "papier"), Vector3(0, -2.6, 0), car, 0.06)
		_box(Vector3(2.2, 0.14, 1.54), _skin("f2d58a", "papier"), Vector3(0, -2.5, 0), car, 0.03)
		_penguin(Vector3(-0.55, -2.35, 0), car, ["ffcf45", "d23a2c"][i], 0.85)
		_penguin(Vector3(0.6, -2.35, 0), car, ["5fae6e", "e8813a"][i], 0.65)
		_moves.append(func(t: float) -> void:
			var along := clampf(sin(t * 0.32) * 1.25, -1.0, 1.0) * (1.0 if i == 0 else -1.0)
			car.position = Vector3(along * 4.6, 10.4 - (1.0 - along * along) * 0.5, 0.6 - i * 1.2)
			car.rotation.z = cos(t * 0.32) * 0.12 + sin(t * 2.1 + i) * 0.03)
	_snow(Vector3(0, 0, 0.5), 5.0, 0.4)
	_tree(Vector3(-2.6, 0.2, 0.8), 1.2)
	_tree(Vector3(2.8, 0.2, -0.4), 1.5)
	_lamp(Vector3(0, 9.0, 4.5), "d8f0ff", 8.0, 16.0)


## Obst mit Gesichtern. Die Raupe hat sich durchgefressen.
func _obst() -> void:
	var melon := _node(Vector3(-2.4, 0, -1.6))
	_ball(2.5, _skin("3f8a50", "keramik", 0.5), Vector3(0, 2.4, 0), melon)
	for i in 6:
		_ring(2.44, 2.56, _skin("7fc46a"), Vector3(0, 2.4, 0), melon).rotation = Vector3(PI / 2.0, i * PI / 6.0, 0)
	_face(melon, Vector3(0, 2.7, 2.5), 2.0)
	_folk[melon] = 0.0
	for i in 14:
		var level: int = 0 if i < 7 else (1 if i < 12 else 2)
		var turn := i * 2.4
		_ball(0.62, _skin("7a4a9a" if i % 3 else "8f5cb0", "keramik", 0.35), Vector3(3.4 + sin(turn) * (1.25 - level * 0.45), 0.6 + level * 0.95, -1.6 + cos(turn) * (1.1 - level * 0.4)))
	_tube(0.08, 0.1, 1.0, _skin("6e4a30", "holz"), Vector3(3.4, 3.4, -1.6))
	for i in 2:
		var berry := _node(Vector3(0.4 + i * 1.7, 0, 2.6 - i * 0.5))
		_ball(0.8, _skin("d8283a", "keramik", 0.5), Vector3(0, 0.85, 0), berry, Vector3(1, 1.1, 1))
		_ball(0.5, _skin("4f9a4c"), Vector3(0, 1.72, 0), berry, Vector3(1.3, 0.25, 1.3))
		_face(berry, Vector3(0, 0.95, 0.8), 0.8)
		_folk[berry] = 0.0
		_moves.append(func(t: float) -> void: berry.rotation.z = sin(t * 2.0 + i * 2.0) * 0.12)
	var lemon := _ball(0.95, _skin("f4d83a", "kaese"), Vector3(-3.2, 0.9, 2.4), null, Vector3(1.3, 0.95, 0.95))
	lemon.rotation.y = 0.4
	var beads: Array[Node3D] = []
	for i in 7:
		var bead := _node(Vector3.ZERO)
		_ball(0.34 if i else 0.42, _skin("9ad84a" if i % 2 else "7fc43a"), Vector3.ZERO, bead)
		if i == 0:
			for side: float in [-1.0, 1.0]:
				_ball(0.08, _glow("150b09", 0.02), Vector3(side * 0.16, 0.14, 0.36), bead)
				_tube(0.02, 0.02, 0.4, _skin("4a2a18"), Vector3(side * 0.14, 0.5, 0), bead)
		beads.append(bead)
	_moves.append(func(t: float) -> void:
		for i in beads.size():
			var turn := t * 0.3 - i * 0.11
			beads[i].position = Vector3(sin(turn) * 5.0, 0.36 + maxf(sin(t * 3.0 - i * 0.9), 0.0) * 0.4, cos(turn) * 4.2)
			beads[i].rotation.y = turn + PI / 2.0)
	_lamp(Vector3(0, 6.0, 4.0), "e4f4ff", 7.0, 13.0)


## Umgekippte Milch ist ein See, Cornflakes sind Boote.
func _milchsee() -> void:
	var box := _node(Vector3(-3.6, 1.6, -2.6))
	box.rotation = Vector3(0, 0.5, -PI / 2.0)
	_box(Vector3(3.0, 5.0, 3.0), _skin("dfe6f2", "papier"), Vector3.ZERO, box, 0.1)
	_box(Vector3(3.05, 1.6, 3.05), _skin("4b6fb8", "papier"), Vector3(0, -0.4, 0), box, 0.05)
	_ball(5.0, _skin("f2f6fa", "keramik", 0.15), Vector3(0.6, 0, 0.8), null, Vector3(1.05, 0.035, 0.85))
	for i in 4:
		var boat := _node(Vector3.ZERO)
		_ball(0.95, _skin("e0a040", "toast"), Vector3(0, 0.1, 0), boat, Vector3(1.25, 0.28, 0.9))
		_tube(0.05, 0.05, 1.8, _skin("d9b483", "holz"), Vector3(0, 1.0, 0), boat)
		var sail := PrismMesh.new()
		sail.size = Vector3(1.2, 1.4, 0.05)
		sail.left_to_right = 0.0
		_put(sail, _skin(["f4efe6", "d23a2c", "6fc4f0", "ffcf45"][i], "leinen"), Vector3(0.62, 1.1, 0), boat)
		_penguin(Vector3(-0.45, 0.25, 0), boat, ["d23a2c", "ffcf45", "5fae6e", "e8813a"][i], 0.6).rotation.y = PI / 2.0
		_moves.append(func(t: float) -> void:
			var turn := t * 0.35 + i * TAU / 4.0
			boat.position = Vector3(0.8 + sin(turn) * 3.6, 0.2 + sin(t * 1.8 + i) * 0.06, 0.9 + cos(turn) * 2.6)
			boat.rotation = Vector3(sin(t * 1.5 + i) * 0.09, turn, 0))
	_tube(0.3, 0.36, 2.2, _skin("d23a2c"), Vector3(4.8, 1.1, -2.0))
	_tube(0.31, 0.33, 0.6, _skin("f4efe6"), Vector3(4.8, 1.3, -2.0))
	var beam := _ball(0.34, _glow("ffe09a", 3.5), Vector3(4.8, 2.5, -2.0))
	_tube(0.0, 0.5, 0.5, _skin("33424e"), Vector3(4.8, 3.0, -2.0))
	_moves.append(func(t: float) -> void: beam.scale = Vector3.ONE * (1.0 + maxf(sin(t * 2.0), 0.0) * 0.5))
	_lamp(Vector3(0.5, 5.5, 3.5), "d8ecff", 6.5, 13.0)


## Käseburg mit Zugbrücke aus einem Eisstiel. Die Wache nimmt ihren Dienst ernst.
func _burg() -> void:
	var cheese := _skin("f0b434", "kaese")
	var pale := _skin("f4dc90", "kaese")
	_box(Vector3(6.0, 3.0, 5.0), cheese, Vector3(0, 1.5, -1.0), null, 0.15)
	for x: float in [-3.2, 3.2]:
		for z: float in [-3.6, 1.6]:
			_tube(1.05, 1.15, 5.0, pale, Vector3(x, 2.5, z))
			_tube(0.0, 1.35, 1.8, _skin("c23b2a", "keramik", 0.6), Vector3(x, 5.9, z))
			var flag := _node(Vector3(x, 6.8, z))
			_tube(0.04, 0.04, 1.3, _skin("d9b483", "holz"), Vector3(0, 0.6, 0), flag)
			_box(Vector3(0.8, 0.45, 0.04), _skin("6fc4f0", "leinen"), Vector3(0.42, 1.0, 0), flag, 0.02)
			_moves.append(func(t: float) -> void: flag.rotation.y = sin(t * 1.4 + x) * 0.5)
	_box(Vector3(2.6, 2.6, 2.4), pale, Vector3(0, 4.3, -1.4), null, 0.12)
	_tube(0.0, 2.1, 2.0, _skin("c23b2a", "keramik", 0.6), Vector3(0, 6.6, -1.4))
	for i in 6:
		_box(Vector3(0.6, 0.6, 0.6), cheese, Vector3(-2.2 + i * 0.88, 3.3, 1.25), null, 0.06)
	_box(Vector3(1.5, 2.0, 0.1), _glow("2a1408", 0.02), Vector3(0, 1.0, 1.52), null, 0.05)
	_box(Vector3(1.4, 0.16, 3.0), _skin("d9b483", "holz"), Vector3(0, 0.14, 3.0), null, 0.07)
	for x: float in [-1.0, 1.0]:
		_box(Vector3(0.4, 0.55, 0.1), _glow("ffd070", 2.2), Vector3(x * 0.6, 4.4, -0.18), null, 0.04)
		var guard := _mouse(Vector3(x * 1.5, 0, 2.7), null, "91a6b2", 1.0, "3f6a8c")
		_tube(0.34, 0.36, 0.3, _skin("aebcc8", "metall", 0.4, 0.8), Vector3(0, 1.3, 0.02), guard)
		_tube(0.03, 0.03, 2.4, _skin("d9b483", "holz"), Vector3(x * 0.42, 1.2, 0.2), guard)
		_tube(0.0, 0.12, 0.35, _skin("aebcc8", "metall", 0.4, 0.8), Vector3(x * 0.42, 2.55, 0.2), guard)
	var king := _mouse(Vector3(0, 3.05, 0.6), null, "c0b0a0", 0.95, "a8302a")
	_tube(0.32, 0.26, 0.3, _skin("ffc93c", "metall", 0.4, 0.8), Vector3(0, 1.4, 0.04), king)
	_moves.append(func(t: float) -> void: king.rotation.y = sin(t * 0.8) * 0.6)
	_lamp(Vector3(0, 6.0, 5.0), "ffe0a0", 7.0, 14.0)
