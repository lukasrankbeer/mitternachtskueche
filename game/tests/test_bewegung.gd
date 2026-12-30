extends Stage
## Wie sich Laufen, Springen und lose Dinge anfühlen: Schwung, Gewicht und Federn.


func ground(at := Vector3.ZERO, kind := Player.Kind.FUNKE) -> Player:
	block(Vector3(60, 1, 60), Vector3.ZERO)
	var p := player(kind, at)
	await frames(10)
	return p


func jump_top(p: Player, held: int) -> float:
	press(p, JOY_BUTTON_B)
	var top := 0.0
	for i in 60:
		if i == held:
			press(p, JOY_BUTTON_B, false)
		await frames(1)
		top = maxf(top, p.position.y)
	return top


func test_short_tap_jumps_lower() -> void:
	var p: Player = await ground()
	var high: float = await jump_top(p, 40)
	var low: float = await jump_top(p, 3)
	check(low < high * 0.75, "kurz %.2f, lang %.2f" % [low, high])
	check(low > 0.25, "auch ein Tippen springt: %.2f" % low)


func test_needs_time_to_start_and_stop() -> void:
	var p: Player = await ground()
	steer(p, Vector2(1, 0))
	await frames(3)
	check(p.velocity.x > 0.3 and p.velocity.x < 4.0, "nimmt Anlauf: %.2f" % p.velocity.x)
	await frames(40)
	steer(p, Vector2.ZERO)
	await frames(3)
	check(p.velocity.x > 0.5, "rutscht aus: %.2f" % p.velocity.x)
	await frames(25)
	check_near(p.velocity.x, 0.0, 0.05, "steht")


func test_heavy_one_slides_longer() -> void:
	var light: Player = await ground(Vector3(0, 0, -4))
	var heavy := player(Player.Kind.EIS, Vector3(0, 0, 4))
	await frames(10)
	for p: Player in [light, heavy]:
		steer(p, Vector2(1, 0))
	await frames(40)
	var from := [light.position.x, heavy.position.x]
	for p: Player in [light, heavy]:
		steer(p, Vector2.ZERO)
	await frames(40)
	check(heavy.position.x - from[1] > light.position.x - from[0] + 0.02, "Eis %.2f, Funke %.2f" % [heavy.position.x - from[1], light.position.x - from[0]])


func test_players_push_each_other() -> void:
	var a: Player = await ground(Vector3(0, 0, 0))
	var b := player(Player.Kind.EIS, Vector3(2, 0, 0))
	await frames(10)
	var before := b.position.x
	steer(a, Vector2(1, 0))
	await frames(70)
	check(b.position.x > before + 0.2, "Eis wurde geschoben: %.2f" % (b.position.x - before))


## Frontal aufeinander zu: Keiner darf den anderen festhalten.
func test_players_slip_past_each_other() -> void:
	var a: Player = await ground(Vector3(-3, 0, 0))
	var b := player(Player.Kind.EIS, Vector3(3, 0, 0))
	await frames(10)
	steer(a, Vector2(1, 0))
	steer(b, Vector2(-1, 0))
	await frames(110)
	check(a.position.x > 1.5, "Funke kommt vorbei: %.2f" % a.position.x)
	check(b.position.x < -1.5, "Eis kommt vorbei: %.2f" % b.position.x)


func test_spring_swings_past_and_rests() -> void:
	var spring := Feder.new(3.0, 0.3)
	var most := 0.0
	for i in 240:
		most = maxf(most, spring.follow(Vector3.RIGHT, 1.0 / 60.0).x)
	check(most > 1.05 and most < 1.9, "schwingt über: %.2f" % most)
	check_near(spring.at.x, 1.0, 0.01, "kommt zur Ruhe")


func crumb(kind: int, at: Vector3) -> RigidBody3D:
	var heap := Crumbs.new()
	add_child(heap)
	heap.add(at, kind)
	return heap.get_child(0) as RigidBody3D


func test_light_crumbs_fly_further() -> void:
	var a: Player = await ground(Vector3(0, 0, 0))
	var b := player(Player.Kind.FUNKE, Vector3(0, 0, 6))
	var pea := crumb(Crumbs.Kind.PEA, Vector3(3, 0, 0))
	var nut := crumb(Crumbs.Kind.NUT, Vector3(3, 0, 6))
	await frames(20)
	for p: Player in [a, b]:
		steer(p, Vector2(1, 0))
	var fastest := [0.0, 0.0]
	for i in 60:
		await frames(1)
		fastest[0] = maxf(fastest[0], pea.linear_velocity.length())
		fastest[1] = maxf(fastest[1], nut.linear_velocity.length())
	check(fastest[1] > 1.0, "Nuss rollt: %.2f" % fastest[1])
	check(fastest[0] > fastest[1], "Erbse %.2f, Nuss %.2f" % fastest)


func test_quake_makes_crumbs_hop() -> void:
	await ground(Vector3(10, 0, 10))
	var pea := crumb(Crumbs.Kind.PEA, Vector3(1, 0, 0))
	await frames(30)
	var rest := pea.position.y
	get_tree().call_group("crumbs", "quake", Vector3.ZERO, 4.0)
	await frames(8)
	check(pea.position.y > rest + 0.1, "hüpft: %.2f" % (pea.position.y - rest))
