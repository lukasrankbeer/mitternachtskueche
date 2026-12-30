class_name Figure
extends Node3D
## Körper, Gesicht und Licht einer Figur. Zeigt ihren Zustand ohne Anzeige.

const CALL_TIME := 1.2
## So lange ohne Eingabe, dann nickt die Figur ein.
const SLEEP_AFTER := 12.0
## Schneller geht es nur aufwärts, wenn die Figur abspringt.
const JUMP_SPEED := 4.0

enum Mood { NORMAL, POWER, HELPLESS }

## Ein Schritt ist so lang. Danach richten sich Füße, Spuren und Geräusch.
const STRIDE := 0.72

const EFFECTS := { Player.Kind.FUNKE: "funken", Player.Kind.EIS: "frost" }

var mood := Mood.NORMAL
var _body: Node3D
var _face: Node3D
var _eyes: Array[MeshInstance3D] = []
var _brows: Array[MeshInstance3D] = []
var _mouth: MeshInstance3D
var _puddle: MeshInstance3D
var _light: OmniLight3D
var _emitter: Node3D
var _flame: ShaderMaterial
var _ice: ShaderMaterial
var _outline: ShaderMaterial
var _hands: Array[Node3D] = []
var _clap := 0.0
var _walk_time := 0.0
var _idle_time := 9.0
var _call_left := 0.0
var _call: Label3D
var _was_on_floor := true
var _fall_speed := 0.0
var _blink := 2.0
var _trail: Trail
var _wake: Node3D
var _was_wet := false
var _hat: Node3D
var _rest := 0.0
var _dream: Node3D
var asleep := false
var ghost: MeshInstance3D
var _wade := 0.0
var _finery: Finery
var _legs: Node3D
var _feet: Array[Node3D] = []
var _steps := 0
## Läuft dem Tempo hinterher. Der Abstand zeigt, wie hart gerade angelaufen, gebremst oder gewendet wird.
var _flow := Vector3.ZERO
var _tall: Feder
var _tilt: Feder
var _spin: Feder
var _hat_lag: Feder
var _wind: Feder
var _hand_lag: Array[Feder] = []
var _whim := 3.0
var _glance := 0.0
var _slip := 0.0

@onready var player: Player = get_parent()


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	_legs = Node3D.new()
	add_child(_legs)
	var light := player.kind == Player.Kind.FUNKE
	# Funke zuckt und schießt über, Eiswürfel kippt träge und kommt satt zum Stehen.
	_tall = Feder.new(3.6 if light else 4.4, 0.28 if light else 0.36)
	_tilt = Feder.new(2.6 if light else 1.9, 0.38 if light else 0.42)
	_spin = Feder.new(3.4 if light else 2.5, 0.62 if light else 0.7, Vector3(0, PI, 0))
	_hat_lag = Feder.new(2.8, 0.22)
	_wind = Feder.new(1.7, 0.4)
	for i in 2:
		_hand_lag.append(Feder.new(3.6 if light else 2.8, 0.42))
	if player.kind == Player.Kind.FUNKE:
		_build_flame()
	else:
		_build_cube()
	_build_face()
	_build_call()
	_light = OmniLight3D.new()
	_light.position.y = 0.9
	_light.light_color = Palette.HEAT.lightened(0.25) if player.kind == Player.Kind.FUNKE else Palette.COLD
	_light.omni_range = 6.5
	_light.shadow_enabled = not Gentle.is_plain()
	_light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	add_child(_light)
	grow()
	dress()
	_build_life()
	_emitter = Efx.make(self, EFFECTS[player.kind])


