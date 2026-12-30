@tool
class_name Thing
extends Node3D
## Ein Ding im Raum, das auf Kräfte reagiert.
## Der Ursprung liegt in der Mitte der Oberfläche, bei Butter unter der Mitte des Blocks.

const STEAM_HEIGHT := 3.0
const REACH_HEIGHT := 1.3
const SURFACE := preload("res://scripts/look/thing.gdshader")
const RIM := preload("res://scripts/look/rahmen.gdshader")
## So weit reicht das Leuchten über den Rand hinaus.
const RIM_GLOW := 0.45
const LOOKS := { Reaction.State.WATER: 1, Reaction.State.ICE: 2, Reaction.State.HOT: 3, Reaction.State.COOLED: 4,
	Reaction.State.SOLID: 5, Reaction.State.GLASS: 7, Reaction.State.WARM: 7, Reaction.State.CHILLED: 7, Reaction.State.MELTED: 8 }
## So lange frisst sich der neue Zustand sichtbar über den alten.
const CHANGE_TIME := 0.7
const CHEESE := Color("f0a83a")
const SEE_THROUGH := {
	Reaction.State.WATER: 0.88, Reaction.State.ICE: 0.88,
	Reaction.State.GLASS: 0.42, Reaction.State.WARM: 0.6, Reaction.State.CHILLED: 0.5,
}
## Was auf der Fläche dauernd in Bewegung ist, solange sie ihren Anfangszustand hat.
const SIMMER := { Reaction.Kind.WATER: "sprudel", Reaction.Kind.PLATE: "glut" }
## So nah muss jemand sein, damit es sprudelt und glüht.
const SIMMER_RANGE := 26.0
const GONE := [Reaction.State.STEAM, Reaction.State.POPPED, Reaction.State.BROKEN]
const COLORS := {
	Reaction.State.WATER: Color("3f9fd8"), Reaction.State.ICE: Color("8fe3ff"),
	Reaction.State.STEAM: Color("b4c1c8"), Reaction.State.SOLID: Color("ffcf45"),
	Reaction.State.MELTED: Color("d9a92e"), Reaction.State.HOT: Color("ff7a1f"),
	Reaction.State.COOLED: Color("582e25"),
	Reaction.State.RAW: Color("ffcf45"), Reaction.State.POPPED: Color("f7efe6"),
	Reaction.State.GLASS: Color("c3dbea"), Reaction.State.WARM: Color("ff9a5a"),
	Reaction.State.CHILLED: Color("8fe3ff"), Reaction.State.BROKEN: Color("9fb4d8"),
}

@export var kind := Reaction.Kind.WATER:
	set(value):
		kind = value
		_setup()
@export var size := Vector3(4, 0.4, 4):
	set(value):
		size = value
		_setup()
## Nur Butter: die Lücke, in die sie fließt. Die Mitte ihrer Oberseite, vom Ursprung aus.
@export var flow_offset := Vector3.ZERO
@export var flow_size := Vector3.ZERO
## Nur Butter: Käse sieht anders aus, verhält sich aber gleich.
@export var cheese := false
## Nur Butter: Sekunden, bis die fertige Brücke wieder schmilzt. 0: bleibt fest.
@export var remelt_time := 0.0
## So lange hält Eis oder eine abgekühlte Platte. 0: wie üblich.
@export var hold_time := 0.0
## Nur Wasser: andere Farbe, zum Beispiel Milch.
@export var tint := Color.TRANSPARENT

var reaction: Reaction
## Wie weit eine Kraft schon auf dieses Ding wirkt, 0 bis 1.
var charge := 0.0
## Hat das nahende Ende schon geknackt?
var warned := false
var _flowed := false
var _highlighters := 0
var _body: StaticBody3D
var _shape: CollisionShape3D
var _mesh: MeshInstance3D
var _material: ShaderMaterial
var _rim: Node3D
var _edges: Node3D
var _steam: Node3D
var _melt: Node3D
var _simmer: Array[Node3D] = []
var _simmering := false
var _change := 1.0
var _shown := {}
var _float := Feder.new(1.5, 0.3)
var _rest_y := 0.0


func _init() -> void:
	reaction = Reaction.new(kind)


