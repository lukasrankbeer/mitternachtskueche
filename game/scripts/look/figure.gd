class_name Figure
extends Node3D
## Körper, Gesicht und Licht einer Figur. Zeigt ihren Zustand ohne Anzeige.

const CALL_TIME := 1.2
## So lange ohne Eingabe, dann nickt die Figur ein.
const SLEEP_AFTER := 12.0
## Schneller geht es nur aufwärts, wenn die Figur abspringt.
const JUMP_SPEED := 4.0

enum Mood { NORMAL, POWER, HELPLESS }

const EFFECTS := { Player.Kind.FUNKE: "funken", Player.Kind.EIS: "frost" }

var mood := Mood.NORMAL
var _body: Node3D
var _face: Node3D
var _eyes: Array[MeshInstance3D] = []
var _brows: Array[MeshInstance3D] = []
var _mouth: MeshInstance3D
var _puddle: MeshInstance3D
var _light: OmniLight3D
var _emitter: Node3D
var _flame: ShaderMaterial
var _ice: StandardMaterial3D
var _walk_time := 0.0
var _squash := 0.0
var _idle_time := 9.0
var _call_left := 0.0
var _call: Label3D
var _was_on_floor := true
var _fall_speed := 0.0
var _blink := 2.0
var _lean := Vector3.ZERO
var _trail: Trail
var _wake: Node3D
var _was_wet := false
var _hat: Node3D
var _rest := 0.0
var _dream: Node3D
var asleep := false
var _wade := 0.0
var _finery: Finery

@onready var player: Player = get_parent()


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	_body.rotation.y = Player.VIEW_YAW + PI
	if player.kind == Player.Kind.FUNKE:
		_build_flame()
	else:
		_build_cube()
	_build_face()
	_build_call()
	_light = OmniLight3D.new()
	_light.position.y = 0.9
	_light.light_color = Palette.HEAT.lightened(0.25) if player.kind == Player.Kind.FUNKE else Palette.COLD
	_light.omni_range = 6.5
	_light.shadow_enabled = true
	_light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	add_child(_light)
	grow()
	dress()
	_build_life()
	_emitter = Efx.make(self, EFFECTS[player.kind])


func _process(delta: float) -> void:
	_change_mood()
	_turn(delta)
	_bounce(delta)
	_live(delta)
	_call_left = maxf(_call_left - delta, 0.0)
	_call.visible = _call_left > 0.0
	var weak := clampf(player.danger.exposure / Danger.LIMIT, 0.0, 1.0)
	var power := 1.0 if mood == Mood.POWER else 0.0
	_light.light_energy = lerpf(_light.light_energy, lerpf(1.6 + _finery.level * 0.12, 0.25, weak) + power * 1.3, 8.0 * delta)
	if _flame != null:
		_flame.set_shader_parameter("dim", weak)
		_flame.set_shader_parameter("strength", 1.0 + power)
	if _ice != null:
		_ice.emission_energy_multiplier = lerpf(0.45, 0.1, weak) + power * 0.4
	if _puddle != null:
		_puddle.visible = weak > 0.05
		_puddle.scale = Vector3(1, 1, 1) * (0.4 + weak * 0.6)


## "Hier!" über dem Kopf, auch durch Wände sichtbar. Geht auch hilflos.
func call_out(text := "Hier!") -> void:
	_call.text = text
	_call_left = CALL_TIME
	_call.visible = true


func _build_call() -> void:
	_call = Label3D.new()
	_call.name = "Ruf"
	_call.text = "Hier!"
	_call.font_size = 96
	_call.outline_size = 28
	_call.pixel_size = 0.006
	_call.modulate = Palette.HEAT.lightened(0.4) if player.kind == Player.Kind.FUNKE else Palette.COLD
	_call.outline_modulate = Palette.NIGHT
	_call.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_call.no_depth_test = true
	_call.position.y = 1.7
	_call.visible = false
	add_child(_call)


func _change_mood() -> void:
	var next := Mood.HELPLESS if player.danger.helpless else Mood.POWER if player.power.is_active() else Mood.NORMAL
	if next == mood:
		return
	if _emitter != null:
		if next == Mood.POWER:
			_emitter.call("play")
		elif mood == Mood.POWER:
			_emitter.call("stop_root")
	mood = next
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_brows[i].visible = mood != Mood.NORMAL
		_brows[i].rotation.z = side * (0.4 if mood == Mood.POWER else -0.4)
		_eyes[i].scale.y = 0.75 if mood == Mood.HELPLESS else 1.0
	_mouth.rotation.z = PI if mood == Mood.HELPLESS else 0.0


