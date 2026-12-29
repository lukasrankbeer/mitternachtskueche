class_name PeaGoal
extends Node3D
## Ein Tor aus Streichhölzern. Wer eine Erbse hindurchkickt, hat es entdeckt.

const WIDE := 1.7

var crumbs: Crumbs
var goals := 0
var _before: Dictionary[RigidBody3D, float] = {}
var _label: Label3D


func _ready() -> void:
	var wood := Stoff.paint(Color("e2c08a"), "holz", 0.8)
	var head := Stoff.paint(Color("cf3a22"), "zucker", 0.5)
	for side: float in [-1.0, 1.0]:
		Shapes.add(self, Shapes.box(Vector3(0.1, 1.0, 0.1)), wood, Vector3(side * WIDE / 2.0, 0.5, 0))
		Shapes.add(self, Shapes.ball(0.1), head, Vector3(side * WIDE / 2.0, 1.04, 0))
	Shapes.add(self, Shapes.box(Vector3(WIDE, 0.08, 0.08)), wood, Vector3(0, 0.92, 0))
	var net := Shapes.add(self, Prop._curtain_mesh(Vector2(WIDE, 0.95)), Dressing._cutout("spinnennetz", Color(0.923, 0.957, 0.977, 0.5)), Vector3(0, 0.45, -0.45))
	net.rotation.x = 0.35
	_label = Label3D.new()
	_label.font_size = 110
	_label.outline_size = 30
	_label.pixel_size = 0.006
	_label.modulate = Color("ffe08a")
	_label.outline_modulate = Palette.NIGHT
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position.y = 1.7
	_label.visible = false
	add_child(_label)
	crumbs.add(position + Vector3(0.1, 0, 2.0), 0)


func _physics_process(_delta: float) -> void:
	for body in crumbs._bodies:
		var at := to_local(body.global_position)
		var was: float = _before.get(body, at.z)
		_before[body] = at.z
		if was > 0.0 and at.z <= 0.0 and absf(at.x) < WIDE / 2.0 and at.y > -0.2 and at.y < 0.95:
			_score(body)


func _score(body: RigidBody3D) -> void:
	goals += 1
	Sfx.play("tor")
	Efx.burst(self, "konfetti", global_position)
	_label.text = "Tor!" if goals == 1 else "Tor!  %d" % goals
	_label.visible = true
	var time := create_tween()
	time.tween_interval(1.6)
	time.tween_callback(func() -> void:
		_label.visible = false
		body.linear_velocity = Vector3.ZERO
		body.global_position = global_position + Vector3(0.1, 0.3, 2.0)
		_before.erase(body))
