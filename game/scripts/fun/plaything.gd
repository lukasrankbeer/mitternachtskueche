class_name Plaything
extends Node3D
## Kleinkram, der antwortet, wenn man ihn anrempelt oder anleuchtet. Hält niemanden auf und zählt nirgends.

enum What { BELL, FLOWER, SALT, DOMINOES, TEALIGHT, TOP, GLASS, BEAR, FLOUR, COIN, PENGUIN, CHIMES }

const WARM: Array[What] = [What.BELL, What.FLOWER, What.SALT, What.DOMINOES, What.TEALIGHT, What.TOP, What.GLASS, What.BEAR, What.FLOUR, What.COIN]
const ICY: Array[What] = [What.PENGUIN, What.CHIMES, What.GLASS, What.BEAR, What.TOP, What.TEALIGHT, What.FLOUR, What.PENGUIN]
const SIGHT := 34.0

@export var what := What.BELL
## Farbe, Tonhöhe und Laune.
@export var number := 0
var touches := 0
var lit := false
var _body: Node3D
var _parts: Array[Node3D] = []
var _tilt := Feder.new(2.4, 0.16)
var _near := false
var _wait := 0.0
var _go := 0.0
var _open := 0.0
var _clock := 0.0
var _flame: Node3D
var _lamp: OmniLight3D


static func make(kind: What, at: Vector3, seed_number := 0) -> Plaything:
	var toy := Plaything.new()
	toy.what = kind
	toy.number = seed_number
	toy.position = at
	return toy


func _ready() -> void:
	add_to_group("playthings")
	_body = Node3D.new()
	add_child(_body)
	match what:
		What.BELL: _build_bell()
		What.FLOWER: _build_flower()
		What.SALT: _build_salt()
		What.DOMINOES: _build_dominoes()
		What.TEALIGHT: _build_tealight()
		What.TOP: _build_top()
		What.GLASS: _build_glass()
		What.BEAR: _build_bear()
		What.FLOUR: _build_flour()
		What.COIN: _build_coin()
		What.PENGUIN: _build_penguin()
		What.CHIMES: _build_chimes()
	for part: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		part.visibility_range_end = SIGHT + 4.0


func reach() -> float:
	return {What.DOMINOES: 0.75, What.FLOUR: 0.7, What.FLOWER: 1.7, What.TEALIGHT: 1.25, What.CHIMES: 0.8}.get(what, 0.62)


func _physics_process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_to(global_position) > SIGHT:
		return
	_clock += delta
	_wait = maxf(_wait - delta, 0.0)
	var who: Player = null
	for p: Player in get_tree().get_nodes_in_group("players"):
		var way := p.global_position - global_position
		if absf(way.y) < 1.1 and Vector2(way.x, way.z).length() < reach() and not p.fallen:
			who = p
	if who != null and _wait <= 0.0 and (not _near or what == What.TEALIGHT):
		_touch(who)
	_near = who != null
	_open = move_toward(_open, 1.0 if _near else 0.0, delta * (2.6 if _near else 0.7))
	_go = maxf(_go - delta, 0.0)
	_live(delta)


