class_name Nook
extends Riddle
## Ein Rätsel im Vorratsschrank. Ohne eigene Tür, dafür mit einem Fundstück für die Kuckucksuhr.
## Alle drei liegen offen da, die Reihenfolge ist egal. Hinweise gibt es nur für das, wovor man gerade steht.

const SLOW_TIMES := [40.0, 80.0, 125.0]

## Mitte des Platzes, an dem man arbeitet, vom Ursprung aus.
var middle := Vector3.ZERO
var reach := 4.6


func _ready() -> void:
	super()
	remove_from_group("riddles")


func times() -> Array:
	return SLOW_TIMES


func is_near(p: Player) -> bool:
	return distance(p) < reach


func distance(p: Player) -> float:
	var way := p.global_position - global_position - middle
	return Vector2(way.x, way.z).length()


func _counts() -> bool:
	return _players().any(is_near)


func _has_door() -> bool:
	return false


## Hier taucht das Fundstück auf.
func prize_spot() -> Vector3:
	return global_position + middle + Vector3.UP


func solve() -> void:
	if solved:
		return
	solved = true
	Sfx.play("raetsel")
	Efx.burst(self, "stern", prize_spot(), 1.4)
	solved_now.emit()
