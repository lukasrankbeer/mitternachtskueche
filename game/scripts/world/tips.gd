class_name Tips
extends RefCounted
## Sagt jeder Figur, was sie gerade tun kann und wobei sie die andere braucht.

const NAMES := { Player.Kind.FUNKE: "Funke", Player.Kind.EIS: "Eiswürfel" }
const UPSTAIRS := 2.5

const S := Reaction.State


static func for_player(room: Level, p: Player) -> String:
	var partner := room.session.players[1 - p.kind]
	var power := p.input.key_name(&"power")
	if p.fallen or room.is_done():
		return ""
	if p.danger.helpless:
		return "Du brauchst Hilfe! %s kann dich retten. Zum Rufen: %s." % [NAMES[partner.kind], p.input.key_name(&"call")]
	if partner.danger.helpless:
		return "%s braucht dich! Geh hin, schau zur Gefahr und halte %s." % [NAMES[partner.kind], power]
	if p.in_danger:
		return "Schnell raus hier, das schwächt dich!"
	if p.stunned > 0.0 and room.get("toaster") == null and room.get("boss") == null:
		return "Autsch! Kurz schütteln, gleich geht es weiter."
	if room.is_lost_apart():
		return "Festgefahren? Haltet beide %s gedrückt, dann steht ihr wieder zusammen." % p.input.key_name(&"call")
	var warning := Hazard.tip_for(p)
	if warning == "":
		warning = Riddle.tip_for(p, partner)
	if warning == "":
		warning = LostKey.tip_for(p)
	return warning if warning != "" else room.shown_tip(p, partner, power)


## Hinweise im Übungsraum.
static func practice(room: TestRoom, p: Player, partner: Player, power: String) -> String:
	var z := p.position.z
	if z > -15.0:
		return _puddle(room, p, power)
	if z > -28.0:
		return _hot_plate(room, p, partner, power)
	if z > -45.5:
		return _upstairs(room, p, partner, power) if p.position.y > UPSTAIRS else _steam(room, p, partner, power)
	return _butter(room, p, power)


static func _puddle(room: TestRoom, p: Player, power: String) -> String:
	if room.puddle.reaction.state == S.ICE:
		return "Schnell zusammen übers Eis, es taut gleich!"
	if p.kind == Player.Kind.FUNKE:
		return "Wasser löscht dich. Eiswürfel kann es für dich zufrieren."
	return "Funke kann nicht durchs Wasser. Stell dich davor und halte %s, dann friert es zu." % power


static func _hot_plate(room: TestRoom, p: Player, partner: Player, power: String) -> String:
	if partner.position.z > -15.0 and room.puddle.reaction.state != S.ICE:
		return "Funke kommt nicht nach. Schau zum Wasser und halte %s." % power if p.kind == Player.Kind.EIS \
			else "Warte auf Eiswürfel, gleich braucht er dich."
	if room.hot_plate.reaction.state == S.COOLED:
		return "Schnell rüber, die Platte wird gleich wieder heiß!"
	if p.kind == Player.Kind.EIS:
		return "Die heiße Platte schmilzt dich. Funke kann die Hitze aufsaugen."
	return "Eiswürfel kann nicht über die heiße Platte. Stell dich davor und halte %s." % power


static func _steam(room: TestRoom, p: Player, partner: Player, power: String) -> String:
	var steaming := room.steam_pool.reaction.state == S.STEAM
	if partner.position.y > UPSTAIRS:
		if p.kind == Player.Kind.EIS:
			return "Funke ist schon oben. Bitte Funke auf die Platte, dann kommst du über die Stufen hoch."
		return "Lauf gegen die Stufen, du ziehst dich von selbst hoch." if room.steps_raised() \
			else "Eiswürfel ist oben und hilft dir jetzt hoch. Warte rechts neben dem Becken."
	if p.kind == Player.Kind.FUNKE:
		return "Gut so! Der Dampf trägt Eiswürfel hoch. Bleib selbst draußen." if steaming \
			else "Zu hoch für euch. Stell dich ans Becken und halte %s, der Dampf hebt Eiswürfel hoch." % power
	return "Rein in den Dampf, er trägt dich hoch!" if steaming \
		else "Zu hoch für euch. Stell dich ins Becken, Funke macht Dampf und hebt dich hoch."


static func _upstairs(room: TestRoom, p: Player, partner: Player, _power: String) -> String:
	if room.door.is_open:
		return "Die Tür ist offen, weiter!"
	if partner.position.y <= UPSTAIRS:
		return "Jetzt hilfst du %s hoch: Bleib auf der vorderen Platte stehen, sie hebt Stufen." % NAMES[partner.kind]
	return "Stellt euch jeder auf eine der zwei hinteren Platten, dann geht die Tür auf."


static func _butter(room: TestRoom, p: Player, power: String) -> String:
	if p.position.z < -57.5:
		return "Stellt euch zusammen ins Mondlicht!"
	var state := room.butter.reaction.state
	var is_funke := p.kind == Player.Kind.FUNKE
	if state == S.MELTED:
		return "Jetzt macht Eiswürfel die Butter wieder fest." if is_funke \
			else "Stell dich an die Lücke und halte %s, die Butter wird zur Brücke." % power
	if room.butter.has_flowed():
		return "Die Brücke steht, rüber mit euch!"
	return "Stell dich an die Butter und halte %s, sie schmilzt in die Lücke." % power if is_funke \
		else "Zu weit zum Springen. Funke schmilzt die Butter, danach bist du dran."
