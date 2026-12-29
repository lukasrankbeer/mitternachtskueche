class_name Moth
extends Node3D
## Nachtfalter, den Funkes Licht anzieht. Reiner Schmuck.

var _wings: Array[Node3D] = []
var _seed := randf() * 100.0


func _ready() -> void:
	top_level = true
	var paint := Dressing._cutout("blatt", Color(1.0, 0.85, 0.7, 0.9))
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		add_child(wing)
		var sheet := Shapes.add(wing, Dressing._quad(0.16), paint, Vector3(side * 0.07, 0, 0))
		sheet.rotation = Vector3(-PI / 2.0, side * PI / 2.0, 0)
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_wings.append(wing)


func _process(delta: float) -> void:
	var home := get_parent() as Node3D
	var t := Time.get_ticks_msec() / 1000.0 + _seed
	var goal := home.global_position + Vector3(sin(t * 1.9) * 0.9 + sin(t * 4.3) * 0.25, 1.5 + sin(t * 2.7) * 0.35, cos(t * 1.6) * 0.8)
	var way := goal - global_position
	global_position = goal if way.length() > 12.0 else global_position + way * (1.0 - exp(-2.2 * delta))
	if Vector2(way.x, way.z).length() > 0.05:
		rotation.y = atan2(-way.x, -way.z)
	for i in 2:
		_wings[i].rotation.z = (sin(t * 38.0) * 0.8 + 0.3) * (1.0 if i == 0 else -1.0)
