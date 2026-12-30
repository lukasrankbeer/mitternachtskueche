class_name KitchenScene
extends Diorama
## Szenen auf dem Küchenboden der Riesen.

## Wie viel Platz sie brauchen: halbe Breite und Höhe.
const SIZES := {
	"tisch": Vector2(8.5, 15.0), "herd": Vector2(5.0, 14.0), "korb": Vector2(5.0, 3.5), "bahn": Vector2(7.2, 4.0), "sauger": Vector2(6.5, 3.5),
	"parade": Vector2(6.0, 3.0), "radio": Vector2(3.6, 11.0), "putzen": Vector2(4.2, 13.0), "riese": Vector2(7.5, 12.0), "einkauf": Vector2(5.5, 6.0),
	"kuehlschrank": Vector2(5.0, 22.0), "uhr": Vector2(3.2, 18.0), "muell": Vector2(4.0, 9.0), "fisch": Vector2(3.0, 11.0), "waschen": Vector2(6.0, 12.0),
	"spielzeug": Vector2(5.5, 6.5), "backen": Vector2(5.5, 10.0), "garten": Vector2(4.5, 12.0),
}


func _stool(high: float, wide: float, tone := "8f5543") -> void:
	var wood := _skin(tone, "holz")
	_tube(wide, wide, 0.5, wood, Vector3(0, high - 0.25, 0))
	for i in 3:
		var turn := i * TAU / 3.0 + 0.5
		var leg := _tube(0.24, 0.2, high - 0.4, wood, Vector3(sin(turn) * wide * 0.72, (high - 0.4) / 2.0, cos(turn) * wide * 0.72))
		leg.rotation = Vector3(-cos(turn), 0, sin(turn)) * 0.09
	_ring(wide * 0.62, wide * 0.74, wood, Vector3(0, high * 0.4, 0))


func _chair(at: Vector3, turn: float, cushion: String) -> void:
	var seat := _node(at)
	seat.rotation.y = turn
	var wood := _skin("9a5a40", "holz")
	_box(Vector3(5.6, 0.5, 5.4), wood, Vector3(0, 6.8, 0), seat, 0.2)
	_box(Vector3(5.0, 0.6, 4.8), _skin(cushion, "leinen"), Vector3(0, 7.25, 0.1), seat, 0.28)
	for x: float in [-2.4, 2.4]:
		_tube(0.3, 0.24, 6.8, wood, Vector3(x, 3.4, 2.3), seat)
		_tube(0.3, 0.24, 13.2, wood, Vector3(x, 6.6, -2.4), seat)
	for y: float in [9.4, 10.9, 12.4]:
		_box(Vector3(4.9, 0.8, 0.3), wood, Vector3(0, y, -2.4), seat, 0.12)


## Gedeckter Tisch: Tee, Kuchen, eine Kerze und jemand, der längst probiert hat.
func _tisch() -> void:
	var wood := _skin("7a4232", "holz")
	_box(Vector3(14.0, 0.6, 9.0), wood, Vector3(0, 10.4, 0))
	for x: float in [-6.2, 6.2]:
		for z: float in [-3.8, 3.8]:
			_tube(0.5, 0.36, 10.2, wood, Vector3(x, 5.1, z))
	_box(Vector3(14.3, 0.12, 9.3), _skin("d9cdbb", "leinen"), Vector3(0, 10.78, 0), null, 0.05)
	var cloth := Prop._curtain(Color("b0381f"))
	_put(Prop._curtain_mesh(Vector2(14.3, 2.6)), cloth, Vector3(0, 9.5, 4.68), null)
	for side: float in [-1.0, 1.0]:
		_put(Prop._curtain_mesh(Vector2(9.3, 2.6)), cloth, Vector3(side * 7.18, 9.5, 0), null).rotation.y = side * PI / 2.0
	# Kuchen, ein Stück fehlt schon
	_tube(2.1, 2.1, 0.12, _skin("dfe8ee"), Vector3(-2.6, 10.95, 0.4))
	_tube(1.7, 1.7, 1.3, _skin("b9713a", "toast"), Vector3(-2.6, 11.65, 0.4))
	_tube(1.78, 1.74, 0.3, _skin("f3d6dc", "zucker"), Vector3(-2.6, 12.4, 0.4))
	for i in 7:
		_ball(0.24, _skin("c8202e", "keramik", 0.4), Vector3(-2.6 + sin(i * TAU / 7.0) * 1.3, 12.68, 0.4 + cos(i * TAU / 7.0) * 1.3))
	_mouse(Vector3(-0.3, 10.85, 2.3), null, "a58a72", 1.15).rotation.y = -1.9
	_ball(0.34, _skin("b9713a", "toast"), Vector3(-0.95, 11.3, 2.1))
	# Teekanne
	var pot := _node(Vector3(3.6, 10.85, -0.6))
	_ball(1.5, _skin("3f7ea8"), Vector3(0, 1.35, 0), pot, Vector3(1.1, 0.92, 1.1))
	_tube(0.75, 0.9, 0.25, _skin("6fb0d4"), Vector3(0, 2.7, 0), pot)
	_ball(0.26, _skin("ffcf45"), Vector3(0, 3.0, 0), pot)
	_tube(0.18, 0.4, 1.9, _skin("3f7ea8"), Vector3(-1.9, 1.7, 0), pot).rotation.z = 0.8
	_ring(0.6, 0.9, _skin("3f7ea8"), Vector3(1.8, 1.4, 0), pot).rotation.x = PI / 2.0
	_steam(Vector3(-2.7, 2.6, 0), 0.8, pot)
	_tube(0.8, 0.6, 0.9, _skin("dfe8ee"), Vector3(1.0, 11.3, 2.6))
	_candle_on(Vector3(0.6, 10.85, -2.6), 2.2, null, 0.26)
	_lamp(Vector3(0.6, 14.4, -1.0), "ffb060", 9.0, 15.0)
	_chair(Vector3(-3.4, 0, 6.6), PI + 0.25, "3f6a8c")
	_chair(Vector3(4.6, 0, -6.4), 0.2, "a8402c")


## Der große Herd: Im Ofen geht ein Kuchen auf, oben klappert ein Deckel.
func _herd() -> void:
	voice = "zischen"
	var white := _skin("d8cbb8", "keramik", 0.7)
	var steel := _skin("a9bac6", "metall", 0.7, 0.6)
	_box(Vector3(9.0, 11.0, 7.0), white, Vector3(0, 5.8, 0), null, 0.4)
	_box(Vector3(9.4, 0.5, 7.4), _skin("2a2422", "metall", 0.6, 0.5), Vector3(0, 11.5, 0))
	_box(Vector3(7.0, 5.2, 0.4), _skin("33241f", "metall", 0.6, 0.3), Vector3(0, 5.0, 3.5))
	_box(Vector3(5.6, 3.6, 0.2), _glow("ff8a2a", 1.5), Vector3(0, 4.9, 3.68))
	var cake := _node(Vector3(0, 3.5, 3.75))
	_box(Vector3(3.4, 0.7, 0.16), _skin("5a2a18"), Vector3(0, 0.35, 0), cake)
	var dough := _ball(1.6, _skin("7a3c1c", "toast"), Vector3(0, 0.7, 0), cake, Vector3(1, 0.5, 0.08))
	_moves.append(func(t: float) -> void: dough.scale.y = 0.35 + 0.35 * (0.5 - 0.5 * cos(t * 0.35)))
	for i in 5:
		var knob := _tube(0.42, 0.46, 0.4, steel, Vector3((i - 2) * 1.6, 9.7, 3.65))
		knob.rotation.x = PI / 2.0
	_tube(0.14, 0.14, 6.4, steel, Vector3(0, 7.9, 4.1)).rotation.z = PI / 2.0
	_tube(1.9, 1.7, 2.4, _skin("a8302a", "keramik", 0.5), Vector3(-2.2, 12.9, 0.3))
	var lid := _node(Vector3(-2.2, 14.2, 0.3))
	_tube(1.2, 2.0, 0.4, _skin("c04034", "keramik", 0.5), Vector3.ZERO, lid)
	_ball(0.3, _skin("2a2422"), Vector3(0, 0.4, 0), lid)
	_folk[lid] = 14.2
	_moves.append(func(t: float) -> void: lid.rotation = Vector3(sin(t * 17.0), 0, cos(t * 13.0)) * 0.07 * maxf(sin(t * 1.3), 0.0))
	_steam(Vector3(-0.6, 14.6, 0.3), 1.3)
	_tube(1.7, 1.7, 0.1, _glow("ff4a1c", 1.8), Vector3(2.4, 11.8, 0.2))
	_say("250°", Vector3(3.4, 10.7, 3.6), 0.6, "c23b2a")
	_lamp(Vector3(0, 5.0, 7.5), "ff8a3a", 9.0, 16.0)


