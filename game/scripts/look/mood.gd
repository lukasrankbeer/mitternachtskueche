class_name Mood
extends RefCounted
## Licht, Nebel, Tiefenunschärfe und dunkle Bildecken für jede Szene gleich.


## Schön: Nebel, Raumschatten, Tiefenunschärfe. Schnell: ohne, für schwächere Rechner.
static func is_rich() -> bool:
	return Settings.value("grafik", "schön", not Gentle.is_on())


static func set_rich(on: bool) -> void:
	Settings.store("grafik", "schön", on)
	if on:
		Settings.store("grafik", "stufe", Gentle.NORMAL)


## Spiegelungen und Umgebungslicht aus einem gedachten Küchenraum statt aus einer einzigen Farbe.
static func reflect(env: Environment, cold := false) -> void:
	# Alle Oberflächen fragen danach: verkohlte, glimmende Kanten oder Reif.
	RenderingServer.global_shader_parameter_set(&"kaelte", 1.0 if cold else 0.0)
	env.set_meta(&"kalt", cold)
	if env.adjustment_enabled:
		env.adjustment_color_correction = _grade(cold)
	var sky := Sky.new()
	var paint := ShaderMaterial.new()
	paint.shader = load("res://scripts/look/himmel.gdshader")
	if cold:
		env.background_color = Color("0a1d2b")
		env.volumetric_fog_emission = Color("0c2636")
		paint.set_shader_parameter("above", Color(0.32, 0.56, 0.72))
		paint.set_shader_parameter("below", Color(0.04, 0.13, 0.20))
		paint.set_shader_parameter("lamp", Color(0.75, 0.9, 1.0))
	sky.sky_material = paint
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# Unter der Arbeitsplatte liegt dunkler Dunst. So hebt sich der Weg klar vom Raum dahinter ab.
	env.fog_enabled = true
	env.fog_light_color = Color("0a2233") if cold else Color("2a100c")
	env.fog_light_energy = 1.0
	env.fog_density = 0.0
	env.fog_sky_affect = 0.0
	env.fog_height = -2.0
	env.fog_height_density = 0.045


## Schatten kippen in der Küche ins Glutrote, im Kühlschrank ins Eisblaue, wie in einem Film.
static func _grade(cold: bool) -> GradientTexture1D:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	ramp.colors = PackedColorArray([Color(0.022, 0.008, 0.006), Color(0.307, 0.173, 0.144), Color(0.615, 0.6, 0.595), Color(1.0, 0.985, 0.94)])
	if cold:
		ramp.colors = PackedColorArray([Color(0.0, 0.012, 0.028), Color(0.165, 0.238, 0.288), Color(0.585, 0.612, 0.628), Color(0.965, 0.99, 1.0)])
	var texture := GradientTexture1D.new()
	texture.gradient = ramp
	return texture


## Schaltet zwischen schön und schnell um, auch mitten im Abschnitt.
static func switch_all(tree: SceneTree) -> void:
	set_rich(not is_rich())
	for night: Node in tree.root.find_children("*", "WorldEnvironment", true, false):
		light((night as WorldEnvironment).environment)
	for camera: Node in tree.root.find_children("*", "Camera3D", true, false):
		if camera.attributes is CameraAttributesPractical:
			camera.attributes.dof_blur_far_enabled = is_rich()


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
	env.adjustment_color_correction = _grade(env.get_meta(&"kalt", false))
	env.adjustment_saturation = 1.08
	env.volumetric_fog_enabled = is_rich()
	env.volumetric_fog_density = 0.008
	env.volumetric_fog_albedo = Color("88a5b6")
	env.volumetric_fog_emission = Color("0c2636") if env.get_meta(&"kalt", false) else Color("311611")
	env.volumetric_fog_emission_energy = 0.12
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
	spot.light_color = Color("d5ebf9")
	spot.light_energy = energy
	spot.light_projector = Stoff.mask("fensterlicht")
	spot.shadow_enabled = not Gentle.is_plain()
	spot.light_volumetric_fog_energy = 3.0
	spot.spot_range = from.distance_to(to) + 8.0
	spot.spot_angle = 24.0
	spot.spot_attenuation = 0.4
	parent.add_child(spot)
	spot.look_at_from_position(from, to, Vector3.BACK)
	return spot
