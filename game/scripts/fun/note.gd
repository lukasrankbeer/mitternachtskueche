class_name Note
extends Node3D
## Zettel mit Klebestreifen, steht auf der Mauer und schaut zur Kamera.

const TEXTS := {
	"1": ["Einkaufen:\nZucker\nmehr Zucker\nKatzenfutter", "Wer hat\nam Zucker\ngeleckt?"],
	"2": ["Wasserhahn\nreparieren!\n(seit März)", "Glas NICHT\nzu voll\nmachen!!"],
	"3": ["Butter\nweich stellen\nfür Sonntag", "Die Nüsse\nrollen schon\nwieder weg"],
	"4": ["Filmabend\num acht!\nPopcorn: ich", "Murmeln\ngefunden.\nIn der Suppe."],
	"5": ["Schrank klemmt.\nEinfach\nabwarten!", "Der Vogel\nmacht mich\nWAHNSINNIG"],
	"8": ["Milch ist\nLEER.\nWer war das?!", "Tür zu!\nEs zieht!"],
	"9": ["Gemüse\nessen!\n(morgen)", "Tomaten\nrollen weg.\nSchon wieder."],
	"10": ["Eis für\nSonntag.\nFINGER WEG", "Abtauen!\n(seit 2019)"],
	"6": ["Herd aus?\nHerd aus??\nHERD AUS???", "Toaster\nNICHT\nwecken!!"],
}


static func make(text: String, tilt: float) -> Note:
	var note := Note.new()
	note.rotation = Vector3(-0.4, 0.3, tilt)
	note.scale = Vector3.ONE * 1.35
	Shapes.add(note, Shapes.box(Vector3(1.25, 1.15, 0.02)), Stoff.paint(Color("85754c"), "papier", 1.2, 1.5))
	Shapes.add(note, Shapes.box(Vector3(0.44, 0.16, 0.03)), Shapes.paint(Color(0.7, 0.823, 0.9, 0.55), 0.3), Vector3(0, 0.55, 0.01))
	var words := Label3D.new()
	words.text = text
	words.font_size = 56
	var wide := ThemeDB.fallback_font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, words.font_size)
	words.pixel_size = minf(0.0036, minf(1.05 / wide.x, 0.86 / wide.y))
	words.modulate = Color("36140e")
	words.outline_size = 0
	words.position = Vector3(0, -0.04, 0.03)
	note.add_child(words)
	return note
