class_name JarNook
extends Nook
## Korken im Glas: Das Pendel liegt viel zu tief. Funke taut den Hahn auf, Eiswürfel friert die Lecks zu, und das Wasser hebt den Korken.

const FILL := 0.13
const LEAK := 0.17
const HOLES := [0.18, 0.58]
const FREEZE_TIME := 5.5
const TALL := 2.5

var level := 0.0
var tap: RiddlePart
var leaks: Array[RiddlePart] = []
var frozen: Array[float] = [0.0, 0.0]
var warm := 0.0
var _water: MeshInstance3D
var _cork: Node3D
var _tap_ice: StandardMaterial3D
var _plugs: Array[MeshInstance3D] = []
var _jets: Array[GPUParticles3D] = []
var _pour: MeshInstance3D
var _best := 0.0


func goal() -> Array:
	return ["Tief unten im Glas liegt etwas auf einem Korken. Und der Hahn ist vereist.", "Tief unten im Glas liegt etwas auf einem Korken. Das Glas sieht nicht ganz dicht aus."]


func hints() -> Array:
	return [
		["Was macht ein Korken, wenn es nass wird?", "Was macht ein Korken, wenn es nass wird?"],
		["Taue den Hahn rechts auf. Eiswürfel muss derweil aufpassen, wo es herausläuft.", "Funke lässt Wasser ein. Wo es herausspritzt, hilft nur Eis."],
		["Halte am Hahn {kraft} und lass nicht los, bis das Pendel oben schwimmt.", "Friere erst das untere Loch zu (links), dann das obere (vorn). Dann wieder links, das Eis taut!"],
	]


func _build() -> void:
	middle = Vector3(0, 0, 0.6)
	reach = 4.0
	RiddlePart.wall(self, 0.95)
	Shapes.add(self, Shapes.tube(1.0, 0.92, TALL), Shapes.paint(Color(0.75, 0.85, 1.0, 0.16), 0.05, 0.05), Vector3(0, TALL / 2.0, 0))
	Shapes.add(self, Shapes.ring(0.96, 1.08), Shapes.paint(Color("e3f2fb"), 0.1, 0.4), Vector3(0, TALL, 0)).scale.y = 0.6
	_water = Shapes.add(self, Shapes.tube(0.93, 0.9, 1.0), Shapes.paint(Color(0.3, 0.65, 0.95, 0.5), 0.05, 0.25))
	_cork = Node3D.new()
	add_child(_cork)
	Shapes.add(_cork, Shapes.tube(0.34, 0.3, 0.36), Stoff.paint(Color("c08a50"), "toast", 0.6))
	var brass := pendulum_model()
	brass.position.y = 0.5
	brass.rotation = Vector3(-0.9, 0.4, 0)
	brass.scale = Vector3.ONE * 0.7
	_cork.add_child(brass)
	var metal := Stoff.paint(Color("a4b7c2"), "metall", 1.2, 0.8, 0.5)
	Shapes.add(self, Shapes.tube(0.14, 0.18, 3.5), metal, Vector3(1.9, 1.75, -0.6))
	Shapes.add(self, Shapes.tube(0.13, 0.13, 1.7), metal, Vector3(1.15, 3.4, -0.35)).rotation = Vector3(0, -0.35, PI / 2.0)
	Shapes.add(self, Shapes.tube(0.17, 0.13, 0.4), metal, Vector3(0.38, 3.25, -0.08))
	tap = RiddlePart.make(self, Vector3(1.9, 0.02, 0.2), Vector3(1.3, 0.4, 2.0), [H], 0.0)
	Shapes.add(self, Shapes.ring(0.22, 0.36), Shapes.paint(Color("ff6a5a"), 0.4, 0.3), Vector3(1.9, 1.5, -0.32)).rotation.x = PI / 2.0
	_tap_ice = Shapes.paint(Color(0.7, 0.93, 1.0, 0.75), 0.1, 0.4)
	Shapes.add(self, Shapes.ball(0.5), _tap_ice, Vector3(1.9, 1.5, -0.45)).scale = Vector3(1.0, 1.25, 0.8)
	tap.hit.connect(func(_power: Reaction.Power) -> void:
		if warm <= 0.0:
			Sfx.play("schmelzen", -4.0)
		warm = 1.1)
	_pour = Shapes.add(self, Shapes.tube(0.09, 0.12, 1.0), Shapes.paint(Color(0.5, 0.8, 1.0, 0.7), 0.05, 0.4))
	for i in 2:
		var side := Vector3(-1, 0, 0) if i == 0 else Vector3(0, 0, 1)
		var leak := RiddlePart.make(self, side * 1.75 + Vector3.UP * 0.02, Vector3(1.4, 0.4, 1.4), [C])
		leak.hit.connect(func(_power: Reaction.Power) -> void:
			if frozen[i] <= FREEZE_TIME - 1.5:
				Sfx.play("frieren", -6.0)
			frozen[i] = FREEZE_TIME)
		var hole: Vector3 = side * 0.97 + Vector3.UP * (HOLES[i] * TALL)
		Shapes.add(self, Shapes.ball(0.15), Shapes.paint(Color("311611"), 0.8), hole).scale = Vector3(0.4, 1, 1) if i == 0 else Vector3(1, 1, 0.4)
		_plugs.append(Shapes.add(self, Shapes.ball(0.3), Shapes.paint(Color(0.75, 0.95, 1.0, 0.85), 0.1, 0.5), hole))
		_jets.append(Sparkle.steady(self, hole + side * 0.1, {"mask": "punkt", "color": Color(0.55, 0.85, 1.2, 0.9), "amount": 26, "life": 0.6, "size": 0.22, "speed": 2.6, "spread": 7.0, "dir": side + Vector3.UP * 0.2, "gravity": -7.0, "area": Vector3.ONE * 0.03}))
		leaks.append(leak)


