extends LevelCase
## Schlüssel finden, aufheben, tragen und im richtigen Schloss umdrehen.


func _key(form: int) -> LostKey:
	for key: LostKey in get_tree().get_nodes_in_group("keys"):
		if key.form == form and room.is_ancestor_of(key):
			return key
	return null


func _lock() -> KeyLock:
	return room.get_node("%Schloss")


## Stellt eine Figur neben den Schlüssel und lässt sie zugreifen.
func _grab(kind: int, key: LostKey) -> void:
	person(kind).place(key.global_position + Vector3(0.5, 0.1, 0))
	await frames(4)
	await tap_button(kind, JOY_BUTTON_X)


func test_every_lock_has_its_key() -> void:
	var locks := 0
	for title: String in Game.LEVELS:
		await open_level("levels/" + title)
		await frames(20)
		for riddle: Riddle in get_tree().get_nodes_in_group("riddles"):
			if riddle is KeyLock:
				locks += 1
				check_eq(riddle.keys().size(), riddle.forms.size(), title + ": Schlüssel")
				check(not riddle.door.is_open, title + ": zu")
		for key: LostKey in get_tree().get_nodes_in_group("keys"):
			check(key.global_position.distance_to(key._home) < 1.0, "%s: %s liegt noch da, %s statt %s" % [title, key.name, key.global_position, key._home])
			check(not is_nan(key._ground(key.global_position)), "%s: %s liegt auf Boden" % [title, key.name])
			var space := key.get_world_3d().direct_space_state
			var ball := PhysicsShapeQueryParameters3D.new()
			ball.shape = SphereShape3D.new()
			ball.shape.radius = 0.3
			ball.transform.origin = key.global_position + Vector3.UP * 0.75
			ball.collision_mask = Block.WORLD_LAYER
			check(space.intersect_shape(ball, 1).is_empty(), "%s: %s steckt in nichts" % [title, key.name])
		room.queue_free()
		await frames(3)
	check(locks >= 8, "%d Schlösser" % locks)


func test_carry_hand_over_and_open() -> void:
	await open_level("levels/zuckerdose")
	unleash()
	var key := _key(LostKey.Form.STERN)
	await _grab(FUNKE, key)
	check(key.carrier == person(FUNKE) and key.found, "Funke trägt ihn")
	check(Tips.for_player(room, person(FUNKE)).contains("Schloss"), "Hinweis: " + Tips.for_player(room, person(FUNKE)))
	person(EIS).place(person(FUNKE).global_position + Vector3(-1.0, 0, 0))
	await frames(3)
	await tap_button(EIS, JOY_BUTTON_X)
	check(key.carrier == person(EIS) and person(FUNKE).carrying == null and person(EIS).carrying == key, "aus der Hand genommen")
	put(FUNKE, Vector3(-2, 1.05, -8.6))
	put(EIS, Vector3(1, 1.05, -8.4))
	await frames(80)
	check(_lock().solved and _lock().door.is_open and key.used and person(EIS).carrying == null, "offen")


func test_wrong_key_does_not_fit() -> void:
	await open_level("levels/glas")
	unleash()
	var moon := _key(LostKey.Form.MOND)
	await _grab(FUNKE, moon)
	put(FUNKE, Vector3(1, 3.05, -76.6))
	await frames(60)
	check(not _lock().solved and moon.carrier == person(FUNKE), "passt nicht")


func test_ice_holds_it_until_thawed() -> void:
	await open_level("levels/glas")
	unleash()
	var key := _key(LostKey.Form.HERZ)
	check(key.is_wrapped(), "im Eis")
	await _grab(EIS, key)
	check(key.carrier == null, "festgefroren")
	person(EIS).place(key.global_position + Vector3(3, 0.1, 0))
	person(FUNKE).place(key.global_position + Vector3(-1.4, 0.1, 0))
	await frames(3)
	person(FUNKE).facing = Vector3.RIGHT
	button(FUNKE, JOY_BUTTON_A, true)
	await frames(60)
	button(FUNKE, JOY_BUTTON_A, false)
	check(not key.is_wrapped(), "aufgetaut")
	await tap_button(FUNKE, JOY_BUTTON_X)
	check(key.carrier == person(FUNKE), "jetzt geht es")


