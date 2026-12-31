---
tags: [spiel, technik]
---
# Technik

| Teil | Wahl | Stand 27.12.2026 |
|---|---|---|
| Engine | Godot, Skriptsprache GDScript | 4.8 |
| Physik | Jolt, in Godot eingebaut | keine eigene Installation |
| Effekte | eigener Shader `efx.gd` mit Rezepten aus `tools_src/effekte.py` | seit 31.12.2026, vorher das Effekseer-Modul |
| Oberflächen | eigene Texturbäckerei `tools_src/texturen` | Material Maker 1.8 ist da, sein Export über die Kommandozeile schrieb am 29.12.2026 aber keine Dateien |

**Nicht dabei:** Terrain3D (macht Landschaften, hier gibt es nur Innenräume) und Wicked Engine (eigene Engine, passt nicht zu Godot).

## Zielrechner
Intel i7-4790, 16 GB RAM, GTX 1060 mit 6 GB, Windows 10. Ziel: 60 Bilder pro Sekunde in 1920 × 1080.

## Ordner
- `newGame/myVault/`: dieses Wissen
- `newGame/game/`: das Godot-Projekt, gebaut nach dem [[Bauplan Testraum]]
- `newGame/tools/`: die Programme, ohne Installation startbar

## Risiken
| Risiko | Umgang |
|---|---|
| Einzelner, quer gehaltener Joy-Con am PC ist nicht belegt | Freie Tastenbelegung, früher Test, sobald die Controller da sind |
| Viele kleine Lichter kosten Leistung | Schatten nur für wenige Lichter |
| Abstände schräg von oben schwer einzuschätzen | Bodenschatten, automatisches Hochziehen, feste Blickrichtung |

## Geprüft am 27.12.2026
- Alle vier Downloads stimmen mit den Prüfsummen von GitHub überein.
- Godot, Effekseer und Material Maker starten.
- Effekseer-Plugin 1.80.5.1 mit Godot 4.8 auf der GTX 1060 (Forward+): Ein Beispieleffekt wird im Bild gezeichnet.
- **Absturz beim Import:** Kommen alle 17 Beispiele samt Texturen, Modellen und Materialien auf einmal ins Projekt, stürzt Godot beim ersten Import ab (zweimal beobachtet). Ein zweiter Start lief durch. Liegen Texturen, Modelle und Materialien schon importiert im Projekt, klappten alle 17 (einmal geprüft). Die genaue Ursache ist nicht bekannt.

- **Bildrate im Testraum:** 30 s gemessen bei 1920 × 1177, im Schnitt 218 Bilder pro Sekunde, im langsamsten Prozent 154. Der Raum ist klein, das volle Gebiet braucht mehr.
- **Effekseer-Modul entfernt (31.12.2026):** EffekseerForGodot4 1.80.5.1 verlor in jedem Bild Speicher, sobald mehrere Effekte liefen: Abschnitt 2 im Stillstand rund 190 MB je Minute, beim Einfrieren rund 14 MB je Sekunde. Auch in einem leeren Projekt nachgestellt. `efx.gd` zeichnet dieselben Effekte jetzt im Shader, der Speicher bleibt gleich. Kein natives Modul mehr einbauen, ohne den Speicher über Minuten zu messen.
- **Früher, mit Effekseer:** Die `.efkproj` waren lesbarer Text. Der Editor wandelt sie um: `Tool/bin/Effekseer.exe -cui -in x.efkproj -o x.efkefc`. Als `ToolVersion` muss `1.53c` darin stehen, sonst gehen die Farben verloren.
- **Noch nicht geprüft:** echte Joy-Cons.
- **Schwache Rechner (`gentle.gd`):** Das Laden verteilt neue Dinge auf viele kleine Bilder. Eingebaute Grafik startet grob und mit schneller Grafik. Endet das Programm beim Laden eines Abschnitts oder kurz danach, geht es beim nächsten Start eine Stufe sanfter weiter, beim zweiten Mal mit OpenGL. „Grafik: schön“ setzt das zurück. Anlass: Absturz in Abschnitt 2 auf einem Laptop, hier nicht nachstellbar. Protokolle liegen in `%APPDATA%/Godot/app_userdata/Mitternachtsküche/logs`.
- **Zwei Joy-Cons, zwei Personen:** SDL legt ein linkes und ein rechtes Joy-Con zu einem Controller zusammen. Abstellen geht nur über `SDL_JOYSTICK_HIDAPI_COMBINE_JOY_CONS=0` vor dem Start. Das fertige Spiel startet sich dafür einmal selbst neu (`joy_cons.gd`), die Startdateien setzen es direkt. Prüfläufe der exe mit `--quit-after` müssen die Variable selbst setzen.

