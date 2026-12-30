@tool
class_name Toaster
extends Node3D
## Der Boss: steht neben dem Weg, kündigt jeden Schuss an und hüpft von Platz zu Platz.

enum Mood { ANGRY, WARNING, SLEEPING }

const WARN_TIME := 0.9
## Beide sind gerade unterwegs zu seinem nächsten Platz.
var calm := false

const BODY := Vector3(3.4, 4.6, 6.0)

var slots: Array[ToastSlot] = []
var interval := 3.5
var shots := 1
var active := false
var mood := Mood.ANGRY
var _wait := 0.0
## Wartet weiche Butter, kommt der nächste Schuss gleich. Einmal je Fleck.
var _hurried := false
## Schießt er nur einmal, sind beide abwechselnd dran.
var _turn := 0
var _hop: Tween
var _model: Node3D
var _slit_glow: StandardMaterial3D
var _lever: Node3D
var _lids: Array[Node3D] = []
var _awake: Array[Node3D] = []
var _zzz: Label3D
var _light: OmniLight3D


func _ready() -> void:
	_build()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if mood == Mood.SLEEPING or not active or calm:
		return
	_wait += delta
	var wanted := slots.any(func(s: ToastSlot) -> bool: return s.wants_toast())
	if wanted and not _hurried and mood == Mood.ANGRY:
		_wait = maxf(_wait, interval - WARN_TIME - 0.7)
	_hurried = wanted
	if mood == Mood.ANGRY and _wait >= interval - WARN_TIME:
		mood = Mood.WARNING
		Sfx.play("toaster_warnt")
	elif mood == Mood.WARNING and _wait >= interval:
		mood = Mood.ANGRY
		_wait = 0.0
		_fire()


