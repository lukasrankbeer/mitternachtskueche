extends Level
## Abschnitt 9: Tropfen, ein Maiskorn, der Gleitblock und eine Brücke, die nicht lange hält.

@onready var corn: Corn = %Mais
@onready var slider: IceSlide = %Gleitblock
@onready var soft: Thing = %Butterrest


func _ready() -> void:
	super()
	sights = [
		[-20.0, "Zu hoch zum Springen. Da liegt ein Maiskorn.", "Zu hoch zum Springen. Da liegt ein Maiskorn."],
		[-40.0, "Geht zusammen weiter.", "Geht zusammen weiter."],
		[-57.0, "Ein Rest Butter und eine breite Lücke.", "Ein Rest Butter und eine breite Lücke."],
	]


func tip(p: Player, partner: Player, power: String) -> String:
	var z := p.position.z
	var funke := p.kind == Player.Kind.FUNKE
	if p.position.y < 2.5:
		if partner.position.y > 2.5 and corn.reaction.state == S.RAW:
			return "%s ist schon oben und kommt zurück. Dann noch einmal zu zweit." % Tips.NAMES[partner.kind]
		if corn.reaction.state != S.RAW:
			return "Plopp! Steuert in der Luft nach vorn!"
		if corn.carrier != null:
			return "Eiswürfel bringt den Mais zur Wand. Geh mit." if funke \
				else "Trag den Mais an die Wand und leg ihn mit %s ab." % p.input.key_name(&"grab")
		if corn.position.z < -17.0:
			return "Stell dich dicht an den Mais, warte auf Eiswürfel und halte %s." % power if funke \
				else "Bleib dicht beim Mais. Wenn er ploppt, fliegt ihr beide hoch."
		return "Dort oben geht es weiter. Eiswürfel kann den Mais tragen." if funke \
			else "Heb den Mais auf: Stell dich daneben und drück %s." % p.input.key_name(&"grab")
	if partner.position.y < 2.5:
		return "%s ist noch unten. Spring zurück, dann versucht ihr es zusammen." % Tips.NAMES[partner.kind]
	if z > -40.0:
		return "Die Tür ist offen, weiter!" if slider.solved else "Wartet aufeinander, hier braucht es euch beide."
	if z > -57.0 or partner.position.z > -57.0:
		return _bridge(p, power)
	return "Vorsicht, Kirschtomaten! Zusammen ins Licht." if z > -72.0 else "Zusammen ins Licht!"


func _bridge(p: Player, power: String) -> String:
	var funke := p.kind == Player.Kind.FUNKE
	if soft.reaction.state == S.MELTED:
		return "Gleich macht Eiswürfel die Butter fest. Dann lauft sofort los!" if funke \
			else "Mach die Butter fest (%s halten) und lauft sofort los. Sie hält nicht lange." % power
	if soft.has_flowed():
		return "Schnell rüber, die Butter wird gleich wieder weich!"
	return "Stell dich an die Butter und halte %s, sie schmilzt in die Lücke." % power if funke \
		else "Funke schmilzt zuerst die Butter. Danach bist du dran."
