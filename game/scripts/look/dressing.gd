class_name Dressing
extends Node3D
## Richtet einen Abschnitt ein: Flecken, Krümel, Kräuter, hängende Sachen, Mondlicht und die Küche dahinter.
## Alles ist nur Schmuck. Der Zufall hängt am Namen, ein Abschnitt sieht also immer gleich aus.

const FLOOR_Y := -13.0
const STAINS := [
	["kaffeerand", Color(0.16, 0.07, 0.05, 0.75), 2.4], ["spritzer", Color(0.153, 0.057, 0.041, 0.6), 2.0],
	["mehl", Color(0.938, 0.966, 0.982, 0.55), 3.4], ["kruemel", Color(0.85, 0.62, 0.36, 1.0), 2.2],
	["risse", Color(0.109, 0.04, 0.029, 0.7), 2.4], ["kruemel", Color(0.95, 0.93, 1.0, 1.0), 1.8],
]
## Im Kühlschrank liegen Reif und Eisrisse statt Krümeln und Kaffee.
const FROST := [
	["mehl", Color(0.8, 0.92, 1.0, 0.4), 3.4], ["risse", Color(0.8, 0.95, 1.0, 0.55), 2.8],
	["mehl", Color(0.7, 0.88, 1.0, 0.32), 3.0], ["spritzer", Color(0.75, 0.92, 1.0, 0.4), 1.8],
]

## So weit neben der Mitte liegt der Laufweg. Dort liegt nur halb so viel, und Flecken sind blasser.
const LANE := 3.2

var crumbs: Crumbs
var _strewn := 0
var _random := RandomNumberGenerator.new()
var _room: Level
var _floors: Array[Block] = []
var _motes: GPUParticles3D
var _walls := 0
## Alle Böden von oben gesehen: x und z.
var _bounds := Rect2()


static func furnish(room: Level) -> Dressing:
	var dressing := Dressing.new()
	dressing.name = "Schmuck"
	dressing._room = room
	room.get_node("World").add_child(dressing)
	return dressing


func _ready() -> void:
	_random.seed = hash(_room.title)
	crumbs = Crumbs.new()
	add_child(crumbs)
	for block: Node in _room.get_node("World/Blocks").get_children():
		if not block is Block or block.invisible:
			continue
		var what := String(block.name)
		if what.begins_with("Boden") or what.begins_with("Platz") or _room.route == null and block.size.x >= 11.0 and block.size.z >= 2.0:
			_floors.append(block)
			_bounds = _bounds.expand(Vector2(block.position.x - block.size.x / 2.0, block.position.z - block.size.z / 2.0)).expand(Vector2(block.position.x + block.size.x / 2.0, block.position.z + block.size.z / 2.0))
			_dirty(block)
			if block.size.x >= 11.0:
				_lay_out(block)
		elif what.begins_with("Wand") and block.size.x == 1.0 and block.size.z >= 2.0:
			_hang_on(block)
		elif what.begins_with("Rueck"):
			_line_up(block)
	_kitchen()
	_moonlight()
	_scatter_toys()
	var spot := _room.get_node_or_null("%Tor") as Node3D
	if spot != null:
		var goal := PeaGoal.new()
		goal.crumbs = crumbs
		goal.position = spot.position
		add_child(goal)
	_motes = Sparkle.steady(self, Vector3.ZERO, {"mask": "punkt", "color": Color(0.953, 1.107, 1.196, 0.55), "amount": 90, "life": 9.0, "size": 0.075, "speed": 0.25, "spread": 180.0, "area": Vector3(10, 4, 9), "drift": 0.6, "fade_in": 0.3, "add": true})


func _process(_delta: float) -> void:
	_motes.global_position = _room.camera.focus + Vector3.UP * 2.0


## Liegt hier im Boden ein Becken, eine Platte oder steht etwas darauf?
func _is_free(at: Vector3, room_needed: float) -> bool:
	for thing: Thing in get_tree().get_nodes_in_group("things"):
		var way := at - thing.global_position
		if absf(way.x) < thing.size.x / 2.0 + room_needed and absf(way.z) < thing.size.z / 2.0 + room_needed:
			return false
	return not _room.get_node("World/Blocks").get_children().any(func(b: Node) -> bool:
		return b is Block and not b.invisible and b.position.y > at.y + 0.1 \
			and absf(at.x - b.position.x) < b.size.x / 2.0 + room_needed and absf(at.z - b.position.z) < b.size.z / 2.0 + room_needed)


