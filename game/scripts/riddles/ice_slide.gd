class_name IceSlide
extends Riddle
## Gleitblock: Der Eisblock rutscht, bis ihn etwas aufhält. Eiswürfel schiebt ihn quer, Funke längs. Er muss ins Loch.

const COLUMNS := 6
const ROWS := 4
const GAP := 1.6
const FIRST := 2.5
const SPEED := 9.0
const BACK_AFTER := 1.4

## So viele Schübe braucht es mindestens.
@export var least := 4

var stones: Array[Vector2i] = []
var start := Vector2i.ZERO
var hole := Vector2i.ZERO
var at := Vector2i.ZERO
var block: RiddlePart
var pushes := 0
## Wer zuletzt von der falschen Seite geschoben hat. Seine Pfeile hüpfen und blitzen dann kurz.
var refused := -1
var refused_left := 0.0
var _arrows: Array = [[], []]
var _goal_at := Vector2i.ZERO
var _moving := false
var _model: Node3D
var _spent: Array[bool] = [false, false]
var _stuck := -1.0
var _sink: Tween


func goal() -> Array:
	return ["Im Eisblock steckt ein Schlüssel, und im Boden ist ein Schlüsselloch. Orange Pfeile sind deine.", "Im Eisblock steckt ein Schlüssel, und im Boden ist ein Schlüsselloch. Blaue Pfeile sind deine."]


func hints() -> Array:
	var way := solution()
	var mine := ["Gerade ist Eiswürfel dran.", "Gerade ist Funke dran."]
	if not way.is_empty():
		var push: Vector2i = way[0]
		if push.x != 0:
			mine[1] = "Stell dich %s neben den Block und schieb mit {kraft}." % ("links" if push.x > 0 else "rechts")
		else:
			mine[0] = "Stell dich %s den Block und schieb mit {kraft}." % ("hinter" if push.y > 0 else "vor")
	return [
		["Er rutscht, bis ihn etwas aufhält. Du schiebst ihn vor und zurück.", "Er rutscht, bis ihn etwas aufhält. Du schiebst ihn nach links und rechts."],
		["Der Block schießt von dir weg. Plant rückwärts: Von wo rutscht er ins Loch?", "Der Block schießt von dir weg. Plant rückwärts: Von wo rutscht er ins Loch?"],
		mine,
	]


static func spot(cell: Vector2i) -> Vector3:
	return Vector3((cell.x - (COLUMNS - 1) / 2.0) * GAP, 0.02, FIRST + cell.y * GAP)


