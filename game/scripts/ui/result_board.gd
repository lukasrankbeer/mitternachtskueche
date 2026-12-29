class_name ResultBoard
extends PanelContainer
## Tafel am Ziel: Sternenzucker, Zeit, Bestzeit und Ente. Alles kommt nacheinander herein.

const PIP := 54.0


## best: bisherige Bestzeit, 0 wenn es keine gab. time: 0, wenn nicht gemessen wurde.
static func make(stars: Array[bool], time: float, best: float, record: bool, duck: bool) -> ResultBoard:
	var board := ResultBoard.new()
	board.name = "Ergebnis"
	board.add_theme_stylebox_override("panel", Ui.panel(Ui.GOLD, 0.94, 34))
	board.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	board.grow_horizontal = Control.GROW_DIRECTION_BOTH
	board.grow_vertical = Control.GROW_DIRECTION_BEGIN
	board.offset_bottom = -56.0
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 12)
	board.add_child(list)
	list.add_child(Ui.label("Geschafft!", 84, Palette.MOON, true))
	if not stars.is_empty():
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 6)
		list.add_child(row)
		var order := 0
		for have in stars:
			row.add_child(StarPip.make(have, 0.45 + order * 0.11))
			order += 1
		var count := stars.count(true)
		list.add_child(Ui.label("Alle Sternenzucker!" if count == stars.size() else "Sternenzucker  %d von %d" % [count, stars.size()], 34, Ui.GOLD if count == stars.size() else Palette.MOON))
	if time > 0.0:
		var words := "Zeit  %s" % Game.clock(time)
		if record and best > 0.0:
			words += "    Neue Bestzeit!  Vorher %s" % Game.clock(best)
		elif record:
			words += "    Eure erste Bestzeit!"
		elif best > 0.0:
			words += "    Bestzeit  %s" % Game.clock(best)
		list.add_child(Ui.label(words, 34, Ui.GOLD if record else Palette.MOON))
	list.add_child(Ui.label("Quietscheente gefunden" if duck else "Hier versteckt sich noch eine Quietscheente", 28, Color(Palette.MOON, 1.0 if duck else 0.65)))
	list.add_child(Ui.label("Springen: weiter", 26, Color(Palette.COLD, 0.9)))
	return board


## Ein Stern der Reihe. Gesammelte springen herein und klingen.
class StarPip extends Control:
	var have := false
	var delay := 0.0
	var _grow := 0.0

	static func make(found: bool, wait: float) -> StarPip:
		var pip := StarPip.new()
		pip.have = found
		pip.delay = wait
		pip.custom_minimum_size = Vector2(PIP, PIP)
		return pip

	func _ready() -> void:
		if not have:
			return
		var tween := create_tween()
		tween.tween_interval(delay)
		tween.tween_callback(func() -> void: Sfx.play("zaehlen", -6.0))
		tween.tween_method(func(part: float) -> void:
			_grow = part
			queue_redraw(), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _draw() -> void:
		draw_colored_polygon(_star(21.0), Color("3a2c5e"))
		if _grow > 0.0:
			draw_colored_polygon(_star(24.0 * _grow), Color("ffb93f"))
			draw_colored_polygon(_star(17.0 * _grow), Color("ffe07a"))

	func _star(radius: float) -> PackedVector2Array:
		var points := PackedVector2Array()
		for i in 10:
			points.append(size / 2.0 + Vector2.UP.rotated(i * TAU / 10.0) * radius * (1.0 if i % 2 == 0 else 0.55))
		return points
