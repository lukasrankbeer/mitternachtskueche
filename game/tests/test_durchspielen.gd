extends TestCase
## Das ganze Spiel am Stück, vom ersten Abschnitt bis zum Abspann, nur über Eingaben.

var _silent := 0
var _longest_silence := 0
var _silent_at := ""


func test_whole_game_in_one_go() -> void:
	Settings.use_file("user://test_ganz.cfg")
	Lobby.reset()
	Lobby.join(PlayerInput.joypad(0))
	Lobby.join(PlayerInput.joypad(1))
	Game.current = 0
	Game.start()
	for title in Game.LEVELS:
		var bots: LevelCase = load("res://tests/test_%s.gd" % title).new()
		bots.in_game = true
		add_child(bots)
		await bots.test_playable_from_start_to_goal()
		print("  %s geschafft nach %d s Spielzeit" % [title, Engine.get_physics_frames() / 60])
		check(bots.room != null and bots.failures.is_empty(), "%s: %s" % [title, bots.failures])
		if not bots.failures.is_empty() or bots.room == null:
			return
		await frames(int(Level.DONE_TIME * 60) + 40)
	check_eq(get_tree().current_scene.scene_file_path, "res://scenes/ending.tscn", "Abspann")
	check(Settings.value("spiel", "geschafft", false), "gespeichert")
	check(_longest_silence < 30, "immer ein Hinweis für beide, sonst still bei %s" % _silent_at)


## Beide haben jederzeit einen Hinweis, außer beim Fallen und nach dem Ziel.
func _physics_process(_delta: float) -> void:
	var room := get_tree().current_scene as Level
	if room == null or not room.is_node_ready() or room.is_done():
		return
	for p in room.session.players:
		if not p.fallen and Tips.for_player(room, p) == "":
			_silent += 1
			if _silent > _longest_silence:
				_longest_silence = _silent
				_silent_at = "%s %s %s" % [room.title, p.name, p.position]
			return
	_silent = 0
