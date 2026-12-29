class_name SharedCamera
extends Camera3D
## Ein Bild für beide: feste Blickrichtung, folgt der Mitte und zoomt.

const NEAR_DISTANCE := 12.0
const FAR_DISTANCE := 22.0
const NEAR_GAP := 6.0
## Weiter können sich die Figuren nicht trennen.
const MAX_GAP := 14.0
const PITCH := deg_to_rad(-40.0)
## Unterer Teil des Bildes, in dem die Hinweise stehen.
const TIP_SHARE := 0.18
const COVER_TRANSPARENCY := 0.7

## Zusätzlicher Abstand, wenn am Rand etwas Großes steht.
@export var extra_distance := 0.0

var players: Array[Player] = []
var focus := Vector3.ZERO
var _distance := NEAR_DISTANCE
var _shaking := 0.0
var _covers: Dictionary[MeshInstance3D, float] = {}


## Kurzes Wackeln bei Wucht. Stärke 0 bis 1.
static func shake(from: Node, strength: float) -> void:
	for camera: SharedCamera in from.get_tree().get_nodes_in_group("shared_camera"):
		camera._shaking = maxf(camera._shaking, strength)


static func distance_for(gap: float) -> float:
	return remap(clampf(gap, NEAR_GAP, MAX_GAP), NEAR_GAP, MAX_GAP, NEAR_DISTANCE, FAR_DISTANCE)


func _ready() -> void:
	add_to_group("shared_camera")
	fov = 45.0
	rotation = Vector3(PITCH, Player.VIEW_YAW, 0)
	snap()


func _physics_process(delta: float) -> void:
	var smooth := 1.0 - exp(-6.0 * delta)
	var frame := _frame()
	focus = focus.lerp(frame.at, smooth)
	_distance = lerpf(_distance, frame.distance, smooth)
	_shaking = move_toward(_shaking, 0.0, 1.6 * delta)
	_apply()
	Mood.lens(self, _distance + extra_distance + 9.0)
	_fade_covers(delta)


## Springt sofort zur richtigen Stelle, zum Beispiel nach einem Neustart.
func snap() -> void:
	if players.is_empty():
		return
	var frame := _frame()
	focus = frame.at
	_distance = frame.distance
	_apply()


## Wohin die Kamera schaut und von wie weit weg. In einem Rätselraum gehören Tür und Anzeige mit ins Bild.
func _frame() -> Dictionary:
	var shown := Riddle.points_to_show(self)
	if shown.is_empty():
		return {"at": _middle(), "distance": distance_for(_gap())}
	for p in _standing():
		shown.append_array([p.global_position, p.global_position + Vector3.UP])
	var sides := shown.map(func(point: Vector3) -> float: return point.x)
	var up := global_basis.y
	var heights := shown.map(func(at: Vector3) -> float: return at.dot(up))
	var at := _middle()
	at.x = (sides.min() + sides.max()) / 2.0
	at.z += ((heights.min() + heights.max()) / 2.0 - at.dot(up)) / up.z
	var distance := distance_for(_gap())
	while distance < FAR_DISTANCE + 6.0:
		# Vorn wirkt größer als hinten: erst die Höhe ausprobieren, dann weiter weg.
		for shift: float in [0.0, 0.8, 1.6, 2.4, -0.8, -1.6]:
			var moved := at + Vector3(0, 0, shift)
			if shown.all(_fits.bind(moved, distance)):
				return {"at": moved, "distance": distance}
		distance += 0.5
	return {"at": at, "distance": distance}


func _fits(point: Vector3, at: Vector3, distance: float) -> bool:
	var seen := global_basis.inverse() * (point - at)
	var half := tan(deg_to_rad(fov / 2.0)) * (distance + extra_distance - seen.z)
	var height := seen.y + TIP_SHARE * (distance + extra_distance) * tan(deg_to_rad(fov / 2.0))
	return height < half * 0.94 and height > -half * (1.0 - 2.0 * TIP_SHARE - 0.1) and absf(seen.x) < half * 0.94 * get_viewport().get_visible_rect().size.aspect()


## Streicht den Teil des Laufwunsches, der die Figuren zu weit trennen würde.
func clamp_move(player: Player, wish: Vector3) -> Vector3:
	for other in players:
		if other == player or other.fallen or player.fallen:
			continue
		var away := player.global_position - other.global_position
		away.y = 0.0
		if away.length() >= MAX_GAP and wish.dot(away) > 0.0:
			wish -= wish.project(away)
	return wish


func _standing() -> Array[Player]:
	return players.filter(func(p: Player) -> bool: return not p.fallen)


func _middle() -> Vector3:
	var standing := _standing()
	if standing.is_empty():
		return focus
	var sum := Vector3.ZERO
	for p in standing:
		sum += p.global_position
	return sum / standing.size() + Vector3.UP * 0.5


func _gap() -> float:
	var standing := _standing()
	return standing[0].global_position.distance_to(standing[1].global_position) if standing.size() == 2 else 0.0


func _apply() -> void:
	global_position = focus + global_basis.z * (_distance + extra_distance)
	# Mitte des freien Bildteils statt Mitte des ganzen Bildes
	v_offset = -TIP_SHARE * (_distance + extra_distance) * tan(deg_to_rad(fov / 2.0))
	var time := Time.get_ticks_msec() / 1000.0
	h_offset = sin(time * 53.0) * _shaking * _shaking * 0.5
	v_offset += sin(time * 47.0 + 1.0) * _shaking * _shaking * 0.5


func _fade_covers(delta: float) -> void:
	var hidden_by: Array[MeshInstance3D] = []
	for p in _standing():
		var ray := PhysicsRayQueryParameters3D.create(
			global_position, p.global_position + Vector3.UP * 0.6, Block.WORLD_LAYER)
		var seen: Array[RID] = []
		for i in 4:
			ray.exclude = seen
			var hit := get_world_3d().direct_space_state.intersect_ray(ray)
			if hit.is_empty():
				break
			seen.append(hit.rid)
			if hit.collider is Block:
				hidden_by.append(hit.collider.mesh_instance)
	for mesh in hidden_by:
		_covers.get_or_add(mesh, 0.0)
	for mesh: MeshInstance3D in _covers.keys():
		if not is_instance_valid(mesh):
			_covers.erase(mesh)
			continue
		var goal := COVER_TRANSPARENCY if mesh in hidden_by else 0.0
		mesh.transparency = move_toward(mesh.transparency, goal, 3.0 * delta)
		if goal == 0.0 and mesh.transparency == 0.0:
			_covers.erase(mesh)
