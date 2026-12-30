class_name Pace
extends Node
## Hält das Spiel flüssig: Braucht die Grafikkarte zu lange, wird das 3D-Bild gröber gerechnet.
## Jeder Wechsel kostet selbst ein bis zwei Bilder. Feiner wird es darum nur beim Laden eines Abschnitts.
## Schrift und Hinweise bleiben immer scharf. Ferne Lampen gehen aus.

## Bei 60 Bildern bleiben 16,7 ms. Darunter soll genug Luft für Effekte sein.
const TOO_SLOW := 10.5
## So lange soll die Grafikkarte nach einem Wechsel höchstens brauchen.
const GOAL := 9.0
const LOWEST := 0.5
const EVERY := 0.5
## Bilder nach dem Start und nach jedem Wechsel, die nicht zählen.
const SETTLE := 20
## So viele Messungen braucht es, bevor ein Abschnitt als leicht gilt.
const ENOUGH := 20
const SCOUT_STEP := 9.0

## Unter der Blende beim Laden sieht niemand das Bild. Da reicht ein winziges, das keine Grafikkarte überfordert.
const HIDDEN_SCALE := 0.25

## Bleibt über Abschnitte hinweg gültig, damit nicht jeder neu suchen muss. 0: noch nichts gemessen.
static var sharpness := 0.0
## Höchste mittlere Rechenzeit im laufenden Abschnitt und Zahl der Messungen.
static var _peak := 0.0
static var _measured := 0

## Solange der Abschnitt unter der Blende aufgebaut wird.
static var warming := false

var _skip := SETTLE
var _time := 0.0
var _sum := 0.0
var _count := 0
var _screen: RID


static func keep(scene: Node) -> void:
	if Gentle.is_plain():
		for moon: DirectionalLight3D in scene.find_children("*", "DirectionalLight3D", true, false):
			moon.shadow_bias = 0.3
			moon.shadow_normal_bias = 4.0
	for light: Node in scene.find_children("*", "Light3D", true, false):
		if light is OmniLight3D or light is SpotLight3D:
			light.distance_fade_enabled = true
			light.distance_fade_begin = 32.0
			light.distance_fade_length = 6.0
			light.distance_fade_shadow = 36.0
	var pace := Pace.new()
	pace.process_mode = Node.PROCESS_MODE_ALWAYS
	scene.add_child(pace)


func _ready() -> void:
	if sharpness <= 0.0:
		sharpness = LOWEST if Gentle.is_on() else 0.8
	if Gentle.is_on():
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	_screen = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_screen, true)
	if get_parent() is Level:
		if _measured >= ENOUGH:
			sharpness = maxf(sharpness, wanted(sharpness, _peak))
		_peak = 0.0
		_measured = 0
	get_viewport().scaling_3d_scale = sharpness
	Sfx.warm_up()
	if get_parent() is Level:
		warming = DisplayServer.get_name() != "headless"
		if warming:
			Gentle.loading()
			get_tree().create_timer(Gentle.SAFE_AFTER).timeout.connect(Gentle.survived)
			get_viewport().scaling_3d_scale = HIDDEN_SCALE
		_warm_up_effects.call_deferred()


