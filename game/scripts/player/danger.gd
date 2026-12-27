class_name Danger
extends RefCounted
## Wie lange eine Figur schon in Gefahr ist und ob sie Hilfe braucht.

signal went_helpless
signal rescued

const LIMIT := 3.0

var exposure := 0.0
var helpless := false


func tick(delta: float, in_danger: bool) -> void:
	if helpless:
		return
	exposure = clampf(exposure + (delta if in_danger else -delta), 0.0, LIMIT)
	if exposure >= LIMIT:
		helpless = true
		went_helpless.emit()


func rescue() -> void:
	exposure = 0.0
	if helpless:
		helpless = false
		rescued.emit()
