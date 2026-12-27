extends Stage

const K := Reaction.Kind
const S := Reaction.State

var session: Session
var funke: Player
var eis: Player
var hazard: Thing


## Boden mit einer Gefahr, 6 Einheiten lang, vor den Figuren (Richtung +x).
func scene(kind: Reaction.Kind) -> void:
	block(Vector3(8, 1, 10), Vector3(-4, 0, 0))
	block(Vector3(30, 1, 10), Vector3(15, -0.4, 0))
	hazard = Thing.new()
	hazard.kind = kind
	hazard.size = Vector3(8, 0.4, 10)
	hazard.position = Vector3(4, 0, 0)
	add_child(hazard)
	funke = player(Player.Kind.FUNKE, Vector3(-1, 0, 0))
	eis = player(Player.Kind.EIS, Vector3(-1, 0, 2))
	session = Session.new()
	session.players = [funke, eis]
	add_child(session)
	session.set_checkpoint(Vector3(-4, 0, 0))
	await frames(5)


func test_helpless_after_3s() -> void:
	var d := Danger.new()
	var seen := [0]
	d.went_helpless.connect(func() -> void: seen[0] += 1)
	d.tick(2.9, true)
	check(not d.helpless, "2,9 s")
	d.tick(0.2, true)
	check(d.helpless, "3,1 s")
	d.tick(1.0, true)
	check_eq(seen[0], 1, "Signal nur einmal")


func test_recovers_outside() -> void:
	var d := Danger.new()
	d.tick(2.0, true)
	d.tick(1.5, false)
	check_near(d.exposure, 0.5, 0.001)
	d.tick(5.0, false)
	check_near(d.exposure, 0.0, 0.001)
	d.tick(4.0, true)
	d.tick(9.0, false)
	check(d.helpless, "hilflos bleibt, bis jemand rettet")
	d.rescue()
	check(not d.helpless and d.exposure == 0.0, "gerettet")


func wade_until_helpless(p: Player) -> void:
	steer(p, Vector2(1, 0))
	for i in 300:
		await frames(1)
		if p.danger.helpless:
			break
	steer(p, Vector2.ZERO)
	await frames(50)


func rescue(helper: Player, victim: Player) -> void:
	check(victim.danger.helpless and not victim.can_act, "ist hilflos")
	check(victim.position.x < 1.0, "liegt am Rand, wo sie hineinging: %s" % victim.position)
	helper.place(Vector3(-0.8, 0.05, 0))
	helper.facing = Vector3.RIGHT
	await frames(3)
	press(helper, JOY_BUTTON_B)
	await frames(80)
	check(victim.danger.helpless, "nach 1,3 s noch nicht gerettet")
	await frames(20)
	check(victim.can_act and not victim.danger.helpless, "nach 1,6 s gerettet")


func test_ice_rescues_funke() -> void:
	await scene(K.WATER)
	await wade_until_helpless(funke)
	await rescue(eis, funke)
	check_eq(hazard.reaction.state, S.ICE)


func test_funke_rescues_eis() -> void:
	await scene(K.PLATE)
	await wade_until_helpless(eis)
	await rescue(funke, eis)
	check_eq(hazard.reaction.state, S.COOLED)


func test_thawing_ice_gives_full_3s() -> void:
	await scene(K.WATER)
	hazard.reaction.apply(Reaction.Power.COLD)
	funke.place(Vector3(4, 0.05, 0))
	await frames(8 * 60 + 10)
	check_eq(hazard.reaction.state, S.WATER, "getaut")
	await frames(150)
	check(not funke.danger.helpless, "nach 2,6 s noch nicht")
	await frames(60)
	check(funke.danger.helpless, "nach 3,6 s")


func test_power_stops_when_helpless() -> void:
	await scene(K.WATER)
	press(funke, JOY_BUTTON_B)
	await wade_until_helpless(funke)
	check(not funke.power.is_active() and funke.power.target == null, "keine Kraft")
	for down: bool in [false, true]:
		var e := InputEventJoypadButton.new()
		e.device = funke.input.device
		e.button_index = JOY_BUTTON_B
		e.pressed = down
		funke.input.feed(e)
	await frames(40)
	check(not funke.power.is_active(), "auch neu gedrückt keine Kraft")
	press(funke, JOY_BUTTON_A)
	await frames(10)
	check(funke.position.y < 0.0, "kein Sprung")
