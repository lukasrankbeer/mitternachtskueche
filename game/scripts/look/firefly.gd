class_name Firefly
extends Node3D
## Glühwürmchen, das den Weg kennt. Es kommt, wenn jemand ruft, zu Beginn jedes Abschnitts und wenn lange nichts vorangeht
## (außer beim Boss, da stört es).
## Es fliegt immer nur ein Stück voraus und wartet. Rätsel verrät es nicht.

const AHEAD := 3.6
const CALLED := 9.0
const WELCOME := 7.0
## So lange kein Fortschritt, dann kommt es von selbst.
const PATIENCE := 11.0

var room: Level
var _left := WELCOME
var _shown := 0.0
var _time := 0.0
var _wings: Array[Node3D] = []
var _light: OmniLight3D
var _bulb: MeshInstance3D
var _dust: Node3D


static func make(level: Level) -> Firefly:
	var bug := Firefly.new()
	bug.name = "Gluehwuermchen"
	bug.room = level
	return bug


func _ready() -> void:
	add_to_group("ears")
	top_level = true
	var dark := Stoff.paint(Color("4a2a20"), "holz", 0.6)
	_bulb = Shapes.add(self, Shapes.ball(0.13), Shapes.paint(Color("e8ff7a"), 0.4, 4.5), Vector3(0, -0.05, 0.13))
	_bulb.scale = Vector3(0.9, 0.9, 1.3)
	Shapes.add(self, Shapes.ball(0.1), dark, Vector3(0, 0.02, -0.06))
	Shapes.add(self, Shapes.ball(0.085), dark, Vector3(0, 0.07, -0.18))
	for side: float in [-1.0, 1.0]:
		Shapes.add(self, Shapes.ball(0.03), Shapes.paint(Color.WHITE, 0.2, 0.8), Vector3(side * 0.045, 0.1, -0.25))
		Shapes.add(self, Shapes.tube(0.008, 0.008, 0.14), dark, Vector3(side * 0.05, 0.18, -0.2)).rotation.z = -side * 0.4
		var wing := Node3D.new()
		wing.position = Vector3(side * 0.04, 0.1, 0)
		add_child(wing)
		Shapes.add(wing, Shapes.ball(0.17), Shapes.paint(Color(0.85, 0.95, 1.0, 0.45), 0.1, 0.4), Vector3(side * 0.15, 0, 0.05)).scale = Vector3(1, 0.06, 0.55)
		_wings.append(wing)
	for part: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light = OmniLight3D.new()
	_light.light_color = Color("d8ff70")
	_light.omni_range = 3.4
	_light.light_energy = 0.0
	add_child(_light)
	_dust = Sparkle.steady(self, Vector3.ZERO, {"mask": "punkt", "color": Color(1.5, 1.8, 0.6, 0.8), "amount": 18, "life": 1.5, "size": 0.09, "speed": 0.12, "drift": 0.2, "fade_in": 0.1, "add": true})
	scale = Vector3.ONE * 0.01
	hide()


func is_guiding() -> bool:
	return _left > 0.0 or room.guided and room._stuck > PATIENCE and not room.is_done()


func hear(p: Player) -> void:
	if room.camera.stage.is_finite():
		return
	if not visible:
		global_position = p.global_position + Vector3(0, 1.6, 0)
		Sfx.play("stern", -14.0)
	_left = CALLED


## Wohin es zeigt: ein Stück weiter auf dem Weg, von dem aus gerechnet, der weiter hinten ist.
func goal() -> Vector3:
	var least := INF
	var from := Vector3.INF
	for p in room.session.players:
		var at := p.global_position
		if room.route.station_at(at) == Route.NOWHERE:
			continue
		var length := room.route.length_at(at)
		if length < least:
			least = length
			from = at
	if not from.is_finite():
		return Vector3.INF
	var spot := room.route.spot_at(minf(least + AHEAD, room.route.whole_length()))[0]
	if is_nan(spot.y):
		spot.y = from.y
	return spot


func _process(delta: float) -> void:
	_time += delta
	_left = maxf(_left - delta, 0.0)
	var aim := goal() if is_guiding() and not room.camera.stage.is_finite() else Vector3.INF
	_shown = move_toward(_shown, 1.0 if aim.is_finite() else 0.0, delta * 2.0)
	visible = _shown > 0.0
	if not visible:
		return
	scale = Vector3.ONE * maxf(_shown, 0.01) * 1.25
	var beat := 0.65 + 0.35 * sin(_time * 4.0)
	_light.light_energy = 1.6 * _shown * beat
	_bulb.scale = Vector3(0.9, 0.9, 1.3) * (0.9 + beat * 0.2)
	for i in 2:
		_wings[i].rotation.z = sin(_time * 60.0) * 0.7 * (1.0 if i == 0 else -1.0)
	if not aim.is_finite():
		return
	aim += Vector3(sin(_time * 1.7) * 0.35, 1.25 + sin(_time * 2.6) * 0.18, cos(_time * 1.3) * 0.3)
	var way := aim - global_position
	if way.length() > 16.0:
		global_position = aim
	global_position += way * (1.0 - exp(-2.4 * delta))
	if way.slide(Vector3.UP).length() > 0.12:
		rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-7.0 * delta))
