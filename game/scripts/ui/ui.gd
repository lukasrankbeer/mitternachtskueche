class_name Ui
extends RefCounted
## Schrift, Tafeln und Bewegungen der Oberfläche an einer Stelle, damit alles wie aus einem Guss wirkt.

const GOLD := Color("ffd76a")
const PANEL := Color("1a1230")
const EDGE := Color("6a58a0")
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


static func panel(edge := EDGE, opacity := 0.92, padding := 28) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(PANEL, opacity)
	box.border_color = edge
	box.set_border_width_all(3)
	box.set_corner_radius_all(26)
	box.set_content_margin_all(padding)
	box.shadow_color = Color(0.02, 0.0, 0.06, 0.45)
	box.shadow_size = 18
	box.shadow_offset = Vector2(0, 8)
	box.anti_aliasing_size = 1.5
	return box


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
