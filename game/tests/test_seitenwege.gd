extends "res://tests/test_verstecke.gd"
## Seitenflächen sind keine Abkürzung.


## Von keiner Seitenfläche aus kommt eine Figur allein über das nächste Hindernis.
func test_no_side_is_a_shortcut() -> void:
	var tried := 0
	for title in Game.LEVELS:
		await _open(title)
		for side: Block in room.get_node("World/Blocks").get_children().filter(func(b: Node) -> bool: return b is Block and String(b.name).begins_with("Seite") and not b.invisible):
			var shift := room.world(Vector3(0, 0, room.route.plan(Vector3(side.position.x, side.position.y, side.position.z)).z)) - Vector3(0, 0, room.route.plan(side.position).z)
			var far := side.position.z - side.size.z / 2.0 - shift.z
			for kind: int in [FUNKE, EIS]:
				var limit := _next_barrier(far, kind)
				if is_nan(limit):
					continue
				tried += 1
				person(1 - kind).place(room._spots[0].global_position + Vector3.UP * 0.1)
				var p := person(kind)
				p.danger.rescue()
				p.place(side.position + Vector3(0, 3.0, 0))
				var best := far
				for i in 60 * 9:
					steer_to(kind, side.position.x - shift.x if i % 270 < 90 else 6.2 if i % 270 < 180 else 2.0, limit - 8.0)
					button(kind, JOY_BUTTON_A, i % 45 < 25)
					button(kind, JOY_BUTTON_B, i % 40 < 30)
					await frames(1)
					if p.is_on_floor() and not p.fallen:
						best = minf(best, plan(p).z)
				button(kind, JOY_BUTTON_A, false)
				button(kind, JOY_BUTTON_B, false)
				check(best > limit - 1.0, "%s: Figur %d kam von %s bis %.1f, erlaubt %.1f" % [title, kind, side.name, best, limit])
	check(tried >= 20, "nur %d Versuche" % tried)


## Was diese Figur aufhält: Ende des nächsten Beckens, der Lücke, der hohen Kante oder die nächste Tür. NAN: Dahinter kommt nur ein Hindernis, das man allein schafft.
func _next_barrier(from: float, kind: int) -> float:
	var found := -INF
	for riddle: Riddle in get_tree().get_nodes_in_group("riddles"):
		if plan(riddle).z < from and riddle.door != null:
			found = maxf(found, plan(riddle).z)
	for thing: Thing in get_tree().get_nodes_in_group("things"):
		var end := plan(thing).z - thing.size.z / 2.0
		if thing.size.x > 10.0 and plan(thing).z < from and thing.hurts(kind):
			found = maxf(found, end)
	return found if found > -INF else NAN