## Damit der Boden nicht überall gleich aussieht: ein Tuch, ein Brett, eine Zeitung oder Backpapier auf freien Stücken.
func _lay_out(block: Block) -> void:
	var z := block.position.z + block.size.z / 2.0 - 3.2
	var low := block.position.z - block.size.z / 2.0 + 3.0
	while z > low:
		var at := Vector3(block.position.x + _random.randf_range(-1.6, 1.6), block.position.y, z)
		var wide := _random.randf_range(4.2, 6.4)
		var deep := _random.randf_range(3.2, 4.4)
		var spots: Array[Vector3] = []
		for x: float in [-0.5, 0.0, 0.5]:
			for part: float in [-0.6, 0.0, 0.6]:
				spots.append(at + Vector3(x * wide, 0, part * deep))
		if not spots.all(func(p: Vector3) -> bool: return _is_free(p, 0.4) and not _in_riddle(p)):
			z -= 1.5
			continue
		_mat(at, Vector2(wide, deep), _random.randf_range(-0.28, 0.28), _random.randi() % 4)
		z -= deep + _random.randf_range(4.0, 8.0)


func _mat(at: Vector3, extent: Vector2, turn: float, kind: int) -> void:
	var look: Array = [
		["leinen", Color("a8402c"), Color("d8c8ae"), 1.1], ["holz", Color("a8764a"), Color("6e4a30"), 3.0],
		["papier", Color("8f8a7c"), Color("b8b2a0"), 1.6], ["leinen", Color("3f6a8c"), Color("c8d4dc"), 1.1],
	][kind]
	if _room.cold:
		look = [["eis", Color("7fb4d0"), Color("b8dcec"), 3.0], ["papier", Color("7a94a8"), Color("a8c0d0"), 1.6], ["leinen", Color("3f6a8c"), Color("9cc0d4"), 1.1], ["metall", Color("7f9cb0"), Color("a8c0d0"), 3.0]][kind]
	# Unten der Rand, darüber die Fläche, dazwischen ein schmaler Streifen. Alles so flach, dass niemand darüber stolpert.
	for layer: Array in [[0.0, look[2], 0.006], [0.18, look[1], 0.010], [0.5, look[2], 0.013], [0.58, look[1], 0.016]]:
		var sheet := PlaneMesh.new()
		sheet.size = extent - Vector2.ONE * layer[0] * 2.0
		var part := Shapes.add(self, sheet, Stoff.paint(layer[1], look[0], look[3], 1.2), at + Vector3.UP * layer[2])
		part.rotation.y = turn
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Rätselfelder im Kühlschrank bleiben frei, sonst verdeckt der Reif die Zeichen.
func _in_riddle(at: Vector3) -> bool:
	return get_tree().get_nodes_in_group("riddles").any(func(r: Riddle) -> bool:
		return at.z > r.global_position.z and at.z < r.global_position.z + r.length and absf(at.x - r.global_position.x) < Riddle.REACH)


func _dirty(block: Block) -> void:
	var area := block.size.x * block.size.z
	for i in int(area / 13.0):
		var stains: Array = FROST if _room.cold else STAINS
		var stain: Array = stains[_random.randi() % stains.size()]
		var at := block.position + Vector3(_random.randf_range(-0.46, 0.46) * block.size.x, 0, _random.randf_range(-0.42, 0.42) * block.size.z)
		if not _is_free(at, 0.6) or _room.cold and _in_riddle(at):
			continue
		var decal := Decal.new()
		var wide: float = stain[2] * _random.randf_range(0.6, 1.1)
		decal.size = Vector3(wide, 0.5, wide)
		decal.texture_albedo = Stoff.mask(stain[0])
		decal.modulate = stain[1]
		if absf(at.x - block.position.x) < LANE:
			decal.modulate.a *= 0.65
		decal.cull_mask = 1
		decal.position = at
		decal.rotation.y = _random.randf() * TAU
		decal.distance_fade_enabled = true
		decal.distance_fade_begin = 34.0
		add_child(decal)
	for i in int(area / 16.0):
		var at := block.position + Vector3(_random.randf_range(-0.45, 0.45) * block.size.x, 0, _random.randf_range(-0.4, 0.4) * block.size.z)
		if _is_free(at, 0.5) and not (_room.cold and _in_riddle(at)):
			# Erst würfeln, dann weglassen: Alles andere im Abschnitt bleibt, wo es war.
			var kind: int = [0, 1, 2, 0, 1, 2, 3, 4][_random.randi() % 8]
			_strewn += 1
			if not _in_riddle(at) and (absf(at.x - block.position.x) > LANE or _strewn % 2 == 0):
				crumbs.add(at, kind)


