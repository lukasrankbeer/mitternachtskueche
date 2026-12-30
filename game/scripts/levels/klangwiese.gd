extends Level
## Spielwiese der Klangwerkstatt: Alles steht frei herum, macht Geräusche und stellt sich von selbst wieder auf.

## So lange bleibt etwas Benutztes liegen.
const REST := 5.0
const PLACES := [
	[-8.5, "Links Wasser, rechts die heiße Platte: verdampfen, zischen, hineinfallen, retten.", "Links Wasser, rechts die heiße Platte: zufrieren, abkühlen, hineinfallen, retten."],
	[-16.0, "Links schmilzt die Butter. Rechts lässt du den Mais ploppen.", "Links machst du die Butter wieder fest. Rechts kannst du den Mais aufheben."],
	[-24.0, "Links Glas: erst erhitzen, dann kühlt Eiswürfel. Rechts Dose und Hebel, beide halten Greifen.", "Links Glas: Funke erhitzt, du kühlst. Rechts Dose und Hebel, beide halten Greifen."],
	[-33.0, "Kickt eine Erbse durchs Tor, weckt die Ente und ruft beide dicht beieinander.", "Kickt eine Erbse durchs Tor, weckt die Ente und ruft beide dicht beieinander."],
	[-46.0, "Hier tropft, brennt und rollt es. Lasst euch ruhig einmal treffen.", "Hier tropft, brennt und rollt es. Lasst euch ruhig einmal treffen."],
	[-59.0, "Wind! Ohne Eiswürfel davor wirst du weggeweht.", "Wind! Stell dich vor Funke, dann kommt Funke durch."],
	[-99.0, "Hier geht es tief hinunter. Dahinter wartet das Ziel.", "Hier geht es tief hinunter. Dahinter wartet das Ziel."],
]

var _used: Dictionary[Node, float] = {}


func _ready() -> void:
	super()
	help_after = 0.0
	Sfx.music("nacht", "zuckerdose")
	SoundBoard.open()


func tip(p: Player, _partner: Player, _power: String) -> String:
	for place: Array in PLACES:
		if p.position.z > place[0]:
			return place[1 + p.kind]
	return ""


func _rules(delta: float) -> void:
	for node in get_tree().get_nodes_in_group("things") + [%Dose, %Hebel]:
		if not _is_used(node):
			_used.erase(node)
			continue
		_used[node] = _used.get(node, 0.0) + delta
		if _used[node] >= REST and not _someone_near(node):
			_used.erase(node)
			node.reset()


func _is_used(node: Node) -> bool:
	if node is Heavy:
		return node.is_done()
	if node is Handle:
		return node.is_pulled
	var thing := node as Thing
	return thing.reaction.state == S.BROKEN or thing.kind == Reaction.Kind.BUTTER and thing.reaction.state == S.SOLID and thing.has_flowed()


## Nichts entsteht mitten in einer Figur.
func _someone_near(node: Node3D) -> bool:
	return session.players.any(func(p: Player) -> bool: return p.global_position.distance_to(node.global_position) < 4.0)


## Nach dem Ziel geht es vorn wieder los.
func _leave() -> void:
	for star: Star in stars:
		star.taken = false
		star.show()
	_star_count.show_count(0, stars.size(), false)
	go_to_checkpoint(0)
