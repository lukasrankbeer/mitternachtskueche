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
| Nacht, Hintergrund | `#1D1533` |
| Küche, Flächen | `#4A3A73` |
| Funke, Hitze | `#FF7A1F` |
| Eiswürfel, Kälte | `#8FE3FF` |
| Bosse | `#C9506B` |

## Weitere Farben
| Rolle | Farbe |
|---|---|
| Wand links, rechts | `#3A2D60`, `#30264F` |
| Fugen | `#2A2148` |
| Arbeitsplatte, Holzfugen, Kante | `#574479`, `#49386A`, `#3B2C5C` |
| Regal, Fensterrahmen | `#5B4384`, `#5D4A8A` |
| Nachthimmel | `#141A45` bis `#33407F` |
| Mond | `#F4EFCF` |
| Wasser | `#3F9FD8` |
| Butter | `#FFCF45` |
| Zucker | `#F7EFE6` |
| Tasse, Keramik | `#6F86C9` |
| Augen, Gesichtslinien | `#2A1430` |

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

26 Effekseer-Effekte, gebaut mit `tools_src/effekte.py`. Flammen, Rauch und Spritzer sind Bildfolgen aus der eigenen Bäckerei.
- **Wasser:** Lichtnetz am Grund, tiefere Mitte, Schaum am Rand, Bläschen, Ringe und Spritzer beim Hineinlaufen.
- **Eis:** Risse und Luftblasen unter der Oberfläche, Frost breitet sich als Welle aus.
- **Platten:** dunkle Kruste, glühende Fugen, kleine Flammen. Abgekühlt liegt Asche darauf.

## Auftritt
- **Ton des Spiels:** gemütlich, etwas unheimlich, viel Humor. Niemand stirbt.
- **Musik:** leise Nachtmusik, bei Bossen kommen Töpfe und Besteck als Schlagzeug dazu.
- **Geräusche:** Funke knistert, Eiswürfel klirrt. Beide sprechen nicht, sie geben nur Laute von sich.
- **Anzeigen:** im Spiel sparsam: Hinweiskarten mit Tastenkappen, Stufe, Sternenzucker. Menüs in Nachtviolett mit runder, gut lesbarer Schrift.
- **Hilfe für Farbsehschwäche:** Heiß flimmert, kalt glitzert. Die Farbe ist nie der einzige Hinweis.

## Feinschliff vom 29.12.2026
- **Kanten:** Alle Klötze haben runde Kanten, die Licht fangen. Scharfe Kanten sehen nach Baukasten aus.
- **Hintergrund:** dunkler und stumpfer als der Weg, mit Bodennebel und unscharfer Ferne. Wer die Augen zusammenkneift, muss Weg und Figuren noch erkennen.
- **Figuren:** schwebende Hände, große Augen, die zum Partner schauen, Mund und Bäckchen.
- **Lichterkette:** blasses Gelb, nur in der warmen Küche.
- **Oberfläche:** Tafeln in Nachtviolett mit weichem Schatten. Gold steht nur für Erfolg und Überschriften.
- **Blende:** Zwischen den Szenen schließt sich ein Kreis um die Figuren.
- **Große Schläge:** Das Spiel hält 0,06 Sekunden an, dazu wackelt das Bild. Das Wackeln lässt sich abschalten.
