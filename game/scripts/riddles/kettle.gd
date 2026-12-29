class_name Kettle
extends Riddle
## Topf mit Thermometer: Die Temperatur muss ruhig im grünen Feld bleiben, erst heiß, dann kalt, dann dazwischen.

const HALF := 8.0
const HOLD := 2.0
const RATE := 24.0
const WIDE := 9.0

## Grüne Felder nacheinander, 0 bis 100.
@export var steps: Array[int] = [74, 26, 52]
@export var pot_x := -3.2
## Kessel auf der Flucht: Er heizt von selbst weiter und kocht sonst über.
@export var boiling := false

## Die Felder dieses Durchgangs, jedes Mal ein bisschen verschoben.
var zones: Array[int] = []
var heat := 45.0
var step := 0
var pot: RiddlePart
var _held := 0.0
var _needle: Node3D
var _zone: MeshInstance3D
var _soup: StandardMaterial3D
var _lamps: Array[StandardMaterial3D] = []


func goal() -> Array:
	return ["Der Kessel kocht gleich über! Haltet den Zeiger im grünen Feld.", "Der Kessel kocht gleich über! Haltet den Zeiger im grünen Feld."] if boiling \
		else ["Ein Topf Schokolade und ein riesiges Thermometer. Was will das grüne Feld?", "Ein Topf Schokolade und ein riesiges Thermometer. Was will das grüne Feld?"]


func hints() -> Array:
	if boiling:
		return [
			["Heize den Kessel an: {kraft} halten.", "Sobald Funke geheizt hat, steigt es von allein weiter. Dann bremst du."],
			["Heize bis ins grüne Feld, dann loslassen.", "Kühle mit {kraft}, sobald der Zeiger rechts aus dem Grün will."],
			["Heizen bis Grün, dann übernimmt Eiswürfel.", "Immer wieder kurz {kraft} drücken, damit der Zeiger im Grün bleibt."],
		]
	return [
		["Gute Schokolade wird erst warm, dann kalt, dann wieder ein bisschen warm.", "Gute Schokolade wird erst warm, dann kalt, dann wieder ein bisschen warm."],
		["Du treibst den Zeiger nach rechts, Eiswürfel nach links. Er muss im Grün zur Ruhe kommen.", "Du treibst den Zeiger nach links, Funke nach rechts. Er muss im Grün zur Ruhe kommen."],
		["Stell dich an den Topf und halte {kraft}, bis der Zeiger im Grün steht. Zwei Sekunden halten.", "Stell dich an den Topf und halte {kraft}, wenn das Grün links liegt. Zwei Sekunden halten."],
	]


func in_zone() -> bool:
	return step < steps.size() and absf(heat - zones[step]) <= HALF


func _build() -> void:
	pot = RiddlePart.make(self, Vector3(pot_x, 0.02, 4.6), Vector3(4.4, 0.4, 4.4), [H, C], 1.5)
	var metal := Stoff.paint(Color("8a5a78") if not boiling else Color("6a6f92"), "metall", 1.6, 0.6, 0.5)
	Shapes.add(pot, Shapes.tube(1.55, 1.35, 1.1), metal, Vector3(0, 0.55, 0))
	Shapes.add(pot, Shapes.ring(1.45, 1.68), metal, Vector3(0, 1.12, 0)).scale.y = 0.6
	for side: float in [-1.0, 1.0]:
		var grip := Shapes.add(pot, Shapes.ring(0.2, 0.34), metal, Vector3(side * 1.75, 0.85, 0))
		grip.scale.y = 0.8
	_soup = Shapes.paint(Color("7a3a1e") if not boiling else Color("3f9fd8"), 0.2, 0.15)
	Shapes.add(pot, Shapes.tube(1.42, 1.42, 0.06), _soup, Vector3(0, 1.11, 0))
	Shapes.add(front, Shapes.box(Vector3(WIDE + 0.8, 1.1, 0.12)), Stoff.paint(Color("b8b0a4"), "keramik", 1.4), Vector3(0, 0.3, 0.06))
	for i in 24:
		var part := i / 23.0
		Shapes.add(front, Shapes.box(Vector3(WIDE / 24.0, 0.34, 0.03)), Shapes.paint(Palette.COLD.darkened(0.25).lerp(Palette.HEAT, part), 0.5, 0.25), Vector3((part - 0.5) * WIDE, 0.05, 0.14))
	_zone = Shapes.add(front, Shapes.box(Vector3(WIDE * HALF * 2.0 / 100.0, 0.9, 0.05)), Shapes.paint(Color(0.34, 0.85, 0.48, 0.75), 0.4, 0.9), Vector3(0, 0.3, 0.17))
	_needle = Node3D.new()
	_needle.position = Vector3(0, 0.3, 0.24)
	front.add_child(_needle)
	Shapes.add(_needle, Shapes.box(Vector3(0.12, 1.15, 0.05)), Shapes.paint(Color("2a1430"), 0.4))
	Shapes.add(_needle, Shapes.ball(0.18), Shapes.paint(Color("c9405b"), 0.3, 0.8), Vector3(0, 0.62, 0))
	for i in steps.size():
		var lamp := Shapes.paint(Color("ffd76a"), 0.3, 0.05)
		Shapes.add(front, Shapes.ball(0.19), lamp, Vector3((i - (steps.size() - 1) / 2.0) * 0.8, -0.85, 0.12))
		_lamps.append(lamp)


func _restart() -> void:
	heat = 20.0 if boiling else 45.0
	step = 0
	_held = 0.0
	zones.assign(steps.map(func(goal_at: int) -> int: return goal_at + _random.randi_range(-7, 7)))


func _work(delta: float) -> void:
	var hot := pot.is_worked(H)
	var cold := pot.is_worked(C)
	heat += (RATE * float(hot) - RATE * float(cold)) * delta
	if boiling:
		heat += (10.0 if heat > 45.0 else 0.0) * delta
		if heat > 96.0:
			_boil_over()
	elif not hot and not cold:
		heat = move_toward(heat, 47.0, 2.5 * delta)
	heat = clampf(heat, 0.0, 100.0)
	_needle.position.x = (heat / 100.0 - 0.5) * WIDE + sin(Time.get_ticks_msec() * 0.013) * 0.02
	_zone.position.x = lerpf(_zone.position.x, (zones[step] / 100.0 - 0.5) * WIDE, 1.0 - exp(-7.0 * delta))
	_zone.scale.y = 1.0 + 0.12 * sin(_held * 14.0) if in_zone() else 1.0
	_soup.emission_energy_multiplier = 0.1 + heat / 100.0 * 0.5
	for i in _lamps.size():
		_lamps[i].emission_energy_multiplier = 1.8 if i < step else 0.05 + (_held / HOLD) * 1.2 if i == step else 0.05
		_lamps[i].albedo_color = Color("ffd76a") if i < step else Color("6a5a3a")
	_held = _held + delta if in_zone() else maxf(_held - delta * 1.5, 0.0)
	if _held < HOLD:
		return
	_held = 0.0
	step += 1
	_progress()
	if step >= steps.size():
		step = steps.size() - 1
		for lamp in _lamps:
			lamp.emission_energy_multiplier = 1.8
			lamp.albedo_color = Color("ffd76a")
		solve()
		Efx.burst(self, "dampf", pot.global_position + Vector3.UP, 0.5)
	else:
		Sfx.play("kontrollpunkt", -4.0)


func _boil_over() -> void:
	heat = 20.0
	_held = 0.0
	Sfx.play("dampf")
	Efx.burst(self, "spritzer", pot.global_position + Vector3.UP, 1.4)
	SharedCamera.shake(self, 0.3)
