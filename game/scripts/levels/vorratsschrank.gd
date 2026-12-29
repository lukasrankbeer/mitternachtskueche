extends Level
## Abschnitt 5: Fluchtraum. Die Klappe fällt zu, hinaus geht es nur um Mitternacht.

@onready var pantry: Pantry = %Schrank


func _ready() -> void:
	super()
	sights = [
		[-22.0, "Ein offener Vorratsschrank. Es riecht nach Keksen.", "Ein offener Vorratsschrank. Es riecht nach Keksen."],
	]


func tip(p: Player, _partner: Player, _power: String) -> String:
	if p.position.z > -36.0:
		return "Die Tür ist offen, weiter!" if pantry.solved else "Geht zusammen hinein, was soll schon passieren?"
	return "Frische Luft! Zusammen ins Mondlicht."
