extends LevelCase
## Tropfen, Murmeln und Gasflammen: wen sie treffen, wer sie abfängt und dass es von Abschnitt zu Abschnitt schwerer wird.

const HERE := Vector3(0, 0.05, 0)


func _put(hazard: Hazard) -> void:
	await open_level("levels/zuckerdose")
	careful = false
	hazard.every = 3.0
	room.get_node("World").add_child(hazard)
	hazard.position = Vector3(0, 0, -4)
	hazard.time = 1.5
	for kind: int in [FUNKE, EIS]:
		person(kind).place(Vector3(-4 + kind * 8, 0.05, 0))


func _hit(kind: int, seconds := 2.4) -> bool:
	for i in int(seconds * 60):
		await frames(1)
		if person(kind).stunned > 0.0:
			return true
	return false


func test_drip_hits_only_funke() -> void:
	await _put(Drip.new())
	person(EIS).place(Vector3(0, 0.05, -4))
	check(not await _hit(EIS), "Eiswürfel bleibt trocken")
	person(EIS).place(Vector3(4, 0.05, 0))
	person(FUNKE).place(Vector3(0, 0.05, -4))
	check(await _hit(FUNKE, 3.2), "Funke wird getroffen")
	check(person(FUNKE).danger.exposure > 0.5 and not person(FUNKE).danger.helpless, "geschwächt, nicht hilflos")


func test_eis_shields_funke() -> void:
	await _put(Drip.new())
	person(FUNKE).place(Vector3(0.5, 0.05, -4))
	person(EIS).place(Vector3(-0.4, 0.05, -4))
	check(not await _hit(FUNKE, 3.4), "Eiswürfel fängt den Tropfen auf")


func test_jet_hits_only_eis_and_funke_smothers_it() -> void:
	await _put(GasJet.new())
	person(FUNKE).place(Vector3(0, 0.05, -4))
	check(not await _hit(FUNKE, 3.2), "Funke bleibt heil")
	person(EIS).place(Vector3(0.6, 0.05, -4))
	check(not await _hit(EIS, 3.4), "Funke erstickt die Flamme")
	person(FUNKE).place(Vector3(-4, 0.05, 0))
	person(EIS).place(Vector3(0, 0.05, -4))
	check(await _hit(EIS, 3.4), "allein trifft sie Eiswürfel")


func test_roller_hits_both_but_can_be_jumped() -> void:
	for kind: int in [FUNKE, EIS]:
		await _put(Roller.new())
		person(kind).place(Vector3(0, 0.05, -4))
		check(await _hit(kind, 3.2), "getroffen")
		check(person(kind).guarded > 0.0, "danach kurz sicher")
		room.queue_free()
		await frames(2)
	await _put(Roller.new())
	var marble: Roller = get_tree().get_nodes_in_group("hazards")[0]
	person(FUNKE).place(Vector3(0, 0.05, -4))
	for i in 170:
		await frames(1)
		if marble.hits(person(FUNKE).position, FUNKE, 0.2, 0.1):
			await hold(FUNKE, JOY_BUTTON_A, 0.35)
			break
	check(not await _hit(FUNKE, 0.8), "darübergesprungen")


func test_prediction_matches() -> void:
	await _put(Roller.new())
	var marble: Roller = get_tree().get_nodes_in_group("hazards")[0]
	var soon := marble.place(1.0)
	await frames(60)
	check_near(marble.place(), soon, 0.15, "vorhergesagt")


## Haltezeiten sinken, Gefahren und Tempo nehmen zu.
func test_every_level_is_harder() -> void:
	var before := 99.0
	for title: String in ["zuckerdose", "glas", "popcorn", "herdkante"]:
		await open_level("levels/" + title)
		var shortest := 99.0
		for thing: Thing in get_tree().get_nodes_in_group("things"):
			if thing.hold_time > 0.0:
				shortest = minf(shortest, thing.hold_time)
		check(shortest < before, "%s hält %.1f s, vorher %.1f s" % [title, shortest, before])
		before = shortest
		if title == "zuckerdose":
			check_eq(get_tree().get_nodes_in_group("hazards").size(), 0, "der Anfang ist friedlich")
		else:
			check(get_tree().get_nodes_in_group("hazards").size() > 0, title + " hat Gefahren")
		if title == "herdkante":
			room.front.position.z = 0.0
			var slow: float = room.front.speed()
			room.front.position.z = -110.0
			check(room.front.speed() > slow + 0.3, "die Hitze wird schneller")
		room.queue_free()
		await frames(3)


func test_tips_explain_hazards() -> void:
	await open_level("levels/glas")
	await start_at(3)
	person(FUNKE).place(Vector3(0, 3.05, -64))
	check(Tips.for_player(room, person(FUNKE)).contains("Tropfen"), "Hinweis für Funke")
	person(EIS).place(Vector3(0, 3.05, -64))
	check(Tips.for_player(room, person(EIS)).contains("Tropfen"), "Hinweis für Eiswürfel")
