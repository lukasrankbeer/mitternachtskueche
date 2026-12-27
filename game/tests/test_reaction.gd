extends Stage

const K := Reaction.Kind
const S := Reaction.State
const HEAT := Reaction.Power.HEAT
const COLD := Reaction.Power.COLD


func in_state(kind: Reaction.Kind, state: Reaction.State) -> Reaction:
	var r := Reaction.new(kind)
	r.state = state
	return r


func after(r: Reaction, seconds: float) -> Reaction.State:
	r.tick(seconds)
	return r.state


func test_table() -> void:
	# Art, Zustand, Kraft, danach, ändert sich etwas
	var rows := [
		[K.WATER, S.WATER, HEAT, S.STEAM, true],
		[K.WATER, S.WATER, COLD, S.ICE, true],
		[K.WATER, S.ICE, HEAT, S.WATER, true],
		[K.WATER, S.ICE, COLD, S.ICE, true],
		[K.WATER, S.STEAM, HEAT, S.STEAM, false],
		[K.WATER, S.STEAM, COLD, S.WATER, true],
		[K.BUTTER, S.SOLID, HEAT, S.MELTED, true],
		[K.BUTTER, S.SOLID, COLD, S.SOLID, false],
		[K.BUTTER, S.MELTED, HEAT, S.MELTED, false],
		[K.BUTTER, S.MELTED, COLD, S.SOLID, true],
		[K.PLATE, S.HOT, HEAT, S.COOLED, true],
		[K.PLATE, S.HOT, COLD, S.HOT, false],
		[K.PLATE, S.COOLED, HEAT, S.COOLED, false],
		[K.PLATE, S.COOLED, COLD, S.COOLED, false],
	]
	for row: Array in rows:
		var r := in_state(row[0], row[1])
		check_eq(r.would_change(row[2]), row[4], "would_change %s" % [row])
		check_eq(r.apply(row[2]), row[4], "apply %s" % [row])
		check_eq(r.state, row[3], "danach %s" % [row])


func test_starts() -> void:
	check_eq(Reaction.new(K.WATER).state, S.WATER)
	check_eq(Reaction.new(K.BUTTER).state, S.SOLID)
	check_eq(Reaction.new(K.PLATE).state, S.HOT)


func test_ice_melts_after_8s() -> void:
	var r := Reaction.new(K.WATER)
	r.apply(COLD)
	check_eq(after(r, 7.9), S.ICE)
	check_eq(after(r, 0.2), S.WATER)
	var plate := Reaction.new(K.PLATE)
	plate.apply(HEAT)
	check_eq(after(plate, 7.9), S.COOLED)
	check_eq(after(plate, 0.2), S.HOT)


func test_steam_ends_after_4s() -> void:
	var r := Reaction.new(K.WATER)
	r.apply(HEAT)
	check_eq(after(r, 3.9), S.STEAM)
	check_eq(after(r, 0.2), S.WATER)


func test_warning_last_2s() -> void:
	var r := Reaction.new(K.WATER)
	check(not r.warning(), "Wasser warnt nicht")
	r.apply(COLD)
	r.tick(5.9)
	check(not r.warning(), "bei 5,9 s")
	r.tick(0.2)
	check(r.warning(), "bei 6,1 s")


func test_refreeze_restarts_time() -> void:
	var r := Reaction.new(K.WATER)
	r.apply(COLD)
	r.tick(7.0)
	r.apply(COLD)
	check_eq(after(r, 7.9), S.ICE)


func thing(kind: Reaction.Kind, size: Vector3, at := Vector3.ZERO) -> Thing:
	var t := Thing.new()
	t.kind = kind
	t.size = size
	t.position = at
	add_child(t)
	return t


func test_hurts() -> void:
	var water := thing(K.WATER, Vector3(4, 0.4, 4))
	var plate := thing(K.PLATE, Vector3(4, 0.4, 4), Vector3(10, 0, 0))
	check(water.hurts(Player.Kind.FUNKE) and not water.hurts(Player.Kind.EIS), "Wasser nur Funke")
	check(plate.hurts(Player.Kind.EIS) and not plate.hurts(Player.Kind.FUNKE), "Platte nur Eiswürfel")
	water.reaction.apply(COLD)
	plate.reaction.apply(HEAT)
	check(not water.hurts(Player.Kind.FUNKE), "Eis")
	check(not plate.hurts(Player.Kind.EIS), "abgekühlt")


func test_ice_carries_water_does_not() -> void:
	block(Vector3(10, 1, 10), Vector3(0, -0.4, 0))
	var water := thing(K.WATER, Vector3(4, 0.4, 4))
	var p := player(Player.Kind.EIS, Vector3(0, 0.1, 0))
	await frames(30)
	check_near(p.position.y, -0.4, 0.05, "watet")
	water.reaction.apply(COLD)
	await frames(30)
	check_near(p.position.y, 0.0, 0.05, "steht auf dem Eis")
	check(p.on_ice, "rutschig")


func test_steam_lifts_only_ice_cube() -> void:
	block(Vector3(10, 1, 10), Vector3(0, -0.4, 0))
	var water := thing(K.WATER, Vector3(4, 0.4, 4))
	var p := player(Player.Kind.EIS, Vector3(0, 0, 0))
	var f := player(Player.Kind.FUNKE, Vector3(1, 0, 0))
	water.reaction.apply(HEAT)
	await frames(120)
	check(p.position.y > 3.0 and p.position.y < 3.3, "Höhe %s" % p.position.y)
	check(f.position.y < 0.1 and f.in_danger, "Funke bleibt unten und wird nass")


func test_butter_flows_into_gap() -> void:
	var butter := thing(K.BUTTER, Vector3(2, 0.9, 1.5))
	butter.flow_size = Vector3(4, 0.5, 6)
	butter.flow_offset = Vector3(0, 0, -4)
	var in_gap := Vector3(0, 0, -5)
	check(butter.covers(Vector3.ZERO) and not butter.covers(in_gap), "zuerst Block")
	butter.reaction.apply(HEAT)
	check(butter.covers(in_gap) and not butter.covers(Vector3.ZERO), "dann in der Lücke")
	var p := player(Player.Kind.FUNKE, in_gap)
	await frames(30)
	check(p.position.y < -1.0, "geschmolzen trägt nicht")
	butter.reaction.apply(COLD)
	p.place(in_gap + Vector3.UP * 0.1)
	await frames(30)
	check_near(p.position.y, 0.0, 0.05, "feste Brücke")


func test_wading_is_slow_without_jump() -> void:
	block(Vector3(40, 1, 40), Vector3(0, -0.4, 0))
	thing(K.WATER, Vector3(30, 0.4, 30))
	var p := player(Player.Kind.FUNKE, Vector3(0, -0.4, 0))
	await frames(10)
	check(p.in_danger, "in Gefahr")
	steer(p, Vector2(1, 0))
	press(p, JOY_BUTTON_A)
	await frames(60)
	check_near(p.position.x, 1.25, 0.15, "Weg in 1 s")
	check_near(p.position.y, -0.4, 0.05, "kein Sprung")
