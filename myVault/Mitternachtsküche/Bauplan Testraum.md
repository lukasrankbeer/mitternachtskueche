---
tags: [spiel, bauplan]
status: gebaut, Probespiel offen
stand: 2026-12-27
---
# Bauplan Testraum

> **Für die Umsetzung:** REQUIRED SUB-SKILL: superpowers:subagent-driven-development oder superpowers:executing-plans, Aufgabe für Aufgabe. Fortschritt über die Kästchen.

**Ziel:** Ein spielbarer Raum, in dem zwei Personen an einer Tastatur Laufen, Springen, beide Kräfte, Rettung und Kamera ausprobieren.

**Aufbau:** Spielregeln (Zustände, Zeiten, Gefahr) liegen in kleinen Klassen ohne Grafik und werden automatisch getestet. Figuren, Dinge und Kamera sind Godot-Szenen, die diese Klassen benutzen. Der Raum setzt nur Szenen zusammen.

**Technik:** Godot 4.8, GDScript mit festen Typen, Jolt, EffekseerForGodot4 1.80.5.1.

**Grundlage:** [[Konzept]], [[Spielmechanik]], [[Steuerung und Kamera]], [[Look und Farben]], [[Gebiet 1 - Arbeitsplatte]]

## Gilt für alle Aufgaben
- Nur diese Tools, keine weiteren Downloads. Der Testläufer ist selbst geschrieben.
- Eine Einheit im Spiel = eine Körperhöhe = ein Zuckerwürfel.
- Zeiten: Eis 8 s, Dampf 4 s, Vorwarnung 2 s, Gefahr 3 s, Rettung 1,5 s, Rückkehr nach Sturz 2 s.
- Leuchtendes Orange nur für Hitze, leuchtendes Eisblau nur für Kälte. Farbwerte aus [[Look und Farben]].
- Keine Lebensbalken, kein Game Over, keine Duelle, keine Gegner.
- Ziel: 60 Bilder pro Sekunde bei 1920 × 1080 auf der GTX 1060.
- **Nicht im Testraum:** Greifen, klebrige Kletterflächen, Popcorn, Glas, Speichern, Menü für Tastenbelegung. Das kommt mit Gebiet 1.

## Worauf beim Prüfen zu achten ist
1. Beide drücken gleichzeitig viele Tasten: Keine Eingabe der einen Person landet bei der anderen (Aufgabe 2).
2. Ein Controller fällt mitten im Spiel aus: Pause, und die Figur läuft nicht weiter (Aufgabe 2).
3. Eis taut, während Funke darauf steht: Die Gefahr beginnt bei 0 s, nicht sofort hilflos (Aufgabe 6).
4. Beide werden im selben Moment hilflos oder stürzen gleichzeitig ab: Neustart am Kontrollpunkt, kein Festhängen (Aufgabe 6).
5. Eine Figur wird hilflos, während sie die Kraft hält: Die Kraft hört sofort auf (Aufgabe 6).

## Dateien (alle unter `newGame/game/`)
| Datei | Aufgabe |
|---|---|
| `project.godot`, `addons/effekseer/` | Projekt und Plugin |
| `tests/run_tests.gd`, `tests/test_case.gd` | Testläufer |
| `scripts/input/player_input.gd` | Eingaben einer Person |
| `scripts/player/player.gd`, `scenes/player.tscn` | Bewegung |
| `scripts/player/power.gd` | Ziel finden, Kraft halten |
| `scripts/player/danger.gd` | Schwächer werden, hilflos, gerettet |
| `scripts/things/reaction.gd` | Zustände von Wasser, Butter, Platte |
| `scripts/things/thing.gd`, `scenes/things/*.tscn` | die Dinge im Raum |
| `scripts/world/session.gd` | Kontrollpunkt, Sturz, Neustart, Pause |
| `scripts/world/shared_camera.gd` | gemeinsame Kamera |
| `scripts/look/palette.gd` | alle Farbwerte |
| `scenes/test_room.tscn` | der Raum |