func _turn(delta: float) -> void:
	# Beim Laufen in Laufrichtung, im Stehen mit dem Gesicht zur Kamera.
	var to_camera := Player.VIEW_YAW + PI
	var turn := wrapf(atan2(-player.facing.x, -player.facing.z) - to_camera, -PI, PI)
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	_idle_time = 0.0 if speed > 0.3 or mood == Mood.POWER else _idle_time + delta
	var goal := to_camera + (0.0 if _idle_time > 1.2 or mood == Mood.HELPLESS else turn)
	_body.rotation.y = lerp_angle(_body.rotation.y, goal, minf(14.0 * delta, 1.0))
	if _emitter != null:
		_emitter.position = Vector3(0, 0.5, 0) + player.facing * 0.7


func _bounce(delta: float) -> void:
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	var on_floor := player.is_on_floor()
	if on_floor and not _was_on_floor:
		_squash = clampf(_fall_speed * 0.045, 0.12, 0.42)
		_land()
	elif not on_floor and _was_on_floor and player.velocity.y > JUMP_SPEED:
		_puff(8)
	_fall_speed = maxf(-player.velocity.y, 0.0) if not on_floor else 0.0
	_was_on_floor = on_floor
	_squash = move_toward(_squash, 0.0, 1.8 * delta)
	_walk_time += delta * speed * 2.6
	var hop := absf(sin(_walk_time)) * minf(speed / Player.SPEED, 1.0) if on_floor and not player.on_ice else 0.0
	var stretch := clampf(player.velocity.y * 0.025, -0.1, 0.18) if not on_floor else 0.0
	var weak := clampf(player.danger.exposure / Danger.LIMIT, 0.0, 1.0)
	var tall := (1.0 - _squash + stretch) * (1.0 - weak * 0.4) * (1.12 if mood == Mood.POWER else 1.0)
	var wide := (1.0 + _squash * 0.5 - stretch * 0.5) * (1.0 - weak * 0.12)
	_body.scale = _body.scale.lerp(Vector3(wide, tall, wide) * _finery.size(), minf(20.0 * delta, 1.0))
	_body.position.y = hop * 0.12
	# In die Kurve legen und beim Laufen nach vorn neigen
	var ahead := player.velocity.slide(Vector3.UP) / Player.SPEED
	_lean = _lean.lerp(ahead, minf(9.0 * delta, 1.0))
	var side := _body.basis.orthonormalized().inverse() * _lean
	_body.rotation.x = side.z * 0.2
	_body.rotation.z = -side.x * 0.16 + sin(_walk_time) * 0.05 * minf(speed / Player.SPEED, 1.0)


## Alles, was die Figur lebendig macht: Glut oder Kältehauch, Spuren, Falter.
func _build_life() -> void:
	_trail = Trail.make(player)
	add_child(_trail)
	if player.kind == Player.Kind.FUNKE:
		_wake = Efx.steady(self, "aura_funke")
		for i in 2:
			add_child(Moth.new())
	else:
		_wake = Efx.steady(self, "aura_eis")
	for part in find_children("*", "GeometryInstance3D", true, false):
		(part as GeometryInstance3D).layers = 2
	for part in player.get_node("Shadow").get_children() + [player.get_node("Shadow")]:
		(part as GeometryInstance3D).layers = 2


## Zieht an, was zur jetzigen Stufe gehört.
func grow() -> void:
	if _finery != null:
		_finery.queue_free()
	_finery = Finery.make(player.kind, Growth.level(), _flame if player.kind == Player.Kind.FUNKE else _ice)
	_body.add_child(_finery)
	_light.omni_range = 6.0 + _finery.level * 0.5


