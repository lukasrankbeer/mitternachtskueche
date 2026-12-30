class_name Backdrop
extends Node3D
## Die Welt unterhalb des Wegs: Zimmerwände, Fenster, Kleinkram am Boden und bewegte Szenen (Diorama).
## Jeder Abschnitt hat andere Szenen. Sie stehen dort, wo man sie vom Weg aus am besten sieht, und nie vor dem Weg.

const FLOOR_Y := Dressing.FLOOR_Y
const SCENES := {
	"zuckerdose": ["tisch", "parade", "backen", "einkauf", "radio", "uhr"],
	"glas": ["putzen", "fisch", "waschen", "sauger", "garten", "muell"],
	"butterdose": ["bahn", "backen", "korb", "einkauf", "herd", "parade"],
	"popcorn": ["riese", "radio", "spielzeug", "fisch", "tisch", "sauger"],
	"vorratsschrank": ["muell", "spielzeug", "korb", "uhr", "garten"],
	"herdkante": ["herd", "sauger", "putzen", "kuehlschrank", "bahn", "waschen", "radio"],
	"toaster": ["riese", "parade", "kuehlschrank", "backen"],
	"tuerfach": ["eislauf", "paar", "milchsee", "eier", "dorf", "sardinen"],
	"gemuesefach": ["obst", "burg", "gondel", "reste", "iglu", "sardinen"],
	"eisschale": ["dorf", "iglu", "goetterspeise", "eislauf", "torte", "gondel"],
	"eisfach": ["torte", "dorf", "reste", "paar"],
}
## Höhen, auf denen Szenen stehen: am Boden oder auf einem Schränkchen. Große passen nur auf den Boden.
const LEVELS := [FLOOR_Y, -7.0, -3.5]
const SMALL := 9.0
## Weiter als ein Sprung, damit niemand hinüberwill.
const APART := 3.6
## Blickrichtung der Spielkamera, für die Frage, was man vom Weg aus sieht.
const EYE := Vector3(0, 10.7, 12.0)

var _room: Level
var _random := RandomNumberGenerator.new()
var _bounds: Rect2
## Alles Feste als Kasten vom Boden bis zur Oberkante.
var _solids: Array[AABB] = []
var _taken: Array[Vector3] = []


static func make(room: Level, bounds: Rect2, floors: Array[Block]) -> Backdrop:
	var backdrop := Backdrop.new()
	backdrop.name = "Hintergrund"
	backdrop._room = room
	backdrop._bounds = bounds
	backdrop._random.seed = hash("Boden " + room.title)
	for block in floors:
		backdrop._add_solid(block)
	return backdrop


func _add_solid(block: Block) -> void:
	var low := FLOOR_Y
	_solids.append(AABB(Vector3(block.position.x - block.size.x / 2.0, low, block.position.z - block.size.z / 2.0), Vector3(block.size.x, block.position.y - low, block.size.z)))


func _ready() -> void:
	for block: Node in _room.get_node("World/Blocks").get_children():
		if block is Block and not block.invisible and not String(block.name).begins_with("Boden") and not String(block.name).begins_with("Platz") and block.size.x * block.size.z > 3.0:
			_add_solid(block)
	_props()
	_walls()
	_place_scenes()
	_litter()


