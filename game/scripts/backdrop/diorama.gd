class_name Diorama
extends Node3D
## Eine kleine Szene unten in der Küche: Leute, die dort wohnen, und Sachen, die sich bewegen. Reiner Schmuck ohne Kollision.
## Wer oben ruft, bekommt von unten eine Antwort. Der Ursprung liegt am Boden, die Schauseite zeigt nach +z.

const SIGHT := 62.0
const HEARD := 30.0
static var _answered := 0.0

## Name der Szene, siehe SIZES in den Unterklassen.
var what := "leer"
## Womit die Leute antworten.
var voice := "piep"
var _time := 0.0
var _joy := 0.0
var _moves: Array[Callable] = []
## Wer beim Rufen hüpft, und wo er sonst steht.
var _folk: Dictionary[Node3D, float] = {}
var _paints: Dictionary[Array, Material] = {}
var _forms: Dictionary[Array, Mesh] = {}


func _ready() -> void:
	add_to_group("ears")
	add_to_group("dioramas")
	_time = float(absi(hash(what + str(position.x))) % 60)
	call("_" + what)
	for part: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visibility_range_end = 130.0
	_process(0.0)


## Eine leere Bühne für Mäuse und Pinguine in Geheimräumen und am Weg.
static func troupe(home: Node3D, call_sign := "piep") -> Diorama:
	var stage := Diorama.new()
	stage.voice = call_sign
	home.add_child(stage)
	return stage


func _leer() -> void:
	pass


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if delta > 0.0 and (camera == null or camera.global_position.distance_to(global_position) > SIGHT):
		return
	_joy = move_toward(_joy, 0.0, delta * 0.45)
	_time += delta * (1.0 + _joy * 1.6)
	for move in _moves:
		move.call(_time)
	for who: Node3D in _folk:
		who.position.y = _folk[who] + absf(sin(_time * 5.0 + who.get_index())) * _joy * 1.1


func hear(p: Player) -> void:
	if p.global_position.distance_to(global_position) > HEARD or _joy > 0.0 or _folk.is_empty():
		return
	_joy = 1.0
	var now := Time.get_ticks_msec() / 1000.0
	if now - _answered < 0.5:
		return
	_answered = now
	Sfx.play(voice, -12.0)
	Efx.burst(self, "herzen", (_folk.keys()[0] as Node3D).global_position + Vector3.UP * 1.6, 1.8)


# --- Bausteine -------------------------------------------------------------------------------------------------

func _skin(tone: String, stuff := "keramik", shine := 1.0, metal := 0.0) -> Material:
	var key := [tone, stuff, shine, metal]
	if not _paints.has(key):
		_paints[key] = Stoff.paint(Color(tone), stuff, 2.4, shine, metal)
	return _paints[key]


func _glow(tone: String, power := 1.5) -> Material:
	var key := [tone, power]
	if not _paints.has(key):
		_paints[key] = Shapes.paint(Color(tone), 0.5, power)
	return _paints[key]


func _clear(tone: String, part: float) -> Material:
	var key := [tone, "klar", part]
	if not _paints.has(key):
		_paints[key] = Shapes.paint(Color(Color(tone), part), 0.06, 0.1)
	return _paints[key]


func _mesh(key: Array, build: Callable) -> Mesh:
	if not _forms.has(key):
		_forms[key] = build.call()
	return _forms[key]


func _put(mesh: Mesh, skin: Material, at: Vector3, home: Node3D) -> MeshInstance3D:
	return Shapes.add(home if home != null else self, mesh, skin, at)


func _box(size: Vector3, skin: Material, at: Vector3, home: Node3D = null, round := 0.12) -> MeshInstance3D:
	return _put(Shapes.round_box(size, round), skin, at, home)


func _tube(top: float, bottom: float, high: float, skin: Material, at: Vector3, home: Node3D = null) -> MeshInstance3D:
	return _put(_mesh(["t", top, bottom, high], func() -> Mesh:
		var mesh := Shapes.tube(top, bottom, high)
		mesh.radial_segments = 24 if maxf(top, bottom) > 0.5 else 12
		mesh.rings = 1
		return mesh), skin, at, home)


