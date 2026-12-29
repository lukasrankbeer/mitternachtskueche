class_name Pace
extends Node
## Hält das Spiel flüssig: Braucht die Grafikkarte zu lange, wird das 3D-Bild etwas gröber gerechnet, sonst wieder feiner.
## Schrift und Hinweise bleiben immer scharf. Ferne Lampen gehen aus.

## Bei 60 Bildern bleiben 16,7 ms. Darunter soll genug Luft für Effekte sein.
const TOO_SLOW := 10.5
const EASY := 8.0
const ALARM := 12.5
const LOWEST := 0.5
const STEP := 0.05
const EVERY := 0.25

## Bleibt über Abschnitte hinweg gültig, damit nicht jeder neu suchen muss.
static var sharpness := 0.8

var _time := 0.0
var _sum := 0.0
var _count := 0
var _calm := 0
var _screen: RID


static func keep(scene: Node) -> void:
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
	_screen = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_screen, true)
	get_viewport().scaling_3d_scale = sharpness
	Sfx.warm_up()
	if get_parent() is Level:
		_warm_up_effects.call_deferred()


## Zeigt jeden Effekt einmal winzig klein. So baut die Grafikkarte alles beim Laden auf und nicht mitten im Spiel.
func _warm_up_effects() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or DisplayServer.get_name() == "headless":
		return
	var at := camera.global_position - camera.global_basis.z * 12.0
	for file in ResourceLoader.list_directory("res://effects/"):
		if file.ends_with(".efkefc"):
			Efx.burst(get_parent(), file.trim_suffix(".efkefc"), at, 0.004)


func _process(delta: float) -> void:
	var needed := RenderingServer.viewport_get_measured_render_time_gpu(_screen)
	if needed <= 0.0:
		return
	_time += delta
	_sum += needed
	_count += 1
	if _time < EVERY and not (needed > ALARM and _count > 3):
		return
	var next := wanted(sharpness, _sum / _count, needed)
	# Nach unten sofort, nach oben erst nach einer ruhigen Weile. Sonst pendelt das Bild.
	_calm = _calm + 1 if next > sharpness else 0
	if next < sharpness or _calm >= 8:
		_calm = 0
		sharpness = next
		get_viewport().scaling_3d_scale = sharpness
	_time = 0.0
	_sum = 0.0
	_count = 0


## Nächste Schärfe aus mittlerer und letzter Rechenzeit der Grafikkarte in Millisekunden.
static func wanted(now: float, middle: float, latest: float) -> float:
	if latest > ALARM or middle > TOO_SLOW:
		var steps := 1 + int((maxf(latest, middle) - TOO_SLOW) / 2.0)
		return maxf(snappedf(now - STEP * mini(steps, 4), 0.01), LOWEST)
	if middle < EASY:
		return minf(snappedf(now + STEP, 0.01), 1.0)
	return now
