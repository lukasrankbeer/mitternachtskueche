extends LevelCase
## Jeder Sternenzucker ist mit echten Eingaben erreichbar, allein durch Laufen und Springen.


func collect_all(title: String) -> void:
	await open_level("levels/" + title)
	unleash()
	room.process_mode = Node.PROCESS_MODE_ALWAYS
	if room.get("front") != null:
		room.front.set_physics_process(false)
	if room.get("toaster") != null:
		room.toaster.active = false
	if room.get("boss") != null:
		room.boss.active = false
	for wind: Node in get_tree().get_nodes_in_group("hazards"):
		if wind is Gust:
			wind.blowing = false
			wind.set_physics_process(false)
	check_eq(room.stars.size(), Game.STARS, "Anzahl")
	for star: Star in room.stars:
		var at := star.global_position
		var kind := EIS
		for thing: Thing in get_tree().get_nodes_in_group("things"):
			if thing.covers(at) and thing.reaction.state == S.HOT:
				kind = FUNKE
		var p := person(kind)
		# Von der Seite, sonst vom Boden dahinter.
		for from: Vector3 in [Vector3(-signf(plan(star).x) * 2.8, 2.3, 0), Vector3(0, 0.3, -2.8)]:
			if star.taken:
				break
			p.danger.rescue()
			p.place(at + from)
			await frames(50)
			for i in 60 * 6:
				steer_at(kind, at.x, at.z)
				button(kind, JOY_BUTTON_B, i % 50 < 25)
				await frames(1)
				if star.taken:
					break
		check(star.taken, "%s bei %s, Figur bei %s" % [star.name, at, p.position])
	check_eq(room.stars_taken(), Game.STARS, "alle")


func test_zuckerdose() -> void:
	await collect_all("zuckerdose")


func test_glas() -> void:
	await collect_all("glas")


func test_butterdose() -> void:
	await collect_all("butterdose")


func test_popcorn() -> void:
	await collect_all("popcorn")


func test_vorratsschrank() -> void:
	await collect_all("vorratsschrank")


func test_herdkante() -> void:
	await collect_all("herdkante")


func test_toaster() -> void:
	await collect_all("toaster")


func test_tuerfach() -> void:
	await collect_all("tuerfach")


func test_gemuesefach() -> void:
	await collect_all("gemuesefach")


func test_eisschale() -> void:
	await collect_all("eisschale")


func test_eisfach() -> void:
	await collect_all("eisfach")


func test_saved_until_new_game() -> void:
	Settings.use_file("user://test_sterne.cfg")
	Game.store_star(1, 0)
	Game.store_star(1, 9)
	Game.store_star(1, 9)
	check_eq(Game.stars_in(1), 2, "zwei gemerkt")
	check(Game.has_star(1, 9) and not Game.has_star(1, 3) and not Game.has_star(0, 0), "genau diese")
	check_eq(Game.all_stars(), 2)
	Game.new_game()
	check_eq(Game.all_stars(), 2, "erst beim Start gelöscht")
	Game.start()
	check_eq(Game.all_stars(), 0, "neues Spiel, neue Suche")
	await frames(5)
