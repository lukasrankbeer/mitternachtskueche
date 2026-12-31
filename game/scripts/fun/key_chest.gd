class_name KeyChest
extends Node3D
## Schatztruhe abseits vom Weg. Wer ihren Schlüssel findet und herträgt, bekommt Sternenstaub. Niemand muss.

signal opened

const REACH := 2.3

@export var form := LostKey.Form.MOND

var is_open := false
var _lid: Node3D
var _socket: Node3D
var _treasure: Node3D
var _quiet := 0.0
var _swing: Tween


func _ready() -> void:
	add_to_group("resettable")
	var wood := Stoff.paint(Color("8a4f2a"), "holz", 1.2)
	var brass := Stoff.paint(Color("d8a95a"), "metall", 1.0, 0.6, 0.6)
	Shapes.add(self, Shapes.round_box(Vector3(2.0, 0.9, 1.3), 0.08), wood, Vector3(0, 0.45, 0))
	_lid = Node3D.new()
	_lid.position = Vector3(0, 0.9, -0.62)
	add_child(_lid)
	var top := Shapes.add(_lid, Shapes.tube(0.66, 0.66, 1.98), wood, Vector3(0, 0, 0.62))
	top.rotation.z = PI / 2.0
	top.scale.x = 0.75
	for x: float in [-0.8, 0.8]:
		Shapes.add(self, Shapes.round_box(Vector3(0.18, 0.94, 1.36), 0.04), brass, Vector3(x, 0.46, 0))
		var band := Shapes.add(_lid, Shapes.tube(0.69, 0.69, 0.18), brass, Vector3(x, 0, 0.62))
		band.rotation.z = PI / 2.0
		band.scale.x = 0.75
	_socket = LostKey.plate(self, form, Vector3(0, 0.72, 0.66), 0.52)
	_treasure = Node3D.new()
	_treasure.position = Vector3(0, 0.9, 0)
	add_child(_treasure)
	var gold := Shapes.paint(Color("ffc93a"), 0.3, 0.8)
	for i in 9:
		Shapes.add(_treasure, Shapes.tube(0.2, 0.2, 0.06), gold, Vector3((i % 3 - 1) * 0.5, 0.04 + (i % 2) * 0.05, (i / 3 - 1) * 0.3)).rotation = Vector3(i * 0.3 - 1.0, 0, i * 0.5)
	_treasure.hide()
	Stoff.outline(self, Color("2a120a"), 3.0)
	var body := StaticBody3D.new()
	body.collision_layer = Block.WORLD_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(2.0, 1.35, 1.3)
	shape.position.y = 0.67
	body.add_child(shape)
	add_child(body)


func reset() -> void:
	if _swing != null:
		_swing.kill()
	is_open = false
	_lid.rotation.x = 0.0
	_treasure.hide()


func _physics_process(delta: float) -> void:
	_quiet -= delta
	if is_open:
		return
	var key := LostKey.brought_to(self, REACH)
	if key == null:
		return
	if key.form == form:
		is_open = true
		key.fly_into(_socket, _spring_open)
	elif _quiet <= 0.0:
		_quiet = 3.0
		Sfx.play("falsch", -10.0)
		key.carrier.figure.call_out("Passt nicht!")


func _spring_open() -> void:
	_treasure.show()
	_swing = create_tween()
	_swing.tween_property(_lid, "rotation:x", -1.9, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	Sfx.play("tor")
	Sfx.play("stufe", -4.0)
	Efx.burst(get_parent(), "stern", global_position + Vector3.UP * 1.2, 1.6)
	Efx.burst(get_parent(), "konfetti", global_position + Vector3.UP * 0.6, 1.0, 0.2)
	for p: Player in get_tree().get_nodes_in_group("players"):
		if p.global_position.distance_to(global_position) < 8.0:
			p.launch(0.8)
			p.figure.call_out("Schatz!")
	opened.emit()