## Kleinkram zum Anfassen am Rand des Wegs: Klingeln, Blumen, Teelichter. Nie in Rätseln, bei Gefahren oder beim Boss.
func _scatter_toys() -> void:
	if _room.route == null or _room.song == "boss":
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(_room.title + "Kleinkram")
	var kinds: Array[Plaything.What] = Plaything.ICY if _room.cold else Plaything.WARM
	var placed: Array[Vector3] = []
	var next := dice.randi() % kinds.size()
	for block: Node in _room.get_node("World/Blocks").get_children():
		if not block is Block or block.invisible or not ["Boden", "Platz", "Seite"].any(func(what: String) -> bool: return String(block.name).begins_with(what)):
			continue
		var wanted := clampi(roundi(block.size.x * block.size.z / 48.0), 1, 4)
		for attempt in 40:
			if wanted <= 0:
				break
			var part := Vector2(dice.randf_range(-1.0, 1.0), dice.randf_range(-1.0, 1.0))
			var at: Vector3 = block.position + Vector3(part.x * (block.size.x / 2.0 - 1.1), 0, part.y * (block.size.z / 2.0 - 1.1))
			if String(block.name).begins_with("Boden") and absf(at.x - block.position.x) < LANE:
				continue
			if block.size.x < 4.0 or block.size.z < 4.0 or not _toy_fits(at) or placed.any(func(p: Vector3) -> bool: return p.distance_to(at) < 5.0):
				continue
			var toy := Plaything.make(kinds[next % kinds.size()], at, dice.randi() % 100)
			toy.rotation.y = dice.randf_range(-0.4, 0.4)
			add_child(toy)
			placed.append(at)
			next += 1
			wanted -= 1


func _toy_fits(at: Vector3) -> bool:
	if not _is_free(at, 0.9) or _in_riddle(at):
		return false
	var near := func(n: Node3D, far: float) -> bool: return n.global_position.distance_to(at) < far
	for name_of: Array in [["hazards", 3.0], ["hideouts", 3.0], ["riddles", 2.0]]:
		if get_tree().get_nodes_in_group(name_of[0]).any(near.bind(name_of[1])):
			return false
	for thing: Node in _room.get_node("World").get_children():
		if thing is Landscape:
			var way: Vector3 = at - thing.position
			if absf(way.x) < thing.area.x / 2.0 and absf(way.z) < thing.area.y / 2.0 and thing.height_at(way.x, way.z) > 0.04:
				return false
		elif (thing is Pudding or thing is GoldButton or thing is TonePlate or thing is Heavy) and near.call(thing, 2.4):
			return false
		elif thing is Lift and near.call(thing, 4.0):
			return false
	return not _room.get_node("World/Stars").get_children().any(near.bind(1.2)) \
		and not _room.get_node("%Checkpoints").get_children().any(near.bind(2.0))


## Stünde hier etwas zwischen der Kamera und einem Boden weiter hinten? Mauern werden durchsichtig, Töpfe nicht.
func _hides_way(at: Vector3) -> bool:
	if _room.route == null:
		return false
	for area in _room.route.areas:
		if at.x < area.position.x - 0.7 or at.x > area.end.x + 0.7 or area.position.z > at.z:
			continue
		var ground := area.position.y + 1.6
		var near := maxf(at.z - area.end.z, 0.0)
		var far := minf(at.z - area.position.z, 16.0)
		if far > near and ground + near * 0.84 < at.y + 1.6 and ground + 1.4 + far * 0.84 > at.y:
			return true
	return false


