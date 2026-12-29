class_name LensNook
extends Nook
## Eislinse: Eiswürfel friert den Ring zur Linse, Funke ist selbst die Lampe dahinter.
## Je nachdem, wo Funke steht, zeigt das Tuch Form, Guss oder Streusel des gesuchten Kekses.

const FROST_TIME := 7.0
const STANDS := [-1.45, 0.0, 1.45]
const GLAZE := [Color("ff8fb0"), Color("8fe6c4")]
const DOTS := [3, 5]
const COOKIES := [Vector3(-1.75, 0.02, 7.9), Vector3(-0.35, 0.02, 7.9), Vector3(1.05, 0.02, 7.9), Vector3(2.45, 0.02, 7.9),
	Vector3(-1.75, 0.02, 9.7), Vector3(-0.35, 0.02, 9.7), Vector3(1.05, 0.02, 9.7), Vector3(2.45, 0.02, 9.7)]

## Keks je Platz, als Zahl aus drei Bits: Form, Guss, Streusel.
var cookies: Array[int] = []
var wanted := 0
var lens: RiddlePart
var plates: Array[RiddlePart] = []
var _frost := 0.0
var _ice: StandardMaterial3D
var _views: Array[Node3D] = []
var _glow: Sprite3D
var _models: Array[Node3D] = []
var _clear := [0.0, 0.0, 0.0]


func goal() -> Array:
	return ["Acht Kekse, ein leerer Ring und ein weißes Tuch. Das Tuch wirkt so dunkel.", "Acht Kekse, ein leerer Ring und ein weißes Tuch. Dem Ring fehlt das Glas."]


func hints() -> Array:
	return [
		["Wer von euch leuchtet eigentlich? Stell dich mal zwischen Ring und Kekse.", "Klar, rund und durchsichtig: Woraus könntest du eine Linse machen?"],
		["Eiswürfel macht aus dem Ring eine Linse. Lauf dahinter langsam nach links und rechts.", "Halte den Ring mit {kraft} gefroren, während Funke dahinter hin und her läuft."],
		["Das Tuch zeigt Form, Guss und Zahl der Streusel. Nur ein Keks passt: beide zusammen {kraft}!", "Das Tuch zeigt Form, Guss und Zahl der Streusel. Nur ein Keks passt: beide zusammen {kraft}!"],
	]


func _build() -> void:
	middle = Vector3(0, 0, 6.0)
	reach = 5.6
	var wood := Stoff.paint(Color("7a5aa0"), "holz", 0.8)
	Shapes.add(self, Shapes.box(Vector3(4.5, 3.3, 0.04)), Stoff.paint(Color("a9a3c4"), "papier", 1.4, 1.4), Vector3(0, 3.0, 0.29))
	Shapes.add(self, Shapes.tube(0.08, 0.08, 4.9), wood, Vector3(0, 4.7, 0.36)).rotation.z = PI / 2.0
	_glow = picture(self, "punkt", Vector3(0, 2.9, 0.34), 2.6, Color(1.0, 0.7, 0.4, 0.0))
	for i in 3:
		var view := Node3D.new()
		view.position = Vector3(0, 2.95, 0.37)
		add_child(view)
		_views.append(view)
	lens = RiddlePart.make(self, Vector3(0, 0.02, 2.7), Vector3(1.9, 0.4, 1.7), [C], 0.35)
	lens.hit.connect(func(_power: Reaction.Power) -> void: _freeze())
	Shapes.add(lens, Shapes.tube(0.35, 0.5, 0.16), Stoff.paint(Color("d8a95a"), "metall", 1.0, 0.6, 0.6), Vector3(0, 0.08, 0))
	Shapes.add(lens, Shapes.tube(0.07, 0.07, 0.7), Stoff.paint(Color("d8a95a"), "metall", 1.0, 0.6, 0.6), Vector3(0, 0.45, 0))
	Shapes.add(lens, Shapes.ring(0.62, 0.78), Stoff.paint(Color("d8a95a"), "metall", 1.0, 0.6, 0.6), Vector3(0, 1.5, 0)).rotation.x = PI / 2.0
	_ice = Shapes.paint(Color(0.7, 0.93, 1.0, 0.0), 0.05, 0.5)
	_ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var disc := Shapes.add(lens, Shapes.ball(0.64), _ice, Vector3(0, 1.5, 0))
	disc.scale.z = 0.28
	Shapes.add(self, Shapes.box(Vector3(6.2, 0.1, 3.7)), Stoff.paint(Color("5f6590"), "metall", 1.6, 0.7, 0.5), Vector3(0.35, 0.02, 8.8))
	for i in 8:
		var plate := RiddlePart.make(self, COOKIES[i], Vector3(1.3, 0.4, 1.6), [H, C])
		together(plate, pick.bind(i))
		var model := Node3D.new()
		model.position.y = 0.06
		plate.add_child(model)
		_models.append(model)
		plates.append(plate)


