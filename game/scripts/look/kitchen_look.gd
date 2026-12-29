extends WorldEnvironment
## Licht und Leben für die Küche im Hauptmenü und im Abspann.


func _ready() -> void:
	Mood.light(environment)
	Mood.reflect(environment)
	environment.volumetric_fog_density = 0.02
	_dress.call_deferred()


func _dress() -> void:
	var room := get_parent() as Node3D
	Mood.window_light(room, Vector3(-9, 13, 6), Vector3(2.5, 0, 0), 16.0)
	Sparkle.steady(room, Vector3(2, 3, 2), {"mask": "punkt", "color": Color(0.953, 1.107, 1.196, 0.6), "amount": 80, "life": 9.0, "size": 0.06, "speed": 0.2, "spread": 180.0, "area": Vector3(9, 4, 4), "drift": 0.6, "fade_in": 0.3, "add": true})
	Sparkle.steady(room, Vector3(-3, 4.0, -4), {"mask": "wolke", "color": Color(0.846, 0.914, 0.954, 0.16), "amount": 14, "life": 4.0, "size": 1.8, "speed": 0.8, "spread": 14.0, "area": Vector3(0.8, 0.1, 0.8), "grow": true, "fade_in": 0.3, "drift": 0.4})
	var cat := Cat.new()
	cat.position = Vector3(4.5, 0, -5.3)
	cat.scale = Vector3.ONE * 1.25
	room.add_child(cat)
