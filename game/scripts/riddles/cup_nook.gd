class_name CupNook
extends Nook
## Drei Tassen, drei Zettel, aber nur einer sagt die Wahrheit. Unter einer Tasse sitzt der Kuckuck.

const NAMES := ["Grün", "Rosa", "Gelb"]
const COLORS := [Color("6fd08c"), Color("ff8fb8"), Color("ffd35a")]
## Zur Farbe gehört ein Zeichen, dann geht es auch mit Farbsehschwäche: Kreis, Stern, Herz.
const SIGN := Color("3a1a14")
const PLACES := [-1.65, 0.0, 1.65]
## Arten von Sätzen: Er ist unter wem. Er ist nicht unter wem. Wer lügt.
enum Says { UNDER, NOT_UNDER, LIES }

## So oft muss man ihn hintereinander finden. Raten hilft damit kaum.
const NEEDED := 2

var hidden := 0
var found := 0
## Je Tasse ein Satz: Vector2i(Says, Tasse).
var claims: Array[Vector2i] = []
var cups: Array[RiddlePart] = []
var _models: Array[Node3D] = []
var _bird: Node3D
var _mouse: Node3D
var _lines: Array[Label3D] = []
## Neben jedem Satz dasselbe als Bild.
var icons: Array[Node3D] = []
var _busy := 0.0
var _lamps: Array[StandardMaterial3D] = []


func goal() -> Array:
	return ["Drei Tassen mit Zetteln. Hat da eben eine gepiepst?", "Drei Tassen mit Zetteln. Hat da eben eine gepiepst?"]


func hints() -> Array:
	return [
		["Zwei Zettel lügen, einer nicht. Und der Kuckuck entwischt gern noch einmal.", "Zwei Zettel lügen, einer nicht. Und der Kuckuck entwischt gern noch einmal."],
		["Nehmt an, der Kuckuck sitzt unter Grün. Wie viele Zettel wären dann wahr? Es darf nur einer sein.", "Nehmt an, der Kuckuck sitzt unter Grün. Wie viele Zettel wären dann wahr? Es darf nur einer sein."],
		["Prüft so jede Farbe. Nur bei %s ist genau ein Zettel wahr. Hebt die Tasse zusammen an: {kraft}." % NAMES[hidden], "Prüft so jede Farbe. Nur bei %s ist genau ein Zettel wahr. Hebt die Tasse zusammen an: {kraft}." % NAMES[hidden]],
	]


func _build() -> void:
	middle = Vector3(0, 0, 3.4)
	reach = 4.2
	Shapes.add(self, Shapes.box(Vector3(4.7, 3.3, 0.06)), Stoff.paint(Color("582f26"), "stein", 1.6, 1.6), Vector3(0, 3.0, 0.29))
	for y: float in [1.3, 4.7]:
		Shapes.add(self, Shapes.box(Vector3(4.9, 0.14, 0.2)), Stoff.paint(Color("9c5d4a"), "holz", 0.8), Vector3(0, y, 0.33))
	sign_text(self, "Nur EIN Zettel ist wahr", Vector3(0, 4.22, 0.4), 0.42, Color("ffd76a"))
	for i in 3:
		var y := 3.48 - i * 0.74
		Shapes.add(self, Shapes.ball(0.27), Shapes.paint(COLORS[i], 0.4, 0.3), Vector3(-1.98, y, 0.36)).scale.z = 0.4
		_mark(self, i, 0.19, Vector3(-1.98, y, 0.48))
		var line := sign_text(self, "", Vector3(-1.6, y, 0.4), 0.56, Color("f4efff"))
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_lines.append(line)
		var icon := Node3D.new()
		icon.position = Vector3(1.92, y - 0.24, 0.5)
		add_child(icon)
		icons.append(icon)
		var cup := RiddlePart.make(self, Vector3(PLACES[i], 0.02, 3.0), Vector3(1.45, 0.4, 1.6), [H, C], 0.5)
		together(cup, pick.bind(i))
		var model := Node3D.new()
		cup.add_child(model)
		var skin := Stoff.paint(COLORS[i], "keramik", 1.0)
		Shapes.add(model, Shapes.tube(0.42, 0.6, 1.05), skin, Vector3(0, 0.53, 0))
		Shapes.add(model, Shapes.tube(0.3, 0.3, 0.06), skin, Vector3(0, 1.08, 0))
		Shapes.add(model, Shapes.ring(0.18, 0.3), skin, Vector3(0.6, 0.55, 0)).rotation.x = PI / 2.0
		_mark(model, i, 0.3, Vector3(0, 0.56, 0.52))
		_models.append(model)
		cups.append(cup)
	for i in NEEDED:
		var lamp := Shapes.paint(Color("ffd76a"), 0.3, 0.05)
		Shapes.add(self, Shapes.ball(0.12), lamp, Vector3((i - (NEEDED - 1) / 2.0) * 0.36, 1.52, 0.4))
		_lamps.append(lamp)
	_bird = bird_model()
	add_child(_bird)
	_mouse = LidMemory.mouse_model()
	add_child(_mouse)