## Tassen, Töpfe und Fenster neben dem Weg schweben nicht, sie stehen auf Säulentischen oder hängen an Pfosten.
func _props() -> void:
	for prop: Node in _room.get_node("World").get_children():
		if not prop is Prop or String(prop.name).begins_with("Kram"):
			continue
		var at: Vector3 = prop.position
		if _solids.any(func(s: AABB) -> bool: return at.x > s.position.x and at.x < s.end.x and at.z > s.position.z and at.z < s.end.z):
			continue
		var wood := Stoff.paint(Color("5f7f98") if _room.cold else Color("7a4232"), "metall" if _room.cold else "holz", 3.0)
		var size: float = prop.size
		_taken.append(Vector3(at.x, size * 1.6, at.z))
		if prop.shape in [Prop.Shape.WINDOW, Prop.Shape.SHELF, Prop.Shape.RACK]:
			var wide := size * (2.4 if prop.shape == Prop.Shape.SHELF else 1.7)
			var along: Vector3 = prop.basis.x.normalized() * wide
			for side: float in [-1.0, 1.0]:
				var top := at.y + (size * 1.4 if prop.shape == Prop.Shape.WINDOW else 0.0)
				_still(Shapes.box(Vector3(0.5, top - FLOOR_Y, 0.5)), wood, Vector3(at.x, (top + FLOOR_Y) / 2.0, at.z) + along * side)
			continue
		var reach: float = size * {Prop.Shape.SPOON: 1.2, Prop.Shape.EGGS: 2.2, Prop.Shape.PAN: 1.7, Prop.Shape.CARROT: 1.6, Prop.Shape.CUBES: 1.3}.get(prop.shape, 1.35)
		_still(Shapes.tube(reach, reach, 0.4), wood, at + Vector3.DOWN * 0.22)
		_still(Shapes.tube(reach * 0.28, reach * 0.34, at.y - 0.4 - FLOOR_Y), wood, Vector3(at.x, (at.y - 0.4 + FLOOR_Y) / 2.0, at.z))
		_still(Shapes.tube(reach * 0.5, reach * 0.85, 0.7), wood, Vector3(at.x, FLOOR_Y + 0.35, at.z))


func _still(mesh: Mesh, paint: Material, at: Vector3, home: Node3D = null) -> MeshInstance3D:
	var part := Shapes.add(home if home != null else self, mesh, paint, at)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


## Das Zimmer: Tapete, Fliesenspiegel, Fußleiste, große Fenster und eine Tür, unter der noch Licht brennt.
func _walls() -> void:
	var left := _bounds.position.x - 26.0
	var right := _bounds.end.x + 34.0
	var back := _bounds.position.y - 24.0
	var front := _bounds.end.y + 30.0
	var cold := _room.cold
	var paper := Stoff.paint(Color("8fb4c8") if cold else Color("7a3a30"), "keramik" if cold else "papier", 9.0)
	var tiles := Stoff.paint(Color("a8ccdc") if cold else Color("6f8f92"), "reif" if cold else "fliese", 14.0)
	var trim := Stoff.paint(Color("c8e0ec") if cold else Color("8f5a40"), "metall" if cold else "holz", 6.0)
	for wall: Array in [[Vector3((left + right) / 2.0, 0, back), right - left, 0.0], [Vector3(left, 0, (back + front) / 2.0), front - back, PI / 2.0], [Vector3(right, 0, (back + front) / 2.0), front - back, -PI / 2.0]]:
		var side := Node3D.new()
		side.position = wall[0] + Vector3.UP * FLOOR_Y
		side.rotation.y = wall[2]
		add_child(side)
		var long: float = wall[1]
		_still(Shapes.box(Vector3(long, 34.0, 0.6)), paper, Vector3(0, 27.0, -0.3), side)
		_still(Shapes.box(Vector3(long, 10.0, 0.8)), tiles, Vector3(0, 5.0, -0.2), side)
		_still(Shapes.box(Vector3(long, 0.8, 1.6)), trim, Vector3(0, 10.2, 0), side)
		_still(Shapes.box(Vector3(long, 1.8, 1.2)), trim, Vector3(0, 0.9, 0.2), side)
		for i in int(long / 34.0):
			_window(side, Vector3(-long / 2.0 + 17.0 + i * 34.0 + _random.randf_range(-4, 4), 22.0, 0.3), cold, i)
	_door(Vector3(right - 1.0, FLOOR_Y, _bounds.get_center().y), cold)


