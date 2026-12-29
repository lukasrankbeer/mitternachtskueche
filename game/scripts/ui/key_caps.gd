class_name KeyCaps
extends Control
## Zeichnet die Tasten einer Person als kleine Tastenkappen, beim Controller als Tastenkreuz wie auf dem Joy-Con.

const TALL := 36.0
const FONT_SIZE := 21
const WORDS := [[&"jump", "springen"], [&"power", "Kraft"], [&"grab", "greifen"]]

var tint := Palette.MOON:
	set(value):
		tint = value
		queue_redraw()
var _input: PlayerInput
## In die Mitte statt nach links. Die Breite ist erst nach dem ersten Zeichnen bekannt.
var centered := false
var _wide := 0.0
var _seen := ""


func _init() -> void:
	custom_minimum_size.y = TALL + 6.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_for(input: PlayerInput) -> void:
	var now := "%d %s" % [input.device, input.short_name()] if input != null else ""
	_input = input
	if now != _seen:
		_seen = now
		queue_redraw()


func _draw() -> void:
	if _input == null:
		return
	var from := maxf((size.x - _wide) / 2.0, 0.0) if centered else 0.0
	var x := from
	if _input.device >= 0:
		draw_circle(Vector2(x + 18, 20), 17, Color("34265a"), true, -1.0, true)
		draw_circle(Vector2(x + 18, 20), 10, tint, true, -1.0, true)
		x += 44
	else:
		for action: StringName in [&"up", &"left", &"down", &"right"]:
			x = _cap(_input.label_of(action), x) + 4.0
		x += 4.0
	x = _word("laufen", x)
	for part: Array in WORDS:
		if _input.device >= 0:
			x = _button(_input.button_of(part[0]), x)
		else:
			x = _cap(_input.label_of(part[0]), x) + 6.0
		x = _word(part[1], x)
	if centered and absf(x - 20.0 - from - _wide) > 1.0:
		_wide = x - 20.0 - from
		queue_redraw.call_deferred()


func _word(text: String, x: float) -> float:
	var font := get_theme_default_font()
	draw_string(font, Vector2(x + 2, 27), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(tint, 0.85))
	return x + font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x + 20.0


func _cap(text: String, x: float) -> float:
	var font := get_theme_default_font()
	var wide := maxf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x + 18.0, TALL)
	_plate(Rect2(x, 5, wide, TALL), tint.darkened(0.62))
	_plate(Rect2(x, 1, wide, TALL - 2), tint.darkened(0.12))
	draw_string(font, Vector2(x, 27), text, HORIZONTAL_ALIGNMENT_CENTER, wide, FONT_SIZE, Palette.NIGHT)
	return x + wide


func _plate(area: Rect2, color: Color) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(9)
	draw_style_box(box, area)


## Vier Punkte im Kreuz, die gemeinte Taste leuchtet. Schultertasten und Sticks als beschriftete Kappe.
func _button(which: JoyButton, x: float) -> float:
	var ways := { JOY_BUTTON_A: Vector2.DOWN, JOY_BUTTON_B: Vector2.RIGHT, JOY_BUTTON_X: Vector2.LEFT, JOY_BUTTON_Y: Vector2.UP }
	if not which in ways:
		var names := { JOY_BUTTON_LEFT_SHOULDER: "SL / L", JOY_BUTTON_RIGHT_SHOULDER: "SR / R", JOY_BUTTON_LEFT_STICK: "L-Stick", JOY_BUTTON_RIGHT_STICK: "R-Stick" }
		return _cap(names.get(which, "?"), x) + 6.0
	for button: JoyButton in ways:
		var at: Vector2 = Vector2(x + 20, 20) + ways[button] * 12.0
		draw_circle(at, 7.5 if button == which else 5.0, tint if button == which else Color("54437f"), true, -1.0, true)
	return x + 44.0
