extends Level
## Boss: Toasttreppe und Hebel, glühender Boden und Regler, Wasser, Mais und Stecker.

const PLACES: Array[float] = [-8.0, -29.0, -51.0]

## Hebel-Ebene: verdeckt später die Sicht und verschwindet, sobald beide unten sind.
const DECK_HEIGHT := 5.0
const DECK_END := -18.3

var phase := 0
var _deck: Array[Node3D] = []
var _deck_shown := true

@onready var toaster: Toaster = %Toaster
@onready var lever: Handle = %Lever
@onready var plug: Handle = %Plug
@onready var dome: Thing = %Dome
@onready var spill: Thing = %Spill
@onready var corn: Corn = %Mais
@onready var _gates: Array[Node] = %Gates.get_children()
@onready var _slots: Array[Node] = %Slots.get_children()


func _ready() -> void:
	toaster = %Toaster
	for slot: ToastSlot in %Slots.get_children():
		toaster.slots.append(slot)
	super()
	lever.pulled.connect(_next_phase.bind(1))
	dome.reaction.changed.connect(func(state: Reaction.State) -> void:
		if state == S.BROKEN:
			_next_phase(2))
	toaster.active = true
	help_after = 10.0
	for part: Node3D in [%Lever, _gates[0]] + $World/Schmuck.crumbs.get_children() + $World/Blocks.get_children() + %Stars.get_children() + $World/Schmuck.get_children():
		if part.position.y >= DECK_HEIGHT and part.position.z > DECK_END and not part is SpotLight3D and not (part is Block and part.invisible):
			_deck.append(part)


func go_to_checkpoint(number: int) -> void:
	phase = number
	super(number)
	toaster.stand_at(PLACES[phase])


func sight(p: Player) -> String:
	match phase:
		0:
			return "Da oben ist ein Hebel. Der Toaster schießt Toast, und rechts liegt Butter." if p.position.y < 5.0 else "Ein Hebel für vier Hände."
		1:
			return "Der Boden glüht, und hinten steht ein gläserner Regler."
	return "Da drüben steckt sein Stecker! Mais liegt auch noch da." if p.position.y < 3.0 else "Der Stecker sitzt fest."


func tip(p: Player, partner: Player, power: String) -> String:
	if p.stunned > 0.0:
		return "Autsch! Achte auf die roten Schatten am Boden."
	var funke := p.kind == Player.Kind.FUNKE
	var grab := p.input.key_name(&"grab")
	match phase:
		0:
			return _stairs_tip(p, funke, power, grab)
		1:
			if p.position.z > -18.0:
				return "Er ist sauer! Durchs Tor und hinunter."
			if p.position.z > -35.0:
				return "Saug einen Weg für Eiswürfel frei: vor jede Fläche stellen und %s halten." % power if funke \
					else "Der Boden glüht. Geh nur auf die dunklen Felder, die Funke für dich abkühlt."
			if partner.position.z > -35.0:
				return "Hol Eiswürfel nach: Kühle die Felder ab, %s halten." % power if funke else "Warte auf Funke."
			return "Der Glasregler! Haltet beide kurz nacheinander eure Kraft darauf (%s)." % power
	if p.position.y > 3.0:
		return "Der Stecker! Haltet beide gleichzeitig %s." % grab if partner.position.y > 3.0 \
			else "%s fehlt noch. Spring zurück und holt neuen Mais." % Tips.NAMES[partner.kind]
	if corn.reaction.state != S.RAW:
		return "Plopp! Steuert in der Luft nach vorn!"
	if spill.reaction.state != S.ICE and p.position.z > -54.0 and funke:
		return "Eiswürfel friert dir das Wasser zu."
	if funke:
		return "Stell dich dicht an den Mais, warte auf Eiswürfel und halte %s." % power if corn.position.z < -56.5 \
			else "Geh übers Eis bis zur Wand, Eiswürfel bringt den Mais."
	if corn.carrier == null and corn.position.z > -56.5:
		return "Heb den Mais auf: Stell dich daneben und drück %s." % grab
	if partner.position.z > -54.0:
		return "Friere das Wasser für Funke zu: %s halten. Den Mais kannst du dabei tragen." % power
	return "Trag den Mais bis an die Wand und leg ihn mit %s ab." % grab if corn.carrier != null \
		else "Bleib dicht beim Mais und steuere nach vorn, wenn er ploppt!"


func _stairs_tip(p: Player, funke: bool, power: String, grab: String) -> String:
	if p.position.y > 5.0:
		return "Der Hebel! Haltet beide gleichzeitig %s." % grab
	var missing := _slots.filter(func(s: ToastSlot) -> bool: return not s.is_fixed())
	if missing.is_empty():
		return "Die Treppe steht! Hinauf zum Hebel."
	if missing.any(func(s: ToastSlot) -> bool: return s.has_toast):
		return "Der Toast klebt! Eiswürfel macht ihn fest." if funke \
			else "Der Toast klebt! Stell dich daneben und halte %s, dann wird er zur Stufe." % power
	if missing.any(func(s: ToastSlot) -> bool: return s.wants_toast()):
		return "Weg da! Gleich landet Toast in der weichen Butter."
	return "Schmilz einen Butterfleck rechts (%s halten). Darin bleibt der Toast kleben." % power if funke \
		else "Weich den Schatten aus. Funke schmilzt gleich Butter, danach bist du dran."


func _rules(_delta: float) -> void:
	for i in _gates.size():
		if phase > i:
			_gates[i].open()
		else:
			_gates[i].close()
	var below := phase > 0 and session.players.all(func(p: Player) -> bool: return p.position.z < DECK_END and p.position.y < DECK_HEIGHT)
	if below == _deck_shown:
		_deck_shown = not below
		for part in _deck:
			part.visible = _deck_shown and not (part is Star and part.taken)
	toaster.interval = [3.4, 3.8, 3.4][phase]
	# Ab der zweiten Runde zielt er auf beide zugleich.
	toaster.shots = [1, 2, 2][phase]


func _on_checkpoint() -> void:
	phase = maxi(phase, checkpoint)


func _next_phase(next: int) -> void:
	if phase >= next:
		return
	phase = next
	toaster.hop_to(PLACES[phase])


func _is_solved() -> bool:
	if not plug.is_pulled:
		return false
	toaster.active = false
	toaster.fall_asleep()
	return true