## Auf den Mauern hinter einem Platz stehen Kräuter, im Kühlschrank Vorräte.
func _line_up(wall: Block) -> void:
	var x := wall.position.x - wall.size.x / 2.0 + 1.2
	while x < wall.position.x + wall.size.x / 2.0 - 0.8:
		if _hides_way(Vector3(x, wall.position.y, wall.position.z)):
			pass
		elif _room.cold:
			_groceries(Vector3(x, wall.position.y, wall.position.z))
		else:
			_herbs(Vector3(x, wall.position.y, wall.position.z))
		x += _random.randf_range(2.6, 5.0)


## Schmückt die Wand links: Kräutertöpfe oben, Kellen und Tücher davor, Spinnweben.
func _hang_on(wall: Block) -> void:
	var front := wall.position.x + 0.5
	var from := wall.position.z + wall.size.z / 2.0
	var top := wall.position.y
	var z := from - 1.4
	var slot := 0
	_walls += 1
	while z > from - wall.size.z + 1.0:
		slot += 1
		if _surprise(wall, front, z, slot):
			z -= _random.randf_range(2.6, 3.4)
			continue
		if _room.cold:
			_groceries(Vector3(wall.position.x, top, z))
			z -= _random.randf_range(3.0, 4.6)
			continue
		match _random.randi() % 4:
			0:
				_herbs(Vector3(wall.position.x, top, z))
			1:
				_ladle(Vector3(front + 0.22, top - 0.35, z))
				_ladle(Vector3(front + 0.22, top - 0.35, z - 0.8))
			2:
				_towel(Vector3(front + 0.14, top - 0.3, z))
			3:
				_herbs(Vector3(wall.position.x, top, z))
				_ladle(Vector3(front + 0.22, top - 0.35, z - 0.9))
		z -= _random.randf_range(2.6, 4.2)
	if _room.cold:
		_icicles(front, top, from, wall.size.z)
		return
	add_child(FairyLights.make(Vector3(front + 0.1, top - 0.12, wall.position.z), wall.size.z))
	var web := Shapes.add(self, _quad(1.5), _cutout("spinnennetz", Color(0.885, 0.936, 0.966, 0.55)), Vector3(front + 0.02, top - 0.78, from - 0.78))
	web.rotation.y = PI / 2.0
	web.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Zettel, Uhr, Kerzen und die Maus haben feste Plätze, damit jeder Abschnitt seine Überraschungen hat.
func _surprise(wall: Block, front: float, z: float, slot: int) -> bool:
	var low := wall.position.y - 2.5
	var notes: Array = Note.TEXTS.get(_room.title.get_slice(" ", 0), [])
	if notes.is_empty():
		return false
	if slot == 1 and _walls in [1, 5]:
		var note := Note.make(notes[0 if _walls == 1 else 1], _random.randf_range(-0.08, 0.08))
		note.position = _spot(wall, front + 1.2, low, z - (3.0 if _walls == 1 else 0.0), 0.9) + Vector3.UP * 0.7
		add_child(note)
		return true
	if slot == 1 and _walls == 3:
		var clock := KitchenClock.new()
		clock.position = _spot(wall, front + 0.95, low, z, 0.9) + Vector3.UP * 0.85
		clock.rotation = Vector3(-0.35, 0.3, 0)
		clock.scale = Vector3.ONE * 1.25
		add_child(clock)
		return true
	if slot == 2 and _walls == 3 or slot == 1 and _walls == 4 and get_tree().get_nodes_in_group("mice").is_empty():
		var mouse := Mouse.new()
		mouse.add_to_group("mice")
		mouse.position = Vector3(front, low, z)
		add_child(mouse)
		return true
	if slot == 2 or slot == 1 and _walls % 2 == 0:
		if _room.cold:
			_groceries(Vector3(wall.position.x, wall.position.y, z))
		else:
			_candle(_spot(wall, front + 0.55, low, z, 0.5))
		return true
	return false


## Freier Platz unten an der Wand, sonst oben auf der Mauer.
func _spot(wall: Block, x: float, low: float, z: float, room: float) -> Vector3:
	var half := wall.size.z / 2.0 - room
	for shift: float in [0.0, -1.5, 1.5, -3.0, 3.0, -4.5, 4.5]:
		var at := Vector3(x, low, z + shift)
		if absf(at.z - wall.position.z) < half and _has_room(at, room):
			return at
	return Vector3(wall.position.x, wall.position.y, z)


