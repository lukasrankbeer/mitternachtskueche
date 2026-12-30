class_name Frostbart
extends Node3D
## Der Boss im Kühlschrank: ein grantiges altes Gefrierfach mit Bart aus Eiszapfen. Er gleitet neben dem Weg mit.

enum Mood { ANGRY, WARNING, SLEEPING }

const WARN_TIME := 0.8
const BODY := Vector3(6.0, 4.8, 3.2)
const TURN := 0.95

var mood := Mood.ANGRY
var interval := 3.6
var active := false
## Wohin er wirft: gibt eine Liste von Punkten auf dem Boden zurück.
var aim: Callable
var floes: Array[Floe] = []
## Hier auf der Schiene steht er als Nächstes.
var goal := Vector3.ZERO
## 0: voller Bart, 1: aufgetaut.
var thaw := 0.0
var _wait := 0.0
var _model: Node3D
var _mouth: Node3D
var _beard: Array[Node3D] = []
var _awake: Array[Node3D] = []
var _asleep: Array[Node3D] = []
var _throat: StandardMaterial3D
var _light: OmniLight3D
var _cheeks: StandardMaterial3D
var _jolt := 0.0


func _ready() -> void:
	_build()


func _physics_process(delta: float) -> void:
	position = position.lerp(goal, 1.0 - exp(-2.5 * delta))
	if mood == Mood.SLEEPING or not active:
		return
	_wait += delta
	if mood == Mood.ANGRY and _wait >= interval - WARN_TIME:
		mood = Mood.WARNING
		Sfx.play("frostbart_holt_luft", -5.0)
	elif mood == Mood.WARNING and _wait >= interval:
		mood = Mood.ANGRY
		_wait = 0.0
		_throw()


func stand_at(place: Vector3) -> void:
	position = place
	goal = place
	mood = Mood.ANGRY
	_wait = 0.0


## Etwas hat ihm wehgetan.
func ouch() -> void:
	_jolt = 1.0
	_wait = -1.5
	mood = Mood.ANGRY
	Sfx.play("frostbart_brummt")
	SharedCamera.shake(self, 0.6)
	Efx.burst(self, "schneeplatz", mouth(), 2.0)


func fall_asleep() -> void:
	if mood == Mood.SLEEPING:
		return
	mood = Mood.SLEEPING
	thaw = 1.0
	Sfx.play("frostbart_gaehnt")
	Efx.steady(self, "zzz", Vector3(0, 6.4, 1.0), 1.6)


func mouth() -> Vector3:
	return to_global(Vector3(0, 2.4, BODY.z / 2.0 + 0.3))


func _throw() -> void:
	Sfx.play("frostbart_wirft", -3.0)
	Efx.burst(self, "schneeplatz", mouth(), 0.8)
	for point: Vector3 in aim.call() if aim.is_valid() else []:
		var ball := Snowball.new()
		ball.from = mouth()
		ball.floes = floes
		ball.position = point
		get_parent().add_child(ball)