**Tests starten** (aus `newGame/`), `-- name` führt nur `tests/test_name.gd` aus:
```bash
tools/godot/Godot_v4.8-stable_win64_console.exe --headless --path game -s res://tests/run_tests.gd -- input
```
Bestanden heißt: letzte Zeile `OK <Anzahl>` und Exit-Code 0. Fehlschlag: `FAIL <Test>: <Grund>` und Exit-Code 1.

---

### Aufgabe 1: Projekt und Testläufer
**Dateien:** `project.godot`, `addons/effekseer/`, `tests/run_tests.gd`, `tests/test_case.gd`, `tests/test_smoke.gd`, `newGame/.gitignore`

**Liefert:** `class_name TestCase extends Node` mit `check(ok: bool, reason: String)`, `check_eq(got, want, reason := "")`, `frames(n: int)` (await, Physikbilder). Der Läufer führt jede Methode `test_*` aus und wartet auf sie.

- [x] `git init` in `newGame/`. `.gitignore`: `tools/`, `.superpowers/`, `game/.godot/`, `myVault/.obsidian/workspace.json`
- [x] Projekt anlegen: Forward+, 1920 × 1080, `physics/3d/physics_engine="Jolt Physics"`, Plugin kopieren und aktivieren
- [x] `test_smoke.gd`: `check_eq(ProjectSettings.get_setting("physics/3d/physics_engine"), "Jolt Physics")` und `check(ClassDB.class_exists("EffekseerEmitter3D"), "Plugin fehlt")`
- [x] Testläufer schreiben. Zur Probe eine falsche Erwartung einsetzen: Exit-Code 1. Zurücknehmen: `OK 2`
- [x] Commit `Projekt und Testläufer`

### Aufgabe 2: Eingaben für zwei Personen
**Dateien:** `scripts/input/player_input.gd`, `tests/test_input.gd`

**Liefert:** `class_name PlayerInput extends RefCounted`
- `static func keyboard(person: int) -> PlayerInput` (1 oder 2), `static func joypad(device: int) -> PlayerInput`
- `func feed(event: InputEvent) -> void`, `func move() -> Vector2`, `func held(action: StringName) -> bool`, `func take_pressed(action: StringName) -> bool` (einmal wahr pro Druck), `func release_all() -> void`
- Aktionen: `&"jump"`, `&"power"`, `&"grab"`, `&"call"`, `&"pause"`
- Signal `disconnected`

Tasten als `physical_keycode`, damit sie auf deutscher Tastatur stimmen. Person 1: WASD, Space, F, G, R. Person 2: Pfeile, `KEY_SLASH` (Taste `-`), `KEY_PERIOD`, `KEY_COMMA`, `KEY_M`. Controller: linker Stick, A springen, B Kraft, X greifen, Y rufen, Start Pause, Totzone 0,2.

- [x] Tests schreiben:
  - `test_keys_do_not_mix`: W, F, Pfeil rechts und `KEY_PERIOD` gedrückt → Person 1 `move() == Vector2(0,-1)`, Person 2 `move() == Vector2(1,0)`, beide `held(&"power")`
  - `test_diagonal_not_faster`: W und D → `move().length()` ist 1
  - `test_press_counts_once`: Leertaste halten mit Wiederholungen → `take_pressed(&"jump")` erst wahr, dann falsch
  - `test_joypad_ignores_other_device`: Ereignis von Gerät 1 ändert `joypad(0)` nicht
  - `test_disconnect_releases`: Stick rechts, Gerät getrennt → `move() == Vector2.ZERO` und `disconnected` gesendet
- [x] Laufen lassen, muss fehlschlagen. Umsetzen. Erwartet `OK 5`
- [x] Commit `Eingaben für zwei Personen`

### Aufgabe 3: Laufen, Springen, Hochziehen
**Dateien:** `scripts/player/player.gd`, `scenes/player.tscn`, `tests/test_player.gd`

**Nutzt:** `PlayerInput`. **Liefert:** `class_name Player extends CharacterBody3D` mit `enum Kind { FUNKE, EIS }`, `@export var kind: Kind`, `var input: PlayerInput`, `var facing: Vector3`, `var can_act: bool = true`.

