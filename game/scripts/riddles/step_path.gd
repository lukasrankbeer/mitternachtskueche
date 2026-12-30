class_name StepPath
extends Riddle
## Gleichschritt: Auf jeder Seite leuchtet kurz ein Weg auf. Dann ist es dunkel, und beide gehen ihn Reihe für Reihe zusammen.

const ROWS := 6
const COLUMNS := 3
const DEEP := 1.25
const FIRST := 1.9
const WIDE := 2.05
const LIGHT := 0.55
const SETTLE := 0.22
const WRONG := Color("ff2a4a")
## Diese Reihe fehlt noch. Dunkles Orange, damit die helle Schrift darüber lesbar bleibt.
const MISSING := Color("b8480a")
const MARK_TIME := 1.5
const DARK := Color("4a7996")

## Je Seite die richtige Spalte in jeder Reihe. Reihe 0 liegt vorn beim Start.
var paths: Array = [[], []]
## So viele Reihen hat jede Figur geschafft.
var done: Array[int] = [0, 0]
var lamp: RiddlePart
var showing := -1.0
## Fliesen, die nach einem Fehler kurz blinken: Vector3i(Seite, Reihe, Spalte).
var marks := {}
var _mark_left := 0.0
## Zwei Linien über beide Seiten: Diese Reihe ist dran, für beide.
var row_mark: Node3D
var _tiles: Array = [[], []]
var _stand: Array[float] = [0.0, 0.0]
var _tile: Array = [Vector2i(-1, -1), Vector2i(-1, -1)]
var _bulb: StandardMaterial3D


func goal() -> Array:
	return ["Ein dunkles Feld und eine Lampe mit zwei Farben. Was zeigt sie euch wohl? Deine Seite: links.", "Ein dunkles Feld und eine Lampe mit zwei Farben. Was zeigt sie euch wohl? Deine Seite: rechts."]


func hints() -> Array:
	return [
		["Haltet beide kurz nacheinander {kraft} auf die Lampe. Dann gut hinschauen!", "Haltet beide kurz nacheinander {kraft} auf die Lampe. Dann gut hinschauen!"],
		["Merk dir deinen Weg auf der linken Seite. Geht Reihe für Reihe, keiner darf vorauseilen.", "Merk dir deinen Weg auf der rechten Seite. Geht Reihe für Reihe, keiner darf vorauseilen."],
		["Dein Weg von vorn nach hinten: %s." % _spell(0), "Dein Weg von vorn nach hinten: %s." % _spell(1)],
	]


func _spell(side: int) -> String:
	return ", ".join(paths[side].map(func(column: int) -> String: return ["links", "Mitte", "rechts"][column]))


func times() -> Array:
	return [18.0, 42.0, 85.0]


## Mitte einer Fliese. Spalten zählen auf beiden Seiten von links.
static func spot(side: int, row: int, column: int) -> Vector3:
	return Vector3((-3.65 if side == 0 else 3.65) + (column - 1) * WIDE, 0.02, FIRST + (ROWS - 1 - row) * DEEP)


func _build() -> void:
	for side in 2:
		for row in ROWS:
			for column in COLUMNS:
				var paint := Shapes.paint(DARK, 0.4, 0.05)
				var tile := Shapes.add(self, Shapes.box(Vector3(WIDE - 0.12, 0.04, DEEP - 0.12)), paint, spot(side, row, column))
				tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_tiles[side].append(paint)
	Shapes.add(self, Shapes.box(Vector3(0.12, 0.06, ROWS * DEEP)), Shapes.paint(Palette.MOON, 0.4, 0.5), Vector3(0, 0.03, FIRST + (ROWS - 1) * DEEP / 2.0))
	row_mark = Node3D.new()
	add_child(row_mark)
	for edge: float in [-0.5, 0.5]:
		var line := Shapes.add(row_mark, Shapes.box(Vector3(6 * WIDE + 1.0, 0.03, 0.09)), Shapes.paint(Color("ffd76a"), 0.4, 1.2), Vector3(0, 0.03, edge * DEEP))
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	row_mark.position = Vector3(0, 0.02, spot(0, 0, 0).z)
	lamp = RiddlePart.make(self, Vector3(0, 0.02, FIRST + ROWS * DEEP + 0.75), Vector3(1.3, 0.4, 1.3), [H, C], 0.4)
	together(lamp, show_paths)
	Shapes.add(lamp, Shapes.tube(0.3, 0.46, 0.5), Stoff.paint(Color("7d8fb8"), "metall", 1.0, 0.6, 0.6), Vector3(0, 0.25, 0))
	_bulb = Shapes.paint(Color("ffe9b0"), 0.2, 0.6)
	Shapes.add(lamp, Shapes.ball(0.34), _bulb, Vector3(0, 0.78, 0))
	for side in 2:
		Shapes.add(front, Shapes.box(Vector3(3 * WIDE - 0.3, 0.3, 0.06)), Shapes.paint(Palette.HEAT if side == 0 else Palette.COLD, 0.4, 0.7), Vector3(-3.65 if side == 0 else 3.65, 0.9, 0.06))


