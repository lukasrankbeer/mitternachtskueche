class_name LidMemory
extends Riddle
## Topfdeckel-Memory: Funke und Eiswürfel öffnen je einen Deckel. Nur was zusammenpasst, bleibt offen.
## Unter zwei Deckeln sitzt die Maus. Wer sie weckt, muss aufpassen: Sie vertauscht zwei Deckel.

const SIGNS := ["stern", "herz", "note", "tropfen", "maus"]
const COLORS := [Color("ffd76a"), Color("ff7f9e"), Color("b2d4e8"), Color("7fe0c0"), Color("c6d8e2")]
const MOUSE := 4
const STAY := 5.0
const LOOK := 1.3
const SWAP := 0.9

var signs: Array[int] = []
var done: Array[bool] = []
var lids: Array[RiddlePart] = []
## Offener Deckel von Funke und von Eiswürfel, -1: keiner.
var opened: Array[int] = [-1, -1]
var _age: Array[float] = [0.0, 0.0]
var _judge := -1.0
var _swapping := 0.0
var _covers: Array[Node3D] = []
var _dishes: Array[Node3D] = []
var _lift: Array[float] = []
var _lamps: Array[StandardMaterial3D] = []


func goal() -> Array:
	return ["Zehn Deckel, und darunter klappert etwas.", "Zehn Deckel, und darunter klappert etwas."]


func hints() -> Array:
	return [
		["Jedes Bild gibt es zweimal. Schaut nach und merkt euch, was wo liegt.", "Jedes Bild gibt es zweimal. Schaut nach und merkt euch, was wo liegt."],
		["Du öffnest einen Deckel, Eiswürfel den anderen. Passen sie zusammen, bleiben sie offen.", "Du öffnest einen Deckel, Funke den anderen. Passen sie zusammen, bleiben sie offen."],
		["Teilt euch auf: Du merkst dir hinten, Eiswürfel vorn. Sagt laut, was ihr seht!", "Teilt euch auf: Du merkst dir vorn, Funke hinten. Sagt laut, was ihr seht!"],
	]


func spot(number: int) -> Vector3:
	return Vector3((number % 5 - 2) * 2.4, 0.02, 3.2 if number < 5 else 6.4)


func _build() -> void:
	var metal := Stoff.paint(Color("9ab6c8"), "metall", 1.2, 0.7, 0.6)
	for i in 10:
		var lid := RiddlePart.make(self, spot(i), Vector3(1.6, 0.4, 1.6), [H, C])
		lid.hit.connect(func(power: Reaction.Power) -> void: lift(i, 0 if power == H else 1))
		Shapes.add(lid, Shapes.tube(0.86, 0.74, 0.08), Stoff.paint(Color("6fa1c0"), "keramik", 1.2), Vector3(0, 0.05, 0))
		var dish := Node3D.new()
		lid.add_child(dish)
		_dishes.append(dish)
		var cover := Node3D.new()
		lid.add_child(cover)
		var dome := Shapes.add(cover, Shapes.ball(0.72), metal, Vector3(0, 0.1, 0))
		dome.scale.y = 0.55
		Shapes.add(cover, Shapes.ball(0.13), Stoff.paint(Color("c23b2a"), "keramik", 0.8), Vector3(0, 0.56, 0))
		_covers.append(cover)
		_lift.append(0.0)
		lids.append(lid)
	for i in 5:
		var lamp := Shapes.paint(COLORS[i], 0.3, 0.05)
		Shapes.add(front, Shapes.ball(0.24), lamp, Vector3((i - 2) * 0.9, 0.3, 0.1))
		_lamps.append(lamp)


func _restart() -> void:
	signs.assign(range(10).map(func(i: int) -> int: return i % 5))
	for i in 10:
		var other := _random.randi_range(i, 9)
		var kept := signs[i]
		signs[i] = signs[other]
		signs[other] = kept
	done.assign(range(10).map(func(_i: int) -> bool: return false))
	opened = [-1, -1]
	_judge = -1.0
	_swapping = 0.0
	for i in 10:
		lids[i].position = spot(i)
		_dress(i)


func _dress(number: int) -> void:
	for old in _dishes[number].get_children():
		old.queue_free()
	if signs[number] == MOUSE:
		var mouse := mouse_model()
		mouse.position.y = 0.08
		_dishes[number].add_child(mouse)
	elif signs[number] < 2:
		var outline := Shapes.star(0.6) if signs[number] == 0 else Shapes.heart(0.5)
		Shapes.add(_dishes[number], Shapes.slab(outline, 0.16), Stoff.paint(COLORS[signs[number]], "keramik", 0.8, 0.8), Vector3(0, 0.4, 0.1)).rotation.x = 0.75
	else:
		var sign := picture(_dishes[number], SIGNS[signs[number]], Vector3(0, 0.42, 0), 1.15, COLORS[signs[number]])
		sign.rotation.x = -0.7