Startwerte: Tempo 5, Sprunghöhe 1,2, Hochziehen bis 1,0 in 0,25 s, 0,1 s Nachsicht beim Absprung nach einer Kante. Runder Schatten: ein `RayCast3D` nach unten setzt eine dunkle Scheibe auf den Boden. Stick oben bedeutet im Bild oben, die Kamera steht fest auf 45°.

- [x] Tests mit einer kleinen Bühne aus Boden und Blöcken:
  - `test_same_speed_both_kinds`: nach 60 Bildern gleicher Weg, ±0,05
  - `test_jump_height`: höchster Punkt 1,2 ± 0,1
  - `test_pulls_up_one_unit`: gegen einen Block mit Höhe 1,0 laufen → steht oben
  - `test_does_not_pull_up_higher`: Höhe 1,5 → bleibt unten
  - `test_shadow_below_in_air`: Schatten liegt in der Luft auf Bodenhöhe
  - `test_no_move_when_cannot_act`: `can_act = false` → bleibt stehen
- [x] Fehlschlag sehen, umsetzen, `OK 6`
- [x] Commit `Figuren laufen und klettern`

### Aufgabe 4: Wasser, Butter, Platte
**Dateien:** `scripts/things/reaction.gd`, `scripts/things/thing.gd`, `scenes/things/water.tscn`, `butter.tscn`, `hot_plate.tscn`, `tests/test_reaction.gd`

**Liefert:**
- `class_name Reaction extends RefCounted`: `enum Kind { WATER, BUTTER, PLATE }`, `enum State { WATER, ICE, STEAM, SOLID, MELTED, HOT, COOLED }`, `enum Power { HEAT, COLD }`, `func _init(kind: Kind)`, `var state: State`, `func apply(power: Power) -> bool` (wahr, wenn sich etwas ändert), `func would_change(power: Power) -> bool`, `func tick(delta: float) -> void`, `func warning() -> bool`, Signal `changed(state: State)`
- `class_name Thing extends Area3D`: `@export var kind: Reaction.Kind`, `var reaction: Reaction`, `func hurts(player_kind: Player.Kind) -> bool`, `func set_highlight(on: bool) -> void`

| Zustand | Hitze | Kälte | von selbst |
|---|---|---|---|
| Wasser | Dampf | Eis | – |
| Eis | Wasser | Eis, Zeit beginnt neu | nach 8 s Wasser |
| Dampf | – | Wasser | nach 4 s Wasser |
| Butter fest | geschmolzen | – | – |
| Butter geschmolzen | – | fest | – |
| Platte heiß | abgekühlt | – | – |
| Platte abgekühlt | – | – | nach 8 s heiß |

Kälte wirkt nicht auf die heiße Platte, das kann nur Funke. Dampf trägt bis Höhe 3. Eis ist fest und rutschig. Butter liegt zuerst als Block vor der Lücke, geschmolzen fließt sie hinein und trägt nicht, danach fest ist sie eine Brücke.

- [x] Tests: jede Zeile der Tabelle als eigene Prüfung in `test_table`, dazu
  - `test_ice_melts_after_8s` (bei 7,9 s Eis, bei 8,1 s Wasser)
  - `test_steam_ends_after_4s`
  - `test_warning_last_2s` (bei 5,9 s falsch, bei 6,1 s wahr)
  - `test_refreeze_restarts_time`
  - `test_hurts`: Wasser nur Funke, heiße Platte nur Eiswürfel, Eis und abgekühlte Platte niemanden
- [x] Fehlschlag sehen, umsetzen, `OK 6`
- [x] Commit `Wasser, Butter und Platte reagieren`

### Aufgabe 5: Kräfte einsetzen
**Dateien:** `scripts/player/power.gd`, `tests/test_power.gd`

**Nutzt:** `Player`, `Thing`, `Reaction`. **Liefert:** `class_name PowerUser extends Node3D` (Kind von `Player`) mit `var target: Thing`, `var hold_time: float`, `func needed_time() -> float`.

