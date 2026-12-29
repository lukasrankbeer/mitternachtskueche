class_name Snowman
extends Node3D
## Sitzt im Kühlschrank am Ende des Wegs. Ruft jemand in seiner Nähe, lüpft er den Hut.

const NEAR := 7.0

var greetings := 0
var _hat: Node3D
var _lift: Tween


func _ready() -> void:
	add_to_group("ears")
	var snow := Stoff.paint(Color("dfeaf8"), "zucker", 1.0, 1.2)
	var coal := Shapes.paint(Palette.FACE)
	Shapes.add(self, Shapes.ball(0.95), snow, Vector3(0, 0.75, 0))
	Shapes.add(self, Shapes.ball(0.68), snow, Vector3(0, 1.85, 0))
	for side: float in [-1.0, 1.0]:
		Shapes.add(self, Shapes.ball(0.08), coal, Vector3(side * 0.24, 2.02, 0.62))
	for i in 5:
		Shapes.add(self, Shapes.ball(0.05), coal, Vector3((i - 2) * 0.13, 1.68 + absf(i - 2) * 0.045, 0.66))
	Shapes.add(self, Shapes.tube(0.0, 0.1, 0.6), Stoff.paint(Color("e8813a"), "stein", 0.8), Vector3(0, 1.88, 0.9)).rotation.x = PI / 2.0
	Shapes.add(self, Shapes.ring(0.5, 0.74), Stoff.paint(Color("c9506b"), "papier", 0.8), Vector3(0, 1.36, 0))
	_hat = Node3D.new()
	_hat.position = Vector3(0, 2.42, 0)
	add_child(_hat)
	Shapes.add(_hat, Shapes.tube(0.62, 0.62, 0.07), coal)
	Shapes.add(_hat, Shapes.tube(0.4, 0.44, 0.6), coal, Vector3(0, 0.32, 0))


func hear(p: Player) -> void:
	if p.global_position.distance_to(global_position) > NEAR:
		return
	greetings += 1
	if _lift != null:
		_lift.kill()
	_lift = create_tween()
	_lift.tween_property(_hat, "position:y", 3.1, 0.2)
	_lift.tween_interval(0.35)
	_lift.tween_property(_hat, "position:y", 2.42, 0.25)
	Sfx.play("schneeball", -8.0)
	Efx.burst(self, "schneeplatz", global_position + Vector3.UP * 2.6, 0.5)
