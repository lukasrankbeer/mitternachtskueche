class_name Level
extends Node3D
## Grundlage jedes Abschnitts: Figuren, Kontrollpunkte, Ziel, Pause und Hinweise.
## Im Bauplan verlaufen die Räume in Richtung -z. Wie sie wirklich im Raum liegen, weiß der Weg (route.gd).

signal finished

const LOST_TIME := 25.0
const DONE_TIME := 6.0
## Danach geht es mit "Springen" sofort weiter.
const DONE_READ := 1.6
## So weit vor der Markierung gilt ein Kontrollpunkt schon als erreicht.
const CHECKPOINT_AHEAD := 1.5
const S := Reaction.State

@export var title := ""
@export var song := "nacht"
## Kühlschrank statt Küche: Eiszapfen und Milchtüten statt Kräutern und Tüchern.
@export var cold := false

## So lange ohne Fortschritt, dann sagt der Hinweis, wie es geht. Vorher steht nur da, was zu sehen ist.
var help_after := 18.0
## Was es zu sehen gibt: [bis z, Text für Funke, Text für Eiswürfel]. Leer: Hier wird gleich alles erklärt.
var sights: Array = []
var checkpoint := 0
## Hilft das Glühwürmchen von selbst? Im Kampf stört es.
var guided := true
var firefly: Firefly
var route: Route
var _stuck := 0.0
var _way := 0.0
## Spielzeit in diesem Abschnitt. Nur wer vorn beginnt, bekommt eine Bestzeit.
var play_time := 0.0
var _timed := true
var _helping := false
var _done_age := -1.0
## Der nächste Abschnitt lädt schon. Während die Blende schließt, zählt hier nichts mehr.
var _left := false
var stars: Array[Node] = []
var _star_count: StarCount
var _growth_bar: GrowthBar
var _board: ResultBoard
## Wann wer zuletzt gerufen hat, für das Einschlagen.
var _called: Array[float] = [-9.0, -9.0]

@onready var session: Session = %Session
@onready var camera: SharedCamera = %Camera
@onready var pause_menu: PauseMenu = %PauseMenu
@onready var _spots: Array[Node] = %Checkpoints.get_children()
@onready var _goal: Node3D = %Goal


func _ready() -> void:
	route = get_node_or_null("%Weg")
	if Lobby.size() < 2:
		Lobby.reset()
		Lobby.join(PlayerInput.keyboard(1))
		Lobby.join(PlayerInput.keyboard(2))
	var players: Array[Player] = [%Funke, %Eis]
	for p in players:
		p.input = Lobby.input_for(p.kind)
		p.input.release_all()
		p.input.disconnected.connect(_on_disconnected)
		p.move_filter = camera.clamp_move
	session.players = players
	camera.players = players
	session.restarted.connect(camera.snap)
	Input.joy_connection_changed.connect(_on_joypad)
	pause_menu.chosen.connect(_on_menu_chosen)
	Sfx.music(song, scene_file_path.get_file().get_basename())
	Efx.warm_up()
	_make_pretty()
	_lay_out_stars()
	_set_up_duck()
	_set_up_buttons()
	_set_up_growth()
	add_to_group("ears")
	_timed = not _is_current() or Game.start_point == 0
	go_to_checkpoint(mini(Game.start_point, _spots.size() - 1) if _is_current() else 0)
	_show_title()
	if _is_current():
		help_after *= Options.help_factor()
		if DisplayServer.get_name() != "headless":
			camera.arrive()


func _input(event: InputEvent) -> void:
	for p in session.players:
		p.input.feed(event)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		_release_inputs()


func _process(_delta: float) -> void:
	var pressed := false
	for p in session.players:
		pressed = p.input.take_pressed(&"pause") or pressed
	if not pressed:
		return
	if get_tree().paused:
		pause_menu.choose(&"resume")
	else:
		_release_inputs()
		pause_menu.open(Growth.summary())


func _physics_process(delta: float) -> void:
	if _left or get_tree().paused:
		return
	if not is_done():
		play_time += delta
	_rules(delta)
	_watch_progress(delta)
	while checkpoint + 1 < _spots.size() and _both_stand_past(plan(_spots[checkpoint + 1]).z + CHECKPOINT_AHEAD):
		checkpoint += 1
		session.set_checkpoint(_spots[checkpoint].global_position)
		Sfx.play("kontrollpunkt")
		_save_point()
		_on_checkpoint()
	if _done_age >= 0.0:
		_done_age += delta
		if _done_age >= DONE_TIME or _done_age >= DONE_READ and _wants_on():
			_leave()
	elif _is_solved():
		_done_age = 0.0
		_show_result()
		earn("abschnitt", Growth.LEVEL)
		Sfx.play("geschafft")
		_celebrate()
		finished.emit()


