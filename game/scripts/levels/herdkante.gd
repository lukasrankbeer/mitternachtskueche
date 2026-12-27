extends Level
## Abschnitt 5: Flucht vor der Hitze.

const START_LINE := -4.0
const HEAD_START := 11.0

@onready var front: HeatFront = %Front
@onready var _pools: Array[Node] = %Pools.get_children()
@onready var _burners: Array[Node] = %Burners.get_children()
@onready var _glasses: Array[Node] = %Glasses.get_children()


func _ready() -> void:
	super()
	front.caught.connect(_on_caught)
	session.restarted.connect(_place_front)
	_place_front()


func tip(p: Player, partner: Player, power: String) -> String:
	var z := p.position.z
	var funke := p.kind == Player.Kind.FUNKE
	if z > START_LINE and not front.running:
		return "Der Herd heizt auf! Sobald ihr loslauft, kommt die Hitze hinterher. Bleibt zusammen."
	for pool: Thing in _pools:
		var end := pool.position.z - pool.size.z / 2.0
		if z > end and z < pool.position.z + pool.size.z / 2.0 + 5.0 or z <= end and z > end - 4.0 and partner.position.z > end:
			if pool.reaction.state == S.ICE:
				return "Los, übers Eis!"
			return "Eiswürfel, schnell zufrieren!" if funke else "Wasser zufrieren: %s halten!" % power
	for burner: Thing in _burners:
		var end := burner.position.z - burner.size.z / 2.0
		if z > end and z < burner.position.z + burner.size.z / 2.0 + 5.0:
			if burner.reaction.state == S.COOLED:
				return "Los, über die Platte!"
			return "Hitze aufsaugen: %s halten!" % power if funke else "Funke, schnell abkühlen!"
	for glass: Thing in _glasses:
		if z > glass.position.z and glass.reaction.state != S.BROKEN:
			return "Glas im Weg! Haltet beide kurz nacheinander eure Kraft darauf (%s). Heiß und kalt sprengt es." % power
	return "Weiter, weiter!"


func _rules(_delta: float) -> void:
	if checkpoint > 0 or front.running:
		front.running = not is_done()
	elif session.players.any(func(p: Player) -> bool: return p.position.z < START_LINE):
		front.running = true


func _place_front() -> void:
	front.place(_spots[checkpoint].position.z + HEAD_START)


func _on_caught() -> void:
	Sfx.play("hilflos")
	go_to_checkpoint(checkpoint)
