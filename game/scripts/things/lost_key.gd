class_name LostKey
extends Node3D
## Ein großer Schlüssel, der irgendwo herumliegt. Beide Figuren können ihn tragen und einander abnehmen.
## Er passt nur in das Schloss mit demselben Zeichen. Verloren gehen kann er nicht.

enum Form { STERN, HERZ, MOND, RAUTE }
## Was ihn festhält: Eis muss Funke auftauen, Glut muss Eiswürfel abkühlen.
enum Wrap { NONE, ICE, EMBER }

const NAMES := ["dem Stern", "dem Herzen", "dem Mond", "der Raute"]
const COLORS := [Color("ffc22e"), Color("ff5a6e"), Color("8fc8ff"), Color("7be0a0")]
const TAKE_RANGE := 1.7
const OVERHEAD := 1.5
## So nah hört man ihn klimpern, wenn jemand ruft.
const EARSHOT := 16.0
## So weit voraus und so lange, dann kommt er nach.
const LEFT_BEHIND := 22.0
const PATIENCE := 20.0
const TIP_TIME := 6.0

@export var form := Form.STERN
@export var wrap := Wrap.NONE
## Wo er liegt, für den letzten Hinweis am Schloss.
@export var where := "irgendwo abseits vom Weg"

var carrier: Player
## Steckt schon im Schloss oder wird hier nicht mehr gebraucht.
var used := false
## War schon einmal in einer Hand.
var found := false
var _fresh := true
var _home := Vector3.ZERO
var _safe := Vector3.INF
var _held := 0.0
var _alone := 0.0
var _ticks := 0
var _seal: RiddlePart
var _shell: Node3D
var _model: Node3D
var _flight: Tween
var _swing := Feder.new(2.2, 0.22)
var _drop := Feder.new(3.0, 0.18)
var _drag := Vector3.ZERO


func _ready() -> void:
	add_to_group("keys")
	add_to_group("resettable")
	add_to_group("ears")
	_home = global_position
	_model = model(form)
	add_child(_model)
	_model.rotation.y = 0.7
	Stoff.outline(_model, Color("3a1c0c"), 3.0)
	Sparkle.steady(_model, Vector3.ZERO, {"mask": "glitzer", "color": Color(2.0, 1.7, 0.9, 0.9), "amount": 4, "life": 1.8, "size": 0.45, "area": Vector3(0.4, 0.2, 0.6), "fade_in": 0.4, "add": true})
	if wrap != Wrap.NONE:
		_seal = RiddlePart.make(self, Vector3.ZERO, Vector3(1.6, 0.9, 1.6), [Reaction.Power.HEAT if wrap == Wrap.ICE else Reaction.Power.COLD])
		_seal.hit.connect(func(_power: Reaction.Power) -> void: free_it())
		_build_shell()


## Schlüssel mit seinem Zeichen als Griff, flach liegend, der Bart zeigt nach vorn.
static func model(which: Form) -> Node3D:
	var whole := Node3D.new()
	var gold := Stoff.paint(Color("ffc22e"), "metall", 0.5, 0.35, 0.85)
	gold.set_shader_parameter("glow", 0.25)
	Shapes.add(whole, Shapes.ring(0.27, 0.38), gold, Vector3(0, 0, 0.36))
	Shapes.add(whole, Shapes.slab(outline(which, 0.24), 0.12), Shapes.paint(COLORS[which], 0.35, 0.9), Vector3(0, -0.06, 0.36))
	Shapes.add(whole, Shapes.tube(0.075, 0.075, 0.8), gold, Vector3(0, 0, -0.38)).rotation.x = PI / 2.0
	Shapes.add(whole, Shapes.ring(0.06, 0.13), gold, Vector3(0, 0, -0.06)).rotation.x = PI / 2.0
	for bit: Vector2 in [Vector2(-0.7, 0.26), Vector2(-0.5, 0.18)]:
		Shapes.add(whole, Shapes.box(Vector3(bit.y, 0.1, 0.12)), gold, Vector3(bit.y / 2.0 + 0.04, 0, bit.x))
	return whole


