class_name Hats
extends RefCounted
## Hüte als Belohnung für Sternenzucker. Der Partyhut lässt sich auch mit einer alten Tastenfolge holen.

enum Kind { NONE, COOK, PARTY, CROWN, EARS, TOPPER, HELMET }

const NAMES := ["keiner", "Kochmütze", "Partyhut", "Krone", "Katzenohren", "Zylinder", "Raumhelm"]
const PRICE := [0, 20, 40, 60]
## Diese gibt es für Goldknöpfe.
const BUTTONS := { Kind.EARS: 8, Kind.TOPPER: 24, Kind.HELMET: 56 }


static func has(kind: Kind) -> bool:
	if BUTTONS.has(kind):
		return Game.all_buttons() >= BUTTONS[kind]
	return maxi(Game.all_stars(), Settings.value("spiel", "rekord", 0)) >= PRICE[kind] or kind == Kind.PARTY and Settings.value("spiel", "party", false)


static func worn() -> Kind:
	var kind: int = clampi(Settings.value("spiel", "hut", 0), 0, Kind.size() - 1)
	return kind if has(kind) else Kind.NONE


static func wear(kind: Kind) -> void:
	Settings.store("spiel", "hut", kind)
	for p: Player in (Engine.get_main_loop() as SceneTree).get_nodes_in_group("players"):
		p.figure.dress()


## Der nächste freie Hut nach diesem.
static func next() -> Kind:
	var kind := worn()
	for i in Kind.size():
		kind = (kind + 1) % Kind.size() as Kind
		if has(kind):
			return kind
	return Kind.NONE


## Hut, den man mit genau so vielen Sternen gerade bekommen hat.
static func earned(stars: int) -> Kind:
	return maxi(PRICE.find(stars), 0) as Kind if stars > 0 else Kind.NONE


## Hut, den man mit genau so vielen Goldknöpfen gerade bekommen hat.
static func sewn(buttons: int) -> Kind:
	return BUTTONS.find_key(buttons) if buttons in BUTTONS.values() else Kind.NONE


static func build(kind: Kind) -> Node3D:
	var hat := Node3D.new()
	match kind:
		Kind.COOK:
			var linen := Stoff.paint(Color("b06f58"), "papier", 0.8, 1.2)
			Shapes.add(hat, Shapes.tube(0.2, 0.18, 0.2), linen, Vector3(0, 0.1, 0))
			Shapes.add(hat, Shapes.ball(0.17), linen, Vector3(0, 0.28, 0))
			for i in 5:
				Shapes.add(hat, Shapes.ball(0.13), linen, Vector3(cos(i * TAU / 5.0) * 0.15, 0.25, sin(i * TAU / 5.0) * 0.15))
		Kind.PARTY:
			Shapes.add(hat, Shapes.tube(0.0, 0.2, 0.46), Stoff.paint(Color("c23b2a"), "papier", 0.8, 0.9), Vector3(0, 0.23, 0))
			for i in 2:
				Shapes.add(hat, Shapes.ring(0.13 - i * 0.055, 0.165 - i * 0.055), Shapes.paint(Color("ffe08a")), Vector3(0, 0.12 + i * 0.13, 0)).scale.y = 0.6
			Shapes.add(hat, Shapes.ball(0.07), Shapes.paint(Color("ffe08a"), 0.5, 0.4), Vector3(0, 0.47, 0))
		Kind.CROWN:
			var gold := Stoff.paint(Color("ffc93c"), "metall", 0.8, 0.35, 0.8)
			gold.set_shader_parameter("glow", 0.25)
			Shapes.add(hat, Shapes.tube(0.21, 0.19, 0.12), gold, Vector3(0, 0.07, 0))
			for i in 6:
				var at := Vector3(cos(i * TAU / 6.0) * 0.18, 0.2, sin(i * TAU / 6.0) * 0.18)
				Shapes.add(hat, Shapes.tube(0.0, 0.075, 0.18), gold, at)
				Shapes.add(hat, Shapes.ball(0.035), Shapes.paint([Color("c23b2a"), Color("8fe3ff")][i % 2], 0.1, 0.5), at + Vector3.UP * 0.1)
		Kind.EARS:
			var fur := Stoff.fur(Color("a8623a"), 0.025, 0.0, 0.8, 4)
			for side: float in [-1.0, 1.0]:
				var ear := Shapes.add(hat, Shapes.tube(0.01, 0.13, 0.26), fur, Vector3(side * 0.17, 0.12, 0))
				ear.rotation.z = side * -0.28
				Shapes.add(ear, Shapes.tube(0.0, 0.08, 0.18), Shapes.paint(Color("e79ab0")), Vector3(0, -0.02, 0.07))
		Kind.TOPPER:
			var felt := Stoff.paint(Color("2c2630"), "leinen", 0.5)
			Shapes.add(hat, Shapes.tube(0.31, 0.31, 0.035), felt, Vector3(0, 0.03, 0))
			Shapes.add(hat, Shapes.tube(0.21, 0.18, 0.38), felt, Vector3(0, 0.22, 0))
			Shapes.add(hat, Shapes.tube(0.187, 0.187, 0.08), Shapes.paint(Color("c23b2a")), Vector3(0, 0.09, 0))
			var gold := Stoff.paint(Color("ffc22e"), "metall", 0.4, 0.35, 0.85)
			Shapes.add(hat, Shapes.tube(0.06, 0.06, 0.03), gold, Vector3(0, 0.1, 0.19)).rotation.x = PI / 2.0
		Kind.HELMET:
			# Sitzt um den Kopf herum, das Gesicht bleibt frei zu sehen.
			var steel := Stoff.paint(Color("d8e2e8"), "metall", 0.6, 0.4, 0.6)
			var dome := Shapes.add(hat, Shapes.ball(0.3), Shapes.paint(Color(0.8, 0.93, 1.0, 0.28), 0.03, 0.1), Vector3(0, 0.14, 0))
			dome.scale.y = 0.85
			Shapes.add(hat, Shapes.ring(0.26, 0.33), steel, Vector3(0, 0.04, 0))
			Shapes.add(hat, Shapes.tube(0.012, 0.012, 0.26), steel, Vector3(0.12, 0.46, 0))
			Shapes.add(hat, Shapes.ball(0.045), Shapes.paint(Color("ff5a3a"), 0.3, 2.2), Vector3(0.12, 0.6, 0))
			Shapes.add(hat, Shapes.ball(0.05), Shapes.paint(Color("ffd34a"), 0.4, 0.8), Vector3(0, 0.05, 0.32))
	return hat