func _has_room(at: Vector3, room: float) -> bool:
	for thing: Node3D in _room.find_children("*", "Block", true, false) + get_tree().get_nodes_in_group("things"):
		var size: Vector3 = thing.get("size")
		var way := thing.position - at
		var over := thing is Thing or thing.position.y > at.y + 0.2 and thing.position.y - size.y < at.y + 0.2
		if over and absf(way.x) < size.x / 2.0 + room and absf(way.z) < size.z / 2.0 + room:
			return false
	for other in _room.find_children("*", "Node3D", true, false):
		if (other is Duck or other is Mouse or other is Star or other is Candle) and other.global_position.distance_to(at) < room + 0.9:
			return false
	return true


func _candle(at: Vector3) -> void:
	var candle := Candle.new()
	candle.tall = _random.randf_range(0.5, 0.95)
	candle.position = at
	add_child(candle)


## Vorräte oben auf der Kante.
func _groceries(at: Vector3) -> void:
	if _hides_way(at):
		return
	var item := Prop.new()
	item.shape = [Prop.Shape.MILK, Prop.Shape.BOTTLE, Prop.Shape.EGGS, Prop.Shape.BOTTLE][_random.randi() % 4]
	item.color = [Color("5fae6e"), Color("c9803a"), Color("74abcb")][_random.randi() % 3]
	item.size = 0.5 if item.shape == Prop.Shape.EGGS else 0.62
	item.position = at
	item.rotation.y = PI / 2.0 + _random.randf_range(-0.2, 0.2) if item.shape == Prop.Shape.EGGS else _random.randf() * TAU
	add_child(item)


## Eine Reihe Eiszapfen an der Oberkante, als ein einziges Netz gezeichnet.
func _icicles(front: float, top: float, from: float, long: float) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Shapes.tube(0.13, 0.0, 1.0)
	(many.mesh as CylinderMesh).radial_segments = 7
	many.instance_count = maxi(int(long * 2.6), 1)
	for i in many.instance_count:
		var size := _random.randf_range(0.25, 1.15)
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(0.7 + size * 0.5, size, 0.7 + size * 0.5)), Vector3(front + 0.06, top - 0.02 - size / 2.0, from - (i + _random.randf()) * long / many.instance_count)))
	var row := MultiMeshInstance3D.new()
	row.multimesh = many
	row.material_override = Shapes.paint(Color(0.75, 0.93, 1.0, 0.8), 0.05, 0.25)
	row.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(row)


func _herbs(at: Vector3) -> void:
	if _hides_way(at):
		return
	var pot := Node3D.new()
	pot.position = at
	add_child(pot)
	Shapes.add(pot, Shapes.tube(0.46, 0.34, 0.62), Stoff.paint(Color("b5654a"), "stein", 1.6, 1.6), Vector3(0, 0.31, 0))
	Shapes.add(pot, Shapes.ring(0.4, 0.52), Stoff.paint(Color("c47658"), "stein", 1.6, 1.6), Vector3(0, 0.6, 0))
	Shapes.add(pot, Shapes.tube(0.42, 0.42, 0.04), Stoff.paint(Color("3b211c"), "zucker", 0.8), Vector3(0, 0.56, 0))
	var leaf := PlaneMesh.new()
	leaf.orientation = PlaneMesh.FACE_Z
	leaf.size = Vector2(0.42, 0.62)
	leaf.center_offset = Vector3(0, 0.31, 0)
	leaf.subdivide_depth = 3
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = leaf
	many.instance_count = 26
	for i in many.instance_count:
		var part := float(i) / many.instance_count
		var turn := i * 2.4
		var lean := lerpf(0.15, 1.25, part)
		var tilt := Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, lean)
		many.set_instance_transform(i, Transform3D(tilt.scaled(Vector3.ONE * _random.randf_range(0.8, 1.25)), Vector3(sin(turn) * 0.16, 0.55 + (1.0 - part) * 0.5, cos(turn) * 0.16)))
		many.set_instance_color(i, Color(1, 1, 1).lerp(Color(0.75, 0.95, 1.1), _random.randf()))
	var bush := MultiMeshInstance3D.new()
	bush.multimesh = many
	var paint := ShaderMaterial.new()
	paint.shader = load("res://scripts/look/blatt.gdshader")
	paint.set_shader_parameter("maske", Stoff.mask("blatt"))
	paint.set_shader_parameter("color", Color("4f9a5c"))
	bush.material_override = paint
	pot.add_child(bush)