static func mouse_model() -> Node3D:
	var mouse := Node3D.new()
	var fur := Stoff.paint(Color("91a6b2"), "papier", 0.8)
	var pink := Shapes.paint(Color("e79ab0"))
	Shapes.add(mouse, Shapes.ball(0.34), fur, Vector3(0, 0.27, -0.1)).scale = Vector3(0.95, 0.85, 1.2)
	Shapes.add(mouse, Shapes.ball(0.24), fur, Vector3(0, 0.36, 0.32))
	Shapes.add(mouse, Shapes.ball(0.06), pink, Vector3(0, 0.34, 0.57))
	for side: float in [-1.0, 1.0]:
		Shapes.add(mouse, Shapes.ball(0.17), pink, Vector3(side * 0.21, 0.58, 0.22)).scale.z = 0.35
		Shapes.add(mouse, Shapes.ball(0.045), Shapes.paint(Palette.FACE, 0.2), Vector3(side * 0.1, 0.44, 0.52))
	return mouse


func lift(number: int, kind: int) -> void:
	if solved or done[number] or _judge >= 0.0 or _swapping > 0.0 or opened[1 - kind] == number:
		return
	_age[kind] = 0.0
	if opened[kind] == number:
		return
	opened[kind] = number
	Sfx.play("ablegen")
	if opened[1 - kind] >= 0:
		_judge = 0.0


func is_ready() -> bool:
	return not solved and _judge < 0.0 and _swapping <= 0.0


func _work(delta: float) -> void:
	_swapping = maxf(_swapping - delta, 0.0)
	if _judge >= 0.0:
		_judge += delta
		var fits := signs[opened[0]] == signs[opened[1]]
		if _judge >= (0.35 if fits else LOOK):
			_settle(fits)
	else:
		for kind in 2:
			_age[kind] += delta
			if opened[kind] >= 0 and _age[kind] > STAY:
				opened[kind] = -1
	_animate(delta)


func _after(delta: float) -> void:
	_animate(delta)


func _settle(fits: bool) -> void:
	var pair := opened.duplicate()
	opened = [-1, -1]
	_judge = -1.0
	if not fits:
		Sfx.play("falsch", -8.0)
		return
	for number: int in pair:
		done[number] = true
		Efx.burst(self, "stern", lids[number].global_position + Vector3.UP * 0.5, 0.7)
	_progress()
	if not false in done:
		solve()
	elif signs[pair[0]] == MOUSE:
		_mischief()
	else:
		Sfx.play("stern")


## Die Maus erschrickt und vertauscht vor aller Augen zwei Deckel.
func _mischief() -> void:
	Sfx.play("piep")
	var free := range(10).filter(func(i: int) -> bool: return not done[i])
	var a: int = free[_random.randi() % free.size()]
	var others := free.filter(func(i: int) -> bool: return signs[i] != signs[a])
	if others.is_empty():
		return
	var b: int = others[_random.randi() % others.size()]
	_swapping = SWAP
	Sfx.play("rollen", -3.0)
	var from := lids[a].position
	var to := lids[b].position
	var move := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	move.tween_method(func(t: float) -> void:
		var side := (to - from).cross(Vector3.UP).normalized() * sin(t * PI) * 0.9
		lids[a].position = from.lerp(to, t) + side
		lids[b].position = to.lerp(from, t) - side, 0.0, 1.0, SWAP * 0.95).set_trans(Tween.TRANS_SINE)


func _animate(delta: float) -> void:
	for i in 10:
		var up := done[i] or i in opened
		_lift[i] = move_toward(_lift[i], 1.0 if up else 0.0, delta * 4.0)
		var part := smoothstep(0.0, 1.0, _lift[i])
		_covers[i].position = Vector3(0, part * 0.75, -part * 0.75)
		_covers[i].rotation.x = -part * 1.1
		_covers[i].visible = not done[i] or _lift[i] < 1.0
		_dishes[i].visible = _lift[i] > 0.05
	for i in 5:
		var found := range(10).any(func(n: int) -> bool: return done[n] and signs[n] == i) or solved
		_lamps[i].emission_energy_multiplier = 1.6 if found else 0.05
		_lamps[i].albedo_color = COLORS[i] if found else Color("582f26")