func _ball(radius: float, skin: Material, at: Vector3, home: Node3D = null, squash := Vector3.ONE) -> MeshInstance3D:
	var part := _put(_mesh(["b", radius], func() -> Mesh:
		var mesh := Shapes.ball(radius)
		mesh.radial_segments = 28 if radius > 0.5 else 14
		mesh.rings = 14 if radius > 0.5 else 7
		return mesh), skin, at, home)
	part.scale = squash
	return part


func _ring(inner: float, outer: float, skin: Material, at: Vector3, home: Node3D = null) -> MeshInstance3D:
	return _put(_mesh(["r", inner, outer], func() -> Mesh: return Shapes.ring(inner, outer)), skin, at, home)


func _node(at: Vector3, home: Node3D = null) -> Node3D:
	var node := Node3D.new()
	node.position = at
	(home if home != null else self).add_child(node)
	return node


func _say(text: String, at: Vector3, high: float, tone := "36140e", home: Node3D = null) -> Label3D:
	var label := Riddle.sign_text(home if home != null else self, text, at, high, Color(tone))
	label.outline_size = 0
	return label


func _lamp(at: Vector3, tone: String, power := 6.0, reach := 14.0) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = Color(tone)
	lamp.light_energy = power
	lamp.omni_range = reach
	lamp.light_specular = 0.3
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 48.0
	add_child(lamp)
	return lamp


func _steam(at: Vector3, size := 1.0, home: Node3D = null, tone := Color(0.9, 0.92, 0.95, 0.22)) -> void:
	Sparkle.steady(home if home != null else self, at, {"mask": "wolke", "color": tone, "amount": 9, "life": 3.4, "size": 1.7 * size, "speed": 1.5 * size, "spread": 14.0, "area": Vector3.ONE * 0.25 * size, "grow": true, "fade_in": 0.2})


## Augen und Backen auf einer Fläche, die nach +z schaut.
func _face(home: Node3D, at: Vector3, size: float, sleepy := false) -> void:
	var dark := _glow("1c0f0c", 0.02)
	for side: float in [-1.0, 1.0]:
		if sleepy:
			_box(Vector3(0.34, 0.07, 0.06) * size, dark, at + Vector3(side * 0.34 * size, 0, 0), home, 0.02)
		else:
			_ball(0.13, dark, at + Vector3(side * 0.34 * size, 0, 0), home, Vector3(1, 1.35, 0.5) * size)
			_ball(0.045, _glow("ffffff", 0.8), at + Vector3(side * 0.34 + 0.04, 0.07, 0.07) * Vector3(size, size, size), home, Vector3.ONE * size)
		_ball(0.12, _skin("f08a8a"), at + Vector3(side * 0.62 * size, -0.22 * size, -0.03 * size), home, Vector3(1.2, 0.7, 0.35) * size)
	_ring(0.07, 0.13, dark, at + Vector3(0, -0.2 * size, 0), home).scale = Vector3(size, size * 0.4, size)


## Eine Maus auf den Hinterbeinen, etwa einen Meter groß.
func _mouse(at: Vector3, home: Node3D = null, tone := "91a6b2", size := 1.0, shirt := "") -> Node3D:
	var who := _node(at, home)
	who.scale = Vector3.ONE * size
	var fur := _skin(tone, "fell")
	var pink := _skin("e79ab0")
	_ball(0.4, fur, Vector3(0, 0.42, 0), who, Vector3(0.9, 1.1, 0.85))
	if shirt != "":
		_tube(0.3, 0.42, 0.42, _skin(shirt, "leinen"), Vector3(0, 0.46, 0), who)
	_ball(0.3, fur, Vector3(0, 0.98, 0.06), who, Vector3(1, 0.95, 1.15))
	_ball(0.055, _skin("d8506a"), Vector3(0, 0.95, 0.42), who)
	for side: float in [-1.0, 1.0]:
		_ball(0.21, fur, Vector3(side * 0.27, 1.25, -0.02), who, Vector3(1, 1, 0.3))
		_ball(0.15, pink, Vector3(side * 0.27, 1.25, 0.04), who, Vector3(1, 1, 0.3))
		_ball(0.045, _glow("150b09", 0.02), Vector3(side * 0.12, 1.06, 0.33), who)
		_ball(0.1, pink, Vector3(side * 0.18, 0.05, 0.14), who, Vector3(1, 0.5, 1.6))
		_ball(0.08, pink, Vector3(side * 0.3, 0.6, 0.24), who)
	var tail := _tube(0.02, 0.05, 0.9, pink, Vector3(0, 0.25, -0.62), who)
	tail.rotation.x = -1.15
	_folk[who] = at.y
	return who


