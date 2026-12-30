extends Level
## Zweiter Boss: im Windschatten zum Hebel, über Schollen aus seinen Schneebällen, dann auftauen.

const TRACK := [Vector2(-8, -26), Vector2(-33, -48), Vector2(-60, -66)]
const DARK := -9.8

var phase := 0
var _turn := 0

@onready var boss: Frostbart = %Frostbart
@onready var lever: Handle = %Lever
@onready var dome: Thing = %Dome
@onready var wall: Thing = %Eiswand
@onready var heart: HeartDials = %Regler
@onready var _gates: Array[Node] = %Gates.get_children()
@onready var _winds: Array[Node] = %Winds.get_children()


func _ready() -> void:
	super()
	help_after = 10.0
	guided = false
	boss.aim = _targets
	for floe: Floe in %Floes.get_children():
		boss.floes.append(floe)
	lever.pulled.connect(_next_phase.bind(1))
	dome.reaction.changed.connect(func(state: Reaction.State) -> void:
		if state == S.BROKEN:
			_next_phase(2))
	heart.step_done.connect(func(number: int) -> void:
		boss.thaw = number / float(HeartDials.ROUNDS)
		boss.ouch())
	boss.active = true
	_place_boss(true)


func go_to_checkpoint(number: int) -> void:
	phase = number
	super(number)
	boss.thaw = 0.0
	_place_boss(true)


func sight(p: Player) -> String:
	match phase:
		0:
			return "Der Frostbart pustet! Hinten ist ein Hebel."
		1:
			if plan(p).z > -44.5:
				return "Das Wasser ist salzig, es friert nicht zu. Aber was machen seine Schneebälle?"
			return "Ein Glasregler, wie beim Toaster."
	return "Zwei Regler! Vielleicht taut er auf."


func tip(p: Player, partner: Player, power: String) -> String:
	var funke := p.kind == Player.Kind.FUNKE
	var z := plan(p).z
	if p.stunned > 0.0:
		return "Autsch! Achte auf die roten Schatten am Boden."
	match phase:
		0:
			if z > -14.0 and wall.reaction.state != S.BROKEN:
				return "Eine Eiswand! Haltet beide kurz nacheinander eure Kraft darauf (%s)." % power
			return "Der Hebel! Haltet beide gleichzeitig %s." % p.input.key_name(&"grab") if z < -23.5 and plan(partner).z < -23.5 \
				else "Weiter zum Hebel, zusammen!"
		1:
			if z > -28.0:
				return "Er ist sauer! Durchs Tor."
			if z > -45.0:
				return "Eiswürfel lockt die Schneebälle aufs Wasser. Lauf nur über die weißen Schollen, sie tauen bald!" if funke \
					else "Er zielt auf dich! Lauf ins Salzwasser voraus. Wo sein Schneeball landet, entsteht eine Scholle für Funke."
			if plan(partner).z > -45.0:
				return "Warte auf Eiswürfel." if funke else "Funke fehlt noch. Geh zurück ins Wasser und lock Schneebälle dorthin."
			return "Der Glasregler! Haltet beide kurz nacheinander eure Kraft darauf (%s)." % power
	if z > -54.5:
		return "Weiter! Jetzt taut ihr ihn auf."
	return "Haltet beide zugleich %s an eurem Regler (deiner ist %s). Weicht den Schatten aus, danach wechseln die Seiten." % [power, "orange" if funke else "blau"]


func _rules(_delta: float) -> void:
	for i in _gates.size():
		if phase > i:
			_gates[i].open()
		else:
			_gates[i].close()
	for wind: Gust in _winds:
		wind.blowing = phase == 0 and not lever.is_pulled
	boss.interval = [4.2, 2.5, 3.4][phase]
	_place_boss(false)


## Er gleitet auf seiner Schiene neben beiden her.
func _place_boss(now: bool) -> void:
	var middle := (plan(session.players[0]).z + plan(session.players[1]).z) / 2.0
	var track: Vector2 = TRACK[phase]
	boss.goal = world(Vector3(-9.8, -2.4, clampf(middle - 3.5, track.y, track.x)))
	if now:
		boss.stand_at(boss.goal)


## Erst abwechselnd, auf dem Wasser immer auf Eiswürfel, am Ende auf beide.
func _targets() -> Array[Vector3]:
	var spots: Array[Vector3] = []
	_turn += 1
	for p in session.players:
		if not p.can_act or route.is_between(p.global_position):
			continue
		var wanted := phase == 2 or phase == 1 and p.kind == Player.Kind.EIS or phase == 0 and p.kind == _turn % 2
		if wanted and not _winds.any(func(w: Gust) -> bool: return w.blowing and w.contains(p.position)):
			spots.append(Vector3(p.position.x, world(Vector3(0, 0, plan(p).z)).y, p.position.z))
	return spots


func _on_checkpoint() -> void:
	phase = maxi(phase, checkpoint)


func _next_phase(next: int) -> void:
	if phase >= next:
		return
	phase = next
	boss.ouch()


func _is_solved() -> bool:
	if not heart.is_done():
		return false
	boss.active = false
	boss.fall_asleep()
	return true