static func pendulum_model() -> Node3D:
	var model := Node3D.new()
	var brass := Stoff.paint(Color("f0c060"), "metall", 1.0, 0.5, 0.6)
	Shapes.add(model, Shapes.box(Vector3(0.09, 1.1, 0.06)), brass, Vector3(0, 0, 0))
	Shapes.add(model, Shapes.tube(0.34, 0.34, 0.09), brass, Vector3(0, -0.62, 0)).rotation.x = PI / 2.0
	return model


func _restart() -> void:
	level = 0.0
	_best = 0.0
	warm = 0.0
	frozen = [0.0, 0.0]
	_cork.visible = true
	_paint(0.0)


func is_leaking(number: int) -> bool:
	return level > HOLES[number] and frozen[number] <= 0.0


func _work(delta: float) -> void:
	warm = maxf(warm - delta, 0.0)
	var flow := FILL if warm > 0.0 else 0.0
	for i in 2:
		frozen[i] = maxf(frozen[i] - delta, 0.0)
		if is_leaking(i):
			flow -= LEAK
	level = clampf(level + flow * delta, 0.0, 1.0)
	if level > _best + 0.2:
		_best = level
		_progress()
	_paint(delta)
	if level >= 1.0:
		_cork.visible = false
		solve()


func _after(delta: float) -> void:
	warm = 0.0
	_paint(delta)


func prize_spot() -> Vector3:
	return global_position + Vector3.UP * (TALL + 0.5)


func _paint(delta: float) -> void:
	var high := maxf(level * (TALL - 0.35), 0.02)
	_water.scale.y = high
	_water.position.y = high / 2.0 + 0.06
	_cork.position.y = high + 0.2
	_cork.rotation = Vector3(sin(_clock * 2.0) * 0.12, _clock * 0.5, cos(_clock * 1.7) * 0.12) * minf(level * 6.0, 1.0)
	_tap_ice.albedo_color.a = move_toward(_tap_ice.albedo_color.a, 0.1 if warm > 0.0 else 0.75, delta * 2.0)
	_pour.visible = warm > 0.0
	_pour.scale.y = 3.1 - high
	_pour.position = Vector3(0.38, high + (3.1 - high) / 2.0, -0.08)
	for i in 2:
		_plugs[i].visible = frozen[i] > 0.0
		_plugs[i].scale = Vector3.ONE * clampf(frozen[i] / 1.5, 0.3, 1.0)
		_jets[i].emitting = is_leaking(i) and not solved
