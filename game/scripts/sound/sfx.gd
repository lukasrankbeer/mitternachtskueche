class_name Sfx
extends Node
## Spielt Geräusche und Musik. Hängt an der Wurzel und überlebt so jeden Szenenwechsel.

const FOLDER := "res://sound/"
const VOICES := 10

static var _node: Sfx

var _voices: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _song := ""
var _next := 0


## Das erste Lied wird gewählt, bevor der Knoten im Baum hängt.
func _ready() -> void:
	if _music.stream != null:
		_music.play()


## Laufende Töne beim Beenden loslassen.
func _exit_tree() -> void:
	for player: AudioStreamPlayer in _voices + [_music]:
		player.stop()
		player.stream = null


static func play(title: String, volume_db := 0.0) -> void:
	var node := _get_node()
	var path := FOLDER + title + ".wav"
	if node == null or not node.is_inside_tree() or not ResourceLoader.exists(path):
		return
	var voice := node._voices[node._next]
	node._next = (node._next + 1) % VOICES
	voice.stream = load(path)
	voice.volume_db = volume_db
	voice.pitch_scale = randf_range(0.95, 1.06)
	voice.play()


static func music(title: String) -> void:
	var node := _get_node()
	if node == null or node._song == title:
		return
	node._song = title
	var path := FOLDER + title + ".wav"
	if title == "" or not ResourceLoader.exists(path):
		node._music.stop()
		return
	var stream: AudioStreamWAV = load(path)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	node._music.stream = stream
	if node.is_inside_tree():
		node._music.play()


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
	Settings.apply_volume()
	tree.root.add_child.call_deferred(_node)
	return _node


func _add_player(bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player