func _process(_delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	var warning := mood == Mood.WARNING
	_model.position.x = sin(time * 60.0) * 0.06 if warning else 0.0
	_model.scale.y = 1.0 + sin(time * (1.2 if mood == Mood.SLEEPING else 3.0)) * 0.015
	_lever.position.y = 1.2 + (sin(time * 40.0) * 0.12 if warning else 0.0)
	_slit_glow.emission_energy_multiplier = 3.0 if warning else 0.0 if mood == Mood.SLEEPING else 0.8
	_light.light_energy = 4.0 if warning else 0.2 if mood == Mood.SLEEPING else 1.4
	for lid in _lids:
		lid.visible = mood == Mood.SLEEPING
	for part in _awake:
		part.visible = mood != Mood.SLEEPING
	_zzz.visible = mood == Mood.SLEEPING
	_zzz.position.y = 6.0 + sin(time) * 0.3


## Stellt ihn sofort an einen Platz.
func stand_at(place: Vector3) -> void:
	if _hop != null:
		_hop.kill()
	position = place
	mood = Mood.ANGRY
	_wait = 0.0


## In drei Sätzen, auch um die Ecke und auf eine andere Ebene.
func hop_to(place: Vector3) -> void:
	if _hop != null:
		_hop.kill()
	mood = Mood.ANGRY
	_wait = -1.5
	_hop = create_tween()
	var start := position
	for i in 3:
		_hop.tween_callback(_stomp)
		_hop.tween_method(func(part: float) -> void:
			position = start.lerp(place, (i + part) / 3.0) + Vector3.UP * sin(part * PI) * 3.0, 0.0, 1.0, 0.6)


func _stomp() -> void:
	Sfx.play("toaster_huepft")
	SharedCamera.shake(self, 0.45)
	Sparkle.burst(get_parent(), global_position, {"mask": "wolke", "color": Color(0.613, 0.755, 0.837, 0.5), "amount": 24, "life": 0.9, "size": 2.2, "speed": 5.0, "spread": 85.0, "area": Vector3(1.6, 0.1, 2.8), "drag": 4.0, "grow": true})


func fall_asleep() -> void:
	mood = Mood.SLEEPING
	Sfx.play("toaster_schlaeft")


func _fire() -> void:
	Sfx.play("toaster_schiesst")
	Efx.burst(self, "toastschuss", global_position + Vector3.UP * 5.2, 1.3)
	for goal in targets():
		var toast := Toast.new()
		toast.slots = slots
		toast.position = goal
		get_parent().add_child(toast)


## Zielt zuerst auf geschmolzene Butter, sonst auf die Figuren.
func targets() -> Array[Vector3]:
	var goals: Array[Vector3] = []
	for slot in slots:
		if slot.wants_toast():
			goals.append(slot.global_position)
			break
	if goals.size() >= shots:
		return goals
	var people := get_tree().get_nodes_in_group("players")
	_turn += 1
	for i in people.size():
		var p: Player = people[(i + _turn) % people.size()]
		if goals.size() < shots and p.can_act:
			goals.append(_ground_below(p.global_position))
	return goals


func _ground_below(point: Vector3) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.4, point + Vector3.DOWN * 12.0, Block.WORLD_LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return point if hit.is_empty() else hit.position


func _build() -> void:
	_model = Node3D.new()
	add_child(_model)
	var skin := Stoff.paint(Palette.BOSS, "keramik", 3.0, 1.1)
	var chrome := Stoff.paint(Color("a4b7c2"), "metall", 2.0, 0.7, 0.6)
	var dark := Shapes.paint(Palette.FACE)
	Shapes.add(_model, Figure._rounded_box(BODY, 0.7), skin, Vector3(0, 0.4 + BODY.y / 2.0, 0))
	Shapes.add(_model, Shapes.box(Vector3(BODY.x + 0.1, 0.5, BODY.z - 0.8)), chrome, Vector3(0, 0.6, 0))
	_slit_glow = Shapes.paint(Palette.HEAT, 0.6, 0.8)
	for x: float in [-0.7, 0.7]:
		Shapes.add(_model, Shapes.box(Vector3(0.55, 0.12, 4.2)), _slit_glow, Vector3(x, 0.4 + BODY.y, 0))
	for foot: Vector3 in [Vector3(1, 0.2, 2), Vector3(1, 0.2, -2), Vector3(-1, 0.2, 2), Vector3(-1, 0.2, -2)]:
		Shapes.add(_model, Shapes.tube(0.35, 0.45, 0.4), dark, foot)
	var front := BODY.x / 2.0
	for side: float in [-1.0, 1.0]:
		var eye := Shapes.add(_model, Shapes.ball(0.55), Shapes.paint(Palette.MOON, 0.4, 0.35), Vector3(front, 3.6, side * 1.2))
		eye.scale.x = 0.35
		var pupil := Shapes.add(_model, Shapes.ball(0.24), dark, Vector3(front + 0.16, 3.5, side * 1.1))
		pupil.scale.x = 0.4
		_awake.append(pupil)
		var brow := Shapes.add(_model, Shapes.box(Vector3(0.2, 0.22, 1.3)), dark, Vector3(front + 0.15, 4.25, side * 1.2))
		brow.rotation.x = side * -0.4
		_awake.append(brow)
		var lid := Shapes.add(_model, Shapes.ball(0.6), skin, Vector3(front, 3.65, side * 1.2))
		lid.scale.x = 0.45
		_lids.append(lid)
		_lids.append(Shapes.add(_model, Shapes.box(Vector3(0.12, 0.1, 0.95)), dark, Vector3(front + 0.25, 3.45, side * 1.2)))
	Shapes.add(_model, Shapes.box(Vector3(0.2, 0.25, 1.8)), dark, Vector3(front + 0.02, 2.3, 0))
	_lever = Node3D.new()
	_model.add_child(_lever)
	Shapes.add(_lever, Shapes.box(Vector3(0.5, 0.35, 0.9)), chrome, Vector3(0, 1.4, BODY.z / 2.0 + 0.3))
	_light = OmniLight3D.new()
	_light.light_color = Palette.HEAT
	_light.omni_range = 9.0
	_light.position = Vector3(1, BODY.y + 1.5, 0)
	add_child(_light)
	_zzz = Label3D.new()
	_zzz.text = "Z z z"
	_zzz.font_size = 200
	_zzz.pixel_size = 0.008
	_zzz.modulate = Palette.MOON
	_zzz.outline_modulate = Palette.NIGHT
	_zzz.outline_size = 30
	_zzz.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_zzz.visible = false
	add_child(_zzz)