func _build() -> void:
	_lay_out()
	var ice := Shapes.paint(Color(0.5, 0.75, 1.0, 0.2), 0.05, 0.1)
	Shapes.add(self, Shapes.box(Vector3(COLUMNS * GAP, 0.02, ROWS * GAP)), ice, Vector3(0, 0.01, FIRST + (ROWS - 1) * GAP / 2.0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in COLUMNS + 1:
		_line(Vector3(0.03, 0.01, ROWS * GAP), Vector3((x - COLUMNS / 2.0) * GAP, 0.025, FIRST + (ROWS - 1) * GAP / 2.0))
	for z in ROWS + 1:
		_line(Vector3(COLUMNS * GAP, 0.01, 0.03), Vector3(0, 0.025, FIRST + (z - 0.5) * GAP))
	for cell in stones:
		var stone := Node3D.new()
		stone.position = spot(cell)
		add_child(stone)
		Shapes.add(stone, Figure._rounded_box(Vector3(1.15, 1.0, 1.15), 0.12), Stoff.paint(Color("dfe6f2"), "zucker", 1.2), Vector3(0, 0.5, 0))
		RiddlePart.wall(stone, 0.55)
	var mouth := Node3D.new()
	mouth.position = spot(hole)
	add_child(mouth)
	Shapes.add(mouth, Shapes.tube(0.62, 0.62, 0.02), Shapes.paint(Color("170806"), 0.9), Vector3(0, 0.03, 0))
	var rim := Shapes.add(mouth, Shapes.ring(0.6, 0.76), Shapes.paint(Color("ffd76a"), 0.3, 1.0), Vector3(0, 0.03, 0))
	rim.scale.y = 0.3
	block = RiddlePart.make(self, spot(start), Vector3(1.5, 0.4, 1.5), [H, C], 0.58)
	block.hit.connect(func(power: Reaction.Power) -> void: _shove(0 if power == H else 1))
	_model = Node3D.new()
	block.add_child(_model)
	Shapes.add(_model, Figure._rounded_box(Vector3(1.2, 1.0, 1.2), 0.14), Shapes.paint(Color(0.6, 0.88, 1.0, 0.5), 0.05, 0.25), Vector3(0, 0.5, 0))
	var gold := Shapes.paint(Color("ffc93c"), 0.3, 0.9)
	Shapes.add(_model, Shapes.ring(0.1, 0.2), gold, Vector3(-0.2, 0.5, 0)).rotation.x = PI / 3.0
	Shapes.add(_model, Shapes.box(Vector3(0.45, 0.09, 0.09)), gold, Vector3(0.18, 0.5, 0))
	Shapes.add(_model, Shapes.box(Vector3(0.08, 0.2, 0.08)), gold, Vector3(0.34, 0.42, 0))
	for way: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
		# Flach auf dem Boden rund um den Block, dunkel unterlegt. Die Farbe sagt, wer ihn so schieben kann.
		for part: Array in [[1.0, 0.01, Color("0c2230"), 0.0], [0.72, 0.03, Color("2f8dff") if way.x != 0 else Palette.HEAT, 1.3]]:
			var arrow := Shapes.add(_model, PrismMesh.new(), Shapes.paint(part[2], 0.4, part[3]), Vector3(way.x * 0.98, 0.03 + part[1], way.y * 0.98))
			(arrow.mesh as PrismMesh).size = Vector3(0.8, 0.5, 0.03) * Vector3(part[0], part[0], 1.0)
			arrow.basis = Basis(Vector3(-way.y, 0, way.x), Vector3(way.x, 0, way.y), Vector3.UP)
			_arrows[0 if way.x == 0 else 1].append([arrow, arrow.basis, part[3]])
			arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _line(area: Vector3, where: Vector3) -> void:
	Shapes.add(self, Shapes.box(area), Shapes.paint(Color(0.85, 0.95, 1.0, 0.35), 0.4, 0.1), where).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Würfelt so lange, bis ein lösbares Feld mit genug Schüben entsteht. Zwischen den Steinen bleibt immer Platz zum Laufen.
func _lay_out() -> void:
	for attempt in 3000:
		stones.clear()
		for i in 60:
			var cell := _any_cell()
			if stones.all(func(other: Vector2i) -> bool: return maxi(absi(cell.x - other.x), absi(cell.y - other.y)) > 1):
				stones.append(cell)
			if stones.size() == 5:
				break
		start = _any_cell()
		hole = _any_cell()
		if start in stones or hole in stones or start == hole:
			continue
		at = start
		var needed := solution().size()
		if needed >= least and needed <= least + 3:
			return
	# So gut wie unmöglich. Dieses Feld ist geprüft lösbar.
	stones.assign([Vector2i(5, 1), Vector2i(2, 3)])
	start = Vector2i(0, 0)
	hole = Vector2i(3, 3)


func _any_cell() -> Vector2i:
	return Vector2i(_random.randi_range(0, COLUMNS - 1), _random.randi_range(0, ROWS - 1))


## Wo der Block liegen bleibt, wenn er von hier aus geschoben wird. Über dem Loch fällt er hinein.
func slide(from: Vector2i, way: Vector2i) -> Vector2i:
	# Liegt ein Stein dahinter, kann dort niemand stehen und schieben.
	if from - way in stones:
		return from
	var cell := from
	while true:
		var next := cell + way
		if next.x < 0 or next.y < 0 or next.x >= COLUMNS or next.y >= ROWS or next in stones:
			return cell
		cell = next
		if cell == hole:
			return cell
	return cell


## Kürzeste Folge von Schüben bis ins Loch. Leer, wenn es von hier nicht mehr geht.
func solution() -> Array[Vector2i]:
	var ways := {at: []}
	var open: Array[Vector2i] = [at]
	while not open.is_empty():
		var cell: Vector2i = open.pop_front()
		if cell == hole:
			var found: Array[Vector2i] = []
			found.assign(ways[cell])
			return found
		for way: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var next := slide(cell, way)
			if not next in ways:
				ways[next] = ways[cell] + [way]
				open.append(next)
	return []


func is_moving() -> bool:
	return _moving


func _restart() -> void:
	_put_back()
	_spent = [false, false]
	pushes = 0


func _put_back() -> void:
	if _sink != null:
		_sink.kill()
	at = start
	_moving = false
	_stuck = -1.0
	block.position = spot(start)
	_model.scale = Vector3.ONE


## Der Schub geht immer von der Figur weg, auf ihrer eigenen Achse.
func _shove(kind: int) -> void:
	if solved or _moving or _stuck >= 0.0 or _spent[kind]:
		return
	for p: Player in _players():
		if p.kind != kind:
			continue
		var away := block.global_position - p.global_position
		var part := away.z if kind == 0 else away.x
		_spent[kind] = true
		if absf(part) < 0.4:
			refused = kind
			refused_left = 1.0
			Sfx.play("ablegen", -8.0)
			return
		push(Vector2i(0, int(signf(part))) if kind == 0 else Vector2i(int(signf(part)), 0))


func push(way: Vector2i) -> void:
	_goal_at = slide(at, way)
	if _goal_at == at:
		Sfx.play("ablegen", -6.0)
		return
	pushes += 1
	_moving = true
	Sfx.play("gleiten", -4.0)
	Efx.burst(self, "gefrieren", block.global_position + Vector3.UP * 0.3, 0.35)


func _work(delta: float) -> void:
	for p: Player in _players():
		if p.input == null or not p.input.held(&"power"):
			_spent[p.kind] = false
	if refused_left > 0.0:
		refused_left -= delta
		var hop := absf(sin(maxf(refused_left, 0.0) * TAU))
		for pair: Array in _arrows[refused]:
			pair[0].basis = pair[1] * Basis.from_scale(Vector3.ONE * (1.0 + 0.45 * hop))
			pair[0].material_override.emission_energy_multiplier = pair[2] * (1.0 + 3.0 * hop)
	if _moving:
		block.position = block.position.move_toward(spot(_goal_at), SPEED * delta)
		if block.position.is_equal_approx(spot(_goal_at)):
			_arrive()
	elif _stuck >= 0.0:
		_stuck += delta
		_model.scale = Vector3.ONE * maxf(1.0 - _stuck / BACK_AFTER, 0.05)
		if _stuck >= BACK_AFTER:
			_put_back()
			Sfx.play("frieren", -6.0)
			Efx.burst(self, "gefrieren", block.global_position + Vector3.UP * 0.4, 0.5)


func _arrive() -> void:
	at = _goal_at
	_moving = false
	Sfx.play("einrasten", -6.0)
	SharedCamera.shake(self, 0.15)
	if at == hole:
		_sink = create_tween()
		_sink.tween_property(block, "position:y", -4.4, 0.6)
		solve()
	elif solution().is_empty():
		# Von hier geht es nicht mehr weiter: Der Block schmilzt und friert am Anfang neu.
		_stuck = 0.0
		Sfx.play("falsch", -5.0)
	else:
		_progress()