func _kitten(at: Vector3, tone: String, turn: float) -> void:
	var cat := _node(at)
	cat.rotation.y = turn
	var fur := _skin(tone, "fell")
	var body := _ball(1.1, fur, Vector3(0, 0.55, 0), cat, Vector3(1.25, 0.62, 1.0))
	_ball(0.6, fur, Vector3(0.75, 0.62, 0.7), cat, Vector3(1.05, 0.85, 0.95))
	for side: float in [-1.0, 1.0]:
		_tube(0.0, 0.2, 0.34, fur, Vector3(0.75 + side * 0.32, 1.16, 0.66), cat).rotation.z = side * -0.25
		_box(Vector3(0.24, 0.05, 0.05), _glow("1c0f0c", 0.02), Vector3(0.75 + side * 0.24, 0.68, 1.27), cat, 0.02)
	_ball(0.07, _skin("e79ab0"), Vector3(0.75, 0.55, 1.29), cat)
	var tail := _ring(0.95, 1.25, fur, Vector3(0.1, 0.28, 0.25), cat)
	tail.scale = Vector3(1.1, 0.9, 0.9)
	_folk[cat] = at.y
	_moves.append(func(t: float) -> void: body.scale.y = 0.62 + sin(t * 1.7 + turn) * 0.035)


## Zwei schlafende Kätzchen, ein Napf und ein Wollknäuel, das nie zur Ruhe kommt.
func _korb() -> void:
	voice = "miau"
	var straw := _skin("b98a4c", "leinen")
	for i in 5:
		_ring(2.9 + i * 0.1, 3.5 + i * 0.1, straw, Vector3(-0.6, 0.35 + i * 0.42, -0.6)).scale = Vector3(1.15, 1, 0.9)
	_ball(3.0, _skin("a8402c", "leinen"), Vector3(-0.6, 0.7, -0.6), null, Vector3(1.12, 0.3, 0.86))
	_kitten(Vector3(-1.6, 1.4, -0.4), "d8843a", -0.3)
	_kitten(Vector3(1.0, 1.4, -0.9), "6a6470", 0.5)
	_tube(1.2, 0.95, 0.7, _skin("3f7ea8"), Vector3(3.6, 0.35, 2.6))
	_tube(1.05, 1.05, 0.05, _skin("f2efe6", "keramik", 0.3), Vector3(3.6, 0.66, 2.6))
	_say("MIEZ", Vector3(3.6, 0.36, 3.72), 0.5, "f4e2c4")
	var wool := _node(Vector3(-2.8, 0.9, 3.2))
	_ball(0.9, _skin("4b8fc8", "leinen"), Vector3.ZERO, wool)
	for i in 4:
		_ring(0.82, 0.96, _skin("6fb0e0", "leinen"), Vector3.ZERO, wool).rotation = Vector3(i * 0.8, i * 1.3, 0)
	_moves.append(func(t: float) -> void:
		var x := sin(t * 0.6) * 2.2
		wool.position.x = -1.6 + x
		wool.rotation.z = -x / 0.9)
	_box(Vector3(5.6, 0.05, 0.09), _skin("6fb0e0", "leinen"), Vector3(-1.4, 0.05, 3.9), null, 0.02).rotation.y = 0.12
	_lamp(Vector3(0, 6.0, 4.0), "ffb878", 6.0, 13.0)


## Spielzeugeisenbahn. Sie fährt die ganze Nacht im Kreis und nimmt Mäuse mit.
func _bahn() -> void:
	var steel := _skin("9fb0ba", "metall", 0.6, 0.6)
	for r: float in [5.0, 5.9]:
		_ring(r - 0.08, r + 0.08, steel, Vector3(0, 0.34, 0))
	for i in 30:
		_box(Vector3(0.36, 0.16, 1.7), _skin("6e4a30", "holz"), Vector3(sin(i * TAU / 30.0), 0, cos(i * TAU / 30.0)) * 5.45 + Vector3.UP * 0.14, null, 0.04).rotation.y = i * TAU / 30.0 + PI / 2.0
	var cars: Array[Node3D] = []
	for i in 4:
		var car := _node(Vector3.ZERO)
		cars.append(car)
		var paint := _skin(["c23b2a", "e0a03a", "3f7ea8", "4f8f5a"][i], "keramik", 0.5)
		if i == 0:
			_tube(0.55, 0.55, 1.5, paint, Vector3(0.3, 1.1, 0), car).rotation.z = PI / 2.0
			_box(Vector3(0.9, 1.5, 1.2), paint, Vector3(-0.75, 1.35, 0), car)
			_box(Vector3(1.2, 0.16, 1.5), _skin("2a2422"), Vector3(-0.75, 2.15, 0), car, 0.05)
			_tube(0.22, 0.16, 0.6, _skin("2a2422"), Vector3(0.7, 1.85, 0), car)
			_ball(0.2, _glow("fff0b0", 3.0), Vector3(1.1, 1.2, 0), car)
			_steam(Vector3(0.7, 2.2, 0), 0.55, car, Color(0.95, 0.95, 0.95, 0.4))
		else:
			_box(Vector3(1.9, 0.75, 1.3), paint, Vector3(0, 0.95, 0), car)
			if i == 1:
				for k in 5:
					_ball(0.28, _skin("7fb35a"), Vector3((k - 2) * 0.34, 1.5, (k % 2) * 0.4 - 0.2), car)
			else:
				_mouse(Vector3(0, 1.1, 0), car, ["", "", "b08a6a", "91a6b2"][i], 0.85, ["", "", "ffcf45", "c23b2a"][i]).rotation.y = PI / 2.0
		for x: float in [-0.6, 0.6]:
			for z: float in [-0.6, 0.6]:
				_tube(0.3, 0.3, 0.14, _skin("2a2422", "metall"), Vector3(x, 0.55, z), car).rotation.x = PI / 2.0
	_moves.append(func(t: float) -> void:
		for i in 4:
			var turn := t * 0.55 - i * 0.44
			cars[i].position = Vector3(sin(turn), 0, cos(turn)) * 5.45
			cars[i].rotation.y = turn)
	# Tunnel aus einem aufgestellten Buch, in der Mitte der Bahnhof
	for side: float in [-1.0, 1.0]:
		_box(Vector3(3.6, 0.2, 4.2), _skin("8c2a20", "papier"), Vector3(0, 2.0, -5.4) + Vector3(0, 0, side * 1.25), null, 0.05).rotation = Vector3(side * 1.02, 0, 0)
	_box(Vector3(3.2, 1.8, 1.6), _skin("d9b483", "papier"), Vector3(0, 0.95, -0.6))
	var roof := PrismMesh.new()
	roof.size = Vector3(3.8, 1.0, 2.2)
	_put(roof, _skin("a8402c", "leinen"), Vector3(0, 2.35, -0.6), null)
	_say("KRÜMELINGEN", Vector3(0, 1.55, 0.24), 0.42)
	for x: float in [-0.8, 0.8]:
		_box(Vector3(0.6, 0.6, 0.06), _glow("ffd27a", 2.0), Vector3(x, 0.85, 0.22), null, 0.03)
	_mouse(Vector3(2.4, 0, 1.0), null, "c0b0a0", 0.9, "3f6a8c").rotation.y = 0.6
	_mouse(Vector3(-2.2, 0, 1.4), null, "8a7466", 0.75, "4f8f5a").rotation.y = -0.4
	_lamp(Vector3(0, 5.0, 2.0), "ffc27a", 7.0, 14.0)


