class_name FreeView
extends Camera3D
## Freier Blick wie im Kreativmodus von Minecraft: Maus schaut, Tasten fliegen, nichts hält auf.

const TURN := 0.0022
const STEEP := deg_to_rad(89.0)
const WIDE := 62.0
const SLOWEST := 1.0
const FASTEST := 60.0
const SPRINT := 2.5

## Meter je Sekunde, mit dem Mausrad änderbar. Bleibt beim nächsten Flug gleich.
static var speed := 9.0

var _way := Vector3.ZERO


func _ready() -> void:
	near = 0.05
	far = 400.0


## Schaut von derselben Stelle wie die Spielkamera, damit das Bild beim Abheben nicht springt.
func start_from(view: Camera3D) -> void:
	fov = view.fov
	aim(view.global_position + view.global_basis.y * view.v_offset, view.global_rotation.y, view.global_rotation.x)


func aim(at: Vector3, turn: float, tilt: float) -> void:
	global_position = at
	rotation = Vector3(clampf(tilt, -STEEP, STEEP), turn, 0.0)
	_way = Vector3.ZERO


func look(by: Vector2) -> void:
	rotation.y = wrapf(rotation.y - by.x * TURN, -PI, PI)
	rotation.x = clampf(rotation.x - by.y * TURN, -STEEP, STEEP)


func change_speed(up: bool) -> void:
	speed = clampf(speed * (1.25 if up else 0.8), SLOWEST, FASTEST)


func _process(delta: float) -> void:
	fov = lerpf(fov, WIDE, 1.0 - exp(-5.0 * delta))
	var side := _down(&"right") - _down(&"left")
	var back := _down(&"down") - _down(&"up")
	var wish := Vector3(side, 0.0, back).normalized().rotated(Vector3.UP, rotation.y)
	wish.y = _down(&"jump") - float(Input.is_physical_key_pressed(KEY_SHIFT))
	_way = _way.lerp(wish * speed * (SPRINT if Input.is_physical_key_pressed(KEY_CTRL) else 1.0), 1.0 - exp(-12.0 * delta))
	global_position += _way * delta


static func _down(action: StringName) -> float:
	return float(Input.is_physical_key_pressed(PlayerInput.key_for(1, action)))
