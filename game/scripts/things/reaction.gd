class_name Reaction
extends RefCounted
## Wie ein Ding auf Hitze und Kälte antwortet. Nur Regeln, keine Grafik.

signal changed(state: State)

enum Kind { WATER, BUTTER, PLATE, CORN, GLASS }
enum State { WATER, ICE, STEAM, SOLID, MELTED, HOT, COOLED, RAW, POPPED, GLASS, WARM, CHILLED, BROKEN }
enum Power { HEAT, COLD }

const WARNING_TIME := 2.0
const START := { Kind.WATER: State.WATER, Kind.BUTTER: State.SOLID, Kind.PLATE: State.HOT,
	Kind.CORN: State.RAW, Kind.GLASS: State.GLASS }
const ON_HEAT := {
	State.WATER: State.STEAM, State.ICE: State.WATER, State.SOLID: State.MELTED, State.HOT: State.COOLED,
	State.RAW: State.POPPED, State.GLASS: State.WARM, State.CHILLED: State.BROKEN,
}
const ON_COLD := {
	State.WATER: State.ICE, State.ICE: State.ICE, State.STEAM: State.WATER, State.MELTED: State.SOLID,
	State.GLASS: State.CHILLED, State.WARM: State.BROKEN,
}
## Zustand: [Dauer in Sekunden, danach]
const FADES := {
	State.ICE: [8.0, State.WATER], State.STEAM: [4.0, State.WATER], State.COOLED: [8.0, State.HOT],
	State.POPPED: [2.5, State.RAW], State.WARM: [3.0, State.GLASS], State.CHILLED: [3.0, State.GLASS],
}

var kind: Kind
var state: State
## Weiche Butter: Wieder fest geworden, schmilzt sie nach dieser Zeit erneut. 0: nie.
var remelt_time := 0.0
## Ersetzt die übliche Dauer von Eis und abgekühlten Platten. 0: unverändert.
var hold_time := 0.0
## So lange vorher warnen Eis und abgekühlte Platten, je nach Stufe der Figuren.
var warn_time := WARNING_TIME
## Nichts wirkt mehr, zum Beispiel wenn eine Toaststufe fertig ist.
var locked := false
## Hat seit dem Zurücksetzen jemand darauf eingewirkt?
var touched := false
var _melted_once := false
var _age := 0.0


func _init(of_kind: Kind) -> void:
	kind = of_kind
	state = START[kind]


func would_change(power: Power) -> bool:
	return not locked and state in _answers(power)


func apply(power: Power) -> bool:
	if not would_change(power):
		return false
	touched = true
	_enter(_answers(power)[state])
	return true


func tick(delta: float) -> void:
	_age += delta
	var fade := _fade()
	if not fade.is_empty() and _age >= fade[0]:
		_enter(fade[1])


## Der Zustand endet gleich von selbst.
func warning() -> bool:
	var fade := _fade()
	return not fade.is_empty() and _age >= fade[0] - (warn_time if state in [State.ICE, State.COOLED] else WARNING_TIME)


func reset() -> void:
	touched = false
	locked = false
	warn_time = WARNING_TIME
	_melted_once = false
	_enter(START[kind])


func _fade() -> Array:
	if state == State.SOLID and _melted_once and remelt_time > 0.0:
		return [remelt_time, State.MELTED]
	if state in [State.ICE, State.COOLED]:
		return [hold_time if hold_time > 0.0 else FADES[state][0], FADES[state][1]]
	return FADES.get(state, [])


func _answers(power: Power) -> Dictionary:
	return ON_HEAT if power == Power.HEAT else ON_COLD


func _enter(next: State) -> void:
	_age = 0.0
	# Wer weiter auf Eis haucht, hält es nur frisch. Sonst gäbe es mehrmals je Sekunde den ganzen Effekt.
	if next == state:
		return
	_melted_once = _melted_once or next == State.MELTED
	state = next
	changed.emit(state)
