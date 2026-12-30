class_name Riddle
extends Node3D
## Grundlage der Rätselräume. Der Ursprung liegt am Boden unter der Tür, der Raum reicht length Meter nach +z.
## Zuerst steht nur da, worum es geht. Kommen beide nicht weiter, folgen nach und nach drei Hinweise.

signal solved_now

const HINT_TIMES := [22.0, 45.0, 70.0]
const HURRY_TIMES := [6.0, 11.0, 16.0]
## So kurz hintereinander zählen Hitze und Kälte als gemeinsam.
const TOGETHER := 1.6
const DOOR := Vector3(14, 3, 0.5)
## Daneben liegt vielleicht schon ein anderer Teil des Abschnitts.
const REACH := 8.0
## So weit hinter der Tür wird durchsichtig, was davor steht.
const BEHIND := 8.0
const SEE_THROUGH := 0.78
const H := Reaction.Power.HEAT
const C := Reaction.Power.COLD

@export var length := 11.0
## Auf der Flucht kommen die Hinweise schneller.
@export var hurry := false

var solved := false
## Zeit, seit der beide hier ohne Fortschritt sind.
var waiting := 0.0
var door: Door
## Vorderseite der Tür, Mitte. Hier hängen Anzeigen.
var front: Node3D
var _told := 0
var _random := RandomNumberGenerator.new()
var _clock := 0.0
## Wie durchsichtig alles hier gerade ist und was dazu gehört.
var _veil := 0.0
var _veiled: Array[Node] = []


func _ready() -> void:
	add_to_group("riddles")
	add_to_group("resettable")
	_random.randomize()
	if _has_door():
		door = Door.new()
		door.size = DOOR
		door.color = Color(0.494, 0.282, 0.224)
		door.pattern = 0
		door.position = Vector3(0, DOOR.y, 0)
		add_child(door)
		# Mit Popcorn fliegt man sonst über die Tür.
		var above := Block.make(Vector3(DOOR.x, 20, DOOR.z), Vector3(0, DOOR.y + 20.0, 0))
		above.invisible = true
		add_child(above)
		front = Node3D.new()
		front.position = Vector3(0, -DOOR.y / 2.0, DOOR.z / 2.0)
		door.add_child(front)
	_build()
	_restart()


func _physics_process(delta: float) -> void:
	if solved:
		_after(delta)
		return
	_clock += delta
	if _counts():
		waiting += delta
		if stage() > _told:
			_told = stage()
			Sfx.play("hinweis", -4.0)
	_work(delta)


## Ist das Rätsel gelöst und steht jemand gleich dahinter, verdecken Tafel und Uhr ihn nicht mehr.
func _process(delta: float) -> void:
	var behind := solved and _has_door() and _players().any(func(p: Player) -> bool:
		var at := p.global_position - global_position
		return at.z < 0.4 and at.z > -BEHIND and absf(at.x) < REACH and absf(at.y) < 3.0)
	var now := move_toward(_veil, SEE_THROUGH if behind else 0.0, 2.5 * delta)
	if is_equal_approx(now, _veil):
		return
	if _veil == 0.0:
		_veiled = find_children("*", "GeometryInstance3D", true, false)
	_veil = now
	for part: Variant in _veiled:
		if is_instance_valid(part):
			(part as GeometryInstance3D).transparency = _veil


func reset() -> void:
	solved = false
	if door != null:
		door.close()
	_restart()


## 0: nur das Ziel. 1 bis 3: so viele Hinweise sind schon gefallen.
func stage() -> int:
	return times().filter(func(t: float) -> bool: return waiting >= t).size()


## Wann die drei Hinweise fallen.
func times() -> Array:
	return HURRY_TIMES if hurry else HINT_TIMES


## Läuft die Zeit bis zum nächsten Hinweis?
func _counts() -> bool:
	return _players().all(_is_inside)