func _process(delta: float) -> void:
	_change_mood()
	_turn(delta)
	_bounce(delta)
	_live(delta)
	_call_left = maxf(_call_left - delta, 0.0)
	_call.visible = _call_left > 0.0
	var weak := clampf(player.danger.exposure / Danger.LIMIT, 0.0, 1.0)
	var power := 1.0 if mood == Mood.POWER else 0.0
	_light.light_energy = lerpf(_light.light_energy, lerpf(1.6 + _finery.level * 0.12, 0.25, weak) + power * 1.3, 8.0 * delta)
	if _flame != null:
		_flame.set_shader_parameter("dim", weak)
		_flame.set_shader_parameter("strength", 1.0 + power)
		_outline.set_shader_parameter("strength", 1.0 + power)
	if _ice != null:
		_ice.set_shader_parameter("strength", lerpf(0.34, 0.06, weak) + power * 0.4)
	if _puddle != null:
		_puddle.visible = weak > 0.05
		_puddle.scale = Vector3(1, 1, 1) * (0.4 + weak * 0.6)


## "Hier!" über dem Kopf, auch durch Wände sichtbar. Geht auch hilflos.
func call_out(text := "Hier!") -> void:
	_call.text = text
	_call_left = CALL_TIME
	_clap = 1.0 if text == "Juhu!" else 0.0
	_call.visible = true
	_call.modulate = Palette.HEAT.lightened(0.4) if player.kind == Player.Kind.FUNKE else Palette.COLD
	_call.font_size = 96
	_call.outline_size = 28


## Eine Warnung an den anderen: weiß mit breitem dunklem Rand, lesbar auf jedem Boden.
func warn(text: String) -> void:
	call_out(text)
	_call.modulate = Color.WHITE
	_call.font_size = 128
	_call.outline_size = 56


func _build_call() -> void:
	_call = Label3D.new()
	_call.name = "Ruf"
	_call.text = "Hier!"
	_call.font_size = 96
	_call.outline_size = 28
	_call.pixel_size = 0.006
	_call.modulate = Palette.HEAT.lightened(0.4) if player.kind == Player.Kind.FUNKE else Palette.COLD
	_call.outline_modulate = Palette.NIGHT
	_call.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_call.no_depth_test = true
	_call.position.y = 1.7
	_call.visible = false
	add_child(_call)


func _change_mood() -> void:
	var next := Mood.HELPLESS if player.danger.helpless else Mood.POWER if player.power.is_active() else Mood.NORMAL
	if next == mood:
		return
	if _emitter != null:
		if next == Mood.POWER:
			_emitter.call("play")
		elif mood == Mood.POWER:
			_emitter.call("stop_root")
	mood = next
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_brows[i].visible = mood != Mood.NORMAL
		_brows[i].rotation.z = side * (0.4 if mood == Mood.POWER else -0.4)
		_eyes[i].scale.y = 0.75 if mood == Mood.HELPLESS else 1.0
	_mouth.rotation.z = PI if mood == Mood.HELPLESS else 0.0


func _turn(delta: float) -> void:
	# Beim Laufen in Laufrichtung, im Stehen mit dem Gesicht zur Kamera.
	var to_camera := Player.VIEW_YAW + PI
	var turn := wrapf(atan2(-player.facing.x, -player.facing.z) - to_camera, -PI, PI)
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	_idle_time = 0.0 if speed > 0.3 or mood == Mood.POWER else _idle_time + delta
	var goal := to_camera + (0.0 if _idle_time > 1.2 or mood == Mood.HELPLESS else turn)
	# Immer den kurzen Weg herum
	_spin.at.y = goal + wrapf(_spin.at.y - goal, -PI, PI)
	_body.rotation.y = _spin.follow(Vector3(0, goal, 0), delta).y + _glance
	_legs.rotation.y = _spin.at.y
	if _emitter != null:
		_emitter.position = Vector3(0, 0.5, 0) + player.facing * 0.7


