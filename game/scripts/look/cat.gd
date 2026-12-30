class_name Cat
extends Node3D
## Die Küchenkatze. Schaut den Figuren nach, blinzelt und wedelt.

## Wache im Rätsel: schaut nur dorthin, wohin man sie lenkt, und schnurrt nicht.
var guard := false
var target: Player

const FUR := Color("a8623a")

var _body: Node3D
var _bell: Node3D
var _ears: Array[Node3D] = []
var _pupils: Array[MeshInstance3D] = []
var _twitch := 3.0
var _head: Node3D
var _tail: Array[Node3D] = []
var _eyes: Array[Node3D] = []
var _blink := 2.0


## Ruft jemand in der Nähe, schnurrt sie.
func hear(p: Player) -> void:
	if not guard and p.global_position.distance_to(global_position) < 7.0:
		Sfx.play("schnurren")
		Efx.burst(self, "herzen", global_position + Vector3.UP * 2.6, 1.6)
		_blink = 0.0


func _ready() -> void:
	add_to_group("ears")
	var fur := Stoff.fur(FUR)
	var light := Stoff.fur(FUR, 0.09, 1.0)
	var white := Stoff.fur(Color("f0dcc2"), 0.05, 0.0, 1.6, 5)
	var short := Stoff.fur(FUR.darkened(0.15), 0.035, 0.0, 1.2, 4)
	var pink := Stoff.paint(Color("d98a86"), "keramik", 0.8, 2.2)
	_body = Node3D.new()
	add_child(_body)
	Shapes.add(_body, Shapes.ball(1.0), light, Vector3(0, 0.85, 0)).scale = Vector3(0.95, 1.05, 0.8)
	Shapes.add(_body, Shapes.ball(0.62), light, Vector3(0, 1.38, 0.2)).scale = Vector3(1.0, 1.0, 0.85)
	for side: float in [-1.0, 1.0]:
		# Schenkel, Vorderbein und Pfoten mit Zehen
		Shapes.add(_body, Shapes.ball(0.52), fur, Vector3(side * 0.62, 0.5, 0.02)).scale = Vector3(0.75, 0.95, 1.15)
		Shapes.add(_body, Shapes.tube(0.19, 0.17, 0.95), fur, Vector3(side * 0.3, 0.58, 0.6)).rotation.x = -0.12
		_paw(Vector3(side * 0.3, 0.14, 0.74), white, pink)
		_paw(Vector3(side * 0.74, 0.12, 0.52), white, pink)
	_collar(_body)
	_head = Node3D.new()
	_head.position = Vector3(0, 2.22, 0.3)
	add_child(_head)
	Shapes.add(_head, Shapes.ball(0.68), Stoff.fur(FUR, 0.055)).scale = Vector3(1.1, 0.92, 0.9)
	var dark := Shapes.paint(Color("1f0d0b"), 0.15)
	var iris := Shapes.paint(Color("ffc23a"), 0.25, 1.1)
	var hair := Shapes.paint(Color("f4e6d2"), 0.6)
	for side: float in [-1.0, 1.0]:
		var ear := Node3D.new()
		ear.position = Vector3(side * 0.42, 0.55, 0)
		ear.rotation.z = side * -0.25
		_head.add_child(ear)
		_ears.append(ear)
		var shell := Shapes.add(ear, Shapes.tube(0.03, 0.31, 0.56), short, Vector3(0, 0.12, 0))
		shell.scale.z = 0.55
		Shapes.add(ear, Shapes.tube(0.01, 0.2, 0.42), pink, Vector3(0, 0.08, 0.085)).scale.z = 0.5
		for i in 3:
			Shapes.add(ear, Shapes.tube(0.0, 0.035, 0.26), hair, Vector3((i - 1) * 0.07, -0.02, 0.17)).rotation = Vector3(0.35, 0, (i - 1) * -0.3)
		# Backen, Augen mit Lid, Pupille und Glanzpunkt
		Shapes.add(_head, Shapes.ball(0.25), white, Vector3(side * 0.15, -0.2, 0.5)).scale = Vector3(1.0, 0.75, 0.75)
		Shapes.add(_head, Shapes.ball(0.3), fur, Vector3(side * 0.42, -0.12, 0.28))
		var eye := Node3D.new()
		eye.position = Vector3(side * 0.26, 0.08, 0.6)
		eye.rotation = Vector3(-0.08, side * 0.32, 0)
		_head.add_child(eye)
		_eyes.append(eye)
		Shapes.add(eye, Shapes.ball(0.205), dark, Vector3(0, 0, -0.03)).scale = Vector3(1.0, 1.0, 0.4)
		Shapes.add(eye, Shapes.ball(0.18), iris).scale = Vector3(1.0, 1.0, 0.42)
		var slit := Shapes.add(eye, Shapes.ball(0.1), dark, Vector3(0, 0, 0.055))
		slit.scale = Vector3(0.4, 1.35, 0.35)
		_pupils.append(slit)
		Shapes.add(eye, Shapes.ball(0.026), Shapes.paint(Color("ffffff"), 0.1, 1.0), Vector3(0.05, 0.07, 0.075))
		# Schnurrhaare und Brauen
		for i in 4:
			var hairline := Shapes.add(_head, Shapes.tube(0.003, 0.011, 0.85), hair, Vector3(side * 0.62, -0.2 + i * 0.055, 0.56 - i * 0.02))
			hairline.rotation = Vector3(0, side * 0.35, side * (-PI / 2.0 - 0.2 + i * 0.14))
			hairline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in 2:
			Shapes.add(_head, Shapes.tube(0.002, 0.009, 0.3), hair, Vector3(side * (0.27 + i * 0.07), 0.36, 0.52)).rotation = Vector3(0.5, 0, side * (-0.35 - i * 0.2))
	Shapes.add(_head, Shapes.ball(0.17), white, Vector3(0, -0.36, 0.45)).scale = Vector3(1.0, 0.7, 0.8)
	var nose := Shapes.add(_head, Shapes.ball(0.085), Shapes.paint(Color("e0818c"), 0.3), Vector3(0, -0.09, 0.69))
	nose.scale = Vector3(1.25, 0.8, 0.7)
	for side: float in [-1.0, 1.0]:
		var lip := Shapes.add(_head, Shapes.tube(0.016, 0.016, 0.15), dark, Vector3(side * 0.05, -0.215, 0.7))
		lip.rotation.z = side * -0.95
	var from: Node3D = self
	for i in 7:
		var part := Node3D.new()
		part.position = Vector3(0.8, 0.25, 0.1) if i == 0 else Vector3(0.33, 0, 0)
		from.add_child(part)
		Shapes.add(part, Shapes.ball(0.2 - i * 0.008), white if i == 6 else (short if i % 2 else fur), Vector3(0.18, 0, 0)).scale = Vector3(1.5, 1, 1)
		_tail.append(part)
		from = part
	_lighten()