func _show_result() -> void:
	var known := _is_current() and Game.current != Game.PRACTICE
	var before := Game.best_time(Game.current) if known else 0.0
	var record := known and _timed and Game.store_time(Game.current, play_time)
	var found: Array[bool] = []
	for star: Star in stars:
		found.append(star.taken)
	found.sort_custom(func(a: bool, b: bool) -> bool: return a and not b)
	_drop_board()
	_board = ResultBoard.make(found, play_time if _timed else 0.0, before, record, known and Game.has_duck(Game.current))
	$Hud.add_child(_board)
	Ui.pop(_board)


func _drop_board() -> void:
	if is_instance_valid(_board):
		_board.queue_free()


func _wants_on() -> bool:
	return session.players.any(func(p: Player) -> bool: return p.input.held(&"jump"))


## Kommen beide zusammen voran, brauchen sie keine Hilfe. Gegebene Hilfe bleibt ein Stück lang stehen.
func _watch_progress(delta: float) -> void:
	var way := _way_left()
	if way < _way - (8.0 if _helping else 2.0):
		_forget_help()
	_stuck += delta
	if not _helping and _stuck >= help_after:
		_helping = true
		if help_after > 0.0:
			Sfx.play("hinweis", -6.0)


## Wo etwas im Bauplan steht. Ohne Weg ist das dasselbe wie im Raum.
func plan(node: Node3D) -> Vector3:
	return route.plan_of(node) if route != null else node.global_position


## Eine Stelle des Bauplans im Raum.
func world(at: Vector3) -> Vector3:
	return route.world(at) if route != null else at


func _way_left() -> float:
	var sum := 0.0
	for p in session.players:
		sum -= route.length_at(p.global_position) if route != null else -p.position.z
	return sum


## Beide sind weit getrennt und kommen schon lange nicht weiter.
func is_lost_apart() -> bool:
	return _stuck > help_after + LOST_TIME and session.players[0].global_position.distance_to(session.players[1].global_position) > 10.0


func _forget_help() -> void:
	_way = _way_left()
	_stuck = 0.0
	_helping = false


## Der Hinweis, wie er jetzt schon verraten werden darf.
func shown_tip(p: Player, partner: Player, power: String) -> String:
	var between := _way_tip(p, partner)
	if between != "":
		return between
	var text := tip(p, partner, power)
	var seen := sight(p).replace("{kraft}", power)
	if text == "" or seen == "" or help_after <= 0.0:
		return text
	# Was eilt, steht immer sofort da.
	if ["Schnell", "Plopp", "Los,", "Die Tür"].any(func(word: String) -> bool: return text.begins_with(word)):
		return text
	return "Hinweis:  " + text if _helping else seen


## In den Gängen zwischen zwei Teilen: erst nur ein Fingerzeig, später der Weg.
func _way_tip(p: Player, partner: Player) -> String:
	if route == null or not route.is_between(p.global_position) or route.station_at(partner.global_position) < route.station_at(p.global_position):
		return ""
	var number := route.station_at(p.global_position) / 2
	var waiting := Lift.tip_for(p)
	if waiting != "":
		return waiting
	return "Hinweis:  " + route.advice[number] if _helping or help_after <= 0.0 else route.looks[number]


func sight(p: Player) -> String:
	for part: Array in sights:
		if plan(p).z > part[0]:
			return part[1 + p.kind]
	return ""


func _celebrate() -> void:
	for i in 5:
		var p := session.players[i % 2]
		Efx.burst(self, "konfetti", p.global_position + Vector3([0, 0, -2.5, 2.5, 0][i], 0.2, [0, 0, -1, -1, -2.5][i]), 1.2, i * 0.35)


func go_to_checkpoint(number: int) -> void:
	checkpoint = number
	_done_age = -1.0
	_drop_board()
	session.set_checkpoint(_spots[number].global_position)
	session.restart()
	_forget_help()
	_on_checkpoint()


func is_done() -> bool:
	return _done_age >= 0.0


## Was diese Figur gerade tun kann. Jeder Abschnitt schreibt seine eigenen Hinweise.
func tip(_p: Player, _partner: Player, _power: String) -> String:
	return ""


