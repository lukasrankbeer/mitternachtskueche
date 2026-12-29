extends Level
## Abschnitt 3: aus Butter und Käse eigene Wege bauen, dazwischen Schokolade temperieren.

@onready var butter: Thing = %Butter
@onready var cheese: Thing = %Cheese
@onready var chocolate: Kettle = %Schokolade
@onready var change: SpotChange = %WasIstAnders
@onready var soft_2: Thing = %Soft2


func _ready() -> void:
	super()
	sights = [
		[-13.5, "Eine Lücke, zu weit zum Springen. Und ein großes Stück Butter.", "Eine Lücke, zu weit zum Springen. Und ein großes Stück Butter."],
		[-27.0, "Zu hoch. Der Käse steht da nicht ohne Grund.", "Zu hoch. Der Käse steht da nicht ohne Grund."],
		[-44.0, "Geht zusammen weiter.", "Geht zusammen weiter."],
		[-60.0, "Diese Butter sieht viel weicher aus als die erste.", "Diese Butter sieht viel weicher aus als die erste."],
		[-96.0, "Geht zusammen weiter.", "Geht zusammen weiter."],
	]


func tip(p: Player, partner: Player, power: String) -> String:
	var z := p.position.z
	if z > -13.5:
		return _build(butter, p, power, "Butter", "Lücke", "Die Brücke steht, rüber mit euch!")
	if p.position.y < 3.0:
		return _build(cheese, p, power, "Käse", "Pfütze aus Käse", "Eine Stufe! Spring hinauf und dann nach oben.")
	if z > -44.0:
		return "Die Tür ist offen, weiter!" if chocolate.solved else "Wartet aufeinander, hier braucht es euch beide."
	if z > -60.0:
		return _soft(soft_2, p, partner, power, -60.0)
	if partner.position.z > -60.0:
		return _soft(soft_2, p, partner, power, -60.0)
	if z > -96.0:
		return "Die Tür ist offen, weiter!" if change.solved else "Wartet aufeinander, hier braucht es euch beide."
	return "Zusammen ins Mondlicht!"


func _build(thing: Thing, p: Player, power: String, what: String, where: String, ready: String) -> String:
	var funke := p.kind == Player.Kind.FUNKE
	if thing.reaction.state == S.MELTED:
		return "Jetzt macht Eiswürfel alles wieder fest." if funke \
			else "Stell dich an die %s und halte %s, dann wird alles fest." % [where, power]
	if thing.has_flowed():
		return ready
	return "Stell dich an den %s und halte %s: Alles schmilzt an die richtige Stelle." % [what, power] if funke and what == "Käse" \
		else "Stell dich an die %s und halte %s, sie schmilzt in die Lücke." % [what, power] if funke \
		else "Funke schmilzt zuerst %s. Danach bist du dran." % ("den Käse" if what == "Käse" else "die Butter")


func _soft(thing: Thing, p: Player, partner: Player, power: String, shore: float) -> String:
	if thing.reaction.state == S.SOLID and thing.has_flowed():
		return "Schnell rüber, diese Butter wird gleich wieder weich!"
	if thing.reaction.state == S.MELTED:
		if p.kind == Player.Kind.EIS:
			return "Mach die Butter fest (%s halten) und lauft sofort los. Sie bleibt nicht lange hart." % power
		return "Gleich macht Eiswürfel die Butter fest. Dann lauft sofort los!"
	if p.position.z <= shore and partner.position.z > shore:
		return "Warte auf %s." % Tips.NAMES[partner.kind]
	return _build(thing, p, power, "Butter", "Lücke", "Rüber!")
