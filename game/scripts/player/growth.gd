class_name Growth
extends RefCounted
## Beide wachsen gemeinsam. Sternenstaub gibt es für Sterne, Rätsel, Enten und geschaffte Abschnitte, jedes nur einmal.

const TOP := 6
## So viel Sternenstaub braucht jede Stufe.
const NEEDED := [0, 120, 320, 560, 850, 1400]
const STAR := 10
const RIDDLE := 30
const DUCK := 20
const LOCK := 10
const CHEST := 20
const BUTTON := 5
const LEVEL := 40

const NAMES := {
	Player.Kind.FUNKE: ["Fünkchen", "Flämmchen", "Glutkind", "Feuerkopf", "Lohe", "Sonnenfunke"],
	Player.Kind.EIS: ["Eiswürfel", "Frostling", "Reifkind", "Zapfenritter", "Gletscherherz", "Polarstern"],
}
## Was jede Stufe bringt, für Funke und für Eiswürfel.
const GIFTS := [
	["", ""],
	["Langer Arm: Deine Hitze reicht weiter und wirkt schneller.", "Langer Arm: Deine Kälte reicht weiter und wirkt schneller."],
	["Glutschild: Fängt alle 10 Sekunden einen Treffer ab.", "Frostpanzer: Fängt alle 10 Sekunden einen Treffer ab."],
	["Tiefer Atem: Abgekühltes warnt euch viel früher.", "Klares Eis: Die Risse warnen euch viel früher."],
	["Hitzewelle: Deine Kraft springt auf alles Gleiche in der Nähe über.", "Kältewelle: Deine Kraft springt auf alles Gleiche in der Nähe über."],
	["Sternenbund: Nah bei Eiswürfel wirkt deine Kraft sofort.", "Sternenbund: Nah bei Funke wirkt deine Kraft sofort."],
]

const SHIELD_TIME := 10.0
const WAVE := 5.0
const BOND := 3.5

## Für Tests: feste Stufe. 0: aus dem Spielstand.
static var forced := 0
static var _level := 1
static var _version := -1


static func points() -> int:
	var sum := Game.all_stars() * STAR
	for key: String in Settings.keys("wachstum"):
		sum += int(Settings.value("wachstum", key, 0))
	return sum


static func level() -> int:
	if forced > 0:
		return forced
	if _version != Settings.version or Settings._file == null:
		_level = level_for(points())
		_version = Settings.version
	return _level


static func level_for(dust: int) -> int:
	var found := 1
	for i in NEEDED.size():
		if dust >= NEEDED[i]:
			found = i + 1
	return found


## Wie weit es bis zur nächsten Stufe ist, 0 bis 1.
static func progress() -> float:
	var now := level()
	if now >= TOP:
		return 1.0
	return clampf(inverse_lerp(NEEDED[now - 1], NEEDED[now], points()), 0.0, 1.0)


## Zählt jede Leistung nur einmal.
static func earn(what: String, dust: int) -> void:
	if Settings.value("wachstum", what, 0) == 0:
		Settings.store("wachstum", what, dust)


static func title(kind: Player.Kind) -> String:
	return NAMES[kind][level() - 1]


static func reach() -> float:
	return 2.2 if level() >= 2 else 1.5


static func hold_time(together: bool) -> float:
	return 0.12 if level() >= 6 and together else 0.22 if level() >= 2 else 0.3


static func rescue_time() -> float:
	return 0.9 if level() >= 2 else 1.5


static func has_shield() -> bool:
	return level() >= 3


## So lange vor dem Ende warnen Eis und abgekühlte Platten. Länger halten sie nie, sonst würden spätere Abschnitte leichter als frühe.
static func warn_time() -> float:
	return 3.5 if level() >= 4 else Reaction.WARNING_TIME


static func has_wave() -> bool:
	return level() >= 5


## Alle Fähigkeiten beider Figuren, für das Pausenmenü.
static func summary() -> String:
	var lines := "Stufe %d:  %s und %s" % [level(), title(Player.Kind.FUNKE), title(Player.Kind.EIS)]
	for i in range(1, level()):
		lines += "\n" + GIFTS[i][0].get_slice(":", 0) + "  ·  " + GIFTS[i][1].get_slice(":", 0)
	return lines