## Zeigt jeden Effekt einmal winzig klein und fliegt unter einer Blende einmal den ganzen Weg ab.
## So baut die Grafikkarte alles beim Laden auf und nicht mitten im Spiel.
func _warm_up_effects() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or DisplayServer.get_name() == "headless":
		warming = false
		return
	var cover := CanvasLayer.new()
	cover.layer = 100
	var night := ColorRect.new()
	night.color = Color("311611")
	night.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.add_child(night)
	add_child(cover)
	var scout := Camera3D.new()
	scout.fov = camera.fov
	scout.attributes = camera.attributes
	add_child(scout)
	scout.global_transform = camera.global_transform
	scout.make_current()
	var from := camera.global_position
	var room := get_parent() as Level
	var stops := room.route.walk(SCOUT_STEP) if room.route != null else PackedVector3Array([Vector3.ZERO, Vector3(0, 0, -20)])
	var back := from - room.camera.focus
	var effects := Array(ResourceLoader.list_directory("res://effects/")).filter(func(file: String) -> bool: return file.ends_with(".efkefc"))
	# Diese Sachen bleiben danach unsichtbar liegen. Wären sie weg, vergäße Godot auch, wie man sie zeichnet.
	var kept := Node3D.new()
	scout.add_child(kept)
	for look: Dictionary in [{"mask": "ring", "flat": true, "grow": true}, {"mask": "wolke", "drag": 1.0, "grow": true}, {"mask": "glitzer", "add": true, "gravity": -4.0},
			{"mask": "punkt", "add": true, "gravity": -7.0}, {"mask": "flocke", "gravity": -7.0}, {"mask": "wolke", "drag": 4.0, "grow": true}]:
		var dust := Sparkle.steady(kept, Vector3(0, 0, -8), look.merged({"amount": 2, "size": 0.01, "life": 0.1, "speed": 0.1}))
		dust.name = "Staub"
	# Der Schmuck der nächsten Stufen erscheint sonst mitten im Spiel zum ersten Mal.
	for p in (get_parent() as Level).session.players:
		for ahead: int in [1, 2]:
			var next := Finery.make(p.kind, mini(Growth.level() + ahead, Growth.TOP), p.figure._flame if p.kind == Player.Kind.FUNKE else p.figure._ice)
			kept.add_child(next)
			next.position = Vector3(p.kind * 2.0 - 1.0, 0, -8)
	# Verstecktes kurz mitzeichnen, nur auf der Grafikkarte. Sonst stockt es, wenn ein Rätsel es zum ersten Mal zeigt.
	var hidden := get_parent().find_children("*", "GeometryInstance3D", true, false).filter(
		func(part: GeometryInstance3D) -> bool: return not part.is_visible_in_tree())
	# Häppchenweise: Alles in einem einzigen Bild dauert auf schwachen Grafikkarten so lange, dass Windows den Treiber abbricht.
	for i in stops.size():
		await get_tree().process_frame
		scout.global_position = stops[i] + back
		for file: String in _share(effects, i, stops.size()):
			Efx.burst(get_parent(), file.trim_suffix(".efkefc"), stops[i] + back - camera.global_basis.z * 12.0, 0.004)
		for part: Variant in _share(hidden, i, stops.size()):
			if is_instance_valid(part):
				RenderingServer.instance_set_visible(part.get_instance(), true)
	await get_tree().process_frame
	for part: Variant in hidden:
		if is_instance_valid(part):
			RenderingServer.instance_set_visible(part.get_instance(), part.is_visible_in_tree())
	get_viewport().scaling_3d_scale = sharpness
	camera.make_current()
	kept.hide()
	kept.reparent(self)
	kept.process_mode = Node.PROCESS_MODE_DISABLED
	scout.queue_free()
	_skip = SETTLE
	warming = false
	var fade := night.create_tween()
	fade.tween_property(night, "modulate:a", 0.0, 0.3)
	fade.tween_callback(cover.queue_free)


## Der i-te von so vielen gleich großen Teilen.
static func _share(all: Array, i: int, parts: int) -> Array:
	return all.slice(all.size() * i / parts, all.size() * (i + 1) / parts)


func _exit_tree() -> void:
	if get_parent() is Level and DisplayServer.get_name() != "headless":
		Gentle.survived()


func _process(delta: float) -> void:
	if _skip > 0:
		_skip -= 1
		return
	var needed := RenderingServer.viewport_get_measured_render_time_gpu(_screen)
	if needed <= 0.0:
		return
	_time += delta
	_sum += needed
	_count += 1
	if _time < EVERY or _count < 5:
		return
	var middle := _sum / _count
	_time = 0.0
	_sum = 0.0
	_count = 0
	_peak = maxf(_peak, middle)
	_measured += 1
	if middle > TOO_SLOW and sharpness > LOWEST:
		sharpness = wanted(sharpness, middle)
		get_viewport().scaling_3d_scale = sharpness
		_peak = 0.0
		_measured = 0
		_skip = SETTLE


## Schärfe, bei der die Grafikkarte ihr Ziel trifft. Die Rechenzeit wächst mit der Zahl der Bildpunkte.
static func wanted(now: float, needed: float) -> float:
	return clampf(floorf(now * sqrt(GOAL / maxf(needed, 0.1)) * 20.0 + 0.001) / 20.0, LOWEST, 1.0)