static func _mark(parent: Node3D, number: int, size: float, at: Vector3) -> void:
	var outline := PackedVector2Array()
	match number:
		0:
			for i in 24:
				outline.append(Vector2.UP.rotated(i * TAU / 24.0) * size * 0.82)
		1:
			outline = Shapes.star(size * 1.1)
		2:
			outline = Shapes.heart(size * 0.95)
	var drawn := Shapes.add(parent, Shapes.slab(outline, 0.07), Shapes.paint(SIGN, 0.6), at)
	drawn.rotation.x = PI / 2.0
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func bird_model() -> Node3D:
	var bird := Node3D.new()
	var feather := Stoff.paint(Color("5fb0e8"), "keramik", 0.8, 0.8)
	Shapes.add(bird, Shapes.ball(0.3), feather, Vector3(0, 0.3, 0)).scale = Vector3(0.9, 0.9, 1.2)
	Shapes.add(bird, Shapes.ball(0.2), feather, Vector3(0, 0.62, 0.16))
	Shapes.add(bird, Shapes.tube(0.0, 0.08, 0.24), Shapes.paint(Color("ff9a3c"), 0.4, 0.2), Vector3(0, 0.6, 0.42)).rotation.x = PI / 2.0
	for side: float in [-1.0, 1.0]:
		Shapes.add(bird, Shapes.ball(0.04), Shapes.paint(Palette.FACE, 0.2), Vector3(side * 0.1, 0.69, 0.31))
		Shapes.add(bird, Shapes.ball(0.2), Stoff.paint(Color("3f7fc0"), "keramik", 0.8), Vector3(side * 0.26, 0.32, -0.05)).scale = Vector3(0.3, 0.7, 1.2)
	return bird


func _restart() -> void:
	_busy = 0.0
	_light_up()
	hidden = _random.randi() % 3
	claims = make_claims(hidden, _random)
	for i in 3:
		_lines[i].text = sentence(i)
		_draw(icons[i], claims[i])
		_models[i].position = Vector3.ZERO
		_models[i].rotation = Vector3.ZERO
	_bird.visible = false
	_mouse.visible = false


## Der Satz als Bild: eine Tasse in der Farbe, um die es geht. Vogel: hier. Kreuz: hier nicht. Lange Nase: lügt.
func _draw(icon: Node3D, claim: Vector2i) -> void:
	for old in icon.get_children():
		icon.remove_child(old)
		old.queue_free()
	var skin := Shapes.paint(COLORS[claim.y], 0.4, 0.35)
	Shapes.add(icon, Shapes.tube(0.16, 0.24, 0.44), skin, Vector3(0, 0.22, 0))
	Shapes.add(icon, Shapes.ring(0.07, 0.12), skin, Vector3(0.25, 0.22, 0)).rotation.x = PI / 2.0
	if claim.x == Says.UNDER:
		_mark(icon, claim.y, 0.13, Vector3(0, 0.2, 0.21))
	match claim.x:
		Says.UNDER:
			var bird := bird_model()
			bird.scale = Vector3.ONE * 0.38
			bird.position = Vector3(0, 0.38, 0.1)
			icon.add_child(bird)
		Says.NOT_UNDER:
			for turn: float in [-0.8, 0.8]:
				Shapes.add(icon, Shapes.box(Vector3(0.09, 0.66, 0.04)), Shapes.paint(Color("ff2a3a"), 0.4, 0.9), Vector3(0, 0.24, 0.3)).rotation.z = turn
		Says.LIES:
			for side: float in [-1.0, 1.0]:
				Shapes.add(icon, Shapes.ball(0.045), Shapes.paint(Palette.FACE, 0.3), Vector3(side * 0.08, 0.32, 0.22))
			Shapes.add(icon, Shapes.tube(0.03, 0.06, 0.42), Shapes.paint(Color("ff5a3a"), 0.4, 0.6), Vector3(-0.2, 0.2, 0.28)).rotation.z = PI / 2.0


