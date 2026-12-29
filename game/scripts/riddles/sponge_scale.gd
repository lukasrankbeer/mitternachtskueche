class_name SpongeScale
extends Riddle
## Schwammwaage: Gefroren wiegt ein Schwamm so viel, wie Punkte darauf sind, trocken nichts. Nass schwankt er.

const PLACES := [-4.5, -1.5, 1.5, 4.5]
const CALM := 0.9

enum Sponge { WET, DRY, FROZEN }

## Punkte auf den Schwämmen und das Ziel. Beides ist jedes Mal anders.
var weights: Array[int] = [2, 4, 1, 3]
var wanted := 5
var sponges: Array[RiddlePart] = []
var states: Array[Sponge] = [Sponge.WET, Sponge.WET, Sponge.WET, Sponge.WET]
var _models: Array[Node3D] = []
var _paints: Array[StandardMaterial3D] = []
var _hand: Node3D
var _shown := 0.0
var _calm := 0.0
var _text: Label3D


func goal() -> Array:
	return ["Eine Waage voller nasser Schwämme. Der Zeiger will ins grüne Feld.", "Eine Waage voller nasser Schwämme. Der Zeiger will ins grüne Feld."]


func hints() -> Array:
	return [
		["Nasse Schwämme schwanken nur. Was passiert mit einem, wenn du ihn trocknest?", "Nasse Schwämme schwanken nur. Was passiert mit einem, wenn du ihn einfrierst?"],
		["Trocken wiegt ein Schwamm nichts mehr. Gefroren wiegt er so viel, wie Punkte darauf sind.", "Gefroren wiegt ein Schwamm so viel, wie Punkte darauf sind. Trocken wiegt er nichts."],
		["Die gefrorenen Punkte müssen zusammen %d ergeben. Trockne alle anderen mit {kraft}." % wanted, "Friere zum Beispiel die Schwämme mit %s Punkten ein ({kraft}). Funke trocknet die anderen." % " und ".join(solution().map(func(i: int) -> String: return str(weights[i])))],
	]


## Zwei Schwämme, die zusammen genau passen.
func solution() -> Array:
	for a in 4:
		for b in range(a + 1, 4):
			if weights[a] + weights[b] == wanted:
				return [a, b]
	return []


func weight() -> int:
	var sum := 0
	for i in 4:
		sum += weights[i] if states[i] == Sponge.FROZEN else 0
	return sum


func is_settled() -> bool:
	return not Sponge.WET in states


