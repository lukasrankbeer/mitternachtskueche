class_name Route
extends Node
## Rechnet zwischen Bauplan und Raum um. Im Bauplan läuft jeder Abschnitt gerade nach -z, im Raum windet er sich
## um Ecken und über mehrere Ebenen. Hinweise, Kontrollpunkte und Hitze rechnen mit dem Bauplan.
## Station 2k ist der k-te Teil, Station 2k+1 der Gang dahinter. Geschrieben von tools_src/wege.py.

const NOWHERE := -1
## So weit darf jemand über den Rand einer Fläche hinaus sein.
const NEAR := 3.0

## Hier im Bauplan beginnt der nächste Teil.
@export var cuts: PackedFloat32Array
@export var last := 0.0
## So weit ist jeder Teil gegen den Bauplan verschoben.
@export var offsets: PackedVector3Array
@export var areas: Array[AABB]
@export var stations: PackedInt32Array
## Je Gang der Weg vom Ende des einen bis zum Anfang des nächsten Teils.
@export var ways: Array[PackedVector3Array]
@export var looks: PackedStringArray
@export var advice: PackedStringArray

var _begins: PackedFloat32Array = [0.0]
## Wo eine Figur zuletzt war, falls sie gerade in einem Geheimraum steckt.
var _known: Dictionary[Node3D, Vector3] = {}


func _ready() -> void:
	var sum := 0.0
	for i in ways.size():
		sum += from_of(i) - cuts[i]
		_begins.append(sum)
		sum += _long(ways[i])
		_begins.append(sum)


## Wo der k-te Teil im Bauplan anfängt.
func from_of(part: int) -> float:
	return 2.0 if part == 0 else cuts[part - 1]


func part_of(plan_z: float) -> int:
	var part := 0
	while part < cuts.size() and plan_z < cuts[part]:
		part += 1
	return part


func station_at(point: Vector3) -> int:
	var best := NOWHERE
	var least := NEAR
	for i in areas.size():
		var area := areas[i]
		var low := area.position
		var high := area.end
		var off := Vector3(maxf(maxf(low.x - point.x, point.x - high.x), 0.0), maxf(maxf(low.y - point.y, point.y - high.y), 0.0) * 0.5, maxf(maxf(low.z - point.z, point.z - high.z), 0.0)).length()
		if off < least:
			least = off
			best = stations[i]
	return best


func is_between(point: Vector3) -> bool:
	return station_at(point) % 2 == 1


## Wo dieser Punkt im Bauplan liegt. In einem Gang ist man zwischen zwei Teilen, also genau am Schnitt.
func plan(point: Vector3) -> Vector3:
	return _plan(point, station_at(point))


func plan_of(node: Node3D) -> Vector3:
	var station := station_at(node.global_position)
	if node is Player:
		if station == NOWHERE:
			return _known.get(node, Vector3.ZERO)
		_known[node] = _plan(node.global_position, station)
		return _known[node]
	return _plan(node.global_position, station)


func _plan(point: Vector3, station: int) -> Vector3:
	if station == NOWHERE:
		return point
	if station % 2 == 0:
		return point - offsets[station / 2]
	var part := station / 2
	var y := ways[part][-1].y - offsets[part + 1].y
	return Vector3(0, minf(y, ways[part][0].y - offsets[part].y), cuts[part])


func world(at: Vector3) -> Vector3:
	return at + offsets[part_of(at.z)]


## Zurückgelegter Weg bis zu diesem Punkt, Gänge eingerechnet.
func length_at(point: Vector3) -> float:
	var station := station_at(point)
	if station == NOWHERE:
		return 0.0
	var part := station / 2
	if station % 2 == 0:
		return _begins[station] + clampf(from_of(part) - (point.z - offsets[part].z), 0.0, from_of(part) - (cuts[part] if part < cuts.size() else last))
	return _begins[station] + _along(ways[part], point)


