class_name KeyLock
extends Riddle
## Verkettete Tür. Sie geht erst auf, wenn jeder Schlüssel mit dem richtigen Zeichen da ist.

const REACH_OF_LOCK := 2.6
const RATTLE_PAUSE := 2.5
## Findet ihn wirklich niemand, kommt er von selbst.
const MERCY := 110.0

@export var forms: Array[int] = [0]

var _sockets: Array[Node3D] = []
var _filled: Array[int] = []
var _quiet := 0.0
var _chain: MultiMeshInstance3D
var _fall: Tween


## Das Schloss, in das dieser Schlüssel gehört. null: Er gehört zu einer Truhe.
static func wanting(key: LostKey) -> KeyLock:
	for riddle: Node in key.get_tree().get_nodes_in_group("riddles"):
		if riddle is KeyLock and riddle.owner == key.owner and key.form in riddle.forms:
			return riddle
	return null


func keys() -> Array:
	return get_tree().get_nodes_in_group("keys").filter(func(k: LostKey) -> bool: return k.owner == owner and k.form in forms)


func missing() -> Array:
	return keys().filter(func(k: LostKey) -> bool: return not k.form in _filled and not k.used)


func _build() -> void:
	for i in forms.size():
		_sockets.append(LostKey.plate(front, forms[i], Vector3((i - (forms.size() - 1) / 2.0) * 2.6, 0.05, 0.1)))
	_build_chain()


## Zwei Ketten über Kreuz, ein einziges Netz.
func _build_chain() -> void:
	const LINKS := 26
	_chain = MultiMeshInstance3D.new()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Shapes.ring(0.11, 0.19)
	many.instance_count = LINKS * 2
	for line in 2:
		var from := Vector3(-6.4, 1.1 if line == 0 else -1.1, 0.04)
		var to := Vector3(6.4, -from.y, 0.04)
		var turn := Basis(Vector3.BACK, (to - from).angle_to(Vector3.RIGHT) * (-1.0 if line == 0 else 1.0))
		for i in LINKS:
			var link := turn * Basis(Vector3.RIGHT, PI / 2.0 if i % 2 == 0 else 0.35) * Basis.from_scale(Vector3(1.75, 1.0, 1.0))
			many.set_instance_transform(line * LINKS + i, Transform3D(link, from.lerp(to, (i + 0.5) / LINKS)))
	_chain.multimesh = many
	_chain.material_override = Stoff.paint(Color("9aa7b0"), "metall", 0.6, 0.5, 0.7)
	front.add_child(_chain)


func _restart() -> void:
	_filled.clear()
	waiting = 0.0
	_told = 0
	if _fall != null:
		_fall.kill()
	_chain.show()
	_chain.position = Vector3.ZERO


func _work(delta: float) -> void:
	_quiet -= delta
	var key := LostKey.brought_to(self, 7.0)
	if key == null:
		if waiting > MERCY:
			waiting = HINT_TIMES[2]
			for lost: LostKey in missing():
				if lost.is_lying():
					lost.come()
		return
	var way := key.carrier.global_position - global_position
	if way.z < 0.0 or way.z > REACH_OF_LOCK or absf(way.y) > 2.0:
		return
	var number := forms.find(key.form)
	if number < 0 or key.form in _filled:
		if _quiet <= 0.0:
			_quiet = RATTLE_PAUSE
			Sfx.play("falsch", -8.0)
			_rattle()
			key.carrier.figure.call_out("Passt nicht!")
		return
	_filled.append(key.form)
	key.fly_into(_sockets[number], _on_turned)


func _on_turned() -> void:
	Sparkle.burst(self, front.global_position + Vector3.BACK * 0.5, {"mask": "glitzer", "color": Color(2.0, 1.7, 1.0), "amount": 24, "life": 0.8, "size": 0.5, "speed": 3.5, "spread": 80.0, "gravity": -4.0, "add": true})
	if _filled.size() < forms.size():
		Sfx.play("schalter")
		_rattle()
		return
	Sfx.play("tor")
	solve()


func solve() -> void:
	if not solved:
		_fall = create_tween()
		_fall.tween_property(_chain, "position:y", -2.4, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_fall.tween_callback(_chain.hide)
	super()


func _rattle() -> void:
	var shake := create_tween()
	for i in 4:
		shake.tween_property(_chain, "position:x", 0.09 if i % 2 == 0 else -0.09, 0.04)
	shake.tween_property(_chain, "position:x", 0.0, 0.05)


## Solange jemand den fehlenden Schlüssel bringt, braucht es keine Hinweise.
func _counts() -> bool:
	return super() and missing().any(func(k: LostKey) -> bool: return k.carrier == null)


func goal() -> Array:
	var lost := missing()
	if not lost.is_empty() and lost.all(func(k: LostKey) -> bool: return k.carrier != null):
		return _both("Der Schlüssel passt! Bringt ihn ans Schloss.")
	if forms.size() > 1:
		return _both("Zwei Schlösser, zwei Schlüssel. Einer allein hat nicht genug Hände." if _filled.is_empty() else "Ein Schloss ist noch zu. Es fehlt der Schlüssel mit %s." % _names())
	return _both("Verschlossen. Hier passt nur ein Schlüssel mit %s." % _names())


func hints() -> Array:
	var lost := missing()
	if lost.is_empty():
		lost = keys()
	var spots := PackedStringArray()
	for key: LostKey in lost:
		spots.append("Der Schlüssel mit %s liegt %s." % [LostKey.NAMES[key.form], key.where if not key.found else "da, wo ihr ihn zuletzt hattet"])
	return [_both("Der Schlüssel mit %s liegt abseits vom Weg herum. Geht zurück und schaut euch um." % _names()),
		_both("Ruft mit {ruf}: Ist ein Schlüssel in der Nähe, klimpert er."),
		_both(" ".join(spots))]


func _names() -> String:
	var names := PackedStringArray()
	for number: int in forms:
		if not number in _filled:
			names.append(LostKey.NAMES[number])
	return " und ".join(names)


func _both(text: String) -> Array:
	return [text, text]