## Programme starten
- Testraum: Doppelklick auf `Mitternachtsküche starten.cmd`
- Godot: `tools/godot/Godot_v4.8-stable_win64.exe`
- Effekseer: `tools/effekseer/Effekseer1.80.8Win/Tool/Effekseer.exe`
- Material Maker: `tools/material-maker/material_maker_1_8_windows/material_maker.exe`

## Fertiges Spiel bauen
`bash bauen.sh` schreibt nach `fertig/Mitternachtskueche/`: exe, Daten, Lieder und Anleitung. Es braucht die Godot-Vorlagen in `tools/vorlagen/windows/`.
- In der exe gibt es keinen Projektordner: Dateien mit `ResourceLoader.list_directory` auflisten, nicht mit `DirAccess`.
- Eigene Lieder liegen neben der exe im Ordner `musik`.
- `Mitternachtskueche.exe -- abschnitt=8` startet direkt Abschnitt 8.
- Spielstände: `%APPDATA%/Godot/app_userdata/`, dieselben wie beim Start aus dem Projekt.

## Ruckler
Gemessen wird ohne Bildschirmtakt die Rechenzeit jedes Bildes, sonst stören andere offene Programme die Messung. Ergebnis am 29.12.2026: im Mittel gut 100 Bilder je Sekunde möglich. Im Stillstand gibt es keinen Ruckler mehr, beim Spielen kommen etwa 3 von 5000 Bildern zu spät, meist wenn eine Tür aufgeht. Die früheren Ruckler kamen vom ständigen Wechsel der Bildschärfe und von Dingen, die zum ersten Mal gezeichnet wurden. `pace.gd` fliegt darum beim Laden unter einer Blende einmal den ganzen Weg ab und hält Staub und Stufenschmuck bereit. Diese Sachen müssen im Baum bleiben, sonst vergisst Godot ihre Darstellung wieder.

Prüfung am 31.12.2026, alle elf Abschnitte in 1920 × 1080: 98 bis 161 Bilder je Sekunde in Ruhe, 92 bis 144 mit gehaltener Kraft, langsamstes Bild 24 ms. Speicher bleibt über alle Abschnitte gleich.

## Schlüssel
`l.lock(z, länge, zeichen…)`, `l.key(zeichen, x, z, wo)` und `l.chest(zeichen, x, z)` in `abschnitte.py`. Schloss: `key_lock.gd`, Schlüssel: `lost_key.gd`, Truhe: `key_chest.gd`. Ein Schlüssel geht nie verloren: Über einem Abgrund liegt er wieder an der letzten festen Stelle, weit zurückgelassen kommt er nach 20 s nach, und findet ihn niemand, kommt er nach knapp zwei Minuten vor dem Schloss von selbst.

## Tests
Alle Tests: `bash test.sh` im Ordner `newGame`.

