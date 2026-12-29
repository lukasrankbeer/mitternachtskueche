class_name Toast
extends Node3D
## Eine fallende Toastscheibe. Der Schatten zeigt vorher, wo sie landet.

const FALL_TIME := 1.4
const HIT_RADIUS := 1.2
const STUN_TIME := 1.0
const PUSH := 9.0
const CRUST := Color("b06a34")
const CRUMB := Color("e0a860")

var slots: Array[ToastSlot] = []
var _age := 0.0
var _landed := false
var _slab: Node3D
var _shadow: MeshInstance3D


func _ready() -> void:
	add_to_group("resettable")
	_slab = slab(self)
	if randi() % 5 == 0:
		_burn_a_smile()
	_shadow = Shapes.add(self, Shapes.tube(HIT_RADIUS, HIT_RADIUS, 0.02), Shapes.paint(Color(0.78, 0.2, 0.12, 0.55)), Vector3(0, 0.05, 0))
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_move(0.0)


func _physics_process(delta: float) -> void:
	_age += delta
	_move(minf(_age / FALL_TIME, 1.0))
	if _age >= FALL_TIME and not _landed:
		_landed = true
		_land()
	if _age >= FALL_TIME + 0.7:
		queue_free()


func reset() -> void:
	queue_free()


static func slab(parent: Node3D) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	Shapes.add(node, Shapes.box(Vector3(1.9, 0.34, 1.9)), Stoff.paint(CRUST, "toast", 1.4))
	Shapes.add(node, Shapes.box(Vector3(1.6, 0.38, 1.6)), Stoff.paint(CRUMB, "toast", 1.4))
	return node


## Ab und zu ist ein Gesicht eingebrannt.
func _burn_a_smile() -> void:
	var burnt := Shapes.paint(Color("4a2415"))
	for at: Vector2 in [Vector2(-0.3, -0.25), Vector2(0.3, -0.25), Vector2(-0.42, 0.18), Vector2(-0.24, 0.36), Vector2(0, 0.42), Vector2(0.24, 0.36), Vector2(0.42, 0.18)]:
		Shapes.add(_slab, Shapes.tube(0.12, 0.12, 0.02), burnt, Vector3(at.x, 0.2, at.y))


func _move(part: float) -> void:
	if part >= 1.0:
		# Prallt noch zweimal ab und kippelt aus.
		var after := _age - FALL_TIME
		_slab.position.y = 0.25 + absf(sin(after * 11.0)) * 0.55 * exp(-after * 5.0)
		_slab.rotation = Vector3(sin(after * 22.0), 0, cos(after * 17.0) - 1.0) * 0.16 * exp(-after * 5.0)
		return
	_slab.position.y = 0.25 + 13.0 * (1.0 - part * part)
	_slab.rotation = Vector3(0.6, 0.3, 0.4) * (1.0 - part) * 5.0
	_shadow.scale = Vector3(0.25 + 0.75 * part, 1, 0.25 + 0.75 * part)


func _land() -> void:
	_shadow.hide()
	for slot in slots:
		if slot.covers(global_position) and slot.catch_toast():
			queue_free()
			return
	Sfx.play("toast")
	SharedCamera.shake(self, 0.4)
	get_tree().call_group("crumbs", "quake", global_position, 4.5, 4.0)
	Efx.burst(get_parent(), "aufschlag", global_position)
	for p: Player in get_tree().get_nodes_in_group("players"):
		var way := p.global_position - global_position
		if p.fallen or absf(way.y) > 1.5 or Vector2(way.x, way.z).length() > HIT_RADIUS:
			continue
		way.y = 0.0
		if p.blocks_hit():
			continue
		p.stun(STUN_TIME, (way.normalized() if way.length() > 0.05 else Vector3.BACK) * PUSH)