## Der Saugroboter hat Gesellschaft. Die Wollmäuse sind schneller.
func _sauger() -> void:
	var disc := _node(Vector3.ZERO)
	_tube(2.2, 2.35, 0.9, _skin("39424c", "metall", 0.5, 0.3), Vector3(0, 0.65, 0), disc)
	_tube(1.9, 2.05, 0.16, _skin("aebcc8", "metall", 0.5, 0.5), Vector3(0, 1.15, 0), disc)
	_tube(0.5, 0.5, 0.2, _glow("6ff0a0", 1.6), Vector3(0, 1.22, 1.2), disc)
	_face(disc, Vector3(0, 0.75, 2.34), 1.2)
	var rider := _mouse(Vector3(0, 1.22, -0.2), disc, "b08a6a", 1.1, "c23b2a")
	_tube(0.04, 0.04, 2.2, _skin("d9b483", "holz"), Vector3(0.45, 1.3, 0), rider)
	_box(Vector3(0.9, 0.55, 0.04), _skin("ffcf45", "leinen"), Vector3(0.92, 2.1, 0), rider, 0.02)
	var fluff: Array[Node3D] = []
	for i in 4:
		var bunny := _node(Vector3.ZERO)
		_ball(0.42, _skin("8d8790", "fell", 1.4), Vector3(0, 0.4, 0), bunny)
		for side: float in [-1.0, 1.0]:
			_ball(0.06, _glow("150b09", 0.02), Vector3(side * 0.14, 0.5, 0.36), bunny)
			_ball(0.18, _skin("8d8790", "fell", 1.4), Vector3(side * 0.16, 0.86, 0), bunny, Vector3(0.5, 1.5, 0.4))
		fluff.append(bunny)
	var spot := func(t: float) -> Vector3: return Vector3(sin(t * 0.5) * 4.0, 0, sin(t * 1.0) * 2.6)
	_moves.append(func(t: float) -> void:
		var here: Vector3 = spot.call(t)
		var way: Vector3 = spot.call(t + 0.1) - here
		disc.position = here
		disc.rotation.y = atan2(way.x, way.z)
		for i in fluff.size():
			var at: Vector3 = spot.call(t + 1.5 + i * 0.42)
			fluff[i].position = at + Vector3(0, absf(sin(t * 7.0 + i)) * 0.6, 0)
			fluff[i].rotation.y = disc.rotation.y)
	_box(Vector3(3.0, 1.6, 0.8), _skin("39424c", "metall", 0.5), Vector3(-3.0, 0.8, -4.6))
	_ball(0.16, _glow("6ff0a0", 3.0), Vector3(-3.0, 1.2, -4.15))
	_lamp(Vector3(0, 6.0, 2.0), "ffc890", 6.0, 14.0)


## Nachts um diese Zeit zieht die Mäusekapelle vorbei.
func _parade() -> void:
	voice = "piep"
	var row: Array[Node3D] = []
	for i in 7:
		var who := _mouse(Vector3.ZERO, null, ["91a6b2", "b08a6a", "c0b0a0", "8a7466", "a5a0a8", "b08a6a", "91a6b2"][i], 1.0 if i < 6 else 0.65, ["c23b2a", "c23b2a", "3f6a8c", "3f6a8c", "ffcf45", "ffcf45", "4f8f5a"][i])
		row.append(who)
		match i:
			0:
				_tube(0.05, 0.05, 2.4, _skin("d9b483", "holz"), Vector3(0.35, 1.5, 0.25), who)
				_box(Vector3(1.1, 0.7, 0.05), _skin("c23b2a", "leinen"), Vector3(0.92, 2.3, 0.25), who, 0.02)
				_ball(0.16, _skin("ffcf45", "kaese"), Vector3(0.92, 2.3, 0.28), who)
			1:
				_tube(0.42, 0.42, 0.45, _skin("e8dcc8", "leinen"), Vector3(0, 0.6, 0.62), who)
				_ring(0.38, 0.47, _skin("c23b2a"), Vector3(0, 0.82, 0.62), who)
			2, 3:
				_tube(0.06, 0.06, 0.8, _skin("ffcf45", "metall", 0.4, 0.8), Vector3(0, 0.95, 0.75), who).rotation.x = PI / 2.0
				_tube(0.25, 0.06, 0.3, _skin("ffcf45", "metall", 0.4, 0.8), Vector3(0, 0.95, 1.2), who).rotation.x = PI / 2.0
	var wedge := PrismMesh.new()
	wedge.size = Vector3(1.8, 1.0, 1.0)
	var cheese := _put(wedge, _skin("ffc22e", "kaese"), Vector3.ZERO, null)
	_moves.append(func(t: float) -> void:
		for i in row.size():
			var turn := t * 0.4 - i * 0.42 - (0.12 if i > 4 else 0.0)
			row[i].position = Vector3(sin(turn) * 5.0, 0, cos(turn) * 3.4)
			row[i].rotation = Vector3(0, atan2(cos(turn) * 5.0, -sin(turn) * 3.4), sin(t * 7.0 + i * PI) * 0.1)
			_folk[row[i]] = absf(sin(t * 7.0 + i)) * 0.16
		cheese.position = (row[4].position + row[5].position) / 2.0 + Vector3.UP * 1.95
		cheese.rotation.y = row[4].rotation.y + PI / 2.0)
	Sparkle.steady(self, Vector3(0, 2.4, 0), {"mask": "glitzer", "color": Color(2.0, 1.6, 0.7, 0.8), "amount": 14, "life": 2.6, "size": 0.5, "area": Vector3(5, 0.8, 3.4), "fade_in": 0.4, "add": true})
	# In der Mitte jubelt das Publikum auf einer Garnrolle.
	for y: float in [0.12, 1.2]:
		_tube(1.2, 1.2, 0.24, _skin("c99a62", "holz"), Vector3(0, y, 0))
	_tube(0.8, 0.8, 0.9, _skin("2f8f86", "leinen"), Vector3(0, 0.66, 0))
	_mouse(Vector3(-0.4, 1.32, 0.2), null, "c0b0a0", 0.75).rotation.y = -0.5
	_mouse(Vector3(0.5, 1.32, 0.1), null, "8a7466", 0.65).rotation.y = 0.5
	_lamp(Vector3(0, 5.0, 2.0), "ffc27a", 7.0, 13.0)