func _restart() -> void:
	for side in 2:
		var path: Array[int] = [_random.randi_range(0, 2)]
		while path.size() < ROWS:
			var next := clampi(path.back() + _random.randi_range(-1, 1), 0, 2)
			# Drei gleiche hintereinander wären zu leicht.
			if path.size() < 2 or not (next == path[-1] and next == path[-2]):
				path.append(next)
		paths[side] = path
	showing = -1.0
	marks.clear()
	_begin_again()


func _begin_again() -> void:
	done = [0, 0]
	_stand = [0.0, 0.0]
	_paint()


func show_paths() -> void:
	if solved or showing >= 0.0 or done != [0, 0]:
		return
	showing = 0.0
	Sfx.play("schalter")


func _work(delta: float) -> void:
	_bulb.emission_energy_multiplier = 2.4 if showing >= 0.0 else 0.6 + 0.3 * sin(_clock * 3.0)
	if showing >= 0.0:
		var before := int(showing / LIGHT)
		showing += delta
		if int(showing / LIGHT) > before and int(showing / LIGHT) < ROWS:
			Sfx.tune("ton%d" % (int(showing / LIGHT) % 5 + 1), -6.0)
		if showing >= (ROWS + 1) * LIGHT:
			showing = -1.0
		_paint()
	if _mark_left > 0.0:
		_mark_left -= delta
		if _mark_left <= 0.0:
			marks.clear()
		_paint()
	var row := mini(done[0], done[1])
	row_mark.visible = showing < 0.0 and row < ROWS
	row_mark.position.z = move_toward(row_mark.position.z, spot(0, mini(row, ROWS - 1), 0).z, delta * 5.0)
	for p: Player in _players():
		_follow(p, delta)
	if done[0] >= ROWS and done[1] >= ROWS:
		solve()


## Auf welcher Fliese die Figur steht: x ist die Spalte, y die Reihe. (-1, -1): auf keiner.
func tile_under(side: int, point: Vector3) -> Vector2i:
	var here := point - global_position
	var row := ROWS - 1 - roundi((here.z - FIRST) / DEEP)
	if row < 0 or row >= ROWS or absf(here.y) > 1.0:
		return Vector2i(-1, -1)
	if signf(here.x) != (-1.0 if side == 0 else 1.0) and absf(here.x) > 0.3:
		return Vector2i(9, row)
	return Vector2i(clampi(roundi((here.x - (-3.65 if side == 0 else 3.65)) / WIDE) + 1, 0, COLUMNS - 1), row)


func _follow(p: Player, delta: float) -> void:
	var side := int(p.kind)
	if not p.is_on_floor() or p.is_gliding():
		return
	var tile := tile_under(side, p.global_position)
	_stand[side] = _stand[side] + delta if tile == _tile[side] else 0.0
	_tile[side] = tile
	if tile.y < done[side]:
		return
	# Vorauseilen gilt nicht: Der Partner muss die Reihe davor geschafft haben.
	if tile.y > done[side] or tile.y > done[1 - side]:
		# Die Reihe, die noch fehlt, blinkt. Fehlt sie dem Partner, ruft er.
		var late := side if done[side] <= done[1 - side] else 1 - side
		marks.clear()
		for column in COLUMNS:
			marks[Vector3i(late, done[late], column)] = MISSING
		if late != side:
			for other: Player in _players():
				if other != p:
					other.figure.warn("Warte!")
		_fail()
	elif _stand[side] >= SETTLE:
		if tile.x != paths[side][tile.y]:
			marks = {Vector3i(side, tile.y, tile.x): WRONG}
			_fail()
			return
		done[side] += 1
		Sfx.tune("ton%d" % (mini(tile.y, 4) + 1), -5.0)
		_paint()
		if done[0] == done[1]:
			_progress()


func _fail() -> void:
	Sfx.play("falsch", -4.0)
	_mark_left = MARK_TIME
	for p: Player in _players():
		if tile_under(p.kind, p.global_position).y >= 0:
			Efx.burst(self, "verpuffen", p.global_position, 0.5)
			p.glide_to(global_position + Vector3(-2.6 if p.kind == Player.Kind.FUNKE else 2.6, 0.05, FIRST + ROWS * DEEP + 0.5), 0.7)
	_begin_again()


func _paint() -> void:
	for side in 2:
		var color := Palette.HEAT if side == 0 else Palette.COLD
		for row in ROWS:
			for column in COLUMNS:
				var paint: StandardMaterial3D = _tiles[side][row * COLUMNS + column]
				var on: bool = column == paths[side][row] and (row < done[side] or showing >= 0.0 and int(showing / LIGHT) == row)
				paint.albedo_color = color if on else DARK
				var mark := Vector3i(side, row, column)
				if not on and mark in marks and fmod(_mark_left, 0.5) > 0.2:
					on = true
					paint.albedo_color = marks[mark]
				paint.emission = paint.albedo_color
				paint.emission_energy_multiplier = 1.4 if on else 0.2
