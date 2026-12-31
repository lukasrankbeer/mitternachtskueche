---
tags: [spiel, look]
---
# Look und Farben

![[szene-mitternacht.svg]]

Das Bild ist eine flache Skizze für Stimmung und Anordnung. Im Spiel ist alles echtes 3D mit Licht und Schatten.

## Die wichtigste Regel
> **Leuchtendes Orange heißt heiß, leuchtendes Eisblau heißt kalt. Alles andere bleibt gedämpft.**

Funke und Eiswürfel sind immer die hellsten Punkte im Bild. Leuchtet sonst etwas orange oder eisblau, ist es wirklich heiß oder kalt.

## Hauptfarben
| Rolle | Farbe |
|---|---|
| Nacht, Hintergrund | `#1C0D0C` |
| Küche, Flächen | `#6B2E22` |
| Funke, Hitze | `#FF7A1F` |
| Eiswürfel, Kälte | `#8FE3FF` |
| Bosse | `#C23B34` |

## Weitere Farben
| Rolle | Farbe |
|---|---|
| Wand der Küche, Glutplatten | `#4D1F16` |
| Arbeitsplatte, verkohltes Holz | `#704536` |
| Wand im Kühlschrank, Reif | `#578CB3` |
| Glutrand (matt, heißt nicht heiß) | `#B81C04` |
| Reif am Rand | `#B3E0F7` |
| Nachthimmel | `#141A45` bis `#33407F` |
| Mond | `#F4EFCF` |
| Wasser | `#3F9FD8` |
| Butter | `#FFCF45` |
| Zucker | `#F7EFE6` |
| Tasse, Keramik | Eisblau, gedämpft |
| Augen, Gesichtslinien | `#2A1214` |

## Licht
- Schwaches, kühles Mondlicht durchs Fenster als Grundlicht.
- Funke wirft warmes, Eiswürfel kühles Licht auf die Umgebung.
- Begehbare Kanten bekommen einen dezenten hellen Rand, damit Wege im Dunkeln lesbar bleiben.
- Kein Bereich, in den man laufen kann, ist ganz schwarz.

## Formen und Oberflächen
- **Texturen** (nahtlos, je Farbe und Relief): Holz, Fliesen, Zucker, Keramik, Metall, Toast, Terrazzo, Papier, Käse, Butter, Wellen, Eis. Sie sind grau gehalten und werden mit den Farben oben eingefärbt.
- **Alphamasken:** Flecken, Mehl, Krümel, Risse, Kaffeeränder, Blätter, Spitzenvorhang, Spinnweben, Fensterlicht, Spuren, Partikel. Auch der Wechsel zwischen Wasser und Eis oder heiß und kalt läuft über eine ausgefranste Maske.
- **Leben:** Kräuter weichen den Figuren aus, Kellen pendeln, Tücher wehen, Falter folgen Funke, Krümel lassen sich kicken, die Katze schaut am Ziel zu.
- Runde Kanten, einfache Formen, wie Spielzeug. Kein Fotorealismus.
- Matte Oberflächen, damit das Leuchten auffällt. Glänzend sind nur Eis, Wasser, Glas, Metall und Klebriges.
- Alles Alltägliche wirkt riesig: Zuckerwürfel sind Treppen, eine Tasse ist ein Turm.

## Effekte
Funkenflug, Dampf, Schneesterne, Frost, der sich ausbreitet, Popcorn-Ploppen, Glassplitter. Kurz und deutlich, sie dürfen die Figuren nie verdecken.

27 Effekte, Rezepte in `tools_src/effekte.py`, gezeichnet von `efx.gd`. Flammen, Rauch und Spritzer sind Bildfolgen aus der eigenen Bäckerei.
- **Wasser:** Lichtnetz am Grund, tiefere Mitte, Schaum am Rand, Bläschen, Ringe und Spritzer beim Hineinlaufen.
- **Eis:** Risse und Luftblasen unter der Oberfläche, Frost breitet sich als Welle aus.
- **Platten:** dunkle Kruste, glühende Fugen, kleine Flammen. Abgekühlt liegt Asche darauf.

## Auftritt
- **Ton des Spiels:** gemütlich, etwas unheimlich, viel Humor. Niemand stirbt.
- **Musik:** leise Nachtmusik, bei Bossen kommen Töpfe und Besteck als Schlagzeug dazu.
- **Geräusche:** Funke knistert, Eiswürfel klirrt. Beide sprechen nicht, sie geben nur Laute von sich.
- **Anzeigen:** im Spiel sparsam: Hinweiskarten mit Tastenkappen, Stufe, Sternenzucker. In der Pause verschwinden sie. Die Tafel beim Stufenaufstieg steht links, damit die Figuren frei bleiben. Menüs aus Kohle und Eis mit runder, gut lesbarer Schrift.
- **Hilfe für Farbsehschwäche:** Heiß flimmert, kalt glitzert. Die Farbe ist nie der einzige Hinweis.

## Feinschliff vom 29.12.2026
- **Kanten:** Alle Klötze haben runde Kanten, die Licht fangen. Scharfe Kanten sehen nach Baukasten aus.
- **Verdeckt:** Steht eine Figur hinter etwas, leuchtet ihr Umriss hindurch, Funke als Tropfen, Eiswürfel als Würfel. Was im Weg steht, wird zusätzlich durchsichtig.
- **Wegweiser:** Ein Glühwürmchen fliegt voraus, zu Beginn, nach dem Rufen und wenn 11 s nichts vorangeht. Rätsel verrät es nicht.
- **Raum:** Jede Welt steht in einem richtigen Zimmer mit Wänden, Fenstern und eigenen kleinen Szenen, nicht auf leerem Boden.
- **Hintergrund:** dunkler und stumpfer als der Weg, mit Bodennebel und unscharfer Ferne. Wer die Augen zusammenkneift, muss Weg und Figuren noch erkennen.
- **Figuren:** schwebende Hände, große Augen, die zum Partner schauen, Mund und Bäckchen.
- **Lichterkette:** blasses Gelb, nur in der warmen Küche.
- **Oberfläche:** seit dem 30.12. aus Feuer und Eis, siehe unten.
- **Blende:** Zwischen den Szenen schließt sich ein Kreis um die Figuren.
- **Große Schläge:** Das Spiel hält 0,06 Sekunden an, dazu wackelt das Bild. Das Wackeln lässt sich abschalten.

## Feuer und Eis vom 30.12.2026
Ersetzt das frühere Dunkelviolett.
- **Küche:** verkohltes Holz, Glutplatten als Wand, angesengte Ränder, die matt glimmen. Mondlicht hält mit Eisblau dagegen.
- **Kühlschrank:** Eisblau, von jeder Kante wächst Reif herein.
- **Boden:** Er glüht nur, wo es wirklich heiß ist. Der Glutrand bleibt dunkler als jede Gefahr. Unter Eiswürfel wachsen Eisblumen, unter Funke glimmen kurze Risse.
- **Konturen:** Figuren und alles, was man anfassen oder dem man ausweichen soll, tragen eine dunkle Kontur in fester Bildschirmbreite: Glutbraun, bei Eiswürfel Tiefblau.
- **Randlicht:** links Mond, rechts Glut, auf allen Oberflächen.
- **Schrift:** Überschriften brennen links und gefrieren rechts. Fließtext bleibt ruhig und cremefarben, damit man ihn lesen kann.
- **Tafeln und Knöpfe:** links Kohle mit Flammen am oberen Rand, rechts Eis mit Zapfen am unteren. Der gewählte Knopf brennt.
- **Blende:** links Flammen, rechts Eiszacken.