func _window(side: Node3D, at: Vector3, cold: bool, number: int) -> void:
	if cold:
		# Rippen und Schienen des Kühlschranks, dazwischen seine Lampen
		for y: float in [-9.0, 0.0, 9.0]:
			_still(Shapes.box(Vector3(24.0, 0.7, 2.4)), Stoff.paint(Color("b8d4e2"), "metall", 6.0, 0.6, 0.4), at + Vector3(0, y, 0.6), side)
		_still(Shapes.round_box(Vector3(5.0, 3.0, 1.0), 0.8), Shapes.paint(Color("e4f6ff"), 0.4, 1.6), at + Vector3(0, 4.5, 0.5), side)
		return
	var frame := Stoff.paint(Color("aa6650"), "holz", 5.0)
	_still(Shapes.box(Vector3(12.0, 11.0, 0.3)), Shapes.paint(Color("1f4660"), 0.9, 0.55), at, side)
	if number % 2 == 0:
		_still(Shapes.ball(1.7), Shapes.paint(Color("f4efcf"), 0.9, 1.3), at + Vector3(2.6, 2.2, 0.15), side).scale.z = 0.1
	for star: Vector2 in [Vector2(-4, 3), Vector2(-2, 1), Vector2(-3.4, -2.4), Vector2(1, -2), Vector2(4.4, -0.6), Vector2(0.2, 3.8)]:
		_still(Shapes.ball(0.12), Shapes.paint(Color("f4efcf"), 0.9, 1.6), at + Vector3(star.x, star.y, 0.2), side)
	for y: float in [-5.6, 0.0, 5.6]:
		_still(Shapes.box(Vector3(13.0, 0.7, 0.9)), frame, at + Vector3(0, y, 0.2), side)
	for x: float in [-6.2, 0.0, 6.2]:
		_still(Shapes.box(Vector3(0.7, 11.6, 0.9)), frame, at + Vector3(x, 0, 0.2), side)
	for x: float in [-5.6, 5.6]:
		_still(Prop._curtain_mesh(Vector2(3.8, 12.5)), Prop._curtain(), at + Vector3(x, 0.2, 1.3), side)


func _door(at: Vector3, cold: bool) -> void:
	if cold:
		return
	var home := Node3D.new()
	home.position = at
	home.rotation.y = -PI / 2.0
	add_child(home)
	var wood := Stoff.paint(Color("8f5a40"), "holz", 6.0)
	_still(Shapes.box(Vector3(13.0, 28.0, 0.8)), wood, Vector3(0, 14.6, 0), home)
	for y: float in [8.0, 20.0]:
		_still(Shapes.box(Vector3(9.0, 8.0, 0.5)), Stoff.paint(Color("7a4a34"), "holz", 6.0), Vector3(0, y, 0.4), home)
	_still(Shapes.ball(0.7), Stoff.paint(Color("d8a95a"), "metall", 1.0, 0.5, 0.7), Vector3(5.4, 13.5, 1.2), home)
	_still(Shapes.box(Vector3(12.6, 0.4, 0.4)), Shapes.paint(Color("ffc27a"), 0.6, 3.0), Vector3(0, 0.3, 0.6), home)
	var gleam := OmniLight3D.new()
	gleam.position = Vector3(0, 2.0, 5.0)
	gleam.light_color = Color("ffb060")
	gleam.light_energy = 7.0
	gleam.omni_range = 17.0
	home.add_child(gleam)


