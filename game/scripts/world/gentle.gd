class_name Gentle
extends RefCounted
## Schont schwache Rechner. Stürzt das Spiel beim Laden eines Abschnitts ab, merkt es sich das und startet danach sanfter.

enum { NORMAL, CALM, SIMPLE }

## So viele Sekunden nach dem Laden gilt ein Abschnitt als heil angekommen.
const SAFE_AFTER := 20.0
## Grafik, die im Prozessor steckt. Unter Direct3D melden sich solche Karten fälschlich als eigene Grafikkarte.
const BUILT_IN := ["intel", "radeon(tm) graphics", "vega", "microsoft basic"]


static func step() -> int:
	return clampi(Settings.value("grafik", "stufe", NORMAL), NORMAL, SIMPLE)


## Beim Programmstart: Lief beim letzten Mal ein Laden nicht zu Ende, geht es eine Stufe sanfter weiter.
static func look_back() -> void:
	if not Settings.value("grafik", "laedt", false):
		return
	Settings.store("grafik", "laedt", false)
	Settings.store("grafik", "schön", false)
	Settings.store("grafik", "stufe", mini(step() + 1, SIMPLE))


static func loading() -> void:
	Settings.store("grafik", "laedt", true)


static func survived() -> void:
	if Settings.value("grafik", "laedt", false):
		Settings.store("grafik", "laedt", false)


## Hier fängt das Bild grob an und Kanten werden nicht geglättet.
static func is_on() -> bool:
	return step() > NORMAL or is_weak(RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_type())


## Die einfachste Grafik-Schnittstelle. Schatten kleiner Lampen kann sie nur fleckig.
static func is_plain() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


static func is_weak(title: String, type: int) -> bool:
	if type in [RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, RenderingDevice.DEVICE_TYPE_CPU]:
		return true
	var small := title.to_lower()
	return not "arc" in small and BUILT_IN.any(func(word: String) -> bool: return word in small)
