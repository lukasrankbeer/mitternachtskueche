extends Control
## Einstieg der Entwicklerseite. Der Ordner dev kommt nicht ins fertige Spiel.


func _ready() -> void:
	DevBench.start(get_tree())
	Sfx.music("")
	DevBench.node.open.call_deferred()
