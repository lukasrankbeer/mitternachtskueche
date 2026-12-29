class_name Hats
extends RefCounted
## Hüte als Belohnung für Sternenzucker. Der Partyhut lässt sich auch mit einer alten Tastenfolge holen.

enum Kind { NONE, COOK, PARTY, CROWN }

const NAMES := ["keiner", "Kochmütze", "Partyhut", "Krone"]
const PRICE := [0, 20, 40, 60]


static func has(kind: Kind) -> bool:
	return maxi(Game.all_stars(), Settings.value("spiel", "rekord", 0)) >= PRICE[kind] or kind == Kind.PARTY and Settings.value("spiel", "party", false)


static func worn() -> Kind:
	var kind: int = clampi(Settings.value("spiel", "hut", 0), 0, Kind.CROWN)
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


static func build(kind: Kind) -> Node3D:
	var hat := Node3D.new()
	match kind:
		Kind.COOK:
			var linen := Stoff.paint(Color("8d8996"), "papier", 0.8, 1.2)
			Shapes.add(hat, Shapes.tube(0.2, 0.18, 0.2), linen, Vector3(0, 0.1, 0))
			Shapes.add(hat, Shapes.ball(0.17), linen, Vector3(0, 0.28, 0))
			for i in 5:
				Shapes.add(hat, Shapes.ball(0.13), linen, Vector3(cos(i * TAU / 5.0) * 0.15, 0.25, sin(i * TAU / 5.0) * 0.15))
		Kind.PARTY:
			Shapes.add(hat, Shapes.tube(0.0, 0.2, 0.46), Stoff.paint(Color("c9506b"), "papier", 0.8, 0.9), Vector3(0, 0.23, 0))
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
				Shapes.add(hat, Shapes.ball(0.035), Shapes.paint([Color("c9506b"), Color("8fe3ff")][i % 2], 0.1, 0.5), at + Vector3.UP * 0.1)
	return hat
