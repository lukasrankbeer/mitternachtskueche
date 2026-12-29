class_name Sparkle
extends RefCounted
## Partikel aus den Alphamasken: Dauerläufer (steady) und einmalige Wolken, Funken und Splitter (burst).

static var _skins: Dictionary[String, StandardMaterial3D] = {}


## look: mask, color, amount, life, size, speed, spread, gravity, area, add, dir, fade_in, drag
static func steady(parent: Node3D, at: Vector3, look: Dictionary) -> GPUParticles3D:
	var p := _make(look)
	p.position = at
	parent.add_child(p)
	return p


## Verschwindet von selbst. Der Ort gilt in der Welt.
static func burst(from: Node, at: Vector3, look: Dictionary) -> void:
	if not from.is_inside_tree():
		return
	var p := _make(look)
	p.one_shot = true
	p.explosiveness = look.get("sudden", 0.95)
	p.top_level = true
	from.add_child(p)
	p.global_position = at
	p.restart()
	from.get_tree().create_timer(p.lifetime * 1.3 + 0.1, false).timeout.connect(p.queue_free)


static func ring(from: Node, at: Vector3, color: Color, size := 1.6) -> void:
	burst(from, at + Vector3.UP * 0.06, {"mask": "ring", "color": color, "amount": 1, "life": 0.45, "size": size, "flat": true, "grow": true})


static func _make(look: Dictionary) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = look.get("amount", 12)
	p.lifetime = look.get("life", 0.6)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var area: Vector3 = look.get("area", Vector3.ONE * 0.1)
	p.visibility_aabb = AABB(-area - Vector3.ONE * 4.0, area * 2.0 + Vector3.ONE * 8.0)
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = area
	move.direction = look.get("dir", Vector3.UP)
	move.spread = look.get("spread", 60.0)
	var speed: float = look.get("speed", 0.0)
	move.initial_velocity_min = speed * 0.4
	move.initial_velocity_max = speed
	move.gravity = Vector3.UP * look.get("gravity", 0.0)
	move.damping_min = look.get("drag", 0.0)
	move.damping_max = look.get("drag", 0.0)
	if look.get("drift", 0.0) > 0.0:
		move.turbulence_enabled = true
		move.turbulence_noise_strength = look["drift"]
		move.turbulence_noise_scale = 3.0
		move.turbulence_influence_min = 0.05
		move.turbulence_influence_max = 0.15
	move.scale_min = 1.0 if look.get("flat", false) else 0.5
	move.scale_max = 1.0
	if not look.get("flat", false):
		move.angle_min = -180.0
		move.angle_max = 180.0
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.25 if look.get("grow", false) else 1.0))
	curve.add_point(Vector2(1.0, 1.0 if look.get("grow", false) else 0.2))
	var scale_curve := CurveTexture.new()
	scale_curve.curve = curve
	move.scale_curve = scale_curve
	var color: Color = look.get("color", Color.WHITE)
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, look.get("fade_in", 0.02), 1.0])
	fade.colors = PackedColorArray([Color(color, 0.0), color, Color(look.get("color_end", color), 0.0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	move.color_ramp = ramp
	p.process_material = move
	var quad: PrimitiveMesh = PlaneMesh.new() if look.get("flat", false) else QuadMesh.new()
	quad.size = Vector2.ONE * look.get("size", 0.2)
	quad.material = _skin(look.get("mask", "punkt"), look.get("add", false), look.get("flat", false))
	p.draw_pass_1 = quad
	return p


static func _skin(mask: String, add: bool, flat: bool) -> StandardMaterial3D:
	var id := "%s %s %s" % [mask, add, flat]
	if id not in _skins:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
		m.albedo_texture = Stoff.mask(mask)
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if not flat:
			m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			m.billboard_keep_scale = true
			m.proximity_fade_enabled = true
			m.proximity_fade_distance = 0.25
		_skins[id] = m
	return _skins[id]