## Ein altes Radio, das jemand laufen gelassen hat. Daneben wird getanzt.
func _radio() -> void:
	_stool(7.5, 3.0)
	var set_box := _node(Vector3(0, 7.5, -0.4))
	_box(Vector3(4.4, 2.9, 1.6), _skin("8c4a2c", "holz"), Vector3(0, 1.45, 0), set_box, 0.4)
	_box(Vector3(2.0, 2.0, 0.1), _skin("d8bd8a", "leinen"), Vector3(-0.9, 1.5, 0.8), set_box, 0.3)
	_box(Vector3(1.4, 0.7, 0.1), _glow("ffd68a", 2.2), Vector3(1.1, 2.0, 0.8), set_box, 0.06)
	var needle := _box(Vector3(0.06, 0.6, 0.06), _skin("c23b2a"), Vector3(1.1, 2.0, 0.87), set_box, 0.01)
	for x: float in [0.7, 1.5]:
		_tube(0.26, 0.26, 0.3, _skin("d8a95a", "metall", 0.5, 0.7), Vector3(x, 1.0, 0.86), set_box).rotation.x = PI / 2.0
	_tube(0.03, 0.05, 3.0, _skin("aebcc8", "metall", 0.4, 0.8), Vector3(1.7, 4.2, -0.4), set_box).rotation.z = -0.35
	var a := _mouse(Vector3(-1.7, 7.5, 1.7), null, "b08a6a", 0.95, "c23b2a")
	var c := _mouse(Vector3(-0.5, 7.5, 2.1), null, "91a6b2", 0.95, "3f6a8c")
	_moves.append(func(t: float) -> void:
		needle.position.x = 1.1 + sin(t * 0.3) * 0.5
		set_box.scale.y = 1.0 + absf(sin(t * 4.0)) * 0.025
		a.rotation = Vector3(0, sin(t * 2.0) * 1.2, sin(t * 4.0) * 0.18)
		c.rotation = Vector3(0, -sin(t * 2.0) * 1.2, -sin(t * 4.0) * 0.18))
	Efx.steady(self, "noten", Vector3(0.4, 10.6, 0.6), 1.6)
	_lamp(Vector3(1.5, 10.5, 3.5), "ffc070", 6.0, 13.0)


## Eimer, Besen und eine Pfütze voller Schaum. Die Ente badet.
func _putzen() -> void:
	voice = "quak"
	var tin := _skin("7f9cb0", "metall", 0.6, 0.6)
	_tube(2.3, 1.7, 3.6, tin, Vector3(0, 1.8, 0))
	_ring(2.15, 2.45, tin, Vector3(0, 3.6, 0))
	_tube(2.15, 2.15, 0.1, _clear("5fb4e0", 0.8), Vector3(0, 3.35, 0))
	for i in 11:
		_ball(0.5, _clear("f4fbff", 0.85), Vector3(sin(i * 2.4) * (0.7 + (i % 3) * 0.55), 3.5 + (i % 2) * 0.15, cos(i * 2.4) * (0.7 + (i % 3) * 0.55)), null, Vector3.ONE * (0.7 + (i % 4) * 0.25))
	var duck := _node(Vector3(0.3, 3.7, 0.5))
	_ball(0.7, _skin("ffcf45", "keramik", 0.4), Vector3(0, 0.3, 0), duck, Vector3(0.9, 0.75, 1.15))
	_ball(0.42, _skin("ffcf45", "keramik", 0.4), Vector3(0, 1.0, 0.4), duck)
	_ball(0.18, _skin("f0803a"), Vector3(0, 0.95, 0.82), duck, Vector3(1.2, 0.5, 1.2))
	for side: float in [-1.0, 1.0]:
		_ball(0.06, _glow("150b09", 0.02), Vector3(side * 0.18, 1.12, 0.76), duck)
	_folk[duck] = 3.7
	_moves.append(func(t: float) -> void: duck.rotation = Vector3(sin(t * 1.4) * 0.12, sin(t * 0.4) * 1.4, cos(t * 1.7) * 0.1))
	var broom := _node(Vector3(-3.0, 0, -1.6))
	broom.rotation = Vector3(-0.06, 0.4, -0.12)
	_tube(0.16, 0.16, 11.5, _skin("c99a62", "holz"), Vector3(0, 7.0, 0), broom)
	_box(Vector3(2.6, 0.5, 0.8), _skin("a8402c", "holz"), Vector3(0, 1.7, 0), broom)
	for i in 9:
		_tube(0.13, 0.17, 1.5, _skin("d8b060", "leinen"), Vector3((i - 4) * 0.28, 0.75, 0), broom)
	var pool := _tube(3.0, 3.0, 0.04, _clear("7fc4e8", 0.45), Vector3(1.6, 0.03, 3.0))
	pool.scale.z = 0.6
	Sparkle.steady(self, Vector3(0, 4.0, 0), {"mask": "ring", "color": Color(0.8, 1.1, 1.3, 0.7), "amount": 12, "life": 5.0, "size": 0.7, "speed": 1.1, "spread": 25.0, "area": Vector3(1.6, 0.2, 1.6), "drift": 0.5, "fade_in": 0.2})
	_lamp(Vector3(0, 7.0, 4.0), "a8d8f0", 6.0, 13.0)


## Der Riese ist beim Zeitunglesen eingeschlafen. Ein Zeh schaut aus der Socke.
func _riese() -> void:
	voice = "schnarchen"
	var cover := _skin("6e2f2a", "leinen")
	_box(Vector3(11.0, 5.0, 9.0), cover, Vector3(0, 2.9, -2.0), null, 0.8)
	_box(Vector3(11.0, 11.0, 2.6), cover, Vector3(0, 6.2, -5.6), null, 0.9)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(2.4, 7.0, 9.6), cover, Vector3(side * 5.4, 3.6, -1.8), null, 0.9)
		_tube(1.2, 1.2, 9.4, cover, Vector3(side * 5.4, 7.0, -1.8)).rotation.x = PI / 2.0
	var shirt := _skin("3f6a8c", "leinen")
	var belly := _ball(3.4, shirt, Vector3(0, 7.2, -2.4), null, Vector3(1.05, 0.95, 0.9))
	var paper := _node(Vector3(0, 10.4, -1.6))
	paper.rotation.x = -0.7
	for side: float in [-1.0, 1.0]:
		var sheet := _box(Vector3(3.3, 4.6, 0.08), _skin("d8d0bc", "papier"), Vector3(side * 1.55, 0, 0), paper, 0.02)
		sheet.rotation.y = side * 0.35
		for i in 6:
			_box(Vector3(2.4, 0.13, 0.03), _skin("6a6258", "papier"), Vector3(0, 0.7 - i * 0.42, 0.06), sheet, 0.01)
	_say("ABENDBLATT", Vector3(0, 1.75, 0.55), 0.62, "3a2a22", paper)
	_ball(1.7, _skin("d9a07c", "keramik"), Vector3(0, 11.7, -4.9))
	# Beine nach vorn, die Füße auf dem Hocker
	for side: float in [-1.0, 1.0]:
		_tube(1.0, 1.25, 6.4, _skin("4a4038", "leinen"), Vector3(side * 1.7, 5.4, 2.0)).rotation.x = PI / 2.0 + 0.12
		var foot := _node(Vector3(side * 1.7, 5.0, 5.8))
		var sock := _skin("c8b890" if side < 0.0 else "b0381f", "leinen")
		_ball(1.0, sock, Vector3(0, 0.1, 0), foot, Vector3(0.85, 0.95, 0.75))
		_box(Vector3(1.7, 2.4, 1.1), sock, Vector3(0, 1.0, 0), foot, 0.5)
		_ball(1.0, sock, Vector3(side * -0.08, 2.0, 0), foot, Vector3(1.12, 0.95, 0.7))
		_ball(0.6, _skin("8a7a5c" if side < 0.0 else "7a2418", "leinen"), Vector3(0, 0.05, 0.42), foot, Vector3(1, 1, 0.65))
		_tube(0.95, 1.0, 1.0, _skin("e8dcc0", "leinen"), Vector3(0, -0.1, -0.5), foot).rotation.x = PI / 2.0
		if side < 0.0:
			var toe := _ball(0.42, _skin("e0a888", "keramik"), Vector3(0.45, 2.75, 0.4), foot, Vector3(0.9, 1.1, 0.9))
			_moves.append(func(t: float) -> void: toe.rotation.x = sin(t * 6.0) * 0.35 * maxf(sin(t * 0.7), 0.0))
			_moves.append(func(t: float) -> void: foot.rotation.z = sin(t * 2.2) * 0.12)
		_folk[foot] = 5.0
	_box(Vector3(6.4, 1.6, 3.4), _skin("8a4038", "leinen"), Vector3(0, 3.2, 5.6), null, 0.6)
	for x: float in [-2.5, 2.5]:
		_tube(0.3, 0.2, 2.4, _skin("6e4a30", "holz"), Vector3(x, 1.2, 5.6))
	_moves.append(func(t: float) -> void:
		var breath := sin(t * 1.1)
		belly.scale = Vector3(1.05, 0.95 + breath * 0.05, 0.9 + breath * 0.04)
		paper.position.y = 10.4 + breath * 0.28
		paper.rotation.x = -0.7 + breath * 0.05)
	Efx.steady(self, "zzz", Vector3(1.2, 13.4, -2.0), 3.0)
	_lamp(Vector3(-2.0, 13.5, 5.0), "ffb878", 8.0, 17.0)


