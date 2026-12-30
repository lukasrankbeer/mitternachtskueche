extends LevelCase

const LEVEL := "levels/vorratsschrank"


func test_playable_from_start_to_goal() -> void:
	await open_level(LEVEL)
	await play_from(0)


func play_from(_point: int) -> void:
	check(await go({FUNKE: Vector2(-0.8, -25), EIS: Vector2(0.8, -25)}, 20), "in den Schrank")
	await frames(30)
	check(room.pantry.is_shut, "Klappe zu")
	check_eq(room.checkpoint, 1, "Kontrollpunkt")
	check(await solve(room.pantry), "Vorratsschrank")
	check(await go({FUNKE: Vector2(-0.8, -47), EIS: Vector2(0.8, -47)}, 15), "hinaus")
	check(await is_finished(), "geschafft")


func test_not_alone() -> void:
	for kind: int in [FUNKE, EIS]:
		check(await farthest_alone(LEVEL, 1, kind, 14) > -36.0, "nicht allein hinaus")


## Hinter der Klappe gibt es kein Zurück.
func test_no_way_back() -> void:
	await open_level(LEVEL)
	unleash()
	for kind: int in [FUNKE, EIS]:
		person(kind).place(Vector3(kind * 3, 0.05, -27))
	await frames(40)
	for i in 240:
		for kind: int in [FUNKE, EIS]:
			steer_to(kind, kind * 3, 0)
			button(kind, JOY_BUTTON_A, i % 50 < 25)
		await frames(1)
	check(person(FUNKE).position.z < -21.9 and person(EIS).position.z < -21.9, "eingesperrt")


func test_one_statement_is_true() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var seen := {}
	for i in 300:
		var where := i % 3
		var claims := CupNook.make_claims(where, random)
		var fits := range(3).filter(func(w: int) -> bool: return CupNook.truths(claims, w) == 1)
		check_eq(fits, [where], "genau eine Lösung")
		seen[str(claims)] = true
	check(seen.size() > 15, "%d verschiedene" % seen.size())


func test_wrong_guesses_start_over() -> void:
	await open_level(LEVEL)
	var r: Pantry = room.pantry
	r.cups.pick((r.cups.hidden + 1) % 3)
	check(not r.cups.solved and r.cups._mouse.visible, "die Maus")
	await frames(130)
	check(not r.cups._mouse.visible, "neue Zettel")
	r.cups.pick(r.cups.hidden)
	check(r.cups.found == 1 and not r.cups.solved, "entwischt")
	await frames(130)
	r.cups.pick((r.cups.hidden + 1) % 3)
	check_eq(r.cups.found, 0, "Fehler setzt zurück")
	r.lens.pick(r.lens.cookies.find((r.lens.wanted + 1) % 8))
	check(not r.lens.solved, "falscher Keks")
	check_eq(r.lens.cookies.size(), 8, "neu gebacken")


## Wasser läuft ohne Eis wieder heraus, und Eis allein füllt nichts.
func test_jar_needs_both() -> void:
	await open_level(LEVEL)
	var jar: JarNook = room.pantry.jar
	for i in 60 * 20:
		jar.warm = 1.0
		await frames(1)
	check(jar.level < 0.3 and not jar.solved, "Loch unten: %.2f" % jar.level)
	for i in 60 * 20:
		jar.warm = 1.0
		jar.frozen[0] = 1.0
		await frames(1)
	check(jar.level < 0.7 and not jar.solved, "Loch oben: %.2f" % jar.level)


func test_cuckoo_tells_the_truth() -> void:
	await open_level(LEVEL)
	var r: Pantry = room.pantry
	for kind: int in [FUNKE, EIS]:
		person(kind).place(Vector3(kind * 2 - 1, 0.05, -31))
	await frames(5)
	r.hear(person(FUNKE))
	r.hear(person(EIS))
	check(not r.is_calling(), "ohne Kuckuck kein Ruf")
	for i in 3:
		r._fit(i)
	for i in 40:
		r.turn_hands(1)
		check(r.true_hour() == (r.shown_hour - r.ahead + 11) % 12 + 1 and r.true_hour() in range(1, 13), "Stunde %d" % r.true_hour())
	r.hear(person(FUNKE))
	check(not r.is_calling(), "einer allein weckt ihn nicht")
	while r.true_hour() != 3:
		r.turn_hands(1)
	r.hear(person(EIS))
	check(r.is_calling() and r._left == 3, "ruft dreimal")
	await frames(60 * 4)
	check(not r.solved, "drei Uhr ist nicht Mitternacht")
	while r.true_hour() != 12:
		r.turn_hands(-1)
	for kind: int in [FUNKE, EIS]:
		r.hear(person(kind))
	await frames(60 * 9)
	check(r.solved and r.door.is_open, "Mitternacht")


## Jede Ecke gibt ihren eigenen Hinweis, und der erste kommt spät.
func test_hints_belong_to_the_corner() -> void:
	await open_level(LEVEL)
	var r: Pantry = room.pantry
	person(FUNKE).place(Vector3(-4.5, 0.05, -31))
	person(EIS).place(Vector3(4.5, 0.05, -31.2))
	await frames(10)
	var texts := [Tips.for_player(room, person(FUNKE)), Tips.for_player(room, person(EIS))]
	check(texts[0].contains("Kekse") and texts[1].contains("Tassen"), str(texts))
	for nook in r.nooks:
		check_eq(nook.hints().size(), 3)
		for pair: Array in [nook.goal()] + nook.hints() + r.hints() + [r.goal()]:
			check(pair[0] != "" and pair[1] != "", nook.name)
	r.lens.waiting = Nook.SLOW_TIMES[0] + 1
	await frames(3)
	check(Tips.for_player(room, person(FUNKE)).contains("Hinweis 1"), "Funkes Ecke")
	check(not Tips.for_player(room, person(EIS)).contains("Hinweis"), "nicht die andere")


## Mit nur einem Gewicht zeigt der Kuckuck von keinem Startwert aus Mitternacht an, mit beiden immer.
func test_clock_needs_both() -> void:
	await open_level(LEVEL)
	var r: Pantry = room.pantry
	var seen := {}
	for round_number in 60:
		r._restart()
		seen[r.true_hour()] = true
		for step: int in Pantry.STEPS:
			for i in 12:
				check((r.true_hour() + step * i) % 12 != 0, "%d Uhr, allein mit %d" % [r.true_hour(), step])
		check(range(6).any(func(a: int) -> bool: return range(6).any(func(b: int) -> bool: return posmod(r.true_hour() + 3 * a - 2 * b, 12) == 0)), "zusammen lösbar")
	check_eq(seen.size(), Pantry.NEEDS.size(), "verschiedene Startwerte")
