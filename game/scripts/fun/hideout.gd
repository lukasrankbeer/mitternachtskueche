class_name Hideout
extends Node3D
## Großer hohler Gegenstand. Die meisten stehen nur herum, durch einige kommt man in einen Geheimraum.
## Der Ursprung liegt am Boden in der Mitte der Öffnung, sie zeigt nach +z.

enum Form { CUP, PIPE, BOX, TIN, CHEESE, BREAD, ICE, CLOTH }
enum Lock { NONE, CALL, HEAT }

const TOGETHER := 2.9
const WAIT := 0.35
## So hoch ist ein stehendes Rohr. Man steigt hinauf und lässt sich hineinfallen.
const PIPE_HEIGHT := 0.95
const NOTHING := ["Verstopft!", "Leer!", "Hallo? Hallo?", "Zu eng!", "Nur Staub.", "Hatschi!"]

@export var form := Form.CUP
## Welcher Raum dahinterliegt. -1: keiner.
@export var room := -1
@export var lock := Lock.NONE
@export var color := Color("6fa6c9")
## Wo der Raum in der Welt steht.
@export var room_at := Vector3.ZERO
## Wie deutlich ein Lichtschein nach draußen dringt, 0 bis 1.
@export var glow := 0.4

var inside: SecretRoom
var is_open := true
var _armed := true
var _wait := 0.0
var _quiet := 0.0
var _called: Dictionary[Player, float] = {}
var _clock := 0.0
var _body: StaticBody3D
var _lid: Node3D
var _seal: RiddlePart
var _cloth: Node3D


func _ready() -> void:
	add_to_group("hideouts")
	add_to_group("ears")
	_body = StaticBody3D.new()
	_body.collision_layer = Block.WORLD_LAYER
	_body.collision_mask = 0
	add_child(_body)
	match form:
		Form.CUP: _build_cup()
		Form.PIPE: _build_pipe()
		Form.BOX: _build_box()
		Form.TIN: _build_tin()
		Form.CLOTH: _build_cloth()
		_: _build_hole()
	if lock == Lock.CALL:
		_close(Stoff.paint(Color("d8a95a"), "metall", 1.2, 0.6, 0.6))
	elif lock == Lock.HEAT:
		_freeze()
	if room >= 0:
		inside = SecretRoom.new() if room < SecretRoom.Kind.BAKERY else SecretParlor.new()
		inside.kind = room
		inside.color = color
		inside.outside = self
		inside.top_level = true
		add_child(inside)
		inside.global_transform = Transform3D(Basis.IDENTITY, room_at)


func _physics_process(delta: float) -> void:
	_clock += delta
	_quiet -= delta
	var people := get_tree().get_nodes_in_group("players")
	if _cloth != null:
		var near := people.any(func(p: Player) -> bool: return p.global_position.distance_to(global_position) < 2.4)
		_cloth.rotation.x = lerpf(_cloth.rotation.x, -0.22 + sin(_clock * 5.0) * 0.05 if near else sin(_clock * 1.1) * 0.035, 1.0 - exp(-4.0 * delta))
	if not is_open:
		return
	var deep := people.filter(func(p: Player) -> bool: return not p.fallen and is_in(p.global_position))
	if deep.is_empty():
		_wait = 0.0
		_armed = true
		return
	if not _armed:
		return
	if room < 0:
		if _quiet <= 0.0:
			_quiet = 6.0
			deep[0].figure.call_out(NOTHING[absi(hash(name)) % NOTHING.size()])
			Sfx.play("klick", -8.0)
		return
	if people.all(func(p: Player) -> bool: return not p.fallen and p.can_act and p.global_position.distance_to(global_position) < TOGETHER):
		_wait += delta
		if _wait >= WAIT:
			enter()
	elif _quiet <= 0.0:
		_quiet = 5.0
		deep[0].figure.call_out("Komm mit!")
		Sfx.play("hinweis", -10.0)


func enter() -> void:
	_armed = false
	_wait = 0.0
	Curtain.dip(inside.receive)