func _light_up() -> void:
	for i in NEEDED:
		_lamps[i].albedo_color = Color("ffd76a") if i < found else Color("582f26")
		_lamps[i].emission_energy_multiplier = 1.6 if i < found else 0.05


func sentence(number: int) -> String:
	var claim := claims[number]
	match claim.x:
		Says.UNDER:
			return "Hier!" if claim.y == number else "Bei %s." % NAMES[claim.y]
		Says.NOT_UNDER:
			return "Nicht hier." if claim.y == number else "Nicht %s." % NAMES[claim.y]
	return "%s lügt." % NAMES[claim.y]


static func is_true(list: Array[Vector2i], number: int, where: int) -> bool:
	var claim := list[number]
	match claim.x:
		Says.UNDER:
			return claim.y == where
		Says.NOT_UNDER:
			return claim.y != where
	return not is_true(list, claim.y, where)


static func truths(list: Array[Vector2i], where: int) -> int:
	return range(3).filter(func(i: int) -> bool: return is_true(list, i, where)).size()


## Würfelt Zettel, bis genau ein Versteck zu "nur einer ist wahr" passt.
static func make_claims(where: int, random: RandomNumberGenerator) -> Array[Vector2i]:
	var list: Array[Vector2i] = []
	while true:
		list.clear()
		var liar := random.randi() % 3
		for i in 3:
			if i == liar:
				list.append(Vector2i(Says.LIES, (i + random.randi_range(1, 2)) % 3))
			else:
				list.append(Vector2i(random.randi() % 2, random.randi() % 3))
		var pair := list.duplicate()
		pair.remove_at(liar)
		if pair[0] != pair[1] and range(3).filter(func(w: int) -> bool: return truths(list, w) == 1) == [where]:
			break
	return list


func pick(number: int) -> void:
	if solved or _busy > 0.0:
		return
	var right := number == hidden
	var guest := _bird if right else _mouse
	guest.visible = true
	guest.position = cups[number].position + Vector3(0, 0, 0.1)
	var lift := create_tween()
	lift.tween_property(_models[number], "position", Vector3(0, 1.3, -0.7), 0.25)
	lift.parallel().tween_property(_models[number], "rotation:x", -0.7, 0.25)
	if right:
		found += 1
		_light_up()
		Sfx.play("kuckuck")
		if found >= NEEDED:
			middle = cups[number].position
			solve()
			return
		# Zu früh gefreut: Er flattert davon und versteckt sich neu.
		_busy = 1.9
		_progress()
		var flee := create_tween()
		flee.tween_interval(0.9)
		flee.tween_property(_bird, "position", cups[number].position + Vector3(0, 3.4, -1.5), 0.7).set_trans(Tween.TRANS_BACK)
		return
	found = 0
	_light_up()
	_busy = 1.9
	Sfx.play("piep")
	Sfx.play("falsch", -8.0)
	_mouse.scale = Vector3.ONE * 0.2
	var pop := create_tween()
	pop.tween_property(_mouse, "scale", Vector3.ONE * 1.15, 0.3).set_trans(Tween.TRANS_BACK)


func _work(delta: float) -> void:
	if _busy > 0.0:
		_busy -= delta
		_mouse.rotation.z = sin(_busy * 12.0) * 0.2
		if _busy <= 0.0:
			_restart()
			Sfx.play("rollen", -4.0)


func reset() -> void:
	middle = Vector3(0, 0, 3.4)
	found = 0
	super()