func whole_length() -> float:
	return _begins[-1] + from_of(cuts.size()) - last


## Punkt und Laufrichtung nach so viel Weg.
func spot_at(length: float) -> Array[Vector3]:
	for i in range(_begins.size() - 1, -1, -1):
		if length < _begins[i] and i > 0:
			continue
		var rest := length - _begins[i]
		if i % 2 == 0:
			return [Vector3(offsets[i / 2].x, NAN, offsets[i / 2].z + from_of(i / 2) - rest), Vector3.FORWARD]
		return _point_on(ways[i / 2], rest)
	return [Vector3.ZERO, Vector3.FORWARD]


## Versatz des Teils, zu dem diese Weglänge gehört.
func offset_at(length: float) -> Vector3:
	var part := 0
	for i in _begins.size():
		if length >= _begins[i]:
			part = i / 2
	return offsets[part]


## Nächstes Ziel für jemanden, der an diese Stelle des Bauplans will. aside: so weit neben der Mitte.
func toward(point: Vector3, goal: Vector2) -> Vector3:
	var end := part_of(goal.y)
	var station := station_at(point)
	if station == NOWHERE or station == end * 2:
		return Vector3(goal.x, 0, goal.y) + offsets[end]
	var on := end * 2 > station
	var part := station / 2
	var aside := clampf(goal.x, -1.0, 1.0) * 0.9
	if station % 2 == 0:
		return ways[part][0] + Vector3(aside, 0, -0.8) if on else ways[part - 1][-1] + Vector3(aside, 0, 0.8)
	var way := ways[part]
	var here := _along(way, point)
	# An einer Ecke liegt der nächste Punkt manchmal schon unter den Füßen. Dann weiter schauen.
	for reach: float in [1.7, 2.6, 3.5]:
		var ahead := here + (reach if on else -reach)
		if ahead >= _long(way):
			break
		if ahead <= 0.0 and not on:
			return way[0] + Vector3(aside, 0, 0.8)
		var spot := _point_on(way, ahead)
		var next := spot[0] + spot[1].cross(Vector3.UP) * aside
		if _flat(next).distance_to(_flat(point)) > 0.9:
			return next
	return way[-1] + Vector3(aside, 0, -0.8) if on else way[0] + Vector3(aside, 0, 0.8)


## Alle paar Meter ein Punkt auf dem ganzen Weg.
func walk(step: float) -> PackedVector3Array:
	var all := PackedVector3Array()
	var s := 0.0
	while s < whole_length():
		var at := spot_at(s)[0]
		if is_nan(at.y):
			at.y = all[-1].y if not all.is_empty() else offsets[0].y
		all.append(at)
		s += step
	return all


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


static func _long(way: PackedVector3Array) -> float:
	var sum := 0.0
	for i in way.size() - 1:
		sum += _flat(way[i]).distance_to(_flat(way[i + 1]))
	return sum


static func _along(way: PackedVector3Array, point: Vector3) -> float:
	var best := 0.0
	var least := INF
	var sum := 0.0
	for i in way.size() - 1:
		var a := _flat(way[i])
		var b := _flat(way[i + 1])
		var near := Geometry2D.get_closest_point_to_segment(_flat(point), a, b)
		var off := near.distance_to(_flat(point))
		if off < least - 0.01:
			least = off
			best = sum + a.distance_to(near)
		sum += a.distance_to(b)
	return best


static func _point_on(way: PackedVector3Array, length: float) -> Array[Vector3]:
	for i in way.size() - 1:
		var part := _flat(way[i]).distance_to(_flat(way[i + 1]))
		if part > 0.01 and (length <= part or i == way.size() - 2):
			var dir := (way[i + 1] - way[i]).slide(Vector3.UP).normalized()
			return [way[i].lerp(way[i + 1], clampf(length / part, 0.0, 1.0)), dir]
		length -= part
	return [way[-1], Vector3.FORWARD]