func _touch(p: Player) -> void:
	if what == What.TEALIGHT:
		_light_up(p.kind == Player.Kind.FUNKE)
		return
	touches += 1
	_wait = 0.4
	var away := (global_position - p.global_position).slide(Vector3.UP).normalized()
	var push := Vector3(away.z, 0, -away.x)
	_tilt.nudge(push * 5.0)
	match what:
		What.BELL:
			Sfx.tune("ton5", -4.0)
			Efx.burst(self, "stern", global_position + Vector3.UP * 0.6, 0.7)
		What.FLOWER:
			Sfx.play("wusch", -20.0)
		What.SALT:
			Sfx.play("klick", -8.0)
			Efx.burst(self, "staub", global_position + Vector3.UP * 0.9, 0.9)
			if touches % 2 == 1:
				p.figure.call_out("Hatschi!")
		What.DOMINOES:
			_wait = 5.0
			_go = 5.0
			_body.scale.z = -1.0 if to_local(p.global_position).z > 0.0 else 1.0
			Sfx.play("klick", -6.0)
		What.TOP:
			_go = 4.0
			Sfx.play("wusch", -14.0)
		What.GLASS:
			Sfx.tune("ton%d" % (number % 5 + 1), -6.0)
			Efx.burst(self, "noten", global_position + Vector3.UP * 1.1, 0.5)
		What.BEAR:
			_go = 0.7
			Sfx.play("piep", -12.0)
		What.FLOUR:
			Sfx.play("landen", -12.0)
			Efx.burst(self, "schneeplatz" if number % 2 else "staub", global_position + Vector3.UP * 0.2, 1.3)
		What.COIN:
			_go = 0.9
			_wait = 1.2
			Sfx.play("klick", -4.0)
		What.PENGUIN:
			_go = 1.6
			_wait = 1.8
			Sfx.play("quak", -12.0)
		What.CHIMES:
			_go = 1.2
			for i in 3:
				get_tree().create_timer(i * 0.12, false).timeout.connect(Sfx.tune.bind("ton%d" % ((number + i * 2) % 5 + 1), -9.0))
			Efx.burst(self, "stern", global_position + Vector3.UP * 0.8, 0.5)


## Funke zündet das Teelicht im Vorbeigehen an, Eiswürfel lässt es ausgehen.
func _light_up(on: bool) -> void:
	if lit == on:
		return
	lit = on
	touches += 1
	_flame.visible = on
	_lamp.visible = on
	Sfx.play("gas" if on else "zischen", -18.0)
	Efx.burst(self, "funken" if on else "dampf", global_position + Vector3.UP * 0.4, 0.5)


func _live(delta: float) -> void:
	var lean := _tilt.follow(Vector3.ZERO, delta)
	match what:
		What.DOMINOES:
			for i in _parts.size():
				# Einer nach dem anderen fällt um, später stehen sie wieder auf.
				var age := 5.0 - _go - i * 0.09
				_parts[i].rotation.x = 1.2 * smoothstep(0.0, 0.16, age) * (1.0 - smoothstep(3.6, 4.2, age)) if _go > 0.0 else 0.0
		What.TOP:
			var speed := _go / 4.0
			_body.rotation.y += delta * 26.0 * speed
			var lazy := (1.0 - speed) * 0.42
			_parts[0].rotation = Vector3(sin(_clock * 6.0), 0, cos(_clock * 6.0)) * lazy * (1.0 if speed > 0.0 else 0.0) + (Vector3(0.42, 0, 0) if speed <= 0.0 else Vector3.ZERO)
		What.COIN:
			var up := sin(clampf(1.0 - _go / 0.9, 0.0, 1.0) * PI)
			_body.position.y = up * 1.5
			_body.rotation.x = (0.9 - _go) * 21.0 if _go > 0.0 else 0.0
		What.FLOWER:
			for i in _parts.size():
				_parts[i].rotation.x = lerpf(0.15, 1.25, smoothstep(0.0, 1.0, _open))
			_body.rotation = Vector3(sin(_clock * 0.9 + number) * 0.05, 0, cos(_clock * 1.1) * 0.05) + lean * 0.3
		What.TEALIGHT:
			_lamp.light_energy = 1.1 + 0.25 * sin(_clock * 11.0) + 0.15 * sin(_clock * 23.0)
		What.BEAR, What.PENGUIN:
			_body.position.y = absf(sin(_go * 9.0)) * minf(_go, 0.6) * 0.9
			_body.rotation = lean * 0.4 + Vector3(0, sin(_go * 6.0) * 0.8 * minf(_go, 1.0), 0)
		What.CHIMES:
			for i in _parts.size():
				_parts[i].rotation = Vector3(sin(_clock * 8.0 + i) * 0.5 * _go / 1.2 + sin(_clock * 1.2 + i) * 0.04, 0, lean.z * 0.3)
		What.FLOUR:
			_body.scale = Vector3(1.0 + _open * 0.25, 1.0 - _open * 0.55, 1.0 + _open * 0.25)
		_:
			_body.rotation = lean * 0.55


