# Mitternachtsküche

Ein Koop-Spiel für **genau zwei Personen an einem PC**. Nachts, wenn die Riesen schlafen, gehört die Küche einem winzigen Funken und einem winzigen Eiswürfel. Funke bringt Hitze, Eiswürfel Kälte, und nur zusammen kommt ihr nach Hause.

![Titelbild](bilder/titel.jpg)

## Was euch erwartet
- **Zwei Gebiete, elf Abschnitte:** die Arbeitsplatte mit dem Toaster als Boss und der Kühlschrank mit dem Frostbart
- **Mehr als zehn Rätselarten** zum Denken, Merken und Absprechen, dazu ein Fluchtraum. Die meisten Lösungen wechseln bei jedem Start.
- **Hinweise erst nach einer Weile**, in drei Stufen
- Sechs Stufen mit neuen Fähigkeiten, 110 Sternenzucker, Hüte, Bestzeiten und einige Geheimnisse
- **Alles hat Gewicht:** Anlauf, Bremsweg, kurze und hohe Sprünge, rollende Erbsen, schaukelnde Lichterketten
- **Einstellbar:** Hinweise früh bis nie, Schriftgröße, Bildwackeln, Vibration, Grafik und alle Tasten, auch aus der Pause

| | |
|---|---|
| ![Windschatten](bilder/tuerfach.jpg) | ![Leuchtdeckel](bilder/leuchtdeckel.jpg) |
| ![Butterdose](bilder/butterdose.jpg) | ![Frostbart](bilder/frostbart.jpg) |

## Starten
**Fertiges Spiel:** Ordner `fertig/Mitternachtskueche` öffnen und `Mitternachtskueche.exe` starten. Der ganze Ordner lässt sich auf einen anderen Windows-PC kopieren. Installieren muss man nichts.

**Aus dem Projekt:** Godot 4.8 nach `tools/godot/` legen, dann Doppelklick auf `Mitternachtsküche starten.cmd`.

## Steuerung

| | Person 1 | Person 2 | Controller |
|---|---|---|---|
| Laufen | W A S D | Pfeiltasten | linker Stick |
| Springen | Leertaste | `-` | untere Taste |
| Kraft (halten) | F | `.` | rechte Taste |
| Greifen, ziehen | G | `,` | linke Taste |
| Rufen | R | M | obere Taste |
| Pause | Esc | Esc | Plus oder Minus |

Alles lässt sich in den Einstellungen umbelegen. Wer Funke und wer Eiswürfel spielt, wählt ihr am Anfang.

**Zwei Switch-Controller:** Joy-Cons per Bluetooth mit dem PC koppeln, jede Person hält einen quer. Mit echten Joy-Cons ist das Spiel noch nicht geprüft.

## Eigene Musik
Die Lieder liegen als Dateien im Ordner `musik` neben der exe (im Projekt: `game/sound/musik/`). Eine Datei mit dem Namen eines Abschnitts, zum Beispiel `tuerfach.mp3`, ersetzt das eingebaute Lied.

## Für Entwickler

| Befehl | Zweck |
|---|---|
| `bash test.sh` | alle Tests, automatische Spieler spielen jeden Abschnitt durch |
| `bash bauen.sh` | baut das fertige Spiel, braucht die Windows-Vorlagen von Godot in `tools/vorlagen/windows/` |
| `python tools_src/abschnitte.py` | schreibt alle Abschnitte neu |
| `python tools_src/klang.py` | erzeugt Geräusche und eingebaute Lieder |
| `python tools_src/effekte.py` | baut die Effekte, braucht Effekseer in `tools/effekseer/` |

Der Ordner `tools/` mit den Programmen gehört nicht zum Projektarchiv.
Einen Abschnitt direkt starten: `Mitternachtskueche.exe -- abschnitt=8`

## Fremde Teile
- [Godot Engine](https://godotengine.org) mit [Jolt Physics](https://github.com/jrouwe/JoltPhysics), beide MIT-Lizenz. `bauen.sh` legt die Texte neben die exe.
- [Effekseer](https://effekseer.github.io), MIT-Lizenz, Text in `game/addons/effekseer/LICENSE`
- Die Lieder in `game/sound/musik/` stammen aus einer Musik-KI. **Vor einer Veröffentlichung prüfen, ob der genutzte Tarif das erlaubt.**
