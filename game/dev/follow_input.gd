class_name FollowInput
extends PlayerInput
## Eingabe der Begleitung: die Tasten von Person 2. Ohne sie läuft die Figur von selbst, wohin way zeigt.

var way := Vector2.ZERO


func _init() -> void:
	_keys = _keys_of(2)


func move() -> Vector2:
	var own := super()
	return own if own != Vector2.ZERO else way


func is_steered() -> bool:
	return super.move() != Vector2.ZERO
