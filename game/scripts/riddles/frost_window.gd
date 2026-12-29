class_name FrostWindow
extends Riddle
## Fensterbotschaft: Eiswürfels Frost zeigt eine Zeichnung auf dem Fenster. In dieser Reihenfolge zündet Funke die Kerzen an.

const SIGNS := ["stern", "herz", "note", "tropfen"]
const COLORS := [Color("ffd76a"), Color("ff7f9e"), Color("b79bff"), Color("7fe0c0")]
const FROST_TIME := 7.0
const PLACES := [-4.5, -1.5, 1.5, 4.5]

## Reihenfolge der Zeichen auf dem Fenster.
var order: Array[int] = []
var lit: Array[int] = []
var pane: RiddlePart
var candles: Array[RiddlePart] = []
var _frost := 0.0
var _frost_sheet: StandardMaterial3D
var _drawn: Array[Sprite3D] = []
var _flames: Array[Node3D] = []
var _lights: Array[OmniLight3D] = []


func goal() -> Array:
	return ["Vier Kerzen und ein beschlagenes Fenster. Ob die Reihenfolge wichtig ist?", "Das Fenster ist ganz beschlagen. Hat da jemand etwas daraufgemalt?"]


func hints() -> Array:
	return [
		["Jede Kerze hat ein Zeichen. Irgendwo muss stehen, welche zuerst brennen soll.", "Fingerspuren auf einer Scheibe sieht man erst, wenn es richtig kalt wird."],
		["Eiswürfel kann das Fenster vereisen. Merk dir dann die Zeichen von links nach rechts.", "Stell dich ans Fenster und halte {kraft}. Der Frost macht die Zeichnung sichtbar."],
		["Zünde die Kerzen genau in der Reihenfolge vom Fenster an: davorstellen, {kraft} halten.", "Halte das Fenster mit {kraft} vereist, bis Funke alle vier Kerzen angezündet hat."],
	]


func _build() -> void:
	var wood := Stoff.paint(Color("7a5aa0"), "holz", 0.8)
	Shapes.add(front, Shapes.box(Vector3(7.4, 2.5, 0.08)), Shapes.paint(Color("141c44"), 0.1, 0.15), Vector3(0, 0, 0.05))
	for y: float in [-1.25, 1.25]:
		Shapes.add(front, Shapes.box(Vector3(7.8, 0.2, 0.26)), wood, Vector3(0, y, 0.1))
	for i in 5:
		Shapes.add(front, Shapes.box(Vector3(0.14, 2.5, 0.2)), wood, Vector3(-3.7 + i * 1.85, 0, 0.1))
	_frost_sheet = Shapes.paint(Color(0.75, 0.93, 1.0, 0.0), 0.5, 0.25)
	_frost_sheet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_frost_sheet.albedo_texture = Stoff.ton("eis")
	Shapes.add(front, Shapes.box(Vector3(7.3, 2.4, 0.02)), _frost_sheet, Vector3(0, 0, 0.11))
	for i in 4:
		_drawn.append(picture(front, SIGNS[i], Vector3(-2.78 + i * 1.85, 0, 0.16), 1.35, Color.WHITE))
	pane = RiddlePart.make(self, Vector3(0, 0.02, 0.8), Vector3(7.4, 0.4, 1.1), [C])
	pane.hit.connect(func(_power: Reaction.Power) -> void: _freeze())
	for i in 4:
		var candle := RiddlePart.make(self, Vector3(PLACES[i], 0.02, 6.0), Vector3(1.3, 0.4, 1.3), [H], 0.42)
		candle.hit.connect(func(_power: Reaction.Power) -> void: light_up(i))
		Shapes.add(candle, Shapes.tube(0.6, 0.5, 0.14), Stoff.paint(COLORS[i].darkened(0.35), "metall", 1.0, 0.6, 0.4), Vector3(0, 0.07, 0))
		Shapes.add(candle, Shapes.tube(0.26, 0.3, 0.9), Stoff.paint(Color("cfc0a8"), "keramik", 1.0, 0.8), Vector3(0, 0.55, 0))
		var mark := picture(candle, SIGNS[i], Vector3(0, 0.03, 1.05), 0.95, COLORS[i])
		mark.rotation.x = -1.1
		mark.position.y = 0.4
		var flame := Efx.make(candle, "kerze", Vector3(0, 0.98, 0), 1.7)
		_flames.append(flame)
		var light := OmniLight3D.new()
		light.light_color = Color("ffa050")
		light.light_energy = 1.8
		light.omni_range = 4.5
		light.position.y = 1.7
		light.visible = false
		candle.add_child(light)
		_lights.append(light)
		candles.append(candle)


func _restart() -> void:
	_put_out()
	_frost = 0.0
	order.assign([0, 1, 2, 3])
	while order == [0, 1, 2, 3]:
		for i in 4:
			var other := _random.randi_range(i, 3)
			var kept := order[i]
			order[i] = order[other]
			order[other] = kept
	for i in 4:
		redraw(_drawn[i], SIGNS[order[i]], 1.35)


func _freeze() -> void:
	if _frost < FROST_TIME - 2.0:
		Efx.sweep(self, "gefrieren", global_position + Vector3(0, 1.4, 0.7), Vector2(7, 1), global_position, 0.3)
		Sfx.play("frieren", -4.0)
	_frost = FROST_TIME
	_progress()


func is_frosted() -> bool:
	return _frost > 0.5


func light_up(number: int) -> void:
	if solved or number in lit:
		return
	lit.append(number)
	_show_flame(number, true)
	Efx.burst(self, "entflammen", candles[number].global_position + Vector3.UP, 0.35)
	Sfx.play("ton%d" % (lit.size() + 1), -3.0)
	# Erst wenn alle brennen, zeigt sich, ob es stimmt. Sonst käme Funke allein durch Ausprobieren weiter.
	if lit.size() < 4:
		_progress()
	elif lit == order:
		solve()
	else:
		_wrong()


func _wrong() -> void:
	Sfx.play("falsch", -3.0)
	for candle in candles:
		Efx.burst(self, "verpuffen", candle.global_position + Vector3.UP, 0.35)
	_put_out()


func _put_out() -> void:
	lit.clear()
	for i in 4:
		_show_flame(i, false)


func _show_flame(number: int, on: bool) -> void:
	_lights[number].visible = on
	candles[number].reaction.locked = on
	if _flames[number] != null:
		_flames[number].call("play" if on else "stop")


func _work(delta: float) -> void:
	_frost = maxf(_frost - delta, 0.0)
	var part := clampf(_frost / 2.5, 0.0, 1.0)
	_frost_sheet.albedo_color.a = part * 0.75
	for i in 4:
		_drawn[i].modulate = Color(COLORS[order[i]].darkened(0.25), part)
