extends LevelCase
## Kleinkram am Weg, Glühwürmchen, Silhouetten und die Räume, in denen man etwas auslösen kann.


func test_toys_stand_everywhere_and_never_hold_anyone() -> void:
	for title in Game.LEVELS:
		await open_level("levels/" + title)
		var toys := get_tree().get_nodes_in_group("playthings").filter(func(t: Plaything) -> bool: return not t.get_parent() is SecretRoom)
		check(toys.size() >= 6 if room.song != "boss" else toys.is_empty(), "%s: %d Sachen" % [title, toys.size()])
		for toy: Plaything in toys:
			check(toy.find_children("*", "CollisionObject3D", true, false).is_empty(), "%s hält niemanden auf" % title)
		room.queue_free()
		await frames(3)


func test_every_toy_answers() -> void:
	await open_level("levels/zuckerdose")
	unleash()
	put(EIS, Vector3(4, 0.1, 0.5))
	for what: Plaything.What in Plaything.What.values():
		var toy := Plaything.make(what, room.world(Vector3(0, 0, -4)), 1)
		room.add_child(toy)
		put(FUNKE, Vector3(0, 0.1, 0.5))
		await frames(5)
		check_eq(toy.touches, 0, "%d wartet" % what)
		check(await go({FUNKE: Vector2(0, -6)}, 3.0), "läuft hindurch")
		check(toy.touches >= 1, "%d antwortet" % what)
		if what == Plaything.What.TEALIGHT:
			check(toy.lit, "Funke zündet es an")
			put(EIS, Vector3(0, 0.1, -4))
			put(FUNKE, Vector3(4, 0.1, 0.5))
			await frames(5)
			check(not toy.lit, "Eiswürfel löscht es")
			put(EIS, Vector3(4, 0.1, 0.5))
		toy.queue_free()


func test_every_look_bounces() -> void:
	await open_level("levels/zuckerdose")
	unleash()
	for look: Pudding.Look in Pudding.Look.values():
		var soft := Pudding.new()
		soft.look = look
		soft.position = room.world(Vector3(0, 0, -4))
		room.add_child(soft)
		put(EIS, Vector3(0, 1.4, -4))
		var top := 0.0
		for i in 70:
			await frames(1)
			top = maxf(top, person(EIS).position.y)
		check(top > 2.0, "%d federt: %.1f" % [look, top])
		soft.queue_free()
		await frames(2)


func test_firefly_shows_the_way_when_called() -> void:
	await open_level("levels/zuckerdose")
	var fly := room.firefly
	fly._left = 0.0
	put(FUNKE, Vector3(-1, 0.1, 0))
	put(EIS, Vector3(1, 0.1, 0))
	await frames(60)
	check(not fly.is_guiding() and not fly.visible, "ruht")
	fly.hear(person(FUNKE))
	await frames(90)
	check(fly.visible, "kommt auf Zuruf")
	check(room.route.length_at(fly.global_position) > room.route.length_at(person(FUNKE).position) + 1.5, "fliegt voraus")
	fly._left = 0.0
	room._stuck = Firefly.PATIENCE + 1.0
	check(fly.is_guiding(), "kommt von selbst, wenn nichts vorangeht")


func test_both_have_a_silhouette() -> void:
	await open_level("levels/zuckerdose")
	for p in room.session.players:
		check(p.figure.ghost != null and p.figure.ghost.visible, "leuchtet hinter Gegenständen")


func test_scenes_live_behind_every_way() -> void:
	for title in Game.LEVELS:
		await open_level("levels/" + title)
		var scenes := get_tree().get_nodes_in_group("dioramas").filter(func(d: Diorama) -> bool: return d.what != "leer")
		check(scenes.size() >= 3, "%s: %d Szenen" % [title, scenes.size()])
		for scene: Diorama in scenes:
			check(scene.find_children("*", "CollisionObject3D", true, false).is_empty(), "nur Kulisse")
		room.queue_free()
		await frames(3)


func _enter(kind: SecretRoom.Kind) -> SecretParlor:
	await open_level("levels/zuckerdose")
	unleash()
	var h := Hideout.new()
	h.room = kind
	h.room_at = Vector3(1000, 0, 0)
	room.get_node("World").add_child(h)
	h.owner = room
	h.inside.receive()
	await frames(5)
	return h.inside


func test_cinema_needs_both_seats() -> void:
	var hall := await _enter(SecretRoom.Kind.CINEMA)
	var here := hall.global_position
	person(FUNKE).place(here + hall.seats[0] + Vector3.UP * 0.1)
	person(EIS).place(here + Vector3(-3.0, 0.1, 2.0))
	await frames(20)
	check_eq(hall._prizes.size(), 2, "einer allein sieht nur den Vorspann")
	person(EIS).place(here + hall.seats[1] + Vector3.UP * 0.1)
	await frames(20)
	check(hall._prizes.is_empty(), "zu zweit läuft der Film")


func test_disco_wants_every_tile() -> void:
	var hall := await _enter(SecretRoom.Kind.DISCO)
	var here := hall.global_position
	for i in hall._tiles.size():
		check_eq(hall._prizes.size(), 2, "noch dunkel")
		person(i % 2).place(here + hall._tiles[i].position + Vector3.UP * 0.05)
		await frames(8)
	check(hall._prizes.is_empty(), "%d Felder an" % hall.tiles_lit)


func test_moon_studio_and_clock() -> void:
	var moon := await _enter(SecretRoom.Kind.SPACE)
	person(EIS).place(moon.global_position + Vector3(0, 0.1, 1.0))
	await frames(10)
	person(EIS).launch(1.2)
	var air := 0
	for i in 150:
		await frames(1)
		air += 0 if person(EIS).is_on_floor() else 1
	check(air > 45, "schwebt %d Bilder" % air)
	room.queue_free()
	await frames(3)
	var hall := await _enter(SecretRoom.Kind.STUDIO)
	person(EIS).place(hall.global_position + Vector3(-1.4, 0.1, 1.6))
	await frames(10)
	person(EIS).place(hall.global_position + Vector3(0.0, 0.1, 0.2))
	await frames(10)
	check(get_tree().get_nodes_in_group("tapser").size() > 0, "bunte Tapser")
	room.queue_free()
	await frames(3)
	var clock := await _enter(SecretRoom.Kind.CLOCKWORK)
	clock.hear(person(FUNKE))
	await frames(20)
	check(clock._bird.position.z > -3.6, "Kuckuck!")
