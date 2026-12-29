class_name Snowball
extends Node3D
## Schneeball vom Frostbart. Der Schatten zeigt vorher, wo er landet. Auf Salzwasser wird daraus eine Scholle.

const FLY_TIME := 1.45
const HIT_RADIUS := 1.2
const STUN_TIME := 0.9
const PUSH := 8.0

var from := Vector3.ZERO
var floes: Array[Floe] = []
var _age := 0.0
var _landed := false
var _ball: Node3D
var _shadow: MeshInstance3D


func _ready() -> void:
	add_to_group("resettable")
	_ball = Node3D.new()
	add_child(_ball)
	var snow := Stoff.paint(Color("e8f2ff"), "zucker", 0.9, 1.1)
	Shapes.add(_ball, Shapes.ball(0.62), snow)
	for i in 5:
		Shapes.add(_ball, Shapes.ball(0.24), snow, Vector3(sin(i * 2.4), cos(i * 1.7), cos(i * 2.4)) * 0.48)
	_shadow = Shapes.add(self, Shapes.tube(HIT_RADIUS, HIT_RADIUS, 0.02), Shapes.paint(Color(0.78, 0.2, 0.12, 0.55)), Vector3(0, 0.06, 0))
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_move(0.0)


func _physics_process(delta: float) -> void:
	_age += delta
	_move(minf(_age / FLY_TIME, 1.0))
	if _age >= FLY_TIME and not _landed:
		_landed = true
		_land()
	if _age >= FLY_TIME + 0.5:
		queue_free()


func reset() -> void:
	queue_free()


func _move(part: float) -> void:
	_ball.global_position = from.lerp(global_position + Vector3.UP * 0.4, part) + Vector3.UP * sin(part * PI) * 4.5
	_ball.rotation = Vector3(4.0, 2.0, 3.0) * part
	_shadow.scale = Vector3(0.25 + 0.75 * part, 1, 0.25 + 0.75 * part)


func _land() -> void:
	_shadow.hide()
	_ball.hide()
	Efx.burst(get_parent(), "schneeplatz", global_position + Vector3.UP * 0.2)
	SharedCamera.shake(self, 0.3)
	get_tree().call_group("crumbs", "quake", global_position, 3.5, 3.5)
	for floe in floes:
		if floe.covers(global_position):
			floe.freeze()
	Sfx.play("schneeball")
	for p: Player in get_tree().get_nodes_in_group("players"):
		var way := p.global_position - global_position
		if p.fallen or absf(way.y) > 1.5 or Vector2(way.x, way.z).length() > HIT_RADIUS or p.blocks_hit():
			continue
		way.y = 0.0
		p.stun(STUN_TIME, (way.normalized() if way.length() > 0.05 else Vector3.BACK) * PUSH)