## Setzt den gewählten Hut auf.
func dress() -> void:
	if _hat != null:
		_hat.queue_free()
		_hat = null
	if Hats.worn() == Hats.Kind.NONE:
		return
	_hat = Hats.build(Hats.worn())
	_hat.position = Vector3(0, 0.88, 0.02) if player.kind == Player.Kind.FUNKE else Vector3(0.1, 0.74, 0.05)
	_hat.rotation.z = 0.0 if player.kind == Player.Kind.FUNKE else -0.16
	_hat.scale = Vector3.ONE * (0.95 if player.kind == Player.Kind.FUNKE else 1.15)
	_body.add_child(_hat)
	for part in _hat.find_children("*", "GeometryInstance3D", true, false):
		(part as GeometryInstance3D).layers = 2
		(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Wer lange nichts tut, schläft ein und träumt Blasen. Jede Eingabe weckt.
func _doze(delta: float) -> void:
	var busy := player.velocity.length() > 0.3 or mood != Mood.NORMAL or _call_left > 0.0 or not player.is_on_floor() \
		or player.wish_direction().length() > 0.1
	var before := _rest
	_rest = 0.0 if busy else _rest + delta
	if asleep and busy:
		asleep = false
		_squash = 0.25
		if _dream != null:
			_dream.call("stop_root")
	elif not asleep and _rest >= SLEEP_AFTER:
		asleep = true
		if _dream == null:
			_dream = Efx.make(self, "zzz")
		if _dream != null:
			_dream.call("play")
	if asleep and fmod(_rest, 5.0) < fmod(before, 5.0):
		Sfx.play("schnarchen", -16.0)


## Spritzer beim Hineinfallen und beim Waten.
func _splash(delta: float) -> void:
	var speed := player.velocity.slide(Vector3.UP).length()
	_wade = _wade - delta if player.in_water and speed > 0.8 else maxf(_wade, 0.2)
	if player.in_water and not _was_wet:
		Efx.burst(player, "spritzer", player.global_position, 1.15)
		Sfx.play("platsch", -4.0)
	elif player.in_water and _wade <= 0.0:
		_wade = 0.4
		Efx.burst(player, "spritzer", player.global_position + player.facing * 0.3, 0.5)
	_was_wet = player.in_water


func _live(delta: float) -> void:
	_finery.show_shield(player.has_shield())
	_splash(delta)
	_doze(delta)
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.2, 4.5)
	if mood != Mood.HELPLESS:
		for eye in _eyes:
			eye.scale.y = 0.1 if _blink < 0.0 or asleep else 1.0
	var speed := player.velocity.slide(Vector3.UP).length()
	if player.is_on_floor() and speed > 1.0 and not player.on_ice and not player.in_danger:
		if _trail.walk(player.global_position, player.facing):
			Sfx.play("schritt", -21.0)
			_puff(2)


func _puff(many: int) -> void:
	if player.in_water:
		return
	if many > 4:
		Efx.burst(player, "staub", player.global_position)
	else:
		Sparkle.burst(player, player.global_position + Vector3.UP * 0.08, {"mask": "wolke", "color": Color(0.75, 0.68, 0.9, 0.3), "amount": many, "life": 0.55, "size": 0.55, "speed": 1.4, "spread": 80.0, "drag": 3.0, "area": Vector3(0.15, 0.02, 0.15), "grow": true})


func _land() -> void:
	if _fall_speed < 2.0:
		return
	_puff(10)
	Sfx.play("landen", -12.0)
	Sparkle.ring(player, player.global_position, Color(Palette.HEAT, 0.5) if player.kind == Player.Kind.FUNKE else Color(Palette.COLD, 0.5), 1.8)
	if _fall_speed > 9.0:
		SharedCamera.shake(self, 0.3)
		if player.input != null:
			player.input.rumble(0.35, 0.12)