## Der Körper hängt an Federn: Er neigt sich in jede Tempoänderung, staucht sich beim Landen und schwingt nach.
func _bounce(delta: float) -> void:
	var flat := player.velocity.slide(Vector3.UP)
	var speed := flat.length()
	var pace := minf(speed / Player.SPEED, 1.0)
	var on_floor := player.is_on_floor()
	var light := player.kind == Player.Kind.FUNKE
	if on_floor and not _was_on_floor:
		_tall.nudge(Vector3.DOWN * clampf(_fall_speed * (0.6 if light else 0.42), 0.8, 7.0))
		_tilt.nudge(Vector3(randf_range(-0.6, 0.6), 0, randf_range(-1.0, 1.0)) * minf(_fall_speed * 0.12, 1.5))
		_land()
	elif not on_floor and _was_on_floor and player.velocity.y > JUMP_SPEED:
		_tall.nudge(Vector3.UP * (5.5 if light else 3.8))
		_puff(8)
	_fall_speed = maxf(-player.velocity.y, 0.0) if not on_floor else 0.0
	_was_on_floor = on_floor

	_flow = _flow.lerp(flat, 1.0 - exp(-7.0 * delta))
	var pull := (flat - _flow) / Player.SPEED
	var turned := Basis(Vector3.UP, _spin.at.y).inverse()
	var push := turned * pull
	var ahead := turned * flat / Player.SPEED
	var gliding := player.on_ice and on_floor
	_walk_time += delta * speed * PI / STRIDE if on_floor and not gliding else 0.0
	var gait := pace if on_floor and not gliding else 0.0
	# Vorwärts ist -z: Beim Anlaufen nach vorn, beim Bremsen stemmt sich der Körper nach hinten.
	var lean := Vector3(push.z * 0.55 + ahead.z * 0.1, 0, -push.x * 0.6 - ahead.x * 0.08)
	if not on_floor:
		lean.x += clampf(player.velocity.y * 0.018, -0.2, 0.14) * pace
	var tilt := _tilt.follow(lean, delta)
	_body.rotation.x = clampf(tilt.x, -0.6, 0.6)
	# Funke wiegt sich leicht, der Würfel watschelt von Kante zu Kante.
	_body.rotation.z = clampf(tilt.z, -0.6, 0.6) + sin(_walk_time) * (0.05 if light else 0.11) * gait

	var weak := clampf(player.danger.exposure / Danger.LIMIT, 0.0, 1.0)
	var time := Time.get_ticks_msec() / 1000.0
	var breath := sin(time * (1.3 if asleep else 2.4)) * (0.035 if asleep else 0.018) * (1.0 - pace)
	var air := clampf(player.velocity.y * 0.022, -0.12, 0.16) if not on_floor else 0.0
	var stretch := clampf(_tall.follow(Vector3(0, air + breath, 0), delta).y, -0.45, 0.4)
	if not light:
		stretch *= 0.62 # Eis ist hart, es gibt weniger nach
	var tall := (1.0 + stretch) * (1.0 - weak * 0.4) * (1.12 if mood == Mood.POWER else 1.0)
	# Das Volumen bleibt gleich: Wer flacher wird, wird breiter.
	var wide := (1.0 / sqrt(1.0 + stretch)) * (1.0 - weak * 0.12)
	_body.scale = Vector3(wide, tall, wide) * _finery.size()
	var hop := absf(sin(_walk_time)) * gait
	_body.position.y = hop * (0.11 if light else 0.08) + 0.05 * gait + absf(_body.rotation.z) * (0.0 if light else 0.16)
	_move_feet(gait, gliding, on_floor)
	_skid(delta, flat)
	if _hat != null:
		var lag := _hat_lag.follow(Vector3(-push.z, 0, push.x) * 0.9 + Vector3(-stretch * 0.5, 0, 0), delta)
		_hat.rotation = Vector3(clampf(lag.x, -0.5, 0.5), 0, (0.0 if light else -0.16) + clampf(lag.z, -0.5, 0.5))
	if _flame != null:
		# Die Flamme weht hinterher und wird im Sprung lang gezogen.
		var draft := _wind.follow(Vector3(-push.x * 1.1 - ahead.x * 0.22, -player.velocity.y * 0.02, -push.z * 1.1 - ahead.z * 0.3), delta)
		_flame.set_shader_parameter("wind", draft.limit_length(0.65))
		_outline.set_shader_parameter("wind", draft.limit_length(0.65))
	_fidget(delta, speed)


