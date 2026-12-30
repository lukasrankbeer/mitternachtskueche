class_name SecretRoom
extends Node3D
## Geheimraum im Inneren eines Gegenstands. Steht weit abseits und ist nur sichtbar, solange jemand darin ist.
## Der Ursprung liegt in der Mitte des Bodens, vorn ist der Raum offen wie eine Puppenstube.

enum Kind { CUP, PIPE, BOX, NEST, MUSIC, GLOBE, SHRINE, CHEESE, BAKERY, AQUARIUM, CLOCKWORK, SPACE, CINEMA, DISCO, GARDEN, STUDIO }

const NAMES := ["Im Teebecher", "Im Abflussrohr", "In der Knusperpackung", "Bei Familie Maus", "In der Spieldose",
	"In der Schneekugel", "Das Kabinett der Katze", "Im Käse",
	"Die Nachtbäckerei", "Unter Wasser", "Im Uhrwerk", "Der Dosenmond", "Das Mäusekino", "Die Eisdisco", "Der Garten im Krug", "Das Atelier"]
const WIDE := 14.0
const DEEP := 8.6
const HIGH := 4.4

## Wo es hinausgeht. In runden Räumen steht das Tor weiter vorn, sonst steckte es in der Wand.
var door := Vector3(-5.2, 0, -3.3)
var kind := Kind.CUP
var color := Color.WHITE
var outside: Hideout
var _armed := false
var _wait := 0.0
var _quiet := 3.0
var _clock := 0.0
## Boden, Wand: Farbe und Oberfläche aus Block.pattern
var _look: Array
var _dancer: Node3D
var _plates: Array[TonePlate] = []
var _prizes: Array[GoldButton] = []
var _false_front: Array[Block] = []
var _seen_through := 0.0
var _sleeper: Node3D
var _statue: Node3D


func _ready() -> void:
	add_to_group("secret_rooms")
	add_to_group("ears")
	_look = [
		[Color("9ab8cc"), 3, color.lightened(0.1), 3], [Color("4d6b60"), 4, Color("5b7d70"), 4], [Color("c9974f"), 7, color.lightened(0.15), 7],
		[Color("8a5a3c"), 0, Color("a0603c"), 0], [Color("7a2030"), 0, Color("8c2c3c"), 7], [Color("dcecf5"), 2, Color("5d8fb5"), 10],
		[Color("6e1f1a"), 1, Color("54201c"), 9], [Color("e8a83c"), 5, Color("e0a038"), 5],
		[Color("c9a47a"), 0, Color("d8954a"), 5], [Color("d8c088"), 2, Color("2f7fae"), 3], [Color("8a5a3a"), 4, Color("a8743c"), 4], [Color("a8aab4"), 6, Color("171a34"), 3],
		[Color("5a1a20"), 7, Color("4a1420"), 7], [Color("5d8fb5"), 10, Color("26406e"), 10], [Color("5f9a4c"), 7, Color("7fb8d8"), 3], [Color("b98a5c"), 0, Color("e4dac4"), 7],
	][kind]
	_shell()
	match kind:
		Kind.CUP: _fill_cup()
		Kind.PIPE: _fill_pipe()
		Kind.BOX: _fill_box()
		Kind.NEST: _fill_nest()
		Kind.MUSIC: _fill_music()
		Kind.GLOBE: _fill_globe()
		Kind.SHRINE: _fill_shrine()
		Kind.CHEESE: _fill_cheese()
		_: _fill_more()
	visible = false


## Holt beide herein.
func receive() -> void:
	visible = true
	_show_all(global_position)
	_armed = false
	_quiet = 4.0
	var people := get_tree().get_nodes_in_group("players")
	for i in people.size():
		people[i].place(global_position + door + Vector3(i * 1.4 - 0.7, 0.1, 2.0))
		people[i].facing = Vector3.BACK
	_settle()
	var level := outside.owner as Level
	if level != null:
		level.found_room(self)


func _leave() -> void:
	_armed = false
	_wait = 0.0
	Curtain.dip(func() -> void:
		_go_dark()
		outside.let_out()
		_settle())


func _go_dark() -> void:
	visible = false
	_show_all(Vector3.INF)


func _show_all(at: Vector3) -> void:
	var level := outside.owner as Level
	if level != null:
		level.camera.stage = at


func _settle() -> void:
	var level := outside.owner as Level
	if level != null:
		level.session.settle()
		level.camera.snap()


func has_guests() -> bool:
	return get_tree().get_nodes_in_group("players").any(func(p: Player) -> bool:
		return absf(p.global_position.x - global_position.x) < WIDE)