Reichweite 1,5 vor der Figur. Ziel ist das nächste Ding, bei dem `would_change` wahr ist. Es bekommt den hellen Rand. Wirkung nach 0,4 s Halten, bei einem Ding mit hilfloser Figur nach 1,5 s. Loslassen oder Zielwechsel setzt auf 0.

- [x] Tests:
  - `test_hits_in_front_only`: Wasser vorn wird Eis, Wasser hinten bleibt
  - `test_nothing_beyond_range`: Abstand 2,0 → kein Ziel
  - `test_release_resets`: 0,3 s, loslassen, 0,3 s → unverändert
  - `test_only_useful_targets`: Eiswürfel bekommt die heiße Platte nicht als Ziel
  - `test_does_not_affect_partner`: Partner im Strahl → keine Änderung an ihm
- [x] Fehlschlag sehen, umsetzen, `OK 5`
- [x] Commit `Kräfte wirken auf Dinge`

### Aufgabe 6: Gefahr, Rettung, Neustart
**Dateien:** `scripts/player/danger.gd`, `scripts/world/session.gd`, `tests/test_danger.gd`, `tests/test_session.gd`

**Liefert:**
- `class_name Danger extends RefCounted`: `var exposure: float`, `var helpless: bool`, `func tick(delta: float, in_danger: bool) -> void`, `func rescue() -> void`, Signale `went_helpless`, `rescued`. Außerhalb der Gefahr sinkt `exposure` genauso schnell, wie sie steigt.
- `class_name Session extends Node`: `func set_checkpoint(pos: Vector3) -> void`, `func swap_kinds() -> void`, Signal `restarted`. Ein Sturz unter Höhe −5 setzt nach 2 s neben die andere Figur, auf festen Boden.

Hilflos: `Player.can_act = false`, nur Rufen geht noch, die Figur rutscht an den Rand der Gefahr. Rettung passiert, wenn die Gefahr unter ihr verschwindet.

- [x] Tests:
  - `test_helpless_after_3s` (2,9 s nein, 3,1 s ja), `test_recovers_outside`
  - `test_ice_rescues_funke` und `test_funke_rescues_eis` mit echten Szenen: 1,5 s Kraft → `can_act` wahr
  - `test_thawing_ice_gives_full_3s`: Funke steht auf Eis, es taut → erst 3 s später hilflos
  - `test_power_stops_when_helpless`
  - `test_both_helpless_restart`: im selben Bild → beide am Kontrollpunkt, Dinge im Anfangszustand
  - `test_fall_returns_beside_partner`, `test_both_fall_restart`
- [x] Fehlschlag sehen, umsetzen, zusammen `OK 9`
- [x] Commit `Gefahr und Rettung`

### Aufgabe 7: Gemeinsame Kamera
**Dateien:** `scripts/world/shared_camera.gd`, `tests/test_camera.gd`

**Liefert:** `class_name SharedCamera extends Camera3D` mit `var players: Array[Player]`, `static func distance_for(gap: float) -> float`, `func clamp_move(player: Player, wish: Vector3) -> Vector3`.

Neigung 40°, Drehung 45°, Abstand 12 bis 22, weiche Bewegung. Verdeckende Dinge werden zu 70 % durchsichtig.

- [x] Tests: `test_zoom_limits` (Abstand 0 → 12, Abstand 100 → 22), `test_both_stay_visible` (beide laufen 10 s auseinander → beide im Bild), `test_rotation_fixed`, `test_cover_turns_transparent`
- [x] Fehlschlag sehen, umsetzen, `OK 4`
- [x] Commit `Gemeinsame Kamera`

### Aufgabe 8: Der Raum mit drei Rätseln
**Dateien:** `scenes/test_room.tscn`, `scenes/pressure_plate.tscn`, `scenes/start_screen.tscn`, `scenes/pause_menu.tscn`, `tests/test_room.gd`

