class_name Efx
extends RefCounted
## Effekseer-Effekte (gebaut mit tools_src/effekte.py). Ohne das Zusatzmodul passiert einfach nichts.

const FOLDER := "res://effects/%s.efkefc"
const LIFE := 4.0


## Alles vorab laden, damit der erste Treffer nicht ruckelt. Wer das aufruft, behält die Liste.
static func all() -> Array[Resource]:
	var effects: Array[Resource] = []
	for file in ResourceLoader.list_directory("res://effects/"):
		if file.ends_with(".efkefc"):
			effects.append(load("res://effects/" + file))
	return effects


static func make(parent: Node, title: String, at := Vector3.ZERO, size := 1.0) -> Node3D:
	if not ClassDB.class_exists("EffekseerEmitter3D"):
		return null
	var emitter: Node3D = ClassDB.instantiate("EffekseerEmitter3D")
	emitter.set("autoplay", false)
	emitter.set("effect", load(FOLDER % title))
	emitter.position = at
	emitter.scale = Vector3.ONE * size
	parent.add_child(emitter)
	return emitter


## Läuft, bis der Elternknoten verschwindet.
static func steady(parent: Node, title: String, at := Vector3.ZERO, size := 1.0) -> Node3D:
	var emitter := make(parent, title, at, size)
	if emitter != null:
		emitter.call("play")
	return emitter


## Einmal abspielen, der Ort gilt in der Welt. Räumt sich selbst weg.
static func burst(from: Node, title: String, at: Vector3, size := 1.0, wait := 0.0) -> void:
	if from == null or not from.is_inside_tree():
		return
	var emitter := make(from, title, at, size)
	if emitter == null:
		return
	emitter.top_level = true
	emitter.global_position = at
	emitter.scale = Vector3.ONE * size
	if wait <= 0.0:
		emitter.call("play")
	var time := emitter.create_tween()
	if wait > 0.0:
		time.tween_interval(wait)
		time.tween_callback(emitter.call.bind("play"))
	time.tween_interval(LIFE)
	time.tween_callback(emitter.queue_free)


## Verteilt einen Effekt über eine Fläche. Er läuft vom Auslöser aus wie eine Welle darüber.
static func sweep(from: Node, title: String, middle: Vector3, area: Vector2, origin: Vector3, seconds := 0.5) -> void:
	var spots := grid(area)
	var size := clampf(maxf(area.x, area.y) / 4.0, 0.45, 1.0) if spots.size() == 1 else 1.0
	for spot in spots:
		var at := middle + spot
		burst(from, title, at, size, seconds * at.distance_to(origin) / maxf(area.length(), 1.0))


## Mittelpunkte von Feldern, die etwa vier Meter breit sind.
static func grid(area: Vector2) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	var across := maxi(roundi(area.x / 4.4), 1)
	var along := maxi(roundi(area.y / 4.4), 1)
	for i in across:
		for j in along:
			spots.append(Vector3(((i + 0.5) / across - 0.5) * area.x, 0, ((j + 0.5) / along - 0.5) * area.y))
	return spots