static func outline(which: Form, radius: float) -> PackedVector2Array:
	match which:
		Form.STERN: return Shapes.star(radius)
		Form.HERZ: return Shapes.heart(radius)
		Form.RAUTE: return PackedVector2Array([Vector2(0, -radius), Vector2(radius * 0.68, 0), Vector2(0, radius), Vector2(-radius * 0.68, 0)])
	var points := PackedVector2Array()
	for i in 15:
		points.append(Vector2.UP.rotated(-i * PI * 1.3 / 14.0 + PI * 0.15) * radius)
	for i in range(1, 12):
		var turn := lerpf(PI * 1.15, -PI * 0.15, i / 12.0)
		points.append(Vector2(radius * 0.42, 0) + Vector2.UP.rotated(-turn) * radius * 0.74)
	return points


func is_wrapped() -> bool:
	return _shell != null and _shell.visible


## Liegt gerade da und kann aufgehoben werden.
func is_lying() -> bool:
	return carrier == null and not used


func can_be_taken_by(p: Player) -> bool:
	if used or is_wrapped() or carrier == p:
		return false
	var way := p.global_position - (carrier.global_position if carrier != null else global_position)
	return Vector2(way.x, way.z).length() <= TAKE_RANGE and absf(way.y) < 1.4


## Auch direkt aus der Hand des anderen.
func pick_up(p: Player) -> void:
	_let_go()
	carrier = p
	p.carrying = self
	_held = 0.0
	_safe = global_position
	_drop.at.y = 0.0
	Sfx.play("greifen")
	if not found:
		found = true
		Sfx.play("stern", -8.0)
		Efx.burst(get_parent(), "stern", global_position + Vector3.UP * 0.4, 1.2)
		p.figure.call_out("Ein Schlüssel!")


func put_down() -> void:
	var p := carrier
	_let_go()
	if p == null:
		return
	var floor_y := _ground(p.global_position)
	if is_nan(floor_y):
		_rescue()
	else:
		global_position = Vector3(p.global_position.x, floor_y, p.global_position.z)
	_drop.at.y = 0.8
	_drop.speed = Vector3.ZERO
	_swing.nudge(Vector3(randf_range(-3.0, 3.0), 0, randf_range(-3.0, 3.0)))
	Sfx.play("ablegen")
	Sfx.play("ton5", -20.0)


func _let_go() -> void:
	if carrier != null and carrier.carrying == self:
		carrier.carrying = null
	carrier = null


