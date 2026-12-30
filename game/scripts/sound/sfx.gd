class_name Sfx
extends Node
## Spielt Geräusche und Musik. Hängt an der Wurzel und überlebt so jeden Szenenwechsel.

const FOLDER := "res://sound/"
## Genug, damit auch lange Nachklänge zu Ende klingen.
const VOICES := 16
## Eigene Lieder klingen am Ende aus. Damit keine Lücke entsteht, beginnt das Lied so viele Sekunden vorher neu.
const OVERLAP := 2.4
## Eigene Lieder sind lauter gemischt als die eingebauten. So bleiben Kuckuck, Töne und Hinweise gut hörbar.
const OWN_VOLUME := -5.0
## Eigene Lieder: zuckerdose, glas, butterdose, popcorn, vorratsschrank, herdkante, toaster, titel, abspann als ogg, mp3 oder wav.
## Im fertigen Spiel liegen sie im Ordner "musik" neben der exe und lassen sich dort austauschen.
static var own_folder := OS.get_executable_path().get_base_dir() + "/musik" if OS.has_feature("template") else "res://sound/musik"

static var _node: Sfx
## Einmal geladene Geräusche bleiben im Speicher, sonst ruckelt es beim Abspielen.
var _kept := {}

var _voices: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
## Spielt beim Wiederholen das Ausklingen zu Ende.
var _tail: AudioStreamPlayer
var _song := ""
var _next := 0


## Das erste Lied wird gewählt, bevor der Knoten im Baum hängt.
func _ready() -> void:
	if _music.stream != null:
		_music.play()


## Laufende Töne beim Beenden loslassen.
func _exit_tree() -> void:
	for player: AudioStreamPlayer in _voices + [_music, _tail]:
		player.stop()
		player.stream = null


static func play(title: String, volume_db := 0.0) -> void:
	SoundBoard.heard(title)
	_play(title, volume_db)


## Zum Anhören in der Klangwerkstatt, ohne dass es dort als gehört gilt.
static func preview(group: String) -> void:
	if group != "ton":
		_play(group, -4.0)
		return
	for i in 5:
		Engine.get_main_loop().create_timer(i * 0.2).timeout.connect(_play.bind("ton%d" % (i + 1), -4.0))


static func _play(title: String, volume_db: float) -> void:
	var node := _get_node()
	if node == null or not node.is_inside_tree():
		return
	var takes := SoundChoice.files(title)
	if takes.is_empty():
		return
	var path: String = takes.pick_random()
	if not node._kept.has(path):
		node._kept[path] = load(path) if ResourceLoader.exists(path) else null
	if node._kept[path] == null:
		return
	var voice := node._voices[node._next]
	node._next = (node._next + 1) % VOICES
	voice.stream = node._kept[path]
	voice.volume_db = volume_db
	voice.pitch_scale = randf_range(0.95, 1.06)
	voice.play()


## Lädt alle Geräusche vorab.
static func warm_up() -> void:
	var node := _get_node()
	if node == null or not node._kept.is_empty():
		return
	for file in ResourceLoader.list_directory(FOLDER):
		if file.ends_with(".wav"):
			node._kept[FOLDER + file] = load(FOLDER + file)
			for take in SoundChoice.files(file.trim_suffix(".wav")):
				node._kept[take] = load(take)


## In der Pause klingt die Musik wie aus dem Nebenzimmer.
static func muffle(on: bool) -> void:
	var bus := AudioServer.get_bus_index("Musik")
	if bus < 0:
		return
	if AudioServer.get_bus_effect_count(bus) == 0:
		var dull := AudioEffectLowPassFilter.new()
		dull.cutoff_hz = 650.0
		AudioServer.add_bus_effect(bus, dull)
	AudioServer.set_bus_effect_enabled(bus, 0, on)


## Genau in der Tonhöhe, für Melodien.
static func tune(title: String, volume_db := 0.0) -> void:
	play(title, volume_db)
	if is_instance_valid(_node):
		_node._voices[(_node._next + VOICES - 1) % VOICES].pitch_scale = 1.0


## own: Name eines eigenen Lieds. Liegt es in sound/musik, läuft es statt des eingebauten.
static func music(title: String, own := "") -> void:
	var node := _get_node()
	if node == null:
		return
	var file := own_song(own)
	var wanted := file if file != "" else title
	if node._song == wanted:
		return
	node._song = wanted
	node._tail.stop()
	node._music.volume_db = 0.0
	var stream := _open_song(file) if file != "" else null
	if stream == null:
		var path := FOLDER + title + ".wav"
		if title == "" or not ResourceLoader.exists(path):
			node._music.stop()
			return
		stream = _endless(load(path))
	else:
		node._music.volume_db = OWN_VOLUME
		if stream.get_length() > OVERLAP * 4.0:
			stream.set("loop", false)
	node._music.stream = stream
	if node.is_inside_tree():
		node._music.play()


func _process(delta: float) -> void:
	if _tail.playing:
		_tail.volume_db -= delta * 6.0
	if _music.playing and _music.stream != null and _music.stream.get("loop") == false \
			and _music.get_playback_position() >= _music.stream.get_length() - OVERLAP:
		_repeat()


## Tauscht die beiden Spieler: Der alte klingt aus, der neue beginnt von vorn.
func _repeat() -> void:
	var fresh := _tail
	_tail = _music
	_music = fresh
	_music.stream = _tail.stream
	_music.volume_db = _tail.volume_db
	_music.play()


## Pfad zum eigenen Lied oder leer.
static func own_song(own: String) -> String:
	if own != "":
		for ending: String in ["ogg", "mp3", "wav"]:
			var path := "%s/%s.%s" % [own_folder, own, ending]
			if FileAccess.file_exists(path):
				return path
	return ""


## Direkt aus der Datei, ohne Import im Editor.
static func _open_song(path: String) -> AudioStream:
	var stream: AudioStream
	match path.get_extension():
		"ogg":
			stream = AudioStreamOggVorbis.load_from_file(path)
		"mp3":
			stream = AudioStreamMP3.load_from_file(path)
		"wav":
			stream = AudioStreamWAV.load_from_file(path)
	if stream == null or stream.get_length() <= 0.0:
		push_warning("Lied nicht lesbar: " + path)
		return null
	return _endless(stream)


static func _endless(stream: AudioStream) -> AudioStream:
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	else:
		stream.set("loop", true)
	return stream


static func current_song() -> String:
	return _node._song if is_instance_valid(_node) else ""


static func _get_node() -> Sfx:
	if is_instance_valid(_node):
		return _node
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	_node = Sfx.new()
	_node.process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: String in ["Musik", "Geräusche"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for i in VOICES:
		_node._voices.append(_node._add_player("Geräusche"))
	_node._music = _node._add_player("Musik")
	_node._tail = _node._add_player("Musik")
	Settings.apply_volume()
	tree.root.add_child.call_deferred(_node)
	return _node


func _add_player(bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player
