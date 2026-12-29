class_name Mood
extends RefCounted
## Licht, Nebel, Tiefenunschärfe und dunkle Bildecken für jede Szene gleich.


## Schön: Nebel, Raumschatten, Tiefenunschärfe. Schnell: ohne, für schwächere Rechner.
static func is_rich() -> bool:
	return Settings.value("grafik", "schön", true)


static func set_rich(on: bool) -> void:
	Settings.store("grafik", "schön", on)


static func light(env: Environment) -> void:
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = is_rich()
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.2
	env.ssao_power = 1.4
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.14
	env.volumetric_fog_enabled = is_rich()
	env.volumetric_fog_density = 0.008
	env.volumetric_fog_albedo = Color("8f7fd0")
	env.volumetric_fog_emission = Color("1d1533")
	env.volumetric_fog_emission_energy = 0.25
	env.volumetric_fog_length = 48.0
	env.volumetric_fog_ambient_inject = 0.2


static func lens(camera: Camera3D, sharp_until: float) -> void:
	var lens_look := camera.attributes as CameraAttributesPractical
	if lens_look == null:
		lens_look = CameraAttributesPractical.new()
		lens_look.dof_blur_far_enabled = is_rich()
		lens_look.dof_blur_far_transition = 14.0
		lens_look.dof_blur_amount = 0.07
		camera.attributes = lens_look
	lens_look.dof_blur_far_distance = sharp_until


static func vignette(parent: Node) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 0
	var sheet := ColorRect.new()
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint := ShaderMaterial.new()
	paint.shader = load("res://scripts/look/vignette.gdshader")
	sheet.material = paint
	layer.add_child(sheet)
	parent.add_child(layer)
	parent.move_child(layer, 0)


## Mondlicht, das durch ein Fenster mit Zweigen davor fällt.
static func window_light(parent: Node3D, from: Vector3, to: Vector3, energy := 26.0) -> SpotLight3D:
	var spot := SpotLight3D.new()
	spot.light_color = Color("cfd6ff")
	spot.light_energy = energy
	spot.light_projector = Stoff.mask("fensterlicht")
	spot.shadow_enabled = true
	spot.light_volumetric_fog_energy = 3.0
	spot.spot_range = from.distance_to(to) + 8.0
	spot.spot_angle = 24.0
	spot.spot_attenuation = 0.4
	parent.add_child(spot)
	spot.look_at_from_position(from, to, Vector3.BACK)
	return spot
