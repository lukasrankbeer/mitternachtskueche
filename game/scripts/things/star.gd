class_name Star
extends Node3D
## Sternenzucker zum Sammeln. Liegt abseits des Wegs und belohnt das Umsehen.

signal collected

const REACH := 1.0
const HEIGHT := 0.75

var taken := false
var _model: Node3D
var _age := randf() * TAU


func _ready() -> void:
	_model = Node3D.new()
	_model.position.y = HEIGHT
	add_child(_model)
	var candy := Stoff.paint(Color("ffc85a"), "zucker", 0.7, 0.8)
	candy.set_shader_parameter("glow", 0.8)
	# Kern mit Zacken wie ein Konpeito
	Shapes.add(_model, Shapes.ball(0.2), candy)
	for i in 5:
		var spike := Shapes.add(_model, Shapes.tube(0.02, 0.13, 0.26), candy, Vector3(sin(i * TAU / 5.0), cos(i * TAU / 5.0), 0) * 0.23)
		spike.rotation.z = -i * TAU / 5.0
	for part: MeshInstance3D in _model.get_children():
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Sparkle.steady(_model, Vector3.ZERO, {"mask": "glitzer", "color": Color(2.0, 1.6, 0.8, 0.9), "amount": 5, "life": 1.6, "size": 0.45, "area": Vector3.ONE * 0.3, "fade_in": 0.4, "add": true})
	var glow := Shapes.add(self, Dressing._quad(1.5), Dressing._cutout("punkt", Color(1.0, 0.8, 0.4, 0.35)), Vector3(0, 0.04, 0))
	glow.rotation.x = -PI / 2.0
	(glow.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func _process(delta: float) -> void:
	_age += delta
	_model.rotation.y = _age * 1.6
	_model.position.y = HEIGHT + sin(_age * 2.2) * 0.1


func _physics_process(_delta: float) -> void:
	if taken:
		return
	for p: Player in get_tree().get_nodes_in_group("players"):
		if not p.fallen and p.can_act and p.global_position.distance_to(global_position) <= REACH:
			take()
			return


func take() -> void:
	hide_away()
	Sfx.play("stern", -4.0)
	Sparkle.burst(get_parent(), global_position + Vector3.UP * HEIGHT, {"mask": "glitzer", "color": Color(2.4, 1.9, 0.9), "amount": 22, "life": 0.8, "size": 0.5, "speed": 3.6, "spread": 180.0, "drag": 3.0, "add": true})
	collected.emit()


## Schon beim letzten Mal gesammelt.
func hide_away() -> void:
	taken = true
	visible = false