func test_two_keys_need_two_hands() -> void:
	await open_level("levels/butterdose")
	unleash()
	for form: int in [LostKey.Form.STERN, LostKey.Form.RAUTE]:
		_key(form).free_it()
	await _grab(FUNKE, _key(LostKey.Form.STERN))
	await _grab(EIS, _key(LostKey.Form.RAUTE))
	put(FUNKE, Vector3(-1, 3.45, -80))
	await frames(60)
	check(not _lock().solved and _lock()._filled.size() == 1, "einer reicht nicht")
	put(EIS, Vector3(1, 3.45, -80))
	await frames(60)
	check(_lock().solved, "beide zusammen")


## Er geht nie verloren: nicht im Abgrund, nicht hinter einem Aufzug, nicht nach dem Weiterspielen.
func test_never_lost() -> void:
	await open_level("levels/glas")
	unleash()
	var key := _key(LostKey.Form.HERZ)
	key.free_it()
	await _grab(FUNKE, key)
	put(FUNKE, Vector3(0, 3.05, -62))
	await frames(10)
	person(FUNKE).place(person(FUNKE).global_position + Vector3(0, 0, 0) + Vector3.UP * 0.1)
	key.global_position = Vector3(300, 0, 300)
	person(FUNKE).position = Vector3(300, 0, 300)
	person(FUNKE).drop()
	check(key.global_position.distance_to(room.world(Vector3(0, 3, -62))) < 3.0, "zurück an die letzte feste Stelle: %s" % key.global_position)
	for kind: int in [FUNKE, EIS]:
		put(kind, Vector3(kind * 2 - 1, 3.05, -90))
	await frames(30)
	key._alone = LostKey.PATIENCE
	await frames(20)
	check(plan(key).z < -88.0, "nachgekommen: %s" % plan(key))
	room.go_to_checkpoint(3)
	await frames(20)
	check(absf(plan(key).z + 63.0) < 1.0 and not key.is_wrapped(), "liegt am Kontrollpunkt: %s" % plan(key))
	room.go_to_checkpoint(4)
	await frames(5)
	check(key.used and not key.visible, "hinter dem Schloss braucht ihn niemand")
	room.go_to_checkpoint(0)
	await frames(20)
	check(key.is_wrapped() and key.global_position.distance_to(key._home) < 0.5, "von vorn: wieder im Eis")


func test_mercy_brings_it() -> void:
	await open_level("levels/zuckerdose")
	unleash()
	put(FUNKE, Vector3(-1, 1.05, -8.6))
	put(EIS, Vector3(1, 1.05, -8.6))
	await frames(10)
	check(Tips.for_player(room, person(EIS)).contains("Stern"), "Ziel: " + Tips.for_player(room, person(EIS)))
	_lock().waiting = KeyLock.MERCY
	await frames(100)
	check(plan(_key(LostKey.Form.STERN)).z < -7.0, "kommt von selbst")


func test_chest_pays_once() -> void:
	await open_level("levels/glas")
	unleash()
	var chest: KeyChest = room.get_node("World/Truhe")
	var key := _key(LostKey.Form.MOND)
	await _grab(EIS, key)
	person(EIS).place(chest.global_position + Vector3(0, 0.1, 1.6))
	await frames(90)
	check(chest.is_open and chest._treasure.visible and key.used, "Truhe offen")


## Wer Kälte auf Eis hält, löst nicht jedes Mal den vollen Effekt aus. Das ließ das Spiel ruckeln.
func test_holding_power_stays_quiet() -> void:
	var reaction := Reaction.new(Reaction.Kind.WATER)
	var changes := [0]
	reaction.changed.connect(func(_state: Reaction.State) -> void: changes[0] += 1)
	for i in 60:
		reaction.apply(Reaction.Power.COLD)
		reaction.tick(0.1)
	check_eq(reaction.state, Reaction.State.ICE, "bleibt Eis")
	check_eq(changes[0], 1, "nur ein Wechsel")