## Hinweise für Becken und heiße Platten, auch wenn sie ohne Land dazwischen aufeinander folgen.
func bath_tip(p: Player, partner: Player, power: String, baths: Array[Node]) -> String:
	var z := plan(p).z
	var funke := p.kind == Player.Kind.FUNKE
	for i in baths.size():
		var bath: Thing = baths[i]
		var from := plan(bath).z + bath.size.z / 2.0
		var end := plan(bath).z - bath.size.z / 2.0
		var water := bath.kind == Reaction.Kind.WATER
		var safe := bath.reaction.state in [S.ICE, S.COOLED]
		if z <= end and z > end - 4.0 and plan(partner).z > end and not safe:
			if water != funke:
				return "%s fehlt noch. Schau zurück und halte %s." % [Tips.NAMES[partner.kind], power]
		if z <= end or z > from + 5.0:
			continue
		if not safe:
			if water:
				return "Eiswürfel, schnell zufrieren!" if funke else "Wasser zufrieren: %s halten!" % power
			return "Hitze aufsaugen: %s halten!" % power if funke else "Funke, schnell abkühlen!"
		var next: Thing = baths[i + 1] if i + 1 < baths.size() else null
		if next != null and plan(next).z + next.size.z / 2.0 > end - 0.1 and z < end + 4.5 and not next.reaction.state in [S.ICE, S.COOLED]:
			if next.kind == Reaction.Kind.WATER:
				return "Schnell, das Wasser vor euch: Eiswürfel friert es zu!" if funke else "Gleich das nächste Wasser: %s halten!" % power
			return "Gleich die Platte davor abkühlen: %s halten!" % power if funke else "Bleib auf dem Eis, bis Funke die Platte abgekühlt hat."
		return "Los, rüber! Das hält nicht lange."
	return ""


## Eigene Regeln des Abschnitts, zum Beispiel Türen. Läuft in jedem Physikbild.
func _rules(_delta: float) -> void:
	pass


func _on_checkpoint() -> void:
	pass


func _is_solved() -> bool:
	return _both_stand_past(plan(_goal).z + 1.5)


## Falsch, wenn ein Test den Abschnitt nur einzeln lädt.
func _is_current() -> bool:
	return get_tree().current_scene == self


func _save_point() -> void:
	if _is_current():
		Game.store_point(checkpoint)


func _leave() -> void:
	if _is_current():
		_left = true
		Game.level_done()
	else:
		_done_age = -1.0


func _both_stand_past(z: float) -> bool:
	if camera.stage.is_finite():
		return false
	return session.players.all(func(p: Player) -> bool:
		return p.can_act and p.is_on_floor() and plan(p).z <= z)


func stars_taken() -> int:
	return stars.filter(func(s: Star) -> bool: return s.taken).size()


func _make_pretty() -> void:
	var night := (get_node("World/Night") as WorldEnvironment).environment
	Mood.light(night)
	Mood.reflect(night, cold)
	Mood.vignette(self)
	Dressing.furnish(self)
	if route != null:
		firefly = Firefly.make(self)
		add_child(firefly)
	Pace.keep(self)


## Was in diesem Abschnitt schon einmal gesammelt wurde, bleibt gesammelt.
func _lay_out_stars() -> void:
	if not has_node("%Stars"):
		return
	stars = %Stars.get_children()
	_star_count = StarCount.new()
	$Hud.add_child(_star_count)
	for i in stars.size():
		var star: Star = stars[i]
		if _is_current() and Game.has_star(Game.current, i):
			star.hide_away()
		star.collected.connect(_on_star.bind(i))
	_star_count.show_count(stars_taken(), stars.size(), false)


func _on_star(number: int) -> void:
	_star_count.show_count(stars_taken(), stars.size(), true)
	if _is_current():
		var before := Growth.level()
		Game.store_star(Game.current, number)
		_grow(before)
		_new_hat(Hats.earned(Game.all_stars()))


func _set_up_growth() -> void:
	if not has_node("%Stars"):
		return
	_growth_bar = GrowthBar.new()
	$Hud.add_child(_growth_bar)
	_growth_bar.refresh()
	for riddle: Riddle in get_tree().get_nodes_in_group("riddles"):
		if is_ancestor_of(riddle):
			riddle.solved_now.connect(func() -> void: earn(riddle.name, Growth.LOCK if riddle is KeyLock else Growth.RIDDLE))
	for chest: KeyChest in find_children("*", "KeyChest", true, false):
		chest.opened.connect(func() -> void:
			earn("truhe", Growth.CHEST)
			_star_count.shout("Schatz gefunden!"))


