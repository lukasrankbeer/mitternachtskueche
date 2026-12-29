class_name Ui
extends RefCounted
## Schrift, Tafeln und Bewegungen der Oberfläche an einer Stelle, damit alles wie aus einem Guss wirkt.

const GOLD := Color("ffd76a")
const FIRE := 0
const ICE := 1
const BOTH := 2
const SCRIPT := preload("res://scripts/ui/schrift.gdshader")
const BOARD := preload("res://scripts/ui/brett.gdshader")
## Vergrößerung der Hinweise: normal, groß, sehr groß.
const TEXT_SIZES := [1.0, 1.2, 1.4]
const TEXT_NAMES := ["normal", "groß", "sehr groß"]

static var _headline: FontVariation


## Gilt für jede Beschriftung im Spiel: etwas kräftiger als die eingebaute Schrift.
static func set_up() -> void:
	var text := FontVariation.new()
	text.base_font = ThemeDB.fallback_font
	text.variation_embolden = 0.25
	ThemeDB.get_default_theme().default_font = text


static func let_go() -> void:
	ThemeDB.get_default_theme().default_font = ThemeDB.fallback_font
	_headline = null


## Dick und rund, für Überschriften.
static func headline() -> Font:
	if _headline == null:
		_headline = FontVariation.new()
		_headline.base_font = ThemeDB.fallback_font
		_headline.variation_embolden = 1.1
		_headline.spacing_glyph = 2
	return _headline


static func label(text: String, font_size: int, color := Palette.MOON, bold := false) -> Label:
	var made := Label.new()
	made.text = text
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.add_theme_font_size_override("font_size", font_size)
	made.add_theme_color_override("font_color", color)
	if bold:
		made.add_theme_font_override("font", headline())
		made.add_theme_color_override("font_shadow_color", Color(Palette.NIGHT, 0.9))
		made.add_theme_constant_override("shadow_offset_x", 0)
		made.add_theme_constant_override("shadow_offset_y", maxi(font_size / 16, 2))
	return made



## Schrift aus Feuer (0), Eis (1) oder beidem (2): brennende und gefrorene Buchstaben mit passendem Umriss.
static func burn(text: Label, cold := BOTH, outline := 0) -> Label:
	var font_size := text.get_theme_font_size("font_size")
	text.add_theme_color_override("font_color", Color.WHITE)
	text.add_theme_color_override("font_outline_color", Color.BLACK)
	text.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	text.add_theme_constant_override("outline_size", outline if outline > 0 else maxi(font_size / 5, 8))
	_shade(text, SCRIPT, {"cold": cold, "lively": 0.0 if cold == ICE else 1.0, "risse": Stoff.ton("reif")})
	return text


## Rahmen aus Kohle mit Glut (0), aus Eis mit Reif (1) oder beidem (2). heat: wie kräftig der Rand leuchtet.
static func frame(node: Control, cold := BOTH, padding := 28, opacity := 0.92, heat := 0.55, tooth := 16.0) -> void:
	_shade(node, BOARD, {"cold": cold, "heat": heat, "opacity": opacity, "tooth": tooth})
	node.add_theme_stylebox_override("panel", board(padding, tooth))


## Schwarze Fläche, die der Shader ausmalt. Sie ragt über den Rand, damit Flammen und Zapfen Platz haben.
static func board(padding: float, tooth: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color.BLACK
	box.anti_aliasing = false
	box.set_content_margin_all(padding)
	box.set_expand_margin_all(tooth + 4.0)
	return box


static func _shade(node: Control, shader: Shader, values: Dictionary) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = shader
	paint.set_shader_parameter("rauschen", Stoff.mask("rauschen"))
	if shader == BOARD:
		for title: String in ["flammen", "zapfen"]:
			paint.set_shader_parameter(title, Stoff.mask(title))
		for title: String in ["kohle", "reif"]:
			paint.set_shader_parameter(title, Stoff.ton(title))
	for key: String in values:
		paint.set_shader_parameter(key, values[key])
	node.material = paint
	var fit := func() -> void: paint.set_shader_parameter("size", node.size)
	node.resized.connect(fit)
	fit.call()


static func text_scale() -> float:
	return TEXT_SIZES[clampi(Settings.value("anzeige", "schrift", 0), 0, TEXT_SIZES.size() - 1)]


## Kommt mit etwas Schwung herein.
static func pop(node: Control, delay := 0.0) -> void:
	node.modulate.a = 0.0
	node.scale = Vector2.ONE * 0.86
	node.pivot_offset = node.size / 2.0
	node.resized.connect(func() -> void: node.pivot_offset = node.size / 2.0)
	var tween := node.create_tween().set_parallel()
	tween.tween_property(node, "modulate:a", 1.0, 0.18).set_delay(delay)
	tween.tween_property(node, "scale", Vector2.ONE, 0.38).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