func _build_flame() -> void:
	_flame = ShaderMaterial.new()
	_flame.shader = load("res://scripts/look/flame.gdshader")
	_flame.set_shader_parameter("rauschen", Stoff.mask("rauschen"))
	var profile := PackedVector2Array([
		Vector2(0.0, 0.04), Vector2(0.17, 0.05), Vector2(0.29, 0.13), Vector2(0.355, 0.27), Vector2(0.345, 0.42),
		Vector2(0.28, 0.57), Vector2(0.2, 0.7), Vector2(0.13, 0.83), Vector2(0.075, 0.96), Vector2(0.03, 1.07), Vector2(0.0, 1.15)])
	_add(_body, _lathe(profile), _flame, Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		_add(_body, _ball(Vector3(0.11, 0.07, 0.14)), _plain(Color("5a2620")), Vector3(side * 0.14, 0.05, -0.04))


func _build_cube() -> void:
	_ice = StandardMaterial3D.new()
	_ice.albedo_color = Color("c4f0ff")
	_ice.albedo_texture = Stoff.ton("eis")
	_ice.normal_enabled = true
	_ice.normal_texture = Stoff.relief("eis")
	_ice.normal_scale = 0.6
	_ice.uv1_triplanar = true
	_ice.uv1_scale = Vector3.ONE * 0.6
	_ice.roughness = 0.12
	_ice.clearcoat_enabled = true
	_ice.rim_enabled = true
	_ice.rim = 0.7
	_ice.emission_enabled = true
	_ice.emission = Palette.COLD
	_add(_body, _rounded_box(Vector3(0.66, 0.66, 0.6), 0.1), _ice, Vector3(0, 0.43, 0))
	for side: float in [-1.0, 1.0]:
		_add(_body, _ball(Vector3(0.11, 0.07, 0.14)), _plain(Color("2d76a8")), Vector3(side * 0.17, 0.05, -0.04))
	var disc := CylinderMesh.new()
	disc.top_radius = 0.6
	disc.bottom_radius = 0.65
	disc.height = 0.03
	_puddle = _add(self, disc, _plain(Color("6cbfe8")), Vector3(0, 0.03, 0))
	_puddle.visible = false


func _build_face() -> void:
	_face = Node3D.new()
	var flame := player.kind == Player.Kind.FUNKE
	_face.position = Vector3(0, 0.36, -0.33) if flame else Vector3(0, 0.46, -0.3)
	_body.add_child(_face)
	var dark := _plain(Palette.FACE)
	var white := _plain(Color.WHITE)
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for side: float in [-1.0, 1.0]:
		var eye := _add(_face, _ball(Vector3(0.055, 0.08, 0.035)), dark, Vector3(side * 0.12, 0.03, 0.02 if flame else 0.0))
		_add(eye, _ball(Vector3(0.02, 0.025, 0.012)), white, Vector3(0.015, 0.032, -0.03))
		_eyes.append(eye)
		var bar := BoxMesh.new()
		bar.size = Vector3(0.13, 0.03, 0.03)
		var brow := _add(_face, bar, dark, Vector3(side * 0.12, 0.15, 0.03 if flame else -0.01))
		brow.visible = false
		_brows.append(brow)
	var smile := PackedVector2Array()
	for i in 9:
		var angle := PI + PI * i / 8.0
		smile.append(Vector2(cos(angle) * 0.055, sin(angle) * 0.05))
	_mouth = _add(_face, _flat(smile), dark, Vector3(0, -0.09, -0.035))


static func _add(parent: Node3D, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	# Das eigene Licht sitzt in der Figur, der runde Schatten darunter genügt.
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


static func _plain(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.6
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


static func _ball(radii: Vector3) -> Mesh:
	return _shaped(SphereMesh.new(), func(p: Vector3) -> Vector3: return p * 2.0 * radii)


static func _rounded_box(size: Vector3, radius: float) -> Mesh:
	var box := BoxMesh.new()
	box.subdivide_width = 10
	box.subdivide_height = 10
	box.subdivide_depth = 10
	box.size = size
	var inner := size / 2.0 - Vector3.ONE * radius
	return _shaped(box, func(p: Vector3) -> Vector3:
		var core := p.clamp(-inner, inner)
		return core + (p - core).normalized() * radius)


static func _shaped(source: PrimitiveMesh, move: Callable) -> Mesh:
	var tool := SurfaceTool.new()
	var arrays := source.get_mesh_arrays()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		tool.add_vertex(move.call(arrays[Mesh.ARRAY_VERTEX][index]))
	tool.generate_normals()
	return tool.commit()


static func _lathe(profile: PackedVector2Array) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	const SIDES := 24
	for i in profile.size() - 1:
		for s in SIDES:
			var a := TAU * s / SIDES
			var b := TAU * (s + 1) / SIDES
			var p := [
				Vector3(cos(a) * profile[i].x, profile[i].y, sin(a) * profile[i].x),
				Vector3(cos(b) * profile[i].x, profile[i].y, sin(b) * profile[i].x),
				Vector3(cos(b) * profile[i + 1].x, profile[i + 1].y, sin(b) * profile[i + 1].x),
				Vector3(cos(a) * profile[i + 1].x, profile[i + 1].y, sin(a) * profile[i + 1].x)]
			for corner: int in [0, 1, 2, 0, 2, 3]:
				tool.add_vertex(p[corner])
	tool.generate_normals()
	return tool.commit()


static func _flat(points: PackedVector2Array) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, points.size() - 1):
		for corner: int in [0, i, i + 1]:
			tool.set_normal(Vector3.FORWARD)
			tool.add_vertex(Vector3(points[corner].x, points[corner].y, 0))
	return tool.commit()