func _place_scenes() -> void:
	var wanted: Array = SCENES.get(_room.scene_file_path.get_file().get_basename(), [])
	if wanted.is_empty():
		return
	var eyes := _eyes()
	var seen := PackedFloat32Array()
	seen.resize(eyes.size())
	# Welche Kameraplätze einen Ort sehen, wird nur einmal gerechnet.
	var spots: Array[Vector3] = []
	var views: Array[PackedInt32Array] = []
	var x := _bounds.position.x - 20.0
	while x < _bounds.end.x + 24.0:
		var z := _bounds.position.y - 16.0
		while z < _bounds.end.y + 12.0:
			for y: float in LEVELS:
				var at := Vector3(x, y, z)
				if not _fits(at, Vector2(3.0, 1.0)):
					continue
				var view := PackedInt32Array()
				for i in eyes.size():
					if _sees(eyes[i], at + Vector3.UP * 3.0):
						view.append(i)
				spots.append(at)
				views.append(view)
			z += 4.0
		x += 4.0
	var sizes: Dictionary = FridgeScene.SIZES if _room.cold else KitchenScene.SIZES
	for title: String in wanted:
		var size: Vector2 = sizes[title]
		var best := -1
		var most := -INF
		for i in spots.size():
			var at := spots[i]
			if at.y > FLOOR_Y and size.y > SMALL:
				continue
			# Ohne Blick vom Weg zählt nur noch die Nähe zur Mitte.
			var worth := -0.0001 * Vector2(at.x, at.z).distance_to(_bounds.get_center())
			for eye in views[i]:
				worth += (1.4 if at.y > FLOOR_Y else 1.0) / (1.0 + seen[eye] * 3.0)
			if worth > most and _fits(at, size):
				most = worth
				best = i
		if best < 0:
			push_warning("Kein Platz für die Szene %s" % title)
			continue
		var spot := spots[best]
		for eye in views[best]:
			seen[eye] += 1.0
		_taken.append(Vector3(spot.x, size.x, spot.z))
		if spot.y > FLOOR_Y:
			_cupboard(spot, size.x)
		var scene: Diorama = FridgeScene.new() if _room.cold else KitchenScene.new()
		scene.what = title
		scene.position = spot
		scene.rotation.y = _random.randf_range(-0.15, 0.15) if spot.y > FLOOR_Y else _random.randf_range(-0.25, 0.25)
		add_child(scene)


## Ein helles Schränkchen, damit niemand es für einen Teil des Wegs hält.
func _cupboard(at: Vector3, reach: float) -> void:
	var high := at.y - FLOOR_Y
	var home := Node3D.new()
	home.position = Vector3(at.x, FLOOR_Y, at.z)
	add_child(home)
	var paint := Stoff.paint(Color("a9c3d0") if _room.cold else Color("cdb893"), "metall" if _room.cold else "holz", 5.0)
	var edge := Stoff.paint(Color("5d8fb5") if _room.cold else Color("4f7f86"), "keramik", 4.0, 0.6)
	_still(Shapes.round_box(Vector3(reach * 1.9, high - 0.5, reach * 1.8), 0.3), paint, Vector3(0, high / 2.0 - 0.25, 0), home)
	_still(Shapes.round_box(Vector3(reach * 2.05, 0.5, reach * 1.95), 0.2), edge, Vector3(0, high - 0.26, 0), home)
	for side: float in [-1.0, 1.0]:
		_still(Shapes.round_box(Vector3(reach * 0.8, high - 2.2, 0.2), 0.1), edge, Vector3(side * reach * 0.46, high / 2.0 - 0.3, reach * 0.9), home)
		_still(Shapes.ball(0.3), Stoff.paint(Color("d8a95a"), "metall", 1.0, 0.5, 0.7), Vector3(side * 0.5, high / 2.0, reach * 0.9 + 0.35), home)


## Wo die Spielkamera unterwegs steht.
func _eyes() -> PackedVector3Array:
	var all := PackedVector3Array()
	if _room.route == null:
		return PackedVector3Array([EYE])
	for at in _room.route.walk(5.0):
		all.append(at + EYE)
	return all


func _sees(eye: Vector3, point: Vector3) -> bool:
	var way := point - eye
	if way.z > -2.0 or way.length() > 46.0:
		return false
	# In Kameraachsen: 40 Grad nach unten geneigt, 45 Grad hoch, Bild 16 zu 9. Unten steht die Hinweistafel.
	var deep := way.dot(Vector3(0, -0.643, -0.766))
	var up := way.dot(Vector3(0, 0.766, -0.643))
	if deep < 4.0 or up > deep * 0.34 or up < -deep * 0.36 or absf(way.x) > deep * 0.66:
		return false
	return not _solids.any(func(s: AABB) -> bool: return s.intersects_segment(eye, point) != null)


func _fits(at: Vector3, size: Vector2) -> bool:
	var gap := APART if at.y + size.y > -6.0 else 0.8
	for s in _solids:
		if at.x + size.x > s.position.x - gap and at.x - size.x < s.end.x + gap and at.z + size.x > s.position.z - gap and at.z - size.x < s.end.z + gap:
			return false
	for other in _taken:
		if Vector2(at.x - other.x, at.z - other.z).length() < size.x + other.y + 0.6:
			return false
	return not _covers_way(at, size)