func _ready() -> void:
	add_to_group("things")
	_body = StaticBody3D.new()
	_shape = CollisionShape3D.new()
	_shape.shape = BoxShape3D.new()
	_mesh = MeshInstance3D.new()
	_material = ShaderMaterial.new()
	_material.shader = SURFACE
	for title: String in ["wellen", "eis"]:
		_material.set_shader_parameter(title, Stoff.ton(title))
		_material.set_shader_parameter(title + "_n", Stoff.relief(title))
	var cloth := "kaese" if cheese else "butter"
	_material.set_shader_parameter("stoff", Stoff.ton(cloth))
	_material.set_shader_parameter("stoff_n", Stoff.relief(cloth))
	_material.set_shader_parameter("rauschen", Stoff.mask("rauschen"))
	_mesh.material_override = _material
	_rim = Node3D.new()
	_rim.visible = false
	add_child(_rim)
	if not Engine.is_editor_hint():
		if kind == Reaction.Kind.WATER:
			_steam = Efx.make(self, "dampf")
			if _steam != null:
				_steam.scale = Vector3(size.x / 6.0, 1.0, size.z / 3.0)
		elif kind == Reaction.Kind.BUTTER:
			_melt = Efx.make(self, "schmelzen")
		if kind in SIMMER:
			for spot in Efx.grid(Vector2(size.x, size.z)):
				var emitter := Efx.make(self, SIMMER[kind], spot, minf(size.z / 3.6, 1.0))
				if emitter != null:
					_simmer.append(emitter)
	_body.add_child(_shape)
	add_child(_body)
	add_child(_mesh)
	_setup()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	reaction.tick(delta)
	if reaction.state == Reaction.State.ICE:
		_dip(delta)
	if reaction.state == Reaction.State.STEAM and reaction.warning() and _steam != null:
		_steam.call("stop_root")
	var blink := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.02)
	_material.set_shader_parameter("cracks", blink if reaction.warning() else 0.0)
	if reaction.warning() != warned:
		warned = not warned
		if warned:
			_warn_feet()
	if _change < 1.0:
		_change = minf(_change + delta / CHANGE_TIME, 1.0)
		_material.set_shader_parameter("change", _change)


## Wer darauf steht, hört und spürt, dass der Boden gleich nachgibt. Die Risse verdeckt die Figur selbst.
func _warn_feet() -> void:
	var title: String = { Reaction.State.ICE: "knacken", Reaction.State.SOLID: "schmelzen", Reaction.State.COOLED: "zischen" }.get(reaction.state, "")
	if title == "":
		return
	var heard := false
	for p: Player in get_tree().get_nodes_in_group("players"):
		if touches(p.global_position):
			heard = true
			if p.input != null:
				p.input.rumble(0.25, 0.2)
	if heard:
		Sfx.play(title, -9.0)


## Eis schwimmt: Unter Gewicht taucht es ein und kleine Schollen kippen zu der Seite, auf der jemand steht.
func _dip(delta: float) -> void:
	var load := Vector3.ZERO
	for p: Player in get_tree().get_nodes_in_group("players"):
		if p.is_on_floor() and touches(p.global_position):
			var way := p.global_position - global_position
			var heft := Player.WEIGHT[p.kind]
			load += Vector3(way.x / size.x, -1.0, way.z / size.z) * heft
	var small := clampf(14.0 / (size.x * size.z), 0.06, 1.0)
	var now := _float.follow(Vector3(load.x * 0.16, load.y * 0.035, load.z * 0.16) * small, delta)
	_mesh.position.y = _rest_y + now.y + sin(Time.get_ticks_msec() * 0.0016 + position.x + position.z) * 0.012 * small
	_mesh.rotation = Vector3(now.z, 0, -now.x)


func _process(_delta: float) -> void:
	if _simmer.is_empty():
		return
	var on: bool = reaction.state == Reaction.START[kind] and get_tree().get_nodes_in_group("players").any(
		func(p: Player) -> bool: return p.global_position.distance_to(global_position) < SIMMER_RANGE)
	if on != _simmering:
		_simmering = on
		for emitter in _simmer:
			emitter.call("play" if on else "stop_root")


func reset() -> void:
	_flowed = false
	reaction.reset()


func hurts(player_kind: Player.Kind) -> bool:
	return (reaction.state in [Reaction.State.WATER, Reaction.State.STEAM] and player_kind == Player.Kind.FUNKE) \
		or (reaction.state == Reaction.State.HOT and player_kind == Player.Kind.EIS)


## Liegt der Punkt über der Grundfläche des Dings, ungefähr auf seiner Höhe?
func covers(point: Vector3) -> bool:
	var local := _local(point)
	var top := _area().y if _stands() else 0.0
	return _in_footprint(local) and local.y <= top + REACH_HEIGHT and local.y >= top - _area().y - REACH_HEIGHT


## Berühren Füße an diesem Punkt das Ding?
func touches(feet: Vector3) -> bool:
	var local := _local(feet)
	return _in_footprint(local) and local.y >= -0.6 and local.y <= 0.15


## Dampf trägt nur Eiswürfel. Funke wird darin nass.
func lifts(feet: Vector3, player_kind: Player.Kind) -> bool:
	var local := _local(feet)
	return player_kind == Player.Kind.EIS and reaction.state == Reaction.State.STEAM and _in_footprint(local) \
		and local.y >= -0.6 and local.y <= STEAM_HEIGHT + 0.5