func _tone(all: Array) -> Color:
	return Color(all[number % all.size()])


func _add(mesh: Mesh, skin: Material, at: Vector3, home: Node3D = null) -> MeshInstance3D:
	return Shapes.add(home if home != null else _body, mesh, skin, at)


func _build_bell() -> void:
	var gold := Stoff.paint(Color("ffc93c"), "metall", 0.8, 0.35, 0.85)
	_add(Shapes.tube(0.4, 0.44, 0.1), Stoff.paint(Color("2a2422"), "holz", 0.6), Vector3(0, 0.05, 0))
	_add(Shapes.ball(0.36), gold, Vector3(0, 0.14, 0)).scale.y = 0.85
	_add(Shapes.tube(0.05, 0.05, 0.12), gold, Vector3(0, 0.48, 0))
	_add(Shapes.ball(0.08), Stoff.paint(Color("c23b2a"), "keramik", 0.5, 0.4), Vector3(0, 0.55, 0))


## Blume im Fingerhut. Sie öffnet sich, wenn jemand näher kommt.
func _build_flower() -> void:
	_add(Shapes.tube(0.26, 0.2, 0.36), Stoff.paint(Color("b4c6d0"), "metall", 0.6, 0.5, 0.7), Vector3(0, 0.18, 0), self)
	_add(Shapes.tube(0.03, 0.04, 0.6), Stoff.paint(Color("4f9a4c"), "papier", 0.5), Vector3(0, 0.62, 0))
	for side: float in [-1.0, 1.0]:
		var leaf := _add(Shapes.ball(0.14), Stoff.paint(Color("5fae5e"), "papier", 0.5), Vector3(side * 0.14, 0.52, 0))
		leaf.scale = Vector3(1.2, 0.2, 0.6)
		leaf.rotation.z = side * 0.5
	_add(Shapes.ball(0.09), Shapes.paint(Color("ffd34a"), 0.5, 0.9), Vector3(0, 0.95, 0))
	var skin := Stoff.paint(_tone(["f0607a", "f4a03a", "b46ad0", "f4efe6", "5cb0f0"]), "papier", 0.5)
	for i in 7:
		var petal := Node3D.new()
		petal.position = Vector3(0, 0.93, 0)
		petal.rotation.y = i * TAU / 7.0
		petal.rotation_order = EULER_ORDER_YXZ
		_body.add_child(petal)
		_add(Shapes.ball(0.16), skin, Vector3(0, 0.17, 0.02), petal).scale = Vector3(0.7, 1.15, 0.25)
		_parts.append(petal)


func _build_salt() -> void:
	_add(Shapes.tube(0.26, 0.34, 0.7), Shapes.paint(Color(0.85, 0.93, 1.0, 0.55), 0.05), Vector3(0, 0.36, 0))
	_add(Shapes.tube(0.22, 0.3, 0.42), Stoff.paint(Color("f4f0e6") if number % 2 else Color("3a2f2c"), "zucker", 0.6), Vector3(0, 0.24, 0))
	_add(Shapes.ball(0.28), Stoff.paint(Color("b4c6d0"), "metall", 0.6, 0.4, 0.8), Vector3(0, 0.72, 0)).scale.y = 0.7
	for i in 5:
		_add(Shapes.ball(0.025), Shapes.paint(Color("2a2422")), Vector3(sin(i * TAU / 5.0) * 0.1, 0.9, cos(i * TAU / 5.0) * 0.1))
	var sign := Riddle.sign_text(_body, "S" if number % 2 else "P", Vector3(0, 0.36, 0.33), 0.3, Color("36140e"))
	sign.outline_size = 0


