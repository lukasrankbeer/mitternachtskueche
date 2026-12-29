class_name Logo
extends Control
## Schriftzug auf dem Titelbild: zwei Zeilen, jeder Buchstabe tanzt ein wenig. Mond als i-Punkt, Funke und Eiswürfel als ü-Punkte.

const LINES := [["M", "ı", "t", "t", "e", "r", "n", "a", "c", "h", "t", "s", "-"], ["k", "u", "c", "h", "e"]]
const SIZES := [112, 176]
const DEPTH := 9

var _time := 0.0
var _flames: Texture2D
var _cones: Texture2D


func _init() -> void:
	custom_minimum_size = Vector2(800, 345)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint := ShaderMaterial.new()
	paint.shader = load("res://scripts/ui/logo.gdshader")
	paint.set_shader_parameter("rauschen", Stoff.mask("rauschen"))
	paint.set_shader_parameter("risse", Stoff.ton("reif"))
	material = paint
	_flames = Stoff.mask("flammen")
	_cones = Stoff.mask("zapfen")


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var font := Ui.headline()
	var y := 118.0
	for row in 2:
		var letters: Array = LINES[row]
		var font_size: int = SIZES[row]
		var wide := 0.0
		for letter: String in letters:
			wide += font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var x := (size.x - wide) / 2.0
		for i in letters.size():
			var letter: String = letters[i]
			var step := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			var shift := sin(_time * 1.6 + i * 0.7 + row * 2.0) * 3.0
			var turn := sin(i * 2.3 + row) * 0.035 + sin(_time * 1.1 + i) * 0.008
			draw_set_transform(Vector2(x + step / 2.0, y + shift), turn)
			_halo(step, font_size, row == 1, i)
			_letter(font, letter, Vector2(-step / 2.0, 0), font_size, row == 1)
			if letter == "ı":
				_moon(Vector2(0, -font_size * 0.76), font_size * 0.115)
			elif letter == "u":
				_flame(Vector2(-font_size * 0.15, -font_size * 0.68), font_size * 0.12)
				_cube(Vector2(font_size * 0.16, -font_size * 0.7), font_size * 0.18)
			x += step
		y += 186.0
	draw_set_transform(Vector2.ZERO)


## Hinter jedem Feuerbuchstaben lodert es, unter jedem Eisbuchstaben hängen Zapfen.
func _halo(step: float, font_size: int, ice: bool, i: int) -> void:
	if ice:
		var part := Rect2(fmod(i * 0.23, 0.7) * _cones.get_width(), 0, _cones.get_width() * 0.3, _cones.get_height())
		draw_texture_rect_region(_cones, Rect2(-step * 0.42, -4, step * 0.84, font_size * 0.36), part, Color(0.62, 0.88, 0.99, 0.95))
		return
	for layer in 2:
		var slide := fmod(i * 0.31 + layer * 0.17 + _time * (0.035 + layer * 0.02), 0.7)
		var part := Rect2(slide * _flames.get_width(), 0, _flames.get_width() * 0.3, _flames.get_height())
		var tall := font_size * (1.18 - layer * 0.2 + 0.07 * sin(_time * (5.0 + layer) + i * 1.9))
		draw_texture_rect_region(_flames, Rect2(-step * 0.62, -tall, step * 1.24, tall + 6.0), part, [Color(1, 0, 0, 0.8), Color(1, 1, 0, 0.8)][layer])


## Dunkler Umriss, dicke Kante nach unten, helle Vorderseite. Den Farbverlauf malt der Shader auf alles Weiße.
func _letter(font: Font, letter: String, at: Vector2, font_size: int, ice: bool) -> void:
	draw_string_outline(font, at + Vector2(0, DEPTH + 5), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 30, Color(0.102, 0.037, 0.027, 0.55))
	draw_string_outline(font, at + Vector2(0, DEPTH * 0.6), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 24, Color("04182c") if ice else Color("2b0503"))
	for i in range(DEPTH, 0, -1):
		draw_string(font, at + Vector2(0, i), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, (Color("0f4f86").lerp(Color("2f8fcf"), 1.0 - float(i) / DEPTH) if ice else Color("6e1006").lerp(Color("b52a0a"), 1.0 - float(i) / DEPTH)))
	draw_string(font, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 1, 1) if ice else Color.WHITE)


func _moon(at: Vector2, radius: float) -> void:
	draw_circle(at, radius + 7.0, Palette.NIGHT, true, -1.0, true)
	draw_circle(at, radius, Color("fff6c8"), true, -1.0, true)
	draw_circle(at + Vector2(-0.3, 0.25) * radius, radius * 0.26, Color("ddcf96"), true, -1.0, true)
	draw_circle(at + Vector2(0.35, -0.3) * radius, radius * 0.18, Color("ddcf96"), true, -1.0, true)


func _flame(at: Vector2, radius: float) -> void:
	for layer: Array in [[6.0, Palette.NIGHT], [0.0, Color("ff7a1f")], [-radius * 0.45, Color("ffd04a")]]:
		var r: float = radius + layer[0]
		var points := PackedVector2Array()
		for i in 32:
			var angle := TAU * i / 32.0
			var up := maxf(-sin(angle), 0.0)
			points.append(at + Vector2(cos(angle) * r * (1.0 - up * 0.45) + sin(_time * 7.0) * up * up * r * 0.18, sin(angle) * r * (1.0 + up * up * 1.0) + radius * 0.2))
		draw_colored_polygon(points, layer[1])


func _cube(at: Vector2, side: float) -> void:
	for layer: Array in [[7.0, Palette.NIGHT], [0.0, Color("6fd0f5")], [-side * 0.42, Color("d8f7ff")]]:
		var s: float = side + layer[0]
		var box := StyleBoxFlat.new()
		box.bg_color = layer[1]
		box.set_corner_radius_all(int(s * 0.26))
		draw_style_box(box, Rect2(at - Vector2(s, s) / 2.0, Vector2(s, s)))
