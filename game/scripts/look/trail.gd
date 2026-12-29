class_name Trail
extends Node3D
## Spuren einer Figur: Eiswürfel hinterlässt nasse Tapser, Funke Ruß. Sie lösen sich nach kurzer Zeit auf.

const COUNT := 22
const STRIDE := 0.3
const LIFE := 3.5

var _prints: Array[MeshInstance3D] = []
var _ages: Array[float] = []
var _next := 0
var _last := Vector3.INF
var _left := false


static func make(player: Player) -> Trail:
	var trail := Trail.new()
	trail.top_level = true
	var paint := ShaderMaterial.new()
	paint.shader = load("res://scripts/look/spur.gdshader")
	paint.set_shader_parameter("maske", Stoff.mask("tapser"))
	paint.set_shader_parameter("rauschen", Stoff.mask("rauschen"))
	paint.set_shader_parameter("color", Color(0.039, 0.015, 0.012, 0.5) if player.kind == Player.Kind.FUNKE else Color(0.5, 0.8, 1.0, 0.42))
	for i in COUNT:
		var mark := Shapes.add(trail, PlaneMesh.new(), paint)
		(mark.mesh as PlaneMesh).size = Vector2(0.3, 0.38)
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.visible = false
		trail._prints.append(mark)
		trail._ages.append(LIFE)
	return trail


## Setzt einen Abdruck, wenn die Figur weit genug gelaufen ist. Wahr bei jedem Schritt.
func walk(at: Vector3, facing: Vector3) -> bool:
	if _last.distance_to(at) < STRIDE:
		return false
	_last = at
	_left = not _left
	var mark := _prints[_next]
	mark.global_position = at + facing.cross(Vector3.UP) * (0.14 if _left else -0.14) + Vector3.UP * 0.025
	mark.rotation.y = atan2(-facing.x, -facing.z)
	mark.visible = true
	_ages[_next] = 0.0
	_next = (_next + 1) % COUNT
	return true


func _process(delta: float) -> void:
	for i in COUNT:
		if _ages[i] < LIFE:
			_ages[i] += delta
			_prints[i].set_instance_shader_parameter("age", _ages[i] / LIFE)
			_prints[i].visible = _ages[i] < LIFE
