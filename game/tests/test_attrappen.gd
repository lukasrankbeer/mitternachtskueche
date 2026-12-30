extends "res://tests/test_verstecke.gd"
## Attrappen und Knöpfe neben dem Weg.


## Attrappen lassen sich betreten, führen aber nirgends hin und halten niemanden fest.
func test_some_are_only_decoration() -> void:
	var fake := 0
	var real := 0
	for title in Game.LEVELS:
		await _open(title)
		real += _hideouts(true).size()
		check_eq(room.find_children("*", "GoldButton", true, false).size(), Game.BUTTONS[Game.LEVELS.find(title)], title + ": Zahl der Goldknöpfe")
		for h: Hideout in _hideouts(false):
			fake += 1
			person(FUNKE).place(_before(h, 0.0))
			person(EIS).place(_before(h, 1.0))
			await frames(5)
			await _walk_in(FUNKE, h, 1.6)
			var out := h.global_transform * Vector3(0, 0, 2.2)
			check(person(FUNKE).global_position.distance_to(h.global_position) < 3.0, "nirgends hin")
			for i in 150:
				steer_at(FUNKE, out.x, out.z)
				button(FUNKE, JOY_BUTTON_A, i % 50 < 25)
				await frames(1)
			button(FUNKE, JOY_BUTTON_A, false)
			check(Vector2(person(FUNKE).position.x - out.x, person(FUNKE).position.z - out.z).length() < 1.0, "%s, %s: kommt wieder heraus, steht bei %s" % [title, h.name, h.to_local(person(FUNKE).global_position)])
	check(real >= 17 and fake >= 10, "%d echte, %d Attrappen" % [real, fake])


## Knöpfe draußen: vom Weg aus zu Fuß erreichbar, über alles, was dort herumsteht.
func test_buttons_beside_the_path() -> void:
	var ways := {
		"butterdose": [Vector3(15.2, -62.6, 3.0)], "tuerfach": [Vector3(10.8, -37.9, 1.0)],
	}
	for title in Game.LEVELS:
		await _open(title)
		for b: GoldButton in room.get_node("World").find_children("Goldknopf*", "GoldButton", false, false):
			var at := b.global_position
			var route: Array = []
			if title == "butterdose" and plan(b).z < -60.0 and plan(b).z > -68.0 and plan(b).x > 7.0:
				# Nur der Pudding wirft hoch genug.
				person(EIS).place(room.world(Vector3(15.2, plan(b).y + 0.4, -62.6)))
				for i in 200:
					steer_at(EIS, at.x, at.z if person(EIS).position.y > at.y - 0.3 or i % 100 > 40 else room.world(Vector3(15.2, 0, -62.6)).z)
					await frames(1)
					if b.taken:
						break
			for from: Vector3 in [Vector3(-2.6, 0.6, 1.4), Vector3(-2.6, 0.6, -1.4), Vector3(0.4, 0.6, 2.6)]:
				if b.taken:
					break
				var low := at + from
				low.y = maxf(at.y - 2.2, _ground(low))
				person(EIS).place(low + Vector3.UP * 0.1)
				await frames(10)
				if title == "glas" and plan(b).z < -23.6 and plan(b).z > -33.8 and plan(b).x > 7.0:
					route = [Vector3(at.x + 1.2, at.z + 0.7, at.y - 1.45), Vector3(at.x + 0.8, at.z + 0.5, at.y - 0.75)]
				if room.route.is_between(at) and at.y - room.route.ways[room.route.station_at(at) / 2][0].y > 3.0:
					# Der Turm in einer Sackgasse: drei Absätze nacheinander.
					route = [Vector3(at.x + 3.2, at.z + 1.1, at.y - 1.9), Vector3(at.x + 1.6, at.z, at.y - 1.0)]
				for step: Vector3 in route:
					await hop_at(EIS, step.x, step.y, step.z, 3.0)
				for i in 60 * 4:
					steer_at(EIS, at.x, at.z)
					button(EIS, JOY_BUTTON_A, i % 50 < 25)
					await frames(1)
					if b.taken:
						break
				button(EIS, JOY_BUTTON_A, false)
			check(b.taken, "%s: Knopf bei %s, Figur bei %s" % [title, at, person(EIS).position])


func _ground(at: Vector3) -> float:
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 4.0, at + Vector3.DOWN * 8.0, Block.WORLD_LAYER)
	var hit := person(EIS).get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.position.y if not hit.is_empty() else at.y