## Kleine Kugeln brauchen wenig Ecken. Den Schatten wirft ein glatter Körper, sonst zeichnete jede Lampe jede Fellschicht mit.
func _lighten() -> void:
	var plain := StandardMaterial3D.new()
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var size := part.mesh.get_aabb().size.x / 2.0
		if part.mesh is SphereMesh:
			var ball: SphereMesh = part.mesh
			ball.radial_segments = 40 if size > 0.4 else (24 if size > 0.15 else 12)
			ball.rings = ball.radial_segments / 2
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Als Riesin im Hintergrund fiele ihr Schatten ohnehin ins Dunkel.
		if scale.x <= 2.0 and size > 0.15 and part.material_override is ShaderMaterial:
			var shade := Shapes.add(part, part.mesh, plain)
			shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func _paw(at: Vector3, skin: Material, claw: Material) -> void:
	Shapes.add(_body, Shapes.ball(0.24), skin, at).scale = Vector3(0.95, 0.65, 1.2)
	for i in 3:
		Shapes.add(_body, Shapes.ball(0.095), skin, at + Vector3((i - 1) * 0.13, -0.03, 0.24 - absf(i - 1) * 0.04))
		Shapes.add(_body, Shapes.tube(0.0, 0.018, 0.07), claw, at + Vector3((i - 1) * 0.13, -0.07, 0.35 - absf(i - 1) * 0.04)).rotation.x = 1.9


