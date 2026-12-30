class_name CatWatch
extends Riddle
## Katzenwache: Wen sie ansieht, der darf sich nicht rühren. Sie schaut zu dem, der ruft.

const LOOK_TIME := 3.6
const GRACE := 0.3
const TURN_GRACE := 0.7
const STILL := 0.7
const LOOK := Color("ffd35a")
const SOON := Color("a8dcff")
const CAUGHT := Color("ff3a1a")

var watched: Player
var _left := 0.0
var _moving: Dictionary[Player, float] = {}
var _cat: Cat
var _spots: Array[SpotLight3D] = []
## Ring am Boden unter jedem, den sie sieht. Das Licht allein geht auf dem Holz unter.
var _rings: Array[MeshInstance3D] = []


func goal() -> Array:
	return ["Die Katze hat euch im Blick. Wer sich bewegt, fliegt zurück an den Anfang.", "Die Katze hat euch im Blick. Wer sich bewegt, fliegt zurück an den Anfang."]


func hints() -> Array:
	return [
		["Die Katze kann nur an einen Ort zugleich schauen. Was macht Katzen neugierig?", "Die Katze kann nur an einen Ort zugleich schauen. Was macht Katzen neugierig?"],
		["Geräusche! Drück einmal {ruf} und beobachte, wohin sie schaut.", "Geräusche! Drück einmal {ruf} und beobachte, wohin sie schaut."],
		["Ruf mit {ruf} und bleib still stehen. Solange läuft Eiswürfel. Danach tauscht ihr.", "Ruf mit {ruf} und bleib still stehen. Solange läuft Funke. Danach tauscht ihr."],
	]


func _sights() -> Array[Vector3]:
	return [Vector3(-6.2, 4.0, -1.4), Vector3(5.0, 0, -1.4)]


func _has_door() -> bool:
	return false


func _build() -> void:
	add_to_group("ears")
	_cat = Cat.new()
	_cat.guard = true
	_cat.position = Vector3(-4.9, 0, -1.4)
	_cat.scale = Vector3.ONE * 1.5
	_cat.rotation.y = 0.35
	add_child(_cat)
	for z: float in [0.0, length]:
		var line := Shapes.add(self, Shapes.box(Vector3(13.4, 0.02, 0.22)), Shapes.paint(Color("ffd35a"), 0.5, 0.5), Vector3(0, 0.02, z))
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 2:
		var spot := SpotLight3D.new()
		spot.light_color = LOOK
		spot.light_energy = 14.0
		spot.spot_range = 30.0
		spot.spot_angle = 5.5
		spot.position = _cat.position + Vector3(0.2, 3.4, 0.9)
		spot.visible = false
		add_child(spot)
		_spots.append(spot)
		var ring := Shapes.add(self, Shapes.ring(0.78, 0.92), Shapes.paint(LOOK, 0.4, 1.6), Vector3.ZERO)
		ring.scale.y = 0.15
		ring.visible = false
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rings.append(ring)


func _restart() -> void:
	watched = null
	_left = 0.0
	_moving.clear()


## Wer im Raum oder dicht dahinter ruft, zieht ihren Blick auf sich.
func hear(p: Player) -> void:
	var z := p.global_position.z - global_position.z
	if solved or z < -6.0 or z > length + 3.0 or absf(p.global_position.x - global_position.x) > REACH:
		return
	if watched != p:
		_moving[p] = -TURN_GRACE
		Sfx.play("miau", -8.0)
	watched = p
	_left = LOOK_TIME
	_cat.target = p


func is_seen(p: Player) -> bool:
	return watched == null or watched == p


func _work(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 and watched != null:
		watched = null
		for p: Player in _players():
			_moving[p] = -TURN_GRACE
	var inside := _players().filter(_is_in_sight)
	if watched == null and not inside.is_empty():
		_cat.target = inside[int(Time.get_ticks_msec() / 900.0) % inside.size()]
	for p: Player in _players():
		var spot := _spots[p.kind]
		spot.visible = is_seen(p) and p.global_position.z - global_position.z < length + 1.0 and absf(p.global_position.x - global_position.x) < REACH and not p.fallen
		var ring := _rings[p.kind]
		ring.visible = spot.visible and p in inside and p.is_on_floor()
		if spot.visible:
			spot.look_at(p.global_position + Vector3.UP * 0.4)
			# Weißblau: noch Zeit zum Anhalten. Gelb: stillstehen. Rot: gleich schlägt sie zu.
			var seen: float = _moving.get(p, 0.0)
			spot.light_color = SOON if seen < 0.0 else LOOK.lerp(CAUGHT, clampf(seen / GRACE, 0.0, 1.0))
			ring.global_position = p.global_position + Vector3.UP * 0.03
			var paint: StandardMaterial3D = ring.material_override
			paint.albedo_color = spot.light_color
			paint.emission = spot.light_color
			# Auch ohne Farben zu lesen: Der Ring zieht sich zu, liegt still oder zittert.
			var wide := 1.0 + 0.7 * clampf(-seen / TURN_GRACE, 0.0, 1.0)
			if seen > 0.05:
				wide += 0.16 * absf(sin(Time.get_ticks_msec() * 0.03))
			ring.scale = Vector3(wide, 0.15, wide)
		var moves := p.velocity.length() > STILL and not p.is_gliding()
		if not p in inside or not is_seen(p) or not moves:
			var before: float = _moving.get(p, 0.0)
			if not p in inside or not is_seen(p):
				_moving[p] = minf(before, 0.0)
			else:  # Sie vergisst langsam, sonst käme einer mit Trippelschritten allein durch.
				_moving[p] = maxf(before - delta * 0.1, 0.0) if before > 0.0 else minf(before + delta, 0.0)
			continue
		_moving[p] = _moving.get(p, 0.0) + delta
		if _moving[p] > GRACE:
			_swat(p)
	if _players().size() == 2 and _players().all(func(p: Player) -> bool: return p.global_position.z < global_position.z and p.global_position.z > global_position.z - 12.0 and absf(p.global_position.x - global_position.x) < REACH and p.is_on_floor()):
		solve()


func _is_in_sight(p: Player) -> bool:
	var at := p.global_position - global_position
	return at.z > 0.0 and at.z < length and absf(at.y) < 3.0 and absf(at.x) < REACH and not p.fallen


## Ein sanfter Schubs mit der Pfote.
func _swat(p: Player) -> void:
	_moving[p] = -1.5
	Efx.burst(p, "staub", p.global_position)
	Efx.burst(p, "stern", p.global_position + Vector3.UP * 0.5, 0.8)
	Sfx.play("fauchen", -3.0)
	SharedCamera.shake(self, 0.3)
	p.stun(0.9, Vector3.ZERO)
	p.velocity = Vector3.ZERO
	p.glide_to(Vector3(clampf(p.global_position.x, global_position.x - 5.0, global_position.x + 5.0), global_position.y + 0.05, global_position.z + length + 1.0 + p.kind * 0.5), 0.7)


func _after(_delta: float) -> void:
	for i in 2:
		_spots[i].visible = false
		_rings[i].visible = false
	_cat.guard = false
	_cat.target = null


func _is_inside(p: Player) -> bool:
	var at := p.global_position - global_position
	return at.z > -8.0 and at.z < length + 2.5 and absf(at.y) < 3.0 and absf(at.x) < REACH
