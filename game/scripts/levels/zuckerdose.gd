extends Level
## Abschnitt 1: laufen, klettern, helfen, zusammen schieben.

@onready var puddle: Thing = %Puddle
@onready var saucer: Thing = %Saucer
@onready var tin: Heavy = %Tin


func tip(p: Player, partner: Player, power: String) -> String:
	var z := p.position.z
	var funke := p.kind == Player.Kind.FUNKE
	var grab := p.input.key_name(&"grab")
	if z > -9.8:
		return "Zuckerwürfel sind Treppen: Lauf dagegen, dann ziehst du dich hoch. Springen geht auch."
	if z > -23.0:
		if puddle.reaction.state == S.ICE:
			return "Schnell zusammen übers Eis, es taut gleich!"
		return "Wasser löscht dich. Eiswürfel kann es für dich zufrieren." if funke \
			else "Funke kann nicht durchs Wasser. Stell dich davor und halte %s." % power
	if partner.position.z > -23.0 and puddle.reaction.state != S.ICE:
		return "Warte kurz, Eiswürfel holt dich gleich nach." if partner.kind == Player.Kind.EIS \
			else "Funke kommt nicht nach. Schau zum Wasser und halte %s." % power
	if z > -35.0:
		if saucer.reaction.state == S.COOLED:
			return "Schnell rüber, die Untertasse wird gleich wieder heiß!"
		return "Eiswürfel kann nicht über die heiße Untertasse. Stell dich davor und halte %s." % power if funke \
			else "Die heiße Untertasse schmilzt dich. Funke kann die Hitze aufsaugen."
	if p.position.y > 5.0:
		return "Weiter, zusammen ins Mondlicht!"
	if not tin.is_done():
		return "Zu schwer für einen: Stellt euch beide hinter die Zuckerdose, haltet %s und lauft gegen die Dose." % grab
	return "Geschafft! Spring auf die Dose und von dort nach oben."
