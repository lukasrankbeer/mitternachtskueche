extends Level
## Abschnitt 10: Gleichschritt, Eis und heiße Abtauplatte, ein langer Windweg und ein schwerer Gleitblock.

@onready var steps: StepPath = %Gleichschritt
@onready var slider: IceSlide = %Gleitblock
@onready var _baths: Array[Node] = [%Tauwasser, %Abtauplatte]


func _ready() -> void:
	super()
	sights = [
		[-20.0, "Geht zusammen weiter.", "Geht zusammen weiter."],
		[-48.0, "Tauwasser, und gleich dahinter glüht etwas.", "Tauwasser, und gleich dahinter glüht etwas."],
		[-66.0, "Noch mehr Wind. Diesmal ist der Weg länger.", "Noch mehr Wind. Diesmal ist der Weg länger."],
		[-79.0, "Geht zusammen weiter.", "Geht zusammen weiter."],
	]


func tip(p: Player, partner: Player, power: String) -> String:
	var z := p.position.z
	if z > -20.0:
		return "Die Tür ist offen, weiter!" if steps.solved else "Wartet aufeinander, hier braucht es euch beide."
	var bath := bath_tip(p, partner, power, _baths)
	if bath != "":
		return bath
	if z > -24.0:
		return "Geht zusammen weiter."
	if partner.position.z > -66.0 and z < -66.5:
		return "%s fehlt noch. Geht den Wind zusammen an, Eiswürfel voraus." % Tips.NAMES[partner.kind]
	if z > -79.0:
		return "Die Tür ist offen, weiter!" if slider.solved else "Wartet aufeinander, hier braucht es euch beide."
	return "Zusammen ins Licht!"