func _physics_process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	_quiet -= delta
	if not has_guests():
		# Nach einem Neustart am Kontrollpunkt ist niemand mehr hier.
		_go_dark()
		return
	_live(delta)
	var people := get_tree().get_nodes_in_group("players")
	var at_door := people.filter(func(p: Player) -> bool:
		var way := p.global_position - global_position - door
		return absf(way.x) < 0.8 and way.z < 0.35 and way.y < 1.0)
	if at_door.is_empty():
		_armed = true
		_wait = 0.0
	elif _armed and people.all(func(p: Player) -> bool: return p.can_act and p.global_position.distance_to(global_position + door) < 3.2):
		_wait += delta
		if _wait > 0.35:
			_leave()
	elif _armed and _quiet <= 0.0:
		_quiet = 5.0
		at_door[0].figure.call_out("Komm mit!")


func hear(p: Player) -> void:
	if not visible or p.global_position.distance_to(global_position) > WIDE:
		return
	if _sleeper != null and p.global_position.distance_to(_sleeper.global_position) < 4.0:
		Sfx.play("piep")
		Efx.burst(self, "herzen", _sleeper.global_position + Vector3.UP * 0.7, 0.8)
		var hop := create_tween()
		hop.tween_property(_sleeper, "position:y", _sleeper.position.y + 0.3, 0.12)
		hop.tween_property(_sleeper, "position:y", _sleeper.position.y, 0.2).set_trans(Tween.TRANS_BOUNCE)
	if _statue != null and p.global_position.distance_to(_statue.global_position) < 4.5:
		Sfx.play("miau", -4.0)
		Efx.burst(self, "herzen", _statue.global_position + Vector3.UP * 3.2, 1.6)


func _block(size: Vector3, top: Vector3, tone: Color, pattern: int, turn := Vector3.ZERO) -> Block:
	var block := Block.make(size, top)
	block.color = tone
	block.pattern = pattern
	block.rotation = turn
	add_child(block)
	return block


func _border(size: Vector3, top: Vector3) -> void:
	var wall := Block.make(size, top)
	wall.invisible = true
	add_child(wall)


func _button(at: Vector3) -> GoldButton:
	var button := GoldButton.new()
	button.position = at
	add_child(button)
	return button


func _lamp(at: Vector3, tone: Color, energy := 5.0, reach := 13.0) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = tone
	lamp.light_energy = energy
	lamp.omni_range = reach
	add_child(lamp)
	return lamp


func _shell() -> void:
	_block(Vector3(WIDE, 1.2, DEEP), Vector3.ZERO, _look[0], _look[1])
	_border(Vector3(WIDE, 14, 1), Vector3(0, 12, DEEP / 2.0 + 0.5))
	_border(Vector3(WIDE, 14, 1), Vector3(0, 12, -DEEP / 2.0 - 0.35))
	for side: float in [-1.0, 1.0]:
		_border(Vector3(1, 14, DEEP + 2.0), Vector3(side * (WIDE / 2.0 + 0.5), 12, 0))
	if kind in [Kind.CUP, Kind.GLOBE, Kind.MUSIC, Kind.CHEESE, Kind.AQUARIUM, Kind.GARDEN]:
		door = Vector3(-4.9, 0, -2.7)
		_round_wall()
	else:
		_block(Vector3(WIDE + 0.8, HIGH + 1.0, 0.4), Vector3(0, HIGH, -DEEP / 2.0 - 0.2), _look[2], _look[3])
		for side: float in [-1.0, 1.0]:
			_block(Vector3(0.4, HIGH + 1.0, DEEP), Vector3(side * (WIDE / 2.0 + 0.2), HIGH, 0), _look[2], _look[3])
	_exit()
	_lamp(Vector3(-1.5, 4.6, 2.2), Color("a8d8ff") if kind == Kind.GLOBE else Color("ffc48a"))
	_lamp(door + Vector3(0, 1.3, 0.9), Color("9fd8ff"), 2.4, 5.0)


## Gebogene Rückwand: innen rund wie eine Tasse.
func _round_wall() -> void:
	var parts := 18
	var skin := Stoff.paint(_look[2], Block.SURFACES[_look[3]][0], 3.0, 0.8)
	for i in parts:
		var from := PI * i / parts
		var to := PI * (i + 1) / parts
		# Vorn fast gerade, hinten rund: So bleibt in den Ecken Platz.
		var a := Vector3(-cos(from) * (WIDE / 2.0 + 0.3), 0, DEEP / 2.0 - pow(sin(from), 0.45) * (DEEP + 0.5))
		var b := Vector3(-cos(to) * (WIDE / 2.0 + 0.3), 0, DEEP / 2.0 - pow(absf(sin(to)), 0.45) * (DEEP + 0.5))
		var way := b - a
		var size := Vector3(way.length() + 0.24, HIGH + 1.2, 0.34)
		var wall := Block.make(size, (a + b) / 2.0 + Vector3.UP * HIGH)
		wall.invisible = true
		wall.rotation.y = atan2(-way.z, way.x)
		add_child(wall)
		Shapes.add(wall, Shapes.round_box(size, 0.02), skin, Vector3.DOWN * size.y / 2.0)