## Rotes Halsband mit Glöckchen und Namensschild.
func _collar(parent: Node3D) -> void:
	var strap := Shapes.add(parent, Shapes.ring(0.55, 0.7), Stoff.paint(Color("c23b2a"), "leinen", 0.6), Vector3(0, 1.66, 0.2))
	strap.rotation.x = 0.35
	strap.scale.y = 1.6
	var gold := Stoff.paint(Color("ffc93c"), "metall", 0.6, 0.4, 0.8)
	gold.set_shader_parameter("glow", 0.12)
	_bell = Node3D.new()
	_bell.position = Vector3(0, 1.44, 0.84)
	parent.add_child(_bell)
	Shapes.add(_bell, Shapes.ball(0.14), gold, Vector3(0, -0.12, 0.04))
	Shapes.add(_bell, Shapes.ring(0.12, 0.155), gold, Vector3(0, -0.12, 0.04))
	Shapes.add(_bell, Shapes.box(Vector3(0.03, 0.09, 0.03)), Shapes.paint(Color("1f0d0b")), Vector3(0, -0.2, 0.15))


func _process(delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	for i in _tail.size():
		_tail[i].rotation = Vector3(0, sin(time * 1.4 - i * 0.6) * 0.25, 0.05 - i * 0.05 + sin(time * 0.9 - i * 0.5) * 0.14)
	# Atmen, Glöckchen und zuckende Ohren
	_body.scale = Vector3(1.0 + sin(time * 1.6) * 0.012, 1.0 + sin(time * 1.6) * 0.016, 1.0 + sin(time * 1.6) * 0.02)
	_bell.rotation.z = sin(time * 2.1) * 0.12
	_twitch -= delta
	if _twitch < -0.3:
		_twitch = randf_range(1.5, 6.0)
	for i in 2:
		var side := i * 2.0 - 1.0
		_ears[i].rotation.y = side * (0.25 + (sin(_twitch * 42.0) * 0.35 if _twitch < 0.0 and int(_blink * 10.0) % 2 == i % 2 else 0.0))
	_blink -= delta
	if _blink < -0.16:
		_blink = randf_range(1.5, 5.0)
	for eye in _eyes:
		eye.scale.y = 0.08 if _blink < 0.0 else 1.0
	var nearest: Player
	for p: Player in get_tree().get_nodes_in_group("players"):
		if not p.fallen and (nearest == null or p.global_position.distance_to(global_position) < nearest.global_position.distance_to(global_position)):
			nearest = p
	if guard:
		nearest = target
	if nearest != null:
		# Im Dunkeln groß, bei Beute in der Nähe schmal.
		var wide := clampf(remap(nearest.global_position.distance_to(global_position), 3.0, 12.0, 0.35, 0.95), 0.35, 0.95)
		for slit in _pupils:
			slit.scale.x = lerpf(slit.scale.x, wide, 1.0 - exp(-3.0 * delta))
		var way := to_local(nearest.global_position) - _head.position
		var goal := Vector3(clampf(-atan2(way.y, Vector2(way.x, way.z).length()), -0.3, 0.6), clampf(atan2(way.x, way.z), -0.9, 0.9), 0)
		_head.rotation = _head.rotation.lerp(goal, 1.0 - exp((-7.0 if guard else -2.5) * delta))