## Ruft what erst auf, wenn Hitze und Kälte kurz hintereinander auf dasselbe Ding wirken.
func together(part: RiddlePart, what: Callable) -> void:
	var last := {H: -9.0, C: -9.0}
	part.hit.connect(func(power: Reaction.Power) -> void:
		if solved:
			return
		last[power] = _clock
		Sparkle.ring(self, part.global_position + Vector3.UP * 0.1, Palette.HEAT if power == H else Palette.COLD, 2.0)
		if absf(last[H] - last[C]) <= TOGETHER:
			last[H] = -9.0
			last[C] = -9.0
			what.call())


func solve() -> void:
	if solved:
		return
	solved = true
	if door != null:
		door.open()
	Sfx.play("raetsel")
	SharedCamera.shake(self, 0.25)
	for x: float in [-4.0, 0.0, 4.0]:
		Efx.burst(self, "stern", global_position + Vector3(x, 1.4, 0.6), 1.3)
	solved_now.emit()


func tip(p: Player) -> String:
	var now := stage()
	var text: String = goal()[p.kind] if now == 0 else hints()[now - 1][p.kind]
	text = text.replace("{kraft}", p.input.key_name(&"power")).replace("{ruf}", p.input.key_name(&"call"))
	return text if now == 0 else "Hinweis %d von 3:  %s" % [now, text]


static func tip_for(p: Player, partner: Player) -> String:
	for riddle: Riddle in p.get_tree().get_nodes_in_group("riddles"):
		if not riddle.solved and riddle._is_inside(p) and riddle._is_inside(partner):
			return riddle.tip(p)
	return ""


## Was die Kamera zeigen soll, solange beide in einem ungelösten Rätselraum stehen.
static func points_to_show(from: Node) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for riddle: Riddle in from.get_tree().get_nodes_in_group("riddles"):
		if not riddle.solved and riddle._players().size() == 2 and riddle._players().all(riddle._is_inside):
			for point: Vector3 in riddle._sights():
				found.append(riddle.global_position + point)
	return found


func _sights() -> Array[Vector3]:
	return [Vector3(-5.6, DOOR.y, 0), Vector3(5.6, DOOR.y, 0), Vector3(-5.8, 0, 4.5), Vector3(5.8, 0, 4.5)]


## Worum es geht, je Figur. Verrät noch nichts.
func goal() -> Array:
	return ["", ""]


## Drei Paare, immer deutlicher. Das letzte sagt die Lösung.
func hints() -> Array:
	return [["", ""], ["", ""], ["", ""]]


func _has_door() -> bool:
	return true


func _build() -> void:
	pass


func _restart() -> void:
	pass


func _work(_delta: float) -> void:
	pass


func _after(_delta: float) -> void:
	pass


## Ein Schritt in die richtige Richtung: Der nächste Hinweis kann warten.
func _progress() -> void:
	waiting = maxf(waiting - 6.0, 0.0 if stage() == 0 else times()[stage() - 1])


func _is_inside(p: Player) -> bool:
	var at := p.global_position - global_position
	return at.z > -1.0 and at.z < length and absf(at.y) < 3.0 and absf(at.x) < REACH


func _players() -> Array[Node]:
	return get_tree().get_nodes_in_group("players") if is_inside_tree() else []


static func picture(parent: Node3D, title: String, at: Vector3, size: float, color: Color) -> Sprite3D:
	var sprite := Sprite3D.new()
	redraw(sprite, title, size)
	sprite.modulate = color
	sprite.position = at
	parent.add_child(sprite)
	return sprite


static func redraw(sprite: Sprite3D, title: String, size: float) -> void:
	sprite.texture = load("res://effects/Texture/%s.png" % title)
	sprite.pixel_size = size / maxf(sprite.texture.get_width(), sprite.texture.get_height())


static func sign_text(parent: Node3D, text: String, at: Vector3, height: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 96
	label.outline_size = 24
	label.pixel_size = height / 96.0
	label.modulate = color
	label.outline_modulate = Palette.NIGHT
	label.position = at
	parent.add_child(label)
	return label