## Der Weg hinaus: ein Loch, durch das kaltes Mondlicht fällt.
func _exit() -> void:
	var frame := Stoff.paint((_look[2] as Color).darkened(0.35), "holz", 1.0)
	var shine := Shapes.paint(Color("8fc4e8"), 0.9, 1.3)
	Shapes.add(self, Shapes.box(Vector3(1.56, 1.0, 0.1)), shine, door + Vector3(0, 0.5, -0.45))
	Shapes.add(self, Shapes.tube(0.85, 0.85, 0.1), shine, door + Vector3(0, 1.0, -0.45)).rotation.x = PI / 2.0
	Shapes.add(self, Shapes.ring(0.82, 1.08), frame, door + Vector3(0, 1.0, -0.4)).rotation.x = PI / 2.0
	for side: float in [-1.0, 1.0]:
		Shapes.add(self, Shapes.round_box(Vector3(0.26, 1.05, 0.26), 0.05), frame, door + Vector3(side * 0.95, 0.5, -0.4))
	Sparkle.steady(self, door + Vector3(0, 0.8, 0.2), {"mask": "punkt", "color": Color(0.7, 1.1, 1.4, 0.6), "amount": 8, "life": 3.0, "size": 0.07, "speed": 0.4, "area": Vector3(0.6, 0.6, 0.2), "dir": Vector3.BACK, "fade_in": 0.3, "add": true})


func _write(text: String, at: Vector3, height: float, tone: Color, turn := Vector3.ZERO) -> Label3D:
	var label := Riddle.sign_text(self, text, at, height, tone)
	label.outline_size = 0
	label.rotation = turn
	return label


## Derselbe Raum steckt auch in einer Milchtüte.
func _milky() -> bool:
	return outside.form == Hideout.Form.BOX


func title() -> String:
	return "In der Milchtüte" if kind == Kind.CUP and _milky() else NAMES[kind]


## Die neueren Räume stehen in secret_parlor.gd.
func _fill_more() -> void:
	pass


## Tee am Boden, Zuckerwürfel als Treppe, ein Löffel als Brücke zum Teebeutel.
func _fill_cup() -> void:
	var tea := Shapes.paint(Color("f2f0ea") if _milky() else Color("6b2f12"), 0.04)
	Shapes.add(self, Shapes.tube(2.3, 2.3, 0.03), tea, Vector3(-0.6, 0.02, 1.2)).scale.z = 0.7
	if not _milky():
		Efx.steady(self, "dampf", Vector3(-0.6, 0.1, 1.2), 0.35)
	var sugar := Color("d9d6bd")
	_block(Vector3(1.5, 1.0, 1.5), Vector3(4.9, 1.0, 1.4), sugar, 2, Vector3(0, 0.12, 0))
	_block(Vector3(1.5, 2.0, 1.5), Vector3(5.2, 2.0, -0.3), sugar, 2, Vector3(0, -0.1, 0))
	_block(Vector3(1.5, 1.0, 1.5), Vector3(3.2, 1.0, -2.2), sugar, 2, Vector3(0, 0.3, 0))
	# Der Löffel liegt auf dem hohen Würfel und einer Zitronenscheibe.
	_block(Vector3(4.6, 0.16, 0.8), Vector3(2.3, 2.2, -1.1), Color("b4c6d0"), 4, Vector3(0, -0.25, 0))
	_block(Vector3(1.9, 2.3, 1.7), Vector3(-0.4, 2.3, -1.8), Color("f0c83c"), 5)
	var rope := Stoff.paint(Color("e9e2d6"), "leinen", 0.5)
	if not _milky():
		Shapes.add(self, Shapes.tube(0.03, 0.03, 3.0), rope, Vector3(-0.4, 5.6, -2.3))
		Shapes.add(self, Shapes.round_box(Vector3(1.0, 1.3, 0.3), 0.12), Stoff.paint(Color("8a5a34"), "leinen", 0.8), Vector3(-0.4, 3.9, -3.1)).rotation.z = 0.08
	_write("Haltbar bis\n3. März" if _milky() else "Bitte nicht\numrühren!", Vector3(2.7, 3.0, -4.15), 0.36, Color("33566c"))
	_button(Vector3(5.4, 0, 3.2))
	_button(Vector3(5.2, 2.0, -0.3))
	_button(Vector3(-0.4, 2.3, -1.8))


