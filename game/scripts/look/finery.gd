class_name Finery
extends Node3D
## Was eine Figur mit jeder Stufe dazubekommt: Flammenzungen oder Kristalle, kreisende Glut, Schild und Sternenring.

const SIZES := [1.0, 1.07, 1.14, 1.21, 1.28, 1.36]

var kind := Player.Kind.FUNKE
var level := 1
## Gemeinsames Material des Körpers, damit alles zusammen flackert oder glänzt.
var skin: Material
var _orbit := Node3D.new()
var _halo := Node3D.new()
var _shield: MeshInstance3D
var _sway: Array[Node3D] = []


static func make(of_kind: Player.Kind, at_level: int, body_skin: Material) -> Finery:
	var finery := Finery.new()
	finery.kind = of_kind
	finery.level = at_level
	finery.skin = body_skin
	return finery


func size() -> float:
	return SIZES[level - 1]


func _ready() -> void:
	add_child(_orbit)
	add_child(_halo)
	if kind == Player.Kind.FUNKE:
		_burn()
	else:
		_freeze()
	if level >= 3:
		_build_orbit()
		_build_shield()
	if level >= 6:
		_build_halo()
	for part in find_children("*", "GeometryInstance3D", true, false):
		(part as GeometryInstance3D).layers = 2
		(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(_delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	_orbit.rotation.y = time * (2.2 if kind == Player.Kind.FUNKE else -1.5)
	_orbit.position.y = 0.42 + sin(time * 2.0) * 0.05
	_halo.basis = Basis(Vector3.RIGHT, -0.7) * Basis(Vector3.UP, time * 0.9)
	_halo.position.y = 1.42 + sin(time * 1.7) * 0.05
	for i in _sway.size():
		_sway[i].scale.y = 1.0 + sin(time * 7.0 + i * 1.9) * 0.14


func show_shield(ready_to_use: bool) -> void:
	if _shield != null:
		_shield.visible = ready_to_use


## Zungen links und rechts, später ein ganzer Kamm hinten.
func _burn() -> void:
	if level >= 2:
		for side: float in [-1.0, 1.0]:
			_tongue(Vector3(side * 0.3, 0.2, 0.05), 0.42, side * -0.5)
	if level >= 4:
		for i in 5:
			var part := i - 2.0
			_tongue(Vector3(part * 0.15, 0.42 - absf(part) * 0.05, 0.2), 0.62 - absf(part) * 0.07, part * -0.28)
	if level >= 5:
		var gold := Shapes.paint(Color("ffc93c"), 0.3, 0.7)
		var belt := Shapes.add(self, Shapes.ring(0.27, 0.34), gold, Vector3(0, 0.13, 0))
		belt.scale.y = 0.8
		Shapes.add(self, Shapes.ball(0.06), Shapes.paint(Color("fff1b8"), 0.1, 2.2), Vector3(0, 0.13, -0.36))


func _tongue(at: Vector3, tall: float, tilt: float) -> void:
	var pivot := Node3D.new()
	pivot.position = at
	pivot.rotation.z = tilt
	add_child(pivot)
	var flame := Figure._add(pivot, Figure._lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.11, 0.05), Vector2(0.15, 0.16), Vector2(0.11, 0.34), Vector2(0.05, 0.6), Vector2(0, 0.8)])), skin, Vector3.ZERO)
	flame.scale = Vector3.ONE * (tall / 0.8) * 1.25
	_sway.append(pivot)


## Splitter an den Schultern, später Zapfen auf dem Rücken und ein leuchtendes Herz.
func _freeze() -> void:
	var crystal := Shapes.paint(Color("a8ecff"), 0.08, 0.55)
	crystal.rim_enabled = true
	if level >= 2:
		for side: float in [-1.0, 1.0]:
			_spike(Vector3(side * 0.36, 0.52, 0.0), 0.34, side * -0.95, crystal)
			_spike(Vector3(side * 0.35, 0.66, 0.05), 0.26, side * -0.55, crystal)
	if level >= 4:
		for i in 5:
			var part := i - 2.0
			_spike(Vector3(part * 0.15, 0.7, 0.22), 0.56 - absf(part) * 0.09, part * -0.24, crystal)
	if level >= 5:
		var silver := Shapes.paint(Color("dff4ff"), 0.15, 0.4)
		for side: float in [-1.0, 1.0]:
			var plate := Shapes.add(self, Shapes.ball(0.2), silver, Vector3(side * 0.36, 0.6, 0))
			plate.scale = Vector3(0.8, 0.55, 1.1)
		var heart := Shapes.add(self, Shapes.tube(0.0, 0.065, 0.1), Shapes.paint(Color("e8fbff"), 0.05, 2.4), Vector3(0, 0.2, -0.32))
		heart.rotation.x = PI


func _spike(at: Vector3, tall: float, tilt: float, paint: Material) -> void:
	var mesh := Shapes.tube(0.0, tall * 0.24, tall)
	mesh.radial_segments = 5
	var spike := Shapes.add(self, mesh, paint, at + Vector3(0, tall / 2.0, 0).rotated(Vector3.BACK, tilt))
	spike.rotation.z = tilt


func _build_orbit() -> void:
	var hot := kind == Player.Kind.FUNKE
	var paint := Shapes.paint(Color("ff9a3c") if hot else Color("d6f6ff"), 0.2, 2.0 if hot else 1.0)
	var many := 3 + level - 3
	for i in many:
		var turn := i * TAU / many
		var at := Vector3(cos(turn), sin(turn * 2.0) * 0.12, sin(turn)) * 0.68
		if hot:
			Shapes.add(_orbit, Shapes.ball(0.055), paint, at)
		else:
			var mesh := Shapes.tube(0.0, 0.06, 0.1)
			mesh.radial_segments = 4
			Shapes.add(_orbit, mesh, paint, at)
			Shapes.add(_orbit, mesh, paint, at + Vector3.DOWN * 0.1).rotation.x = PI


func _build_shield() -> void:
	var paint := Shapes.paint(Color(1.0, 0.6, 0.25, 0.07) if kind == Player.Kind.FUNKE else Color(0.6, 0.92, 1.0, 0.09), 0.05, 0.25)
	paint.rim_enabled = true
	paint.rim = 1.0
	paint.cull_mode = BaseMaterial3D.CULL_BACK
	_shield = Shapes.add(self, Shapes.ball(0.72), paint, Vector3(0, 0.5, 0))


func _build_halo() -> void:
	var gold := Shapes.paint(Color("ffe08a") if kind == Player.Kind.FUNKE else Color("d6f6ff"), 0.2, 1.8)
	Shapes.add(_halo, Shapes.ring(0.3, 0.335), gold)
	for i in 5:
		var turn := i * TAU / 5.0
		var ray := Shapes.add(_halo, Shapes.tube(0.0, 0.05, 0.18), gold, Vector3(cos(turn), 0, sin(turn)) * 0.4)
		ray.rotation = Vector3(0, -turn, -PI / 2.0)
