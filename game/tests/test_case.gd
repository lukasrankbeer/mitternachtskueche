class_name TestCase
extends Node
## Basis aller Tests. Der Läufer führt jede Methode test_* aus.

var checks := 0
var failures: PackedStringArray = []


func check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		failures.append(reason)


func check_eq(got: Variant, want: Variant, reason := "") -> void:
	check(got == want, "%s erwartet %s, bekommen %s" % [reason, want, got])


func check_near(got: float, want: float, tolerance: float, reason := "") -> void:
	check(absf(got - want) <= tolerance, "%s erwartet %s ±%s, bekommen %s" % [reason, want, tolerance, got])


## Wartet n Physikbilder (60 pro Sekunde).
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