## Der Einkauf ist umgekippt. In einem Apfel wohnt schon jemand.
func _einkauf() -> void:
	var straw := _skin("b98a4c", "leinen")
	var basket := _node(Vector3(-1.8, 2.3, -1.4))
	basket.rotation.z = -1.35
	for i in 6:
		_ring(1.75 + i * 0.12, 2.15 + i * 0.12, straw, Vector3(0, -1.6 + i * 0.62, 0), basket)
	_ring(2.2, 2.5, straw, Vector3(0, 1.9, 0), basket).rotation.x = PI / 2.0
	for i in 2:
		var leek := _node(Vector3(1.6, 1.3 + i * 0.7, -1.6 + i * 1.1))
		leek.rotation = Vector3(0, 0.3 - i * 0.5, -1.25)
		_tube(0.34, 0.4, 2.6, _skin("e8ecd8"), Vector3.ZERO, leek)
		for k in 4:
			_box(Vector3(0.5, 2.6, 0.08), _skin("4f8f4c", "papier"), Vector3((k - 1.5) * 0.2, 2.3, 0), leek, 0.03).rotation.z = (k - 1.5) * -0.22
	var bread := _tube(0.62, 0.62, 5.6, _skin("c98a44", "toast"), Vector3(1.4, 0.65, -3.0))
	bread.rotation = Vector3(0, 0.25, PI / 2.0)
	_apple(Vector3(3.6, 0, 1.2), 1.05)
	_apple(Vector3(0.6, 0, 2.7), 0.95, "d8a02a")
	_apple(Vector3(2.0, 0, 3.6), 0.85, "8fae3a")
	_ball(0.9, _skin("a86a8a", "papier"), Vector3(-2.4, 0.8, 2.6), null, Vector3(1, 0.9, 1))
	_tube(0.02, 0.2, 0.6, _skin("d8c0a0", "papier"), Vector3(-2.4, 1.85, 2.6))
	# Der Wurm schaut aus dem Loch und verschwindet wieder.
	_ball(0.26, _skin("3b1610"), Vector3(3.6, 1.35, 2.1), null, Vector3(1, 1, 0.5))
	var worm := _node(Vector3(3.6, 1.35, 1.6))
	for i in 4:
		_ball(0.2, _skin("8fc46a"), Vector3(0, 0.02 * i, i * 0.24), worm)
	_ball(0.27, _skin("a5d880"), Vector3(0, 0.14, 1.0), worm)
	for side: float in [-1.0, 1.0]:
		_ball(0.05, _glow("150b09", 0.02), Vector3(side * 0.1, 0.22, 1.24), worm)
	_folk[worm] = 1.35
	_moves.append(func(t: float) -> void:
		worm.position.z = 0.7 + smoothstep(-0.2, 0.6, sin(t * 0.8)) * 1.0
		worm.rotation.y = sin(t * 1.9) * 0.3)
	# Schnecke auf dem Brot
	var snail := _node(Vector3(1.4, 1.28, -3.0))
	_ball(0.45, _skin("c98a5a", "holz"), Vector3(0, 0.5, 0), snail, Vector3(1, 1, 0.55))
	_ring(0.12, 0.26, _skin("7a4a2c", "holz"), Vector3(0, 0.52, 0.24), snail).rotation.x = PI / 2.0
	_ball(0.24, _skin("d8b890"), Vector3(0.4, 0.14, 0), snail, Vector3(2.6, 0.6, 0.9))
	for side: float in [-1.0, 1.0]:
		_tube(0.03, 0.03, 0.4, _skin("d8b890"), Vector3(0.95, 0.4, side * 0.1), snail)
		_ball(0.06, _glow("150b09", 0.02), Vector3(0.95, 0.62, side * 0.1), snail)
	_moves.append(func(t: float) -> void:
		var along := sin(t * 0.12)
		snail.position = Vector3(1.4 + along * 2.0, 1.28, -3.0 - along * 0.5)
		snail.rotation.y = 0.25 if cos(t * 0.12) > 0.0 else PI + 0.25)
	_lamp(Vector3(0, 6.5, 4.0), "ffc27a", 6.5, 14.0)


## Aus dem Türspalt fällt kaltes Licht. Hier geht es später weiter.
func _kuehlschrank() -> void:
	voice = "frieren"
	var white := _skin("b9ccd6", "keramik", 0.6)
	_box(Vector3(9.0, 21.0, 7.0), white, Vector3(0, 10.9, 0), null, 0.7)
	_box(Vector3(9.05, 0.16, 7.05), _skin("5f7a88"), Vector3(0, 14.6, 0), null, 0.05)
	_box(Vector3(0.22, 13.6, 0.4), _glow("a8e4ff", 3.2), Vector3(4.3, 7.4, 3.55), null, 0.05)
	for spot: Vector2 in [Vector2(-3.4, 11.0), Vector2(-3.4, 17.5)]:
		_box(Vector3(0.4, 2.6, 0.6), _skin("aebcc8", "metall", 0.4, 0.8), Vector3(spot.x, spot.y, 3.9))
	for card: Array in [[Vector2(-0.6, 11.4), "Tür zu!\nEs zieht!", "f0dc8a", 0.05], [Vector2(1.9, 9.0), "Wer schmatzt\nda nachts?", "f2b8a0", -0.08], [Vector2(-1.4, 7.6), "Milch!", "a8d8f0", 0.12]]:
		var note := _node(Vector3(card[0].x, card[0].y, 3.6))
		note.rotation.z = card[3]
		_box(Vector3(2.1, 1.7, 0.05), _skin(card[2], "papier"), Vector3.ZERO, note, 0.02)
		_say(card[1], Vector3(0, -0.1, 0.05), 0.34 if "\n" in card[1] else 0.5, "36140e", note)
		_ball(0.17, _skin("c23b2a", "keramik", 0.4), Vector3(0, 0.75, 0.08), note)
	# Magnete: ein Pinguin, ein Herz, ein Käse
	var magnet := _penguin(Vector3(1.6, 16.0, 3.6), null, "c23b2a", 1.2)
	_moves.append(func(t: float) -> void: magnet.rotation.z = sin(t * 1.6) * 0.1)
	Sparkle.steady(self, Vector3(4.4, 1.0, 4.4), {"mask": "wolke", "color": Color(0.75, 0.92, 1.0, 0.3), "amount": 14, "life": 4.0, "size": 2.6, "speed": 0.9, "spread": 40.0, "area": Vector3(0.4, 0.3, 0.4), "dir": Vector3(0.4, 0.05, 1), "grow": true, "fade_in": 0.3})
	_lamp(Vector3(5.0, 6.0, 5.6), "8fd8ff", 11.0, 16.0)


