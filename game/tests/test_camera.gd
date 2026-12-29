extends Stage

var camera: SharedCamera
var a: Player
var b: Player


func scene() -> void:
	block(Vector3(300, 1, 300), Vector3.ZERO)
	a = player(Player.Kind.FUNKE, Vector3.ZERO)
	b = player(Player.Kind.EIS, Vector3(1, 0, 0))
	camera = SharedCamera.new()
	camera.players = [a, b]
	add_child(camera)
	camera.make_current()
	for p: Player in [a, b]:
		p.move_filter = camera.clamp_move
	await frames(5)


func test_zoom_limits() -> void:
	check_eq(SharedCamera.distance_for(0.0), 12.0)
	check_eq(SharedCamera.distance_for(100.0), 22.0)
	check(SharedCamera.distance_for(9.0) > 12.0 and SharedCamera.distance_for(9.0) < 22.0, "dazwischen")


func test_both_stay_visible() -> void:
	await scene()
	# In alle vier Bildrichtungen auseinanderlaufen
	for dir: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(1, 0), Vector2(0, 1)]:
		a.place(Vector3.ZERO)
		b.place(Vector3(1, 0, 0))
		steer(a, dir.normalized())
		steer(b, -dir.normalized())
		for i in 40:
			await frames(15)
			for p: Player in [a, b]:
				for height: float in [0.0, 1.0]:
					var on_screen := camera.unproject_position(p.position + Vector3.UP * height)
					var area := Rect2(Vector2.ZERO, camera.get_viewport().get_visible_rect().size * Vector2(1, 1.0 - SharedCamera.TIP_SHARE))
					if not area.has_point(on_screen):
						check(false, "%s außerhalb bei %s, Richtung %s" % [p.kind, on_screen, dir])
						return
	check(true, "")


func test_can_walk_back_at_the_edge() -> void:
	await scene()
	steer(a, Vector2(1, 0))
	await frames(400)
	var far := a.position.x
	steer(a, Vector2(-1, 0))
	await frames(60)
	check(a.position.x < far - 3.0, "kommt zurück")


func test_rotation_fixed() -> void:
	await scene()
	var before := camera.global_basis
	steer(a, Vector2(1, 0))
	await frames(120)
	check(camera.global_basis.is_equal_approx(before), "dreht sich nicht")
	check_near(rad_to_deg(before.get_euler().x), -40.0, 0.1, "Neigung")
	check_near(rad_to_deg(before.get_euler().y), 0.0, 0.1, "Drehung")


func test_cover_turns_transparent() -> void:
	await scene()
	var wall := block(Vector3(3, 5, 3), Vector3(0.5, 5, 5.5))
	await frames(40)
	check_near(wall.mesh_instance.transparency, 0.7, 0.05, "verdeckt")
	wall.position = Vector3(-10, 3, -10)
	await frames(40)
	check_near(wall.mesh_instance.transparency, 0.0, 0.05, "frei")


func test_ignores_fallen_player() -> void:
	await scene()
	b.fallen = true
	b.place(Vector3(0, -40, 0))
	await frames(120)
	check(camera.focus.y > -1.0, "folgt nicht in den Abgrund: %s" % camera.focus)
