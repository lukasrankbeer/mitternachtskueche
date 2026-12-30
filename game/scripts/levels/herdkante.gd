extends Level
## Abschnitt 6: Flucht vor der Hitze.

const START_LINE := -4.0
const HEAD_START := 11.0

@onready var front: HeatFront = %Front
@onready var _baths: Array[Node] = %Pools.get_children() + %Burners.get_children()
@onready var _glasses: Array[Node] = %Glasses.get_children()


func _ready() -> void:
	super()
	help_after = 5.0
	sights = [
		[-4.0, "", ""],
		[-34.0, "Wasser kommt!", "Wasser kommt!"],
		[-44.0, "Eine dicke Glaswand. Womit springt Glas?", "Eine dicke Glaswand. Womit springt Glas?"],
		[-68.0, "Weiter, weiter!", "Weiter, weiter!"],
		[-85.0, "Noch eine Glaswand!", "Noch eine Glaswand!"],
		[-117.0, "Nass, dann heiß. Bleibt dicht zusammen!", "Nass, dann heiß. Bleibt dicht zusammen!"],
	]
	_baths.sort_custom(func(a: Node3D, b: Node3D) -> bool: return plan(a).z > plan(b).z)
	front.route = route
	front.caught.connect(_on_caught)
	session.restarted.connect(_place_front)
	_place_front()


func tip(p: Player, partner: Player, power: String) -> String:
	var z := plan(p).z
	if z > START_LINE and not front.running:
		return "Der Herd heizt auf! Sobald ihr loslauft, kommt die Hitze hinterher. Bleibt zusammen."
	var bath := bath_tip(p, partner, power, _baths)
	if bath != "":
		return bath
	for glass: Thing in _glasses:
		if z > plan(glass).z and z < plan(glass).z + 9.0 and glass.reaction.state != S.BROKEN:
			return "Glas im Weg! Haltet beide kurz nacheinander eure Kraft darauf (%s). Heiß und kalt sprengt es." % power
	return "Weiter, weiter!"


func _rules(_delta: float) -> void:
	if checkpoint > 0 or front.running:
		front.running = not is_done()
	elif session.players.any(func(p: Player) -> bool: return plan(p).z < START_LINE):
		front.running = true


func _place_front() -> void:
	front.place(route.length_at(_spots[checkpoint].position) - HEAD_START)


func _on_caught() -> void:
	Sfx.play("hilflos")
	go_to_checkpoint(checkpoint)
