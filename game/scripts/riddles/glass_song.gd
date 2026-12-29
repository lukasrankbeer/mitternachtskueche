class_name GlassSong
extends Riddle
## Gläsermelodie: Die Gläser spielen etwas vor. Orange klingt nur bei Hitze, blau nur bei Kälte, also spielen beide nach.

const PLACES := [-5.2, -2.6, 0.0, 2.6, 5.2]
const ROUNDS := [3, 5]
const BEAT := 0.62
const REPLAY := 8.0

## Glas 0, 2 und 4 gehören Funke, 1 und 3 Eiswürfel.
var song: Array[int] = []
var played := 0
var level := 0
var glasses: Array[RiddlePart] = []
var _models: Array[Node3D] = []
var _water: Array[StandardMaterial3D] = []
var _glow: Array[float] = [0, 0, 0, 0, 0]
var _show_at := -1.0
var _shown := 0
var _quiet := 0.0
var _lamps: Array[StandardMaterial3D] = []
var _started := false
## Nach einem Fehler oder einer Runde zählt erst wieder, was nach dem Vorspielen kommt.
var _deaf := false


func goal() -> Array:
	return ["Hört ihr das? Die Gläser spielen etwas vor.", "Hört ihr das? Die Gläser spielen etwas vor."]


func hints() -> Array:
	return [
		["Die Gläser leuchten nacheinander auf. Vielleicht wollen sie ein Echo hören.", "Die Gläser leuchten nacheinander auf. Vielleicht wollen sie ein Echo hören."],
		["Spielt die Melodie nach. Die orangen Gläser klingen nur bei dir.", "Spielt die Melodie nach. Die blauen Gläser klingen nur bei dir."],
		["Merkt euch die Reihenfolge. Bei Orange: davorstellen und {kraft} kurz halten.", "Merkt euch die Reihenfolge. Bei Blau: davorstellen und {kraft} kurz halten."],
	]


static func owner_of(glass: int) -> Player.Kind:
	return Player.Kind.EIS if glass % 2 == 1 else Player.Kind.FUNKE


func is_listening() -> bool:
	return _started and _show_at < 0.0 and not solved and not _deaf


func _build() -> void:
	for i in 5:
		var hot := owner_of(i) == Player.Kind.FUNKE
		var glass := RiddlePart.make(self, Vector3(PLACES[i], 0.02, 3.6), Vector3(1.5, 0.4, 1.5), [H if hot else C], 0.5)
		glass.hit.connect(func(_power: Reaction.Power) -> void: strike(i))
		var model := Node3D.new()
		glass.add_child(model)
		var color := Color("ff9a4a") if hot else Color("6fcfff")
		Shapes.add(model, Shapes.tube(0.58, 0.46, 1.5), Shapes.paint(Color(0.825, 0.917, 0.975, 0.16), 0.05, 0.05), Vector3(0, 0.77, 0))
		Shapes.add(model, Shapes.ring(0.55, 0.61), Shapes.paint(Color("e3f2fb"), 0.1, 0.3), Vector3(0, 1.52, 0)).scale.y = 0.5
		var tall := 1.3 - i * 0.22
		var water := Shapes.paint(color, 0.15, 0.35)
		Shapes.add(model, Shapes.tube(0.46 + tall * 0.07, 0.44, tall), water, Vector3(0, tall / 2.0 + 0.04, 0))
		_water.append(water)
		_models.append(model)
		glasses.append(glass)
	for i in 5:
		var lamp := Shapes.paint(Color("ffd76a"), 0.3, 0.05)
		Shapes.add(front, Shapes.ball(0.2), lamp, Vector3((i - 2) * 0.7, 0.4, 0.1))
		_lamps.append(lamp)
	picture(front, "note", Vector3(-2.6, 0.4, 0.12), 0.9, Color("b2d4e8"))
	picture(front, "note", Vector3(2.6, 0.4, 0.12), 0.9, Color("b2d4e8"))


func _restart() -> void:
	level = 0
	_deaf = false
	_started = false
	_show_at = -1.0
	_compose()


## Nie zweimal dasselbe Glas, und immer Gläser von beiden.
func _compose() -> void:
	song.clear()
	played = 0
	while song.size() < ROUNDS[level]:
		var next := _random.randi_range(0, 4)
		if song.is_empty() or song.back() != next:
			song.append(next)
	var owners := song.map(owner_of)
	if owners.min() == owners.max():
		_compose()


func _play_song() -> void:
	_deaf = false
	played = 0
	_shown = 0
	_show_at = 0.0
	_quiet = 0.0


func _work(delta: float) -> void:
	if not _started:
		if _players().any(_is_inside):
			_started = true
			_play_song()
		return
	if _show_at >= 0.0:
		_show_at += delta
		if _show_at >= (_shown + 1) * BEAT:
			if _shown < song.size():
				_ring(song[_shown])
			_shown += 1
			if _shown > song.size():
				_show_at = -1.0
	else:
		_quiet += delta
		if _quiet > REPLAY:
			_play_song()
	_shine(delta)


func _after(delta: float) -> void:
	_shine(delta)


func _shine(delta: float) -> void:
	for i in 5:
		_glow[i] = move_toward(_glow[i], 0.0, delta * 2.2)
		_water[i].emission_energy_multiplier = 0.35 + _glow[i] * 2.6
		_models[i].scale = Vector3.ONE * (1.0 + 0.16 * _glow[i] * absf(sin(_glow[i] * 9.0)))
		_lamps[i].emission_energy_multiplier = 1.6 if i < played or solved else 0.05
		_lamps[i].albedo_color = Color("ffd76a") if i < played or solved else Color("8a7a50") if i < song.size() else Color("582f26")


func _ring(number: int) -> void:
	_glow[number] = 1.0
	Sfx.tune("ton%d" % (number + 1))
	Efx.burst(self, "noten", glasses[number].global_position + Vector3.UP * 1.4, 0.6)


func strike(number: int) -> void:
	# Wer die Taste einfach weiter hält, schlägt dasselbe Glas nicht noch einmal an.
	if not is_listening() or played > 0 and song[played - 1] == number:
		return
	_quiet = 0.0
	_ring(number)
	if song[played] != number:
		Sfx.play("falsch", -4.0)
		played = 0
		_quiet = REPLAY - 1.2
		_deaf = true
		return
	played += 1
	_progress()
	if played < song.size():
		return
	if level + 1 < ROUNDS.size():
		level += 1
		Sfx.play("kontrollpunkt", -4.0)
		_compose()
		_quiet = REPLAY - 1.4
		_deaf = true
	else:
		solve()
