---
tags: [spiel, konzept]
status: freigegeben am 2026-12-27
---
# Konzept

## Worum es geht
Ein Spiel für zwei Leute auf einem Sofa, das von Teamwork lebt. Es gibt kein Duell und keine Wertung gegeneinander: ihr gegen das Spiel.

**Rahmengeschichte (Vorschlag):** Funke und Eiswürfel sind nachts auf der Arbeitsplatte gestrandet. Funke will zurück zur Zündflamme im Herd, Eiswürfel zurück ins Gefrierfach. Vor Sonnenaufgang müssen beide zu Hause sein. Erzählt wird ohne Text, nur über Bilder und Gesten.

## Ziele
- Beide werden ständig gebraucht, niemand läuft nur mit.
- In wenigen Minuten verstanden, ohne Textwände.
- Eine Lösung zu kennen reicht nicht, man muss sie auch gemeinsam hinbekommen.
- Vor jedem Abschnitt könnt ihr die Figuren tauschen.

## Nicht Teil des Spiels
- Duelle, Punktevergleich
- Gegnergruppen
- Splitscreen
- Online-Modus, Einzelspieler, mehr als zwei Personen
- Terrain3D und Wicked Engine

## Was das Spiel verderben würde
- Einer kann ein Rätsel allein lösen, während der andere wartet.
- Man verliert die eigene Figur im dunklen Bild.
- Man stürzt ab, weil sich der Abstand schlecht einschätzen lässt.
- Lange Wege nach einem Fehler.

## Umfang der ersten Version
1. **Testraum:** Bewegung, beide Kräfte, Rettung, drei kleine Rätsel.
2. **[[Gebiet 1 - Arbeitsplatte]]:** sechs Abschnitte und der Toaster-Boss, etwa 30 bis 45 Minuten.

Dazu gehören ein Startmenü, die Figurenwahl, Pause, Tastenbelegung, Lautstärke und das Speichern des letzten Abschnitts.

**Später, nicht jetzt:** Spüle (Mixer als Boss, Vorschlag). Der [[Gebiet 2 - Kühlschrank|Kühlschrank]] ist seit dem 29.12.2026 gebaut.

**Prüfpunkt nach dem Testraum:** Ihr spielt ihn zu zweit. Erst wenn sich Laufen, Kräfte und Rettung gut anfühlen, wird Gebiet 1 gebaut.

## Bauweise
| Weg | Vorteil | Haken |
|---|---|---|
| **Godot mit passender Auswahl (gewählt)** | schnellster Weg, Level im Editor änderbar | Effekseer-Plugin älter als Godot 4.8, läuft aber |
| Godot plus Terrain3D | näher an der ersten Tool-Liste | nutzlos für eine Küche |
| Wicked Engine | sehr moderne Grafik | C++, viel Eigenbau, eigene Engine statt Godot |

Einzelheiten in [[Technik]].

## Der Umsetzung überlassen
Genaue Maße, Tempo, Zeiten und die exakte Position der Rätselteile. Die Startwerte in [[Spielmechanik]] werden beim Spielen angepasst.
