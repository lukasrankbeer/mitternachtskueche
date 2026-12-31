class_name Efx
extends Node3D
## Zeichnet die Effekte aus efx_recipes.gd (gebaut mit tools_src/effekte.py).
## Je Schicht ein festes Netz, das sich alle teilen. Alles Bewegte rechnet der Shader aus der Zeit.
## Vorher lief hier das Effekseer-Modul. Es verlor jedes Bild Speicher, bis das Spiel abstürzte.

const MIX := preload("res://scripts/look/effekt_mischen.gdshader")
const GLOW := preload("res://scripts/look/effekt_leuchten.gdshader")
const PICTURE := "res://effects/Texture/%s.png"
const FOREVER := 1e9
## Dauerhafte Effekte brennen als "burst" so viele Sekunden.
const LIFE := 4.0
## Wer so schnell weitermacht, setzt den laufenden Effekt fort, statt neu zu beginnen.
const RESUME := 0.3
const RING_PARTS := 40
## Mehr einmalige Effekte gleichzeitig sieht niemand auseinander, sie kosten nur.
const MOST := 48

static var _paints: Dictionary[String, Array] = {}
static var _meshes: Dictionary[int, ArrayMesh] = {}
## Uhr aller Effekte in Sekunden. Steht, wenn das Spiel angehalten ist.
static var _clock := 0.0
static var _ticked := -1
static var _bursts := 0

var title := ""
var _begin := 0.0
var _until := -FOREVER
## So lange lebt das letzte Teilchen nach dem Ende noch.
var _rest := 0.0
## Dauer eines einmaligen Effekts, 0: läuft von selbst weiter.
var _length := 0.0
var _counted := false


## Alles vorab anlegen, damit der erste Treffer nicht ruckelt.
static func warm_up() -> void:
	for name: String in EfxRecipes.ALL:
		_layers(name)


static func titles() -> Array:
	return EfxRecipes.ALL.keys()


static func make(parent: Node, name: String, at := Vector3.ZERO, size := 1.0) -> Efx:
	var effect := Efx.new()
	effect.title = name
	effect.position = at
	effect.scale = Vector3.ONE * size
	effect.visible = false
	effect.set_process(false)
	var layers := _layers(name)
	for i in layers.size():
		var layer: Dictionary = layers[i]
		var sheet := MeshInstance3D.new()
		sheet.mesh = layer.mesh
		sheet.material_override = layer.paint
		sheet.custom_aabb = layer.box
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sheet.sorting_offset = i * 0.01
		effect._rest = maxf(effect._rest, layer.rest)
		effect._length = FOREVER if layer.endless else maxf(effect._length, layer.length)
		effect.add_child(sheet)
	parent.add_child(effect)
	return effect


## Läuft, bis der Elternknoten verschwindet.
static func steady(parent: Node, name: String, at := Vector3.ZERO, size := 1.0) -> Efx:
	var effect := make(parent, name, at, size)
	effect.play()
	return effect


## Einmal abspielen, der Ort gilt in der Welt. Räumt sich selbst weg.
static func burst(from: Node, name: String, at: Vector3, size := 1.0, wait := 0.0) -> void:
	if from == null or not from.is_inside_tree() or _bursts >= MOST:
		return
	var effect := make(from, name, at, size)
	effect._counted = true
	_bursts += 1
	effect.top_level = true
	effect.global_position = at
	effect.scale = Vector3.ONE * size
	effect.play(wait)
	var time := effect.create_tween()
	time.tween_interval(wait + minf(effect._length, LIFE))
	time.tween_callback(effect.queue_free)


## Verteilt einen Effekt über eine Fläche. Er läuft vom Auslöser aus wie eine Welle darüber.
static func sweep(from: Node, name: String, middle: Vector3, area: Vector2, origin: Vector3, seconds := 0.5) -> void:
	var spots := grid(area)
	var size := clampf(maxf(area.x, area.y) / 4.0, 0.45, 1.0) if spots.size() == 1 else 1.0
	for spot in spots:
		var at := middle + spot
		burst(from, name, at, size, seconds * at.distance_to(origin) / maxf(area.length(), 1.0))


## Mittelpunkte von Feldern, die etwa vier Meter breit sind.
static func grid(area: Vector2) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	var across := maxi(roundi(area.x / 4.4), 1)
	var along := maxi(roundi(area.y / 4.4), 1)
	for i in across:
		for j in along:
			spots.append(Vector3(((i + 0.5) / across - 0.5) * area.x, 0, ((j + 0.5) / along - 0.5) * area.y))
	return spots


func play(wait := 0.0) -> void:
	if not (_until < FOREVER and _clock - _until < RESUME and _length >= FOREVER):
		_begin = _clock + wait
		_tell(&"seed", randf())
	_until = FOREVER
	_tell(&"begin", _begin)
	_tell(&"until", _until)
	visible = true
	set_process(true)


## Es kommt nichts Neues mehr, was da ist, klingt aus.
func stop_root() -> void:
	if _until >= FOREVER:
		_until = _clock
		_tell(&"until", _until)


## Sofort weg.
func stop() -> void:
	_until = -FOREVER
	visible = false
	set_process(false)


