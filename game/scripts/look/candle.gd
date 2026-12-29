class_name Candle
extends Node3D
## Kerze auf der Mauer. Brennt nur in Sichtweite, das spart Leistung.

const SIGHT := 30.0

var tall := 0.7
var _flame: Node3D
var _light := OmniLight3D.new()
var _burns := false


func _ready() -> void:
	Shapes.add(self, Shapes.tube(0.42, 0.34, 0.1), Stoff.paint(Color("d8a95a"), "metall", 1.0, 0.6, 0.6), Vector3.UP * 0.05)
	Shapes.add(self, Shapes.tube(0.17, 0.19, tall), Stoff.paint(Color("cfc0a8"), "keramik", 1.0, 0.8), Vector3.UP * (tall / 2.0 + 0.08))
	_flame = Efx.make(self, "kerze", Vector3.UP * (tall + 0.05), 1.25)
	_light.position = Vector3(0.75, tall + 0.75, 0.2)
	_light.light_color = Color("ffa050")
	_light.omni_range = 5.0
	add_child(_light)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var near := camera != null and camera.global_position.distance_to(global_position) < SIGHT
	var time := Time.get_ticks_msec() / 1000.0 + position.z
	_light.light_energy = 1.0 + 0.2 * sin(time * 9.0) + 0.15 * sin(time * 23.0)
	if near == _burns:
		return
	_burns = near
	_light.visible = near
	if _flame != null:
		_flame.call("play" if near else "stop")
