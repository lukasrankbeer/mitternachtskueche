---
tags: [spiel, bauplan]
status: gebaut, Probespiel offen
stand: 2026-12-29
---
# Bauplan Gebiet 1

**Ziel:** fertiges Spiel: Hauptmenü, sechs Abschnitte, Toaster-Boss, Abspann. Grundlage: [[Gebiet 1 - Arbeitsplatte]], [[Konzept]], [[Spielmechanik]].

**Aufbau:** Jeder Abschnitt ist eine eigene Szene mit derselben Grundklasse `Level` (Kontrollpunkte, Hinweise, Pause, Ziel). Räume verlaufen in Richtung −z.

| Abschnitt | Hilfe in beide Richtungen |
|---|---|
| 1 Zuckerdose | Pfütze zufrieren, Untertasse abkühlen, Dose zu zweit schieben |
| 2 Übergelaufenes Glas | Dampf hebt Eiswürfel, Platte hebt Stufen für Funke, Schleuse mit zwei Platten |
| 3 Butterdose | Butterbrücke, Käsestufe, weiche Butter, die wieder schmilzt |
| 4 Popcornschüssel | Eiswürfel trägt Mais, Funke lässt ihn ploppen, dazu Platte und Wasser |
| 5 Vorratsschrank | Fluchtraum: Linse und Lampe, Tassen, Glas, am Ende rufen beide den Kuckuck |
| 6 Herdkante | Flucht vor der Hitze: Platten, Wasser und Glas unter Zeitdruck |
| Boss | Toasttreppe und Hebel, glühender Boden und Glas, Wasser, Mais und Stecker |

## Fertig heißt
- [x] Automatische Spieler schaffen jeden Abschnitt über echte Eingaben.
- [x] Kein Abschnitt ist allein zu schaffen.
- [x] Das ganze Spiel läuft vom ersten Abschnitt bis zum Abspann durch.
- [x] Bilder aller Abschnitte angesehen, Bildrate mindestens 60.
- [ ] Zwei Menschen haben es durchgespielt
- [ ] Mit echten Joy-Cons getestet

## Bildrate (1920 × 1080, Grafik „schön“, 29.12.2026)
| Abschnitt | Schnitt | langsamstes Prozent |
|---|---|---|
| Zuckerdose | 94 | 59 |
| Übergelaufenes Glas | 89 | 53 |
| Butterdose | 91 | 66 |
| Popcornschüssel | 90 | 71 |
| Vorratsschrank | 86 | 27 |
| Herdkante | 84 | 60 |
| Toaster | 101 | 65 |

Gemessen ohne Bildsynchronisation, mit Sprüngen zwischen den Kontrollpunkten und **vor** der letzten Verschärfung der Regelung. Beim echten Durchspielen mit Synchronisation danach: Schnitt 59,9 (der Bildschirm zeigt 59 bis 60), je Abschnitt 0 bis 6 einzelne Bilder zu spät, im Vorratsschrank 3 bis 11. Der PC wurde nebenbei benutzt.

## Beim Bauen festgelegt
- Trennen könnt ihr euch höchstens 14 Einheiten. Wasser und heiße Flächen sind mindestens 9 lang, sonst käme man allein hindurch.
- Die Hitze an der Herdkante ist mit 1,2 bis 1,65 deutlich langsamer als ihr (5). Erreicht sie jemanden, geht es für beide am Kontrollpunkt weiter.
- Ein Toast trifft nach 1,4 s, der Schatten zeigt den Landepunkt. Wer getroffen wird, ist 1 s benommen.
- Mais ploppt nur für beide sinnvoll, wenn beide dicht dabeistehen.
- Der Spielstand merkt sich Abschnitt und Kontrollpunkt. Von jedem Kontrollpunkt aus ist der Abschnitt nach einem Neustart schaffbar (getestet).
