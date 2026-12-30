class_name HeatFront
extends Node3D
## Glühende Luft, die von hinten nachrückt und dem Weg um jede Ecke folgt. Wen sie erreicht, der bringt beide zum Kontrollpunkt zurück.

signal caught

## Am Anfang gemütlich, am Ende drängend.
const SPEED := 1.2
const END_SPEED := 1.65
## So breit wie der Abschnitt.
const WIDTH := 14.0
const FAST := 5.0
## Weiter fällt sie nicht zurück, sonst wäre die Flucht keine.
const MAX_LEAD := 22.0

## In den Gängen ist weniger Platz.
const NARROW := 0.5
## Ab hier liegt der Boden im Bauplan eine Stufe höher.
const STEP_Z := -70.0
const HEAT := preload("res://scripts/look/heat.gdshader")

var running := false
## Zurückgelegter Weg, siehe Route.length_at.
var length := 0.0
var route: Route


func _ready() -> void:
	for i in 3:
		var curtain := QuadMesh.new()
		curtain.size = Vector2(WIDTH + 0.4, 3.0)
		_flames(curtain, Vector3(0, 1.45, i * 0.9), 0.0, i * 2.1)
	var ground := PlaneMesh.new()
	ground.size = Vector2(WIDTH, 24.0)
	_flames(ground, Vector3(0, 0.06, 12.0), 1.0, 0.0)
	Efx.steady(self, "feuerwand")
	var light := OmniLight3D.new()
	light.light_color = Palette.HEAT
	light.light_energy = 5.0
	light.omni_range = 9.0
	light.position = Vector3(0, 2.0, 1.0)
	add_child(light)


func _flames(mesh: Mesh, at: Vector3, carpet: float, shift: float) -> void:
	var material := ShaderMaterial.new()
	material.shader = HEAT
	material.set_shader_parameter("carpet", carpet)
	material.set_shader_parameter("shift", shift)
	material.set_shader_parameter("rauschen", Stoff.mask("rauschen"))
	var drawn := Shapes.add(self, mesh, material, at)
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func speed() -> float:
	return lerpf(SPEED, END_SPEED, clampf(length / route.whole_length(), 0.0, 1.0))


func place(at: float) -> void:
	length = at
	running = false
	_move(INF)


func _physics_process(delta: float) -> void:
	var players := get_tree().get_nodes_in_group("players").filter(func(p: Player) -> bool: return not p.fallen)
	if not running or players.is_empty():
		return
	var last: float = players.map(func(p: Player) -> float: return route.length_at(p.global_position)).min()
	length += (FAST if last - length > MAX_LEAD else speed()) * delta
	_move(delta)
	if last < length:
		running = false
		caught.emit()


## Hinter dem Anfang steht sie einfach weiter vorn.
func _move(delta: float) -> void:
	var spot := route.spot_at(maxf(length, 0.0))
	var at := spot[0]
	var inside := is_nan(at.y)
	if inside:
		var shift := route.offset_at(length)
		at.y = shift.y + (1.0 if at.z - shift.z < STEP_Z else 0.0)
	at.z += maxf(-length, 0.0)
	var turn := atan2(-spot[1].x, -spot[1].z)
	var smooth := 1.0 - exp(-5.0 * delta)
	position = Vector3(at.x, lerpf(position.y, at.y, smooth), at.z)
	rotation.y = lerp_angle(rotation.y, turn, smooth)
	scale.x = lerpf(scale.x, 1.0 if inside else NARROW, smooth)