## Echte Schritte: Ein Fuß steht und wandert unter dem Körper nach hinten, der andere schwingt nach vorn.
func _move_feet(gait: float, gliding: bool, on_floor: bool) -> void:
	_legs.scale = Vector3.ONE * _finery.size()
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var rest := Vector3(side * (0.14 if player.kind == Player.Kind.FUNKE else 0.18), 0.055, -0.05)
		var bend := 0.0
		if gait > 0.05:
			var part := fposmod(_walk_time / TAU + 0.5 * i, 1.0)
			var swing := clampf((part - 0.5) * 2.0, 0.0, 1.0)
			var along := lerpf(-1.0, 1.0, part * 2.0) if part < 0.5 else lerpf(1.0, -1.0, smoothstep(0.0, 1.0, swing))
			rest.z += along * 0.17 * gait
			rest.y += sin(swing * PI) * 0.13 * gait
			bend = sin(swing * PI) * -0.7 * gait
		elif gliding:
			rest.z += side * 0.12 * clampf(player.velocity.length() / Player.SPEED, 0.0, 1.0)
		elif not on_floor:
			# Beim Aufsteigen baumeln die Füße, beim Fallen strecken sie sich dem Boden entgegen.
			var up := clampf(player.velocity.y / 6.0, -1.0, 1.0)
			rest += Vector3(0, 0.03 * up, side * 0.1 + 0.08 * up)
			bend = 0.5 * up
		if _slip > 0.0:
			rest.z = -0.2 + side * 0.05
			bend = 0.35
		_feet[i].position = _feet[i].position.lerp(rest, 0.55)
		_feet[i].rotation.x = lerpf(_feet[i].rotation.x, bend, 0.4)
	var now := int(_walk_time / PI)
	if now != _steps:
		_steps = now
		if gait > 0.25 and not player.in_danger:
			_trail.walk(player.global_position, player.facing)
			Sfx.play("schritt", lerpf(-27.0, -20.0, gait))
			if gait > 0.7:
				_puff(2)


## Bremst oder wendet jemand aus vollem Lauf, rutschen die Füße: Funke wirft Funken, Eiswürfel Eisspäne.
func _skid(delta: float, flat: Vector3) -> void:
	_slip = maxf(_slip - delta, 0.0)
	if not player.skidding or player.in_water or not player.can_act:
		return
	if _slip <= 0.0:
		var hot := player.kind == Player.Kind.FUNKE
		Sparkle.burst(player, player.global_position + flat.normalized() * 0.25 + Vector3.UP * 0.06, {
			"mask": "wolke" if hot else "flocke", "color": Color(1.0, 0.5, 0.2, 0.45) if hot else Color(0.75, 0.94, 1.0, 0.8),
			"amount": 7, "life": 0.45, "size": 0.4 if hot else 0.16, "speed": 2.4, "spread": 45.0, "drag": 3.5, "area": Vector3(0.15, 0.02, 0.15), "grow": hot})
		Sfx.play("schritt", -14.0)
	_slip = 0.14


## Rempler vom anderen.
func bump(push: Vector3) -> void:
	var way := Basis(Vector3.UP, _spin.at.y).inverse() * push
	_tilt.nudge(Vector3(way.z, 0, -way.x) * 0.9)
	_tall.nudge(Vector3.DOWN * 1.5)


## Kleine Launen im Stehen: umsehen, wippen, aufflackern, schütteln.
func _fidget(delta: float, speed: float) -> void:
	_glance = move_toward(_glance, 0.0, delta * 0.25) if speed < 0.3 else move_toward(_glance, 0.0, delta * 6.0)
	_whim -= delta
	if _whim > 0.0 or speed > 0.3 or asleep or mood != Mood.NORMAL:
		return
	_whim = randf_range(1.8, 4.5)
	match randi() % 3:
		0: _glance = randf_range(-0.5, 0.5)
		1: _tall.nudge(Vector3.UP * (3.4 if player.kind == Player.Kind.FUNKE else 2.2))
		2: _tilt.nudge(Vector3(0, 0, randf_range(1.2, 2.2) * (1.0 if randf() < 0.5 else -1.0)))


