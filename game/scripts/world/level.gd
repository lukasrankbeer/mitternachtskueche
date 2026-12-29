class_name Level
extends Node3D
## Grundlage jedes Abschnitts: Figuren, Kontrollpunkte, Ziel, Pause und Hinweise.
## Die Räume verlaufen in Richtung -z.

signal finished

const DONE_TIME := 3.0
## So weit vor der Markierung gilt ein Kontrollpunkt schon als erreicht.
const CHECKPOINT_AHEAD := 1.5
const S := Reaction.State

@export var title := ""
@export var song := "nacht"

var checkpoint := 0
var _done_age := -1.0
var stars: Array[Node] = []
var _star_count: StarCount
## Wann wer zuletzt gerufen hat, für das Einschlagen.
var _called: Array[float] = [-9.0, -9.0]
var _effects: Array[Resource] = []

@onready var session: Session = %Session
@onready var camera: SharedCamera = %Camera
@onready var pause_menu: PauseMenu = %PauseMenu
@onready var _spots: Array[Node] = %Checkpoints.get_children()
@onready var _goal: Node3D = %Goal
@onready var _done_label: Label = %Done


func _ready() -> void:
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
	_effects = Efx.all()
	_make_pretty()
	_lay_out_stars()
	_set_up_duck()
	add_to_group("ears")
	go_to_checkpoint(mini(Game.start_point, _spots.size() - 1) if _is_current() else 0)
	_show_title()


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
		pause_menu.open()


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	_rules(delta)
	while checkpoint + 1 < _spots.size() and _both_stand_past(_spots[checkpoint + 1].position.z + CHECKPOINT_AHEAD):
		checkpoint += 1
		session.set_checkpoint(_spots[checkpoint].global_position)
		Sfx.play("kontrollpunkt")
		_save_point()
		_on_checkpoint()
	if _done_age >= 0.0:
		_done_age += delta
		if _done_age >= DONE_TIME:
			_leave()
	elif _is_solved():
		_done_age = 0.0
		_done_label.text = "Geschafft!"
		if not stars.is_empty():
			_done_label.text += "\nSternenzucker %d von %d" % [stars_taken(), stars.size()]
		_done_label.show()
		Sfx.play("geschafft")
		_celebrate()
		finished.emit()


func _celebrate() -> void:
	for i in 5:
		var p := session.players[i % 2]
		Efx.burst(self, "konfetti", p.global_position + Vector3([0, 0, -2.5, 2.5, 0][i], 0.2, [0, 0, -1, -1, -2.5][i]), 1.2, i * 0.35)


func go_to_checkpoint(number: int) -> void:
	checkpoint = number
	_done_age = -1.0
	_done_label.hide()
	session.set_checkpoint(_spots[number].global_position)
	session.restart()
	_on_checkpoint()


func is_done() -> bool:
	return _done_age >= 0.0


## Was diese Figur gerade tun kann. Jeder Abschnitt schreibt seine eigenen Hinweise.
func tip(_p: Player, _partner: Player, _power: String) -> String:
	return ""


## Hinweise für Becken und heiße Platten, auch wenn sie ohne Land dazwischen aufeinander folgen.
func bath_tip(p: Player, partner: Player, power: String, baths: Array[Node]) -> String:
	var z := p.position.z
	var funke := p.kind == Player.Kind.FUNKE
	for i in baths.size():
		var bath: Thing = baths[i]
		var from := bath.position.z + bath.size.z / 2.0
		var end := bath.position.z - bath.size.z / 2.0
		var water := bath.kind == Reaction.Kind.WATER
		var safe := bath.reaction.state in [S.ICE, S.COOLED]
		if z <= end and z > end - 4.0 and partner.position.z > end and not safe:
			if water != funke:
				return "%s fehlt noch. Schau zurück und halte %s." % [Tips.NAMES[partner.kind], power]
		if z <= end or z > from + 5.0:
			continue
		if not safe:
			if water:
				return "Eiswürfel, schnell zufrieren!" if funke else "Wasser zufrieren: %s halten!" % power
			return "Hitze aufsaugen: %s halten!" % power if funke else "Funke, schnell abkühlen!"
		var next: Thing = baths[i + 1] if i + 1 < baths.size() else null
		if next != null and next.position.z + next.size.z / 2.0 > end - 0.1 and z < end + 4.5 and not next.reaction.state in [S.ICE, S.COOLED]:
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
	return _both_stand_past(_goal.global_position.z + 1.5)


## Falsch, wenn ein Test den Abschnitt nur einzeln lädt.
func _is_current() -> bool:
	return get_tree().current_scene == self


func _save_point() -> void:
	if _is_current():
		Game.store_point(checkpoint)


func _leave() -> void:
	_done_age = -1.0
	if _is_current():
		Game.level_done()


func _both_stand_past(z: float) -> bool:
	return session.players.all(func(p: Player) -> bool:
		return p.can_act and p.is_on_floor() and p.global_position.z <= z)


func stars_taken() -> int:
	return stars.filter(func(s: Star) -> bool: return s.taken).size()


func _make_pretty() -> void:
	Mood.light((get_node("World/Night") as WorldEnvironment).environment)
	Mood.vignette(self)
	Dressing.furnish(self)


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
		Game.store_star(Game.current, number)
		var hat := Hats.earned(Game.all_stars())
		if hat != Hats.Kind.NONE:
			Hats.wear(hat)
			Sfx.play("geschafft")
			for p in session.players:
				p.figure.call_out("Neuer Hut!")
				Efx.burst(p, "konfetti", p.global_position)


func _set_up_duck() -> void:
	var duck := get_node_or_null("%Ente") as Duck
	if duck == null:
		return
	duck.known = _is_current() and Game.has_duck(Game.current)
	duck.found.connect(func() -> void:
		if _is_current():
			Game.store_duck(Game.current)
		var words := "Quak!  Ente %d von %d" % [maxi(Game.all_ducks(), 1), Game.LEVELS.size()]
		_star_count.shout(words))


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
	var label := _done_label.duplicate() as Label
	label.unique_name_in_owner = false
	label.text = title
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.add_theme_font_size_override("font_size", 90)
	label.offset_top = 60.0
	_done_label.get_parent().add_child(label)
	label.show()
	var fade := label.create_tween()
	fade.tween_interval(2.0)
	fade.tween_property(label, "modulate:a", 0.0, 0.8)
	fade.tween_callback(label.queue_free)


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
			go_to_checkpoint(0)
			_save_point()
		&"title":
			Game.to_title()
		&"quit":
			get_tree().quit()