## Liegt hier jemand, der Hilfe braucht?
func has_victim() -> bool:
	return get_tree().get_nodes_in_group("players").any(
		func(p: Player) -> bool: return p.danger.helpless and touches(p.global_position))


## Butter: liegt sie schon in der Lücke?
func has_flowed() -> bool:
	return _flowed


func steam_top() -> float:
	return global_position.y + STEAM_HEIGHT + 0.1


## Nächster Punkt am Rand der Grundfläche, ein Stück innerhalb.
func edge_near(point: Vector3, inset := 0.4) -> Vector3:
	var local := _local(point)
	var half := Vector2(_area().x, _area().z) / 2.0 - Vector2(inset, inset)
	local.x = clampf(local.x, -half.x, half.x)
	local.z = clampf(local.z, -half.y, half.y)
	if half.x - absf(local.x) < half.y - absf(local.z):
		local.x = half.x if local.x >= 0.0 else -half.x
	else:
		local.z = half.y if local.z >= 0.0 else -half.y
	return global_position + _center() + local


## Waagerechter Abstand bis zum Rand der Fläche.
func gap_to(point: Vector3) -> float:
	var local := _local(point)
	return Vector2(maxf(absf(local.x) - _area().x / 2.0, 0.0), maxf(absf(local.z) - _area().z / 2.0, 0.0)).length()


func set_highlight(on: bool) -> void:
	_highlighters += 1 if on else -1
	_rim.visible = highlighted()


## Füllt den Zielrahmen, solange jemand die Kraft hält.
func show_charge(by: Player.Kind, how_far: float) -> void:
	if is_equal_approx(charge, how_far) or _rim.get_child_count() == 0:
		return
	charge = how_far
	var paint: ShaderMaterial = (_rim.get_child(0) as MeshInstance3D).material_override
	paint.set_shader_parameter("charge", charge)
	paint.set_shader_parameter("charge_color", Palette.HEAT if by == Player.Kind.FUNKE else Palette.COLD)


func highlighted() -> bool:
	return _highlighters > 0


func _setup() -> void:
	reaction = Reaction.new(kind)
	reaction.remelt_time = remelt_time
	reaction.hold_time = hold_time
	reaction.changed.connect(_on_changed)
	if _body != null:
		_refresh()


func _on_changed(state: Reaction.State) -> void:
	if state == Reaction.State.MELTED:
		_flowed = true
		if _melt != null:
			_melt.call("play")
	_sound(state)
	_show_change(state)
	if _steam != null:
		_steam.call("play" if state == Reaction.State.STEAM else "stop_root")
	_refresh()


func _sound(state: Reaction.State) -> void:
	var title: String = {
		Reaction.State.ICE: "frieren", Reaction.State.STEAM: "dampf", Reaction.State.MELTED: "schmelzen",
		Reaction.State.SOLID: "fest", Reaction.State.COOLED: "zischen", Reaction.State.POPPED: "plopp",
		Reaction.State.WARM: "knacken", Reaction.State.CHILLED: "knacken", Reaction.State.BROKEN: "glas",
	}.get(state, "")
	if title != "" and is_inside_tree() and reaction.touched:
		Sfx.play(title)


## Vom Auslöser aus läuft der Wechsel über die Fläche, dazu Splitter, Funken oder Spritzer.
func _show_change(state: Reaction.State) -> void:
	if not is_inside_tree() or not reaction.touched:
		_change = 1.0
		_material.set_shader_parameter("change", 1.0)
		return
	var cold := state in [Reaction.State.ICE, Reaction.State.SOLID, Reaction.State.CHILLED]
	var by := global_position + _center()
	for p: Player in get_tree().get_nodes_in_group("players"):
		if (p.kind == Player.Kind.EIS) == cold and p.global_position.distance_to(by) < _area().length():
			by = p.global_position
	_material.set_shader_parameter("origin", by)
	_change = 0.0 if state not in GONE and kind != Reaction.Kind.CORN else 1.0
	_material.set_shader_parameter("change", _change)
	var area := _area()
	var on_top := global_position + _center() + Vector3.UP * (area.y if _stands() else 0.1)
	var flat := Vector2(area.x, area.z)
	match state:
		Reaction.State.ICE, Reaction.State.CHILLED, Reaction.State.SOLID:
			Efx.sweep(self, "gefrieren", on_top, flat, by)
		Reaction.State.COOLED, Reaction.State.WATER:
			Efx.sweep(self, "verpuffen", on_top, flat, by)
		Reaction.State.HOT, Reaction.State.WARM:
			Efx.sweep(self, "entflammen", on_top, flat, by)
		Reaction.State.BROKEN:
			SharedCamera.shake(self, 0.5)
			Efx.sweep(self, "glasbruch", global_position + _center(), Vector2(area.x, 1.0), by, 0.15)
		Reaction.State.POPPED:
			SharedCamera.shake(self, 0.45)
			Efx.burst(self, "plopp", on_top)