## Standuhr mit der echten Zeit. Die Maus läuft hinauf und wieder hinunter.
func _uhr() -> void:
	voice = "kuckuck"
	var wood := _skin("7a4228", "holz")
	_box(Vector3(4.6, 2.2, 3.0), wood, Vector3(0, 1.1, 0), null, 0.2)
	_box(Vector3(3.4, 9.0, 2.4), wood, Vector3(0, 6.6, 0), null, 0.2)
	_box(Vector3(4.8, 4.8, 3.0), wood, Vector3(0, 13.2, 0), null, 0.25)
	var top := PrismMesh.new()
	top.size = Vector3(5.4, 1.8, 3.4)
	_put(top, wood, Vector3(0, 16.5, 0), null)
	_box(Vector3(2.4, 7.6, 0.1), _skin("2a1410"), Vector3(0, 6.6, 1.2), null, 0.05)
	var clock := KitchenClock.new()
	clock.position = Vector3(0, 13.3, 1.5)
	clock.scale = Vector3.ONE * 2.7
	add_child(clock)
	var swing := _node(Vector3(0, 10.0, 1.35))
	_tube(0.06, 0.06, 5.0, _skin("d8a95a", "metall", 0.4, 0.8), Vector3(0, -2.5, 0), swing)
	_tube(0.72, 0.72, 0.16, _skin("ffc93c", "metall", 0.35, 0.8), Vector3(0, -5.2, 0), swing).rotation.x = PI / 2.0
	_moves.append(func(t: float) -> void: swing.rotation.z = sin(t * PI) * 0.13)
	var mouse := _node(Vector3(2.0, 2.4, 0.4))
	var inner := _mouse(Vector3.ZERO, mouse, "91a6b2", 1.0)
	inner.rotation = Vector3(-PI / 2.0, 0, 0)
	_moves.append(func(t: float) -> void:
		var part := fmod(t * 0.11, 1.0)
		mouse.position.y = 2.4 + (1.0 - absf(part * 2.0 - 1.0)) * 7.4
		mouse.rotation.y = PI / 2.0
		inner.rotation = Vector3(-PI / 2.0 if part < 0.5 else PI / 2.0, 0, 0))
	_lamp(Vector3(-1.5, 11.0, 5.0), "ffc27a", 6.5, 15.0)


## Im Mülleimer wohnt etwas. Es lüpft den Deckel, wenn keiner schaut.
func _muell() -> void:
	voice = "plopp"
	var tin := _skin("5f7a70", "metall", 0.7, 0.5)
	_tube(2.6, 2.1, 6.4, tin, Vector3(0, 3.2, 0))
	for y: float in [1.4, 3.2, 5.0]:
		_ring(2.2 + y * 0.07, 2.42 + y * 0.07, tin, Vector3(0, y, 0))
	_tube(2.45, 2.45, 0.1, _glow("0c0706", 0.01), Vector3(0, 6.42, 0))
	var lid := _node(Vector3(0, 6.5, -2.4))
	_tube(1.5, 2.8, 0.7, tin, Vector3(0, 0.35, 2.4), lid)
	_ring(0.3, 0.5, tin, Vector3(0, 0.95, 2.4), lid).rotation.x = PI / 2.0
	var eyes := _node(Vector3(0, 6.1, 1.3))
	for side: float in [-1.0, 1.0]:
		_ball(0.42, _glow("f4f0a0", 1.6), Vector3(side * 0.55, 0.5, 0), eyes)
		_ball(0.2, _glow("0c0706", 0.01), Vector3(side * 0.55, 0.5, 0.32), eyes)
	_folk[eyes] = 6.1
	_moves.append(func(t: float) -> void:
		var open := smoothstep(0.1, 0.7, sin(t * 0.7))
		lid.rotation.x = -open * 0.5
		_folk[eyes] = 5.2 + open * 1.0
		eyes.scale.y = 0.08 if fmod(t, 2.7) < 0.12 else 1.0
		eyes.rotation.y = sin(t * 1.3) * 0.5)
	# Bananenschale, Gräte, Papierknäuel
	for i in 4:
		var peel := _ball(0.95, _skin("f0cf4a"), Vector3(3.0, 0.3, 2.0), null, Vector3(0.28, 0.12, 1.0))
		peel.rotation.y = i * TAU / 4.0 + 0.4
		peel.position += Vector3(sin(peel.rotation.y), 0, cos(peel.rotation.y)) * 0.7
	_tube(0.07, 0.07, 2.6, _skin("e8e4d8"), Vector3(-2.6, 0.2, 2.9)).rotation = Vector3(0, 0.4, PI / 2.0)
	for i in 5:
		_tube(0.04, 0.04, 1.0 - i * 0.12, _skin("e8e4d8"), Vector3(-3.4 + i * 0.4, 0.2, 3.2 - i * 0.17)).rotation = Vector3(PI / 2.0, 0.4, 0)
	_ball(0.4, _skin("e8e4d8"), Vector3(-4.0, 0.3, 3.5), null, Vector3(1.2, 0.8, 0.7))
	for i in 3:
		var fly := _ball(0.12, _skin("1c1412"), Vector3.ZERO)
		_moves.append(func(t: float) -> void: fly.position = Vector3(sin(t * 2.3 + i * 2.0) * 2.4, 8.6 + sin(t * 3.7 + i) * 0.8, cos(t * 1.9 + i * 2.0) * 2.0))
	_lamp(Vector3(1.0, 9.0, 5.0), "d8e0a0", 5.5, 13.0)


## Goldfisch im Glas, mit Burg.
func _fisch() -> void:
	voice = "tropfen"
	_stool(6.5, 2.7, "7a4a5c" if int(position.x) % 2 else "6e5a40")
	_ball(2.3, _clear("a8dcf4", 0.08), Vector3(0, 8.6, 0), null, Vector3(1, 0.92, 1))
	_ball(2.15, _clear("1f6c9c", 0.22), Vector3(0, 8.4, 0), null, Vector3(1, 0.78, 1))
	_ring(1.2, 1.5, _clear("d8f0ff", 0.6), Vector3(0, 10.6, 0))
	_ball(1.7, _skin("e0c890", "zucker"), Vector3(0, 6.95, 0), null, Vector3(1, 0.22, 1))
	_box(Vector3(0.9, 0.9, 0.5), _skin("d88a9a", "stein"), Vector3(-0.5, 7.6, -0.4), null, 0.05)
	for x: float in [-0.95, -0.05]:
		_tube(0.2, 0.22, 1.4, _skin("d88a9a", "stein"), Vector3(x, 7.8, -0.4))
		_tube(0.0, 0.3, 0.45, _skin("6fa6c9"), Vector3(x, 8.7, -0.4))
	var fish := _node(Vector3.ZERO)
	_ball(0.46, _glow("ff8a2a", 0.5), Vector3.ZERO, fish, Vector3(0.6, 0.9, 1.2))
	var tail := _ball(0.36, _glow("ffb04a", 0.5), Vector3(0, 0, -0.75), fish, Vector3(0.14, 1.1, 0.9))
	for side: float in [-1.0, 1.0]:
		_ball(0.09, _glow("0c0706", 0.01), Vector3(side * 0.22, 0.12, 0.34), fish)
	_folk[fish] = 8.6
	_moves.append(func(t: float) -> void:
		var turn := t * 0.7
		fish.position.x = sin(turn) * 1.25
		fish.position.z = cos(turn) * 1.05
		_folk[fish] = 8.7 + sin(t * 0.9) * 0.4
		fish.rotation.y = turn + PI / 2.0
		tail.rotation.y = sin(t * 9.0) * 0.5)
	Sparkle.steady(self, Vector3(0.7, 7.4, 0.2), {"mask": "ring", "color": Color(0.9, 1.1, 1.3, 0.8), "amount": 7, "life": 2.2, "size": 0.26, "speed": 1.1, "spread": 6.0, "area": Vector3(0.15, 0, 0.15), "fade_in": 0.2})
	_lamp(Vector3(0, 9.0, 3.4), "7fd0f4", 4.0, 12.0)


