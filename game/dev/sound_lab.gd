class_name SoundLab
extends RefCounted
## Tauscht Geräusche beim Abspielen gegen andere Fassungen und merkt sich, was zuletzt zu hören war.

const KINDS := {"": "Im Spiel", "a": "Echt", "b": "Verspielt", "c": "Zauber", "eigen": "Eigene"}
const LISTS := {
	"Figuren": {
		"schritt": "Schritte", "sprung": "Springen", "landen": "Landen", "ruf_funke": "Funke ruft", "ruf_eis": "Eiswürfel ruft",
		"greifen": "Aufheben", "ablegen": "Ablegen", "hilflos": "Hilflos", "gerettet": "Gerettet", "sturz": "Abstürzen",
		"schild": "Schutzschild", "klatsch": "Abklatschen", "schnarchen": "Schnarchen",
	},
	"Hitze und Kälte": {
		"frieren": "Zufrieren", "dampf": "Verdampfen", "zischen": "Zischen", "schmelzen": "Schmelzen", "fest": "Fest werden",
		"plopp": "Popcorn ploppt", "knacken": "Glas knackt", "glas": "Glas zerbricht", "platsch": "Platschen", "tropfen": "Tropfen", "gas": "Gasflamme",
	},
	"Fortschritt": {
		"stern": "Sternenzucker", "kontrollpunkt": "Kontrollpunkt", "geschafft": "Abschnitt geschafft", "raetsel": "Rätsel gelöst",
		"stufe": "Stufe gestiegen", "zaehlen": "Punkte zählen", "hinweis": "Hinweis", "falsch": "Falsch", "tor": "Tor und Feier",
	},
	"Mechanik": {
		"einrasten": "Einrasten", "hebel": "Hebel", "schalter": "Schalter", "gleiten": "Block gleitet", "rollen": "Rollen", "ton": "Töne im Rätsel",
	},
	"Tiere und Uhr": {
		"quak": "Quietscheente", "piep": "Maus", "schnurren": "Katze schnurrt", "miau": "Katze miaut", "fauchen": "Katze faucht", "kuckuck": "Kuckuck",
	},
	"Toaster": {
		"toaster_warnt": "Warnt", "toaster_schiesst": "Schießt", "toaster_huepft": "Hüpft", "toaster_schlaeft": "Schläft ein", "toast": "Toast landet",
	},
	"Kühlschrank und Frostbart": {
		"wind": "Windstoß", "weggeweht": "Weggeweht", "schneeball": "Schneeball", "frostbart_holt_luft": "Holt Luft",
		"frostbart_wirft": "Wirft", "frostbart_brummt": "Brummt", "frostbart_gaehnt": "Gähnt",
	},
	"Menü": {"klick": "Klick", "tick": "Auswahl wandert", "wusch": "Szenenwechsel"},
	"Musik": {
		"lied_titel": "Lied: Hauptmenü", "lied_zuckerdose": "Lied: Zuckerdose", "lied_glas": "Lied: Übergelaufenes Glas",
		"lied_butterdose": "Lied: Butterdose", "lied_popcorn": "Lied: Popcornschüssel", "lied_vorratsschrank": "Lied: Vorratsschrank",
		"lied_herdkante": "Lied: Herdkante", "lied_toaster": "Lied: Toaster", "lied_kalt": "Lied: Kühlschrank", "lied_boss": "Lied: Frostbart", "lied_abspann": "Lied: Abspann",
	},
}

## Zuletzt gehört, das Neueste vorn.
static var heard: Array[String] = []
static var heard_at := 0.0
## Im Vergleich gilt kurz das Geräusch aus dem Spiel, ohne Änderungen.
static var _plain := false
static var _names := {}
static var _streams := {}
static var _turn := {}


static func switch_on() -> void:
	Sfx.lab = change
	apply_room()


static func switch_off() -> void:
	Sfx.lab = Callable()
	_streams.clear()


## Die fünf Rätseltöne gehören zusammen.
static func group_of(title: String) -> String:
	return "ton" if title.length() == 4 and title.begins_with("ton") else title