Automatische Spieler spielen jeden Abschnitt und das ganze Spiel über echte Eingaben durch.
Texturen und Masken neu rechnen: Aufruf steht oben in `tools_src/texturen/backen.gd`. Abschnitte neu schreiben: `python tools_src/abschnitte.py` (Änderungen an Abschnitten dort machen, nicht in der Szene).
Wege im Raum: `tools_src/wege.py` legt die Teile eines Abschnitts in den Raum (`l.weg(z, 'seite' | 'kehre' | 'hoch', …)` in `abschnitte.py`), baut Treppen, Rampen und Waagschalen und meldet Überschneidungen. `python tools_src/abschnitte.py --karte` zeichnet die Karten. Gefahren, Rätsel und Tests rechnen weiter entlang des Plans, `game/scripts/world/route.gd` übersetzt zwischen Plan und Raum. Nie mit Weltkoordinaten vergleichen, ob jemand „weiter“ ist, sondern mit `level.plan(…)`. Die Waagschale steht in `lift.gd`.
Tests schneller abbrechen: `GEDULD=2 bash test.sh name` hört nach zwei Fehlern auf.
Fell ist teuer: Schatten wirft bei der Katze nur ein glatter Körper, nicht jede Fellschicht.
Effekte neu bauen: `python tools_src/effekte.py`. Farben müssen dort ganze Zahlen sein, sonst bleibt alles unsichtbar. Mit `--effekseer` entstehen zusätzlich Dateien für den Editor, nacheinander: Mehrere zugleich schreiben beim Beenden dieselbe `config.option.xml`, dann erscheint ein Fehlerfenster.
Rätselräume liegen in `game/scripts/riddles/`, gemeinsame Regeln in `riddle.gd`. Stufen und Fähigkeiten stehen in `game/scripts/player/growth.gd`, das Aussehen in `game/scripts/look/finery.gd`.
Bildrate: `game/scripts/world/pace.gd` misst die Rechenzeit der Grafikkarte und rechnet das 3D-Bild bei Bedarf gröber (50 bis 100 %). Jeder Wechsel kostet selbst ein bis zwei Bilder. Im Spiel wird es darum nur im Notfall gröber, in einem Schritt, und feiner erst beim Laden des nächsten Abschnitts. Texte bleiben scharf. Geräusche und Effekte werden beim Laden vorbereitet.
Eigene Lieder: Datei nach `game/sound/musik/` legen, Namen und Prompts in [[Musik-Prompts]].
Musik und Geräusche: `python tools_src/klang.py` erzeugt sie neu in `game/sound/`. Ausgesuchte Fassungen lässt es stehen, siehe „Geräusche“ unten.

Regeln wie Kräfte, Dauer und Rettung bekommen automatische Tests. Ob es Spaß macht, prüft ihr zu zweit.

## Oberfläche
Alles liegt in `game/scripts/ui/`. `ui.gd` hält Schrift, Farben und Tafeln, `options.gd` alle Einstellungen für Hauptmenü und Pause. `curtain.gd` ist der Autoload „Blende“: Szenen nur über `Game` oder `Curtain.change` wechseln. In Tests ohne Bildschirm wechselt die Szene sofort.

Nach dem Feinschliff gemessen: 98 bis 115 Bilder je Sekunde in fünf Abschnitten, in 15 bis 20 Sekunden höchstens zwei Bilder zu spät.

## Feuer, Eis und Physik vom 30.12.2026
- `look/feder.gd` ist die gedämpfte Feder für alles, was nachschwingt. `player.gd` trägt die Laufwerte oben als Konstanten.
- Die Shader-Variable `kaelte` (0 Küche, 1 Kühlschrank) setzt `Mood.reflect`. `block.gdshader` und `stoff.gdshader` richten Ränder und Randlicht danach.
- `Stoff.outline` legt die Kontur als zweiten Durchgang (`kontur.gdshader`). Funke hat eine eigene, weil sich die Flamme im Shader verformt.
- `Ui.burn` macht aus einer Beschriftung Feuer- und Eisschrift, `Ui.frame` aus einer Tafel Kohle und Eis. Schwarz ist dort die Fläche, die der Shader ausmalt.
- **Kein Umschalten von `emission_enabled` und Ähnlichem im Spiel:** Das baut einen neuen Shader und stockt. Nur Werte ändern. Beim Vorwärmen zeichnet `pace.gd` auch versteckte Teile einmal mit.
- Gemessen bei 1920 × 1200: 98 bis 108 Bilder je Sekunde in vier Abschnitten.

