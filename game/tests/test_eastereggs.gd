extends LevelCase
## Kleine Überraschungen: Enten, Maus, Katze, Tor, Hüte, Abklatschen, Schlaf, geheime Tastenfolge, eigene Lieder.


func _level(title: String) -> void:
	await open_level("levels/" + title)
	room.process_mode = Node.PROCESS_MODE_ALWAYS


func test_every_level_hides_one_reachable_duck() -> void:
	Settings.use_file("user://test_enten.cfg")
	for i in Game.LEVELS.size():
		Game.current = i
		await _level(Game.LEVELS[i])
		if room.get("toaster") != null:
			room.toaster.active = false
		if room.get("boss") != null:
			room.boss.active = false
		unleash()
		var ducks := get_tree().get_nodes_in_group("ducks")
		check_eq(ducks.size(), 1, Game.LEVELS[i])
		var duck: Duck = ducks[0]
		var kind := EIS
		for thing: Thing in get_tree().get_nodes_in_group("things"):
			if thing.covers(duck.global_position) and thing.reaction.state == S.HOT:
				kind = FUNKE
		var at := duck.global_position
		person(kind).place(at + Vector3(-signf(plan(duck).x) * 3.0, 0.3, 0.0))
		for step in 60 * 5:
			steer_at(kind, at.x, at.z)
			await frames(1)
			if duck.known:
				break
		check(duck.known, "%s: Ente bei %s, Figur bei %s" % [Game.LEVELS[i], at, person(kind).position])
		room.queue_free()
		await frames(3)
		check_eq(Game.all_ducks(), 0, "Übung und Test zählen nicht")
	Game.current = 0


## Im laufenden Spiel wird sie gespeichert und steht danach im Titelbild.
func test_found_duck_stands_on_the_title() -> void:
	Settings.use_file("user://test_ente2.cfg")
	Game.current = 0
	Lobby.reset()
	Lobby.join(PlayerInput.joypad(0))
	Lobby.join(PlayerInput.joypad(1))
	Game.start()
	in_game = true
	await open_level("zuckerdose")
	var duck: Duck = get_tree().get_first_node_in_group("ducks")
	person(EIS).place(duck.global_position + Vector3(0.6, 0.2, 0))
	await frames(20)
	check(Game.has_duck(0), "gemerkt")
	Game.to_title()
	await frames(20)
	check_eq(get_tree().get_nodes_in_group("ducks").size(), 1, "im Titelbild")


func test_calling_together_is_a_high_five() -> void:
	await _level("zuckerdose")
	put(FUNKE, Vector3(-0.6, 0.05, 0))
	put(EIS, Vector3(0.6, 0.05, 0))
	await frames(20)
	room.hear(person(FUNKE))
	check(person(FUNKE).velocity.y <= 0.1, "einer allein genügt nicht")
	room.hear(person(EIS))
	await frames(3)
	check(person(FUNKE).position.y > 0.1 and person(EIS).position.y > 0.1, "beide hüpfen")


func test_mouse_and_cat_answer() -> void:
	await _level("butterdose")
	var mice := get_tree().get_nodes_in_group("mice")
	check_eq(mice.size(), 1, "Maus")
	var mouse: Mouse = mice[0]
	for p in room.session.players:
		p.place(mouse.global_position + Vector3(6.5, 0.3, p.kind))
	await frames(130)
	check(mouse.is_out(), "lugt heraus")
	person(EIS).place(mouse.global_position + Vector3(2.0, 0.3, 0))
	await frames(30)
	check(not mouse.is_out(), "versteckt sich")
	check(get_tree().get_nodes_in_group("ears").size() >= 2, "Ohren")
	get_tree().call_group("ears", "hear", person(EIS))