## Beide stehen wieder davor.
func let_out() -> void:
	_armed = false
	var people := get_tree().get_nodes_in_group("players")
	for i in people.size():
		var p: Player = people[i]
		p.place(global_transform * Vector3(i * 1.4 - 0.7, 0.1, 1.3 if form != Form.PIPE else 1.9))
		p.facing = global_basis.z.normalized()


func is_in(point: Vector3) -> bool:
	var at := to_local(point)
	match form:
		Form.PIPE:
			return Vector2(at.x, at.z).length() < 0.62 and at.y < PIPE_HEIGHT - 0.25 and at.y > -0.3
		Form.CLOTH:
			return absf(at.x) < 0.85 and at.z < 0.62 and at.z > -0.6 and at.y > -0.3 and at.y < 1.2
	return absf(at.x) < 0.85 and at.z < -0.15 and at.z > -2.2 and at.y > -0.3 and at.y < 1.2


## Rufen beide dicht davor fast gleichzeitig, springt der Deckel auf.
func hear(p: Player) -> void:
	if is_open or lock != Lock.CALL or p.global_position.distance_to(global_position) > 4.0:
		return
	_called[p] = _clock
	Sfx.play("klick", -4.0)
	_lid.rotation.x = 0.08
	create_tween().tween_property(_lid, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC)
	if _called.size() == 2 and _called.values().all(func(at: float) -> bool: return _clock - at < 1.0):
		unlock()


