class_name GoldButton
extends Node3D
## Goldknopf, der den Riesen vom Mantel gefallen ist. Liegt nur dort, wo man eigentlich nichts zu suchen hat.

signal collected

const REACH := 0.95
const HEIGHT := 0.6

var taken := false
var _model: Node3D
var _age := randf() * TAU


func _ready() -> void:
	add_to_group("gold_buttons")
	_model = Node3D.new()
	_model.position.y = HEIGHT
	add_child(_model)
	var gold := Stoff.paint(Color("ffc22e"), "metall", 0.5, 0.35, 0.85)
	gold.set_shader_parameter("glow", 0.35)
	var dark := Shapes.paint(Color("4a2408"), 0.8)
	var disc := Shapes.add(_model, Shapes.tube(0.32, 0.32, 0.07), gold)
	disc.rotation.x = PI / 2.0
	Shapes.add(_model, Shapes.ring(0.27, 0.37), gold).rotation.x = PI / 2.0
	for i in 4:
		var hole := Shapes.add(_model, Shapes.tube(0.045, 0.045, 0.09), dark, Vector3(0.09 if i % 2 else -0.09, 0.09 if i < 2 else -0.09, 0))
		hole.rotation.x = PI / 2.0
	for part: MeshInstance3D in _model.get_children():
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Sparkle.steady(_model, Vector3.ZERO, {"mask": "glitzer", "color": Color(2.0, 1.5, 0.5, 0.9), "amount": 3, "life": 1.8, "size": 0.4, "area": Vector3.ONE * 0.3, "fade_in": 0.4, "add": true})


func _process(delta: float) -> void:
	_age += delta
	_model.rotation.y = _age * 2.6
	_model.position.y = HEIGHT + sin(_age * 2.0) * 0.07


func _physics_process(_delta: float) -> void:
	if taken or not is_visible_in_tree():
		return
	for p: Player in get_tree().get_nodes_in_group("players"):
		if not p.fallen and p.can_act and p.global_position.distance_to(global_position) <= REACH:
			take()
			return


func take() -> void:
	hide_away()
	Sfx.play("zaehlen")
	Sfx.play("stern", -8.0)
	Efx.burst(get_parent(), "stern", global_position + Vector3.UP * 0.2, 1.3)
	collected.emit()


## Schon beim letzten Mal gefunden.
func hide_away() -> void:
	taken = true
	visible = false