func _refresh() -> void:
	if _body == null:
		return
	var state := reaction.state
	var area := _area()
	var top := _center() + (Vector3.UP * area.y if _stands() else Vector3.ZERO)
	var solid := state in [Reaction.State.ICE, Reaction.State.SOLID, Reaction.State.HOT, Reaction.State.COOLED,
		Reaction.State.GLASS, Reaction.State.WARM, Reaction.State.CHILLED]
	(_shape.shape as BoxShape3D).size = area
	_body.position = top + Vector3.DOWN * area.y / 2.0
	_shape.disabled = not solid
	if solid:
		_raise_players(top.y)

	var drawn := area
	var drawn_top := top
	if state == Reaction.State.WATER:
		drawn_top.y -= 0.06
	elif state == Reaction.State.MELTED:
		drawn_top.y -= 0.2
	_mesh.mesh = Shapes.round_box(drawn, 0.2 if _stands() and kind != Reaction.Kind.GLASS else 0.03)
	_mesh.position = drawn_top + Vector3.DOWN * drawn.y / 2.0
	_rest_y = _mesh.position.y
	_mesh.rotation = Vector3.ZERO
	_mesh.visible = state not in GONE
	var is_cheese := cheese and kind == Reaction.Kind.BUTTER
	_material.set_shader_parameter("size", drawn)
	var tinted := tint.a > 0.0 and state == Reaction.State.WATER
	var next := {"color": CHEESE if is_cheese else tint if tinted else COLORS[state], "look": LOOKS.get(state, 0), "alpha": SEE_THROUGH.get(state, 1.0)}
	for part: String in next:
		_material.set_shader_parameter("old_" + part, _shown.get(part, next[part]))
		_material.set_shader_parameter(part, next[part])
	_shown = next
	_build_rim(area, top)
	if kind == Reaction.Kind.GLASS:
		_build_edges(COLORS[state], state != Reaction.State.BROKEN)


## Wer im Wasser steht, wenn es gefriert, steht danach auf dem Eis.
func _raise_players(top: float) -> void:
	if not is_inside_tree():
		return
	for p: Player in get_tree().get_nodes_in_group("players"):
		var local := _local(p.global_position)
		var feet := p.global_position.y - global_position.y
		if _in_footprint(local) and feet > top - maxf(1.0, _area().y) - 0.1 and feet < top:
			p.place(Vector3(p.global_position.x, global_position.y + top + 0.02, p.global_position.z))


## Leuchtender Rahmen um das Ding, das gerade getroffen würde. Ein Licht läuft darin herum.
func _build_rim(area: Vector3, top: Vector3) -> void:
	for old in _rim.get_children():
		old.free()
	charge = 0.0
	var sheet := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(area.x, area.z) + Vector2.ONE * RIM_GLOW * 2.0
	sheet.mesh = plane
	var paint := ShaderMaterial.new()
	paint.shader = RIM
	paint.set_shader_parameter("size", plane.size)
	paint.set_shader_parameter("margin", RIM_GLOW)
	sheet.material_override = paint
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.position = top + Vector3.UP * 0.04
	_rim.add_child(sheet)


## Helle Kanten, sonst sieht man Glas im Dunkeln nicht.
func _build_edges(color: Color, shown: bool) -> void:
	if _edges != null:
		_edges.free()
	_edges = Node3D.new()
	_edges.visible = shown
	add_child(_edges)
	var paint := Shapes.paint(color.lightened(0.35), 0.2, 0.35)
	for a: float in [-0.5, 0.5]:
		for b: float in [-0.5, 0.5]:
			Shapes.add(_edges, Shapes.box(Vector3(size.x, 0.07, 0.07)), paint, Vector3(0, (a + 0.5) * size.y, b * size.z))
			Shapes.add(_edges, Shapes.box(Vector3(0.07, size.y, 0.07)), paint, Vector3(a * size.x, size.y / 2.0, b * size.z))
			Shapes.add(_edges, Shapes.box(Vector3(0.07, 0.07, size.z)), paint, Vector3(a * size.x, (b + 0.5) * size.y, 0))


## Steht auf dem Boden, statt in ihm zu liegen.
func _stands() -> bool:
	return kind in [Reaction.Kind.BUTTER, Reaction.Kind.CORN, Reaction.Kind.GLASS] and not _flowed


func _area() -> Vector3:
	return flow_size if _flowed else size


func _center() -> Vector3:
	return flow_offset if _flowed else Vector3.ZERO


func _local(point: Vector3) -> Vector3:
	return point - global_position - _center()


func _in_footprint(local: Vector3) -> bool:
	return absf(local.x) <= _area().x / 2.0 and absf(local.z) <= _area().z / 2.0
