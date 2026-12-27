@tool
class_name Corn
extends Thing
## Ein Maiskorn. Eiswürfel trägt es, bei Funke würde es sofort ploppen.
## Erhitzt schleudert es alle hoch, die daneben stehen, und liegt danach wieder am Anfang.

const TAKE_RANGE := 1.4
const POP_RADIUS := 2.0
const POP_HEIGHT := 4.6
const FALL_DEPTH := -5.0

var carrier: Player
var _home := Vector3.ZERO
var _kernel: MeshInstance3D


func _init() -> void:
	kind = Reaction.Kind.CORN
	size = Vector3(0.8, 0.8, 0.8)
	super()


func _ready() -> void:
	_home = position
	super()
	_kernel = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.4
	ball.height = 0.75
	_kernel.mesh = ball
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color("ffcf45")
	skin.roughness = 0.35
	_kernel.material_override = skin
	_kernel.scale = Vector3(0.85, 1.0, 0.65)
	_kernel.position.y = 0.38
	add_child(_kernel)
	_refresh()


func _physics_process(delta: float) -> void:
	super(delta)
	if Engine.is_editor_hint() or carrier == null:
		return
	global_position = carrier.global_position + Vector3.UP * 1.15
	if reaction.state != Reaction.State.RAW:
		_let_go()


func reset() -> void:
	_let_go()
	position = _home
	super()


func can_be_taken_by(p: Player) -> bool:
	return p.kind == Player.Kind.EIS and carrier == null and reaction.state == Reaction.State.RAW \
		and p.global_position.distance_to(global_position) <= TAKE_RANGE


func pick_up(p: Player) -> void:
	carrier = p
	p.carrying = self
	Sfx.play("greifen")


## Legt das Korn vor die Füße, auf festen Boden. Über einem Abgrund kommt es an den Anfang zurück.
func put_down() -> void:
	var p := carrier
	_let_go()
	var from := p.global_position + Vector3.UP * 0.4
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 8.0, Block.WORLD_LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		position = _home
	else:
		global_position = hit.position
	Sfx.play("ablegen")


func _let_go() -> void:
	if carrier != null:
		carrier.carrying = null
	carrier = null


func _on_changed(state: Reaction.State) -> void:
	super(state)
	if state == Reaction.State.POPPED:
		for p: Player in get_tree().get_nodes_in_group("players"):
			var way := p.global_position - global_position
			if Vector2(way.x, way.z).length() <= POP_RADIUS and absf(way.y) < 2.0 and not p.fallen:
				p.launch(POP_HEIGHT)
		_let_go()
	elif state == Reaction.State.RAW and is_inside_tree():
		position = _home


func _refresh() -> void:
	super()
	if _kernel != null:
		_mesh.visible = false
		_kernel.visible = reaction.state == Reaction.State.RAW
