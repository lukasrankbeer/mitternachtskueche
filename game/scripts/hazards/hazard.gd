@tool
class_name Hazard
extends Node3D
## Eine Gefahr mit festem Takt. Wer getroffen wird, ist kurz benommen, verliert aber nie den Abschnitt.
## Der Takt ist reine Rechnung mit der Zeit. So lässt sich vorhersagen, wann es sicher ist.

const STUN := 0.8
## So lange trifft danach nichts mehr, sonst käme man aus der Ecke nicht heraus.
const GUARD := 2.0
const TIP_RANGE := 5.0

@export var every := 3.0
@export var shift := 0.0

var time := 0.0


func _ready() -> void:
	add_to_group("hazards")
	add_to_group("resettable")
	_build()
	_show()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var before := age()
	time += delta
	_show()
	if age() < before:
		_beat()
	for p: Player in get_tree().get_nodes_in_group("players"):
		if not p.fallen and p.can_act and p.guarded <= 0.0 and hits(p.global_position, p.kind) and not _shielded():
			if not p.blocks_hit():
				p.guarded = GUARD
				_strike(p)


func reset() -> void:
	time = 0.0


## Sekunden seit dem letzten Taktschlag.
func age(later := 0.0) -> float:
	return fposmod(time + later + shift, every)


## Würde eine Figur an diesem Punkt getroffen, in so vielen Sekunden?
func hits(_point: Vector3, _kind: Player.Kind, _later := 0.0, _margin := 0.0) -> bool:
	return false


func tip(_kind: Player.Kind) -> String:
	return ""


func _build() -> void:
	pass


func _show() -> void:
	pass


## Einmal je Takt.
func _beat() -> void:
	pass


## Fängt die unempfindliche Figur es gerade ab?
func _shielded() -> bool:
	return false


func _strike(p: Player) -> void:
	p.stun(STUN, Vector3.BACK * 5.0)


func _away(point: Vector3) -> float:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length()


func _stands_here(kind: Player.Kind, reach: float) -> bool:
	return is_inside_tree() and get_tree().get_nodes_in_group("players").any(func(p: Player) -> bool:
		return p.kind == kind and not p.fallen and _away(p.global_position) < reach and absf(p.global_position.y - global_position.y) < 1.6)


## Nur in der Nähe zu hören.
func _sound(title: String, volume := -8.0) -> void:
	if get_tree().get_nodes_in_group("players").any(func(p: Player) -> bool: return _away(p.global_position) < 12.0):
		Sfx.play(title, volume)


func is_ahead_of(p: Player) -> bool:
	var ahead := p.global_position.z - global_position.z
	return ahead > -0.5 and ahead < TIP_RANGE and absf(p.global_position.y - global_position.y) < 2.0 and absf(p.global_position.x - global_position.x) < 9.0


## Hinweis zur nächsten Gefahr vor dieser Figur.
static func tip_for(p: Player) -> String:
	for hazard: Hazard in p.get_tree().get_nodes_in_group("hazards"):
		if hazard.is_ahead_of(p):
			return hazard.tip(p.kind)
	return ""
