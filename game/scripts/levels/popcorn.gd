extends Level
## Abschnitt 4: Eiswürfel trägt Mais, Funke lässt ihn ploppen, beide fliegen. Dazu Schwammwaage und Katzenwache.

@onready var corns: Array[Node] = %Corns.get_children()
@onready var scales: SpongeScale = %Schwammwaage
@onready var watch: CatWatch = %Katzenwache
@onready var spill: Thing = %Spill


func _ready() -> void:
	super()
	sights = [
		[-12.0, "Viel zu hoch zum Springen. Aber hier liegt Mais.", "Viel zu hoch zum Springen. Aber hier liegt Mais."],
		[-32.0, "Noch eine Stufe. Den Mais braucht ihr drüben.", "Noch eine Stufe. Den Mais braucht ihr drüben."],
		[-57.0, "Wasser, eine Lücke und ein letztes Maiskorn.", "Wasser, eine Lücke und ein letztes Maiskorn."],
	]


func tip(p: Player, partner: Player, power: String) -> String:
	var floor_number := _floor_of(p)
	if floor_number == 3:
		if _floor_of(partner) == 3:
			return "Zusammen ins Mondlicht!" if watch.solved or p.position.z > -72.0 else "Wartet aufeinander."
		return "%s fehlt noch. Spring zurück, dann versucht ihr es gemeinsam." % Tips.NAMES[partner.kind]
	if _floor_of(partner) > floor_number:
		return "Zu früh geploppt! %s kommt zurück, dann noch einmal zu zweit." % Tips.NAMES[partner.kind]
	if _floor_of(partner) < floor_number:
		return "%s ist noch unten. Spring zurück und holt neuen Mais." % Tips.NAMES[partner.kind]
	var corn: Corn = corns[floor_number]
	var funke := p.kind == Player.Kind.FUNKE
	if floor_number == 1 and corn.carrier == null and corn.position.z > -27.0 and p.position.z < -27.0:
		return "Der Mais liegt noch vor der Tür. Eiswürfel muss ihn holen."
	if floor_number == 2 and funke and p.position.z > -47.0:
		return "Schnell übers Eis!" if spill.reaction.state == S.ICE else "Das Wasser ist im Weg. Eiswürfel friert es dir zu."
	if floor_number == 2 and not funke and partner.position.z > -47.0 and (corn.carrier == null and corn.position.z < -40.0 or p.position.z < -47.0):
		return "Funke fehlt noch. Schau zum Wasser und halte %s." % power
	if corn.reaction.state != S.RAW:
		return "Plopp! Steuert in der Luft nach vorn!"
	var ready_line: float = [-9.5, -29.0, -49.5][floor_number]
	if corn.carrier != null:
		return "Trag den Mais bis ganz an die Kante und leg ihn mit %s ab." % p.input.key_name(&"grab") if not funke \
			else "Eiswürfel bringt den Mais zur Kante. Geh mit."
	if corn.position.z <= ready_line:
		return "Stell dich dicht an den Mais, warte auf Eiswürfel und halte %s." % power if funke \
			else "Bleib dicht beim Mais. Wenn er ploppt, fliegt ihr beide hoch. Steuert nach vorn!"
	return "Dort oben geht es weiter. Eiswürfel kann den Mais tragen, du würdest ihn ploppen lassen." if funke \
		else "Heb den Mais auf: Stell dich daneben und drück %s." % p.input.key_name(&"grab")


## Ebene 0 bis 3, jede liegt höher als die letzte.
func _floor_of(p: Player) -> int:
	var z := p.position.z
	return 0 if z > -12.0 else 1 if z > -32.0 else 2 if z > -57.0 else 3