## Sternenstaub für eine Leistung in diesem Abschnitt.
func earn(what: String, dust: int) -> void:
	if not _is_current() or Game.current == Game.PRACTICE:
		return
	var before := Growth.level()
	Growth.earn("%s_%s" % [Game.LEVELS[Game.current], what], dust)
	_grow(before)


func _grow(before: int) -> void:
	if _growth_bar == null:
		return
	_growth_bar.refresh()
	if Growth.level() > before:
		celebrate_growth()


func celebrate_growth() -> void:
	_growth_bar.refresh()
	_growth_bar.announce(Growth.level())
	Sfx.play("stufe")
	for p in session.players:
		p.figure.grow()
		p.figure.dress()
		p.launch(0.7)
		Efx.burst(p, "rettung", p.global_position, 1.4)
		Efx.burst(p, "stern", p.global_position + Vector3.UP * 0.6, 1.4)


func _set_up_duck() -> void:
	var duck := get_node_or_null("%Ente") as Duck
	if duck == null:
		return
	duck.known = _is_current() and Game.has_duck(Game.current)
	duck.found.connect(func() -> void:
		if _is_current():
			Game.store_duck(Game.current)
			earn("ente", Growth.DUCK)
		var words := "Quak!  Ente %d von %d" % [maxi(Game.all_ducks(), 1), Game.LEVELS.size()]
		_star_count.shout(words))


## Goldknöpfe und Geheimräume. Wie viele es gibt, verrät erst die Abschnittswahl.
func _set_up_buttons() -> void:
	var number := 0
	for button: GoldButton in find_children("*", "GoldButton", true, false):
		if _is_current() and Game.has_button(Game.current, number):
			button.hide_away()
		button.collected.connect(_on_button.bind(number))
		number += 1


func _on_button(number: int) -> void:
	if not _is_current():
		return
	Game.store_button(Game.current, number)
	earn("knopf%d" % number, Growth.BUTTON)
	var many := Game.all_buttons()
	if _star_count != null:
		_star_count.shout("Goldknopf Nr. %d" % many)
	_new_hat(Hats.sewn(many))


func found_room(secret: SecretRoom) -> void:
	TitleCard.show_on($Hud, "Geheim", secret.title())
	Sfx.play("raetsel", -4.0)


func _new_hat(hat: Hats.Kind) -> void:
	if hat == Hats.Kind.NONE:
		return
	Hats.wear(hat)
	Sfx.play("geschafft")
	for p in session.players:
		p.figure.call_out("Neuer Hut!")
		Efx.burst(p, "konfetti", p.global_position)


## Rufen beide fast gleichzeitig dicht beieinander, klatschen sie sich ab.
func hear(p: Player) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_called[p.kind] = now
	var other := session.players[1 - p.kind]
	if now - _called[other.kind] > 0.8 or p.position.distance_to(other.position) > 2.0 or not p.is_on_floor() or not other.is_on_floor():
		return
	_called = [-9.0, -9.0]
	for who: Player in [p, other]:
		who.launch(0.6)
		who.figure.call_out("Juhu!")
	Sfx.play("klatsch")
	Efx.burst(self, "stern", (p.global_position + other.global_position) / 2.0 + Vector3.UP * 0.4)


func _show_title() -> void:
	if title == "":
		return
	var parts := title.split("  ", false)
	var number := Game.LEVELS.find(scene_file_path.get_file().get_basename())
	TitleCard.show_on($Hud, "Abschnitt %d" % (number + 1) if number >= 0 else "Übung", parts[-1])


func _release_inputs() -> void:
	for p in session.players:
		p.input.release_all()


func _on_disconnected() -> void:
	if is_inside_tree():
		_release_inputs()
		pause_menu.open("Ein Controller ist getrennt.")


## Nach dem Verbinden kann ein Controller eine andere Nummer haben. Dann übernimmt er den freien Platz.
func _on_joypad(number: int, connected: bool) -> void:
	if not connected or session.players.any(func(p: Player) -> bool: return p.input.device == number):
		return
	for p in session.players:
		if p.input.lost:
			p.input.device = number
			p.input.lost = false
			return


func _on_menu_chosen(action: StringName) -> void:
	_release_inputs()
	match action:
		&"resume":
			for p in session.players:
				p.input.refresh()
		&"swap" when not is_done():
			session.swap_kinds()
			Lobby.toggle_kind(session.players[0].input)
		&"restart":
			play_time = 0.0
			_timed = true
			go_to_checkpoint(0)
			_save_point()
		&"title":
			Game.to_title()
		&"quit":
			get_tree().quit()