## Ein langes Rohr. Rechts scheint es zu Ende zu sein, die Wand dort ist aber keine.
func _fill_pipe() -> void:
	var steel := Stoff.paint(Color("7fa396"), "metall", 1.2, 0.7, 0.4)
	for x: float in [-3.4, -0.4, 2.6]:
		Shapes.add(self, Shapes.round_box(Vector3(0.35, HIGH, 0.3), 0.08), steel, Vector3(x, HIGH / 2.0, -DEEP / 2.0 + 0.1))
		for y: float in [0.8, 2.2, 3.6]:
			Shapes.add(self, Shapes.ball(0.09), steel, Vector3(x, y, -DEEP / 2.0 + 0.27))
	var stream := Stoff.paint(Color("2f86b8"), "eis", 2.4, 0.3)
	Shapes.add(self, Shapes.box(Vector3(9.4, 0.03, 1.5)), stream, Vector3(-1.8, 0.01, 1.9))
	_block(Vector3(2.6, 0.8, 1.6), Vector3(-1.4, 0.8, -3.2), Color("6e4a3a"), 7)
	_block(Vector3(1.6, 1.7, 1.6), Vector3(0.9, 1.7, -3.2), Color("a86a3a"), 4)
	var wheel := Shapes.add(self, Shapes.ring(0.42, 0.58), Stoff.paint(Color("c23b2a"), "metall", 0.8, 0.8, 0.3), Vector3(1.2, 3.1, -3.9))
	wheel.rotation.x = PI / 2.0
	for i in 2:
		Shapes.add(self, Shapes.box(Vector3(1.0, 0.1, 0.1)), steel, Vector3(1.2, 3.1, -3.9)).rotation.z = i * PI / 2.0
	_write("< Meer      Spüle >", Vector3(-1.9, 2.9, -4.05), 0.27, Color("c9e0d4"))
	# Nasse Tapser führen in die Wand hinein.
	for i in 5:
		var step := Shapes.add(self, Dressing._quad(0.42), Dressing._cutout("tapser", Color(0.12, 0.25, 0.28, 0.8)), Vector3(0.6 + i * 0.62, 0.02, 0.1 + (i % 2) * 0.32))
		step.rotation = Vector3(-PI / 2.0, 0, 0)
	for part: Array in [[Vector3(0.35, HIGH + 0.02, DEEP), Vector3(3.6, HIGH, 0)], [Vector3(3.4, HIGH, 0.3), Vector3(5.4, HIGH - 0.02, DEEP / 2.0 - 0.15)], [Vector3(3.4, 0.3, DEEP), Vector3(5.4, HIGH + 0.02, 0)]]:
		var wall := _block(part[0], part[1], _look[2], _look[3])
		wall.collision_layer = 0
		_false_front.append(wall)
	_block(Vector3(1.6, 1.0, 1.6), Vector3(5.9, 1.0, -3.0), Color("d8a95a"), 4)
	_write("Psst.", Vector3(5.2, 2.6, -4.05), 0.5, Color("ffd98a"))
	_button(Vector3(0.9, 1.7, -3.2))
	_button(Vector3(5.9, 1.0, -3.0))
	_button(Vector3(5.6, 0, 2.6))


## Knusperringe als Klettergerüst, dazu das Spielzeug aus der Packung.
func _fill_box() -> void:
	for ring: Array in [[Vector3(-0.8, 0, 0.4), 0.9, 0], [Vector3(1.5, 0, -1.4), 1.8, 1], [Vector3(3.9, 0, -2.5), 2.7, 2], [Vector3(4.6, 0, 1.8), 0.9, 3], [Vector3(-2.4, 0, 2.8), 0.9, 1]]:
		_rings(ring[0], ring[1], ring[2])
	# Ein Ring steht hochkant, in seiner Mitte steckt etwas.
	var tall := Shapes.add(self, Shapes.ring(0.75, 1.55), Stoff.paint(Color("e07a3a"), "toast", 0.9), Vector3(1.6, 1.5, 2.5))
	tall.rotation = Vector3(PI / 2.0, 0.5, 0)
	_button(Vector3(1.6, 0.75, 2.5))
	var words := _write("NEU! Mit\nÜberraschung!", Vector3(-0.6, 2.9, -4.05), 0.62, (_look[2] as Color).darkened(0.35))
	words.scale.x = -1.0
	var red := Stoff.paint(Color("d23a2c"), "keramik", 1.0, 0.5)
	var rocket := Node3D.new()
	rocket.position = Vector3(5.6, 0, -3.1)
	rocket.rotation.z = -0.12
	add_child(rocket)
	Shapes.add(rocket, Shapes.tube(0.42, 0.55, 1.9), Stoff.paint(Color("e9eef2"), "keramik", 1.0, 0.5), Vector3(0, 1.3, 0))
	Shapes.add(rocket, Shapes.tube(0.0, 0.42, 0.9), red, Vector3(0, 2.7, 0))
	Shapes.add(rocket, Shapes.ball(0.24), Shapes.paint(Color("6fc4f0"), 0.1, 0.4), Vector3(0, 1.7, 0.4)).scale.z = 0.4
	for i in 3:
		var fin := Shapes.add(rocket, Shapes.box(Vector3(0.1, 0.9, 0.6)), red, Vector3(sin(i * TAU / 3.0), 0.45, cos(i * TAU / 3.0)) * Vector3(0.6, 1, 0.6))
		fin.rotation.y = i * TAU / 3.0
	_border(Vector3(1.4, 4, 1.4), Vector3(5.6, 4, -3.1))
	_button(Vector3(3.9, 2.7, -2.5))
	_button(Vector3(6.2, 0, 3.4))