## Waschmaschine im Schleudergang, darüber die Sockenleine.
func _waschen() -> void:
	voice = "rollen"
	var body := _node(Vector3(-1.0, 0, -0.8))
	_box(Vector3(7.0, 8.4, 6.0), _skin("c4ced4", "keramik", 0.6), Vector3(0, 4.3, 0), body, 0.4)
	_ring(1.9, 2.5, _skin("8fa4b0", "metall", 0.5, 0.6), Vector3(0, 4.0, 3.05), body).rotation.x = PI / 2.0
	var drum := _node(Vector3(0, 4.0, 2.75), body)
	_tube(2.0, 2.0, 0.3, _skin("26343c", "metall"), Vector3.ZERO, drum).rotation.x = PI / 2.0
	for i in 5:
		_ball(0.7, _skin(["c23b2a", "4b8fc8", "ffcf45", "e8e4d8", "5fae6e"][i], "leinen"), Vector3(sin(i * TAU / 5.0), cos(i * TAU / 5.0), 0.12) * Vector3(1.15, 1.15, 1), drum, Vector3(1.1, 0.8, 0.4))
	_tube(1.95, 1.95, 0.1, _clear("a8dcf4", 0.09), Vector3(0, 4.0, 3.2), body).rotation.x = PI / 2.0
	_box(Vector3(2.0, 0.8, 0.1), _skin("26343c"), Vector3(1.9, 7.4, 3.0), body, 0.05)
	var time := _say("0:13", Vector3(1.9, 7.4, 3.1), 0.55, "8affb0", body)
	_folk[drum] = 4.0
	_moves.append(func(t: float) -> void:
		drum.rotation.z = -t * 3.4
		body.rotation.z = sin(t * 31.0) * 0.006 * (1.0 + sin(t * 0.5))
		time.text = "0:%02d" % (59 - int(t) % 60))
	# Leine mit Socken, eine hat keinen Partner
	for x: float in [-5.4, 5.4]:
		_tube(0.2, 0.24, 11.6, _skin("8f5543", "holz"), Vector3(x, 5.8, -4.6))
	_tube(0.05, 0.05, 10.8, _skin("e8e4d8"), Vector3(0, 11.0, -4.6)).rotation.z = PI / 2.0
	for i in 6:
		var sock := _node(Vector3(-4.2 + i * 1.65, 11.0, -4.6))
		var wool := _skin(["c23b2a", "c23b2a", "4b8fc8", "4b8fc8", "5fae6e", "ffcf45"][i], "leinen")
		_box(Vector3(0.75, 1.9, 0.3), wool, Vector3(0, -1.0, 0), sock, 0.14)
		_box(Vector3(1.25, 0.7, 0.3), wool, Vector3(0.26, -2.0, 0), sock, 0.14)
		_moves.append(func(t: float) -> void: sock.rotation = Vector3(sin(t * 1.5 + i) * 0.18, 0, sin(t * 1.1 + i * 0.7) * 0.07))
	_lamp(Vector3(1.0, 7.5, 6.5), "a8d0f0", 7.0, 15.0)


## Vergessenes Spielzeug. Der Blechroboter dreht noch seine Runden.
func _spielzeug() -> void:
	voice = "klick"
	var bear := _node(Vector3(-2.2, 0, -1.2))
	bear.rotation.y = 0.35
	var plush := _skin("a8703c", "leinen")
	_ball(1.7, plush, Vector3(0, 1.6, 0), bear, Vector3(1, 1.05, 0.9))
	_ball(1.2, plush, Vector3(0, 3.8, 0.1), bear)
	_ball(0.5, _skin("d8b080", "leinen"), Vector3(0, 3.55, 1.05), bear, Vector3(1.1, 0.85, 0.7))
	_ball(0.17, _skin("2a1410", "keramik", 0.3), Vector3(0, 3.75, 1.42), bear)
	for side: float in [-1.0, 1.0]:
		_ball(0.45, plush, Vector3(side * 0.9, 4.75, 0), bear, Vector3(1, 1, 0.5))
		_ball(0.14, _skin("1c0f0c", "keramik", 0.2), Vector3(side * 0.42, 4.1, 1.08), bear)
		_ball(0.62, plush, Vector3(side * 1.0, 0.6, 1.5), bear, Vector3(0.9, 0.9, 1.6))
		_ball(0.5, plush, Vector3(side * 1.65, 2.1, 0.5), bear, Vector3(0.8, 1.6, 0.8)).rotation.z = side * 0.6
	_ring(0.75, 1.05, _skin("c23b2a", "leinen"), Vector3(0, 2.75, 0.1), bear)
	_folk[bear] = 0.0
	for i in 5:
		var at: Vector3 = [Vector3(2.2, 0.7, -2.0), Vector3(3.8, 0.7, -1.7), Vector3(3.0, 2.1, -1.9), Vector3(4.6, 0.7, 0.6), Vector3(0.6, 0.7, 2.8)][i]
		var block := _box(Vector3.ONE * 1.4, _skin(["c23b2a", "4b8fc8", "ffcf45", "5fae6e", "e8813a"][i], "holz"), at)
		block.rotation.y = i * 0.6
		_say("MAUSE"[i], Vector3(0, 0, 0.73), 0.9, "f8f0e0", block)
	var robot := _node(Vector3.ZERO)
	var tin := _skin("7fb0c4", "metall", 0.5, 0.6)
	_box(Vector3(1.0, 1.1, 0.7), tin, Vector3(0, 1.15, 0), robot)
	_box(Vector3(0.8, 0.65, 0.6), tin, Vector3(0, 2.1, 0), robot)
	for side: float in [-1.0, 1.0]:
		_ball(0.12, _glow("ffd040", 3.0), Vector3(side * 0.2, 2.15, 0.3), robot)
		_box(Vector3(0.25, 0.9, 0.3), tin, Vector3(side * 0.68, 1.2, 0), robot, 0.06)
		_box(Vector3(0.34, 0.6, 0.5), tin, Vector3(side * 0.27, 0.3, 0), robot, 0.06)
	var key := _node(Vector3(0, 1.3, -0.5), robot)
	_ring(0.16, 0.32, _skin("ffc93c", "metall", 0.4, 0.8), Vector3(-0.25, 0, 0), key).rotation.x = PI / 2.0
	_ring(0.16, 0.32, _skin("ffc93c", "metall", 0.4, 0.8), Vector3(0.25, 0, 0), key).rotation.x = PI / 2.0
	_moves.append(func(t: float) -> void:
		var turn := t * 0.45
		robot.position = Vector3(sin(turn) * 2.0 + 2.0, 0, cos(turn) * 1.4 + 2.6)
		robot.rotation = Vector3(0, turn + PI / 2.0, sin(t * 6.0) * 0.09)
		key.rotation.z = -t * 2.5)
	_lamp(Vector3(1.0, 6.5, 4.0), "ffc27a", 6.5, 14.0)