func _build() -> void:
	for i in 4:
		var other := _random.randi_range(i, 3)
		var kept := weights[i]
		weights[i] = weights[other]
		weights[other] = kept
	wanted = _random.randi_range(4, 6)
	var tray := Stoff.paint(Color("87a9be"), "metall", 1.6, 0.7, 0.5)
	Shapes.add(self, Shapes.box(Vector3(11.6, 0.12, 2.4)), tray, Vector3(0, 0.05, 5.0))
	for i in 4:
		var sponge := RiddlePart.make(self, Vector3(PLACES[i], 0.12, 5.0), Vector3(1.9, 0.4, 1.7), [H, C], 0.75)
		sponge.hit.connect(func(power: Reaction.Power) -> void: change(i, Sponge.DRY if power == H else Sponge.FROZEN))
		var model := Node3D.new()
		sponge.add_child(model)
		var paint := Shapes.paint(Color("e0a83c"), 0.9)
		paint.albedo_texture = Stoff.ton("kaese")
		paint.uv1_triplanar = true
		paint.emission_enabled = true
		paint.emission = Color("3fa8e0")
		paint.uv1_scale = Vector3.ONE * 0.8
		Shapes.add(model, Shapes.box(Vector3(1.7, 0.85, 1.4)), paint, Vector3(0, 0.45, 0))
		for dot: int in weights[i]:
			var many := weights[i]
			var at := Vector3((dot - (many - 1) / 2.0) * 0.36, 0.89, 0.2)
			var mark := Shapes.add(model, Shapes.ball(0.13), Shapes.paint(Color("592418"), 0.5), at)
			mark.scale.y = 0.3
			Shapes.add(model, Shapes.ball(0.13), Shapes.paint(Color("592418"), 0.5), Vector3(at.x, 0.5, 0.71)).scale.z = 0.3
		_models.append(model)
		_paints.append(paint)
		sponges.append(sponge)
	var dial := Node3D.new()
	dial.position = Vector3(0, -0.75, 0.05)
	front.add_child(dial)
	Shapes.add(dial, Shapes.tube(2.0, 2.0, 0.1), Stoff.paint(Color("b8b0a4"), "keramik", 1.2)).rotation.x = PI / 2.0
	Shapes.add(dial, Shapes.ring(1.95, 2.12), tray).rotation.x = PI / 2.0
	for i in 11:
		var turn := _angle(i)
		var good := i == wanted
		var mark := Shapes.add(dial, Shapes.box(Vector3(0.34 if good else 0.07, 0.5 if good else 0.26, 0.03)),
			Shapes.paint(Color("57c97a") if good else Color("512c24"), 0.5, 0.9 if good else 0.0), Vector3(-sin(turn), cos(turn), 0) * 1.6 + Vector3(0, 0, 0.07))
		mark.rotation.z = turn
	_hand = Node3D.new()
	_hand.position.z = 0.13
	dial.add_child(_hand)
	Shapes.add(_hand, Shapes.box(Vector3(0.1, 1.5, 0.04)), Shapes.paint(Color("cf3a22"), 0.4, 0.3), Vector3(0, 0.7, 0))
	Shapes.add(_hand, Shapes.ball(0.15), Shapes.paint(Color("512c24")))
	_text = sign_text(dial, "", Vector3(0, 0.62, 0.2), 0.5, Palette.MOON)


## 0 links, 10 rechts, der Halbkreis ist oben offen.
func _angle(value: float) -> float:
	return deg_to_rad(80.0 - value * 16.0)


func _restart() -> void:
	_calm = 0.0
	for i in 4:
		change(i, Sponge.WET)


func change(number: int, next: Sponge) -> void:
	if solved or states[number] == next and next != Sponge.WET:
		return
	states[number] = next
	(sponges[number].reaction as RiddlePart.Pulse).accepts = {Sponge.WET: [H, C], Sponge.DRY: [C], Sponge.FROZEN: [H]}[next]
	var look: Array = {Sponge.WET: [Color("d09a3a"), 0.35, 1.0], Sponge.DRY: [Color("f2d79a"), 0.95, 0.72], Sponge.FROZEN: [Color("8fdcff"), 0.1, 1.08]}[next]
	_paints[number].albedo_color = look[0]
	_paints[number].roughness = look[1]
	# Nur die Stärke ändern: An- und Ausschalten baut mitten im Spiel einen neuen Shader.
	_paints[number].emission_energy_multiplier = 0.4 if next == Sponge.FROZEN else 0.0
	_models[number].scale = Vector3.ONE * look[2]
	if next == Sponge.WET:
		return
	var at := sponges[number].global_position + Vector3.UP * 0.8
	Efx.burst(self, "gefrieren" if next == Sponge.FROZEN else "verpuffen", at, 0.5)
	Sfx.play("frieren" if next == Sponge.FROZEN else "zischen", -5.0)
	_progress()


func _work(delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	var goal_value := float(weight())
	for i in 4:
		if states[i] == Sponge.WET:
			goal_value += weights[i] * (0.5 + 0.5 * sin(time * 2.3 + i * 1.7))
			_models[i].scale.y = 1.0 + 0.05 * sin(time * 4.0 + i)
	_shown = lerpf(_shown, goal_value, 1.0 - exp(-5.0 * delta))
	_hand.rotation.z = _angle(clampf(_shown, -0.5, 10.5))
	_text.text = str(weight()) if is_settled() else "?"
	_calm = _calm + delta if is_settled() and weight() == wanted else 0.0
	if _calm > CALM:
		solve()