## Leuchtender Umriss hinter Wänden und Tassen, damit man sich nie aus den Augen verliert.
func _build_ghost() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = load("res://scripts/look/durchblick.gdshader")
	paint.render_priority = 100
	paint.set_shader_parameter("color", Color("ff8a2a") if player.kind == Player.Kind.FUNKE else Color("5cc8ff"))
	paint.set_shader_parameter("cube", player.kind == Player.Kind.EIS)
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * 1.5
	ghost = Shapes.add(self, sheet, paint, Vector3(0, 0.52, 0))
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Alles, was die Figur lebendig macht: Glut oder Kältehauch, Spuren, Falter.
func _build_life() -> void:
	_trail = Trail.make(player)
	add_child(_trail)
	if player.kind == Player.Kind.FUNKE:
		_wake = Efx.steady(self, "aura_funke")
		for i in 2:
			add_child(Moth.new())
	else:
		_wake = Efx.steady(self, "aura_eis")
	_build_ghost()
	for part in find_children("*", "GeometryInstance3D", true, false):
		(part as GeometryInstance3D).layers = 2
	for part in player.get_node("Shadow").get_children() + [player.get_node("Shadow")]:
		(part as GeometryInstance3D).layers = 2


## Zieht an, was zur jetzigen Stufe gehört.
func grow() -> void:
	if _finery != null:
		_finery.queue_free()
	_finery = Finery.make(player.kind, Growth.level(), _flame if player.kind == Player.Kind.FUNKE else _ice)
	_body.add_child(_finery)
	_light.omni_range = 6.0 + _finery.level * 0.5


## Setzt den gewählten Hut auf.
func dress() -> void:
	if _hat != null:
		_hat.queue_free()
		_hat = null
	if Hats.worn() == Hats.Kind.NONE:
		return
	_hat = Hats.build(Hats.worn())
	_hat.position = Vector3(0, 0.88, 0.02) if player.kind == Player.Kind.FUNKE else Vector3(0.1, 0.74, 0.05)
	_hat.rotation.z = 0.0 if player.kind == Player.Kind.FUNKE else -0.16
	_hat.scale = Vector3.ONE * (0.95 if player.kind == Player.Kind.FUNKE else 1.15)
	_body.add_child(_hat)
	for part in _hat.find_children("*", "GeometryInstance3D", true, false):
		(part as GeometryInstance3D).layers = 2
		(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Wer lange nichts tut, schläft ein und träumt Blasen. Jede Eingabe weckt.
func _doze(delta: float) -> void:
	var busy := player.velocity.length() > 0.3 or mood != Mood.NORMAL or _call_left > 0.0 or not player.is_on_floor() \
		or player.wish_direction().length() > 0.1
	var before := _rest
	_rest = 0.0 if busy else _rest + delta
	if asleep and busy:
		asleep = false
		_tall.nudge(Vector3.DOWN * 4.0)
		if _dream != null:
			_dream.call("stop_root")
	elif not asleep and _rest >= SLEEP_AFTER:
		asleep = true
		if _dream == null:
			_dream = Efx.make(self, "zzz")
		if _dream != null:
			_dream.call("play")
	if asleep and fmod(_rest, 5.0) < fmod(before, 5.0):
		Sfx.play("schnarchen", -16.0)


## Spritzer beim Hineinfallen und beim Waten.
func _splash(delta: float) -> void:
	var speed := player.velocity.slide(Vector3.UP).length()
	_wade = _wade - delta if player.in_water and speed > 0.8 else maxf(_wade, 0.2)
	if player.in_water and not _was_wet:
		Efx.burst(player, "spritzer", player.global_position, 1.15)
		Sfx.play("platsch", -4.0)
	elif player.in_water and _wade <= 0.0:
		_wade = 0.4
		Efx.burst(player, "spritzer", player.global_position + player.facing * 0.3, 0.5)
	_was_wet = player.in_water


func _live(delta: float) -> void:
	_finery.show_shield(player.has_shield())
	_splash(delta)
	_doze(delta)
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.2, 4.5)
	if mood != Mood.HELPLESS:
		for eye in _eyes:
			eye.scale.y = 0.1 if _blink < 0.0 or asleep else 1.0
	_look_around(delta)
	_move_hands(delta)


