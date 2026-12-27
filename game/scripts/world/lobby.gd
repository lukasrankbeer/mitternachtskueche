class_name Lobby
extends RefCounted
## Wer spielt mit welchem Gerät welche Figur. Überlebt den Wechsel zwischen den Szenen.

static var _members: Array[PlayerInput] = []
static var _first_kind := Player.Kind.FUNKE


static func reset() -> void:
	_members.clear()
	_first_kind = Player.Kind.FUNKE


static func join(input: PlayerInput) -> bool:
	if size() >= 2 or _members.any(func(m: PlayerInput) -> bool: return m.same_source(input)):
		return false
	_members.append(input)
	return true


## Macht den Platz frei. Wer bleibt, behält seine Figur.
static func leave(input: PlayerInput) -> void:
	if not has(input):
		return
	if _members[0] == input:
		_first_kind = _other(_first_kind)
	_members.erase(input)


static func size() -> int:
	return _members.size()


static func has(input: PlayerInput) -> bool:
	return input in _members


static func kind_of(input: PlayerInput) -> Player.Kind:
	return _first_kind if _members[0] == input else _other(_first_kind)


## Bei zwei Personen tauschen beide, so gibt es nie zwei gleiche Figuren.
static func toggle_kind(_input: PlayerInput) -> void:
	_first_kind = _other(_first_kind)


static func input_for(kind: Player.Kind) -> PlayerInput:
	for member in _members:
		if kind_of(member) == kind:
			return member
	return null


static func _other(kind: Player.Kind) -> Player.Kind:
	return Player.Kind.EIS if kind == Player.Kind.FUNKE else Player.Kind.FUNKE