## Gestapelte Ringe, auf denen man stehen kann.
func _rings(at: Vector3, high: float, tone: int) -> void:
	for i in roundi(high / 0.9):
		var skin := Stoff.paint([Color("e8b04a"), Color("c9543a"), Color("7fb35a"), Color("5b8fc8")][(tone + i) % 4], "toast", 0.9)
		Shapes.add(self, Shapes.ring(0.32, 1.12), skin, at + Vector3(0.05 * (i % 2), i * 0.9 + 0.45, 0)).scale.y = 1.12
	var body := StaticBody3D.new()
	body.collision_layer = Block.WORLD_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = 1.0
	shape.shape.height = high
	shape.position = at + Vector3.UP * high / 2.0
	body.add_child(shape)
	add_child(body)


## Bett aus einer Streichholzschachtel, Tisch aus einer Garnrolle.
func _fill_nest() -> void:
	var linen := Stoff.paint(Color("d8c8ae"), "leinen", 0.8)
	_block(Vector3(3.6, 0.7, 2.0), Vector3(4.6, 0.7, -2.9), Color("b8482f"), 7)
	Shapes.add(self, Shapes.round_box(Vector3(3.0, 0.3, 1.7), 0.12), Stoff.paint(Color("5b7fb0"), "leinen", 0.7), Vector3(4.3, 0.82, -2.9))
	Shapes.add(self, Shapes.round_box(Vector3(0.7, 0.35, 1.3), 0.15), linen, Vector3(6.0, 0.95, -2.9))
	_sleeper = Node3D.new()
	_sleeper.position = Vector3(5.6, 1.0, -2.9)
	add_child(_sleeper)
	var fur := Stoff.fur(Color("9fb0ba"), 0.04, 0.0, 1.2, 5)
	var pink := Shapes.paint(Color("e79ab0"))
	Shapes.add(_sleeper, Shapes.ball(0.34), fur, Vector3(-0.35, 0.1, 0)).scale = Vector3(1.4, 0.8, 1.0)
	Shapes.add(_sleeper, Shapes.ball(0.25), fur, Vector3(0.3, 0.2, 0.05))
	for side: float in [-1.0, 1.0]:
		Shapes.add(_sleeper, Shapes.ball(0.16), pink, Vector3(0.4, 0.4, side * 0.2)).scale = Vector3(0.4, 1, 1)
	Shapes.add(_sleeper, Shapes.ball(0.05), pink, Vector3(0.22, 0.14, 0.3))
	Efx.steady(_sleeper, "zzz", Vector3(0.3, 0.6, 0))
	# Garnrolle, Korken, Fingerhut
	var wood := Stoff.paint(Color("c99a62"), "holz", 1.0)
	for y: float in [0.1, 0.9]:
		Shapes.add(self, Shapes.tube(1.0, 1.0, 0.2), wood, Vector3(0.6, y, 0.4))
	for i in 7:
		Shapes.add(self, Shapes.ring(0.55, 0.75), Stoff.paint(Color("2f8f86"), "leinen", 0.4), Vector3(0.6, 0.24 + i * 0.095, 0.4)).scale.y = 0.6
	_pillar(Vector3(0.6, 0, 0.4), 0.98, 1.0)
	Shapes.add(self, Shapes.ball(0.35), Stoff.paint(Color("ffcf45"), "kaese", 0.7), Vector3(0.9, 1.15, 0.3)).scale = Vector3(1, 0.6, 0.8)
	for spot: Vector3 in [Vector3(-1.0, 0, 1.4), Vector3(2.2, 0, 1.3)]:
		Shapes.add(self, Shapes.tube(0.42, 0.36, 0.6), Stoff.paint(Color("b98a5c"), "toast", 0.9), spot + Vector3.UP * 0.3)
		_pillar(spot, 0.4, 0.6)
	# Regal aus Dominosteinen, dahinter die Bilder
	_block(Vector3(1.7, 1.0, 1.0), Vector3(-2.3, 1.0, -3.6), Color("2a2624"), 3)
	_block(Vector3(3.2, 0.22, 1.1), Vector3(0.3, 2.1, -3.7), Color("8f5543"), 0)
	for i in 6:
		Shapes.add(self, Shapes.ball(0.09), Shapes.paint(Color("f4efe6"), 0.3), Vector3(-2.8 + (i % 3) * 0.5, 0.35 + (i / 3) * 0.35, -3.1)).scale.z = 0.3
	_picture(Vector3(2.7, 3.0, -4.02), "Oma")
	_picture(Vector3(-0.8, 3.12, -4.02), "DIE\nKATZE\n(böse)")
	_picture(Vector3(0.9, 3.12, -4.02), "Bester\nKäse\n1987")
	var lights := FairyLights.make(Vector3.ZERO, 12.0)
	lights.rotation.y = PI / 2.0
	lights.position = Vector3(0, 4.35, -3.95)
	add_child(lights)
	var rug := Shapes.add(self, Shapes.tube(2.6, 2.6, 0.03), Stoff.paint(Color("a8402c"), "leinen", 0.9), Vector3(0.6, 0.015, 0.6))
	rug.scale.z = 0.8
	_button(Vector3(0.6, 0.98, 0.4))
	_button(Vector3(1.3, 2.1, -3.7))
	_button(Vector3(3.4, 0.9, -2.7))