## Die Augen wandern zum Partner, im Sprung staunt der Mund.
func _look_around(delta: float) -> void:
	var goal := Vector3.ZERO
	for p: Player in get_tree().get_nodes_in_group("players"):
		if p != player and not p.fallen:
			var way := _body.global_basis.orthonormalized().inverse() * (p.global_position - player.global_position)
			if way.length() < 9.0:
				goal = Vector3(clampf(way.x * 0.02, -0.02, 0.02), clampf(way.y * 0.02, -0.015, 0.02), 0)
	for eye in _eyes:
		var glint := eye.get_child(0) as Node3D
		glint.position = glint.position.lerp(Vector3(0.018, 0.04, -0.036) + goal, minf(6.0 * delta, 1.0))
	var amazed := not player.is_on_floor() or _call_left > 0.6
	_mouth.scale = _mouth.scale.lerp(Vector3(0.8, 1.7, 1.0) if amazed else Vector3(0.7, 0.35, 1.0) if asleep else Vector3.ONE, minf(14.0 * delta, 1.0))


## Die Hände schweben neben dem Körper: Sie pendeln beim Laufen, winken beim Rufen und strecken sich bei Kraft nach vorn.
func _move_hands(delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	var pace := minf(player.velocity.slide(Vector3.UP).length() / Player.SPEED, 1.0)
	for i in _hands.size():
		var side := -1.0 if i == 0 else 1.0
		var rest := Vector3(side * 0.47, 0.32 + sin(time * 2.2 + i) * 0.015, -0.06)
		if mood == Mood.HELPLESS:
			rest = Vector3(side * 0.42, 0.62 + sin(time * 9.0 + i * PI) * 0.07, -0.12)
		elif mood == Mood.POWER:
			rest = Vector3(side * 0.22, 0.42 + sin(time * 26.0 + i) * 0.015, -0.58)
		elif player.carrying != null:
			rest = Vector3(side * 0.36, 0.95, -0.05)
		elif _call_left > 0.0 and _clap > 0.0:
			rest = Vector3(side * 0.4, 0.95 + absf(sin(time * 12.0)) * 0.12, -0.1)
		elif _call_left > 0.0 and i == 1:
			rest = Vector3(0.5 + sin(time * 16.0) * 0.1, 0.88, -0.1)
		elif not player.is_on_floor() and player.is_physics_processing():
			rest = Vector3(side * 0.52, 0.66 if player.velocity.y > 0.0 else 0.78, -0.02)
		elif asleep:
			rest = Vector3(side * 0.36, 0.17, -0.2)
		else:
			rest.z += sin(_walk_time + i * PI) * 0.24 * pace
			rest.y += absf(cos(_walk_time + i * PI)) * 0.06 * pace
		# Tempoänderungen reißen an den Händen, sie kommen erst danach wieder nach.
		var pull := _body.basis.orthonormalized().inverse() * (player.velocity.slide(Vector3.UP) - _flow)
		_hand_lag[i].nudge((-pull + Vector3.DOWN * player.velocity.y * 0.25) * 1.6 * delta * TAU)
		_hands[i].position = _hand_lag[i].follow(rest, delta)


func _puff(many: int) -> void:
	if player.in_water:
		return
	if many > 4:
		Efx.burst(player, "staub", player.global_position)
	else:
		Sparkle.burst(player, player.global_position + Vector3.UP * 0.08, {"mask": "wolke", "color": Color(0.691, 0.816, 0.889, 0.3), "amount": many, "life": 0.55, "size": 0.55, "speed": 1.4, "spread": 80.0, "drag": 3.0, "area": Vector3(0.15, 0.02, 0.15), "grow": true})


func _land() -> void:
	if _fall_speed < 2.0:
		return
	_puff(10)
	get_tree().call_group("crumbs", "quake", player.global_position, _fall_speed * (0.16 if player.kind == Player.Kind.FUNKE else 0.3))
	Sfx.play("landen", -12.0)
	Sparkle.ring(player, player.global_position, Color(Palette.HEAT, 0.5) if player.kind == Player.Kind.FUNKE else Color(Palette.COLD, 0.5), 1.8)
	if _fall_speed > 9.0:
		SharedCamera.shake(self, 0.3)
		if player.input != null:
			player.input.rumble(0.35, 0.12)


func _build_flame() -> void:
	_flame = ShaderMaterial.new()
	_flame.shader = load("res://scripts/look/flame.gdshader")
	_flame.set_shader_parameter("rauschen", Stoff.mask("rauschen"))
	_outline = ShaderMaterial.new()
	_outline.shader = load("res://scripts/look/kontur_flamme.gdshader")
	_flame.next_pass = _outline
	var profile := PackedVector2Array([
		Vector2(0.0, 0.04), Vector2(0.17, 0.05), Vector2(0.29, 0.13), Vector2(0.355, 0.27), Vector2(0.345, 0.42),
		Vector2(0.28, 0.57), Vector2(0.2, 0.7), Vector2(0.13, 0.83), Vector2(0.075, 0.96), Vector2(0.03, 1.07), Vector2(0.0, 1.15)])
	_add(_body, _lathe(_smooth(profile)), _flame, Vector3.ZERO)
	_build_feet(Color("5a2620"), "glut")


func _build_feet(color: Color, stuff: String) -> void:
	for side: float in [-1.0, 1.0]:
		var foot := Node3D.new()
		foot.position = Vector3(side * 0.16, 0.055, -0.05)
		_legs.add_child(foot)
		_add(foot, _ball(Vector3(0.12, 0.075, 0.16)), Stoff.paint(color, stuff, 0.5, 0.8), Vector3(0, 0, -0.02))
		_feet.append(foot)


func _build_cube() -> void:
	_ice = ShaderMaterial.new()
	_ice.shader = load("res://scripts/look/eiswuerfel.gdshader")
	_ice.set_shader_parameter("rauschen", Stoff.mask("rauschen"))
	_ice.set_shader_parameter("relief", Stoff.relief("eis"))
	_outline = ShaderMaterial.new()
	_outline.shader = Stoff.OUTLINE
	_outline.set_shader_parameter("color", Color("0b3a63"))
	_outline.set_shader_parameter("pixels", 3.5)
	_ice.next_pass = _outline
	_add(_body, _rounded_box(Vector3(0.66, 0.66, 0.6), 0.1), _ice, Vector3(0, 0.43, 0))
	_build_feet(Color("2d76a8"), "eis")
	var disc := CylinderMesh.new()
	disc.top_radius = 0.6
	disc.bottom_radius = 0.65
	disc.height = 0.03
	disc.radial_segments = 32
	_puddle = _add(self, disc, _plain(Color("6cbfe8")), Vector3(0, 0.03, 0))
	_puddle.visible = false


## Weiche Rundung durch die Stützpunkte.
static func _smooth(points: PackedVector2Array) -> PackedVector2Array:
	var fine := PackedVector2Array()
	for i in points.size() - 1:
		for step in 4:
			var at := points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, points.size() - 1)], step / 4.0)
			fine.append(Vector2(maxf(at.x, 0.0), at.y))
	fine.append(points[-1])
	return fine


