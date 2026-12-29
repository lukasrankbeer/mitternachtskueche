extends LevelCase
## Schmuck darf nie ins Spiel eingreifen.


func test_crumbs_fly_and_never_block() -> void:
	await open_level("levels/zuckerdose")
	var crumbs: Crumbs = room.get_node("World/Schmuck").crumbs
	check(crumbs.size() > 5, "%d Krümel" % crumbs.size())
	person(FUNKE).place(Vector3(0, 0.05, 0))
	crumbs.add(Vector3(0, 0, -2), 0)
	var pea: RigidBody3D = crumbs._bodies[-1]
	await frames(20)
	check(await go({FUNKE: Vector2(0, -6)}, 2.0), "läuft ungebremst hindurch")
	check(pea.global_position.distance_to(Vector3(0, 0.2, -2)) > 1.0, "weggekickt: %s" % pea.global_position)


func test_same_look_every_time() -> void:
	var seen: Array[int] = []
	for i in 2:
		await open_level("levels/glas")
		seen.append(room.get_node("World/Schmuck").get_child_count())
		room.queue_free()
		await frames(3)
	check_eq(seen[0], seen[1], "gleich viel Schmuck")
	check(seen[0] > 20, "%d Teile" % seen[0])


func test_things_change_with_a_mask() -> void:
	await open_level("levels/zuckerdose")
	person(EIS).place(Vector3(1, 2.05, -13))
	room.puddle.reaction.apply(Reaction.Power.COLD)
	await frames(2)
	var paint: ShaderMaterial = room.puddle._material
	check(paint.get_shader_parameter("change") < 0.2, "Übergang läuft")
	check_eq(paint.get_shader_parameter("old_look"), 1, "vorher Wasser")
	check_eq(paint.get_shader_parameter("look"), 2, "jetzt Eis")
	await frames(60)
	check_eq(paint.get_shader_parameter("change"), 1.0, "fertig")


func test_camera_shakes_and_calms() -> void:
	await open_level("levels/zuckerdose")
	SharedCamera.shake(room, 1.0)
	await frames(3)
	check(room.camera._shaking > 0.5, "wackelt")
	await frames(90)
	check_near(absf(room.camera.h_offset), 0.0, 0.001, "wieder ruhig")