func test_pea_goal() -> void:
	await _level("butterdose")
	var goals := room.find_children("*", "PeaGoal", true, false)
	check_eq(goals.size(), 1, "Tor")
	var goal: PeaGoal = goals[0]
	var pea: RigidBody3D = goal.crumbs._bodies.back()
	await frames(40)
	pea.global_position = goal.global_position + Vector3(0, 0.3, 1.2)
	pea.linear_velocity = Vector3(0, 0, -7)
	await frames(40)
	check_eq(goal.goals, 1, "Tor gefallen")
	await frames(120)
	check(goal.to_local(pea.global_position).z > 0.5, "Erbse liegt wieder davor")


func test_sleep_and_wake() -> void:
	await _level("zuckerdose")
	var figure: Figure = person(FUNKE).figure
	figure._rest = Figure.SLEEP_AFTER - 0.2
	await frames(40)
	check(figure.asleep, "eingenickt")
	for i in 20:
		steer_to(FUNKE, -3, -2)
		await frames(1)
	check(not figure.asleep, "aufgewacht")


func test_hats() -> void:
	Settings.use_file("user://test_hut.cfg")
	check(not Hats.has(Hats.Kind.COOK), "am Anfang keiner")
	Settings.store("spiel", "hut", Hats.Kind.CROWN)
	check_eq(Hats.worn(), Hats.Kind.NONE, "nicht verdient")
	for level in 2:
		for number in Game.STARS:
			Game.store_star(level, number)
	check(Hats.has(Hats.Kind.COOK) and not Hats.has(Hats.Kind.CROWN), "20 Sterne")
	check_eq(Hats.earned(20), Hats.Kind.COOK)
	check_eq(Hats.earned(21), Hats.Kind.NONE)
	Settings.store("spiel", "rekord", 20)
	Settings.erase("sterne")
	check(Hats.has(Hats.Kind.COOK), "bleibt nach neuem Spiel")
	Settings.store("spiel", "hut", 0)
	Hats.wear(Hats.next())
	check_eq(Hats.worn(), Hats.Kind.COOK)
	await _level("zuckerdose")
	check(person(FUNKE).figure._hat != null and person(EIS).figure._hat != null, "beide tragen ihn")


func test_secret_steps() -> void:
	Settings.use_file("user://test_folge.cfg")
	var title: Node = load("res://scenes/title.tscn").instantiate()
	add_child(title)
	await frames(10)
	for code: Key in [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT]:
		check(not Hats.has(Hats.Kind.PARTY), "noch nicht")
		for down: bool in [true, false]:
			var e := InputEventKey.new()
			e.physical_keycode = code
			e.keycode = code
			e.pressed = down
			Input.parse_input_event(e)
			await frames(2)
	check_eq(Hats.worn(), Hats.Kind.PARTY, "Partyhut")
	title.queue_free()


## Ein eigenes Lied im Ordner gewinnt, ohne Datei läuft das eingebaute.
func test_own_songs() -> void:
	var before := Sfx.own_folder
	Sfx.own_folder = "user://test_musik"
	DirAccess.make_dir_recursive_absolute(Sfx.own_folder)
	var tone := AudioStreamWAV.new()
	tone.format = AudioStreamWAV.FORMAT_16_BITS
	tone.mix_rate = 22050
	var silence := PackedByteArray()
	silence.resize(22050)
	tone.data = silence
	check_eq(tone.save_to_wav(Sfx.own_folder + "/glas.wav"), OK, "Testlied")
	Sfx.music("ruhig", "popcorn")
	check_eq(Sfx.own_song("popcorn"), "", "keins da")
	Sfx.music("titel", "glas")
	var stream := Sfx._node._music.stream as AudioStreamWAV
	check(stream != null and stream.resource_path == "", "eigenes Lied")
	check_near(stream.get_length(), 0.5, 0.02)
	check_eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD, "Schleife")
	DirAccess.remove_absolute(Sfx.own_folder + "/glas.wav")
	Sfx.own_folder = before
	for own: String in Game.LEVELS:
		check(ResourceLoader.exists("res://scenes/levels/%s.tscn" % own), own)
