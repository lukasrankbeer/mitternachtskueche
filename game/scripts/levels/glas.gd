extends Level
## Abschnitt 2: Eis und Dampf im Wechsel, dann eine Schleuse mit zwei Platten.

@onready var puddle: Thing = %Puddle
@onready var steam_pool: Thing = %SteamPool
@onready var canal: Thing = %Canal
@onready var last_pool: Thing = %LastPool
@onready var gate: Door = %Gate
@onready var near_plate: PressurePlate = %NearPlate
@onready var far_plate: PressurePlate = %FarPlate
@onready var _step_plate: PressurePlate = %StepPlate
@onready var _steps: Array[Node] = %Steps.get_children()


func tip(p: Player, partner: Player, power: String) -> String:
	var z := p.position.z
	var funke := p.kind == Player.Kind.FUNKE
	if z > -15.0:
		if puddle.reaction.state == S.ICE:
			return "Schnell zusammen übers Eis, es taut gleich!"
		return "Zu viel Wasser für dich. Eiswürfel friert es zu." if funke \
			else "Stell dich ans Wasser und halte %s, damit Funke hinüberkommt." % power
	if p.position.y < 2.5:
		if partner.position.z > -15.0 and puddle.reaction.state != S.ICE:
			return "Warte kurz auf Eiswürfel." if funke else "Funke fehlt noch. Schau zum Wasser und halte %s." % power
		if funke:
			if partner.position.y > 2.5:
				return "Lauf gegen die Stufen, du ziehst dich hoch." if _step_plate.is_pressed() \
					else "Eiswürfel hilft dir jetzt hoch. Warte rechts neben dem Becken."
			return "Zu hoch für euch. Stell dich ans Becken und halte %s: Dampf hebt Eiswürfel hoch." % power
		return "Zu hoch für euch. Stell dich ins Becken, Funke macht Dampf und hebt dich hoch."
	if z > -34.0:
		if partner.position.y < 2.5:
			return "Stell dich auf die Platte und bleib stehen: Das hebt Stufen für %s." % Tips.NAMES[partner.kind]
		if canal.reaction.state == S.ICE:
			return "Schnell rüber, das Eis taut gleich!"
		return "Noch mehr Wasser. Eiswürfel friert es zu." if funke else "Friere das Wasser für Funke zu: %s halten." % power
	if z > -43.0:
		return "Schnell weiter, bevor das Eis bricht!"
	if z > -51.0:
		if funke:
			if last_pool.reaction.state == S.ICE and far_plate.is_pressed():
				return "Eiswürfel hält das Tor auf. Jetzt schnell übers Eis!"
			return "Stell dich auf die Platte, sie öffnet das Tor. Bleib stehen, bis Eiswürfel drüben ist."
		return "Das Tor ist offen! Lauf durchs Wasser und stell dich drüben auf die Platte." if gate.is_open \
			else "Funke öffnet dir das Tor mit der Platte. Geh schon mal ans Tor."
	if not funke and partner.position.z > -60.0:
		return "Bleib auf der Platte, sie hält das Tor auf. Schau zurück zum Wasser und halte %s." % power
	return "Schnell weiter, das Eis taut!" if z > -60.0 else "Zusammen ins Mondlicht!"


func _rules(_delta: float) -> void:
	for step: Step in _steps:
		step.raised = _step_plate.is_pressed()
	if near_plate.is_pressed() or far_plate.is_pressed():
		gate.open()
	else:
		gate.close()
