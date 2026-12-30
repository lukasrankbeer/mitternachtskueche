extends LevelCase
## Hohle Gegenstände, Geheimräume, Goldknöpfe und die Flächen neben dem Weg.

const K := SecretRoom.Kind
## Wege auf hohe Sachen im Raum: x, z, Höhe.
const ROUTES := {
	K.CUP: [Vector3(4.9, 1.4, 0.9), Vector3(5.2, -0.3, 1.9), Vector3(3.6, -0.75, 2.1), Vector3(-0.4, -1.8, 2.2)],
	K.PIPE: [Vector3(-1.4, -3.2, 0.7), Vector3(0.9, -3.2, 1.6)],
	K.BOX: [Vector3(-0.8, 0.4, 0.8), Vector3(1.5, -1.4, 1.7), Vector3(3.9, -2.5, 2.6)],
	K.NEST: [Vector3(-2.3, -3.6, 0.9), Vector3(0.0, -3.7, 2.0)],
	K.GLOBE: [Vector3(3.6, -1.8, 1.1)],
	K.CHEESE: [Vector3(5.6, 1.6, 0.8), Vector3(5.4, -0.4, 1.7), Vector3(2.6, -2.7, 2.5)],
	K.BAKERY: [Vector3(-2.4, -1.4, 0.8), Vector3(-1.4, -3.0, 1.7), Vector3(0.4, -3.6, 2.5)],
	K.AQUARIUM: [Vector3(1.6, -1.0, 0.8), Vector3(3.4, -2.2, 1.7), Vector3(1.2, -3.1, 2.6)],
	K.CLOCKWORK: [Vector3(0.2, -1.4, 0.8), Vector3(2.9, -2.0, 1.6), Vector3(5.2, -1.2, 2.4)],
	K.SPACE: [Vector3(0.0, -2.6, 1.4), Vector3(2.9, -2.9, 2.7)],
	K.CINEMA: [Vector3(5.4, -0.6, 0.7), Vector3(5.6, 1.4, 1.4)],
	K.GARDEN: [Vector3(-0.9, -2.6, 0.8), Vector3(1.0, -3.0, 1.7), Vector3(3.3, -2.8, 2.6)],
	K.STUDIO: [Vector3(5.3, 0.7, 0.8), Vector3(5.6, -0.9, 1.7), Vector3(5.6, -2.7, 2.6)],
}


func _open(title: String) -> void:
	if room != null:
		room.queue_free()
		await frames(3)
	await open_level("levels/" + title)
	unleash()
	room.process_mode = Node.PROCESS_MODE_ALWAYS
	for wind: Node in get_tree().get_nodes_in_group("hazards"):
		wind.set_physics_process(false)


func _hideouts(real: bool) -> Array:
	return get_tree().get_nodes_in_group("hideouts").filter(func(h: Hideout) -> bool: return (h.room >= 0) == real)


## Stellt eine Figur vor die Öffnung und lässt sie hineingehen.
func _walk_in(kind: int, h: Hideout, seconds := 2.5) -> void:
	var goal := h.global_transform * Vector3(0, 0, 0 if h.form in [Hideout.Form.PIPE, Hideout.Form.CLOTH] else -0.8)
	for i in int(seconds * 60):
		steer_at(kind, goal.x, goal.z)
		button(kind, JOY_BUTTON_A, h.form == Hideout.Form.PIPE and i % 50 < 25 and not h.is_in(person(kind).global_position))
		await frames(1)
		if h.inside != null and h.inside.visible:
			break
	button(kind, JOY_BUTTON_A, false)


func _before(h: Hideout, side: float) -> Vector3:
	return h.global_transform * Vector3(side, 0.1, 1.7)


func _collect(b: GoldButton, start: Vector3, route: Array) -> void:
	var p := person(EIS)
	p.danger.rescue()
	p.place(start)
	await frames(15)
	for step: Vector3 in route:
		if b.taken:
			return
		await hop_at(EIS, step.x, step.y, step.z, 5.0)
	for i in 60 * 5:
		if b.taken:
			return
		steer_at(EIS, b.global_position.x, b.global_position.z)
		button(EIS, JOY_BUTTON_A, i % 50 < 25 and i > 60)
		await frames(1)


