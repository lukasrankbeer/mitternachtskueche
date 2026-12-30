class_name TonePlate
extends Node3D
## Klangplatte: tönt, wenn jemand darauftritt.

const TONES := ["c23b2a", "e8813a", "ffc93c", "5fae6e", "4b8fc8"]

@export var tone := 1
@export var area := Vector3(1.1, 0.18, 2.4)
var is_down := false
var _bar: MeshInstance3D
var _paint: ShaderMaterial
var _light := 0.0


func _ready() -> void:
	_paint = Stoff.paint(Color(TONES[(tone - 1) % 5]), "metall", 1.0, 0.7, 0.3)
	_bar = Shapes.add(self, Shapes.round_box(area, 0.07), _paint, Vector3(0, area.y / 2.0, 0))
	for z: float in [-1.0, 1.0]:
		Shapes.add(_bar, Shapes.ball(0.07), Stoff.paint(Color("d8e2e8"), "metall", 0.5, 0.5, 0.8), Vector3(0, area.y / 2.0, z * (area.z / 2.0 - 0.22)))


func _physics_process(delta: float) -> void:
	var stood := get_tree().get_nodes_in_group("players").any(func(p: Player) -> bool:
		var at := to_local(p.global_position)
		return not p.fallen and absf(at.x) < area.x / 2.0 and absf(at.z) < area.z / 2.0 and at.y > -0.2 and at.y < 0.35)
	if stood and not is_down:
		Sfx.tune("ton%d" % tone, -3.0)
		_light = 1.0
		Efx.burst(self, "noten", global_position + Vector3.UP * 0.5, 0.6)
	is_down = stood
	_light = move_toward(_light, 0.25 if stood else 0.0, 1.6 * delta)
	_paint.set_shader_parameter("glow", _light * 0.9)
	_bar.position.y = move_toward(_bar.position.y, area.y / 2.0 - (0.08 if stood else 0.0), delta)
