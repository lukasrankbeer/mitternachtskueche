extends Level
## Abschnitt 8: der Eiswind, danach dasselbe auf gefrorener Milch, dann die Leuchtdeckel.

@onready var milk: Thing = %Milch
@onready var lids: LightLids = %Leuchtdeckel


func _ready() -> void:
	super()
	sights = [
		[-17.0, "Hier pfeift ein eisiger Wind.", "Hier pfeift ein eisiger Wind. Dir macht er nichts aus."],
		[-33.0, "Verschüttete Milch, und auch hier weht es.", "Verschüttete Milch, und auch hier weht es."],
		[-50.0, "Geht zusammen weiter.", "Geht zusammen weiter."],
	]


func tip(p: Player, partner: Player, power: String) -> String:
	var z := p.position.z
	var funke := p.kind == Player.Kind.FUNKE
	if z > -4.0:
		return "Willkommen im Kühlschrank! Gleich kommt Wind. Bleib dicht hinter Eiswürfel." if funke \
			else "Willkommen im Kühlschrank! Gleich kommt Wind. Geh voraus und schütz Funke."
	if partner.position.z > -16.0 and z < -17.0:
		return "%s fehlt noch. Geht den Wind zusammen an, Eiswürfel voraus." % Tips.NAMES[partner.kind]
	if z > -33.0:
		if milk.reaction.state == S.ICE:
			return "Rüber, aber dicht hintereinander!"
		return "Eiswürfel friert dir die Milch zu. Bleib danach dicht dahinter." if funke \
			else "Friere die Milch zu (%s halten). Geh dann voraus, Funke dicht hinter dir." % power
	if partner.position.z > -33.0:
		return "%s fehlt noch auf der anderen Seite der Milch." % Tips.NAMES[partner.kind]
	if z > -50.0:
		return "Die Tür ist offen, weiter!" if lids.solved else "Wartet aufeinander, hier braucht es euch beide."
	return "Zusammen ins Licht!"