## Ragt etwas so hoch, dass es zwischen Kamera und Weg stünde?
func _covers_way(at: Vector3, size: Vector2) -> bool:
	if _room.route == null:
		return false
	var top := at.y + size.y
	for area in _room.route.areas:
		if at.x + size.x < area.position.x - 1.0 or at.x - size.x > area.end.x + 1.0 or area.position.z > at.z:
			continue
		var ground := area.position.y + 1.6
		if top > ground + maxf(at.z - size.x - area.end.z, 0.0) * 0.84 - 0.3:
			return true
	return false


## Was so auf einem Küchenboden liegt: Karten, Münzen, Knöpfe, Dominosteine, Murmeln, Streichhölzer, Socken.
func _litter() -> void:
	var tries := 0
	var placed := 0
	var goal := int(_bounds.size.y * 0.55) + 10
	while placed < goal and tries < goal * 8:
		tries += 1
		var at := Vector3(_random.randf_range(_bounds.position.x - 14.0, _bounds.end.x + 18.0), FLOOR_Y, _random.randf_range(_bounds.position.y - 12.0, _bounds.end.y + 4.0))
		if not _fits(at, Vector2(1.6, 1.0)):
			continue
		placed += 1
		_taken.append(Vector3(at.x, 1.2, at.z))
		var thing := Node3D.new()
		thing.position = at
		thing.rotation.y = _random.randf() * TAU
		add_child(thing)
		call(["_card", "_coin", "_dominoes", "_marbles", "_match", "_sock", "_crayons", "_paper_boat"][_random.randi() % 8] if not _room.cold else ["_frost_pile", "_pea", "_cap", "_marbles", "_frost_pile", "_label"][_random.randi() % 6], thing)


func _tone(all: Array) -> Color:
	return Color(all[_random.randi() % all.size()])


func _card(home: Node3D) -> void:
	for i in 1 + _random.randi() % 3:
		var card := _still(Shapes.round_box(Vector3(2.4, 0.06, 3.4), 0.03), Stoff.paint(Color("e8e0cc"), "papier", 1.6), Vector3(i * 0.9, 0.04 + i * 0.07, i * 0.5), home)
		card.rotation.y = i * 0.5
		var mark := _still(Shapes.slab(Shapes.heart(0.7) if i % 2 == 0 else Shapes.star(0.8), 0.03), Shapes.paint(Color("c23b2a") if i % 2 == 0 else Color("2a1c1a")), Vector3(0, 0.03, 0), card)
		mark.rotation.y = 0.0


func _coin(home: Node3D) -> void:
	for i in 3:
		_still(Shapes.tube(0.8 - i * 0.12, 0.8 - i * 0.12, 0.14), Stoff.paint(_tone(["d8a95a", "c98a4a", "b4c6d0"]), "metall", 0.8, 0.5, 0.8), Vector3(i * 1.1, 0.07, (i % 2) * 0.8), home)


func _dominoes(home: Node3D) -> void:
	for i in 6:
		var tile := _still(Shapes.round_box(Vector3(1.0, 2.0, 0.3), 0.06), Stoff.paint(Color("2a2624"), "keramik", 1.0, 0.5), Vector3(0, 1.0 if i < 4 else 0.35, i * 0.85), home)
		tile.rotation.x = 0.0 if i < 4 else 1.15
		_still(Shapes.ball(0.13), Shapes.paint(Color("f4efe6"), 0.3), Vector3(0.2, 0.5, -0.15), tile).scale.z = 0.3
		_still(Shapes.ball(0.13), Shapes.paint(Color("f4efe6"), 0.3), Vector3(-0.2, -0.5, -0.15), tile).scale.z = 0.3


func _marbles(home: Node3D) -> void:
	for i in 5:
		_still(Shapes.ball(0.45), Shapes.paint(Color(_tone(["6fc4f0", "f0803a", "5fae6e", "e8c04a"]), 0.85), 0.05, 0.25), Vector3(sin(i * 2.4) * i * 0.5, 0.45, cos(i * 2.4) * i * 0.5), home)


