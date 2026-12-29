class_name Feder
extends RefCounted
## Gedämpfte Feder. Was an ihr hängt, holt Schwung, schießt etwas über das Ziel hinaus und pendelt aus.

const STEP := 1.0 / 120.0

var at := Vector3.ZERO
var speed := Vector3.ZERO
## Schwingungen je Sekunde.
var pace: float
## 1: kommt ohne Pendeln an. Darunter schwingt es nach.
var calm: float


func _init(per_second := 3.0, damping := 0.5, start := Vector3.ZERO) -> void:
	pace = per_second
	calm = damping
	at = start


## In kleinen Schritten, damit eine langsame Bildrate die Feder nicht aufschaukelt.
func follow(goal: Vector3, delta: float) -> Vector3:
	var stiff := pow(TAU * pace, 2.0)
	var brake := 2.0 * calm * TAU * pace
	var left := minf(delta, 0.1)
	while left > 0.0:
		var part := minf(left, STEP)
		speed += ((goal - at) * stiff - speed * brake) * part
		at += speed * part
		left -= part
	return at


func nudge(by: Vector3) -> void:
	speed += by