func _pillar(at: Vector3, radius: float, high: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Block.WORLD_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = radius
	shape.shape.height = high
	shape.position = at + Vector3.UP * high / 2.0
	body.add_child(shape)
	add_child(body)


func _picture(at: Vector3, words: String) -> void:
	Shapes.add(self, Shapes.round_box(Vector3(1.2, 1.2, 0.1), 0.04), Stoff.paint(Color("c79a4a"), "holz", 0.7), at)
	Shapes.add(self, Shapes.box(Vector3(0.98, 0.98, 0.12)), Stoff.paint(Color("e6d6b4"), "papier", 1.0), at)
	_write(words, at + Vector3(0, 0, 0.08), 0.24, Color("4a2418"))


## Fünf Klangplatten und eine Tänzerin. Stehen beide auf den äußeren Platten, öffnet sich ihr Podest.
func _fill_music() -> void:
	for i in 5:
		var plate := TonePlate.new()
		plate.tone = i + 1
		plate.area = Vector3(1.25, 0.16, 2.3)
		plate.position = Vector3(-3.0 + i * 1.5, 0.02, 1.6)
		add_child(plate)
		_plates.append(plate)
	var gold := Stoff.paint(Color("ffc93c"), "metall", 0.8, 0.4, 0.8)
	_pillar(Vector3(0, 0, -1.9), 1.5, 0.9)
	Shapes.add(self, Shapes.tube(1.35, 1.5, 0.9), Stoff.paint(Color("a83a4a"), "keramik", 1.0, 0.6), Vector3(0, 0.45, -1.9))
	Shapes.add(self, Shapes.ring(1.28, 1.5), gold, Vector3(0, 0.88, -1.9))
	_dancer = Node3D.new()
	_dancer.position = Vector3(0, 0.9, -1.9)
	add_child(_dancer)
	var skin := Shapes.paint(Color("f4d8c4"), 0.4)
	var dress := Shapes.paint(Color("f7b8c8"), 0.5)
	Shapes.add(_dancer, Shapes.tube(0.03, 0.05, 0.7), skin, Vector3(0, 0.35, 0))
	Shapes.add(_dancer, Shapes.tube(0.16, 0.85, 0.22), dress, Vector3(0, 0.78, 0))
	Shapes.add(_dancer, Shapes.tube(0.17, 0.12, 0.5), dress, Vector3(0, 1.05, 0))
	Shapes.add(_dancer, Shapes.ball(0.19), skin, Vector3(0, 1.52, 0))
	Shapes.add(_dancer, Shapes.ball(0.12), Shapes.paint(Color("4a2418")), Vector3(0, 1.74, -0.04))
	for side: float in [-1.0, 1.0]:
		Shapes.add(_dancer, Shapes.tube(0.035, 0.05, 0.75), skin, Vector3(side * 0.24, 1.55, 0)).rotation.z = side * -0.5
	Shapes.add(_dancer, Shapes.tube(0.04, 0.05, 0.7), skin, Vector3(0.3, 0.6, -0.2)).rotation = Vector3(0.5, 0, 1.1)
	# Walze mit Stiften und Kamm an der Wand
	var roll := Shapes.add(self, Shapes.tube(0.8, 0.8, 5.0), gold, Vector3(3.3, 1.0, -3.2))
	roll.rotation.z = PI / 2.0
	for i in 26:
		var turn := i * 2.4
		Shapes.add(roll, Shapes.ball(0.06), gold, Vector3(cos(turn) * 0.82, -2.3 + i * 0.18, sin(turn) * 0.82))
	_border(Vector3(4.6, 4, 1.4), Vector3(3.9, 4, -3.2))
	_write("Der erste und\nder letzte Ton\ngehören zusammen.", Vector3(-0.2, 3.35, -4.25), 0.3, Color("ffdf9a"))
	_button(Vector3(5.9, 0, 0.2))
	for side: float in [-1.0, 1.0]:
		var prize := _button(Vector3(side * 0.9, 0.9, -1.5))
		prize.visible = false
		prize.process_mode = Node.PROCESS_MODE_DISABLED
		_prizes.append(prize)


## Winterlandschaft unter Glas mit einem Häuschen.
func _fill_globe() -> void:
	var snow := Landscape.new()
	snow.area = Vector2(WIDE - 0.4, DEEP - 0.4)
	snow.bumps = [Vector4(3.6, -1.8, 3.4, 1.3), Vector4(0.2, 2.9, 1.9, 0.6), Vector4(-2.2, 1.0, 1.8, 0.4), Vector4(5.6, 2.6, 2.2, 0.8)]
	snow.color = Color("e8f2f8")
	add_child(snow)
	var wood := Color("9a4a34")
	_block(Vector3(2.2, 1.0, 1.8), Vector3(0.4, 1.0, -2.6), wood, 0)
	var roof := PrismMesh.new()
	roof.size = Vector3(2.7, 1.0, 2.2)
	Shapes.add(self, roof, Stoff.paint(Color("eef6fa"), "zucker", 1.0), Vector3(0.4, 1.5, -2.6))
	Shapes.add(self, Shapes.box(Vector3(0.4, 0.9, 0.4)), Stoff.paint(wood, "stein", 0.8), Vector3(1.0, 1.9, -2.9))
	_border(Vector3(2.5, 2.0, 2.0), Vector3(0.4, 3.0, -2.6))
	for x: float in [-0.3, 1.1]:
		Shapes.add(self, Shapes.box(Vector3(0.4, 0.4, 0.05)), Shapes.paint(Color("ffc65a"), 0.5, 1.8), Vector3(x, 0.6, -1.7))
	Shapes.add(self, Shapes.box(Vector3(0.45, 0.75, 0.05)), Stoff.paint(Color("5a2a1e"), "holz", 0.6), Vector3(0.4, 0.38, -1.69))
	_lamp(Vector3(0.4, 0.8, -1.0), Color("ffb45a"), 2.0, 4.0)
	for tree: Vector3 in [Vector3(-2.0, 0, -2.2), Vector3(5.8, 0.3, -0.6), Vector3(-3.4, 0, 3.0), Vector3(2.9, 0.1, 2.5)]:
		var green := Stoff.paint(Color("3f7a5a"), "papier", 0.8)
		var white := Stoff.paint(Color("e8f2f8"), "zucker", 0.8)
		for i in 3:
			Shapes.add(self, Shapes.tube(0.0, 0.85 - i * 0.2, 0.9), green, tree + Vector3(0, 0.7 + i * 0.5, 0))
			Shapes.add(self, Shapes.tube(0.0, 0.5 - i * 0.12, 0.5), white, tree + Vector3(0, 0.95 + i * 0.5, 0))
		_pillar(tree, 0.42, 2.6)
	var man := Snowman.new()
	man.position = Vector3(-1.0, 0, -0.2)
	man.scale = Vector3.ONE * 0.6
	add_child(man)
	_border(Vector3(1.0, 1.8, 1.0), Vector3(-1.0, 1.8, -0.2))
	Sparkle.steady(self, Vector3(0, 5.0, 0), {"mask": "flocke", "color": Color(1.0, 1.1, 1.2, 0.9), "amount": 90, "life": 6.0, "size": 0.16, "speed": 0.5, "area": Vector3(6.6, 0.6, 4.0), "dir": Vector3.DOWN, "gravity": -0.25, "drift": 0.5, "fade_in": 0.2})
	_button(Vector3(3.6, 1.15, -1.8))
	_button(Vector3(5.9, 0.45, -1.9))
	_button(Vector3(-3.4, 0, 3.8))


## Die Katze sammelt auch: goldene Statue, Säulen, roter Teppich und gerahmte Beute.
func _fill_shrine() -> void:
	var gold := Stoff.paint(Color("ffc22e"), "metall", 1.0, 0.45, 0.85)
	gold.set_shader_parameter("glow", 0.1)
	Shapes.add(self, Shapes.box(Vector3(2.6, 0.03, 7.0)), Stoff.paint(Color("c22a24"), "leinen", 0.9), Vector3(0.6, 0.015, 0.6))
	_block(Vector3(4.4, 0.5, 2.8), Vector3(0.6, 0.5, -2.8), Color("8f6a4a"), 6)
	_block(Vector3(3.0, 1.0, 1.8), Vector3(0.6, 1.0, -3.2), Color("a87a52"), 6)
	_statue = Node3D.new()
	_statue.position = Vector3(0.6, 1.0, -3.3)
	add_child(_statue)
	Shapes.add(_statue, Shapes.ball(0.8), gold, Vector3(0, 0.75, 0)).scale = Vector3(0.9, 1.1, 0.8)
	Shapes.add(_statue, Shapes.ball(0.55), gold, Vector3(0, 1.85, 0.12)).scale = Vector3(1.1, 0.92, 0.9)
	for side: float in [-1.0, 1.0]:
		Shapes.add(_statue, Shapes.tube(0.0, 0.24, 0.46), gold, Vector3(side * 0.33, 2.38, 0.05)).rotation.z = side * -0.22
		Shapes.add(_statue, Shapes.ball(0.1), Shapes.paint(Color("5fe08a"), 0.1, 1.6), Vector3(side * 0.22, 1.92, 0.57)).scale.z = 0.5
		Shapes.add(_statue, Shapes.ball(0.2), gold, Vector3(side * 0.28, 0.14, 0.62)).scale = Vector3(1, 0.7, 1.4)
		for z: float in [-2.6, 0.6]:
			var at := Vector3(0.6 + side * 3.1, 0, z)
			Shapes.add(self, Shapes.tube(0.36, 0.42, 3.6), Stoff.paint(Color("d8c8b0"), "stein", 1.2), at + Vector3.UP * 1.8)
			Shapes.add(self, Shapes.ring(0.3, 0.56), gold, at + Vector3.UP * 0.15)
			Shapes.add(self, Shapes.ring(0.26, 0.5), gold, at + Vector3.UP * 3.5)
			_pillar(at, 0.42, 3.6)
	_border(Vector3(1.6, 4, 1.2), Vector3(0.6, 5, -3.4))
	_picture(Vector3(-1.9, 2.9, -4.02), "Maus\nNr. 1")
	_picture(Vector3(3.1, 2.9, -4.02), "Maus\nNr. 2")
	_picture(Vector3(5.4, 2.9, -4.02), "Funke?\nEis?\n(bald)")
	for i in 3:
		var ball := Shapes.add(self, Shapes.ball(0.5), Stoff.paint([Color("c23b2a"), Color("4b8fc8"), Color("5fae6e")][i], "leinen", 0.5), Vector3(5.4 + (i % 2) * 0.9, 0.5 + (0.8 if i == 2 else 0.0), 2.6 + (i % 2) * 0.3))
		ball.rotation = Vector3(i, i * 2.0, 0)
	_border(Vector3(1.9, 3, 1.4), Vector3(5.9, 3, 2.8))
	_block(Vector3(1.5, 0.9, 1.5), Vector3(5.9, 0.9, -3.2), Color("8f6a4a"), 6)
	_lamp(Vector3(0.6, 3.6, -1.0), Color("ffd27a"), 4.0, 7.0)
	_button(Vector3(5.9, 0.9, -3.2))
	_button(Vector3(-0.5, 1.0, -2.75))
	# Hinter dem Wollknäuel, von vorn kaum zu sehen
	_button(Vector3(5.6, 0, 1.2))


## Runde Kammern voller Löcher und Käsekugeln.
func _fill_cheese() -> void:
	var skin := Color("f0b444")
	for step: Array in [[Vector3(2.2, 0.9, 1.8), Vector3(5.6, 0.9, 1.6)], [Vector3(2.4, 1.8, 1.9), Vector3(5.4, 1.8, -0.4)], [Vector3(2.0, 1.0, 1.6), Vector3(-0.6, 1.0, -2.6)], [Vector3(2.4, 2.6, 1.6), Vector3(2.6, 2.6, -2.7)]]:
		_block(step[0], step[1], skin, 5)
	var hollow := Stoff.paint(Color("a8661c"), "kaese", 1.0)
	for spot: Vector4 in [Vector4(-2.6, 2.7, -3.35, 0.55), Vector4(0.2, 3.2, -3.85, 0.7), Vector4(3.4, 3.6, -3.45, 0.4), Vector4(-0.9, 1.9, -3.8, 0.3)]:
		Shapes.add(self, Shapes.ball(spot.w), hollow, Vector3(spot.x, spot.y, spot.z)).scale.z = 0.35
	for spot: Vector4 in [Vector4(-1.4, 0, 2.6, 0.6), Vector4(1.4, 0, 2.2, 0.4), Vector4(-3.0, 0, 1.0, 0.35)]:
		Shapes.add(self, Shapes.ball(spot.w), Stoff.paint(skin, "kaese", 1.2), Vector3(spot.x, spot.w * 0.8, spot.z))
		_pillar(Vector3(spot.x, 0, spot.z), spot.w * 0.85, spot.w * 1.7)
	_write("Hier war\nFamilie Maus", Vector3(1.8, 1.9, -1.86), 0.24, Color("7a3f10"))
	_button(Vector3(5.4, 1.8, -0.4))
	_button(Vector3(2.6, 2.6, -2.7))
	_button(Vector3(0.9, 0, -3.0))


func _live(delta: float) -> void:
	if not _false_front.is_empty():
		var someone := get_tree().get_nodes_in_group("players").any(func(p: Player) -> bool: return p.global_position.x - global_position.x > 3.3)
		_seen_through = move_toward(_seen_through, 0.92 if someone else 0.0, 3.0 * delta)
		for wall in _false_front:
			wall.mesh_instance.transparency = _seen_through
	if _dancer != null:
		_dancer.rotation.y += delta * 1.1
		if not _prizes.is_empty() and _plates[0].is_down and _plates[4].is_down:
			for prize in _prizes:
				prize.visible = true
				prize.process_mode = Node.PROCESS_MODE_INHERIT
			_prizes.clear()
			Sfx.play("raetsel")
			Efx.burst(self, "konfetti", _dancer.global_position + Vector3.UP, 1.4)
