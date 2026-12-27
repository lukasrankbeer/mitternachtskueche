class_name Reaction
extends RefCounted
## Wie ein Ding auf Hitze und Kälte antwortet. Nur Regeln, keine Grafik.

signal changed(state: State)

enum Kind { WATER, BUTTER, PLATE }
enum State { WATER, ICE, STEAM, SOLID, MELTED, HOT, COOLED }
enum Power { HEAT, COLD }

const WARNING_TIME := 2.0
const START := { Kind.WATER: State.WATER, Kind.BUTTER: State.SOLID, Kind.PLATE: State.HOT }
const ON_HEAT := {
	State.WATER: State.STEAM, State.ICE: State.WATER, State.SOLID: State.MELTED, State.HOT: State.COOLED,
}
const ON_COLD := {
	State.WATER: State.ICE, State.ICE: State.ICE, State.STEAM: State.WATER, State.MELTED: State.SOLID,
}
## Zustand: [Dauer in Sekunden, danach]
const FADES := {
	State.ICE: [8.0, State.WATER], State.STEAM: [4.0, State.WATER], State.COOLED: [8.0, State.HOT],
}

var kind: Kind
var state: State
var _age := 0.0


func _init(of_kind: Kind) -> void:
	kind = of_kind
	state = START[kind]


func would_change(power: Power) -> bool:
	return state in _answers(power)


func apply(power: Power) -> bool:
	if not would_change(power):
		return false
	_enter(_answers(power)[state])
	return true


func tick(delta: float) -> void:
	_age += delta
	if state in FADES and _age >= FADES[state][0]:
		_enter(FADES[state][1])


## Der Zustand endet gleich von selbst.
func warning() -> bool:
	return state in FADES and _age >= FADES[state][0] - WARNING_TIME


func reset() -> void:
	_enter(START[kind])


func _answers(power: Power) -> Dictionary:
	return ON_HEAT if power == Power.HEAT else ON_COLD


func _enter(next: State) -> void:
	_age = 0.0
	state = next
	changed.emit(state)