func _match(home: Node3D) -> void:
	for i in 3:
		var stick := _still(Shapes.box(Vector3(0.22, 0.22, 3.2)), Stoff.paint(Color("d9b483"), "holz", 1.0), Vector3(i * 0.5, 0.12, 0), home)
		stick.rotation.y = i * 0.35
		_still(Shapes.ball(0.22), Stoff.paint(Color("b8281e") if i else Color("2a1c18"), "zucker", 0.6), Vector3(0, 0, 1.65), stick).scale.z = 1.5


func _sock(home: Node3D) -> void:
	var wool := Stoff.paint(_tone(["a8402c", "3f6a8c", "4f8f5a", "c98a3a"]), "leinen", 1.0)
	_still(Shapes.round_box(Vector3(1.6, 0.5, 3.6), 0.24), wool, Vector3(0, 0.25, 0), home)
	_still(Shapes.round_box(Vector3(2.8, 0.5, 1.6), 0.24), wool, Vector3(0.6, 0.25, 1.9), home)
	_still(Shapes.round_box(Vector3(1.7, 0.56, 0.7), 0.24), Stoff.paint(Color("e8dcc8"), "leinen", 1.0), Vector3(0, 0.27, -1.6), home)


func _crayons(home: Node3D) -> void:
	for i in 4:
		var tone := _tone(["c23b2a", "4b8fc8", "ffcf45", "5fae6e", "e8813a"])
		var pen := _still(Shapes.tube(0.26, 0.26, 3.0), Stoff.paint(tone, "papier", 1.0), Vector3(i * 0.75, 0.26, 0), home)
		pen.rotation = Vector3(PI / 2.0, i * 0.4, 0)
		_still(Shapes.tube(0.05, 0.24, 0.5), Shapes.paint(tone), Vector3(0, 1.72, 0), pen)


func _paper_boat(home: Node3D) -> void:
	var paper := Stoff.paint(Color("d8d4c4"), "papier", 1.4)
	var hull := PrismMesh.new()
	hull.size = Vector3(3.2, 1.0, 1.2)
	_still(hull, paper, Vector3(0, 0.5, 0), home).rotation.z = PI
	var sail := PrismMesh.new()
	sail.size = Vector3(1.6, 1.5, 0.3)
	_still(sail, paper, Vector3(0, 1.5, 0), home)


func _frost_pile(home: Node3D) -> void:
	for i in 3:
		_still(Shapes.ball(1.0), Stoff.paint(Color("dcecf5"), "zucker", 1.4), Vector3(i * 1.1 - 1.0, 0, (i % 2) * 0.7), home).scale = Vector3(1.2 - i * 0.2, 0.45, 1.0)


func _pea(home: Node3D) -> void:
	for i in 5:
		_still(Shapes.ball(0.42), Stoff.paint(Color("7fb35a"), "keramik", 0.8, 0.6), Vector3(sin(i * 2.4) * i * 0.45, 0.4, cos(i * 2.4) * i * 0.45), home)


func _cap(home: Node3D) -> void:
	for i in 2:
		_still(Shapes.tube(0.85, 1.0, 0.4), Stoff.paint(_tone(["c23b2a", "ffcf45", "4b8fc8"]), "metall", 0.8, 0.5, 0.5), Vector3(i * 1.6, 0.2, i * 0.7), home)


func _label(home: Node3D) -> void:
	_still(Shapes.round_box(Vector3(3.0, 0.05, 2.0), 0.02), Stoff.paint(Color("efe6cc"), "papier", 1.4), Vector3(0, 0.03, 0), home)
	var words := Riddle.sign_text(home, ["Haltbar bis\ngestern", "Bitte\nkühl lagern", "Inhalt:\nunklar"][_random.randi() % 3], Vector3(0, 0.08, 0), 0.5, Color("36140e"))
	words.outline_size = 0
	words.rotation.x = -PI / 2.0