## Pinguin aus Zuckerguss.
func _penguin(at: Vector3, home: Node3D = null, scarf := "d23a2c", size := 1.0) -> Node3D:
	var who := _node(at, home)
	who.scale = Vector3.ONE * size
	var coat := _skin("22384e", "zucker", 0.7)
	_ball(0.5, coat, Vector3(0, 0.6, 0), who, Vector3(0.85, 1.2, 0.8))
	_ball(0.42, _skin("f2f6fa", "zucker", 0.8), Vector3(0, 0.55, 0.13), who, Vector3(0.75, 1.15, 0.75))
	_ball(0.33, coat, Vector3(0, 1.25, 0), who)
	_ball(0.22, _skin("f2f6fa", "zucker", 0.8), Vector3(0, 1.22, 0.15), who, Vector3(1.1, 0.9, 0.8))
	_tube(0.0, 0.08, 0.22, _skin("f0973a"), Vector3(0, 1.18, 0.4), who).rotation.x = PI / 2.0
	_ring(0.24, 0.38, _skin(scarf, "leinen"), Vector3(0, 0.99, 0), who)
	_box(Vector3(0.16, 0.45, 0.07), _skin(scarf, "leinen"), Vector3(0.2, 0.78, 0.36), who, 0.03)
	for side: float in [-1.0, 1.0]:
		_ball(0.045, _glow("0a0f16", 0.02), Vector3(side * 0.11, 1.32, 0.28), who)
		_ball(0.16, _skin("f0973a"), Vector3(side * 0.2, 0.04, 0.16), who, Vector3(1, 0.35, 1.4))
		_ball(0.3, coat, Vector3(side * 0.46, 0.68, 0), who, Vector3(0.28, 1.1, 0.6)).rotation.z = side * 0.35
	_folk[who] = at.y
	return who


func _candle_on(at: Vector3, tall: float, home: Node3D = null, thick := 0.12, tone := "f4e2c4") -> void:
	_tube(thick, thick, tall, _skin(tone), at + Vector3.UP * tall / 2.0, home)
	var flame := _ball(thick * 1.3, _glow("ffb347", 4.0), at + Vector3.UP * (tall + thick * 1.9), home, Vector3(0.8, 1.8, 0.8))
	var shift := at.x * 7.0
	_moves.append(func(t: float) -> void: flame.scale = Vector3(0.8, 1.8 + sin(t * 11.0 + shift) * 0.25, 0.8) * (1.0 + sin(t * 23.0 + shift) * 0.06))


func _apple(at: Vector3, size: float, tone := "c42a24", home: Node3D = null) -> MeshInstance3D:
	var fruit := _ball(1.0, _skin(tone, "keramik", 0.5), at + Vector3.UP * size * 0.92, home, Vector3(1, 0.92, 1) * size)
	_tube(0.05, 0.05, 0.5, _skin("4a2a18", "holz"), Vector3(0, 1.15, 0), fruit).rotation.z = 0.2
	_ball(0.3, _skin("4f9a4c"), Vector3(0.3, 1.25, 0), fruit, Vector3(1, 0.15, 0.5)).rotation.z = 0.3
	return fruit