func _build_face() -> void:
	_face = Node3D.new()
	var flame := player.kind == Player.Kind.FUNKE
	_face.position = Vector3(0, 0.36, -0.33) if flame else Vector3(0, 0.46, -0.3)
	_body.add_child(_face)
	var dark := _plain(Palette.FACE)
	var white := _plain(Color.WHITE)
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for side: float in [-1.0, 1.0]:
		var eye := _add(_face, _ball(Vector3(0.068, 0.1, 0.038)), dark, Vector3(side * 0.13, 0.04, 0.02 if flame else 0.0))
		_add(eye, _ball(Vector3(0.025, 0.031, 0.012)), white, Vector3(0.018, 0.04, -0.036))
		_add(eye, _ball(Vector3(0.011, 0.013, 0.008)), white, Vector3(-0.02, -0.035, -0.035))
		_eyes.append(eye)
		var bar := BoxMesh.new()
		bar.size = Vector3(0.13, 0.03, 0.03)
		var brow := _add(_face, bar, dark, Vector3(side * 0.13, 0.18, 0.04 if flame else -0.01))
		brow.visible = false
		_brows.append(brow)
		var blush := _plain(Color(1.0, 0.24, 0.12) if flame else Color(0.98, 0.5, 0.68))
		blush.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		blush.albedo_color.a = 0.42
		var cheek := _add(_face, _ball(Vector3(0.05, 0.03, 0.012)), blush, Vector3(side * 0.225, -0.06, 0.06 if flame else -0.002))
		cheek.rotation.y = side * -0.55 if flame else 0.0
		var glove := _plain(Color("ffb347") if flame else Color("d6f5ff"))
		glove.emission_enabled = true
		glove.emission = Palette.HEAT if flame else Palette.COLD
		glove.emission_energy_multiplier = 0.45 if flame else 0.2
		var hand := Node3D.new()
		hand.position = Vector3(side * 0.47, 0.32, -0.06)
		_body.add_child(hand)
		_add(hand, _ball(Vector3(0.095, 0.095, 0.095)), glove, Vector3.ZERO)
		_add(hand, _ball(Vector3(0.04, 0.05, 0.04)), glove, Vector3(-side * 0.07, 0.06, -0.03))
		_hands.append(hand)
	var smile := PackedVector2Array()
	for i in 9:
		var angle := PI + PI * i / 8.0
		smile.append(Vector2(cos(angle) * 0.062, sin(angle) * 0.056))
	_mouth = _add(_face, _flat(smile), dark, Vector3(0, -0.09, -0.035))