func is_playing() -> bool:
	return _until >= FOREVER


func _process(delta: float) -> void:
	if _ticked != Engine.get_process_frames():
		_ticked = Engine.get_process_frames()
		_clock += delta
		RenderingServer.global_shader_parameter_set(&"effekt_zeit", _clock)
	if _clock > minf(_until + _rest, _begin + _length):
		_until = -FOREVER
		visible = false
		set_process(false)


func _exit_tree() -> void:
	if _counted:
		_counted = false
		_bursts -= 1


func _tell(what: StringName, value: float) -> void:
	for sheet: MeshInstance3D in get_children():
		sheet.set_instance_shader_parameter(what, value)


static func _layers(name: String) -> Array:
	if not _paints.has(name):
		_paints[name] = EfxRecipes.ALL[name].map(_build_layer)
	return _paints[name]


static func _build_layer(r: Dictionary) -> Dictionary:
	var endless: bool = r.zahl == 0
	var many: int = ceili(r.leben[1] / r.jede) + 1 if endless else r.zahl
	var paint := ShaderMaterial.new()
	paint.shader = GLOW if r.leuchtet else MIX
	var low := func(v: Array) -> Vector3: return Vector3(v[0][0], v[1][0], v[2][0])
	var high := func(v: Array) -> Vector3: return Vector3(v[0][1], v[1][1], v[2][1])
	var pair := func(v: Array) -> Vector2: return Vector2(v[0], v[1])
	var tone := func(v: Array) -> Color: return Color8(v[0], v[1], v[2], v[3])
	var pull := Vector3(r.zug[0], r.zug[1], r.zug[2])
	var is_ring: bool = not r.ring.is_empty()
	var values := {"picture": load(PICTURE % r.bild), "every": r.jede, "wait": r.warte, "cycle": many * r.jede if endless else 0.0, "life": pair.call(r.leben),
		"place_min": low.call(r.ort), "place_max": high.call(r.ort), "speed_min": low.call(r.weg), "speed_max": high.call(r.weg), "pull": pull,
		"size_from": pair.call(r.von), "size_to": pair.call(r.bis), "form": pair.call(r.form), "color_from": tone.call(r.farbe), "color_to": tone.call(r.ende),
		"angle": pair.call(r.dreh), "spin": pair.call(r.wirbel), "fade": pair.call(r.blende), "pose": r.lage, "frames": r.folge, "is_ring": is_ring}
	if is_ring:
		values["ring"] = Vector4(r.ring[0], r.ring[1], r.ring[2], r.ring[3])
	for key: String in values:
		paint.set_shader_parameter(key, values[key])
	# Der Kasten umfasst alle möglichen Wege.
	var box := AABB(low.call(r.ort), Vector3.ZERO)
	for step in 9:
		var t: float = r.leben[1] * step / 8.0
		var fall := pull * 0.5 * t * t
		box = box.expand(low.call(r.ort) + low.call(r.weg) * t + fall).expand(high.call(r.ort) + high.call(r.weg) * t + fall)
	var wide: float = maxf(r.ring[0], r.ring[1]) if is_ring else maxf(r.von[1], r.bis[1]) * maxf(r.form[0], r.form[1]) * 0.75
	return {"paint": paint, "mesh": _ring() if is_ring else _quads(many), "box": box.grow(wide), "endless": endless,
		"rest": r.leben[1] / 60.0 + 0.1, "length": (r.warte + (many - 1) * r.jede + r.leben[1]) / 60.0 + 0.1}


## So viele Vierecke an derselben Stelle. Jede Ecke kennt die Nummer ihres Teilchens.
static func _quads(many: int) -> ArrayMesh:
	if not _meshes.has(many):
		var points := PackedVector3Array()
		var places := PackedVector2Array()
		var numbers := PackedVector2Array()
		var order := PackedInt32Array()
		for i in many:
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
				points.append(Vector3(corner.x - 0.5, 0.5 - corner.y, 0))
				places.append(corner)
				numbers.append(Vector2(i, 0))
			for j: int in [0, 1, 2, 2, 1, 3]:
				order.append(i * 4 + j)
		_meshes[many] = _mesh(points, places, numbers, order)
	return _meshes[many]


## z sagt, ob ein Punkt außen (0) oder innen (1) liegt.
static func _ring() -> ArrayMesh:
	if not _meshes.has(0):
		var points := PackedVector3Array()
		var places := PackedVector2Array()
		var numbers := PackedVector2Array()
		var order := PackedInt32Array()
		for i in RING_PARTS + 1:
			var way := Vector2.from_angle(TAU * i / RING_PARTS)
			for inner in 2:
				points.append(Vector3(way.x, way.y, inner))
				places.append(Vector2(float(i) / RING_PARTS, inner))
				numbers.append(Vector2.ZERO)
			if i < RING_PARTS:
				for j: int in [0, 1, 2, 2, 1, 3]:
					order.append(i * 2 + j)
		_meshes[0] = _mesh(points, places, numbers, order)
	return _meshes[0]


static func _mesh(points: PackedVector3Array, places: PackedVector2Array, numbers: PackedVector2Array, order: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = places
	arrays[Mesh.ARRAY_TEX_UV2] = numbers
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
