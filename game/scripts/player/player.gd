class_name Player
extends CharacterBody3D
## Laufen, Springen und Hochziehen. Der Ursprung liegt an den Füßen.

enum Kind { FUNKE, EIS }

## Die Kamera schaut gerade den Weg entlang: "Stick oben" heißt geradeaus, rechts heißt rechts.
const VIEW_YAW := 0.0
const SPEED := 5.0
const DANGER_SPEED_FACTOR := 0.25
const GRAVITY := 26.0
const JUMP_HEIGHT := 1.2
const LEDGE_HEIGHT := 1.0
const PULL_UP_TIME := 0.25
const COYOTE_TIME := 0.12
const JUMP_BUFFER := 0.12
## Am Scheitel schwebt man kurz, danach geht es schneller hinunter als hinauf.
const HANG_SPEED := 1.6
const HANG := 0.5
const FALL := 1.35
const FALL_LIMIT := 18.0
## Losgelassene Sprungtaste: der Sprung endet früher.
const CUT := 2.6
## Alles in Metern je Sekunde im Quadrat. Funke ist leicht und wendig, Eiswürfel schwer und rutschig.
const RUN_UP := 30.0
const BRAKE: Array[float] = [42.0, 26.0]
const TURN: Array[float] = [52.0, 36.0]
## Ein Treffer stößt zurück, wirft aber niemanden über die nächste Kante.
const STUN_BRAKE := 48.0
const AIR_GRIP := 24.0
const AIR_DRAG := 16.0
const ICE_GRIP := 9.0
const WEIGHT: Array[float] = [0.7, 1.4]
## So nah rempeln sich die beiden an.
const BODY_REACH := 0.72
const LIFT_SPEED := 5.0
const RADIUS := 0.35

@export var kind := Kind.FUNKE

var input: PlayerInput
var facing := Vector3.FORWARD
var can_act := true
## Steht in Wasser (Funke) oder auf Hitze (Eiswürfel).
var in_danger := false
var on_ice := false
var in_water := false
var danger := Danger.new()
## Abgestürzt und gerade nicht im Raum.
var fallen := false
## Höhe, bis zu der Dampf trägt. NAN: kein Dampf.
var lift_to := NAN
## Begrenzt den Laufwunsch, zum Beispiel am Bildrand: func(player, wish) -> Vector3
var move_filter: Callable

## Trägt gerade diesen Mais.
## Maiskorn oder Schlüssel.
var carrying: Node3D
## Hält etwas Schweres fest und läuft deshalb nicht selbst. Wird jedes Bild neu gesetzt.
var anchored := false
## So lange noch benommen, zum Beispiel vom Toast getroffen.
var stunned := 0.0
## So lange kann keine Gefahr mehr treffen.
var guarded := 0.0

## So lange lädt der Schild noch.
var shield_wait := 0.0

## Bremst oder wendet gerade so hart, dass die Füße rutschen.
var skidding := false

var _air_time := 0.0
var _own_jump := false
var _wish := Vector3.ZERO
## Solange jemand drückt, halten die Füße schlechter.
var _pushed := 0.0
var _bumped := 0.0
var _jump_wish := 1.0
var _pull_from := Vector3.ZERO
var _pull_to := Vector3.ZERO
var _pull_time := -1.0
var _pull_length := PULL_UP_TIME

@onready var shadow: MeshInstance3D = $Shadow
@onready var power: PowerUser = $Power
@onready var figure: Figure = $Figure


func _physics_process(delta: float) -> void:
	stunned = maxf(stunned - delta, 0.0)
	guarded = maxf(guarded - delta, 0.0)
	shield_wait = maxf(shield_wait - delta, 0.0)
	_sense()
	if input != null and input.take_pressed(&"grab") and can_act:
		_grab_or_drop()
	if input != null and input.take_pressed(&"call"):
		figure.call_out()
		Sfx.play("ruf_funke" if kind == Kind.FUNKE else "ruf_eis", -4.0)
		get_tree().call_group("ears", "hear", self)
	if _pull_time >= 0.0:
		_continue_pull_up(delta)
	else:
		_walk(delta)
	_place_shadow()
	RenderingServer.global_shader_parameter_set(&"funke_ort" if kind == Kind.FUNKE else &"eis_ort", global_position)


## Setzt die Figur um und vergisst jede Bewegung.
func place(at: Vector3) -> void:
	position = at
	velocity = Vector3.ZERO
	_pull_time = -1.0
	_jump_wish = 1.0
	reset_physics_interpolation()