static func groups() -> Array:
	_collect()
	return _names.keys()


static func name_of(group: String) -> String:
	_collect()
	return _names.get(group, group)


static func is_song(group: String) -> bool:
	return group.begins_with("lied_")


## Wird von Sfx kurz vor dem Abspielen gerufen.
static func change(title: String, voice: AudioStreamPlayer) -> void:
	var group := group_of(title)
	if not DevBench.is_open():
		heard.erase(group)
		heard.push_front(group)
		heard.resize(mini(heard.size(), 6))
		heard_at = Time.get_ticks_msec() / 1000.0
	if _plain:
		return
	var about := DevNotes.about("klang", group)
	var found := versions(title, about.get("fassung", ""))
	if not found.is_empty():
		_turn[title] = posmod(_turn.get(title, -1) + 1, found.size())
		var stream := _open(found[_turn[title]])
		if stream != null:
			voice.stream = stream
	voice.volume_db += about.get("laut", 0.0)
	voice.pitch_scale *= pow(2.0, about.get("hoch", 0.0) / 12.0)


## Dateien einer Fassung. Leer: Es gilt das Geräusch aus dem Spiel.
static func versions(title: String, kind: String) -> Array[String]:
	var found: Array[String] = []
	if kind == "eigen":
		for ending: String in ["wav", "ogg", "mp3"]:
			var own := "%s/eigene/%s.%s" % [DevNotes.root, title, ending]
			if FileAccess.file_exists(own):
				found.append(own)
				break
	elif kind != "":
		for take: String in ["", "2", "3", "4"]:
			var file := "%s/fassungen/%s_%s%s.wav" % [DevNotes.root, title, kind, take]
			if not FileAccess.file_exists(file):
				break
			found.append(file)
	return found


static func has(group: String, kind: String) -> bool:
	return kind == "" or not versions("ton1" if group == "ton" else group, kind).is_empty()


static func choose(group: String, kind: String) -> void:
	_streams.clear()
	DevNotes.put("klang", group, "fassung", kind)


## Einmal vorspielen. plain: so, wie es heute im Spiel klingt.
static func listen(group: String, plain := false) -> void:
	if is_song(group):
		var title := group.trim_prefix("lied_")
		Sfx.music("")
		Sfx.music(title, title)
		return
	_plain = plain
	if group == "ton":
		var tree := Engine.get_main_loop() as SceneTree
		for i in 5:
			_plain = plain
			Sfx.tune("ton%d" % (i + 1))
			_plain = false
			await tree.create_timer(0.24).timeout
	else:
		Sfx.play(group)
	_plain = false


## Hall und Helligkeit für alle Geräusche zusammen.
static func apply_room() -> void:
	Sfx._get_node()
	var bus := AudioServer.get_bus_index("Geräusche")
	if bus < 0:
		return
	if AudioServer.get_bus_effect_count(bus) == 0:
		AudioServer.add_bus_effect(bus, AudioEffectLowPassFilter.new())
		AudioServer.add_bus_effect(bus, AudioEffectReverb.new())
	var hall: float = DevNotes.data().hall
	var bright: float = DevNotes.data().hell
	(AudioServer.get_bus_effect(bus, 0) as AudioEffectLowPassFilter).cutoff_hz = 500.0 * pow(40.0, bright)
	AudioServer.set_bus_effect_enabled(bus, 0, bright < 1.0)
	var reverb := AudioServer.get_bus_effect(bus, 1) as AudioEffectReverb
	reverb.room_size = 0.35 + hall * 0.5
	reverb.wet = hall * 0.5
	AudioServer.set_bus_effect_enabled(bus, 1, hall > 0.0)


static func _open(path: String) -> AudioStream:
	if not _streams.has(path):
		match path.get_extension():
			"ogg": _streams[path] = AudioStreamOggVorbis.load_from_file(path)
			"mp3": _streams[path] = AudioStreamMP3.load_from_file(path)
			_: _streams[path] = AudioStreamWAV.load_from_file(path)
	return _streams[path]


static func _collect() -> void:
	if _names.is_empty():
		for list: Dictionary in LISTS.values():
			_names.merge(list)
