class_name LightLids
extends Riddle
## Leuchtdeckel: Funke schaltet eine ganze Reihe um, Eiswürfel eine ganze Spalte. Am Ende muss es aussehen wie auf der Tür.

const ROWS := 3
const COLUMNS := 4
const ROUNDS := 2
const GAP := Vector2(2.7, 2.1)
const SIGN_GAP := 0.68

## Je Deckel an oder aus, erst die hintere Reihe.
var lit: Array[bool] = []
var target: Array[bool] = []
var round_number := 0
var lids: Array[RiddlePart] = []
var _glow: Array[StandardMaterial3D] = []
var _signs: Array[StandardMaterial3D] = []
var _lamps: Array[StandardMaterial3D] = []
## Wer noch dieselbe Taste hält, schaltet nicht gleich wieder um.
var _spent: Array[bool] = [false, false]
var _pause := 0.0


func goal() -> Array:
	return ["Zwölf Deckel und ein Lichtbild auf der Tür. Stell dich auf einen und probier es aus: {kraft}.", "Zwölf Deckel und ein Lichtbild auf der Tür. Stell dich auf einen und probier es aus: {kraft}."]


func hints() -> Array:
	var next := next_presses()
	return [
		["Macht es genau so wie auf der Tür. Du schaltest anders als Eiswürfel.", "Macht es genau so wie auf der Tür. Du schaltest anders als Funke."],
		["Deine Hitze dreht immer eine ganze Reihe um, von links nach rechts.", "Deine Kälte dreht immer eine ganze Spalte um, von vorn nach hinten."],
		["Schalte die %s Reihe um." % ["hintere", "mittlere", "vordere"][next[0][0]] if not next[0].is_empty() else "Deine Reihen stimmen. Jetzt ist Eiswürfel dran.",
			"Schalte die %d. Spalte von links um." % (next[1][0] + 1) if not next[1].is_empty() else "Deine Spalten stimmen. Jetzt ist Funke dran."],
	]


func spot(row: int, column: int) -> Vector3:
	return Vector3((column - (COLUMNS - 1) / 2.0) * GAP.x, 0.02, 2.7 + row * GAP.y)


func _build() -> void:
	for i in ROWS * COLUMNS:
		var lid := RiddlePart.make(self, spot(i / COLUMNS, i % COLUMNS), Vector3(1.9, 0.4, 1.7), [H, C])
		lid.hit.connect(func(power: Reaction.Power) -> void: press(0 if power == H else 1, i))
		Shapes.add(lid, Shapes.tube(0.92, 0.98, 0.05), Stoff.paint(Color("7d8fb8"), "metall", 1.2, 0.7, 0.5), Vector3(0, 0.02, 0))
		var paint := Shapes.paint(Color("2b3558"), 0.3, 0.05)
		Shapes.add(lid, Shapes.tube(0.74, 0.74, 0.03), paint, Vector3(0, 0.055, 0))
		_glow.append(paint)
		lids.append(lid)
	Shapes.add(front, Shapes.box(Vector3(COLUMNS * SIGN_GAP + 0.7, 2.5, 0.08)), Shapes.paint(Color("141c44"), 0.4), Vector3(0, 0.1, 0.05))
	for i in ROWS * COLUMNS:
		var paint := Shapes.paint(Color("2b3558"), 0.3, 0.05)
		var bulb := Shapes.add(front, Shapes.tube(0.26, 0.26, 0.06), paint, Vector3((i % COLUMNS - (COLUMNS - 1) / 2.0) * SIGN_GAP, 0.1 + (1 - i / COLUMNS) * 0.72, 0.12))
		bulb.rotation.x = PI / 2.0
		_signs.append(paint)
	for i in ROUNDS:
		var lamp := Shapes.paint(Color("ffd76a"), 0.3, 0.05)
		Shapes.add(front, Shapes.ball(0.22), lamp, Vector3(3.2 + i * 0.7, 0.1, 0.12))
		_lamps.append(lamp)
	# Zeigt, wer was umdreht.
	for side: float in [-1.0, 1.0]:
		var bar := Vector3(1.5, 0.14, 0.05) if side < 0.0 else Vector3(0.14, 1.5, 0.05)
		Shapes.add(front, Shapes.box(bar), Shapes.paint(Palette.HEAT if side < 0.0 else Palette.COLD, 0.4, 0.8), Vector3(-3.6 if side < 0.0 else -5.2, 0.1, 0.1))


func _restart() -> void:
	round_number = 0
	_pause = 0.0
	_spent = [false, false]
	lit.assign(range(ROWS * COLUMNS).map(func(_i: int) -> bool: return false))
	_pick_target()


## Aus dem jetzigen Bild durch Reihen und Spalten gemischt. So viele, dass nie einer allein hinkommt.
func _pick_target() -> void:
	var rows := _random.randi_range(1, (1 << ROWS) - 2)
	var columns := _random.randi_range(1, (1 << COLUMNS) - 2)
	target.assign(range(ROWS * COLUMNS).map(func(i: int) -> bool:
		return lit[i] != (bool(rows >> (i / COLUMNS) & 1) != bool(columns >> (i % COLUMNS) & 1))))
	_paint()


## Welche Reihen und Spalten noch umgedreht werden müssen, auf dem kürzesten Weg.
func next_presses() -> Array:
	var rows: Array[int] = []
	var columns: Array[int] = []
	for column in COLUMNS:
		if lit[column] != target[column]:
			columns.append(column)
	for row in ROWS:
		if (lit[row * COLUMNS] != target[row * COLUMNS]) != (0 in columns):
			rows.append(row)
	if rows.size() + columns.size() > (ROWS + COLUMNS) / 2:
		rows.assign(range(ROWS).filter(func(i: int) -> bool: return not i in rows))
		columns.assign(range(COLUMNS).filter(func(i: int) -> bool: return not i in columns))
	return [rows, columns]


func press(kind: int, number: int) -> void:
	if solved or _spent[kind] or _pause > 0.0:
		return
	_spent[kind] = true
	for i in ROWS * COLUMNS:
		if i / COLUMNS == number / COLUMNS if kind == 0 else i % COLUMNS == number % COLUMNS:
			lit[i] = not lit[i]
			Sparkle.ring(self, lids[i].global_position, Palette.HEAT if kind == 0 else Palette.COLD, 1.8)
	Sfx.play("schalter")
	_paint()
	if lit != target:
		return
	round_number += 1
	_progress()
	if round_number >= ROUNDS:
		solve()
	else:
		Sfx.play("kontrollpunkt", -4.0)
		_pause = 1.2
	_paint()


func _work(delta: float) -> void:
	for p: Player in _players():
		if p.input == null or not p.input.held(&"power"):
			_spent[p.kind] = false
	if _pause > 0.0:
		_pause -= delta
		if _pause <= 0.0:
			_pick_target()


func _paint() -> void:
	for i in lit.size():
		_light(_glow[i], lit[i])
		_light(_signs[i], target.size() > i and target[i])
	for i in ROUNDS:
		_lamps[i].emission_energy_multiplier = 1.8 if i < round_number else 0.05
		_lamps[i].albedo_color = Color("ffd76a") if i < round_number else Color("6a5a3a")


static func _light(paint: StandardMaterial3D, on: bool) -> void:
	paint.albedo_color = Color("ffd76a") if on else Color("2b3558")
	paint.emission = paint.albedo_color
	paint.emission_energy_multiplier = 1.5 if on else 0.08