## Wirft die Figur hoch, zum Beispiel wenn unter ihr Mais ploppt.
func launch(height: float) -> void:
	_pull_time = -1.0
	velocity.y = _lift_off(height)
	_own_jump = false
	_air_time = 1.0
	_jump_wish = 1.0


## Anfangstempo für diese Höhe. Rechnet das Schweben am Scheitel mit ein.
static func _lift_off(height: float) -> float:
	return sqrt(maxf(2.0 * GRAVITY * height - HANG_SPEED * HANG_SPEED * (1.0 / HANG - 1.0), 1.0))


func stun(seconds: float, push: Vector3) -> void:
	stunned = seconds
	velocity += push
	drop()
	if input != null:
		input.rumble(0.7, 0.25)


## Ab Stufe 3 fängt der Schild einen Treffer ab und lädt dann neu.
func blocks_hit() -> bool:
	if not has_shield():
		return false
	shield_wait = Growth.SHIELD_TIME
	guarded = Hazard.GUARD
	Sfx.play("schild")
	Efx.burst(self, "rettung", global_position)
	figure.call_out("Puh!")
	return true


func has_shield() -> bool:
	return Growth.has_shield() and shield_wait <= 0.0


func drop() -> void:
	if carrying != null:
		carrying.put_down()


## Wohin die Person gerade steuert, in Weltrichtung.
func wish_direction() -> Vector3:
	var stick := input.move() if input != null else Vector2.ZERO
	return Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, VIEW_YAW)


func _grab_or_drop() -> void:
	if carrying != null:
		drop()
		return
	for key: LostKey in get_tree().get_nodes_in_group("keys"):
		if key.can_be_taken_by(self):
			key.pick_up(self)
			return
	for thing: Node in get_tree().get_nodes_in_group("things"):
		if thing is Corn and thing.can_be_taken_by(self):
			thing.pick_up(self)
			return


## Fragt die Dinge im Raum, worin oder worauf die Figur steht.
func _sense() -> void:
	in_danger = false
	on_ice = false
	in_water = false
	lift_to = NAN
	for thing: Thing in get_tree().get_nodes_in_group("things"):
		if thing.touches(global_position):
			in_danger = in_danger or thing.hurts(kind)
			in_water = in_water or thing.reaction.state == Reaction.State.WATER
			on_ice = on_ice or thing.reaction.state == Reaction.State.ICE
		if thing.lifts(global_position, kind):
			lift_to = thing.steam_top()


## Gleitet ohne eigenes Zutun an eine Stelle.
func glide_to(goal: Vector3, seconds: float) -> void:
	_pull_from = global_position
	_pull_to = goal
	_pull_time = 0.0
	_pull_length = seconds


func is_gliding() -> bool:
	return _pull_time >= 0.0


func _walk(delta: float) -> void:
	var wish := Vector3.ZERO
	var jump_pressed := input != null and input.take_pressed(&"jump")
	if can_act and input != null:
		wish = wish_direction() * SPEED
		if wish.length() > 0.1:
			facing = wish.normalized()
		if in_danger:
			wish *= DANGER_SPEED_FACTOR
		if move_filter.is_valid():
			wish = move_filter.call(self, wish)
		if anchored:
			wish = Vector3.ZERO
			jump_pressed = false
		_jump_wish = 0.0 if jump_pressed else _jump_wish + delta

	anchored = false
	_wish = wish
	_shove(delta)
	var flat := Vector3(velocity.x, 0, velocity.z)
	skidding = is_on_floor() and flat.length() > 2.6 and wish.dot(flat) <= 0.0
	flat = flat.move_toward(wish, _grip(flat, wish) * delta)
	velocity.x = flat.x
	velocity.z = flat.z

	_air_time = 0.0 if is_on_floor() else _air_time + delta
	if not is_nan(lift_to):
		velocity.y = clampf((lift_to - global_position.y) * 10.0, -LIFT_SPEED, LIFT_SPEED)
	else:
		velocity.y = maxf(velocity.y - _weight_now() * delta, -FALL_LIMIT)
		if can_act and not in_danger and _jump_wish <= JUMP_BUFFER and _air_time <= COYOTE_TIME:
			velocity.y = _lift_off(JUMP_HEIGHT)
			Sfx.play("sprung", -8.0)
			_own_jump = true
			_jump_wish = 1.0
			_air_time = 1.0
	move_and_slide()
	if can_act and wish.length() > 0.1 and is_on_wall() and get_wall_normal().dot(facing) < -0.5:
		_try_pull_up()


