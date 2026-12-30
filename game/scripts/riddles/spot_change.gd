class_name SpotChange
extends Riddle
## Was ist anders? Eine Reihe Sachen, dann fällt kurz ein Tuch davor. Danach stimmt etwas nicht mehr.

const COUNTS := [5, 6, 7]
const Z := 3.6
const KINDS := 9
const COLORS := [Color("ff7f9e"), Color("ffd76a"), Color("7fe0c0"), Color("a7d5f2")]

## So lange fällt das Tuch nach einem Tipp. Nach einem falschen ist vorher noch zu sehen, was anders war.
const COVER := 0.9
const REVEAL := 1.9

enum Phase { WAIT, LOOK, HIDE, ASK }

var round_number := 0
var phase := Phase.WAIT
## Sache je Platz: Vector2i(Art, Farbe).
var things: Array[Vector2i] = []
## Plätze, die sich geändert haben.
var changed: Array[int] = []
var spots: Array[RiddlePart] = []
var _models: Array[Node3D] = []
var _time := 0.0
var _cloth: Node3D
var _text: Label3D
var _lamps: Array[StandardMaterial3D] = []


func goal() -> Array:
	return ["Lauter Krimskrams auf einem Tablett. Schaut genau hin!", "Lauter Krimskrams auf einem Tablett. Schaut genau hin!"]


func hints() -> Array:
	return [
		["Erst schauen, dann fällt das Tuch. Danach ist eine Sache nicht mehr wie vorher.", "Erst schauen, dann fällt das Tuch. Danach ist eine Sache nicht mehr wie vorher."],
		["Stellt euch beide vor die Sache, die anders ist, und wirkt gleichzeitig darauf.", "Stellt euch beide vor die Sache, die anders ist, und wirkt gleichzeitig darauf."],
		["Teilt euch auf: Du merkst dir die linke Hälfte, auch Farben. Dann zusammen {kraft}.", "Teilt euch auf: Du merkst dir die rechte Hälfte, auch Farben. Dann zusammen {kraft}."],
	]


func _build() -> void:
	Shapes.add(self, Shapes.box(Vector3(12.6, 0.12, 2.0)), Stoff.paint(Color("87a9be"), "metall", 1.6, 0.7, 0.5), Vector3(0, 0.05, Z))
	for i in 7:
		var part := RiddlePart.make(self, Vector3(0, 0.12, Z), Vector3(1.5, 0.4, 1.7), [H, C], 0.36)
		together(part, pick.bind(i))
		var model := Node3D.new()
		part.add_child(model)
		_models.append(model)
		spots.append(part)
	_cloth = Node3D.new()
	add_child(_cloth)
	var linen := Stoff.paint(Color("b0381f"), "papier", 1.0, 1.4)
	Shapes.add(_cloth, Shapes.box(Vector3(12.8, 1.9, 1.9)), linen, Vector3(0, 0.95, Z))
	for i in 9:
		Shapes.add(_cloth, Shapes.box(Vector3(0.5, 1.92, 1.92)), Stoff.paint(Color("e8d8e0"), "papier", 1.0, 1.4), Vector3((i - 4) * 1.5, 0.95, Z))
	_text = sign_text(front, "", Vector3(0, 0.55, 0.12), 0.75, Palette.MOON)
	for i in 3:
		var lamp := Shapes.paint(Color("ffd76a"), 0.3, 0.05)
		Shapes.add(front, Shapes.ball(0.2), lamp, Vector3((i - 1) * 0.8, -0.35, 0.1))
		_lamps.append(lamp)


func _restart() -> void:
	round_number = 0
	phase = Phase.WAIT
	_time = 0.0
	_cloth.visible = false
	_deal()


func _deal() -> void:
	var count: int = COUNTS[round_number]
	things.clear()
	changed.clear()
	var kinds := range(KINDS)
	for i in count:
		var kind: int = kinds.pop_at(_random.randi() % kinds.size())
		things.append(Vector2i(kind, _random.randi() % COLORS.size()))
	for i in 7:
		spots[i].position = Vector3((i - (count - 1) / 2.0) * 1.75, 0.12 if i < count else -40.0, Z)
	_show()


func _show() -> void:
	for i in 7:
		for old in _models[i].get_children():
			old.queue_free()
		if i < things.size():
			_models[i].add_child(trinket(things[i].x, COLORS[things[i].y]))


## Runde 1: etwas Neues. Runde 2: zwei haben getauscht. Runde 3: nur die Farbe ist anders.
func _change() -> void:
	var at := _random.randi() % things.size()
	match round_number:
		0:
			var used := things.map(func(t: Vector2i) -> int: return t.x)
			var fresh := range(KINDS).filter(func(k: int) -> bool: return not k in used)
			things[at] = Vector2i(fresh[_random.randi() % fresh.size()], things[at].y)
			changed = [at]
		1:
			var other := (at + _random.randi_range(1, things.size() - 1)) % things.size()
			var kept := things[at]
			things[at] = things[other]
			things[other] = kept
			changed = [at, other]
		2:
			things[at].y = (things[at].y + _random.randi_range(1, COLORS.size() - 1)) % COLORS.size()
			changed = [at]
	_show()


func look_time() -> float:
	return 4.0 + round_number