func _build_dominoes() -> void:
	var stone := Stoff.paint(Color("f0e8d8"), "keramik", 0.8, 0.5)
	var dot := Shapes.paint(Color("2a2422"), 0.4)
	for i in 6:
		var tile := Node3D.new()
		tile.position = Vector3(sin(i * 0.7) * 0.12, 0, -0.75 + i * 0.3)
		_body.add_child(tile)
		_add(Shapes.round_box(Vector3(0.34, 0.62, 0.11), 0.03), stone, Vector3(0, 0.31, 0), tile)
		_add(Shapes.box(Vector3(0.28, 0.02, 0.12)), dot, Vector3(0, 0.31, 0), tile)
		for y: float in [0.16, 0.46]:
			_add(Shapes.ball(0.035), dot, Vector3(-0.06 if (i + number) % 2 else 0.0, y, 0.05), tile).scale.z = 0.4
		_parts.append(tile)


func _build_tealight() -> void:
	_add(Shapes.tube(0.34, 0.32, 0.2), Stoff.paint(Color("c8d4dc"), "metall", 0.6, 0.4, 0.8), Vector3(0, 0.1, 0))
	_add(Shapes.tube(0.3, 0.3, 0.04), Stoff.paint(Color("f4e8d0"), "keramik", 0.6, 0.6), Vector3(0, 0.19, 0))
	_add(Shapes.tube(0.015, 0.015, 0.12), Shapes.paint(Color("2a1a14")), Vector3(0, 0.26, 0))
	_flame = _add(Shapes.ball(0.07), Shapes.paint(Color("ffb347"), 0.5, 4.5), Vector3(0, 0.38, 0))
	_flame.scale = Vector3(0.8, 1.9, 0.8)
	_flame.visible = false
	_lamp = OmniLight3D.new()
	_lamp.position.y = 0.7
	_lamp.light_color = Color("ffa050")
	_lamp.omni_range = 3.4
	_lamp.visible = false
	add_child(_lamp)


func _build_top() -> void:
	var tip := Node3D.new()
	_body.add_child(tip)
	_parts.append(tip)
	var skin := Stoff.paint(_tone(["c23b2a", "4b8fc8", "5fae6e", "e8813a"]), "holz", 0.6, 0.5)
	_add(Shapes.tube(0.36, 0.02, 0.36), skin, Vector3(0, 0.2, 0), tip)
	_add(Shapes.tube(0.3, 0.36, 0.08), Stoff.paint(Color("ffe09a"), "holz", 0.6), Vector3(0, 0.42, 0), tip)
	_add(Shapes.tube(0.04, 0.04, 0.26), skin, Vector3(0, 0.58, 0), tip)
	_add(Shapes.ball(0.06), Shapes.paint(Color("f4efe6"), 0.3), Vector3(0.24, 0.46, 0), tip)


func _build_glass() -> void:
	var glass := Shapes.paint(Color(0.86, 0.95, 1.0, 0.38), 0.03, 0.12)
	_add(Shapes.tube(0.28, 0.3, 0.04), glass, Vector3(0, 0.02, 0))
	_add(Shapes.tube(0.035, 0.045, 0.45), glass, Vector3(0, 0.26, 0))
	_add(Shapes.ball(0.32), glass, Vector3(0, 0.74, 0)).scale.y = 1.05
	var high := 0.12 + (number % 5) * 0.05
	_add(Shapes.ball(0.27), Shapes.paint(Color(_tone(["c23b4a", "e8a03a", "7fd08a", "5cb0f0", "b46ad0"]), 0.85), 0.05, 0.25), Vector3(0, 0.62, 0)).scale.y = high * 2.4
	_add(Shapes.ring(0.2, 0.235), glass, Vector3(0, 1.02, 0))