func _rooms_of(titles: Array) -> void:
	for title: String in titles:
		await _open(title)
		check(not _hideouts(true).is_empty(), title)
		for h: Hideout in _hideouts(true):
			var what := "%s, %s" % [title, h.inside.title()]
			for p in room.session.players:
				steer_at(p.kind, p.position.x, p.position.z)
			person(EIS).place(_before(h, -4.6) if h.form != Hideout.Form.CLOTH else h.global_transform * Vector3(0, 0.1, 6.0))
			person(FUNKE).place(_before(h, 0.0))
			await frames(10)
			if h.lock == Hideout.Lock.CALL:
				check(not h.is_open, "zu")
				person(EIS).place(_before(h, 1.0))
				h.hear(person(FUNKE))
				h.hear(person(FUNKE))
				check(not h.is_open, "einer allein bekommt sie nicht auf")
				h.hear(person(EIS))
				check(h.is_open, "gemeinsam geht der Deckel auf")
				person(EIS).place(_before(h, -4.6))
			elif h.lock == Hideout.Lock.HEAT:
				check(not h.is_open, "zugefroren")
				person(FUNKE).facing = -h.global_basis.z
				person(FUNKE).place(h.global_transform * Vector3(0, 0.1, 1.2))
				button(FUNKE, JOY_BUTTON_B, true)
				await frames(50)
				button(FUNKE, JOY_BUTTON_B, false)
				check(h.is_open, what + ": Funke taut es auf")
			await _walk_in(FUNKE, h)
			check(h.is_in(person(FUNKE).global_position), what + ": passt hinein, steht bei %s" % h.to_local(person(FUNKE).global_position))
			check(not h.inside.visible, what + ": allein geht es nicht weiter")
			person(EIS).place(_before(h, 0.8))
			await _walk_in(EIS, h)
			check(h.inside.visible, what + ": zusammen geht es hinein")
			if not h.inside.visible:
				continue
			await frames(5)
			check_eq(room.camera.stage, h.inside.global_position, "Bild zeigt die Stube")
			var here := h.inside.global_position
			var turned: Array = ROUTES.get(h.inside.kind, []).map(func(v: Vector3) -> Vector3: return Vector3(here.x + v.x, here.z + v.y, here.y + v.z))
			if h.inside.kind == K.MUSIC:
				person(FUNKE).place(here + Vector3(-3.0, 0.3, 1.6))
				person(EIS).place(here + Vector3(1.5, 0.3, 1.6))
				await frames(20)
				check(h.inside._prizes.size() == 2, "falscher Ton")
				person(EIS).place(here + Vector3(3.0, 0.3, 1.6))
				await frames(20)
				check(h.inside._prizes.is_empty(), "erster und letzter Ton")
			if h.inside.kind in [K.CINEMA, K.DISCO]:
				h.inside._reward(Vector3.UP)
			for b: GoldButton in h.inside.find_children("*", "GoldButton", true, false):
				var high := b.position.y > 1.3
				await _collect(b, here + (Vector3(-3.4, 0.1, 1.0) if high or b.position.x < 3.5 else Vector3(3.0, 0.1, 0.6)), turned if high else [])
				check(b.taken, "%s: Knopf bei %s, Figur bei %s" % [what, b.position, person(EIS).global_position - here])
			# Wieder hinaus: erst wenn beide am Tor sind.
			var door: Vector3 = here + h.inside.door
			person(EIS).place(here + Vector3(4.0, 0.1, 3.4))
			steer_at(EIS, person(EIS).position.x, person(EIS).position.z)
			person(FUNKE).place(door + Vector3(0, 0.1, 1.6))
			await go_at(FUNKE, door, 1.0)
			await frames(40)
			check(h.inside.visible, "allein bleibt man drin")
			person(EIS).place(door + Vector3(0.9, 0.1, 1.4))
			await frames(60)
			check(not h.inside.visible, what + ": wieder draußen")
			for p in room.session.players:
				check(p.global_position.distance_to(h.global_position) < 3.5, "steht wieder davor")
				check(room.session._last_safe[p].distance_to(p.global_position) < 2.5, "gilt als sicher: %s statt %s" % [room.session._last_safe[p], p.global_position])
			check(not room.camera.stage.is_finite(), "Bild folgt wieder")


func test_rooms_a() -> void:
	await _rooms_of(["zuckerdose", "glas"])


func test_rooms_b() -> void:
	await _rooms_of(["butterdose", "popcorn"])


func test_rooms_c() -> void:
	await _rooms_of(["tuerfach", "gemuesefach"])


func test_rooms_d() -> void:
	await _rooms_of(["vorratsschrank", "eisschale"])


func test_buttons_are_kept_and_give_hats() -> void:
	Settings.use_file("user://test_knopf.cfg")
	check_eq(Game.all_buttons(), 0)
	for i in 7:
		Game.store_button(i / 5, i % 5)
	check(not Hats.has(Hats.Kind.EARS), "7 reichen nicht")
	Game.store_button(2, 0)
	Game.store_button(2, 0)
	check_eq(Game.all_buttons(), 8, "jeder zählt einmal")
	check(Hats.has(Hats.Kind.EARS) and not Hats.has(Hats.Kind.TOPPER), "Katzenohren")
	check_eq(Hats.sewn(8), Hats.Kind.EARS)
	check_eq(Hats.sewn(9), Hats.Kind.NONE)
	Hats.wear(Hats.Kind.EARS)
	check_eq(Hats.worn(), Hats.Kind.EARS)
	check(Game.most_buttons() >= Hats.BUTTONS[Hats.Kind.HELMET], "genug für den Raumhelm")
	for kind: Hats.Kind in [Hats.Kind.EARS, Hats.Kind.TOPPER, Hats.Kind.HELMET]:
		var hat := Hats.build(kind)
		check(hat.get_child_count() > 1, "gebaut")
		hat.free()


## Ein Neustart am Kontrollpunkt holt beide aus dem Geheimraum, ohne dass das Bild dort hängen bleibt.
func test_restart_inside_a_room() -> void:
	await _open("zuckerdose")
	var h: Hideout = _hideouts(true)[0]
	h.enter()
	await frames(5)
	check(h.inside.visible, "drin")
	room.go_to_checkpoint(0)
	await frames(5)
	check(not h.inside.visible and not room.camera.stage.is_finite(), "Bild wieder am Weg")
	check(absf(person(FUNKE).position.x) < 3.0, "am Kontrollpunkt")