func pick(number: int) -> void:
	if phase != Phase.ASK:
		return
	if number in changed:
		round_number += 1
		for i in changed:
			Efx.burst(self, "stern", spots[i].global_position + Vector3.UP * 0.8)
		if round_number >= COUNTS.size():
			solve()
			return
		Sfx.play("kontrollpunkt", -4.0)
		_progress()
	else:
		Sfx.play("falsch", -3.0)
		for i in changed:
			Sparkle.ring(self, spots[i].global_position + Vector3.UP * 0.1, Palette.MOON, 2.4)
	phase = Phase.WAIT
	_time = -COVER if number in changed else -COVER - REVEAL


func _work(delta: float) -> void:
	_time += delta
	var hidden := false
	match phase:
		Phase.WAIT:
			hidden = _time < 0.0 and _time >= -COVER
			for i in changed:
				_models[i].position.y = absf(sin(_time * 7.0)) * 0.45 if _time < -COVER else 0.0
			if _time >= 0.0 and _players().any(_is_inside):
				_deal()
				_time = 0.0
				phase = Phase.LOOK
		Phase.LOOK:
			if _time > look_time():
				phase = Phase.HIDE
				_time = 0.0
				Sfx.play("landen")
		Phase.HIDE:
			hidden = true
			if changed.is_empty() and _time > 0.4:
				_change()
			if _time > 1.2:
				phase = Phase.ASK
				_time = 0.0
				Sfx.play("hinweis", -4.0)
	if hidden and not _cloth.visible:
		_cloth.position.y = 3.0
	_cloth.visible = hidden
	_cloth.position.y = move_toward(_cloth.position.y, 0.0, delta * 14.0)
	_text.text = {Phase.WAIT: "Das war anders!" if _time < -COVER else "", Phase.LOOK: "Merken!  %d" % ceili(look_time() - _time), Phase.HIDE: "...", Phase.ASK: "Was ist anders?"}[phase]
	for i in 3:
		_lamps[i].emission_energy_multiplier = 1.6 if i < round_number else 0.05
		_lamps[i].albedo_color = Color("ffd76a") if i < round_number else Color("582f26")


func _after(_delta: float) -> void:
	_text.text = "Gut gemerkt!"
	_lamps[2].emission_energy_multiplier = 1.6


## Kleine Sachen, die sich an Form und Farbe gut unterscheiden lassen.
static func trinket(kind: int, color: Color) -> Node3D:
	var thing := Node3D.new()
	var skin := Stoff.paint(color, "keramik", 0.8, 0.8)
	var dark := Stoff.paint(Color("7a4536"), "holz", 0.8)
	match kind:
		0:  # Tasse
			Shapes.add(thing, Shapes.tube(0.45, 0.36, 0.8), skin, Vector3(0, 0.4, 0))
			Shapes.add(thing, Shapes.ring(0.16, 0.26), skin, Vector3(0.48, 0.42, 0)).rotation.x = PI / 2.0
			Shapes.add(thing, Shapes.tube(0.39, 0.39, 0.02), dark, Vector3(0, 0.8, 0))
		1:  # Pilz
			Shapes.add(thing, Shapes.tube(0.16, 0.22, 0.6), Stoff.paint(Color("e8dcc8"), "keramik"), Vector3(0, 0.3, 0))
			Shapes.add(thing, Shapes.ball(0.52), skin, Vector3(0, 0.62, 0)).scale.y = 0.62
		2:  # Stern
			Shapes.add(thing, Shapes.slab(Shapes.star(0.62), 0.2), skin, Vector3(0, 0.6, 0.1)).rotation.x = PI / 2.4
		3:  # Herz
			Shapes.add(thing, Shapes.slab(Shapes.heart(0.52), 0.22), skin, Vector3(0, 0.62, 0.1)).rotation.x = PI / 2.4
		4:  # Topf
			Shapes.add(thing, Shapes.tube(0.5, 0.5, 0.5), skin, Vector3(0, 0.27, 0))
			Shapes.add(thing, Shapes.tube(0.52, 0.52, 0.07), dark, Vector3(0, 0.55, 0))
			Shapes.add(thing, Shapes.ball(0.1), dark, Vector3(0, 0.66, 0))
		5:  # Flasche
			Shapes.add(thing, Shapes.tube(0.3, 0.3, 0.75), skin, Vector3(0, 0.38, 0))
			Shapes.add(thing, Shapes.tube(0.1, 0.28, 0.3), skin, Vector3(0, 0.9, 0))
			Shapes.add(thing, Shapes.tube(0.12, 0.12, 0.14), dark, Vector3(0, 1.1, 0))
		6:  # Drei Kugeln
			for at: Vector3 in [Vector3(-0.27, 0.26, 0.1), Vector3(0.27, 0.26, 0.1), Vector3(0, 0.7, 0.05)]:
				Shapes.add(thing, Shapes.ball(0.27), skin, at)
		7:  # Zuckerhut
			Shapes.add(thing, Shapes.tube(0.0, 0.48, 1.1), skin, Vector3(0, 0.55, 0))
		8:  # Würfel
			Shapes.add(thing, Shapes.box(Vector3.ONE * 0.7), skin, Vector3(0, 0.36, 0)).rotation.y = 0.5
	return thing
