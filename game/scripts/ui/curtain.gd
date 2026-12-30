class_name Curtain
extends CanvasLayer
## Blende zwischen allen Szenen: Ein Kreis schließt sich um die Figuren und öffnet sich wieder, wenn alles geladen ist.
## Läuft als Autoload und zeigt auf Wunsch auch die Bildrate.

const CLOSE_TIME := 0.32
const OPEN_TIME := 0.5
## So lange bleibt der Name des Abschnitts mindestens stehen.
const READ_TIME := 0.8
const SAYINGS: Array[String] = [
	"Quietscheenten verstecken sich gern abseits des Wegs.",
	"Ruft beide gleichzeitig, wenn ihr dicht beieinander steht.",
	"Wer lange stillsteht, schläft ein.",
	"Krümel lassen sich kicken. Auch in Streichholztore.",
	"Dicht beieinander wirkt eure Kraft schneller.",
	"Die Katze tut nichts. Meistens.",
	"Der Dampf trägt nur Eiswürfel. Funke wird davon nass.",
	"Sternenzucker macht euch stärker, nicht dicker.",
	"Nicht jede Tasse ist nur eine Tasse.",
	"Die Riesen verlieren ständig Knöpfe.",
	"Manche Rohre sind verstopft. Manche nicht.",
	"In diesem Haushalt putzt seit März niemand.",
]

static var _node: Curtain
static var busy := false

var _sheet := ColorRect.new()
var _paint := ShaderMaterial.new()
var _words := VBoxContainer.new()
var _small: Label
var _big: Label
var _saying: Label
var _rate: Label


func _init() -> void:
	_node = self
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	Ui.set_up()


func _ready() -> void:
	_paint.shader = load("res://scripts/ui/blende.gdshader")
	_paint.set_shader_parameter("rauschen", Stoff.mask("rauschen"))
	for title: String in ["glut", "reif"]:
		_paint.set_shader_parameter(title, Stoff.ton(title))
	_sheet.material = _paint
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.visible = false
	add_child(_sheet)
	_small = Ui.label("", 34, Ui.GOLD)
	_big = Ui.burn(Ui.label("", 96, Palette.MOON, true))
	# Die Zeile ist so breit wie das Bild, Feuer und Eis sollen sich aber im Wort treffen.
	_big.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_saying = Ui.label("", 30, Color(Palette.MOON, 0.75))
	_words.set_anchors_preset(Control.PRESET_FULL_RECT)
	_words.alignment = BoxContainer.ALIGNMENT_CENTER
	_words.add_theme_constant_override("separation", 10)
	for label: Label in [_small, _saying]:
		label.add_theme_color_override("font_outline_color", Palette.NIGHT)
		label.add_theme_constant_override("outline_size", 14)
	for label: Label in [_small, _big, _saying]:
		_words.add_child(label)
	_words.modulate.a = 0.0
	# Sie liegt immer über allem, auch unsichtbar. Die Maus muss hindurch.
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_words)
	_rate = Ui.label("", 26, Palette.MOON)
	_rate.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_rate.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_rate.offset_top = 6.0
	_rate.add_theme_color_override("font_outline_color", Palette.NIGHT)
	_rate.add_theme_constant_override("outline_size", 8)
	add_child(_rate)
	if DisplayServer.get_name() != "headless":
		Options.apply_window()


## Beim Beenden loslassen, was sonst bis zuletzt im Speicher bliebe.
func _exit_tree() -> void:
	Ui.let_go()
	Shapes.let_go()


func _process(_delta: float) -> void:
	_rate.visible = Settings.value("anzeige", "bildrate", false)
	if _rate.visible:
		_rate.text = "%d Bilder je Sekunde" % Engine.get_frames_per_second()


## Wechselt die Szene. Ohne Bildschirm, also in Tests, sofort.
static func change(path: String, small := "", big := "") -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if not is_instance_valid(_node) or not _node.is_inside_tree() or DisplayServer.get_name() == "headless":
		tree.paused = false
		tree.change_scene_to_file.call_deferred(path)
	elif not busy:
		_node._change(path, small, big)


## Schließt sich kurz, tut im Dunkeln etwas und öffnet sich wieder. Für Wege innerhalb eines Abschnitts.
static func dip(action: Callable) -> void:
	if not is_instance_valid(_node) or not _node.is_inside_tree() or DisplayServer.get_name() == "headless":
		action.call()
	elif not busy:
		_node._dip(action)


func _dip(action: Callable) -> void:
	busy = true
	_words.modulate.a = 0.0
	_sheet.visible = true
	_paint.set_shader_parameter("middle", _middle_of_figures())
	Sfx.play("wusch", -8.0)
	await _move(1.0, 0.0, CLOSE_TIME)
	# Während der Blende kann der Abschnitt verlassen worden sein.
	if action.is_valid():
		action.call()
	for i in 12:
		await get_tree().process_frame
	_paint.set_shader_parameter("middle", _middle_of_figures())
	busy = false
	await _move(0.0, 1.0, OPEN_TIME)
	if not busy:
		_sheet.visible = false


func _change(path: String, small: String, big: String) -> void:
	busy = true
	var tree := get_tree()
	tree.root.gui_disable_input = true
	_small.text = small
	_big.text = big
	_saying.text = SAYINGS.pick_random() if small != "" else ""
	_sheet.visible = true
	_paint.set_shader_parameter("middle", _middle_of_figures())
	Sfx.play("wusch", -10.0)
	await _move(1.0, 0.0, CLOSE_TIME)
	if big != "":
		create_tween().tween_property(_words, "modulate:a", 1.0, 0.15)
		await tree.create_timer(0.15, true, false, true).timeout
	tree.paused = false
	Engine.time_scale = 1.0
	Pace.warming = false
	var since := Time.get_ticks_msec()
	tree.change_scene_to_file(path)
	for i in 3:
		await tree.process_frame
	while Pace.warming or big != "" and Time.get_ticks_msec() - since < READ_TIME * 1000.0:
		await tree.process_frame
	if big != "":
		create_tween().tween_property(_words, "modulate:a", 0.0, 0.15)
		await tree.create_timer(0.15, true, false, true).timeout
	_paint.set_shader_parameter("middle", _middle_of_figures())
	tree.root.gui_disable_input = false
	busy = false
	await _move(0.0, 1.0, OPEN_TIME)
	if not busy:
		_sheet.visible = false


func _move(from: float, to: float, seconds: float) -> void:
	_paint.set_shader_parameter("open", from)
	var tween := create_tween().set_ignore_time_scale()
	tween.tween_method(func(part: float) -> void: _paint.set_shader_parameter("open", part), from, to, seconds) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tween.finished


## Bildpunkt zwischen den Figuren, sonst die Bildmitte. Von 0 bis 1.
func _middle_of_figures() -> Vector2:
	var camera := get_viewport().get_camera_3d()
	var people := get_tree().get_nodes_in_group("players").filter(func(p: Player) -> bool: return not p.fallen)
	if camera == null or people.is_empty():
		return Vector2(0.5, 0.5)
	var sum := Vector2.ZERO
	for p: Player in people:
		var at := p.global_position + Vector3.UP * 0.5
		if camera.is_position_behind(at):
			return Vector2(0.5, 0.5)
		sum += camera.unproject_position(at)
	return (sum / people.size() / get_viewport().get_visible_rect().size).clampf(0.1, 0.9)