## Fliegt ins Schloss und dreht sich. done läuft, wenn er sitzt.
func fly_into(socket: Node3D, done: Callable) -> void:
	_let_go()
	used = true
	_flight = create_tween()
	_flight.tween_property(self, "global_position", socket.global_position, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_flight.parallel().tween_property(_model, "rotation", Vector3.ZERO, 0.3)
	_flight.parallel().tween_property(_model, "position", Vector3.ZERO, 0.3)
	_flight.tween_callback(Sfx.play.bind("einrasten"))
	_flight.tween_property(_model, "rotation:z", -PI / 2.0, 0.3).set_trans(Tween.TRANS_BACK)
	_flight.tween_callback(done)
	_flight.tween_interval(0.25)
	_flight.tween_callback(hide)


func free_it() -> void:
	if not is_wrapped():
		return
	_shell.hide()
	(_seal.reaction as RiddlePart.Pulse).locked = true
	Efx.burst(get_parent(), "schmelzen" if wrap == Wrap.ICE else "frost", global_position + Vector3.UP * 0.4, 1.0)
	Sfx.play("schmelzen" if wrap == Wrap.ICE else "zischen", -4.0)
	_drop.at.y = 0.6


func reset() -> void:
	_let_go()
	if _flight != null:
		_flight.kill()
	var first := _fresh
	_fresh = false
	used = false
	visible = true
	_alone = 0.0
	_safe = Vector3.INF
	_model.rotation.z = 0.0
	var spot := _home
	var room := owner as Level
	if room != null and room.route != null and room.checkpoint > 0:
		var start: Vector3 = room._spots[room.checkpoint].global_position
		var lock := KeyLock.wanting(self)
		if lock != null:
			var reached := room.route.length_at(start)
			if room.route.length_at(lock.global_position) < reached:
				used = true
				hide()
				return
			# Wer hier weiterspielt, hatte ihn schon dabei.
			if (found or first) and room.route.length_at(_home) < reached:
				found = true
				spot = start + Vector3(-2.6 if lock.forms.find(form) % 2 == 0 else 2.6, 0, 0)
	global_position = spot
	if spot == _home:
		found = false
	if _shell != null:
		_shell.visible = spot == _home
		(_seal.reaction as RiddlePart.Pulse).locked = not _shell.visible


## Ruft jemand in der Nähe, klimpert er.
func hear(p: Player) -> void:
	if not is_lying() or p.global_position.distance_to(global_position) > EARSHOT:
		return
	_drop.nudge(Vector3.UP * 9.0)
	_swing.nudge(Vector3(randf_range(-6.0, 6.0), 0, randf_range(-6.0, 6.0)))
	Sparkle.ring(self, global_position + Vector3.UP * 0.1, COLORS[form], 2.4)
	var jingle := create_tween()
	for i in 3:
		jingle.tween_callback(Sfx.play.bind("ton%d" % [5, 4, 5][i], -10.0))
		jingle.tween_interval(0.13)


## Kommt zu den beiden, wenn sie ihn nicht mehr holen können.
func come() -> void:
	if not is_lying():
		return
	var room := owner as Level
	if room == null:
		return
	var last: Player = null
	for p in room.session.players:
		if not p.fallen and p.is_on_floor() and not p.in_danger and (last == null or room.route.length_at(p.global_position) < room.route.length_at(last.global_position)):
			last = p
	if last == null:
		return
	free_it()
	found = true
	_alone = 0.0
	global_position = last.global_position
	_drop.at.y = 1.6
	Efx.burst(get_parent(), "rettung", global_position)
	Sfx.play("gerettet", -6.0)
	last.figure.call_out("Da ist er ja!")


func _physics_process(delta: float) -> void:
	if used:
		return
	_sway(delta)
	if carrier != null:
		_held += delta
		_alone = 0.0
		global_position = carrier.global_position + Vector3.UP * OVERHEAD
		if carrier.is_on_floor() and not carrier.in_danger:
			_safe = carrier.global_position
		return
	_ticks += 1
	if _ticks % 6 != 0 or _ticks < 12:
		return
	var floor_y := _ground(global_position)
	if is_nan(floor_y):
		_rescue()
	else:
		# Auch wenn der Boden unter ihm fährt, schmilzt oder taut.
		global_position.y = move_toward(global_position.y, floor_y, 1.0)
	_watch_left_behind(delta * 6.0)


func _watch_left_behind(delta: float) -> void:
	var room := owner as Level
	if not found or room == null or room.route == null or room.is_done():
		return
	var mine := room.route.length_at(global_position)
	var gone := room.session.players.all(func(p: Player) -> bool: return room.route.length_at(p.global_position) - mine > LEFT_BEHIND)
	_alone = _alone + delta if gone else 0.0
	if _alone >= PATIENCE:
		come()


## Fester Boden unter dieser Stelle. NAN: Da ist keiner.
func _ground(at: Vector3) -> float:
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 8.0, Block.WORLD_LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return NAN if hit.is_empty() else hit.position.y


## Über einem Abgrund: zurück an die letzte feste Stelle.
func _rescue() -> void:
	var room := owner as Level
	var spots := [_safe, room.session.checkpoint if room != null else _home, _home]
	for spot: Vector3 in spots:
		if spot.is_finite() and not is_nan(_ground(spot)):
			global_position = spot
			return
	global_position = _home


func _sway(delta: float) -> void:
	var pull := Vector3.ZERO
	if carrier != null:
		_drag = _drag.lerp(carrier.velocity, 1.0 - exp(-6.0 * delta))
		pull = (_drag - carrier.velocity) * 0.09
	var tilt := _swing.follow(pull, delta)
	var up := _drop.follow(Vector3.ZERO, delta).y
	_model.position.y = 0.2 + absf(up)
	# Getragen neigt er sich zur Kamera, damit man das Zeichen sieht.
	var lean := 0.65 if carrier != null else 0.18
	_model.rotation.x = clampf(lean + tilt.z, -1.0, 1.4)
	_model.rotation.z = clampf(-tilt.x, -0.9, 0.9)


func _build_shell() -> void:
	_shell = Node3D.new()
	add_child(_shell)
	if wrap == Wrap.ICE:
		var ice := Shapes.paint(Color(0.72, 0.92, 1.0, 0.5), 0.06, 0.12)
		Shapes.add(_shell, Shapes.round_box(Vector3(1.35, 0.85, 1.7), 0.16), ice, Vector3(0, 0.42, 0)).rotation.y = 0.7
		for i in 4:
			Shapes.add(_shell, Shapes.tube(0.0, 0.16, 0.5 + (i % 2) * 0.2), ice, Vector3(0.75, 0.25, 0).rotated(Vector3.UP, i * PI / 2.0 + 0.3)).rotation.z = -0.3
		return
	var coal := Stoff.paint(Color("3a2420"), "glut", 1.0)
	var hot := Shapes.paint(Color("ff5a1e"), 0.6, 2.2)
	for i in 9:
		var at := Vector3(0.62 if i < 6 else 0.28, 0.2 if i < 6 else 0.5, 0).rotated(Vector3.UP, i * 1.05)
		var lump := Shapes.add(_shell, Shapes.round_box(Vector3(0.5, 0.42, 0.46), 0.1), hot if i % 3 == 0 else coal, at)
		lump.rotation = Vector3(i * 0.7, i * 1.3, i * 0.4)


## Was am Schlüssel zu tun ist. Leer: nichts.
static func tip_for(p: Player) -> String:
	var grab := p.input.key_name(&"grab")
	if p.carrying is LostKey:
		var mine: LostKey = p.carrying
		return "Der Schlüssel mit %s! Tragt ihn zum passenden Schloss. Ablegen: %s." % [NAMES[mine.form], grab] if mine._held < TIP_TIME else ""
	if p.carrying != null:
		return ""
	for key: LostKey in p.get_tree().get_nodes_in_group("keys"):
		if not key.is_lying() or p.global_position.distance_to(key.global_position) > 3.0:
			continue
		if key.is_wrapped():
			var ice := key.wrap == Wrap.ICE
			if (p.kind == Player.Kind.FUNKE) == ice:
				return "%s steckt ein Schlüssel! Halte %s." % ["Im Eis" if ice else "In der Glut", p.input.key_name(&"power")]
			return "%s steckt ein Schlüssel! Den kann nur %s befreien." % (["Im Eis", "Funke"] if ice else ["In der Glut", "Eiswürfel"])
		return "Ein Schlüssel! Nimm ihn mit: %s." % grab
	return ""


## Der Schlüssel, den gerade jemand nah an dieser Stelle trägt.
static func brought_to(spot: Node3D, reach: float) -> LostKey:
	for key: LostKey in spot.get_tree().get_nodes_in_group("keys"):
		if key.carrier == null or key.carrier.fallen:
			continue
		var way := key.carrier.global_position - spot.global_position
		if Vector2(way.x, way.z).length() <= reach and absf(way.y) < 2.6:
			return key
	return null


## Messingplatte mit Zeichen und Schlüsselloch, zeigt nach +z. Gibt die Stelle für den Schlüssel zurück.
static func plate(parent: Node3D, which: Form, at: Vector3, size := 1.0) -> Node3D:
	var whole := Node3D.new()
	whole.position = at
	whole.scale = Vector3.ONE * size
	parent.add_child(whole)
	var brass := Stoff.paint(Color("d8a95a"), "metall", 1.0, 0.6, 0.6)
	Shapes.add(whole, Shapes.round_box(Vector3(1.3, 1.9, 0.16), 0.07), brass, Vector3(0, 0, 0.06))
	Shapes.add(whole, Shapes.slab(outline(which, 0.42), 0.1), Shapes.paint(COLORS[which], 0.35, 1.1), Vector3(0, 0.42, 0.12)).rotation.x = PI / 2.0
	var dark := Shapes.paint(Color("150a08"), 0.9)
	Shapes.add(whole, Shapes.tube(0.17, 0.17, 0.05), dark, Vector3(0, -0.36, 0.14)).rotation.x = PI / 2.0
	Shapes.add(whole, Shapes.box(Vector3(0.15, 0.36, 0.05)), dark, Vector3(0, -0.58, 0.14))
	var socket := Node3D.new()
	socket.position = Vector3(0, -0.36, 0.75)
	whole.add_child(socket)
	return socket