func _process(delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	var warning := mood == Mood.WARNING
	var asleep := mood == Mood.SLEEPING
	_jolt = move_toward(_jolt, 0.0, delta * 1.2)
	_model.position.x = sin(time * 55.0) * (0.05 if warning else 0.0) + sin(time * 40.0) * _jolt * 0.25
	_model.scale = Vector3(1.0, 1.0 + sin(time * (1.2 if asleep else 2.6)) * 0.015, 1.0)
	_mouth.scale.y = move_toward(_mouth.scale.y, 1.0 if warning or _jolt > 0.2 else 0.12 if asleep else 0.4, delta * 4.0)
	_throat.emission_energy_multiplier = 1.8 if warning else 0.5
	_light.light_energy = 3.0 if warning else 0.8
	_light.light_color = Palette.COLD.lerp(Color("ffb27a"), thaw)
	_cheeks.albedo_color.a = thaw * 0.85
	for i in _beard.size():
		_beard[i].scale.y = lerpf(_beard[i].scale.y, 1.0 - thaw * 0.8, 1.0 - exp(-2.0 * delta))
	for part in _awake:
		part.visible = not asleep
	for part in _asleep:
		part.visible = asleep


func _build() -> void:
	_model = Node3D.new()
	add_child(_model)
	var skin := Stoff.paint(Color("8fb4de"), "keramik", 3.0, 1.1)
	var frost := Stoff.paint(Color("e4f1ff"), "zucker", 1.6, 1.2)
	var dark := Shapes.paint(Palette.FACE)
	var ice := Shapes.paint(Color(0.72, 0.92, 1.0, 0.82), 0.05, 0.35)
	var front := BODY.z / 2.0
	Shapes.add(_model, Figure._rounded_box(BODY, 0.6), skin, Vector3(0, 0.3 + BODY.y / 2.0, 0))
	# Schneehaube und Augenbrauen aus Reif
	for i in 7:
		var lump := Shapes.add(_model, Shapes.ball(0.75 - absf(i - 3.0) * 0.07), frost, Vector3((i - 3.0) * 0.85, 0.3 + BODY.y + 0.05, 0.1 * sin(i * 2.0)))
		lump.scale.y = 0.6
	for side: float in [-1.0, 1.0]:
		var eye := Shapes.add(_model, Shapes.ball(0.52), Shapes.paint(Palette.MOON, 0.4, 0.35), Vector3(side * 1.25, 3.75, front))
		eye.scale.z = 0.35
		var pupil := Shapes.add(_model, Shapes.ball(0.23), dark, Vector3(side * 1.15, 3.65, front + 0.16))
		pupil.scale.z = 0.4
		_awake.append(pupil)
		var brow := Shapes.add(_model, Figure._rounded_box(Vector3(1.35, 0.42, 0.4), 0.15), frost, Vector3(side * 1.25, 4.42, front + 0.2))
		brow.rotation.z = side * 0.32
		_awake.append(brow)
		var lid := Shapes.add(_model, Shapes.ball(0.57), skin, Vector3(side * 1.25, 3.8, front))
		lid.scale.z = 0.42
		_asleep.append(lid)
		_asleep.append(Shapes.add(_model, Shapes.box(Vector3(0.9, 0.1, 0.12)), dark, Vector3(side * 1.25, 3.6, front + 0.24)))
	_cheeks = Shapes.paint(Color(1.0, 0.5, 0.55, 0.0), 0.8)
	_cheeks.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for side: float in [-1.0, 1.0]:
		var cheek := Shapes.add(_model, Shapes.tube(0.42, 0.42, 0.04), _cheeks, Vector3(side * 2.15, 2.95, front + 0.03))
		cheek.rotation.x = PI / 2.0
	_mouth = Node3D.new()
	_mouth.position = Vector3(0, 2.45, front)
	_mouth.scale.y = 0.4
	_model.add_child(_mouth)
	Shapes.add(_mouth, Figure._rounded_box(Vector3(2.4, 1.5, 0.3), 0.14), dark)
	_throat = Shapes.paint(Color("63c8ff"), 0.4, 0.5)
	Shapes.add(_mouth, Figure._rounded_box(Vector3(1.8, 0.95, 0.3), 0.14), _throat, Vector3(0, -0.05, 0.04))
	# Bart aus Eiszapfen, in der Mitte am längsten
	for i in 13:
		var place := (i - 6.0) / 6.0
		var long := lerpf(2.0, 0.8, absf(place)) + 0.25 * sin(i * 2.7)
		var hair := Node3D.new()
		hair.position = Vector3(place * 2.3, 1.75 + 0.25 * place * place, front + 0.15 + 0.12 * (i % 2))
		_model.add_child(hair)
		Shapes.add(hair, Shapes.tube(0.21, 0.0, long), ice, Vector3(0, -long / 2.0, 0))
		_beard.append(hair)
	for side: float in [-1.0, 1.0]:
		var curl := Shapes.add(_model, Figure._rounded_box(Vector3(1.5, 0.42, 0.42), 0.18), frost, Vector3(side * 0.72, 3.2, front + 0.25))
		curl.rotation.z = side * -0.3
	# Griff an der Seite, wie bei jedem Gefrierfach
	Shapes.add(_model, Figure._rounded_box(Vector3(0.3, 2.2, 0.35), 0.12), Stoff.paint(Color("a4b7c2"), "metall", 1.0, 0.7, 0.6), Vector3(BODY.x / 2.0 - 0.35, 2.4, front + 0.3))
	_light = OmniLight3D.new()
	_light.omni_range = 10.0
	_light.position = Vector3(0, 3.0, 4.0)
	add_child(_light)