func _restart() -> void:
	_frost = 0.0
	cookies.assign(range(8))
	for i in 8:
		var other := _random.randi_range(i, 7)
		var kept := cookies[i]
		cookies[i] = cookies[other]
		cookies[other] = kept
	wanted = _random.randi() % 8
	for i in 8:
		_empty(_models[i])
		_models[i].add_child(cookie(cookies[i]))
	for view in _views:
		_empty(view)
	var paper := Shapes.paint(Color("ffe2a8"), 1.0, 1.0)
	Shapes.add(_views[0], Shapes.slab(_outline(wanted, 1.15), 0.03), paper).rotation.x = PI / 2.0
	Shapes.add(_views[1], Shapes.slab(_blob(1.1), 0.03), Shapes.paint(GLAZE[wanted >> 1 & 1], 1.0, 0.9)).rotation.x = PI / 2.0
	for at in _sprinkles(DOTS[wanted >> 2 & 1], 0.75):
		Shapes.add(_views[2], Shapes.ball(0.2), paper, Vector3(at.x, -at.y, 0)).scale.z = 0.15


func _empty(node: Node3D) -> void:
	for old in node.get_children():
		old.queue_free()


static func _outline(number: int, size: float) -> PackedVector2Array:
	return Shapes.star(size) if number & 1 == 0 else Shapes.heart(size * 0.85)


## Heruntergelaufener Zuckerguss.
static func _blob(size: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 40:
		var turn := i * TAU / 40.0
		points.append(Vector2.from_angle(turn) * size * (0.85 + 0.15 * sin(turn * 7.0)))
	return points


static func _sprinkles(count: int, wide: float) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for i in count:
		found.append(Vector2.UP.rotated(i * TAU / count) * wide)
	return found


static func cookie(number: int) -> Node3D:
	var model := Node3D.new()
	Shapes.add(model, Shapes.slab(_outline(number, 0.78), 0.16), Stoff.paint(Color("b97a42"), "toast", 0.8))
	Shapes.add(model, Shapes.slab(_outline(number, 0.62), 0.06), Stoff.paint(GLAZE[number >> 1 & 1], "keramik", 0.8, 0.6), Vector3(0, 0.15, 0))
	for at in _sprinkles(DOTS[number >> 2 & 1], 0.27):
		Shapes.add(model, Shapes.ball(0.085), Shapes.paint(Color("5a2150"), 0.5), Vector3(at.x, 0.23, at.y - 0.02))
	return model


func is_frosted() -> bool:
	return _frost > 0.5


func _freeze() -> void:
	if solved:
		return
	if _frost < FROST_TIME - 2.0:
		Efx.burst(self, "gefrieren", lens.global_position + Vector3.UP * 1.4, 0.5)
		Sfx.play("frieren", -5.0)
	_frost = FROST_TIME


func pick(number: int) -> void:
	if solved:
		return
	if cookies[number] == wanted:
		middle = plates[number].position
		_models[number].visible = false
		Efx.burst(self, "aufschlag", plates[number].global_position, 0.6)
		Sfx.play("knacken")
		solve()
		return
	Sfx.play("falsch", -3.0)
	Efx.burst(self, "staub", plates[number].global_position, 0.8)
	_restart()


func reset() -> void:
	middle = Vector3(0, 0, 6.0)
	for model in _models:
		model.visible = true
	super()


func _work(delta: float) -> void:
	_frost = maxf(_frost - delta, 0.0)
	var ice := clampf(_frost / 1.5, 0.0, 1.0)
	_ice.albedo_color.a = ice * 0.55
	var lamp: Player = null
	for p: Player in _players():
		if p.kind == Player.Kind.FUNKE:
			lamp = p
	var at := lamp.global_position - global_position if lamp != null else Vector3.ZERO
	var behind := lamp != null and at.z > 3.0 and at.z < 7.4 and absf(at.x) < 2.4
	# Ohne Linse nur ein warmer, unscharfer Fleck, der gegenläufig mitwandert.
	_glow.modulate.a = move_toward(_glow.modulate.a, 0.75 * (1.0 - ice * 0.7) if behind else 0.0, delta * 2.0)
	_glow.position.x = clampf(-at.x * 0.8, -1.2, 1.2)
	for i in 3:
		var wish := ice * clampf(1.6 - absf(at.x - STANDS[i]) / 0.5, 0.0, 1.0) if behind else 0.0
		if wish > 0.6 and _clear[i] <= 0.6:
			Sfx.play("hinweis", -8.0)
			_progress()
		_clear[i] = move_toward(_clear[i], wish, delta * 3.0)
		_views[i].scale = Vector3(maxf(_clear[i], 0.02), maxf(_clear[i], 0.02), 1.0)
		_views[i].visible = _clear[i] > 0.02
		_views[i].position.x = clampf((STANDS[i] - at.x) * 1.2, -0.9, 0.9)


func _after(_delta: float) -> void:
	_glow.modulate.a = 0.0
	for view in _views:
		view.visible = false