func unlock() -> void:
	if is_open:
		return
	is_open = true
	Sfx.play("tor")
	if _seal != null:
		_seal.queue_free()
	if _lid != null:
		for shape: Node in _lid.find_children("*", "CollisionShape3D", true, false):
			shape.set_deferred("disabled", true)
		var fall := create_tween()
		if lock == Lock.HEAT:
			Efx.burst(self, "schmelzen", global_position + Vector3.UP * 0.6)
			fall.tween_property(_lid, "scale", Vector3(1.2, 0.02, 1.2), 0.7).set_trans(Tween.TRANS_QUAD)
			fall.tween_callback(_lid.hide)
		else:
			fall.tween_property(_lid, "rotation:x", 1.52, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _solid(size: Vector3, at: Vector3, turn := 0.0) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.position = at
	shape.rotation.y = turn
	_body.add_child(shape)


## Seiten, Dach und Rückwand um eine Höhle.
func _shell(wide: float, high: float, deep: float) -> void:
	for side: float in [-1.0, 1.0]:
		_solid(Vector3(wide / 2.0 - 0.9, high, deep), Vector3(side * (wide / 4.0 + 0.45), high / 2.0, -deep / 2.0))
	_solid(Vector3(wide, 0.3, deep), Vector3(0, high - 0.15, -deep / 2.0))
	_solid(Vector3(wide, high, 0.3), Vector3(0, high / 2.0, -deep + 0.15))


## Was man in der Öffnung sieht. Endet es gleich, sieht man eine Rückwand. Führt es weiter, ist es dunkel mit einem fernen Schein.
func _depth(radius: float, middle: Vector3, wall: Material) -> void:
	if room < 0:
		Shapes.add(self, Shapes.tube(radius, radius, 0.04), wall, middle + Vector3(0, 0, -1.15)).rotation.x = PI / 2.0
		return
	var night := Shapes.paint(Color("070305"), 1.0)
	night.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	Shapes.add(self, Shapes.tube(radius, radius, 0.04), night, middle + Vector3(0, 0, -1.9)).rotation.x = PI / 2.0
	if glow > 0.0:
		var shine := Dressing._cutout("punkt", Color(1.0, 0.62, 0.25, glow))
		shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		Shapes.add(self, Dressing._quad(radius * 1.7), shine, middle + Vector3(0, -radius * 0.25, -1.85))
		Sparkle.steady(self, middle + Vector3(0, 0, -0.6), {"mask": "punkt", "color": Color(1.3, 0.9, 0.5, glow), "amount": 6, "life": 3.5, "size": 0.06, "speed": 0.25, "area": Vector3(0.6, 0.4, 0.5), "dir": Vector3.BACK, "fade_in": 0.3, "add": true})


func _build_cup() -> void:
	var skin := Stoff.paint(color, "keramik", 2.0)
	var middle := Vector3(0, 1.3, 0)
	Shapes.add(self, _open_tube(1.32, 1.12, 2.7), skin, middle + Vector3(0, 0, -1.35)).rotation.x = PI / 2.0
	Shapes.add(self, Shapes.ring(1.24, 1.42), Shapes.paint(color.lightened(0.25)), middle).rotation.x = PI / 2.0
	Shapes.add(self, Shapes.tube(1.12, 1.12, 0.12), skin, middle + Vector3(0, 0, -2.7)).rotation.x = PI / 2.0
	Shapes.add(self, Shapes.ring(0.8, 0.94), skin, middle + Vector3(0, 0, -2.78)).rotation.x = PI / 2.0
	var grip := Shapes.add(self, Shapes.ring(0.5, 0.76), skin, middle + Vector3(1.35, 0.55, -1.4))
	grip.rotation = Vector3(0, 0, 0.4)
	# Verschütteter Tee zeigt, dass sie umgefallen ist.
	var pool := Shapes.add(self, Dressing._quad(3.4), Dressing._cutout("spritzer", Color(0.16, 0.07, 0.05, 0.8)), Vector3(0.3, 0.03, 0.9))
	pool.rotation.x = -PI / 2.0
	_depth(1.12, middle, skin)
	_shell(2.7, 2.6, 2.8)


func _build_box() -> void:
	var skin := Stoff.paint(color, "papier", 2.0)
	var print := Stoff.paint(color.lightened(0.45), "papier", 1.6)
	for side: float in [-1.0, 1.0]:
		Shapes.add(self, Shapes.round_box(Vector3(0.12, 2.4, 3.4), 0.03), skin, Vector3(side * 1.3, 1.2, -1.7))
		# Aufgeklappte Laschen
		var flap := Shapes.add(self, Shapes.round_box(Vector3(0.9, 2.3, 0.07), 0.03), print, Vector3(side * 1.68, 1.2, 0.26))
		flap.rotation.y = side * -0.6
	Shapes.add(self, Shapes.round_box(Vector3(2.72, 0.12, 3.4), 0.03), skin, Vector3(0, 2.4, -1.7))
	Shapes.add(self, Shapes.round_box(Vector3(2.6, 2.4, 0.12), 0.03), skin, Vector3(0, 1.2, -3.35))
	Shapes.add(self, Shapes.round_box(Vector3(2.4, 0.07, 0.9), 0.03), print, Vector3(0, 2.62, 0.38)).rotation.x = -0.5
	Shapes.add(self, Shapes.round_box(Vector3(2.0, 0.03, 2.2), 0.01), print, Vector3(0, 2.48, -1.8))
	var words := Riddle.sign_text(self, "KNUSPER\nRINGE" if color.r > color.b else "MILCH\n3,5 %", Vector3(0, 2.52, -1.8), 0.55, Color("5a2410"))
	words.rotation.x = -PI / 2.0
	words.outline_size = 0
	_depth(1.18, Vector3(0, 1.2, 0), skin)
	_shell(2.7, 2.4, 3.4)


func _build_tin() -> void:
	var skin := Stoff.paint(color, "metall", 1.6, 0.7, 0.5)
	var middle := Vector3(0, 1.2, 0)
	Shapes.add(self, _open_tube(1.22, 1.22, 2.6), skin, middle + Vector3(0, 0, -1.3)).rotation.x = PI / 2.0
	for z: float in [0.0, -0.7, -1.4, -2.1, -2.6]:
		Shapes.add(self, Shapes.ring(1.18, 1.29), Stoff.paint(Color("d8e2e8"), "metall", 0.8, 0.5, 0.7), middle + Vector3(0, 0, z)).rotation.x = PI / 2.0
	Shapes.add(self, Shapes.tube(1.2, 1.2, 0.08), skin, middle + Vector3(0, 0, -2.6)).rotation.x = PI / 2.0
	_depth(1.12, middle, skin)
	_shell(2.5, 2.4, 2.7)


## Stehendes Rohr mit Kragen.
func _build_pipe() -> void:
	var skin := Stoff.paint(color, "metall", 1.4, 0.7, 0.25)
	Shapes.add(self, _open_tube(0.86, 0.86, PIPE_HEIGHT), skin, Vector3(0, PIPE_HEIGHT / 2.0, 0))
	Shapes.add(self, _open_tube(1.04, 1.04, 0.34), skin, Vector3(0, PIPE_HEIGHT - 0.17, 0))
	Shapes.add(self, Shapes.ring(0.8, 1.06), skin, Vector3(0, PIPE_HEIGHT - 0.02, 0)).scale.y = 0.45
	Shapes.add(self, Shapes.ring(0.84, 1.06), skin, Vector3(0, PIPE_HEIGHT - 0.34, 0)).scale.y = 0.4
	var low := 0.03 if room >= 0 else 0.42
	if room >= 0:
		var night := Shapes.paint(Color("070305"), 1.0)
		night.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		Shapes.add(self, Shapes.tube(0.84, 0.84, 0.03), night, Vector3(0, 0.03, 0))
		if glow > 0.0:
			Sparkle.steady(self, Vector3(0, 0.3, 0), {"mask": "punkt", "color": Color(1.3, 0.9, 0.5, glow), "amount": 5, "life": 2.6, "size": 0.06, "speed": 0.4, "area": Vector3(0.4, 0.1, 0.4), "fade_in": 0.3, "add": true})
	else:
		Shapes.add(self, Shapes.tube(0.84, 0.84, 0.06), Stoff.paint(Color("3b211c"), "zucker", 1.0), Vector3(0, low - 0.03, 0))
		var plug := CollisionShape3D.new()
		plug.shape = CylinderShape3D.new()
		plug.shape.radius = 0.84
		plug.shape.height = low
		plug.position.y = low / 2.0
		_body.add_child(plug)
	for i in 12:
		var turn := i * TAU / 12.0
		_solid(Vector3(0.52, PIPE_HEIGHT, 0.2), Vector3(sin(turn) * 0.95, PIPE_HEIGHT / 2.0, cos(turn) * 0.95), turn)


## Käse, Brot und Eis: ein dicker Klotz mit einem Loch. Ein paar weitere Löcher sind nur flach.
func _build_hole() -> void:
	var look: Array = {Form.CHEESE: ["kaese", 2.0], Form.BREAD: ["toast", 2.4], Form.ICE: ["eis", 2.2]}[form]
	var skin := Stoff.paint(color, look[0], look[1], 0.9)
	var size := Vector3(3.6, 2.5, 3.0) if form != Form.BREAD else Vector3(3.4, 2.7, 3.6)
	var radius := 0.98
	# Rahmen um das Loch: oben, links, rechts
	for side: float in [-1.0, 1.0]:
		Shapes.add(self, Shapes.round_box(Vector3(size.x / 2.0 - 0.8, size.y, size.z), 0.2), skin, Vector3(side * (size.x / 4.0 + 0.4), size.y / 2.0, -size.z / 2.0))
	Shapes.add(self, Shapes.round_box(Vector3(size.x - 0.3, size.y - 1.75, size.z), 0.2), skin, Vector3(0, size.y - (size.y - 1.75) / 2.0, -size.z / 2.0))
	Shapes.add(self, Shapes.round_box(Vector3(size.x - 0.2, size.y - 0.1, 0.5), 0.15), skin, Vector3(0, size.y / 2.0, -size.z + 0.25))
	var rim := Shapes.add(self, Shapes.ring(0.78, 1.34), skin, Vector3(0, 0.88, -0.02))
	rim.rotation.x = PI / 2.0
	rim.scale.y = 0.55
	var dents := Stoff.paint(color.darkened(0.45), look[0], 1.0)
	for spot: Vector4 in [Vector4(1.35, 1.75, 0.01, 0.26), Vector4(-1.4, 1.3, 0.01, 0.2), Vector4(-1.3, 0.45, 0.01, 0.16), Vector4(1.42, 0.6, 0.01, 0.2)]:
		if form != Form.BREAD:
			Shapes.add(self, Shapes.ball(spot.w), dents, Vector3(spot.x, spot.y, 0.0)).scale.z = 0.25
	if form == Form.BREAD:
		var crust := Stoff.paint(Color("8a4f26"), "toast", 2.0)
		var top := Shapes.add(self, Shapes.tube(1.86, 1.86, size.z + 0.12), crust, Vector3(0, size.y - 0.25, -size.z / 2.0))
		top.rotation.x = PI / 2.0
		top.scale.z = 0.5
		for z: float in [-0.9, -1.8, -2.7]:
			Shapes.add(self, Shapes.round_box(Vector3(1.9, 0.1, 0.16), 0.04), Stoff.paint(Color("e8bf7a"), "toast", 0.9), Vector3(0, size.y + 0.62, z)).rotation.y = 0.35
	_depth(radius, Vector3(0, 0.88, 0), dents)
	_shell(size.x, size.y, size.z)


## Tuch an der Wand, das als einziges bis zum Boden reicht.
func _build_cloth() -> void:
	var night := Shapes.paint(Color("070305"), 1.0)
	night.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	Shapes.add(self, Shapes.box(Vector3(1.4, 0.9, 0.03)), night, Vector3(0, 0.45, 0.02))
	Shapes.add(self, Shapes.tube(0.7, 0.7, 0.03), night, Vector3(0, 0.9, 0.02)).rotation.x = PI / 2.0
	var steel := Stoff.paint(Color("b4c6d0"), "metall", 1.0, 0.7, 0.6)
	Shapes.add(self, Shapes.tube(0.05, 0.05, 2.1), steel, Vector3(0, 2.2, 0.16)).rotation.z = PI / 2.0
	_cloth = Node3D.new()
	_cloth.position = Vector3(0, 2.2, 0.16)
	add_child(_cloth)
	Shapes.add(_cloth, Prop._curtain_mesh(Vector2(1.8, 2.15)), Prop._curtain(color), Vector3(0, -1.08, 0))


func _close(skin: Material) -> void:
	is_open = false
	_lid = Node3D.new()
	add_child(_lid)
	Shapes.add(_lid, Shapes.tube(1.27, 1.27, 0.12), skin, Vector3(0, 1.2, 0.1)).rotation.x = PI / 2.0
	Shapes.add(_lid, Shapes.ring(0.75, 0.86), skin, Vector3(0, 1.2, 0.17)).rotation.x = PI / 2.0
	# Zwei Münder: So geht er auf.
	for side: float in [-1.0, 1.0]:
		Riddle.sign_text(_lid, "!", Vector3(side * 0.28, 1.2, 0.19), 0.8, Color("5a2410") if side < 0.0 else Color("1d4a66")).outline_size = 0
	_lock_shape(Vector3(2.5, 2.4, 0.2), Vector3(0, 1.2, 0.05))


## Zugefroren. Funke taut den Pfropfen auf.
func _freeze() -> void:
	is_open = false
	_lid = Node3D.new()
	add_child(_lid)
	var ice := Shapes.paint(Color(0.72, 0.92, 1.0, 0.72), 0.06, 0.15)
	Shapes.add(_lid, Shapes.ball(1.0), ice, Vector3(0, 0.8, -0.1)).scale = Vector3(0.98, 0.98, 0.35)
	for i in 5:
		Shapes.add(_lid, Shapes.tube(0.1, 0.0, 0.5 + (i % 3) * 0.18), ice, Vector3((i - 2) * 0.36, 1.45 - absf(i - 2) * 0.12, 0.2))
	_lock_shape(Vector3(1.9, 1.8, 0.4), Vector3(0, 0.9, 0))
	_seal = RiddlePart.make(self, Vector3(0, 0, 0.3), Vector3(1.8, 0.4, 0.8), [Reaction.Power.HEAT])
	_seal.hit.connect(func(_power: Reaction.Power) -> void: unlock())


func _lock_shape(size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Block.INVISIBLE_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.position = at
	body.add_child(shape)
	_lid.add_child(body)


static func _open_tube(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := Shapes.tube(top, bottom, height)
	mesh.cap_top = false
	mesh.cap_bottom = false
	return mesh