## Geräusche

- Am 30.12.2026 aus vier Fassungen ausgesucht: Bisher, Echt, Verspielt, Zauber. Welche wo gilt, steht in `tools_src/klangwahl_ergebnis.py`.
- `tools_src/klangwahl.py` erzeugt die Fassungen in `entwickler/fassungen/`, danach baut `tools_src/klangwahl_ergebnis.py` die gewählten ein.
- Landen, Tropfen und das Ticken im Menü haben mehrere Aufnahmen (`landen.wav`, `landen_2.wav`), die sich abwechseln.
- Ausprobieren und vergleichen: auf der Entwicklerseite, siehe unten.

## Entwicklerseite
Doppelklick auf `Entwicklerseite starten.cmd`. Nur für uns: Der Ordner `game/dev/` kommt nicht ins fertige Spiel, ein Test prüft das.
- **Welten:** jeder Abschnitt, Kontrollpunkt und Geheimraum direkt anwählbar. Man geht allein, die zweite Figur läuft mit. Rätsel überspringen, Gefahren aus.
- **Freies Fliegen** wie im Kreativmodus von Minecraft: zweimal kurz Leertaste hebt ab und landet. Maus schaut, WASD, Leertaste und Umschalt fliegen, Strg schneller, Mausrad ändert das Tempo. Keine Wände, keine Grenzen. Die Figuren bleiben so lange stehen, beim Landen stehen sie unter dem Blick. Ist dort kein Boden, bleiben sie, wo sie waren. Notizen aus der Luft merken sich auch die Blickrichtung.
- **Klänge:** jede Fassung, Lautstärke, Tonhöhe, Hall und Helligkeit. Eigene Dateien nach `entwickler/eigene/` legen. Fehlen die Fassungen: `python tools_src/klangwahl.py`.
- **Notizen:** Urteile und Bilder liegen in `entwickler/ergebnis/`, lesbar in `Bewertung.md`. Klangänderungen gelten nur auf der Entwicklerseite, bis sie eingebaut werden.
- Sie nutzt eine Kopie des Spielstands, der echte bleibt unberührt.

## Leben neben dem Weg vom 30.12.2026
- **Kulisse:** `game/scripts/backdrop/backdrop.gd` baut das Zimmer und stellt die Szenen dorthin, wo die Kamera sie vom Weg aus sieht und wo sie nichts verdecken. Welche wohin gehören, steht in `SCENES`. Neue Szenen kommen in `kitchen_scene.gd` oder `fridge_scene.gd`, die Bausteine dafür stehen in `diorama.gd`. Keine davon hat feste Körper. Sie bewegen sich nur in der Nähe der Kamera.
- **Silhouette:** `look/durchblick.gdshader` malt den Umriss nur dort, wo etwas mindestens 0,75 m vor der Figur steht.
- **Glühwürmchen:** `look/firefly.gd`, folgt `route.gd`. Beim Boss ist es aus (`guided = false`).
- **Kleinkram:** `fun/plaything.gd`, verteilt von `dressing.gd` in `_scatter_toys`. Bleibt weg von Rätseln, Gefahren, Sternen und hohlen Gegenständen.
- **Geheimräume:** die ersten acht in `fun/secret_room.gd`, die neueren in `fun/secret_parlor.gd`. Eingänge stehen in `tools_src/abschnitte.py`.
- Gemessen bei 1920 × 1080: im Schnitt 88 bis 137 Bilder je Sekunde in sechs Abschnitten. Das 3D-Bild wird dabei auf 60 bis 80 % Auflösung gerechnet.