## Backstube: Teig, Mehl und Lebkuchenleute, die nicht auf dem Blech bleiben.
func _backen() -> void:
	var wood := _skin("9a6a48", "holz")
	_box(Vector3(10.0, 0.6, 6.4), wood, Vector3(0, 5.6, 0))
	for x: float in [-4.4, 4.4]:
		for z: float in [-2.6, 2.6]:
			_tube(0.36, 0.3, 5.4, wood, Vector3(x, 2.7, z))
	_tube(1.9, 1.1, 1.7, _skin("d8c0a0"), Vector3(-2.8, 6.75, -0.6))
	_ball(1.7, _skin("f0dca8", "zucker"), Vector3(-2.8, 7.4, -0.6), null, Vector3(1, 0.4, 1))
	var whisk := _node(Vector3(-2.8, 7.4, -0.6))
	_tube(0.12, 0.12, 2.6, _skin("aebcc8", "metall", 0.4, 0.8), Vector3(0.5, 1.8, 0), whisk).rotation.z = -0.3
	for i in 3:
		_ring(0.4, 0.48, _skin("aebcc8", "metall", 0.4, 0.8), Vector3(0.05, 0.4, 0), whisk).rotation = Vector3(PI / 2.0, i * PI / 3.0, 0)
	_moves.append(func(t: float) -> void: whisk.rotation.y = t * 2.6)
	_box(Vector3(1.9, 2.9, 1.3), _skin("e4dcc8", "papier"), Vector3(3.6, 7.35, -1.6), null, 0.25)
	_say("MEHL", Vector3(3.6, 7.4, -0.9), 0.6, "a8402c")
	_ball(1.3, _skin("f4f0e6", "zucker"), Vector3(2.0, 5.95, -0.8), null, Vector3(1.4, 0.3, 1))
	for i in 3:
		_ball(0.42, _skin("ecd0b0"), Vector3(-0.6 + i * 0.75, 6.35, -2.2), null, Vector3(1, 1.25, 1))
	for i in 5:
		var man := _node(Vector3(-2.2 + i * 1.15, 5.95, 1.7))
		var cookie := _skin("a8622c", "toast")
		_ball(0.36, cookie, Vector3(0, 1.35, 0), man, Vector3(1, 1, 0.4))
		_ball(0.42, cookie, Vector3(0, 0.72, 0), man, Vector3(1, 1.15, 0.36))
		for side: float in [-1.0, 1.0]:
			_ball(0.18, cookie, Vector3(side * 0.24, 0.2, 0), man, Vector3(1, 1.7, 0.7))
			_ball(0.17, cookie, Vector3(side * 0.5, 0.95, 0), man, Vector3(1.8, 0.8, 0.7)).rotation.z = side * 0.5
			_ball(0.05, _skin("fdf6ea"), Vector3(side * 0.13, 1.42, 0.15), man)
		_ball(0.06, _skin("c8202e"), Vector3(0, 0.75, 0.17), man)
		_ball(0.06, _skin("5fae6e"), Vector3(0, 0.95, 0.16), man)
		_folk[man] = 5.95
		_moves.append(func(t: float) -> void:
			man.rotation = Vector3(0, sin(t * 1.6) * 0.5, sin(t * 3.2 + i * PI) * 0.2)
			_folk[man] = 5.95 + absf(sin(t * 3.2 + i)) * 0.14)
	_box(Vector3(6.4, 0.12, 2.0), _skin("4a4644", "metall", 0.6, 0.5), Vector3(0, 5.94, 1.7), null, 0.04)
	Sparkle.steady(self, Vector3(1.0, 6.6, -0.6), {"mask": "wolke", "color": Color(1, 0.98, 0.94, 0.14), "amount": 8, "life": 4.0, "size": 2.0, "speed": 0.5, "area": Vector3(2, 0.2, 1), "grow": true, "fade_in": 0.3})
	_lamp(Vector3(0, 10.0, 4.0), "ffc27a", 7.5, 14.0)


## Zimmerpflanze mit Gießkanne, Marienkäfern und einem Gartenzwerg.
func _garten() -> void:
	_tube(2.4, 1.7, 3.6, _skin("b5654a", "stein", 1.3), Vector3(-0.8, 1.8, -0.8))
	_ring(2.2, 2.7, _skin("c47658", "stein", 1.3), Vector3(-0.8, 3.6, -0.8))
	_tube(2.2, 2.2, 0.1, _skin("3b211c", "zucker"), Vector3(-0.8, 3.5, -0.8))
	for i in 9:
		var stem := _node(Vector3(-0.8, 3.5, -0.8))
		stem.rotation = Vector3(0, i * 2.4, 0)
		var lean := _node(Vector3.ZERO, stem)
		lean.rotation.x = 0.2 + (i % 4) * 0.2
		var long := 5.0 + (i * 7 % 4) * 0.9
		_tube(0.07, 0.12, long, _skin("4f8f4c"), Vector3(0, long / 2.0, 0), lean)
		var leaf := _ball(1.1, _skin(["4f9a5c", "3f8a50", "5fae5e"][i % 3], "keramik", 0.8), Vector3(0, long, 0.5), lean, Vector3(0.75, 0.09, 1.25))
		leaf.rotation.x = 0.5
		_moves.append(func(t: float) -> void: lean.rotation.z = sin(t * 0.9 + i) * 0.05)
	for i in 3:
		var bug := _node(Vector3.ZERO)
		_ball(0.3, _skin("c8202e", "keramik", 0.3), Vector3(0, 0.12, 0), bug, Vector3(0.9, 0.7, 1.1))
		_ball(0.15, _skin("1c0f0c"), Vector3(0, 0.12, 0.3), bug)
		_folk[bug] = 0.0
		_moves.append(func(t: float) -> void:
			var turn := t * 0.35 + i * 0.35
			bug.position = Vector3(-0.8 + sin(turn) * 2.45, 3.86, -0.8 + cos(turn) * 2.45)
			_folk[bug] = 3.86
			bug.rotation.y = turn + PI / 2.0)
	var can := _node(Vector3(2.7, 0, 1.4))
	_tube(1.1, 1.25, 2.0, _skin("4f8f86", "metall", 0.6, 0.4), Vector3(0, 1.0, 0), can)
	_tube(0.14, 0.24, 2.6, _skin("4f8f86", "metall", 0.6, 0.4), Vector3(1.7, 1.5, 0), can).rotation.z = -0.8
	_ring(0.75, 0.95, _skin("4f8f86", "metall", 0.6, 0.4), Vector3(-1.1, 1.3, 0), can).rotation.x = PI / 2.0
	var gnome := _node(Vector3(-3.0, 0, 2.6))
	_tube(0.5, 0.7, 1.2, _skin("3f6a8c", "stein"), Vector3(0, 0.6, 0), gnome)
	_ball(0.45, _skin("e0a888"), Vector3(0, 1.5, 0), gnome)
	_ball(0.42, _skin("f2efe6", "leinen"), Vector3(0, 1.25, 0.22), gnome, Vector3(1, 1.3, 0.7))
	_tube(0.02, 0.5, 1.4, _skin("c23b2a", "leinen"), Vector3(0, 2.4, 0), gnome)
	_ball(0.11, _skin("d87a6a"), Vector3(0, 1.52, 0.46), gnome)
	_folk[gnome] = 0.0
	_lamp(Vector3(1.0, 8.0, 5.0), "d8e0a0", 6.0, 14.0)