func _build_bear() -> void:
	var gum := Shapes.paint(Color(_tone(["e8404a", "ffb03a", "6fd04a", "5cb0f0", "f0d84a"]), 0.88), 0.08, 0.2)
	_add(Shapes.ball(0.2), gum, Vector3(0, 0.26, 0)).scale = Vector3(1, 1.2, 0.85)
	_add(Shapes.ball(0.155), gum, Vector3(0, 0.56, 0))
	for side: float in [-1.0, 1.0]:
		_add(Shapes.ball(0.065), gum, Vector3(side * 0.11, 0.69, 0))
		_add(Shapes.ball(0.075), gum, Vector3(side * 0.2, 0.33, 0.08))
		_add(Shapes.ball(0.09), gum, Vector3(side * 0.12, 0.07, 0.08))
		_add(Shapes.ball(0.022), Shapes.paint(Color("2a1410")), Vector3(side * 0.055, 0.6, 0.14))


func _build_flour() -> void:
	var white := Stoff.paint(Color("a8bccb") if number % 2 else Color("bdb09a"), "zucker", 0.6, 1.3)
	for heap: Vector4 in [Vector4(0, 0, 0.52, 0.42), Vector4(0.36, 0.2, 0.3, 0.2), Vector4(-0.32, 0.22, 0.24, 0.14)]:
		_add(Shapes.tube(heap.z * 0.12, heap.z, heap.w), white, Vector3(heap.x, heap.w / 2.0, heap.y))
		_add(Shapes.ball(heap.z * 0.16), white, Vector3(heap.x, heap.w - heap.z * 0.02, heap.y)).scale.y = 0.6
	# Ein Löffelchen steckt darin.
	var spoon := Stoff.paint(Color("b4c6d0"), "metall", 0.6, 0.4, 0.8)
	_add(Shapes.tube(0.025, 0.03, 0.7), spoon, Vector3(0.2, 0.55, -0.05)).rotation.z = -0.5


func _build_coin() -> void:
	var metal := Stoff.paint(Color("e0b04a") if number % 2 else Color("c98a5a"), "metall", 0.7, 0.35, 0.85)
	_add(Shapes.tube(0.36, 0.36, 0.06), metal, Vector3(0, 0.03, 0))
	_add(Shapes.ring(0.29, 0.36), metal, Vector3(0, 0.05, 0)).scale.y = 0.6
	var sign := Riddle.sign_text(_body, "2" if number % 2 else "1", Vector3(0, 0.075, 0), 0.4, Color("5a3a14"))
	sign.outline_size = 0
	sign.rotation.x = -PI / 2.0


func _build_penguin() -> void:
	var cast := Diorama.troupe(_body)
	cast._penguin(Vector3.ZERO, null, ["d23a2c", "ffcf45", "5fae6e", "b46ad0"][number % 4], 0.62)
	_body.rotation.y = number


## Eiszapfen an einem Bügel. Sie klingen, wenn man hindurchläuft.
func _build_chimes() -> void:
	var steel := Stoff.paint(Color("9fb8c8"), "metall", 0.7, 0.4, 0.8)
	for x: float in [-0.6, 0.6]:
		_add(Shapes.tube(0.03, 0.04, 1.5), steel, Vector3(x, 0.75, 0))
	_add(Shapes.tube(0.03, 0.03, 1.25), steel, Vector3(0, 1.5, 0)).rotation.z = PI / 2.0
	var ice := Shapes.paint(Color(0.72, 0.92, 1.0, 0.78), 0.05, 0.3)
	for i in 5:
		var pin := Node3D.new()
		pin.position = Vector3(-0.44 + i * 0.22, 1.48, 0)
		_body.add_child(pin)
		var long := 0.45 + ((i * 3 + number) % 5) * 0.11
		_add(Shapes.tube(0.075, 0.005, long), ice, Vector3(0, -long / 2.0, 0), pin)
		_parts.append(pin)