## Wie schnell die Füße das Tempo ändern können: Anlaufen, Bremsen und Wenden fühlen sich verschieden an.
func _grip(flat: Vector3, wish: Vector3) -> float:
	if stunned > 0.0:
		return STUN_BRAKE
	if not is_on_floor():
		return AIR_GRIP if wish.length() > 0.1 else AIR_DRAG
	if on_ice:
		return ICE_GRIP
	if wish.length() < 0.1:
		return BRAKE[kind] * (0.25 if _pushed > 0.0 else 1.0)
	return lerpf(TURN[kind], RUN_UP, clampf(0.5 + 0.5 * flat.normalized().dot(wish.normalized()), 0.0, 1.0)) if flat.length() > 0.5 else RUN_UP


func _weight_now() -> float:
	if is_on_floor():
		_own_jump = false
	if _own_jump and velocity.y > HANG_SPEED and input != null and not input.held(&"jump"):
		return GRAVITY * CUT
	if absf(velocity.y) <= HANG_SPEED and not is_on_floor():
		return GRAVITY * HANG
	return GRAVITY * (FALL if velocity.y < 0.0 else 1.0)


## Die beiden sind Körper, keine Geister: Wer in den anderen läuft, schiebt ihn und wird selbst gebremst.
## Der schwere Eiswürfel schiebt mehr, als er geschoben wird.
func _shove(delta: float) -> void:
	_bumped = maxf(_bumped - delta, 0.0)
	_pushed = maxf(_pushed - delta, 0.0)
	for other: Player in get_tree().get_nodes_in_group("players"):
		if other == self or other.fallen or fallen or is_gliding() or other.is_gliding():
			continue
		var way := global_position - other.global_position
		if absf(way.y) > 0.8:
			continue
		way.y = 0.0
		var deep := BODY_REACH - way.length()
		if deep <= 0.0:
			continue
		var out := way.normalized() if way.length() > 0.02 else Vector3.RIGHT * (1.0 if kind == Kind.EIS else -1.0)
		var closing := maxf((other.velocity - velocity).slide(Vector3.UP).dot(out), 0.0)
		if closing < 0.4 and velocity.slide(Vector3.UP).length() < 0.4:
			continue
		_pushed = 0.1
		var share := WEIGHT[other.kind] / (WEIGHT[0] + WEIGHT[1])
		velocity += out * (closing * share * 14.0 + deep * 60.0 * share) * delta
		# Wer weiter will, gleitet seitlich vorbei. Beide weichen in dieselbe Drehrichtung aus und versperren sich nie den Weg.
		if _wish.length() > 0.1 and _wish.dot(out) < 0.0:
			var turn := 1.0 if way.cross(velocity - other.velocity).y >= 0.0 else -1.0
			velocity += Vector3.UP.cross(out) * turn * 34.0 * share * delta
		if closing > 3.0 and _bumped <= 0.0:
			_bumped = 0.5
			figure.bump(out * closing)
			if kind == Kind.EIS:
				Sfx.play("landen", -16.0)


func _try_pull_up() -> void:
	var into_wall := -get_wall_normal()
	into_wall.y = 0.0
	var over := global_position + into_wall.normalized() * (RADIUS + 0.3)
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(
		over + Vector3.UP * (LEDGE_HEIGHT + 0.05), over + Vector3.UP * 0.1, Block.WORLD_LAYER)
	var hit := space.intersect_ray(ray)
	if hit.is_empty() or hit.normal.y < 0.7:
		return
	var goal := Vector3(over.x, hit.position.y + 0.02, over.z)
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = $Shape.shape
	room.transform = Transform3D(Basis.IDENTITY, goal + $Shape.position)
	room.collision_mask = collision_mask
	if not space.intersect_shape(room, 1).is_empty():
		return
	glide_to(goal, PULL_UP_TIME)


func _continue_pull_up(delta: float) -> void:
	_pull_time += delta
	var part := minf(_pull_time / _pull_length, 1.0)
	var up := smoothstep(0.0, 0.7, part)
	var ahead := smoothstep(0.4, 1.0, part)
	global_position = Vector3(
		lerpf(_pull_from.x, _pull_to.x, ahead),
		lerpf(_pull_from.y, _pull_to.y, up),
		lerpf(_pull_from.z, _pull_to.z, ahead))
	velocity = Vector3.ZERO
	if part >= 1.0:
		_pull_time = -1.0


func _place_shadow() -> void:
	var ray := PhysicsRayQueryParameters3D.create(
		global_position + Vector3.UP * 0.3, global_position + Vector3.DOWN * 30.0, Block.WORLD_LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	shadow.visible = not hit.is_empty()
	if shadow.visible:
		shadow.global_position = hit.position + Vector3.UP * 0.02
