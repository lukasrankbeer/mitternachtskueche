class_name HeatFront
extends Node3D
## Glühende Luft, die von hinten nachrückt. Wen sie erreicht, der bringt beide zum Kontrollpunkt zurück.

signal caught

## Am Anfang gemütlich, am Ende drängend.
const SPEED := 1.2
const END_SPEED := 1.65
const END_Z := -115.0
## So breit wie der Abschnitt.
const WIDTH := 14.0
const FAST := 5.0
## Weiter fällt sie nicht zurück, sonst wäre die Flucht keine.
const MAX_LEAD := 22.0

## Ab hier liegt der Boden eine Stufe höher.
const STEP_Z := -70.0
const HEAT := preload("res://scripts/look/heat.gdshader")

var running := false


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


func _process(delta: float) -> void:
	position.y = move_toward(position.y, 1.0 if position.z < STEP_Z else 0.0, 3.0 * delta)


func _flames(mesh: Mesh, at: Vector3, carpet: float, shift: float) -> void:
	var material := ShaderMaterial.new()
	material.shader = HEAT
	material.set_shader_parameter("carpet", carpet)
	material.set_shader_parameter("shift", shift)
	material.set_shader_parameter("rauschen", Stoff.mask("rauschen"))
	var drawn := Shapes.add(self, mesh, material, at)
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func speed() -> float:
	return lerpf(SPEED, END_SPEED, clampf(position.z / END_Z, 0.0, 1.0))


func place(z: float) -> void:
	position.z = z
	running = false


func _physics_process(delta: float) -> void:
	var players := get_tree().get_nodes_in_group("players").filter(func(p: Player) -> bool: return not p.fallen)
	if not running or players.is_empty():
		return
	var last: float = players.map(func(p: Player) -> float: return p.position.z).max()
	position.z -= (FAST if position.z - last > MAX_LEAD else speed()) * delta
	if last > position.z:
		running = false
		caught.emit()