Startbild: Jede Person drückt Springen, um mitzumachen, und wählt mit links oder rechts die Figur. Doppelte Figuren sind nicht möglich. Pause: Weiter, Figuren tauschen, Neu starten, Beenden.

1. **Pfütze:** Eiswürfel friert sie zu, damit Funke hinüberkommt. Dahinter liegt eine heiße Platte, die Funke für Eiswürfel abkühlt.
2. **Dampf:** Funke macht Dampf, beide lassen sich 3 Einheiten hochtragen. Oben öffnen zwei Druckplatten gemeinsam die Tür.
3. **Butter:** Funke schmilzt sie in die Lücke, Eiswürfel macht sie zur Brücke.

Vor jedem Rätsel ein Kontrollpunkt. Am Ende stehen beide auf einem leuchtenden Feld: „Geschafft“, dann Neustart mit getauschten Figuren.

- [x] Tests, die Eingaben über `PlayerInput.feed` vorspielen:
  - `test_puzzle_1_solvable`, `test_puzzle_2_solvable`, `test_puzzle_3_solvable`
  - `test_no_puzzle_solvable_alone`: ohne Kraft der zweiten Figur bleibt jedes Ziel zu
  - `test_swap_keeps_solvable`: Rätsel 1 mit getauschten Personen
  - `test_no_duplicate_kinds`, `test_pause_on_disconnect`
- [x] Fehlschlag sehen, umsetzen, `OK 7`
- [x] Commit `Testraum spielbar`

### Aufgabe 9: Nachtstimmung und Effekte
**Dateien:** `scripts/look/palette.gd`, `game/effects/*.efkefc`, `scenes/player.tscn`, `scenes/test_room.tscn`, `tests/test_look.gd`

Einfache Figuren aus Grundformen mit Gesicht und den drei Zuständen aus [[Figuren]]. Kühles Mondlicht, dazu je ein Licht an Funke und Eiswürfel. Schatten nur für Mond und die beiden Figuren. Vier Effekte: Funkenflug, Dampf, Frost, Schmelzen.

**Import:** Texturen, Modelle und Materialien immer zuerst ins Projekt legen und importieren, erst danach die `.efkefc`-Dateien. Siehe [[Technik]].

- [x] `test_palette_matches_vault`: liest `myVault/Mitternachtsküche/Look und Farben.md` und vergleicht die fünf Hauptfarben mit `Palette`
- [x] `test_effects_load`: alle vier Dateien laden
- [x] Bildschirmfotos von Normal, Kraft und Hilflos machen und mit den Vault-Bildern vergleichen
- [x] Bildrate 30 s lang bei 1920 × 1080 messen: mindestens 60, langsamstes Prozent mindestens 50
- [x] Commit `Nachtstimmung und Effekte`

### Aufgabe 10: Probespielen
- [x] Alle Tests zusammen, alles `OK`
- [x] `Mitternachtsküche starten.cmd` in `newGame/` anlegen, damit ein Doppelklick genügt
- [x] Neue Notiz `Probespiel.md` mit Fragen: Hat jemand gewartet? Hat jemand seine Figur gesucht? Fühlten sich Sprünge fair an? War klar, wie man rettet? Fehlten Tasten auf der Tastatur?
- [ ] Ihr spielt zu zweit. Erst danach wird Gebiet 1 geplant.

## Abweichungen beim Bauen
- Dinge prüfen ihre Fläche selbst, statt `Area3D` zu nutzen. Dadurch gehen nur rechteckige, gerade ausgerichtete Dinge.
- Die Dinge stehen direkt in `test_room.tscn`, nicht in eigenen Szenen.
- Rätsel 2 nach dem ersten Probespiel umgebaut: Dampf hebt nur Eiswürfel, Eiswürfel hebt Stufen für Funke.
- Hinweise für beide unten im Bild, das Gitter über der Pfütze ist weg.
- Es gibt mehr Tests als geplant: 72 statt der oben genannten Zahlen, Start mit `bash test.sh`.
- Neue Spielregeln stehen in [[Spielmechanik]] unter „Beim Bauen festgelegt“.