static func _add(parent: Node3D, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	# Das eigene Licht sitzt in der Figur, der runde Schatten darunter genügt.
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


static func _plain(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.6
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


static func _ball(radii: Vector3) -> Mesh:
	return _shaped(SphereMesh.new(), func(p: Vector3) -> Vector3: return p * 2.0 * radii)


static func _rounded_box(size: Vector3, radius: float) -> Mesh:
	var box := BoxMesh.new()
	box.subdivide_width = 10
	box.subdivide_height = 10
	box.subdivide_depth = 10
	box.size = size
	var inner := size / 2.0 - Vector3.ONE * radius
	return _shaped(box, func(p: Vector3) -> Vector3:
		var core := p.clamp(-inner, inner)
		return core + (p - core).normalized() * radius)


static func _shaped(source: PrimitiveMesh, move: Callable) -> Mesh:
	var tool := SurfaceTool.new()
	var arrays := source.get_mesh_arrays()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		tool.add_vertex(move.call(arrays[Mesh.ARRAY_VERTEX][index]))
	tool.generate_normals()
	return tool.commit()


static func _lathe(profile: PackedVector2Array) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	const SIDES := 40
	for i in profile.size() - 1:
		for s in SIDES:
			var a := TAU * s / SIDES
			var b := TAU * (s + 1) / SIDES
			var p := [
				Vector3(cos(a) * profile[i].x, profile[i].y, sin(a) * profile[i].x),
				Vector3(cos(b) * profile[i].x, profile[i].y, sin(b) * profile[i].x),
				Vector3(cos(b) * profile[i + 1].x, profile[i + 1].y, sin(b) * profile[i + 1].x),
				Vector3(cos(a) * profile[i + 1].x, profile[i + 1].y, sin(a) * profile[i + 1].x)]
			for corner: int in [0, 1, 2, 0, 2, 3]:
				tool.add_vertex(p[corner])
	tool.generate_normals()
	return tool.commit()


static func _flat(points: PackedVector2Array) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, points.size() - 1):
		for corner: int in [0, i, i + 1]:
			tool.set_normal(Vector3.FORWARD)
			tool.add_vertex(Vector3(points[corner].x, points[corner].y, 0))
	return tool.commit()