func _ladle(at: Vector3) -> void:
	var metal := Stoff.paint(Color("b4c6d0"), "metall", 1.0, 0.7, 0.6)
	Shapes.add(self, Shapes.ball(0.07), metal, at)
	var swing := Swing.new()
	swing.position = at
	add_child(swing)
	Shapes.add(swing, Shapes.box(Vector3(0.05, 1.05, 0.13)), metal, Vector3(0, -0.55, 0))
	var bowl := Shapes.add(swing, Shapes.ball(0.3), metal, Vector3(0.06, -1.2, 0))
	bowl.scale = Vector3(0.45, 1.0, 0.9)


func _towel(at: Vector3) -> void:
	var cloth := Shapes.add(self, Prop._curtain_mesh(Vector2(1.3, 1.6)), Prop._curtain([Color("b0381f"), Color("4b6fb8"), Color("c98a3a")][_random.randi() % 3]), at + Vector3.DOWN * 0.8)
	cloth.rotation.y = PI / 2.0
	var rod := Shapes.add(self, Shapes.tube(0.05, 0.05, 1.7), Stoff.paint(Color("b4c6d0"), "metall", 1.0, 0.7, 0.6), at)
	rod.rotation.x = PI / 2.0


## Schränke unter der Arbeitsplatte und tief unten der Fliesenboden, auf dem der Hintergrund steht.
func _kitchen() -> void:
	var middle := _bounds.get_center()
	var ground := Block.make(Vector3(_bounds.size.x + 95.0, 1, _bounds.size.y + 70.0), Vector3(middle.x + 13.0, FLOOR_Y, middle.y))
	ground.color = Color("3f5478") if _room.cold else Color("3a5a60")
	ground.pattern = 1
	add_child(ground)
	ground.collision_layer = 0
	(ground.mesh_instance.material_override as ShaderMaterial).set_shader_parameter("tile", 22.0)
	# Nur unter festem Boden, sonst sähe eine Lücke begehbar aus.
	for block in _floors:
		var under := block.position.y - block.size.y
		var parts := maxi(roundi(block.size.z / 6.0), 1)
		var deep := block.size.z / parts
		for i in parts:
			var middle_z := block.position.z + block.size.z / 2.0 - deep * (i + 0.5)
			var door := Block.make(Vector3(block.size.x - 1.2, under - FLOOR_Y, deep - 0.15), Vector3(block.position.x, under, middle_z))
			door.color = Color("33466c") if _room.cold else Color("522c24")
			add_child(door)
			door.collision_layer = 0
			Shapes.add(self, Shapes.ball(0.28), Stoff.paint(Color("d8a95a"), "metall", 1.0, 0.7, 0.6), Vector3(block.position.x + block.size.x / 2.0 - 0.5, under - 2.0, middle_z))
	add_child(Backdrop.make(_room, _bounds, _floors))


## Fensterlicht alle paar Meter, und am Ende wartet die Katze.
func _moonlight() -> void:
	for at in _room.route.walk(21.0) if _room.route != null else PackedVector3Array([Vector3.ZERO]):
		var light := Mood.window_light(self, at + Vector3(-15, 15.0, 5.0), at + Vector3(0.5, 0, 0))
		if _room.cold:
			light.light_color = Color("e6f4ff")
			light.light_energy = 13.0
	var end := _room.get_node_or_null("World/Blocks/WandEnde") as Block
	if end != null and _room.cold:
		var man := Snowman.new()
		man.position = Vector3(end.position.x + 5.0, end.position.y - 2.5, end.position.z + 1.6)
		man.rotation.y = -0.35
		add_child(man)
		var stop := Block.make(Vector3(1.8, 2.4, 1.6), man.position + Vector3.UP * 2.4)
		stop.invisible = true
		add_child(stop)
	elif end != null:
		var cat := Cat.new()
		cat.position = Vector3(end.position.x + 4.9, end.position.y - 2.5, end.position.z + 1.6)
		cat.rotation.y = -0.35
		add_child(cat)
		var body := Block.make(Vector3(1.9, 2.4, 1.6), cat.position + Vector3.UP * 2.4)
		body.invisible = true
		add_child(body)


static func _quad(size: float) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	return quad


static func _cutout(mask: String, color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = Stoff.mask(mask)
	paint.albedo_color = color
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint
